--[[
	Mochi Moon Café - GameServer  (Script in ServerScriptService)

	How the game flows:
		1. Players join -> they see the title screen (made by ClientUI)
		2. "1 Player"           -> starts a solo game right away (progress is saved)
		   "Play with Friends!" -> walk into a party café in the Sakura Street lobby.
		                           30s countdown, restarts when a friend joins, starts when full.
		3. Every group gets its OWN copy of the café world, far away from the lobby.
		4. Days 1-5: café tycoon + story.  Day 6: the escape.  Then an ending.
		5. Everyone goes back to the lobby and the title screen.

	In multiplayer, everyone works the café together (shared coins), and when
	the story asks a question, everyone votes. The most votes wins.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")

local StoryData = require(script.Parent:WaitForChild("StoryData")) --@inline server/StoryData.lua
local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua
local CafeWorld = require(script.Parent:WaitForChild("CafeWorld")) --@inline server/CafeWorld.lua
local Lobby = require(script.Parent:WaitForChild("Lobby")) --@inline server/Lobby.lua

---------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------

-- The game builds its own world, so remove Studio's default Baseplate + SpawnLocation
for _, name in ipairs({ "Baseplate", "SpawnLocation" }) do
	local default = workspace:FindFirstChild(name)
	if default and default:IsA("BasePart") then
		default:Destroy()
	end
end

-- Nicer lighting (each player's screen adjusts the mood on top of this)
Lighting.GlobalShadows = true
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1
if not Lighting:FindFirstChildOfClass("Atmosphere") then
	Build.make("Atmosphere", { Density = 0.3, Offset = 0.2, Color = Color3.fromRGB(255, 215, 225), Decay = Color3.fromRGB(255, 180, 200), Glare = 0.3, Haze = 1.5 }, Lighting)
end

local LobbyWorld = Lobby.build(StoryData)
Lobby.animateKoi(LobbyWorld)
print("[MochiMoon] Lobby built!")

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function newRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end
local DialogueRemote = newRemote("Dialogue") -- S->C: show lines
local DialogueDoneRemote = newRemote("DialogueDone") -- C->S: finished / picked a choice
local HUDRemote = newRemote("HUD") -- S->C: coins, day, order...
local EffectRemote = newRemote("Effect") -- S->C: fades, lighting, music, popups
local LobbyRemote = newRemote("Lobby") -- S->C: party café status
local MenuRemote = newRemote("Menu") -- C->S: title screen choices
local ProfileRemote = newRemote("Profile") -- S->C: save info for the title screen
local ShopRemote = newRemote("Shop") -- C->S: buy things at Sakura Goods
remotes.Parent = ReplicatedStorage

---------------------------------------------------------------------
-- Saving
---------------------------------------------------------------------

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("MochiMoonCafe_v2")
	end)
	if ok then
		store = result
	end
end

local function newGameData()
	return { coins = 0, day = 1, theo = 0, milo = 0, upgrades = {}, flags = {} }
end

local profiles = {} -- player -> { solo, endings, petals, items, passes }

local function loadProfile(player)
	local profile = { solo = nil, endings = {}, petals = 0, items = {}, passes = {} }
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			profile.solo = saved.solo
			profile.endings = saved.endings or {}
			profile.petals = saved.petals or 0
			profile.items = saved.items or {}
		elseif not ok then
			warn("[MochiMoon] Couldn't load save (that's normal in Studio unless API access is on):", saved)
		end
	end
	return profile
end

local function saveProfile(player)
	local profile = profiles[player]
	if not store or not profile then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, { solo = profile.solo, endings = profile.endings, petals = profile.petals, items = profile.items })
	end)
	if not ok then
		warn("[MochiMoon] Couldn't save:", err)
	end
end

local function sendProfile(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local found = 0
	for _ in pairs(profile.endings) do
		found += 1
	end
	ProfileRemote:FireClient(player, {
		soloDay = profile.solo and profile.solo.day or nil,
		endings = found,
		totalEndings = #StoryData.EndingOrder,
	})
end

---------------------------------------------------------------------
-- Petals, items, gamepasses
---------------------------------------------------------------------

local M = Enum.Material

local function whisper(player, text)
	EffectRemote:FireClient(player, "whisper", text)
end

local function lobbyTalk(player, lines)
	-- Lobby dialogue doesn't pause anything, so we don't wait for an answer
	EffectRemote:FireClient(player, "lobbyDialogue", lines)
end

local function updateLeaderstats(player)
	local stats = player:FindFirstChild("leaderstats")
	local profile = profiles[player]
	if stats and profile then
		stats.Petals.Value = profile.petals
	end
end

local function addPetals(player, amount, reason)
	local profile = profiles[player]
	if not profile then
		return
	end
	if profile.passes.vip then
		amount *= 2
	end
	profile.petals += amount
	updateLeaderstats(player)
	EffectRemote:FireClient(player, "popup", "+" .. amount .. " petals" .. (reason and ("  ·  " .. reason) or ""))
	EffectRemote:FireClient(player, "petals", profile.petals)
end

local function weldTo(part, target)
	Build.make("WeldConstraint", { Part0 = part, Part1 = target }, part)
end

local function toolPart(tool, name, size, cf, color, material, shape)
	return Build.part(tool, name, size, cf, color, material or M.SmoothPlastic, { Anchored = false, CanCollide = false, Massless = name ~= "Handle", Shape = shape })
end

local function makeFlashlight()
	local tool = Build.make("Tool", { Name = "Paper Flashlight", CanBeDropped = false, ToolTip = "Click to turn on and off" })
	local handle = toolPart(tool, "Handle", Vector3.new(0.45, 0.45, 1.8), CFrame.new(), Color3.fromRGB(255, 205, 220))
	local head = toolPart(tool, "Head", Vector3.new(0.7, 0.7, 0.5), CFrame.new(0, 0, -1), Color3.fromRGB(255, 240, 245))
	local lens = toolPart(tool, "Lens", Vector3.new(0.55, 0.55, 0.06), CFrame.new(0, 0, -1.27), Color3.fromRGB(255, 240, 210), M.Glass)
	weldTo(head, handle)
	weldTo(lens, handle)
	local light = Build.make("SpotLight", { Face = Enum.NormalId.Front, Range = 48, Angle = 55, Brightness = 4, Color = Color3.fromRGB(255, 236, 210), Shadows = true, Enabled = false }, lens)
	tool.Activated:Connect(function()
		light.Enabled = not light.Enabled
		lens.Material = light.Enabled and M.Neon or M.Glass
	end)
	return tool
end

local SNACK_LOOKS = {
	Taiyaki = function(tool)
		local h = toolPart(tool, "Handle", Vector3.new(0.35, 0.9, 1.6), CFrame.new(), Color3.fromRGB(205, 140, 70))
		weldTo(toolPart(tool, "Tail", Vector3.new(0.2, 0.8, 0.5), CFrame.new(0, 0, 1), Color3.fromRGB(185, 120, 60)), h)
		return h
	end,
	Dango = function(tool)
		local h = toolPart(tool, "Handle", Vector3.new(0.12, 0.12, 2.4), CFrame.new(), Color3.fromRGB(170, 120, 80), M.Wood)
		for i, color in ipairs({ Color3.fromRGB(255, 190, 205), Color3.new(1, 1, 1), Color3.fromRGB(170, 220, 160) }) do
			weldTo(toolPart(tool, "Ball", Vector3.new(0.55, 0.55, 0.55), CFrame.new(0, 0, -1.3 + i * 0.55), color, M.SmoothPlastic, Enum.PartType.Ball), h)
		end
		return h
	end,
	Ramune = function(tool)
		return toolPart(tool, "Handle", Vector3.new(0.5, 1.4, 0.5), CFrame.new(), Color3.fromRGB(150, 210, 240), M.Glass)
	end,
	["Shaved Ice"] = function(tool)
		local h = toolPart(tool, "Handle", Vector3.new(0.7, 0.6, 0.7), CFrame.new(), Color3.new(1, 1, 1))
		weldTo(toolPart(tool, "Ice", Vector3.new(0.85, 0.85, 0.85), CFrame.new(0, 0.55, 0), Color3.fromRGB(255, 170, 200), M.SmoothPlastic, Enum.PartType.Ball), h)
		return h
	end,
}

local function giveSnack(player, item)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	if backpack:FindFirstChild(item) or (player.Character and player.Character:FindFirstChild(item)) then
		whisper(player, "You already have one.")
		return
	end
	local tool = Build.make("Tool", { Name = item, CanBeDropped = false, ToolTip = "Click to eat" })
	SNACK_LOOKS[item](tool)
	local bites = 3
	tool.Activated:Connect(function()
		bites -= 1
		if bites <= 0 then
			whisper(player, "That was delicious.")
			tool:Destroy()
		else
			whisper(player, "*nom*")
		end
	end)
	tool.Parent = backpack
end

local function giveItems(player)
	local profile = profiles[player]
	local character = player.Character
	if not profile or not character then
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if (profile.items.flashlight or profile.passes.flashlight) and backpack
		and not backpack:FindFirstChild("Paper Flashlight") and not character:FindFirstChild("Paper Flashlight") then
		makeFlashlight().Parent = backpack
	end

	local head = character:FindFirstChild("Head")
	if profile.items.ears and head and not character:FindFirstChild("BunnyEars") then
		local ears = Build.make("Model", { Name = "BunnyEars" }, character)
		for _, x in ipairs({ -0.35, 0.35 }) do
			local ear = Build.part(ears, "Ear", Vector3.new(0.35, 1.2, 0.18), head.CFrame * CFrame.new(x, 1.05, 0) * CFrame.Angles(0, 0, math.rad(x < 0 and 10 or -10)), Color3.fromRGB(255, 225, 235), M.SmoothPlastic, { Anchored = false, CanCollide = false, Massless = true })
			local inner = Build.part(ears, "Inner", Vector3.new(0.18, 0.85, 0.05), ear.CFrame * CFrame.new(0, 0, -0.08), Color3.fromRGB(255, 170, 195), M.SmoothPlastic, { Anchored = false, CanCollide = false, Massless = true })
			weldTo(ear, head)
			weldTo(inner, ear)
		end
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	if profile.items.trail and root and not root:FindFirstChild("PetalTrail") then
		local a0 = Build.make("Attachment", { Name = "TrailTop", Position = Vector3.new(0, 0.8, 0) }, root)
		local a1 = Build.make("Attachment", { Name = "TrailBottom", Position = Vector3.new(0, -0.8, 0) }, root)
		Build.make("Trail", {
			Name = "PetalTrail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.7, LightEmission = 0.4,
			Color = ColorSequence.new(Color3.fromRGB(255, 180, 210), Color3.fromRGB(255, 235, 245)),
			Transparency = NumberSequence.new(0.3, 1),
		}, root)
	end

	if profile.passes.vip then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayName = player.DisplayName .. " (VIP)"
		end
	end
end

local function shopState(player)
	local profile = profiles[player]
	local items = {}
	for _, item in ipairs(StoryData.ShopItems) do
		table.insert(items, { id = item.id, name = item.name, price = item.price, desc = item.desc, owned = profile.items[item.id] == true or (item.id == "flashlight" and profile.passes.flashlight == true) })
	end
	return { petals = profile.petals, items = items }
end

ShopRemote.OnServerEvent:Connect(function(player, action, itemId)
	local profile = profiles[player]
	if not profile or action ~= "buy" then
		return
	end
	for _, item in ipairs(StoryData.ShopItems) do
		if item.id == itemId then
			if profile.items[item.id] then
				whisper(player, "You already own that.")
			elseif profile.petals < item.price then
				whisper(player, "You need " .. (item.price - profile.petals) .. " more petals.")
			else
				profile.petals -= item.price
				profile.items[item.id] = true
				updateLeaderstats(player)
				giveItems(player)
				saveProfile(player)
				EffectRemote:FireClient(player, "popup", "You got the " .. item.name .. "!")
			end
			EffectRemote:FireClient(player, "shop", shopState(player))
			return
		end
	end
end)

local function checkPasses(player)
	local profile = profiles[player]
	for _, pass in ipairs(StoryData.GamePasses) do
		if pass.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			if ok and owns then
				profile.passes[pass.grants] = true
			end
		end
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased or not profiles[player] then
		return
	end
	for _, pass in ipairs(StoryData.GamePasses) do
		if pass.id == passId then
			profiles[player].passes[pass.grants] = true
			giveItems(player)
			EffectRemote:FireClient(player, "popup", "Thank you for supporting the café!")
		end
	end
end)

-- Lobby activities
LobbyWorld.shopPrompt.Triggered:Connect(function(player)
	if profiles[player] then
		EffectRemote:FireClient(player, "shop", shopState(player))
	end
end)

LobbyWorld.premiumPrompt.Triggered:Connect(function(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local passes = {}
	for _, pass in ipairs(StoryData.GamePasses) do
		table.insert(passes, { id = pass.id, name = pass.name, desc = pass.desc, price = pass.price, owned = profile.passes[pass.grants] == true })
	end
	EffectRemote:FireClient(player, "premium", passes)
end)

for _, snack in ipairs(LobbyWorld.snacks) do
	snack.prompt.Triggered:Connect(function(player)
		giveSnack(player, snack.item)
	end)
end

local fortuneCooldown = {}
LobbyWorld.fortunePrompt.Triggered:Connect(function(player)
	if fortuneCooldown[player] and os.clock() - fortuneCooldown[player] < 15 then
		whisper(player, "Let the spirits rest a moment.")
		return
	end
	fortuneCooldown[player] = os.clock()
	lobbyTalk(player, {
		{ text = "You shake the old wooden box. A thin stick slides out, and the shrine keeper hands you a folded paper." },
		{ speaker = "Note", text = StoryData.Fortunes[math.random(#StoryData.Fortunes)] },
	})
end)

local bellBusy = false
LobbyWorld.bellPrompt.Triggered:Connect(function(player)
	if bellBusy then
		return
	end
	bellBusy = true
	local bell = LobbyWorld.bell
	local start = bell.CFrame
	for i = 1, 6 do
		bell.CFrame = start * CFrame.Angles(0, 0, math.rad(((i % 2 == 0) and 1 or -1) * (14 - i * 2)))
		task.wait(0.12)
	end
	bell.CFrame = start
	whisper(player, "The bell rings softly. You make a wish.")
	bellBusy = false
end)

LobbyWorld.koiPrompt.Triggered:Connect(function(player)
	LobbyWorld.feedUntil = os.clock() + 12
	whisper(player, "The koi rush over, mouths open.")
end)

LobbyWorld.noticePrompt.Triggered:Connect(function(player)
	local lines = {}
	for _, notice in ipairs(StoryData.Notices) do
		table.insert(lines, { speaker = "Note", text = notice.title .. ": " .. string.gsub(notice.body, "\n", " ") })
	end
	table.insert(lines, { speaker = "You", text = "(The missing poster is new. The tape is still shiny.)" })
	lobbyTalk(player, lines)
end)

-- Collecting petals: each one comes back for you after a minute
local petalTimes = {} -- player -> { [petal] = time collected }
for _, petal in ipairs(LobbyWorld.petals) do
	petal.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or not profiles[player] then
			return
		end
		petalTimes[player] = petalTimes[player] or {}
		local last = petalTimes[player][petal]
		if last and os.clock() - last < 60 then
			return
		end
		petalTimes[player][petal] = os.clock()
		addPetals(player, 1)
		EffectRemote:FireClient(player, "hidePetal", petal)
	end)
end

---------------------------------------------------------------------
-- Sessions (one per group of players playing together)
---------------------------------------------------------------------

local sessionOf = {} -- player -> session
local starting = {} -- player -> true while their game is loading
local playerArea = {} -- player -> CFrame to put them back at if they respawn
local freeSlots = {}
local nextSlot = 0

local function alive(session)
	return not session.ended and #session.players > 0
end

local function inSession(session, player)
	return player.Parent ~= nil and sessionOf[player] == session
end

local function effectAll(session, name, arg)
	for _, player in ipairs(session.players) do
		EffectRemote:FireClient(player, name, arg)
	end
end

local function whisperAll(session, text)
	effectAll(session, "whisper", text)
end

local function sendHUD(session)
	local d = session.data
	local order = session.currentOrder and StoryData.Menu[session.currentOrder]
	for _, player in ipairs(session.players) do
		local holding = session.holding[player] and StoryData.Menu[session.holding[player]]
		HUDRemote:FireClient(player, {
			coins = d.coins,
			day = d.day,
			order = order and order.label or nil,
			holding = holding and holding.label or nil,
			objective = session.objective,
			timer = session.timer,
			players = #session.players,
		})
	end
end

local function setObjective(session, text)
	session.objective = text
	sendHUD(session)
end

local function teleportPlayer(player, cframe)
	playerArea[player] = cframe
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.SeatPart then
			humanoid.Sit = false
			task.wait()
		end
		character:PivotTo(cframe)
	end
end

local function teleportAll(session, cframe)
	local count = #session.players
	for i, player in ipairs(session.players) do
		local sideways = (i - (count + 1) / 2) * 3.5
		teleportPlayer(player, cframe * CFrame.new(sideways, 0, 0))
	end
end

---------------------------------------------------------------------
-- Dialogue (with voting in multiplayer)
---------------------------------------------------------------------

local pendingDialogues = {} -- id -> { [player] = answer }
local dialogueCounter = 0

DialogueDoneRemote.OnServerEvent:Connect(function(player, id, pick)
	local responses = pendingDialogues[id]
	if responses and responses[player] == nil then
		responses[player] = (type(pick) == "number") and math.floor(pick) or true
	end
end)

-- Sends lines to `targets` and waits until they're done reading.
local function sendAndWait(session, targets, lines, hasChoice)
	dialogueCounter += 1
	local id = dialogueCounter
	local responses = {}
	pendingDialogues[id] = responses
	for _, player in ipairs(targets) do
		if inSession(session, player) then
			DialogueRemote:FireClient(player, id, lines)
		end
	end

	local firstDoneAt
	local patience = hasChoice and 30 or 20 -- seconds to wait for slow friends
	while true do
		local allDone, anyDone = true, false
		for _, player in ipairs(targets) do
			if inSession(session, player) then
				if responses[player] == nil then
					allDone = false
				else
					anyDone = true
				end
			end
		end
		if allDone then
			break
		end
		if anyDone then
			firstDoneAt = firstDoneAt or os.clock()
			if os.clock() - firstDoneAt > patience then
				break
			end
		end
		task.wait(0.1)
	end
	pendingDialogues[id] = nil
	return responses
end

local function forClient(line)
	local out = { speaker = line.speaker, text = line.text, effect = line.effect }
	if line.choices then
		out.choices = {}
		for i, choice in ipairs(line.choices) do
			out.choices[i] = choice.text
		end
	end
	return out
end

-- Plays story lines. With no `targets`, everyone in the session sees them
-- (and the game waits). Returns nothing; choices are applied to session.data.
local function runDialogue(session, lines, targets)
	if not lines or #lines == 0 or not alive(session) then
		return
	end
	local isStory = targets == nil
	targets = targets or session.players
	if isStory then
		while session.inDialogue and alive(session) do
			task.wait(0.1)
		end
		session.inDialogue = true
	end

	local chunk = {}
	for _, line in ipairs(lines) do
		table.insert(chunk, forClient(line))
		if line.choices then
			local responses = sendAndWait(session, targets, chunk, true)
			chunk = {}

			-- count the votes
			local votes = {}
			for _, pick in pairs(responses) do
				if type(pick) == "number" and line.choices[pick] then
					votes[pick] = (votes[pick] or 0) + 1
				end
			end
			local best, bestVotes = 1, 0
			for i = 1, #line.choices do
				if (votes[i] or 0) > bestVotes then
					best, bestVotes = i, votes[i]
				end
			end
			local choice = line.choices[best]

			if choice.effects then
				for stat, amount in pairs(choice.effects) do
					session.data[stat] = (session.data[stat] or 0) + amount
				end
			end
			if choice.flag then
				session.data.flags[choice.flag] = true
			end

			if #targets > 1 then
				table.insert(chunk, { text = "(The group chose: \"" .. choice.text .. "\")" })
			end
			if choice.reply then
				if choice.reply.text then
					table.insert(chunk, choice.reply)
				else
					for _, reply in ipairs(choice.reply) do
						table.insert(chunk, reply)
					end
				end
			end
		end
	end
	if #chunk > 0 then
		sendAndWait(session, targets, chunk, false)
	end
	if isStory then
		session.inDialogue = false
	end
end

---------------------------------------------------------------------
-- Tycoon
---------------------------------------------------------------------

local function applyUpgrades(session)
	local owned = session.data.upgrades
	local world = session.world
	for item, station in pairs(world.stations) do
		local needs = StoryData.Menu[item].needs
		local unlocked = not needs or owned[needs] == true
		station.prompt.Enabled = unlocked
		station.prompt.HoldDuration = owned.turbo and 0.3 or 1.2
		for _, part in ipairs(station.model:GetDescendants()) do
			if part:IsA("BasePart") then
				local base = part:GetAttribute("BaseTransparency")
				if base == nil then
					base = part.Transparency
					part:SetAttribute("BaseTransparency", base)
				end
				part.Transparency = unlocked and base or math.max(base, 0.7) -- see-through until bought
			end
		end
	end
	for _, inst in ipairs(world.decor:GetDescendants()) do
		if inst:IsA("BasePart") then
			inst.Transparency = owned.decor and 0 or 1
			inst.CanCollide = false
		elseif inst:IsA("SurfaceGui") or inst:IsA("ParticleEmitter") then
			inst.Enabled = owned.decor == true
		end
	end
	for _, upgrade in ipairs(StoryData.Upgrades) do
		local shop = world.shop[upgrade.id]
		local isOwned = owned[upgrade.id] == true
		shop.prompt.ActionText = isOwned and "Owned" or ("Buy for " .. upgrade.cost .. " coins")
		shop.label.Text = isOwned and shop.ownedText or shop.baseText
	end
end

local function saveIfSolo(session)
	if session.mode == "solo" then
		local player = session.players[1]
		if player and profiles[player] then
			profiles[player].solo = session.data
			saveProfile(player)
		end
	end
end

local function connectCafe(session)
	local world = session.world

	-- Hands are busy while the hand animation plays (the times match ClientUI)
	local HAND_TIME = { brew = 2.3, pour = 1.9, mix = 2.1, grab = 1, serve = 0.8 }
	local busy = {}
	local function useHands(player, action, info)
		busy[player] = true
		EffectRemote:FireClient(player, "hands", { action = action, color = info and info.color })
		task.wait(HAND_TIME[action] or 1)
		busy[player] = nil
		return inSession(session, player)
	end

	for item, station in pairs(world.stations) do
		station.prompt.Triggered:Connect(function(player)
			if not inSession(session, player) or busy[player] then
				return
			end
			if not session.shiftActive then
				whisper(player, "Wait for a customer first!")
				return
			end
			local info = StoryData.Menu[item]
			-- Already holding something? It gets put back and swapped.
			if useHands(player, info.hands or "grab", info) then
				session.holding[player] = item
				sendHUD(session)
			end
		end)
	end

	world.counterPrompt.Triggered:Connect(function(player)
		if not inSession(session, player) or not session.currentOrder then
			return
		end
		local order = StoryData.Menu[session.currentOrder]
		local holding = session.holding[player]
		if busy[player] then
			return
		end
		if holding == session.currentOrder then
			if not useHands(player, "serve", order) or session.served or session.currentOrder == nil or session.holding[player] ~= holding then
				return
			end
			session.holding[player] = nil
			session.servedBy = player
			session.served = true
			sendHUD(session)
		elseif holding then
			whisper(player, "Oops, they ordered " .. order.label .. ".")
		else
			whisper(player, "Make the order first at a station behind the counter!")
		end
	end)

	for _, upgrade in ipairs(StoryData.Upgrades) do
		world.shop[upgrade.id].prompt.Triggered:Connect(function(player)
			if not inSession(session, player) or session.data.day > 5 then
				return
			end
			local d = session.data
			if d.upgrades[upgrade.id] then
				whisper(player, "You already own this!")
			elseif d.coins < upgrade.cost then
				whisper(player, "You need " .. (upgrade.cost - d.coins) .. " more coins!")
			else
				d.coins -= upgrade.cost
				d.upgrades[upgrade.id] = true
				applyUpgrades(session)
				sendHUD(session)
				effectAll(session, "popup", player.DisplayName .. " bought " .. upgrade.name)
				saveIfSolo(session)
			end
		end)
	end

	local inspecting = {}
	local function inspect(promptObject, getLines)
		promptObject.Triggered:Connect(function(player)
			if not inSession(session, player) or inspecting[player] or session.data.day > 5 then
				return
			end
			inspecting[player] = true
			runDialogue(session, getLines(session.data.day), { player })
			inspecting[player] = nil
		end)
	end
	inspect(world.photosPrompt, StoryData.Inspect.photos)
	inspect(world.lockerPrompt, StoryData.Inspect.locker)
	inspect(world.cameraPrompt, StoryData.Inspect.camera)
end

---------------------------------------------------------------------
-- Customers
---------------------------------------------------------------------

local CUSTOMER_NAMES = { "Hana", "Ren", "Yuki", "Sora", "Mei", "Kai", "Momo", "Riku", "Aoi", "Nana", "Haru", "Koko" }
local OUTFITS = {
	Color3.fromRGB(170, 210, 255),
	Color3.fromRGB(200, 240, 200),
	Color3.fromRGB(255, 225, 160),
	Color3.fromRGB(220, 195, 255),
	Color3.fromRGB(255, 200, 175),
	Color3.fromRGB(255, 190, 210),
}

local function availableItems(session)
	local list = {}
	for name, info in pairs(StoryData.Menu) do
		if not info.needs or session.data.upgrades[info.needs] then
			table.insert(list, name)
		end
	end
	table.sort(list)
	return list
end

local function serveCustomer(session)
	local world = session.world
	local items = availableItems(session)
	local order = items[math.random(#items)]
	local info = StoryData.Menu[order]

	local npc = CafeWorld.makeCharacter(CUSTOMER_NAMES[math.random(#CUSTOMER_NAMES)], "customer", world.customerDoor, Vector3.new(0, 0, -1), world.npcFolder, OUTFITS[math.random(#OUTFITS)])
	CafeWorld.walkTo(npc, world.customerSpot, 14)
	CafeWorld.face(npc, Vector3.new(0, 0, -1))
	CafeWorld.setBubble(npc, info.label)

	session.currentOrder = order
	session.served = false
	setObjective(session, "Make a " .. info.label .. " and serve it at the counter")

	while alive(session) and not session.served do
		task.wait(0.2)
	end
	session.currentOrder = nil
	if not alive(session) then
		return
	end

	local tip = math.random(1, 4)
	if session.data.upgrades.decor then
		tip = math.ceil(tip * 1.5)
	end
	local earned = info.price + tip
	session.data.coins += earned
	local server = session.servedBy
	effectAll(session, "popup", "+" .. earned .. " coins" .. ((#session.players > 1 and server) and ("  ·  served by " .. server.DisplayName) or ""))
	setObjective(session, "Waiting for the next customer...")

	CafeWorld.setBubble(npc, "thank you!")
	task.wait(0.8)
	CafeWorld.walkTo(npc, world.customerDoor, 14)
	npc:Destroy()
	task.wait(1)
end

local function runSpecialCustomer(session, special)
	local world = session.world
	local npc = CafeWorld.makeCharacter("???", "milo", world.customerDoor, Vector3.new(0, 0, -1), world.npcFolder)
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 7 -- walks in slowly...
	end
	CafeWorld.walkTo(npc, world.customerSpot, 18)
	CafeWorld.face(npc, Vector3.new(0, 0, -1))
	CafeWorld.setBubble(npc, "...")
	setObjective(session, "A customer is waiting...")
	runDialogue(session, special.lines)
	CafeWorld.setBubble(npc, "")
	if humanoid then
		humanoid.WalkSpeed = 13
	end
	CafeWorld.walkTo(npc, world.customerDoor, 14)
	npc:Destroy()
	task.wait(1)
end

---------------------------------------------------------------------
-- Days 1-5
---------------------------------------------------------------------

local function runDay(session)
	local d = session.data
	local dayInfo = StoryData.Days[d.day]

	effectAll(session, "lighting", dayInfo.mood)
	effectAll(session, "music", d.day >= 4 and "uneasy" or "cafe")
	for _, emitter in ipairs(session.world.rain) do
		emitter.Enabled = d.day >= 4
	end
	teleportAll(session, session.world.spawn)
	applyUpgrades(session)
	session.holding = {}
	setObjective(session, nil)
	effectAll(session, "fade", "in")
	effectAll(session, "title", { dayInfo.title, dayInfo.subtitle })
	task.wait(3)

	runDialogue(session, dayInfo.intro)

	session.shiftActive = true
	-- Theo chats while you work
	task.spawn(function()
		local index = 1
		task.wait(12)
		while alive(session) and session.shiftActive and dayInfo.chatter do
			if not session.inDialogue then
				CafeWorld.setBubble(session.world.theo, dayInfo.chatter[index])
				index = index % #dayInfo.chatter + 1
				task.wait(5)
				CafeWorld.setBubble(session.world.theo, nil)
			end
			task.wait(18)
		end
	end)
	local customers = dayInfo.customers + math.max(0, #session.players - 1)
	for i = 1, customers do
		if not alive(session) then
			return
		end
		if dayInfo.special and dayInfo.special.at == i then
			runSpecialCustomer(session, dayInfo.special)
		end
		serveCustomer(session)
	end
	session.shiftActive = false
	session.holding = {}
	if not alive(session) then
		return
	end

	setObjective(session, "Shift over")
	runDialogue(session, dayInfo.outro)
	if dayInfo.outroMood then
		effectAll(session, "lighting", dayInfo.outroMood)
	end

	d.day += 1
	saveIfSolo(session)

	if d.day <= 5 then
		effectAll(session, "fade", "out")
		task.wait(1.5)
	end
end

---------------------------------------------------------------------
-- Day 6: the escape
---------------------------------------------------------------------

local E = StoryData.Escape

local function connectBedroom(session)
	local prompts = session.world.bedroomPrompts
	local function handle(name, handler)
		prompts[name].Triggered:Connect(function(player)
			if inSession(session, player) and session.escape and not session.inDialogue then
				handler(session, player)
			end
		end)
	end

	handle("window", function()
		if session.escape.realized then
			whisperAll(session, "(It's just paint. There is no outside.)")
			return
		end
		runDialogue(session, E.window)
		effectAll(session, "lighting", "dark")
		effectAll(session, "music", "creepy")
		session.escape.realized = true
	end)
	handle("plushie", function(_, player)
		if session.escape.plushie then
			whisper(player, "(Just a bunny now.)")
			return
		end
		session.escape.plushie = true
		runDialogue(session, E.plushie)
	end)
	handle("polaroids", function()
		runDialogue(session, E.polaroids)
	end)
	handle("calendar", function()
		runDialogue(session, E.calendar)
		session.escape.code = true
	end)
	handle("drawer", function(_, player)
		if session.escape.key then
			whisper(player, "(The drawer is empty now.)")
		elseif session.escape.code then
			runDialogue(session, E.drawer)
			session.escape.key = true
			setObjective(session, "You have the key! Get to the door!")
		else
			runDialogue(session, E.drawerLocked)
		end
	end)
	handle("door", function()
		if session.escape.key then
			runDialogue(session, E.doorOpen)
			session.escape.out = true
		else
			runDialogue(session, E.doorLocked)
		end
	end)
end

local function setBedroomPrompts(session, enabled)
	for _, p in pairs(session.world.bedroomPrompts) do
		p.Enabled = enabled
	end
end

local function playEnding(session, endingId)
	local ending = StoryData.Endings[endingId]
	runDialogue(session, ending.lines)
	effectAll(session, "music", "ending")
	effectAll(session, "ending", { ending.kind, ending.title })
	for _, player in ipairs(session.players) do
		local profile = profiles[player]
		if profile then
			profile.endings[endingId] = true
			if session.mode == "solo" then
				profile.solo = nil -- story finished, next solo game starts fresh
			end
			saveProfile(player)
		end
	end
	session.finished = true
	for _, player in ipairs(session.players) do
		local reward = 25 + math.floor(session.data.coins / 5) + ((endingId == "good") and 25 or 0)
		task.delay(6, function()
			if player.Parent then
				addPetals(player, reward, "for finishing the story")
			end
		end)
	end
	task.wait(5)

	local stillReading = #session.players
	for _, player in ipairs(session.players) do
		local found = 0
		for _ in pairs(profiles[player] and profiles[player].endings or {}) do
			found += 1
		end
		task.spawn(function()
			runDialogue(session, {
				{ text = "Thank you for playing Mochi Moon Café." },
				{ text = "Endings found: " .. found .. "/" .. #StoryData.EndingOrder .. ". Your choices change the ending... try again?" },
			}, { player })
			stillReading -= 1
		end)
	end
	while alive(session) and stillReading > 0 do
		task.wait(0.3)
	end
end

local function runEscape(session)
	local d = session.data
	local world = session.world
	session.escape = {}
	session.currentOrder = nil
	session.holding = {}
	session.timer = nil

	effectAll(session, "fade", "out")
	effectAll(session, "music", "stop")
	task.wait(1)
	teleportAll(session, world.bedroomSpawn)
	effectAll(session, "lighting", "bedroom")
	task.wait(1.5)
	effectAll(session, "fade", "in")
	effectAll(session, "title", { E.title, E.subtitle })
	effectAll(session, "music", "cafe")
	for _, emitter in ipairs(world.rain) do
		emitter.Enabled = true
	end
	task.wait(3)

	runDialogue(session, E.wake)
	setObjective(session, "Get ready for work")
	world.bedroomPrompts.window.Enabled = true
	while alive(session) and not session.escape.realized do
		task.wait(0.2)
	end
	if not alive(session) then
		return
	end

	setBedroomPrompts(session, true)
	setObjective(session, "ESCAPE before Theo comes down! Search the room.")
	local timeLeft = (d.flags.necklace and 120 or 180) + (#session.players - 1) * 20
	for _, player in ipairs(session.players) do
		if profiles[player] and profiles[player].items.charm then
			-- Lucky Omamori
			timeLeft += 30
			whisperAll(session, player.DisplayName .. "'s lucky charm feels warm. (+30 seconds)")
			break
		end
	end
	local nextCall, callIndex = 20, 1
	while alive(session) and not session.escape.out and timeLeft > 0 do
		task.wait(1)
		if not session.inDialogue then
			timeLeft -= 1
			nextCall -= 1
			if nextCall <= 0 then
				whisperAll(session, E.theoCalls[callIndex])
				effectAll(session, "flicker")
				callIndex = callIndex % #E.theoCalls + 1
				nextCall = 25
			end
		end
		session.timer = timeLeft
		sendHUD(session)
	end
	setBedroomPrompts(session, false)
	session.timer = nil
	setObjective(session, nil)
	if not alive(session) then
		return
	end

	local endingId
	if session.escape.out then
		effectAll(session, "fade", "out")
		task.wait(1.2)
		teleportAll(session, world.outsideSpawn)
		effectAll(session, "lighting", "outside")
		effectAll(session, "music", "stop")
		if d.milo >= 3 then
			endingId = "good"
			local milo = CafeWorld.makeCharacter("Milo", "milo", world.miloSpot, Vector3.new(0, 0, 1), world.npcFolder)
			CafeWorld.anchor(milo, true)
		elseif d.flags.necklace then
			endingId = "tracked"
		else
			endingId = "escaped"
		end
		task.wait(1)
		effectAll(session, "fade", "in")
		task.wait(1)
	else
		endingId = "caught"
		effectAll(session, "lighting", "dark")
		effectAll(session, "music", "stop")
		local theo = CafeWorld.makeCharacter("Theo", "theo", world.bedroomDoorSpot, Vector3.new(0, 0, -1), world.npcFolder)
		CafeWorld.anchor(theo, true)
		CafeWorld.setBubble(theo, "found you")
	end

	playEnding(session, endingId)
end

---------------------------------------------------------------------
-- Starting and ending sessions
---------------------------------------------------------------------

local function returnToLobby(player)
	sessionOf[player] = nil
	teleportPlayer(player, LobbyWorld.spawn)
	HUDRemote:FireClient(player, { hidden = true })
	EffectRemote:FireClient(player, "lighting", "lobby")
	sendProfile(player)
end

local function endSession(session)
	if session.ended then
		return
	end
	session.ended = true
	for _, player in ipairs(session.players) do
		if player.Parent and sessionOf[player] == session then
			returnToLobby(player)
			EffectRemote:FireClient(player, "title_screen")
		end
	end
	session.players = {}
	CafeWorld.destroy(session.world)
	table.insert(freeSlots, session.slot)
end

local function runSession(session)
	local ok, err = pcall(function()
		while alive(session) do
			if session.data.day <= 5 then
				runDay(session)
			else
				runEscape(session)
				break
			end
		end
	end)
	if not ok then
		warn("[MochiMoon] Something broke in the game:", err)
	end
	if alive(session) and session.mode == "solo" and not session.finished then
		saveIfSolo(session)
	end
	endSession(session)
end

local function startSession(members, mode)
	local players = {}
	for _, player in ipairs(members) do
		if player.Parent and not sessionOf[player] and not starting[player] then
			table.insert(players, player)
			starting[player] = true
			EffectRemote:FireClient(player, "loading")
			LobbyRemote:FireClient(player, nil)
		end
	end
	if #players == 0 then
		return
	end

	local data
	if mode == "solo" then
		local profile = profiles[players[1]]
		profile.solo = profile.solo or newGameData()
		data = profile.solo
	else
		data = newGameData()
	end

	local slot = table.remove(freeSlots)
	if not slot then
		nextSlot += 1
		slot = nextSlot
	end

	local session = {
		players = players,
		mode = mode,
		data = data,
		slot = slot,
		holding = {},
		inDialogue = false,
	}
	session.world = CafeWorld.create(StoryData, slot)
	connectCafe(session)
	connectBedroom(session)

	-- remove anyone who left while it was loading
	for i = #players, 1, -1 do
		starting[players[i]] = nil
		if players[i].Parent then
			sessionOf[players[i]] = session
		else
			table.remove(players, i)
		end
	end
	print("[MochiMoon] Started a " .. mode .. " game for " .. #players .. " player(s) in world #" .. slot)
	task.spawn(runSession, session)
end

MenuRemote.OnServerEvent:Connect(function(player, action, newGame)
	if sessionOf[player] or starting[player] then
		return
	end
	if action == "solo" then
		local profile = profiles[player]
		if not profile then
			return
		end
		if newGame == true then
			profile.solo = nil
		end
		startSession({ player }, "solo")
	end
end)

---------------------------------------------------------------------
-- Lobby: party cafés with countdowns
---------------------------------------------------------------------

local COUNTDOWN = 30
local FULL_COUNTDOWN = 5

local function isInside(zone, position)
	local localPos = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z
end

for _, hut in ipairs(LobbyWorld.huts) do
	hut.members = {}
end
local hutOf = {} -- player -> hut they're waiting in

task.spawn(function()
	while true do
		local dt = task.wait(0.5)
		local seen = {}
		for _, hut in ipairs(LobbyWorld.huts) do
			local inside, full = {}, {}
			for _, player in ipairs(Players:GetPlayers()) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root and not sessionOf[player] and not starting[player] and isInside(hut.zone, root.Position) then
					if #inside < hut.capacity then
						table.insert(inside, player)
					else
						table.insert(full, player)
					end
				end
			end

			local someoneNew = false
			local members = {}
			for _, player in ipairs(inside) do
				members[player] = true
				if not hut.members[player] then
					someoneNew = true
				end
			end
			hut.members = members

			local count = #inside
			if count == 0 then
				hut.countdown = nil
			else
				if someoneNew or not hut.countdown then
					hut.countdown = COUNTDOWN -- a friend joined: restart the timer
				end
				if count >= hut.capacity then
					hut.countdown = math.min(hut.countdown, FULL_COUNTDOWN)
				end
				hut.countdown -= dt
			end

			local secondsLeft = hut.countdown and math.max(0, math.ceil(hut.countdown)) or nil
			hut.status.Text = count .. " / " .. hut.capacity .. (secondsLeft and ("   ·   leaving in " .. secondsLeft) or "")
			for _, player in ipairs(inside) do
				seen[player] = true
				hutOf[player] = hut
				LobbyRemote:FireClient(player, { capacity = hut.capacity, count = count, countdown = secondsLeft })
			end
			for _, player in ipairs(full) do
				seen[player] = true
				hutOf[player] = hut
				LobbyRemote:FireClient(player, { capacity = hut.capacity, count = count, full = true })
			end

			if hut.countdown and hut.countdown <= 0 then
				hut.countdown = nil
				hut.members = {}
				for _, player in ipairs(inside) do
					hutOf[player] = nil
				end
				task.spawn(startSession, inside, "party")
			end
		end
		for player in pairs(hutOf) do
			if not seen[player] then
				hutOf[player] = nil
				if player.Parent then
					LobbyRemote:FireClient(player, nil)
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- Players joining / leaving
---------------------------------------------------------------------

local function onPlayerAdded(player)
	print("[MochiMoon] " .. player.Name .. " joined!")
	profiles[player] = loadProfile(player)
	playerArea[player] = LobbyWorld.spawn
	-- First person everywhere
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	player.CameraMaxZoomDistance = 0.5

	local stats = Build.make("Folder", { Name = "leaderstats" }, player)
	Build.make("IntValue", { Name = "Petals", Value = profiles[player].petals }, stats)
	checkPasses(player)

	local function onCharacter(character)
		local area = playerArea[player]
		character:WaitForChild("HumanoidRootPart", 5)
		character:WaitForChild("Head", 5)
		if area then
			task.wait(0.1)
			character:PivotTo(area)
		end
		task.wait(0.5) -- let the new Backpack settle first
		giveItems(player)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	sendProfile(player)
	EffectRemote:FireClient(player, "petals", profiles[player].petals)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local session = sessionOf[player]
	if session then
		local index = table.find(session.players, player)
		if index then
			table.remove(session.players, index)
		end
		session.holding[player] = nil
		if session.mode == "solo" and not session.finished and profiles[player] then
			profiles[player].solo = session.data -- saved just below
		end
		sessionOf[player] = nil
	end
	saveProfile(player)
	profiles[player] = nil
	playerArea[player] = nil
	hutOf[player] = nil
	starting[player] = nil
	petalTimes[player] = nil
	fortuneCooldown[player] = nil
end)

game:BindToClose(function()
	for player in pairs(profiles) do
		saveProfile(player)
	end
end)

print("[MochiMoon] Server ready!")
