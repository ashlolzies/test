-- ============================================================
-- MOCHI MOON CAFE - ClientUI
-- Make a *LocalScript* inside StarterPlayer > StarterPlayerScripts and paste ALL of this in.
-- ============================================================

--[[
	ClientUI  (LocalScript)
	Put in: StarterPlayer > StarterPlayerScripts > ClientUI

	Everything the player sees on screen:
		- HUD (coins, day, current order, what you're holding, escape timer)
		- Dialogue box with typewriter text and choice buttons
		- Fades, title cards, light flickers, and the cute -> creepy lighting
	The dialogue box itself turns dark and changes font once things get scary.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
if not remotes then
	warn("[MochiMoon] Can't find the game server! Make sure the GameServer Script is inside ServerScriptService.")
	remotes = ReplicatedStorage:WaitForChild("Remotes")
end
print("[MochiMoon] Screen UI connected to the server!")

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
	make("UICorner", { CornerRadius = UDim.new(0, radius or 12) }, parent)
end

local function fillName(text)
	return (string.gsub(text, "{name}", player.DisplayName))
end

---------------------------------------------------------------------
-- Themes: cute vs creepy
---------------------------------------------------------------------

local THEMES = {
	cute = {
		bg = Color3.fromRGB(255, 242, 247),
		stroke = Color3.fromRGB(255, 160, 190),
		text = Color3.fromRGB(90, 60, 70),
		font = Enum.Font.FredokaOne,
		button = Color3.fromRGB(255, 200, 220),
	},
	dark = {
		bg = Color3.fromRGB(22, 16, 22),
		stroke = Color3.fromRGB(150, 30, 60),
		text = Color3.fromRGB(240, 215, 225),
		font = Enum.Font.SpecialElite,
		button = Color3.fromRGB(70, 25, 40),
	},
}
local theme = THEMES.cute

local SPEAKERS = {
	Theo = { name = "Theo ☕", color = Color3.fromRGB(255, 120, 160) },
	Hooded = { name = "Hooded Customer", color = Color3.fromRGB(110, 110, 130) },
	Milo = { name = "Milo", color = Color3.fromRGB(110, 150, 240) },
	You = { name = "You", color = Color3.fromRGB(170, 130, 255) },
	Note = { name = "📝 Note", color = Color3.fromRGB(190, 150, 100) },
	Phone = { name = "📱 Phone", color = Color3.fromRGB(90, 190, 150) },
}

---------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------

local hudGui = make("ScreenGui", { Name = "MochiHUD", ResetOnSpawn = false, DisplayOrder = 1 }, playerGui)

local statsFrame = make("Frame", {
	Size = UDim2.fromOffset(200, 70),
	Position = UDim2.fromOffset(12, 12),
	BackgroundColor3 = Color3.fromRGB(255, 242, 247),
	BackgroundTransparency = 0.1,
}, hudGui)
corner(statsFrame)
make("UIStroke", { Color = Color3.fromRGB(255, 160, 190), Thickness = 2 }, statsFrame)

local function hudLabel(parent, props)
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(90, 60, 70),
	}, parent)
	for key, value in pairs(props) do
		label[key] = value
	end
	return label
end

local coinsLabel = hudLabel(statsFrame, { Size = UDim2.new(1, -16, 0.5, -4), Position = UDim2.fromOffset(8, 4), Text = "🪙 0", TextXAlignment = Enum.TextXAlignment.Left })
local dayLabel = hudLabel(statsFrame, { Size = UDim2.new(1, -16, 0.5, -4), Position = UDim2.new(0, 8, 0.5, 0), Text = "Day 1", TextXAlignment = Enum.TextXAlignment.Left })

local objectiveLabel = hudLabel(hudGui, {
	Size = UDim2.new(0.6, 0, 0, 34),
	Position = UDim2.new(0.5, 0, 0, 12),
	AnchorPoint = Vector2.new(0.5, 0),
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.3,
	Text = "",
})

local orderLabel = hudLabel(hudGui, {
	Size = UDim2.fromOffset(260, 30),
	Position = UDim2.fromOffset(12, 90),
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
})
local holdingLabel = hudLabel(hudGui, {
	Size = UDim2.fromOffset(260, 30),
	Position = UDim2.fromOffset(12, 122),
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
})

local timerLabel = hudLabel(hudGui, {
	Size = UDim2.fromOffset(160, 50),
	Position = UDim2.new(1, -12, 0, 12),
	AnchorPoint = Vector2.new(1, 0),
	TextColor3 = Color3.fromRGB(255, 70, 90),
	TextStrokeTransparency = 0,
	Text = "",
	Visible = false,
})

local popupLabel = hudLabel(hudGui, {
	Size = UDim2.new(0.7, 0, 0, 36),
	Position = UDim2.new(0.5, 0, 0.22, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.2,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.new(0, 0, 0),
	Text = "",
})

remotes.HUD.OnClientEvent:Connect(function(state)
	coinsLabel.Text = "🪙 " .. tostring(state.coins)
	dayLabel.Text = state.day > 5 and "Day ???" or ("Day " .. state.day .. " / 5")
	objectiveLabel.Text = state.objective or ""
	orderLabel.Text = state.order and ("📋 Order: " .. state.order) or ""
	holdingLabel.Text = state.holding and ("🤲 Holding: " .. state.holding) or ""
	if state.timer then
		timerLabel.Visible = true
		timerLabel.Text = string.format("⏰ %d:%02d", state.timer // 60, state.timer % 60)
	else
		timerLabel.Visible = false
	end
	statsFrame.Visible = state.day <= 5
end)

local popupToken = 0
local function showPopup(text, color)
	popupToken += 1
	local token = popupToken
	popupLabel.Text = fillName(text)
	popupLabel.TextColor3 = color
	popupLabel.TextTransparency = 0
	popupLabel.TextStrokeTransparency = 0.2
	task.delay(2.5, function()
		if token == popupToken then
			TweenService:Create(popupLabel, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------------
-- Fade + titles (sits under the dialogue box)
---------------------------------------------------------------------

local fadeGui = make("ScreenGui", { Name = "MochiFade", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5 }, playerGui)
local fadeFrame = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, fadeGui)
local titleLabel = make("TextLabel", {
	Size = UDim2.new(0.8, 0, 0, 70),
	Position = UDim2.fromScale(0.5, 0.4),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.3,
	TextTransparency = 1,
	Text = "",
}, fadeGui)

local function fade(direction)
	local goal = direction == "out" and 0 or 1
	TweenService:Create(fadeFrame, TweenInfo.new(1.2), { BackgroundTransparency = goal }):Play()
end

local function showTitle(text, stay)
	titleLabel.Text = text
	titleLabel.Font = theme.font
	TweenService:Create(titleLabel, TweenInfo.new(0.8), { TextTransparency = 0, TextStrokeTransparency = 0.3 }):Play()
	if not stay then
		task.delay(2.5, function()
			TweenService:Create(titleLabel, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end)
	end
end

---------------------------------------------------------------------
-- Lighting moods
---------------------------------------------------------------------

local colorFx = Lighting:FindFirstChild("MochiColor") or make("ColorCorrectionEffect", { Name = "MochiColor" }, Lighting)

local MOODS = {
	cute = { ClockTime = 14, Brightness = 3, Ambient = Color3.fromRGB(170, 150, 160), OutdoorAmbient = Color3.fromRGB(200, 180, 190), tint = Color3.fromRGB(255, 240, 245), saturation = 0.15, contrast = 0, theme = "cute" },
	uneasy = { ClockTime = 17.7, Brightness = 2, Ambient = Color3.fromRGB(150, 120, 120), OutdoorAmbient = Color3.fromRGB(170, 130, 120), tint = Color3.fromRGB(255, 225, 210), saturation = -0.1, contrast = 0.1, theme = "cute" },
	bedroom = { ClockTime = 14, Brightness = 1, Ambient = Color3.fromRGB(170, 150, 170), OutdoorAmbient = Color3.fromRGB(170, 150, 170), tint = Color3.fromRGB(255, 235, 245), saturation = 0.2, contrast = 0, theme = "cute" },
	dark = { ClockTime = 0, Brightness = 0.5, Ambient = Color3.fromRGB(70, 40, 50), OutdoorAmbient = Color3.fromRGB(40, 25, 35), tint = Color3.fromRGB(255, 195, 205), saturation = -0.45, contrast = 0.25, theme = "dark" },
	outside = { ClockTime = 21, Brightness = 1, Ambient = Color3.fromRGB(70, 80, 110), OutdoorAmbient = Color3.fromRGB(70, 80, 110), tint = Color3.fromRGB(210, 220, 255), saturation = -0.2, contrast = 0.1, theme = "dark" },
}

local applyTheme -- defined below with the dialogue box

local function setMood(name)
	local mood = MOODS[name] or MOODS.cute
	TweenService:Create(Lighting, TweenInfo.new(2), {
		ClockTime = mood.ClockTime,
		Brightness = mood.Brightness,
		Ambient = mood.Ambient,
		OutdoorAmbient = mood.OutdoorAmbient,
	}):Play()
	TweenService:Create(colorFx, TweenInfo.new(2), {
		TintColor = mood.tint,
		Saturation = mood.saturation,
		Contrast = mood.contrast,
	}):Play()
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
-- Dialogue box
---------------------------------------------------------------------

local dialogueGui = make("ScreenGui", { Name = "MochiDialogue", ResetOnSpawn = false, DisplayOrder = 10, Enabled = false }, playerGui)

local box = make("Frame", {
	Size = UDim2.new(0.8, 0, 0.24, 0),
	Position = UDim2.new(0.5, 0, 0.97, 0),
	AnchorPoint = Vector2.new(0.5, 1),
}, dialogueGui)
corner(box, 16)
make("UISizeConstraint", { MaxSize = Vector2.new(900, 220), MinSize = Vector2.new(260, 110) }, box)
local boxStroke = make("UIStroke", { Thickness = 3 }, box)

local nameTag = make("TextLabel", {
	Size = UDim2.fromOffset(190, 34),
	Position = UDim2.new(0, 18, 0, -20),
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
}, box)
corner(nameTag, 10)

local bodyText = make("TextLabel", {
	Size = UDim2.new(1, -40, 1, -46),
	Position = UDim2.fromOffset(20, 22),
	BackgroundTransparency = 1,
	TextWrapped = true,
	TextSize = 24,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "",
}, box)

local hint = make("TextLabel", {
	Size = UDim2.fromOffset(120, 20),
	Position = UDim2.new(1, -16, 1, -8),
	AnchorPoint = Vector2.new(1, 1),
	BackgroundTransparency = 1,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "tap ▼",
}, box)

local clickCatcher = make("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	ZIndex = 5,
}, box)

local choiceFrame = make("Frame", {
	Size = UDim2.new(0.6, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(0.5, 0, 0.7, 0),
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Visible = false,
}, dialogueGui)
make("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center }, choiceFrame)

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

local typing = false
local skipTyping = false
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

local handleEffect -- defined below

local function typeText(text)
	bodyText.Text = text
	local total = 0
	for _ in utf8.graphemes(text) do
		total += 1
	end
	typing = true
	skipTyping = false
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
	for i, choice in ipairs(choices) do
		local button = make("TextButton", {
			Size = UDim2.new(1, 0, 0, 46),
			BackgroundColor3 = theme.button,
			Font = theme.font,
			TextScaled = true,
			TextColor3 = theme.text,
			Text = fillName(choice.text),
			LayoutOrder = i,
		}, choiceFrame)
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

-- Shows one line. Returns the picked choice number if the line had choices.
local function showLine(line)
	local speaker = line.speaker and SPEAKERS[line.speaker]
	if speaker then
		nameTag.Visible = true
		nameTag.Text = speaker.name
		nameTag.BackgroundColor3 = speaker.color
	else
		nameTag.Visible = false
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

local queue = {}
local running = false

local function runQueue()
	if running then
		return
	end
	running = true
	while #queue > 0 do
		local item = table.remove(queue, 1)
		dialogueGui.Enabled = true
		local picks = {}
		for i, line in ipairs(item.lines) do
			local index = showLine(line)
			if index then
				picks[tostring(i)] = index
				local reply = line.choices[index].reply
				if reply then
					if reply.text then
						showLine(reply)
					else
						for _, replyLine in ipairs(reply) do
							showLine(replyLine)
						end
					end
				end
			end
		end
		dialogueGui.Enabled = false
		remotes.DialogueDone:FireServer(item.id, picks)
	end
	running = false
end

remotes.Dialogue.OnClientEvent:Connect(function(id, lines)
	table.insert(queue, { id = id, lines = lines })
	task.spawn(runQueue)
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
				TweenService:Create(titleLabel, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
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
	end
end

remotes.Effect.OnClientEvent:Connect(handleEffect)
