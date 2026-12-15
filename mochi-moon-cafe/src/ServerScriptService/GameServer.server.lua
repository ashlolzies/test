--[[
	GameServer  (Script)
	Put in: ServerScriptService > GameServer

	Runs the whole game:
		Days 1-5  : café tycoon (serve customers, earn coins, buy upgrades) + story
		Day 6     : wake up in the "bedroom", find the way out before Theo comes
		Endings   : 4 endings, then the game restarts (found endings are remembered)

	This is made as a SINGLE-PLAYER story game.
	In Studio: Game Settings > Places (or the place's settings on the website) > Max Players = 1.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local StoryData = require(ReplicatedStorage:WaitForChild("StoryData"))
local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))
local World = WorldBuilder.build(StoryData)
print("[MochiMoon] World built! Waiting for a player...")

---------------------------------------------------------------------
-- Remotes (server <-> player's screen)
---------------------------------------------------------------------

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function newRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local DialogueRemote = newRemote("Dialogue") -- server -> client: show lines
local DialogueDoneRemote = newRemote("DialogueDone") -- client -> server: which choices were picked
local HUDRemote = newRemote("HUD") -- server -> client: coins, day, order...
local EffectRemote = newRemote("Effect") -- server -> client: fades, lighting, popups

---------------------------------------------------------------------
-- Saving
---------------------------------------------------------------------

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("MochiMoonCafe_v1")
	end)
	if ok then
		store = result
	end
end

local function newData(foundEndings)
	return { coins = 0, day = 1, theo = 0, milo = 0, upgrades = {}, flags = {}, endings = foundEndings or {} }
end

local function loadData(player)
	local data = newData()
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			for key, value in pairs(saved) do
				data[key] = value
			end
		elseif not ok then
			warn("[MochiMoon] Couldn't load save (turn on API access in Studio to test saving):", saved)
		end
	end
	return data
end

local function saveData(player, data)
	if not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, data)
	end)
	if not ok then
		warn("[MochiMoon] Couldn't save:", err)
	end
end

---------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------

local sessions = {}

local function effect(session, name, arg)
	EffectRemote:FireClient(session.player, name, arg)
end

local function whisper(session, text)
	effect(session, "whisper", text)
end

local function sendHUD(session)
	local d = session.data
	local order = session.currentOrder and StoryData.Menu[session.currentOrder]
	local holding = session.holding and StoryData.Menu[session.holding]
	HUDRemote:FireClient(session.player, {
		coins = d.coins,
		day = d.day,
		order = order and (order.emoji .. " " .. order.label) or nil,
		holding = holding and (holding.emoji .. " " .. holding.label) or nil,
		objective = session.objective,
		timer = session.timer,
	})
end

local function setObjective(session, text)
	session.objective = text
	sendHUD(session)
end

local function alive(session)
	return session.player.Parent ~= nil
end

local function teleport(session, cframe)
	session.area = cframe
	local player = session.player
	local character = player.Character or player.CharacterAdded:Wait()
	if character:WaitForChild("HumanoidRootPart", 5) then
		character:PivotTo(cframe)
	end
end

local function clearNPCs()
	World.npcFolder:ClearAllChildren()
end

-- Shows lines on the player's screen and waits until they finish.
-- Returns which choice was picked for each line (keys are line numbers as strings).
local function runDialogue(session, lines)
	if not lines or #lines == 0 then
		return {}
	end
	while session.inDialogue and alive(session) do
		task.wait(0.1)
	end
	session.dialogueId += 1
	local id = session.dialogueId
	session.inDialogue = true
	session.dialogueResult = nil
	DialogueRemote:FireClient(session.player, id, lines)

	while alive(session) and session.dialogueResult == nil do
		task.wait(0.1)
	end
	local picks = session.dialogueResult or {}
	session.dialogueResult = nil
	session.inDialogue = false

	-- Apply what the choices do (done on the server so it can't be faked)
	local result = {}
	for i, line in ipairs(lines) do
		if line.choices then
			local index = tonumber(picks[tostring(i)])
			if not index or not line.choices[index] then
				index = 1
			end
			local choice = line.choices[index]
			result[tostring(i)] = index
			if choice.effects then
				for stat, amount in pairs(choice.effects) do
					session.data[stat] = (session.data[stat] or 0) + amount
				end
			end
			if choice.flag then
				session.data.flags[choice.flag] = true
			end
		end
	end
	return result
end

DialogueDoneRemote.OnServerEvent:Connect(function(player, id, picks)
	local session = sessions[player]
	if session and session.inDialogue and id == session.dialogueId then
		session.dialogueResult = type(picks) == "table" and picks or {}
	end
end)

---------------------------------------------------------------------
-- Tycoon: upgrades, stations, serving
---------------------------------------------------------------------

local function applyUpgrades(session)
	local owned = session.data.upgrades
	for item, station in pairs(World.cafe.stations) do
		local needs = StoryData.Menu[item].needs
		local unlocked = not needs or owned[needs] == true
		station.prompt.Enabled = unlocked
		station.part.Transparency = unlocked and 0 or 0.6
		station.prompt.HoldDuration = owned.turbo and 0.3 or 1.2
	end
	for _, part in ipairs(World.cafe.decor:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Transparency = owned.decor and 0 or 1
			part.CanCollide = owned.decor == true and part.Name == "Pot"
		elseif part:IsA("SurfaceGui") then
			part.Enabled = owned.decor == true
		end
	end
	for _, upgrade in ipairs(StoryData.Upgrades) do
		local shop = World.cafe.shop[upgrade.id]
		shop.prompt.ActionText = owned[upgrade.id] and "Owned ✓" or ("Buy (" .. upgrade.cost .. " coins)")
	end
end

for item, station in pairs(World.cafe.stations) do
	station.prompt.Triggered:Connect(function(player)
		local session = sessions[player]
		if not session then
			return
		end
		if not session.shiftActive then
			whisper(session, "Wait for a customer first!")
			return
		end
		session.holding = item
		sendHUD(session)
	end)
end

World.cafe.counterPrompt.Triggered:Connect(function(player)
	local session = sessions[player]
	if not session or not session.currentOrder then
		return
	end
	if session.holding == session.currentOrder then
		session.holding = nil
		session.served = true
		sendHUD(session)
	elseif session.holding then
		whisper(session, "Oops! They wanted " .. StoryData.Menu[session.currentOrder].emoji .. " " .. StoryData.Menu[session.currentOrder].label)
	else
		whisper(session, "Make the order first at a station behind the counter!")
	end
end)

for _, upgrade in ipairs(StoryData.Upgrades) do
	World.cafe.shop[upgrade.id].prompt.Triggered:Connect(function(player)
		local session = sessions[player]
		if not session or session.data.day > 5 then
			return
		end
		local d = session.data
		if d.upgrades[upgrade.id] then
			whisper(session, "You already own this!")
		elseif d.coins < upgrade.cost then
			whisper(session, "You need " .. (upgrade.cost - d.coins) .. " more coins!")
		else
			d.coins -= upgrade.cost
			d.upgrades[upgrade.id] = true
			applyUpgrades(session)
			sendHUD(session)
			effect(session, "popup", "✨ Bought " .. upgrade.name .. "!")
			saveData(player, d)
		end
	end)
end

-- Things you can look at in the café
local function inspectHandler(promptObject, getLines)
	promptObject.Triggered:Connect(function(player)
		local session = sessions[player]
		if session and not session.inDialogue and session.data.day <= 5 then
			runDialogue(session, getLines(session.data.day))
		end
	end)
end
inspectHandler(World.cafe.photosPrompt, StoryData.Inspect.photos)
inspectHandler(World.cafe.lockerPrompt, StoryData.Inspect.locker)
inspectHandler(World.cafe.cameraPrompt, StoryData.Inspect.camera)

---------------------------------------------------------------------
-- Customers
---------------------------------------------------------------------

local CUSTOMER_NAMES = { "Bun", "Pip", "Sprinkle", "Momo", "Taro", "Biscuit", "Peach", "Yuzu", "Boba", "Cocoa" }
local PASTELS = {
	Color3.fromRGB(170, 210, 255),
	Color3.fromRGB(200, 255, 200),
	Color3.fromRGB(255, 230, 170),
	Color3.fromRGB(220, 190, 255),
	Color3.fromRGB(255, 200, 170),
}
local SKIN = Color3.fromRGB(255, 220, 190)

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
	local cafe = World.cafe
	local items = availableItems(session)
	local order = items[math.random(#items)]
	local info = StoryData.Menu[order]

	local npc = WorldBuilder.makeNPC(CUSTOMER_NAMES[math.random(#CUSTOMER_NAMES)], PASTELS[math.random(#PASTELS)], SKIN, cafe.customerDoor, Vector3.new(0, 0, -1), World.npcFolder)
	WorldBuilder.walk(npc, cafe.customerSpot, 2.5)
	WorldBuilder.setBubble(npc, info.emoji)

	session.currentOrder = order
	session.served = false
	setObjective(session, "Make " .. info.emoji .. " " .. info.label .. " and serve it at the counter!")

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
	effect(session, "popup", "+" .. earned .. " coins! 🪙")
	setObjective(session, "Nice! Waiting for the next customer...")

	WorldBuilder.setBubble(npc, "💖")
	task.wait(0.8)
	WorldBuilder.walk(npc, cafe.customerDoor, 2.5)
	npc:Destroy()
	task.wait(1)
end

-- The hooded customer (Milo). He talks instead of ordering.
local function runSpecialCustomer(session, special)
	local cafe = World.cafe
	local npc = WorldBuilder.makeNPC("???", Color3.fromRGB(35, 35, 45), Color3.fromRGB(35, 35, 45), cafe.customerDoor, Vector3.new(0, 0, -1), World.npcFolder)
	WorldBuilder.walk(npc, cafe.customerSpot, 4) -- walks in slowly
	WorldBuilder.setBubble(npc, "...")
	setObjective(session, "A customer is waiting...")
	runDialogue(session, special.lines)
	WorldBuilder.setBubble(npc, "")
	WorldBuilder.walk(npc, cafe.customerDoor, 2.5)
	npc:Destroy()
	task.wait(1)
end

---------------------------------------------------------------------
-- Days 1-5
---------------------------------------------------------------------

local function runDay(session)
	local d = session.data
	local dayInfo = StoryData.Days[d.day]

	effect(session, "lighting", dayInfo.mood)
	teleport(session, World.cafe.spawn)
	applyUpgrades(session)
	session.holding = nil
	setObjective(session, nil)
	effect(session, "fade", "in")
	effect(session, "title", dayInfo.title)
	task.wait(3)

	runDialogue(session, dayInfo.intro)

	session.shiftActive = true
	for i = 1, dayInfo.customers do
		if not alive(session) then
			return
		end
		if dayInfo.special and dayInfo.special.at == i then
			runSpecialCustomer(session, dayInfo.special)
		end
		serveCustomer(session)
	end
	session.shiftActive = false
	session.holding = nil
	if not alive(session) then
		return
	end

	setObjective(session, "Shift over! 🎉")
	runDialogue(session, dayInfo.outro)
	if dayInfo.outroMood then
		effect(session, "lighting", dayInfo.outroMood)
	end

	d.day += 1
	saveData(session.player, d)

	if d.day <= 5 then
		effect(session, "fade", "out")
		task.wait(1.5)
	end
end

---------------------------------------------------------------------
-- Day 6: the escape
---------------------------------------------------------------------

local function bedroomHandler(name, handler)
	World.bedroom.prompts[name].Triggered:Connect(function(player)
		local session = sessions[player]
		if session and session.escape and not session.inDialogue then
			handler(session)
		end
	end)
end

local E = StoryData.Escape

bedroomHandler("window", function(session)
	if session.escape.realized then
		whisper(session, "(It's just paint. There is no outside.)")
		return
	end
	runDialogue(session, E.window)
	effect(session, "lighting", "dark")
	session.escape.realized = true
end)

bedroomHandler("plushie", function(session)
	if session.escape.plushie then
		whisper(session, "(Just a bunny now.)")
		return
	end
	session.escape.plushie = true
	runDialogue(session, E.plushie)
end)

bedroomHandler("calendar", function(session)
	runDialogue(session, E.calendar)
	session.escape.code = true
end)

bedroomHandler("drawer", function(session)
	if session.escape.key then
		whisper(session, "(The drawer is empty now.)")
	elseif session.escape.code then
		runDialogue(session, E.drawer)
		session.escape.key = true
		setObjective(session, "You have the key! Get to the door!")
	else
		runDialogue(session, E.drawerLocked)
	end
end)

bedroomHandler("door", function(session)
	if session.escape.key then
		runDialogue(session, E.doorOpen)
		session.escape.out = true
	else
		runDialogue(session, E.doorLocked)
	end
end)

local function setBedroomPrompts(enabled)
	for _, p in pairs(World.bedroom.prompts) do
		p.Enabled = enabled
	end
end

local function playEnding(session, endingId)
	local ending = StoryData.Endings[endingId]
	runDialogue(session, ending.lines)
	session.data.endings[endingId] = true
	effect(session, "ending", ending.title)
	task.wait(5)

	local found = 0
	for _, id in ipairs(StoryData.EndingOrder) do
		if session.data.endings[id] then
			found += 1
		end
	end
	runDialogue(session, {
		{ text = "Thank you for playing Mochi Moon Café 🌙" },
		{ text = "Endings found: " .. found .. "/" .. #StoryData.EndingOrder .. ". Your choices change the ending... try again?" },
	})
end

local function runEscape(session)
	local d = session.data
	local bedroom = World.bedroom
	session.escape = {}
	session.currentOrder = nil
	session.holding = nil
	session.timer = nil

	effect(session, "fade", "out")
	task.wait(1)
	teleport(session, bedroom.spawn)
	effect(session, "lighting", "bedroom")
	task.wait(1.5)
	effect(session, "fade", "in")
	effect(session, "title", E.title)
	task.wait(3)

	runDialogue(session, E.wake)
	setObjective(session, "Get ready for work")
	bedroom.prompts.window.Enabled = true
	while alive(session) and not session.escape.realized do
		task.wait(0.2)
	end
	if not alive(session) then
		return
	end

	-- The real game starts: find the way out before Theo comes down
	setBedroomPrompts(true)
	setObjective(session, "ESCAPE before Theo comes down! Search the room.")
	local timeLeft = d.flags.necklace and 120 or 180 -- the necklace lets him track you...
	local nextCall = 20
	local callIndex = 1
	while alive(session) and not session.escape.out and timeLeft > 0 do
		task.wait(1)
		if not session.inDialogue then
			timeLeft -= 1
			nextCall -= 1
			if nextCall <= 0 then
				whisper(session, E.theoCalls[callIndex])
				effect(session, "flicker")
				callIndex = callIndex % #E.theoCalls + 1
				nextCall = 25
			end
		end
		session.timer = timeLeft
		sendHUD(session)
	end
	setBedroomPrompts(false)
	session.timer = nil
	setObjective(session, nil)
	if not alive(session) then
		return
	end

	local endingId
	if session.escape.out then
		effect(session, "fade", "out")
		task.wait(1.2)
		teleport(session, World.outside.spawn)
		effect(session, "lighting", "outside")
		if d.milo >= 3 then
			endingId = "good"
			WorldBuilder.makeNPC("Milo", Color3.fromRGB(35, 35, 45), SKIN, World.outside.miloSpot, Vector3.new(0, 0, -1), World.npcFolder)
		elseif d.flags.necklace then
			endingId = "tracked"
		else
			endingId = "escaped"
		end
		task.wait(1)
		effect(session, "fade", "in")
		task.wait(1)
	else
		endingId = "caught"
		effect(session, "lighting", "dark")
		local theo = WorldBuilder.makeNPC("Theo ☕", Color3.fromRGB(255, 160, 185), Color3.fromRGB(255, 220, 190), bedroom.doorSpot, Vector3.new(0, 0, -1), World.npcFolder)
		WorldBuilder.setBubble(theo, "♡")
	end

	playEnding(session, endingId)

	-- Start over, but remember which endings were found
	clearNPCs()
	session.escape = nil
	session.data = newData(d.endings)
	saveData(session.player, session.data)
end

---------------------------------------------------------------------
-- Players
---------------------------------------------------------------------

local function onPlayerAdded(player)
	print("[MochiMoon] " .. player.Name .. " joined. Starting the story!")
	local session = {
		player = player,
		data = loadData(player),
		dialogueId = 0,
		inDialogue = false,
	}
	sessions[player] = session

	-- If they respawn (fell off, reset), put them back where the story is
	player.CharacterAdded:Connect(function(character)
		if session.area then
			character:WaitForChild("HumanoidRootPart", 5)
			task.wait(0.1)
			character:PivotTo(session.area)
		end
	end)

	if not player.Character then
		player.CharacterAdded:Wait()
	end
	task.wait(2) -- give their screen a moment to load

	while alive(session) do
		if session.data.day <= 5 then
			runDay(session)
		else
			runEscape(session)
		end
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
-- In Studio, you can join before this script is ready, so also start for anyone already here
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if session then
		saveData(player, session.data)
		sessions[player] = nil
		clearNPCs()
	end
end)

game:BindToClose(function()
	for player, session in pairs(sessions) do
		saveData(player, session.data)
	end
end)
