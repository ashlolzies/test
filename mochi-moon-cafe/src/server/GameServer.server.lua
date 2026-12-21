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
local People = require(script.Parent:WaitForChild("People")) --@inline server/People.lua
local CafeWorld = require(script.Parent:WaitForChild("CafeWorld")) --@inline server/CafeWorld.lua
local Lobby = require(script.Parent:WaitForChild("Lobby")) --@inline server/Lobby.lua
local Config = require(script.Parent:WaitForChild("Config")) --@inline server/Config.lua

-- the one font for world signs (Config.FONTS.signs)
do
	local ok, font = pcall(function()
		return Font.fromEnum(Enum.Font[Config.FONTS.signs])
	end)
	if ok and font then
		Build.SIGN_FONT = font
		print("[MochiMoon] Sign font: " .. Config.FONTS.signs)
	else
		warn("[MochiMoon] Sign font '" .. tostring(Config.FONTS and Config.FONTS.signs) .. "' is not a Roblox font, using PatrickHand")
	end
end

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

-- The Remotes come FIRST, so every screen can find the server even if a part
-- of the lobby fails to build.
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
print("[MochiMoon] Remotes ready")

local LobbyWorld
do
	local ok, result = pcall(Lobby.build, StoryData, Config)
	if ok and result then
		LobbyWorld = result
		print("[MochiMoon] Lobby built!")
	else
		warn("[MochiMoon] FAILED: the lobby did not finish building: " .. tostring(result))
		LobbyWorld = { snacks = {}, petals = {}, huts = {}, arcade = {}, people = {}, spawn = CFrame.new(0, 5, 115) }
	end
end
do
	local ok, err = pcall(Lobby.animateKoi, LobbyWorld)
	if not ok then
		warn("[MochiMoon] FAILED: koi animation: " .. tostring(err))
	end
end

-- Connects a lobby prompt. If that part of the lobby is missing, it says so
-- and carries on (instead of stopping the whole server).
local function onPrompt(prompt, name, handler)
	if prompt == false then
		return -- nothing to connect, on purpose
	end
	if not prompt then
		warn("[MochiMoon] FAILED: no '" .. name .. "' prompt in the lobby, so it won't do anything")
		return
	end
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(handler, player)
		if not ok then
			warn("[MochiMoon] FAILED: " .. name .. " (pressed by " .. player.Name .. "): " .. tostring(err))
		end
	end)
end


-- Your pictures (Config.ART) are shared with every player's screen from here
do
	local art = Instance.new("Folder")
	art.Name = "MochiArt"
	for key, id in pairs(Config.ART) do
		-- "rbxassetid://123" and "123" both work: only the number is shared
		local number = tostring(id or ""):match("%d+") or ""
		art:SetAttribute(key, number)
	end
	art.Parent = ReplicatedStorage
	-- the handwritten sign font (Config.FONTS.signs), for the two choice signs on the screen
	ReplicatedStorage:SetAttribute("MochiSignFont", Config.FONTS and Config.FONTS.signs or "PatrickHand")
end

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

local profiles = {} -- player -> everything we remember about them
local checkGroup, rewardsReady -- (written further down)
local arcadeTimes, talkIndex = {}, {}

local SAVED_FIELDS = { "solo", "endings", "petals", "items", "playtime", "longestRun", "spent", "revives", "daily", "claimed", "chapters", "settings", "arcadeBest", "fortuneDay" }

local function newProfile()
	return {
		solo = nil,
		endings = {},
		petals = 0,
		items = {},
		passes = {},
		playtime = 0, -- seconds
		longestRun = 0, -- seconds, the longest single game
		spent = 0, -- Robux spent on passes + donations
		revives = 0,
		daily = { day = 0, streak = 0 },
		claimed = {}, -- reward id -> true
		chapters = 0, -- chapters finished
		settings = { music = 0.6, sfx = 0.8, bob = true, textSpeed = "normal" },
		arcadeBest = 0,
		fortuneDay = 0,
	}
end

local function loadProfile(player)
	local profile = newProfile()
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			for _, key in ipairs(SAVED_FIELDS) do
				if saved[key] ~= nil then
					if type(profile[key]) == "table" and type(saved[key]) == "table" and key == "settings" then
						for k, v in pairs(saved[key]) do
							profile.settings[k] = v
						end
					else
						profile[key] = saved[key]
					end
				end
			end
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
	local data = {}
	for _, key in ipairs(SAVED_FIELDS) do
		data[key] = profile[key]
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, data)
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
		settings = profile.settings,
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

-- (There's no leaderboard list in the corner any more: petals show in the menus.)
local function updateLeaderstats(_player) end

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
	tool:SetAttribute("LobbySnack", true)
	SNACK_LOOKS[item](tool)
	-- each click is one bite (or sip): the screen plays the animation and shows "nom"
	local BITES = 3
	local bites = BITES
	local busyUntil = 0
	local drink = item == "Ramune"
	tool.Activated:Connect(function()
		if os.clock() < busyUntil or bites <= 0 then
			return
		end
		busyUntil = os.clock() + 1.8
		bites -= 1
		EffectRemote:FireClient(player, "eat", { item = item, drink = drink, left = bites, total = BITES })
		if bites <= 0 then
			print("[MochiMoon] " .. player.Name .. " finished their " .. item)
			task.delay(1.8, function()
				tool:Destroy() -- gone from the hotbar once it is finished
				whisper(player, drink and "Empty bottle. The marble rattles." or "That was delicious.")
			end)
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
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(passId, Enum.InfoType.GamePass)
			end)
			if ok and info and info.PriceInRobux then
				profiles[player].spent += info.PriceInRobux
				saveProfile(player)
			end
			EffectRemote:FireClient(player, "popup", "Thank you for supporting the café!")
		end
	end
end)

-- Lobby activities
onPrompt(LobbyWorld.shopPrompt, "shopPrompt", function(player)
	if profiles[player] then
		EffectRemote:FireClient(player, "shop", shopState(player))
	end
end)

onPrompt(LobbyWorld.premiumPrompt, "premiumPrompt", function(player)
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

for _, snack in ipairs(LobbyWorld.snacks or {}) do
	snack.prompt.Triggered:Connect(function(player)
		giveSnack(player, snack.item)
	end)
end

-- One free fortune a day from the slip rack at Madame Lune's tent.
-- Your hands pick the slip up, unfold it and bring it up to read.
onPrompt(LobbyWorld.fortunePrompt, "fortunePrompt", function(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local day = math.floor(os.time() / 86400)
	print("[MochiMoon] Fortune rack: " .. player.Name .. (profile.fortuneDay == day and " already took today's fortune" or " takes a fortune"))
	if profile.fortuneDay == day then
		lobbyTalk(player, {
			{ speaker = "Madame Lune", text = "One fortune a day, dear. The cards need their sleep. Come back tomorrow." },
		})
		return
	end
	profile.fortuneDay = day
	local list = StoryData.Fortunes
	-- the three strange ones only come up now and then
	local pick = list[math.random(#list)]
	if pick.odd and math.random() < 0.5 then
		pick = list[math.random(#list)]
	end
	print("[MochiMoon] Fortune for " .. player.Name .. ": " .. pick.text .. (pick.odd and " (one of the strange ones)" or ""))
	lobbyTalk(player, {
		{ speaker = "Madame Lune", text = "Pick a slip, any slip. No peeking first." },
		{ text = "You take a folded slip from the rack and open it.", read = { kind = "fortune", title = pick.title, body = pick.text } },
		{ speaker = "Madame Lune", text = pick.odd and "...Hm. Keep that one somewhere safe." or "Lovely. Keep it in your pocket." },
	})
	saveProfile(player)
end)


local bellBusy = false
local function swingBell()
	if bellBusy then
		return false
	end
	bellBusy = true
	local bell = LobbyWorld.bell
	local start = bell.CFrame
	for i = 1, 6 do
		bell.CFrame = start * CFrame.Angles(0, 0, math.rad(((i % 2 == 0) and 1 or -1) * (14 - i * 2)))
		task.wait(0.12)
	end
	bell.CFrame = start
	bellBusy = false
	return true
end
onPrompt(LobbyWorld.bellPrompt, "bellPrompt", function(player)
	if not bellBusy then
		task.spawn(swingBell)
		whisper(player, "The bell rings softly. You make a wish.")
	end
end)

-- Feeding the koi: your hands toss a pinch of food, then the koi come up for it
local koiCooldown = {}
onPrompt(LobbyWorld.koiPrompt, "koiPrompt", function(player)
	if koiCooldown[player] and os.clock() - koiCooldown[player] < 8 then
		whisper(player, "The koi are still chewing. Give them a moment.")
		return
	end
	koiCooldown[player] = os.clock()
	EffectRemote:FireClient(player, "koiFeed")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	-- the food lands a few studs in front of you, on the water
	local spot = LobbyWorld.dockSpot
	if root then
		local ahead = root.Position + root.CFrame.LookVector * 6
		spot = Vector3.new(ahead.X, LobbyWorld.waterLevel, ahead.Z)
		if (spot - LobbyWorld.pondCenter).Magnitude > 16 then
			spot = Vector3.new(LobbyWorld.dockSpot.X, LobbyWorld.waterLevel, LobbyWorld.dockSpot.Z)
		end
	end
	task.delay(1.4, function()
		Lobby.feedKoi(LobbyWorld, spot)
	end)
end)

onPrompt(LobbyWorld.noticePrompt, "noticePrompt", function(player)
	local lines = {}
	for _, notice in ipairs(StoryData.Notices) do
		local body = string.gsub(notice.body, "\n", " ")
		table.insert(lines, { speaker = "Note", text = notice.title .. ": " .. body, read = { kind = (notice.title == "MISSING" or notice.title == "LOST CAT") and "flyer" or "note", title = notice.title, body = body } })
	end
	table.insert(lines, { speaker = "You", text = "(The missing poster is new. The tape is still shiny.)" })
	lobbyTalk(player, lines)
end)

-- Collecting petals: each one comes back for you after a minute
local petalTimes = {} -- player -> { [petal] = time collected }
for _, petal in ipairs(LobbyWorld.petals or {}) do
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
	local orders = {}
	for _, entry in ipairs(session.queue or {}) do
		if not entry.served then
			local info = StoryData.Menu[entry.order]
			table.insert(orders, { label = info and info.label or entry.order, name = entry.name })
		end
	end
	for _, player in ipairs(session.players) do
		local holding = session.holding[player] and StoryData.Menu[session.holding[player]]
		HUDRemote:FireClient(player, {
			coins = d.coins,
			day = d.day,
			orders = orders,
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
			-- stand up first, or the seat drags you back
			local weld = humanoid.SeatPart:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
			humanoid.Sit = false
			task.wait()
		end
		character:PivotTo(cframe)
	end
end

-- Lobby snacks stay in the lobby: they are put away when you go to the café
-- and handed back when you come home.
local stashedSnacks = {} -- player -> { tools }
local function stashSnacks(player)
	local list = stashedSnacks[player] or {}
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:UnequipTools()
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, holder in ipairs({ backpack, character }) do
		if holder then
			for _, tool in ipairs(holder:GetChildren()) do
				if tool:IsA("Tool") and tool:GetAttribute("LobbySnack") then
					tool.Parent = nil
					table.insert(list, tool)
				end
			end
		end
	end
	stashedSnacks[player] = list
	if #list > 0 then
		print("[MochiMoon] Put away " .. #list .. " lobby snack(s) for " .. player.Name)
	end
end
local function unstashSnacks(player)
	local list = stashedSnacks[player]
	stashedSnacks[player] = nil
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not list or not backpack then
		return
	end
	for _, tool in ipairs(list) do
		tool.Parent = backpack
	end
	if #list > 0 then
		print("[MochiMoon] Gave back " .. #list .. " lobby snack(s) to " .. player.Name)
	end
end
Players.PlayerRemoving:Connect(function(player)
	stashedSnacks[player] = nil
end)

local function teleportAll(session, cframe)
	local count = #session.players
	print("[MochiMoon] Teleporting " .. count .. " player(s) to café world #" .. tostring(session.slot))
	for i, player in ipairs(session.players) do
		local sideways = (i - (count + 1) / 2) * 3.5
		stashSnacks(player)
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
	local out = { speaker = line.speaker, text = line.text, effect = line.effect, read = line.read }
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
		if not inSession(session, player) or busy[player] then
			return
		end
		local holding = session.holding[player]
		local waiting = {}
		for _, entry in ipairs(session.queue or {}) do
			if not entry.served then
				table.insert(waiting, entry)
			end
		end
		if #waiting == 0 then
			return
		end
		local match
		for _, entry in ipairs(waiting) do
			if entry.order == holding then
				match = entry
				break
			end
		end
		if match then
			if not useHands(player, "serve", StoryData.Menu[match.order]) or match.served or session.holding[player] ~= holding then
				return
			end
			print("[MochiMoon] " .. player.Name .. " served " .. match.order .. " to " .. match.name)
			session.holding[player] = nil
			match.servedBy = player
			match.served = true
			sendHUD(session)
		elseif holding then
			whisper(player, "Nobody ordered that. Check your tickets.")
		else
			whisper(player, "Make an order first at a station behind the counter!")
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

-- Three spots at the counter, then a short line behind them (in the aisle,
-- well inside the café so nobody ever waits in the doorway).
local SPOT_OFFSETS = {
	Vector3.new(0, 0, 0), Vector3.new(-5.5, 0, 0), Vector3.new(5.5, 0, 0), -- at the counter
	Vector3.new(-1.5, 0, 5), Vector3.new(-1.5, 0, 9), -- the line
}
local COUNTER_COUNT = 3

local function spotTaken(session, index)
	for _, entry in ipairs(session.queue) do
		if entry.spot == index then
			return true
		end
	end
	return false
end

local function freeSpot(session)
	for index = 1, #SPOT_OFFSETS do
		if not spotTaken(session, index) then
			return index
		end
	end
	return nil
end

-- when a counter spot opens, the first person in line steps up (and the line moves forward)
local function moveLineUp(session)
	for index = 1, #SPOT_OFFSETS do
		if not spotTaken(session, index) then
			local nextUp
			for _, entry in ipairs(session.queue) do
				if entry.spot > index and not entry.served and (not nextUp or entry.spot < nextUp.spot) then
					nextUp = entry
				end
			end
			if nextUp then
				print("[MochiMoon] " .. nextUp.name .. " moves up the line to spot " .. index)
				nextUp.spot = index
			end
		end
	end
end

local function runCustomer(session, entry)
	local world = session.world
	local info = StoryData.Menu[entry.order]
	local npc = CafeWorld.makeCharacter(entry.name, "customer", world.customerDoor, Vector3.new(0, 0, -1), world.npcFolder)
	entry.npc = npc
	CafeWorld.setBubble(npc, info.label)
	local standingAt = nil
	while alive(session) and not entry.served do
		if standingAt ~= entry.spot then
			standingAt = entry.spot
			CafeWorld.walkTo(npc, world.customerSpot + SPOT_OFFSETS[standingAt], 30)
			CafeWorld.face(npc, Vector3.new(0, 0, -1))
		end
		task.wait(0.2)
	end
	if not alive(session) then
		return
	end

	local tip = math.random(1, 4)
	if session.data.upgrades.decor then
		tip = math.ceil(tip * 1.5)
	end
	local earned = info.price + tip
	session.data.coins += earned
	local server = entry.servedBy
	effectAll(session, "popup", "+" .. earned .. " coins" .. ((#session.players > 1 and server) and ("  ·  served by " .. server.DisplayName) or ""))

	CafeWorld.setBubble(npc, "thank you!")
	task.wait(0.8)
	local index = table.find(session.queue, entry)
	if index then
		table.remove(session.queue, index)
	end
	moveLineUp(session)
	sendHUD(session)
	CafeWorld.setBubble(npc, nil)
	CafeWorld.walkTo(npc, world.customerDoor, 30)
	npc:Destroy()
end

local function addCustomer(session)
	local items = availableItems(session)
	local entry = {
		order = items[math.random(#items)],
		name = CUSTOMER_NAMES[math.random(#CUSTOMER_NAMES)],
		spot = freeSpot(session),
		served = false,
	}
	table.insert(session.queue, entry)
	print("[MochiMoon] Customer " .. entry.name .. " ordered " .. entry.order)
	sendHUD(session)
	task.spawn(function()
		local ok, err = pcall(runCustomer, session, entry)
		if not ok then
			warn("[MochiMoon] Customer FAILED: " .. tostring(err))
			local index = table.find(session.queue, entry)
			if index then
				table.remove(session.queue, index)
			end
		end
	end)
	return entry
end

local function runSpecialCustomer(session, special)
	local world = session.world
	local npc = CafeWorld.makeCharacter("???", "hooded", world.customerDoor, Vector3.new(0, 0, -1), world.npcFolder)
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 7 -- walks in slowly...
	end
	CafeWorld.walkTo(npc, world.customerSpot, 30)
	CafeWorld.face(npc, Vector3.new(0, 0, -1))
	CafeWorld.setBubble(npc, "...")
	runDialogue(session, special.lines)
	CafeWorld.setBubble(npc, "")
	if humanoid then
		humanoid.WalkSpeed = 13
	end
	CafeWorld.walkTo(npc, world.customerDoor, 30)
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
	session.queue = {}
	setObjective(session, nil) -- the order tickets on the side say what to do
	for i = 1, customers do
		if not alive(session) then
			return
		end
		if dayInfo.special and dayInfo.special.at == i then
			-- the strange visitor comes in when the café is quiet
			while alive(session) and #session.queue > 0 do
				task.wait(0.3)
			end
			if not alive(session) then
				return
			end
			runSpecialCustomer(session, dayInfo.special)
		end
		while alive(session) and not freeSpot(session) do
			task.wait(0.3)
		end
		if not alive(session) then
			return
		end
		addCustomer(session)
		-- the next one wanders in a little later (sooner if the counter is empty)
		local gap = math.random(9, 15)
		local waited = 0
		while alive(session) and waited < gap and #session.queue > 0 do
			waited += task.wait(0.3)
		end
		task.wait(1)
	end
	while alive(session) and #session.queue > 0 do
		task.wait(0.3)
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
	for _, player in ipairs(session.players) do
		local profile = profiles[player]
		if profile then
			profile.endings[endingId] = true
			profile.chapters = math.max(profile.chapters, 1)
			if session.mode == "solo" then
				profile.solo = nil -- story finished, next solo game starts fresh
			end
			saveProfile(player)
		end
	end
	session.finished = true

	-- the full-screen ending card; wait until everyone presses Continue (or 40s)
	dialogueCounter += 1
	local id = dialogueCounter
	local responses = {}
	pendingDialogues[id] = responses
	local card = {
		id = id,
		kind = ending.kind,
		title = ending.title,
		number = table.find(StoryData.EndingOrder, endingId) or 1,
		total = #StoryData.EndingOrder,
		line = ending.line or "",
	}
	print("[MochiMoon] Showing ending card: " .. ending.title .. " (" .. card.number .. " of " .. card.total .. ")")
	effectAll(session, "ending", card)
	local waited = 0
	while waited < 40 do
		local everyone = true
		for _, player in ipairs(session.players) do
			if player.Parent and responses[player] == nil then
				everyone = false
			end
		end
		if everyone then
			break
		end
		waited += task.wait(0.3)
	end
	pendingDialogues[id] = nil
	for _, player in ipairs(session.players) do
		if player.Parent then
			EffectRemote:FireClient(player, "rewardsDot", true)
		end
	end
end

local function runEscape(session)
	local d = session.data
	local world = session.world
	session.escape = {}
	session.queue = {}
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

local function recordRun(player, session)
	local profile = profiles[player]
	if profile and session and session.startedAt then
		profile.longestRun = math.max(profile.longestRun, math.floor(os.clock() - session.startedAt))
	end
end

local function returnToLobby(player)
	recordRun(player, sessionOf[player])
	sessionOf[player] = nil
	teleportPlayer(player, LobbyWorld.spawn)
	unstashSnacks(player)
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
	session.startedAt = os.clock()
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

local MenuActions = {} -- filled in below (rewards, profile, settings...)
MenuRemote.OnServerEvent:Connect(function(player, action, arg)
	local handler = MenuActions[action]
	if handler and profiles[player] then
		handler(player, arg)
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

for _, hut in ipairs(LobbyWorld.huts or {}) do
	hut.members = {}
end
local hutOf = {} -- player -> hut they're waiting in

task.spawn(function()
	while true do
		local dt = task.wait(0.5)
		local seen = {}
		for _, hut in ipairs(LobbyWorld.huts or {}) do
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
					print("[MochiMoon] " .. player.Name .. " joined waiting room: Table for " .. hut.capacity .. " (" .. #inside .. " inside, countdown " .. COUNTDOWN .. "s)")
				end
			end
			for player in pairs(hut.members) do
				if not members[player] then
					print("[MochiMoon] " .. player.Name .. " left waiting room: Table for " .. hut.capacity)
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
				print("[MochiMoon] Countdown finished at Table for " .. hut.capacity .. ": starting the café for " .. #inside .. " player(s)")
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
-- Lobby people, rewards, profile, settings, leaderboards, donations, arcade
---------------------------------------------------------------------

-- Talking to lobby people: each talk gives the next set of lines
for id, person in pairs(LobbyWorld.people or {}) do
	local info = StoryData.LobbyPeople[id]
	local homeFacing = person.spec.facing
	-- (some people, like Madame Lune, have no Talk prompt of their own)
	onPrompt(person.prompt or false, "talk to " .. id, function(player)
		if not info or not profiles[player] then
			return
		end
		talkIndex[player] = talkIndex[player] or {}
		local index = talkIndex[player][id] or 1
		talkIndex[player][id] = (index % #info.talk) + 1
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		person.busy = true
		if root then
			People.faceTowards(person, root.Position)
		end
		lobbyTalk(player, info.talk[index])
		task.delay(7, function()
			person.busy = false
			if person.root.Anchored then
				People.faceTowards(person, homeFacing)
			end
		end)
	end)
end

-- Grandma Ume rings the shrine bell every so often (the client animates her arm)
task.spawn(function()
	local ume = LobbyWorld.people and LobbyWorld.people.ume
	while ume and ume.model.Parent do
		task.wait(16 + math.random() * 6)
		if not ume.busy and not bellBusy then
			ume.model:SetAttribute("RingAt", workspace:GetServerTimeNow())
			task.wait(0.55)
			swingBell()
		end
	end
end)

-- The temari ball comes home if it gets kicked too far
task.spawn(function()
	local ball = LobbyWorld.ball
	while ball and ball.part.Parent do
		task.wait(8)
		if (ball.part.Position - ball.home).Magnitude > 70 or ball.part.Position.Y < -20 then
			ball.part.AssemblyLinearVelocity = Vector3.zero
			ball.part.AssemblyAngularVelocity = Vector3.zero
			ball.part.CFrame = CFrame.new(ball.home)
		end
	end
end)

-- Group ----------------------------------------------------------------
checkGroup = function(player)
	local profile = profiles[player]
	if not profile or Config.GROUP_ID == 0 then
		return false
	end
	local ok, inGroup = pcall(function()
		return player:IsInGroup(Config.GROUP_ID)
	end)
	profile.inGroup = ok and inGroup or false
	return profile.inGroup
end

-- Daily ----------------------------------------------------------------
local function today()
	return math.floor(os.time() / 86400)
end

local function dailyInfo(profile)
	local day = today()
	local ready = profile.daily.day ~= day
	local streak = profile.daily.streak
	if ready then
		streak = (profile.daily.day == day - 1) and streak + 1 or 1
	end
	local index = ((math.max(streak, 1) - 1) % #Config.DAILY) + 1
	return { ready = ready, streak = math.max(streak, 1), index = index, amounts = Config.DAILY }
end

-- Reward list ------------------------------------------------------------
local function countEndings(profile)
	local found = 0
	for _ in pairs(profile.endings) do
		found += 1
	end
	return found
end

local function rewardList(profile)
	local list = {}
	-- group
	table.insert(list, {
		id = "group",
		title = "Join the group",
		prize = Config.GROUP_REVIVES .. " revives",
		progress = (Config.GROUP_ID == 0) and "coming soon" or (profile.inGroup and "joined" or "not joined yet"),
		ready = Config.GROUP_ID ~= 0 and profile.inGroup == true,
		claimed = profile.claimed.group == true,
		revives = Config.GROUP_REVIVES,
	})
	local minutes = math.floor(profile.playtime / 60)
	for _, reward in ipairs(Config.PLAYTIME_REWARDS) do
		table.insert(list, {
			id = reward.id,
			title = reward.label,
			prize = reward.petals and (reward.petals .. " petals") or (reward.revives .. " revive" .. (reward.revives == 1 and "" or "s")),
			progress = math.min(minutes, reward.minutes) .. " / " .. reward.minutes .. " min",
			ready = minutes >= reward.minutes,
			claimed = profile.claimed[reward.id] == true,
			petals = reward.petals,
			revives = reward.revives,
		})
	end
	local found = countEndings(profile)
	for _, reward in ipairs(Config.ENDING_REWARDS) do
		local done, progress
		if reward.ending then
			done = profile.endings[reward.ending] == true
			progress = done and "found" or "not found yet"
		else
			done = found >= reward.endings
			progress = math.min(found, reward.endings) .. " / " .. reward.endings
		end
		table.insert(list, {
			id = reward.id,
			title = reward.label,
			prize = reward.petals and (reward.petals .. " petals") or (reward.revives .. " revive" .. (reward.revives == 1 and "" or "s")),
			progress = progress,
			ready = done,
			claimed = profile.claimed[reward.id] == true,
			petals = reward.petals,
			revives = reward.revives,
		})
	end
	return list
end

rewardsReady = function(player)
	local profile = profiles[player]
	if not profile then
		return false
	end
	if dailyInfo(profile).ready then
		return true
	end
	for _, reward in ipairs(rewardList(profile)) do
		if reward.ready and not reward.claimed then
			return true
		end
	end
	return false
end

local function sendRewards(player)
	local profile = profiles[player]
	local list = rewardList(profile)
	for _, reward in ipairs(list) do
		reward.petals, reward.revives = nil, nil -- the screen only needs the text
	end
	EffectRemote:FireClient(player, "rewards", {
		petals = profile.petals,
		revives = profile.revives,
		daily = dailyInfo(profile),
		list = list,
	})
	EffectRemote:FireClient(player, "rewardsDot", rewardsReady(player))
end

MenuActions.rewards = function(player)
	checkGroup(player)
	sendRewards(player)
end

MenuActions.claim = function(player, id)
	local profile = profiles[player]
	if id == "daily" then
		local info = dailyInfo(profile)
		if info.ready then
			profile.daily = { day = today(), streak = info.streak }
			addPetals(player, Config.DAILY[info.index], "daily reward, day " .. info.streak)
			saveProfile(player)
		end
	elseif type(id) == "string" then
		if id == "group" then
			checkGroup(player)
		end
		for _, reward in ipairs(rewardList(profile)) do
			if reward.id == id and reward.ready and not reward.claimed then
				profile.claimed[id] = true
				if reward.petals then
					addPetals(player, reward.petals, reward.title)
				end
				if reward.revives then
					profile.revives += reward.revives
					EffectRemote:FireClient(player, "popup", "+" .. reward.revives .. " revive" .. (reward.revives == 1 and "" or "s"))
				end
				saveProfile(player)
			end
		end
	end
	sendRewards(player)
end

-- Profile + endings ------------------------------------------------------
local function sendProfileData(player)
	local profile = profiles[player]
	local endings = {}
	for _, id in ipairs(StoryData.EndingOrder) do
		local ending = StoryData.Endings[id]
		local found = profile.endings[id] == true
		table.insert(endings, { found = found, title = found and ending.title or "???", kind = found and ending.kind or "Not found yet" })
	end
	EffectRemote:FireClient(player, "profileData", {
		name = player.DisplayName,
		playtime = profile.playtime,
		chapters = profile.chapters,
		totalChapters = 1,
		endingsFound = countEndings(profile),
		totalEndings = #StoryData.EndingOrder,
		endings = endings,
		longestRun = profile.longestRun,
		petals = profile.petals,
		revives = profile.revives,
		arcadeBest = profile.arcadeBest,
	})
end
MenuActions.profile = sendProfileData

-- Settings ---------------------------------------------------------------
local TEXT_SPEEDS = { slow = true, normal = true, fast = true }
MenuActions.settings = function(player, new)
	local profile = profiles[player]
	if type(new) ~= "table" then
		return
	end
	local settings = profile.settings
	if type(new.music) == "number" then
		settings.music = math.clamp(new.music, 0, 1)
	end
	if type(new.sfx) == "number" then
		settings.sfx = math.clamp(new.sfx, 0, 1)
	end
	if type(new.bob) == "boolean" then
		settings.bob = new.bob
	end
	if TEXT_SPEEDS[new.textSpeed] then
		settings.textSpeed = new.textSpeed
	end
	profile.settingsDirty = true -- saved with the next autosave
end

-- Donations ----------------------------------------------------------------
onPrompt(LobbyWorld.donatePrompt, "donatePrompt", function(player)
	local options = {}
	for i, donation in ipairs(Config.DONATIONS) do
		table.insert(options, { index = i, robux = donation.robux, ready = donation.id ~= 0 })
	end
	EffectRemote:FireClient(player, "donate", options)
end)

MenuActions.donate = function(player, index)
	local donation = type(index) == "number" and Config.DONATIONS[index]
	if not donation then
		return
	end
	if donation.id == 0 then
		whisper(player, "Donations are coming soon. Thank you for wanting to help!")
		return
	end
	MarketplaceService:PromptProductPurchase(player, donation.id)
end

MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not profiles[player] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, donation in ipairs(Config.DONATIONS) do
		if donation.id ~= 0 and donation.id == receipt.ProductId then
			profiles[player].spent += receipt.CurrencySpent or donation.robux
			saveProfile(player)
			EffectRemote:FireClient(player, "popup", "Thank you! Pip lights a new lantern for you.")
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Arcade: Mochi Catch ------------------------------------------------------
local arcadeRecord = { name = nil, score = 0 }
for _, cabinet in ipairs(LobbyWorld.arcade or {}) do
	cabinet.prompt.Triggered:Connect(function(player)
		local last = arcadeTimes[player]
		if last and os.clock() - last < 25 then
			return
		end
		arcadeTimes[player] = os.clock()
		EffectRemote:FireClient(player, "arcade", { best = profiles[player] and profiles[player].arcadeBest or 0, winScore = Config.ARCADE_WIN_SCORE })
	end)
end

MenuActions.arcade = function(player, score)
	local started = arcadeTimes[player]
	if type(score) ~= "number" or score ~= score or not started then
		return
	end
	local elapsed = os.clock() - started
	arcadeTimes[player] = os.clock() - 5 -- a short wait before the next game
	if elapsed < 25 or elapsed > 180 then
		return -- a game lasts 30 seconds, so anything else isn't a real score
	end
	score = math.clamp(math.floor(score), 0, 120)
	local profile = profiles[player]
	if score > profile.arcadeBest then
		profile.arcadeBest = score
	end
	if score > arcadeRecord.score then
		arcadeRecord = { name = player.DisplayName, score = score }
		for _, cabinet in ipairs(LobbyWorld.arcade or {}) do
			cabinet.best.Text = "best: " .. arcadeRecord.name .. "  " .. score
		end
	end
	-- a win (catching enough mochi) gives 3 petals, to spend at Sakura Goods
	if score >= Config.ARCADE_WIN_SCORE then
		print("[MochiMoon] " .. player.Name .. " won Mochi Catch with " .. score .. ": +" .. Config.ARCADE_WIN_PETALS .. " petals")
		addPetals(player, Config.ARCADE_WIN_PETALS, "Mochi Catch win")
	else
		print("[MochiMoon] " .. player.Name .. " scored " .. score .. " at Mochi Catch (not a win)")
	end
end

-- Leaderboards -------------------------------------------------------------
local BOARDS = {
	{ key = "LB_LongestRun", title = "Longest Run", field = "longestRun" },
	{ key = "LB_Playtime", title = "Most Time Played", field = "playtime" },
	{ key = "LB_Spent", title = "Most Spent", field = "spent" },
}
local SAMPLE_NAMES = { "mochi_fan", "sakuraLatte", "nightbarista", "ramune_kid", "koi_keeper", "lanternlight", "strawberrymilk", "petalpusher" }
local boardStores = {}
for _, board in ipairs(BOARDS) do
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(board.key)
	end)
	boardStores[board.key] = ok and result or nil
end
local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	nameCache[userId] = ok and name or ("player " .. userId)
	return nameCache[userId]
end

local leaderboardData = {}
local function refreshLeaderboards()
	local data = {}
	for b, board in ipairs(BOARDS) do
		local rows = {}
		local store = boardStores[board.key]
		if store then
			local ok, page = pcall(function()
				return store:GetSortedAsync(false, 10):GetCurrentPage()
			end)
			if ok then
				for _, entry in ipairs(page) do
					local userId = tonumber(entry.key)
					if userId then
						table.insert(rows, { name = nameOf(userId), value = entry.value })
					end
				end
			end
		end
		local sample = false
		if #rows == 0 and Config.SHOW_SAMPLE_LEADERBOARD then
			sample = true
			for i = 1, 8 do
				local value = (b == 3) and (900 - i * 100) or ((b == 1) and (2400 - i * 230) or (500 - i * 55))
				table.insert(rows, { name = SAMPLE_NAMES[i], value = value })
			end
		end
		table.insert(data, { title = board.title, kind = board.field, rows = rows, sample = sample })
	end
	leaderboardData = data
	EffectRemote:FireAllClients("leaderboard", leaderboardData)
end

local function pushToLeaderboards(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	for _, board in ipairs(BOARDS) do
		local store = boardStores[board.key]
		local value = profile[board.field]
		if board.field == "playtime" then
			value = math.floor(value / 60) -- minutes
		end
		if store and value and value > 0 then
			pcall(function()
				store:SetAsync(tostring(player.UserId), math.floor(value))
			end)
		end
	end
end

MenuActions.leaderboard = function(player)
	EffectRemote:FireClient(player, "leaderboard", leaderboardData)
end

-- Playtime clock, autosave and leaderboard refresh -------------------------
task.spawn(function()
	local sinceSave, sinceBoards = 0, 999
	while true do
		local now = os.clock()
		for _, profile in pairs(profiles) do
			if profile.lastTick then
				profile.playtime += now - profile.lastTick
			end
			profile.lastTick = now
		end
		if sinceSave >= 120 then
			sinceSave = 0
			for player in pairs(profiles) do
				saveProfile(player)
				pushToLeaderboards(player)
			end
		end
		if sinceBoards >= 90 then
			sinceBoards = 0
			refreshLeaderboards()
		end
		task.wait(15)
		sinceSave += 15
		sinceBoards += 15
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

	checkPasses(player)

	local function onCharacter(character)
		local area = playerArea[player]
		CafeWorld.setGroup(character, CafeWorld.PLAYER_GROUP) -- customers walk through players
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
	profiles[player].lastTick = os.clock()
	EffectRemote:FireClient(player, "leaderboard", leaderboardData)
	task.delay(4, function()
		if player.Parent and profiles[player] then
			checkGroup(player)
			EffectRemote:FireClient(player, "rewardsDot", rewardsReady(player))
		end
	end)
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
		recordRun(player, session)
		if session.mode == "solo" and not session.finished and profiles[player] then
			profiles[player].solo = session.data -- saved just below
		end
		sessionOf[player] = nil
	end
	saveProfile(player)
	pushToLeaderboards(player)
	profiles[player] = nil
	playerArea[player] = nil
	hutOf[player] = nil
	starting[player] = nil
	petalTimes[player] = nil
	koiCooldown[player] = nil
	arcadeTimes[player] = nil
	talkIndex[player] = nil
end)

game:BindToClose(function()
	for player in pairs(profiles) do
		saveProfile(player)
	end
end)

print("[MochiMoon] Server ready!")
print("[MochiMoon] GameServer ready")
