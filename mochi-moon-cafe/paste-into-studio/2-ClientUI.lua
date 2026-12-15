-- ============================================================
-- MOCHI MOON CAFE - ClientUI
-- Make a *LocalScript* inside StarterPlayer > StarterPlayerScripts and paste ALL of this in.
-- (Generated from src/ by tools/build.py - edit the src files, not this one.)
-- ============================================================

--[[
	Mochi Moon Café - ClientUI  (LocalScript in StarterPlayer > StarterPlayerScripts)

	Everything on the player's screen:
		- Animated title screen (bunny mascot, sleepy moon, sakura petals, music)
		- "1 Player" / "Play with Friends!" menu
		- Lobby countdown card
		- Game HUD, dialogue box with choices, fades, lighting moods, music
]]

---------------------------------------------------------------------
-- 🎵 MUSIC: paste Roblox audio IDs here (numbers only)
-- In Studio: Toolbox > Creator Store > Audio. Search something like
-- "cute lofi", "cozy cafe", "creepy music box", "horror ambience".
-- Right-click a sound > "Copy Asset ID" and paste it between the quotes.
-- Leave a slot empty ("") for no music there.
---------------------------------------------------------------------
local MUSIC = {
	title = "", -- title screen (cute!)
	lobby = "", -- Sakura Street lobby
	cafe = "", -- days 1-3 + waking up on day 6 (cozy)
	uneasy = "", -- days 4-5 (same vibe but... off)
	creepy = "", -- the escape
	ending = "", -- ending screen
}
local MUSIC_VOLUME = 0.5

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
if not remotes then
	warn("[MochiMoon] Can't find the game server! Make sure the GameServer Script is inside ServerScriptService.")
	remotes = ReplicatedStorage:WaitForChild("Remotes")
end
print("[MochiMoon] Screen UI connected to the server!")

local FONT = Enum.Font.FredokaOne
local PINK = Color3.fromRGB(255, 150, 190)
local DEEP_PINK = Color3.fromRGB(235, 100, 150)
local TEXT = Color3.fromRGB(110, 60, 80)

local function make(className, props, parent)
	local inst = Instance.new(className)
	for key, value in pairs(props) do
		inst[key] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(parent, radius)
	return make("UICorner", { CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0) }, parent)
end

local function tween(inst, seconds, goal, style)
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function fillName(text)
	return (string.gsub(text, "{name}", player.DisplayName))
end

---------------------------------------------------------------------
-- Music
---------------------------------------------------------------------

local currentMusic, currentTrack
local sounds = {}

local function playMusic(name)
	if name == currentTrack then
		return
	end
	currentTrack = name
	local old = currentMusic
	currentMusic = nil
	if old then
		tween(old, 1.5, { Volume = 0 }).Completed:Connect(function()
			if old ~= currentMusic then
				old:Stop()
			end
		end)
	end
	local id = MUSIC[name]
	if not id or id == "" then
		return
	end
	local sound = sounds[name]
	if not sound then
		sound = make("Sound", { Name = "Music_" .. name, SoundId = "rbxassetid://" .. id, Looped = true, Volume = 0 }, SoundService)
		sounds[name] = sound
	end
	currentMusic = sound
	sound.TimePosition = 0
	sound:Play()
	tween(sound, 2, { Volume = MUSIC_VOLUME })
end

---------------------------------------------------------------------
-- Lighting moods
---------------------------------------------------------------------

local colorFx = Lighting:FindFirstChild("MochiColor") or make("ColorCorrectionEffect", { Name = "MochiColor" }, Lighting)
local bloom = Lighting:FindFirstChild("MochiBloom") or make("BloomEffect", { Name = "MochiBloom", Intensity = 0.6, Size = 28, Threshold = 1.6 }, Lighting)
local sunRays = Lighting:FindFirstChild("MochiRays") or make("SunRaysEffect", { Name = "MochiRays", Intensity = 0.06, Spread = 0.6 }, Lighting)
local depth = Lighting:FindFirstChild("MochiDepth") or make("DepthOfFieldEffect", { Name = "MochiDepth", FarIntensity = 0.25, FocusDistance = 60, InFocusRadius = 60, NearIntensity = 0 }, Lighting)
local blur = Lighting:FindFirstChild("MochiBlur") or make("BlurEffect", { Name = "MochiBlur", Size = 0 }, Lighting)

local MOODS = {
	title = { ClockTime = 17.4, Brightness = 2.2, Ambient = Color3.fromRGB(170, 140, 160), tint = Color3.fromRGB(255, 228, 238), saturation = 0.2, contrast = 0.05, haze = 1.8, atmo = Color3.fromRGB(255, 200, 220), theme = "cute" },
	lobby = { ClockTime = 16.6, Brightness = 2.6, Ambient = Color3.fromRGB(170, 145, 160), tint = Color3.fromRGB(255, 236, 242), saturation = 0.15, contrast = 0.05, haze = 1.4, atmo = Color3.fromRGB(255, 210, 225), theme = "cute" },
	cute = { ClockTime = 13.5, Brightness = 2.8, Ambient = Color3.fromRGB(165, 150, 155), tint = Color3.fromRGB(255, 242, 246), saturation = 0.12, contrast = 0.04, haze = 1, atmo = Color3.fromRGB(255, 225, 232), theme = "cute" },
	uneasy = { ClockTime = 17.8, Brightness = 1.8, Ambient = Color3.fromRGB(140, 110, 110), tint = Color3.fromRGB(255, 222, 205), saturation = -0.1, contrast = 0.12, haze = 2, atmo = Color3.fromRGB(255, 190, 170), theme = "cute" },
	bedroom = { ClockTime = 13, Brightness = 1, Ambient = Color3.fromRGB(165, 145, 165), tint = Color3.fromRGB(255, 236, 246), saturation = 0.2, contrast = 0, haze = 0.5, atmo = Color3.fromRGB(255, 225, 235), theme = "cute" },
	dark = { ClockTime = 0, Brightness = 0.3, Ambient = Color3.fromRGB(60, 35, 45), tint = Color3.fromRGB(255, 190, 200), saturation = -0.5, contrast = 0.3, haze = 2.5, atmo = Color3.fromRGB(80, 30, 45), theme = "dark" },
	outside = { ClockTime = 21.5, Brightness = 1, Ambient = Color3.fromRGB(70, 80, 115), tint = Color3.fromRGB(205, 215, 255), saturation = -0.25, contrast = 0.12, haze = 2, atmo = Color3.fromRGB(70, 80, 130), theme = "dark" },
}

local applyTheme -- set up with the dialogue box below

local function setMood(name)
	local mood = MOODS[name] or MOODS.cute
	tween(Lighting, 2, { ClockTime = mood.ClockTime, Brightness = mood.Brightness, Ambient = mood.Ambient, OutdoorAmbient = mood.Ambient })
	tween(colorFx, 2, { TintColor = mood.tint, Saturation = mood.saturation, Contrast = mood.contrast })
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		tween(atmosphere, 2, { Haze = mood.haze, Color = mood.atmo })
	end
	applyTheme(mood.theme)
end

local flickering = false
local function flicker()
	if flickering then
		return
	end
	flickering = true
	task.spawn(function()
		for i = 1, 7 do
			colorFx.Brightness = (i % 2 == 1) and -0.7 or 0
			task.wait(math.random(4, 14) / 100)
		end
		colorFx.Brightness = 0
		flickering = false
	end)
end

---------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------

local hudGui = make("ScreenGui", { Name = "MochiHUD", ResetOnSpawn = false, DisplayOrder = 1, Enabled = false }, playerGui)

local function label(parent, props)
	local l = make("TextLabel", { BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.35 }, parent)
	for key, value in pairs(props) do
		l[key] = value
	end
	return l
end

local statsFrame = make("Frame", { Size = UDim2.fromOffset(190, 66), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromRGB(255, 244, 248), BackgroundTransparency = 0.05 }, hudGui)
corner(statsFrame, 14)
make("UIStroke", { Color = PINK, Thickness = 2 }, statsFrame)
local coinsLabel = label(statsFrame, { Size = UDim2.new(1, -16, 0.5, -4), Position = UDim2.fromOffset(10, 4), Text = "🪙 0", TextColor3 = TEXT, TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left })
local dayLabel = label(statsFrame, { Size = UDim2.new(1, -16, 0.5, -4), Position = UDim2.new(0, 10, 0.5, 0), Text = "Day 1", TextColor3 = TEXT, TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left })
local objectiveLabel = label(hudGui, { Size = UDim2.new(0.6, 0, 0, 32), Position = UDim2.new(0.5, 0, 0, 14), AnchorPoint = Vector2.new(0.5, 0), Text = "" })
local orderLabel = label(hudGui, { Size = UDim2.fromOffset(280, 28), Position = UDim2.fromOffset(12, 86), TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
local holdingLabel = label(hudGui, { Size = UDim2.fromOffset(280, 28), Position = UDim2.fromOffset(12, 116), TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
local timerLabel = label(hudGui, { Size = UDim2.fromOffset(160, 48), Position = UDim2.new(1, -12, 0, 12), AnchorPoint = Vector2.new(1, 0), TextColor3 = Color3.fromRGB(255, 70, 90), TextStrokeTransparency = 0, Visible = false, Text = "" })

local groupSize = 1
remotes.HUD.OnClientEvent:Connect(function(state)
	if not state or state.hidden then
		hudGui.Enabled = false
		return
	end
	hudGui.Enabled = true
	groupSize = state.players or 1
	coinsLabel.Text = "🪙 " .. tostring(state.coins)
	dayLabel.Text = state.day > 5 and "Day ???" or ("Day " .. state.day .. " / 5")
	statsFrame.Visible = state.day <= 5
	objectiveLabel.Text = state.objective or ""
	orderLabel.Text = state.order and ("📋 Order: " .. state.order) or ""
	holdingLabel.Text = state.holding and ("🤲 Holding: " .. state.holding) or ""
	if state.timer then
		timerLabel.Visible = true
		timerLabel.Text = string.format("⏰ %d:%02d", state.timer // 60, state.timer % 60)
	else
		timerLabel.Visible = false
	end
end)

-- Popups (coins, whispers)
local popupGui = make("ScreenGui", { Name = "MochiPopups", ResetOnSpawn = false, DisplayOrder = 15 }, playerGui)
local popupLabel = label(popupGui, { Size = UDim2.new(0.7, 0, 0, 34), Position = UDim2.new(0.5, 0, 0.2, 0), AnchorPoint = Vector2.new(0.5, 0.5), TextTransparency = 1, TextStrokeTransparency = 1, Text = "" })
local popupToken = 0
local function showPopup(text, color)
	popupToken += 1
	local token = popupToken
	popupLabel.Text = fillName(text)
	popupLabel.TextColor3 = color
	popupLabel.TextTransparency = 0
	popupLabel.TextStrokeTransparency = 0.2
	task.delay(2.6, function()
		if token == popupToken then
			tween(popupLabel, 0.6, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
	end)
end

---------------------------------------------------------------------
-- Lobby countdown card
---------------------------------------------------------------------

local lobbyGui = make("ScreenGui", { Name = "MochiLobby", ResetOnSpawn = false, DisplayOrder = 2, Enabled = false }, playerGui)
local lobbyCard = make("Frame", { Size = UDim2.fromOffset(340, 96), Position = UDim2.new(0.5, 0, 1, -24), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = Color3.fromRGB(255, 244, 248) }, lobbyGui)
corner(lobbyCard, 18)
make("UIStroke", { Color = PINK, Thickness = 3 }, lobbyCard)
local lobbyTitle = label(lobbyCard, { Size = UDim2.new(1, -20, 0, 32), Position = UDim2.fromOffset(10, 8), TextColor3 = DEEP_PINK, TextStrokeTransparency = 1, Text = "" })
local lobbyInfo = label(lobbyCard, { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 40), TextColor3 = TEXT, TextStrokeTransparency = 1, Text = "" })
local lobbyHint = label(lobbyCard, { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 70), TextColor3 = Color3.fromRGB(170, 130, 145), TextStrokeTransparency = 1, Text = "walk out of the café to leave" })

remotes.Lobby.OnClientEvent:Connect(function(status)
	if not status then
		lobbyGui.Enabled = false
		return
	end
	lobbyGui.Enabled = true
	lobbyTitle.Text = "🌸 Café for " .. status.capacity .. " 🌸"
	if status.full then
		lobbyInfo.Text = "This café is full! Try another one ♡"
	else
		local friends = status.count .. "/" .. status.capacity .. " here"
		lobbyInfo.Text = status.countdown and (friends .. " · starting in " .. status.countdown .. "s") or friends
	end
	lobbyHint.Visible = not status.full
end)

---------------------------------------------------------------------
-- Fades, titles, loading
---------------------------------------------------------------------

local fadeGui = make("ScreenGui", { Name = "MochiFade", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5 }, playerGui)
local fadeFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, fadeGui)
local titleLabel = label(fadeGui, { Size = UDim2.new(0.8, 0, 0, 64), Position = UDim2.fromScale(0.5, 0.4), AnchorPoint = Vector2.new(0.5, 0.5), TextTransparency = 1, TextStrokeTransparency = 1, Text = "" })

local loading = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 214, 228), Visible = false, ZIndex = 10 }, fadeGui)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 225, 236), Color3.fromRGB(225, 205, 255)) }, loading)
local loadingIcon = label(loading, { Size = UDim2.fromOffset(120, 120), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Text = "🐰", TextStrokeTransparency = 1, ZIndex = 11 })
local loadingText = label(loading, { Size = UDim2.fromOffset(420, 40), Position = UDim2.fromScale(0.5, 0.58), AnchorPoint = Vector2.new(0.5, 0.5), Text = "Opening the café...", TextColor3 = DEEP_PINK, TextStrokeTransparency = 1, ZIndex = 11 })

local function fade(direction)
	if direction == "in" then
		loading.Visible = false
	end
	tween(fadeFrame, 1.2, { BackgroundTransparency = direction == "out" and 0 or 1 })
end

local theme -- current dialogue theme (set below)
local function showTitle(text, stay)
	titleLabel.Text = text
	titleLabel.Font = theme and theme.font or FONT
	tween(titleLabel, 0.8, { TextTransparency = 0, TextStrokeTransparency = 0.3 })
	if not stay then
		task.delay(2.6, function()
			tween(titleLabel, 0.8, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end)
	end
end

local function showLoading()
	loading.Visible = true
	fadeFrame.BackgroundTransparency = 0
	local dots = 0
	task.spawn(function()
		while loading.Visible do
			dots = dots % 3 + 1
			loadingText.Text = "Opening the café" .. string.rep(".", dots) .. " ☕"
			loadingIcon.Rotation = (dots % 2 == 0) and 8 or -8
			task.wait(0.4)
		end
	end)
end

---------------------------------------------------------------------
-- Dialogue box
---------------------------------------------------------------------

local THEMES = {
	cute = { bg = Color3.fromRGB(255, 244, 248), stroke = PINK, text = TEXT, font = FONT, button = Color3.fromRGB(255, 210, 226) },
	dark = { bg = Color3.fromRGB(22, 16, 22), stroke = Color3.fromRGB(150, 30, 60), text = Color3.fromRGB(240, 215, 225), font = Enum.Font.SpecialElite, button = Color3.fromRGB(70, 25, 40) },
}
theme = THEMES.cute

local SPEAKERS = {
	Theo = { name = "Theo ☕", color = Color3.fromRGB(255, 120, 160) },
	Hooded = { name = "Hooded Customer", color = Color3.fromRGB(110, 110, 130) },
	Milo = { name = "Milo", color = Color3.fromRGB(110, 150, 240) },
	You = { name = "You", color = Color3.fromRGB(170, 130, 255) },
	Note = { name = "📝 Note", color = Color3.fromRGB(190, 150, 100) },
	Phone = { name = "📱 Phone", color = Color3.fromRGB(90, 190, 150) },
}

local dialogueGui = make("ScreenGui", { Name = "MochiDialogue", ResetOnSpawn = false, DisplayOrder = 40, Enabled = false }, playerGui)
local box = make("Frame", { Size = UDim2.new(0.8, 0, 0.24, 0), Position = UDim2.new(0.5, 0, 0.97, 0), AnchorPoint = Vector2.new(0.5, 1) }, dialogueGui)
corner(box, 18)
make("UISizeConstraint", { MaxSize = Vector2.new(900, 220), MinSize = Vector2.new(260, 110) }, box)
local boxStroke = make("UIStroke", { Thickness = 3 }, box)
local nameTag = make("TextLabel", { Size = UDim2.fromOffset(190, 34), Position = UDim2.new(0, 18, 0, -20), TextScaled = true, TextColor3 = Color3.new(1, 1, 1) }, box)
corner(nameTag, 10)
local bodyText = make("TextLabel", { Size = UDim2.new(1, -40, 1, -46), Position = UDim2.fromOffset(20, 22), BackgroundTransparency = 1, TextWrapped = true, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, box)
local hint = make("TextLabel", { Size = UDim2.fromOffset(120, 20), Position = UDim2.new(1, -16, 1, -8), AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 1, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Text = "tap ▼" }, box)
local clickCatcher = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, box)
local choiceFrame = make("Frame", { Size = UDim2.new(0.6, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(0.5, 0, 0.7, 0), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false }, dialogueGui)
make("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, choiceFrame)

applyTheme = function(name)
	theme = THEMES[name] or THEMES.cute
	box.BackgroundColor3 = theme.bg
	boxStroke.Color = theme.stroke
	bodyText.Font = theme.font
	bodyText.TextColor3 = theme.text
	nameTag.Font = theme.font
	hint.Font = theme.font
	hint.TextColor3 = theme.text
end
applyTheme("cute")

local typing, skipTyping = false, false
local advance = Instance.new("BindableEvent")

local function onPress()
	if not dialogueGui.Enabled or choiceFrame.Visible then
		return
	end
	if typing then
		skipTyping = true
	else
		advance:Fire()
	end
end
clickCatcher.Activated:Connect(onPress)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA) then
		onPress()
	end
end)

local handleEffect -- defined at the bottom

local function typeText(text)
	bodyText.Text = text
	local total = 0
	for _ in utf8.graphemes(text) do
		total += 1
	end
	typing, skipTyping = true, false
	for i = 1, total do
		if skipTyping then
			break
		end
		bodyText.MaxVisibleGraphemes = i
		task.wait(0.025)
	end
	bodyText.MaxVisibleGraphemes = -1
	typing = false
end

local function askChoice(choices)
	for _, child in ipairs(choiceFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local picked = Instance.new("BindableEvent")
	for i, text in ipairs(choices) do
		local button = make("TextButton", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = theme.button, Font = theme.font, TextScaled = true, TextColor3 = theme.text, Text = fillName(text), LayoutOrder = i, AutoButtonColor = true }, choiceFrame)
		corner(button, 12)
		make("UIStroke", { Color = theme.stroke, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, button)
		button.Activated:Connect(function()
			picked:Fire(i)
		end)
	end
	choiceFrame.Visible = true
	hint.Visible = false
	local index = picked.Event:Wait()
	choiceFrame.Visible = false
	picked:Destroy()
	return index
end

-- Shows one line; returns the picked choice if the line had choices
local function showLine(line)
	local speaker = line.speaker and SPEAKERS[line.speaker]
	nameTag.Visible = speaker ~= nil
	if speaker then
		nameTag.Text = speaker.name
		nameTag.BackgroundColor3 = speaker.color
	end
	if line.effect then
		handleEffect(line.effect)
	end
	hint.Visible = false
	typeText(fillName(line.text or ""))
	if line.choices then
		return askChoice(line.choices)
	end
	hint.Visible = true
	advance.Event:Wait()
	return nil
end

local queue, running = {}, false
local function runQueue()
	if running then
		return
	end
	running = true
	while #queue > 0 do
		local item = table.remove(queue, 1)
		dialogueGui.Enabled = true
		local pick
		for _, line in ipairs(item.lines) do
			pick = showLine(line) or pick
		end
		dialogueGui.Enabled = false
		remotes.DialogueDone:FireServer(item.id, pick)
		if pick and groupSize > 1 and #queue == 0 then
			showPopup("Waiting for everyone to vote...", Color3.fromRGB(255, 240, 160))
		end
	end
	running = false
end

remotes.Dialogue.OnClientEvent:Connect(function(id, lines)
	table.insert(queue, { id = id, lines = lines })
	task.spawn(runQueue)
end)

---------------------------------------------------------------------
-- Title screen
---------------------------------------------------------------------

local profile = { soloDay = nil, endings = 0, totalEndings = 4 }
remotes.Profile.OnClientEvent:Connect(function(data)
	profile = data
end)

local titleGui = make("ScreenGui", { Name = "MochiTitle", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false }, playerGui)
local titleRoot = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, titleGui)

local sky = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0 }, titleRoot)
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 186, 214)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 222, 236)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 196, 255)),
	}),
}, sky)

-- Sleepy moon with a soft glow
local moon = make("Frame", { Size = UDim2.fromOffset(150, 150), Position = UDim2.fromScale(0.8, 0.22), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 247, 215), ZIndex = 3 }, titleRoot)
corner(moon)
make("UIAspectRatioConstraint", {}, moon)
local glows = {}
for i = 1, 3 do
	local glow = make("Frame", { Size = UDim2.fromScale(1 + i * 0.35, 1 + i * 0.35), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 245, 210), BackgroundTransparency = 0.55 + i * 0.13, ZIndex = 2 }, moon)
	corner(glow)
	glows[i] = glow
end
label(moon, { Size = UDim2.fromScale(0.6, 0.3), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Text = "- ω -", TextColor3 = Color3.fromRGB(150, 110, 90), TextStrokeTransparency = 1, ZIndex = 4 })
for _, x in ipairs({ 0.25, 0.75 }) do
	local blush = make("Frame", { Size = UDim2.fromScale(0.18, 0.09), Position = UDim2.fromScale(x, 0.64), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 170, 190), BackgroundTransparency = 0.3, ZIndex = 4 }, moon)
	corner(blush)
end

-- Title text
local titleText = label(titleRoot, { Size = UDim2.new(0.8, 0, 0.14, 0), Position = UDim2.fromScale(0.5, 0.17), AnchorPoint = Vector2.new(0.5, 0.5), Text = "Mochi Moon Café", TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 1, ZIndex = 6 })
make("UIStroke", { Color = DEEP_PINK, Thickness = 5 }, titleText)
local titleScale = make("UIScale", {}, titleText)
local subtitle = label(titleRoot, { Size = UDim2.new(0.6, 0, 0.045, 0), Position = UDim2.fromScale(0.5, 0.27), AnchorPoint = Vector2.new(0.5, 0.5), Text = "☕ a cozy café life sim ☕", TextColor3 = DEEP_PINK, TextStrokeTransparency = 1, ZIndex = 6 })

-- Bunny mascot (made from circles!)
local bunny = make("Frame", { Size = UDim2.fromOffset(240, 300), Position = UDim2.fromScale(0.5, 0.58), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 5 }, titleRoot)
local bunnyScale = make("UIScale", {}, bunny)
local function blob(parent, size, pos, color, z, rounded)
	local f = make("Frame", { Size = size, Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, ZIndex = z, BorderSizePixel = 0 }, parent)
	corner(f, rounded)
	return f
end
local WHITE = Color3.fromRGB(255, 255, 255)
local INNER_EAR = Color3.fromRGB(255, 190, 210)
local ears = {}
for _, x in ipairs({ 85, 155 }) do
	local ear = blob(bunny, UDim2.fromOffset(48, 120), UDim2.fromOffset(x, 80), WHITE, 5, 24)
	make("UIStroke", { Color = PINK, Thickness = 3 }, ear)
	blob(ear, UDim2.fromOffset(22, 80), UDim2.fromScale(0.5, 0.52), INNER_EAR, 6, 11)
	table.insert(ears, ear)
end
local head = blob(bunny, UDim2.fromOffset(190, 160), UDim2.fromOffset(120, 185), WHITE, 7, 80)
make("UIStroke", { Color = PINK, Thickness = 3 }, head)
local eyes = {}
for _, x in ipairs({ 0.33, 0.67 }) do
	local eye = blob(head, UDim2.fromOffset(20, 24), UDim2.fromScale(x, 0.48), Color3.fromRGB(60, 40, 50), 8, 10)
	blob(eye, UDim2.fromOffset(7, 7), UDim2.fromScale(0.35, 0.3), WHITE, 9)
	table.insert(eyes, eye)
end
for _, x in ipairs({ 0.2, 0.8 }) do
	local blush = blob(head, UDim2.fromOffset(30, 14), UDim2.fromScale(x, 0.64), Color3.fromRGB(255, 170, 195), 8)
	blush.BackgroundTransparency = 0.2
end
local mouth = label(head, { Size = UDim2.fromOffset(40, 28), Position = UDim2.fromScale(0.5, 0.66), AnchorPoint = Vector2.new(0.5, 0.5), Text = "ω", TextColor3 = Color3.fromRGB(90, 50, 65), TextStrokeTransparency = 1, ZIndex = 9 })
local body = blob(bunny, UDim2.fromOffset(130, 70), UDim2.fromOffset(120, 275), WHITE, 6, 35)
make("UIStroke", { Color = PINK, Thickness = 3 }, body)
label(bunny, { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(120, 270), AnchorPoint = Vector2.new(0.5, 0.5), Text = "☕", TextStrokeTransparency = 1, ZIndex = 10 })

-- Sparkles
local sparkles = {}
for i = 1, 10 do
	local s = label(titleRoot, { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromScale(math.random(5, 95) / 100, math.random(5, 90) / 100), AnchorPoint = Vector2.new(0.5, 0.5), Text = (i % 3 == 0) and "♡" or "✦", TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 1, ZIndex = 4 })
	sparkles[i] = { label = s, phase = math.random() * 6 }
end

-- Falling sakura petals
local petals = {}
for i = 1, 30 do
	local size = math.random(10, 18)
	local p = make("Frame", { Size = UDim2.fromOffset(size, size * 0.7), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(255, 183, 206) or Color3.fromRGB(255, 214, 228), BorderSizePixel = 0, ZIndex = 12 }, titleRoot)
	corner(p)
	petals[i] = { frame = p, x = math.random(), y = math.random() * 1.2 - 0.2, speed = 0.04 + math.random() * 0.05, sway = 0.02 + math.random() * 0.03, phase = math.random() * 6, spin = math.random(-90, 90) }
end

-- Buttons
local function bigButton(parent, text, position, color)
	local button = make("TextButton", { Size = UDim2.fromOffset(300, 64), Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color or Color3.fromRGB(255, 160, 195), Font = FONT, Text = text, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true, ZIndex = 20 }, parent)
	corner(button, 22)
	make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
	make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, button)
	local scale = make("UIScale", {}, button)
	button.MouseEnter:Connect(function()
		tween(scale, 0.15, { Scale = 1.08 })
	end)
	button.MouseLeave:Connect(function()
		tween(scale, 0.15, { Scale = 1 })
	end)
	return button, scale
end

local startButton, startScale = bigButton(titleRoot, "✨ START ✨", UDim2.fromScale(0.5, 0.88))
local footer = label(titleRoot, { Size = UDim2.new(0.5, 0, 0.03, 0), Position = UDim2.fromScale(0.5, 0.97), AnchorPoint = Vector2.new(0.5, 0.5), Text = "v1.0 · made with love ♡", TextColor3 = Color3.fromRGB(200, 130, 160), TextStrokeTransparency = 1, ZIndex = 6 })

-- Menus
local function menuPanel()
	local panel = make("Frame", { Size = UDim2.fromOffset(380, 300), Position = UDim2.fromScale(0.5, 0.62), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 246, 250), BackgroundTransparency = 0.05, Visible = false, ZIndex = 19 }, titleRoot)
	corner(panel, 28)
	make("UIStroke", { Color = PINK, Thickness = 4 }, panel)
	return panel
end

local modePanel = menuPanel()
label(modePanel, { Size = UDim2.new(1, -40, 0, 40), Position = UDim2.new(0.5, 0, 0, 34), AnchorPoint = Vector2.new(0.5, 0.5), Text = "How do you want to play?", TextColor3 = DEEP_PINK, TextStrokeTransparency = 1, ZIndex = 20 })
local soloButton = bigButton(modePanel, "🐰 1 Player", UDim2.new(0.5, 0, 0, 105))
local friendsButton = bigButton(modePanel, "👯 Play with Friends!", UDim2.new(0.5, 0, 0, 185), Color3.fromRGB(190, 160, 255))
local modeBack = bigButton(modePanel, "← back", UDim2.new(0.5, 0, 0, 262), Color3.fromRGB(220, 200, 210))
modeBack.Size = UDim2.fromOffset(160, 44)

local soloPanel = menuPanel()
local soloHeader = label(soloPanel, { Size = UDim2.new(1, -40, 0, 40), Position = UDim2.new(0.5, 0, 0, 34), AnchorPoint = Vector2.new(0.5, 0.5), Text = "Welcome back! ♡", TextColor3 = DEEP_PINK, TextStrokeTransparency = 1, ZIndex = 20 })
local continueButton = bigButton(soloPanel, "▶ Continue", UDim2.new(0.5, 0, 0, 105))
local newGameButton = bigButton(soloPanel, "✨ New Game", UDim2.new(0.5, 0, 0, 185), Color3.fromRGB(255, 200, 140))
local soloBack = bigButton(soloPanel, "← back", UDim2.new(0.5, 0, 0, 262), Color3.fromRGB(220, 200, 210))
soloBack.Size = UDim2.fromOffset(160, 44)

local function showMenu(which)
	startButton.Visible = which == "start"
	modePanel.Visible = which == "mode"
	soloPanel.Visible = which == "solo"
	bunny.Visible = which == "start"
end

-- Camera slowly flying around the lobby behind the title screen
local camera = workspace.CurrentCamera
local titleOpen = false
local titleConnection
local function openTitle()
	if titleOpen then
		return
	end
	titleOpen = true
	queue = {}
	hudGui.Enabled = false
	lobbyGui.Enabled = false
	fade("in")
	titleGui.Enabled = true
	titleRoot.GroupTransparency = 1
	tween(titleRoot, 1, { GroupTransparency = 0 })
	showMenu("start")
	setMood("title")
	tween(blur, 1, { Size = 10 })
	playMusic("title")

	local t = 0
	local angle = 0
	local nextBlink, nextGlitch = 3, 22 + math.random() * 10
	titleConnection = RunService.RenderStepped:Connect(function(dt)
		t += dt
		-- camera orbit
		local lobby = workspace:FindFirstChild("SakuraLobby")
		local focus = lobby and lobby:GetAttribute("CameraFocus") or Vector3.new(0, 10, 0)
		angle += dt * 0.06
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(math.cos(angle) * 85, 32, math.sin(angle) * 85), focus)

		-- bunny bounce + ear wiggle
		bunny.Position = UDim2.new(0.5, 0, 0.58, math.sin(t * 2) * 8)
		bunny.Rotation = math.sin(t * 1.1) * 2
		ears[1].Rotation = -10 + math.sin(t * 3) * 5
		ears[2].Rotation = 10 - math.sin(t * 3 + 0.6) * 5
		bunnyScale.Scale = 1 + math.sin(t * 4) * 0.015

		-- blink
		nextBlink -= dt
		if nextBlink <= 0 then
			for _, eye in ipairs(eyes) do
				eye.Size = UDim2.fromOffset(20, 3)
			end
			task.delay(0.12, function()
				for _, eye in ipairs(eyes) do
					eye.Size = UDim2.fromOffset(20, 24)
				end
			end)
			nextBlink = 2.5 + math.random() * 3
		end

		-- ...was that a glitch? 👀
		nextGlitch -= dt
		if nextGlitch <= 0 then
			nextGlitch = 25 + math.random() * 15
			for _, eye in ipairs(eyes) do
				eye.BackgroundColor3 = Color3.fromRGB(200, 0, 30)
			end
			mouth.Text = "▿"
			subtitle.Text = "☕ you'll never want to leave ☕"
			sky.BackgroundColor3 = Color3.fromRGB(60, 0, 20)
			task.delay(0.15, function()
				for _, eye in ipairs(eyes) do
					eye.BackgroundColor3 = Color3.fromRGB(60, 40, 50)
				end
				mouth.Text = "ω"
				subtitle.Text = "☕ a cozy café life sim ☕"
				sky.BackgroundColor3 = Color3.new(1, 1, 1)
			end)
		end

		-- title + moon + button breathing
		titleScale.Scale = 1 + math.sin(t * 2.2) * 0.03
		titleText.Rotation = math.sin(t * 1.3) * 1.5
		moon.Position = UDim2.fromScale(0.8, 0.22 + math.sin(t * 0.8) * 0.01)
		for i, glow in ipairs(glows) do
			glow.BackgroundTransparency = 0.55 + i * 0.13 + math.sin(t * 1.5 + i) * 0.05
		end
		startScale.Scale = 1 + math.sin(t * 3) * 0.04

		for _, s in ipairs(sparkles) do
			s.label.TextTransparency = 0.3 + (math.sin(t * 2 + s.phase) + 1) * 0.35
			s.label.Rotation = t * 30 + s.phase * 20
		end
		for _, p in ipairs(petals) do
			p.y += p.speed * dt
			if p.y > 1.1 then
				p.y = -0.1
				p.x = math.random()
			end
			p.frame.Position = UDim2.fromScale(p.x + math.sin(t + p.phase) * p.sway, p.y)
			p.frame.Rotation = t * p.spin + p.phase * 50
		end
	end)
end

local function closeTitle()
	if not titleOpen then
		return
	end
	titleOpen = false
	tween(titleRoot, 0.8, { GroupTransparency = 1 }).Completed:Connect(function()
		if not titleOpen then
			titleGui.Enabled = false
		end
	end)
	tween(blur, 0.8, { Size = 0 })
	if titleConnection then
		titleConnection:Disconnect()
		titleConnection = nil
	end
	camera.CameraType = Enum.CameraType.Custom
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

startButton.Activated:Connect(function()
	showMenu("mode")
end)
modeBack.Activated:Connect(function()
	showMenu("start")
end)
soloBack.Activated:Connect(function()
	showMenu("mode")
end)

local function startSolo(newGame)
	closeTitle()
	showLoading()
	remotes.Menu:FireServer("solo", newGame)
end

soloButton.Activated:Connect(function()
	if profile.soloDay and profile.soloDay > 1 then
		local dayText = profile.soloDay > 5 and "Day ???" or ("Day " .. profile.soloDay)
		continueButton.Text = "▶ Continue (" .. dayText .. ")"
		soloHeader.Text = "Welcome back! ♡  Endings: " .. (profile.endings or 0) .. "/" .. (profile.totalEndings or 4)
		showMenu("solo")
	else
		startSolo(true)
	end
end)
continueButton.Activated:Connect(function()
	startSolo(false)
end)
newGameButton.Activated:Connect(function()
	startSolo(true)
end)
friendsButton.Activated:Connect(function()
	closeTitle()
	setMood("lobby")
	playMusic("lobby")
	showPopup("🌸 Walk into a café on Sakura Street to wait for your friends!", Color3.new(1, 1, 1))
end)

---------------------------------------------------------------------
-- Effects from the server
---------------------------------------------------------------------

handleEffect = function(name, arg)
	if name == "fade" then
		fade(arg)
	elseif name == "fadeout" then
		fade("out")
	elseif name == "title" then
		showTitle(arg, false)
	elseif name == "ending" then
		fade("out")
		task.delay(1.2, function()
			showTitle(arg, true)
			task.delay(4, function()
				tween(titleLabel, 0.8, { TextTransparency = 1, TextStrokeTransparency = 1 })
			end)
		end)
	elseif name == "lighting" then
		setMood(arg)
	elseif name == "flicker" then
		flicker()
	elseif name == "whisper" then
		showPopup(arg, Color3.fromRGB(255, 150, 170))
	elseif name == "popup" then
		showPopup(arg, Color3.fromRGB(255, 240, 120))
	elseif name == "music" then
		playMusic(arg)
	elseif name == "loading" then
		closeTitle()
		lobbyGui.Enabled = false
		showLoading()
	elseif name == "title_screen" then
		openTitle()
	end
end
remotes.Effect.OnClientEvent:Connect(handleEffect)

-- Show the title screen when you first join
openTitle()
