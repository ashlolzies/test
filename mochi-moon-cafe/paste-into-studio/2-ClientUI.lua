-- ============================================================
-- MOCHI MOON CAFE - ClientUI
-- Make a *LocalScript* inside StarterPlayer > StarterPlayerScripts and paste ALL of this in.
-- (Generated from src/ by tools/build.py - edit the src files, not this one.)
-- ============================================================

--[[
	Mochi Moon Café - ClientUI  (LocalScript in StarterPlayer > StarterPlayerScripts)

	Everything on the player's screen:
		- Animated title screen (bunny barista, sleepy moon, petals, music)
		- Play Alone / Play with Friends menus
		- Lobby: petal counter, shop, premium passes, waiting-table card
		- Game: HUD, dialogue with choices, day title cards, endings
		- Lighting moods for every day (cosy at first... then less so)

	The screen is built FIRST, then it connects to the server. So even if the
	server script is missing you still see the title screen (and a warning in Output).
]]

---------------------------------------------------------------------
-- MUSIC: paste Roblox audio IDs here (numbers only)
-- In Studio: Toolbox > Creator Store > Audio. Try searching "lofi piano",
-- "music box", "rain ambience", "horror drone". Right-click a sound >
-- "Copy Asset ID" and paste the number between the quotes.
-- Leave a slot empty ("") for silence.
---------------------------------------------------------------------
local MUSIC = {
	title = "", -- title screen
	lobby = "", -- Sakura Street
	cafe = "", -- days 1-3, and waking up on day 6
	uneasy = "", -- days 4-5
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
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

---------------------------------------------------------------------
-- Style
---------------------------------------------------------------------

local function face(enumFont, weight)
	local family = Font.fromEnum(enumFont).Family
	return Font.new(family, weight or Enum.FontWeight.Regular, Enum.FontStyle.Normal)
end

local SERIF = face(Enum.Font.Garamond)
local SERIF_BOLD = face(Enum.Font.Garamond, Enum.FontWeight.Bold)
local SOFT = face(Enum.Font.Nunito)
local SOFT_BOLD = face(Enum.Font.Nunito, Enum.FontWeight.Bold)
local CREEPY = face(Enum.Font.SpecialElite)

local CREAM = Color3.fromRGB(255, 247, 240)
local BLUSH = Color3.fromRGB(255, 214, 224)
local ROSE = Color3.fromRGB(232, 140, 166)
local PLUM = Color3.fromRGB(104, 52, 78)
local NIGHT = Color3.fromRGB(34, 22, 38)
local GOLD = Color3.fromRGB(244, 196, 112)
local WINE = Color3.fromRGB(150, 30, 56)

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

local function stroke(parent, color, thickness, transparency)
	return make("UIStroke", { Color = color, Thickness = thickness or 1.5, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

local function tween(inst, seconds, goal, style, direction)
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function text(parent, props)
	local l = make("TextLabel", { BackgroundTransparency = 1, FontFace = SOFT, TextScaled = true, TextColor3 = CREAM, Text = "", BorderSizePixel = 0 }, parent)
	for key, value in pairs(props) do
		l[key] = value
	end
	return l
end

local function box(parent, props)
	local f = make("Frame", { BorderSizePixel = 0, BackgroundColor3 = CREAM }, parent)
	for key, value in pairs(props) do
		f[key] = value
	end
	return f
end

local function circle(parent, size, position, color, z)
	local f = box(parent, { Size = size, Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, ZIndex = z or 1 })
	corner(f)
	return f
end

local function screen(name, order, enabled)
	return make("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, Enabled = enabled ~= false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
end

local function fillName(str)
	return (string.gsub(str or "", "{name}", player.DisplayName))
end

-- Fixed-size panels shrink on small (phone) screens
local scaled = {}
local function currentScale()
	local size = camera.ViewportSize
	return math.clamp(math.min(size.X / 1280, size.Y / 760), 0.55, 1.25)
end
local function autoScale(gui)
	local s = make("UIScale", { Scale = currentScale() }, gui)
	table.insert(scaled, s)
	return s
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	local value = currentScale()
	for _, s in ipairs(scaled) do
		s.Scale = value
	end
end)

-- Small drawn icons (no emoji anywhere)
local function coinIcon(parent, size, position)
	local coin = circle(parent, UDim2.fromOffset(size, size), position, GOLD, 3)
	stroke(coin, Color3.fromRGB(190, 130, 60), 2)
	circle(coin, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(255, 226, 160), 4)
	return coin
end

local function petalIcon(parent, size, position)
	local holder = box(parent, { Size = UDim2.fromOffset(size, size), Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3 })
	for i = 0, 4 do
		local angle = math.rad(i * 72)
		local p = circle(holder, UDim2.fromScale(0.42, 0.56), UDim2.fromScale(0.5 + math.sin(angle) * 0.24, 0.5 - math.cos(angle) * 0.24), Color3.fromRGB(255, 178, 204), 3)
		p.Rotation = i * 72
	end
	circle(holder, UDim2.fromScale(0.26, 0.26), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(255, 232, 160), 4)
	return holder
end

-- Pill-shaped button with a gentle hover lift
local function button(parent, label, size, position, style)
	style = style or "cream"
	local bg = style == "rose" and ROSE or (style == "dark" and Color3.fromRGB(70, 40, 62) or CREAM)
	local fg = style == "cream" and PLUM or CREAM
	local b = make("TextButton", {
		Size = size,
		Position = position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = bg,
		AutoButtonColor = false,
		FontFace = SOFT_BOLD,
		Text = label,
		TextScaled = true,
		TextColor3 = fg,
		ZIndex = 20,
	}, parent)
	corner(b)
	stroke(b, style == "cream" and ROSE or CREAM, 2, 0.2)
	make("UIPadding", { PaddingTop = UDim.new(0.26, 0), PaddingBottom = UDim.new(0.26, 0), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, b)
	local s = make("UIScale", {}, b)
	b.MouseEnter:Connect(function()
		tween(s, 0.15, { Scale = 1.06 })
	end)
	b.MouseLeave:Connect(function()
		tween(s, 0.15, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		tween(s, 0.08, { Scale = 0.96 })
	end)
	b.MouseButton1Up:Connect(function()
		tween(s, 0.12, { Scale = 1.06 })
	end)
	return b, s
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
-- Vignette (soft dark edges, stronger as the story gets darker)
---------------------------------------------------------------------

local vignetteGui = screen("MochiVignette", 0)
local vignetteParts = {}
for i, spec in ipairs({
	{ UDim2.new(1, 0, 0.35, 0), UDim2.fromScale(0, 0), 90 },
	{ UDim2.new(1, 0, 0.35, 0), UDim2.fromScale(0, 0.65), -90 },
	{ UDim2.new(0.3, 0, 1, 0), UDim2.fromScale(0, 0), 0 },
	{ UDim2.new(0.3, 0, 1, 0), UDim2.fromScale(0.7, 0), 180 },
}) do
	local f = box(vignetteGui, { Size = spec[1], Position = spec[2], BackgroundColor3 = Color3.fromRGB(20, 8, 18) })
	make("UIGradient", { Rotation = spec[3], Transparency = NumberSequence.new(0, 1) }, f)
	vignetteParts[i] = f
end
local function setVignette(strength, color)
	for _, f in ipairs(vignetteParts) do
		tween(f, 2, { BackgroundTransparency = 1 - strength, BackgroundColor3 = color or Color3.fromRGB(20, 8, 18) })
	end
end

---------------------------------------------------------------------
-- Lighting moods: dark but cute
---------------------------------------------------------------------

local colorFx = Lighting:FindFirstChild("MochiColor") or make("ColorCorrectionEffect", { Name = "MochiColor" }, Lighting)
local bloom = Lighting:FindFirstChild("MochiBloom") or make("BloomEffect", { Name = "MochiBloom", Intensity = 0.7, Size = 30, Threshold = 1.4 }, Lighting)
if not Lighting:FindFirstChild("MochiDepth") then
	make("DepthOfFieldEffect", { Name = "MochiDepth", FarIntensity = 0.2, FocusDistance = 40, InFocusRadius = 45, NearIntensity = 0 }, Lighting)
end
local blur = Lighting:FindFirstChild("MochiBlur") or make("BlurEffect", { Name = "MochiBlur", Size = 0 }, Lighting)

local MOODS = {
	-- name = time of day, light, tint, fog, how dark the edges are
	title = { clock = 18.3, bright = 1.6, ambient = Color3.fromRGB(150, 110, 140), tint = Color3.fromRGB(255, 222, 236), sat = 0.12, contrast = 0.08, haze = 2.2, density = 0.36, atmo = Color3.fromRGB(240, 170, 200), bloom = 0.9, vignette = 0.55, theme = "cute" },
	lobby = { clock = 18.1, bright = 1.8, ambient = Color3.fromRGB(150, 115, 140), tint = Color3.fromRGB(255, 228, 238), sat = 0.1, contrast = 0.06, haze = 1.8, density = 0.33, atmo = Color3.fromRGB(240, 180, 205), bloom = 0.8, vignette = 0.35, theme = "cute" },
	day1 = { clock = 16.4, bright = 2.4, ambient = Color3.fromRGB(165, 140, 145), tint = Color3.fromRGB(255, 236, 228), sat = 0.12, contrast = 0.05, haze = 1.2, density = 0.3, atmo = Color3.fromRGB(255, 205, 190), bloom = 0.7, vignette = 0.25, theme = "cute" },
	day2 = { clock = 17.6, bright = 2, ambient = Color3.fromRGB(160, 125, 145), tint = Color3.fromRGB(255, 226, 232), sat = 0.1, contrast = 0.07, haze = 1.6, density = 0.33, atmo = Color3.fromRGB(245, 180, 195), bloom = 0.8, vignette = 0.3, theme = "cute" },
	day3 = { clock = 18.4, bright = 1.6, ambient = Color3.fromRGB(140, 110, 145), tint = Color3.fromRGB(240, 220, 245), sat = 0.04, contrast = 0.1, haze = 2, density = 0.36, atmo = Color3.fromRGB(200, 160, 215), bloom = 0.9, vignette = 0.4, theme = "cute" },
	day3late = { clock = 20.2, bright = 0.9, ambient = Color3.fromRGB(95, 80, 125), tint = Color3.fromRGB(215, 205, 250), sat = -0.05, contrast = 0.14, haze = 2.3, density = 0.4, atmo = Color3.fromRGB(110, 95, 160), bloom = 1, vignette = 0.5, theme = "cute" },
	day4 = { clock = 19.6, bright = 0.9, ambient = Color3.fromRGB(85, 90, 120), tint = Color3.fromRGB(205, 220, 245), sat = -0.12, contrast = 0.16, haze = 2.6, density = 0.45, atmo = Color3.fromRGB(90, 105, 140), bloom = 1, vignette = 0.6, theme = "cute" },
	day5 = { clock = 21, bright = 0.6, ambient = Color3.fromRGB(95, 60, 80), tint = Color3.fromRGB(250, 205, 215), sat = -0.15, contrast = 0.2, haze = 2.8, density = 0.48, atmo = Color3.fromRGB(110, 55, 75), bloom = 1.1, vignette = 0.72, vcolor = Color3.fromRGB(40, 4, 14), theme = "cute" },
	bedroom = { clock = 12.5, bright = 1.6, ambient = Color3.fromRGB(190, 160, 180), tint = Color3.fromRGB(255, 232, 244), sat = 0.22, contrast = -0.02, haze = 0.6, density = 0.28, atmo = Color3.fromRGB(255, 220, 235), bloom = 1.4, vignette = 0.45, vcolor = Color3.fromRGB(255, 200, 225), blur = 3, theme = "cute" },
	dark = { clock = 0, bright = 0.2, ambient = Color3.fromRGB(55, 30, 42), tint = Color3.fromRGB(255, 190, 200), sat = -0.45, contrast = 0.3, haze = 2.8, density = 0.5, atmo = Color3.fromRGB(70, 25, 40), bloom = 1, vignette = 0.85, vcolor = Color3.fromRGB(30, 0, 8), theme = "dark" },
	outside = { clock = 22, bright = 0.7, ambient = Color3.fromRGB(70, 80, 115), tint = Color3.fromRGB(205, 215, 255), sat = -0.2, contrast = 0.12, haze = 2.2, density = 0.4, atmo = Color3.fromRGB(70, 80, 130), bloom = 0.9, vignette = 0.5, theme = "dark" },
}

local applyTheme -- set below with the dialogue box

local function setMood(name)
	local mood = MOODS[name] or MOODS.day1
	tween(Lighting, 2.5, { ClockTime = mood.clock, Brightness = mood.bright, Ambient = mood.ambient, OutdoorAmbient = mood.ambient })
	tween(colorFx, 2.5, { TintColor = mood.tint, Saturation = mood.sat, Contrast = mood.contrast })
	tween(bloom, 2.5, { Intensity = mood.bloom })
	tween(blur, 2.5, { Size = mood.blur or 0 })
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		tween(atmosphere, 2.5, { Haze = mood.haze, Color = mood.atmo, Density = mood.density })
	end
	setVignette(mood.vignette, mood.vcolor)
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
			colorFx.Brightness = (i % 2 == 1) and -0.6 or 0
			task.wait(math.random(4, 14) / 100)
		end
		colorFx.Brightness = 0
		flickering = false
	end)
end

---------------------------------------------------------------------
-- Popups (coins, petals, whispers)
---------------------------------------------------------------------

local popupGui = screen("MochiPopups", 25)
local popupHolder = box(popupGui, { Size = UDim2.fromOffset(560, 300), Position = UDim2.fromScale(0.5, 0.17), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1 })
autoScale(popupHolder)
make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, popupHolder)
local popupCount = 0

local function showPopup(message, kind)
	popupCount += 1
	local dark = kind == "whisper"
	local pill = box(popupHolder, { Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = dark and Color3.fromRGB(40, 16, 28) or CREAM, BackgroundTransparency = 1, LayoutOrder = popupCount })
	corner(pill)
	local line = stroke(pill, dark and WINE or ROSE, 1.5, 1)
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, pill)
	local label = text(pill, { Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 20, FontFace = dark and CREEPY or SOFT_BOLD, TextColor3 = dark and Color3.fromRGB(255, 190, 200) or PLUM, Text = fillName(message), TextTransparency = 1 })
	tween(pill, 0.3, { BackgroundTransparency = 0.08 })
	tween(line, 0.3, { Transparency = 0.2 })
	tween(label, 0.3, { TextTransparency = 0 })
	task.delay(dark and 4 or 3, function()
		tween(pill, 0.6, { BackgroundTransparency = 1 })
		tween(line, 0.6, { Transparency = 1 })
		tween(label, 0.6, { TextTransparency = 1 }).Completed:Wait()
		pill:Destroy()
	end)
end

---------------------------------------------------------------------
-- In-game HUD
---------------------------------------------------------------------

local hudGui = screen("MochiHUD", 2, false)
local DAY_WORDS = { "Day One", "Day Two", "Day Three", "Day Four", "Day Five" }

local statsCard = box(hudGui, { Size = UDim2.fromOffset(220, 84), Position = UDim2.fromOffset(16, 56), BackgroundColor3 = CREAM, BackgroundTransparency = 0.06 })
autoScale(statsCard)
corner(statsCard, 18)
stroke(statsCard, ROSE, 2, 0.3)
local dayLabel = text(statsCard, { Size = UDim2.new(1, -28, 0, 34), Position = UDim2.fromOffset(16, 8), FontFace = SERIF_BOLD, TextColor3 = PLUM, TextXAlignment = Enum.TextXAlignment.Left, Text = "Day One" })
box(statsCard, { Size = UDim2.new(1, -32, 0, 1), Position = UDim2.fromOffset(16, 45), BackgroundColor3 = ROSE, BackgroundTransparency = 0.5 })
coinIcon(statsCard, 22, UDim2.fromOffset(29, 64))
local coinsLabel = text(statsCard, { Size = UDim2.new(1, -60, 0, 24), Position = UDim2.fromOffset(48, 52), FontFace = SOFT_BOLD, TextColor3 = PLUM, TextXAlignment = Enum.TextXAlignment.Left, Text = "0 coins" })

local objectivePill = box(hudGui, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, 0, 0, 58), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = NIGHT, BackgroundTransparency = 0.25, Visible = false })
autoScale(objectivePill)
corner(objectivePill)
make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, objectivePill)
local objectiveLabel = text(objectivePill, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 20, FontFace = SOFT_BOLD, Text = "" })

local function ticket(y)
	local card = box(hudGui, { Size = UDim2.fromOffset(220, 46), Position = UDim2.fromOffset(16, y), BackgroundColor3 = CREAM, BackgroundTransparency = 0.06, Visible = false })
	autoScale(card)
	corner(card, 12)
	stroke(card, ROSE, 1.5, 0.4)
	local tag = text(card, { Size = UDim2.new(0, 70, 1, -16), Position = UDim2.fromOffset(12, 8), FontFace = SOFT, TextColor3 = ROSE, TextXAlignment = Enum.TextXAlignment.Left })
	local value = text(card, { Size = UDim2.new(1, -92, 1, -16), Position = UDim2.fromOffset(82, 8), FontFace = SOFT_BOLD, TextColor3 = PLUM, TextXAlignment = Enum.TextXAlignment.Left })
	return card, tag, value
end
local orderCard, orderTag, orderValue = ticket(150)
orderTag.Text = "order"
local holdCard, holdTag, holdValue = ticket(204)
holdTag.Text = "holding"

local timerLabel = text(hudGui, { Size = UDim2.fromOffset(200, 60), Position = UDim2.new(1, -20, 0, 54), AnchorPoint = Vector2.new(1, 0), FontFace = CREEPY, TextColor3 = Color3.fromRGB(255, 80, 100), Visible = false })
autoScale(timerLabel)
make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, timerLabel)

local groupSize = 1
local function onHUD(state)
	if not state or state.hidden then
		hudGui.Enabled = false
		return
	end
	hudGui.Enabled = true
	groupSize = state.players or 1
	local day = state.day or 1
	statsCard.Visible = day <= 5
	dayLabel.Text = DAY_WORDS[day] or "Day Six"
	coinsLabel.Text = tostring(state.coins or 0) .. " coins"
	objectivePill.Visible = (state.objective or "") ~= ""
	objectiveLabel.Text = state.objective or ""
	orderCard.Visible = state.order ~= nil
	orderValue.Text = state.order or ""
	holdCard.Visible = state.holding ~= nil
	holdValue.Text = state.holding or ""
	if state.timer then
		timerLabel.Visible = true
		timerLabel.Text = string.format("%d:%02d", state.timer // 60, state.timer % 60)
	else
		timerLabel.Visible = false
	end
end

---------------------------------------------------------------------
-- Lobby: petals counter + waiting-table card
---------------------------------------------------------------------

local lobbyHud = screen("MochiLobbyHUD", 2, false)
local petalCard = box(lobbyHud, { Size = UDim2.fromOffset(170, 50), Position = UDim2.fromOffset(16, 56), BackgroundColor3 = CREAM, BackgroundTransparency = 0.06 })
autoScale(petalCard)
corner(petalCard)
stroke(petalCard, ROSE, 2, 0.3)
petalIcon(petalCard, 30, UDim2.fromOffset(30, 25))
local petalLabel = text(petalCard, { Size = UDim2.new(1, -70, 0, 26), Position = UDim2.fromOffset(54, 12), FontFace = SOFT_BOLD, TextColor3 = PLUM, TextXAlignment = Enum.TextXAlignment.Left, Text = "0 petals" })
local petalsNow = 0
local function setPetals(amount)
	petalsNow = amount
	petalLabel.Text = tostring(amount) .. " petals"
	local s = petalCard:FindFirstChildOfClass("UIScale")
	if s then
		local base = currentScale()
		s.Scale = base * 1.12
		tween(s, 0.3, { Scale = base })
	end
end

local tipLabel = text(lobbyHud, { Size = UDim2.new(0.6, 0, 0, 24), Position = UDim2.new(0.5, 0, 1, -18), AnchorPoint = Vector2.new(0.5, 1), TextScaled = false, TextSize = 17, TextColor3 = CREAM, TextTransparency = 0.15, Text = "collect glowing petals  ·  spend them at Sakura Goods  ·  step into a café table to play with friends" })
make("UIStroke", { Color = PLUM, Thickness = 1.5, Transparency = 0.4 }, tipLabel)

local waitGui = screen("MochiWaiting", 3, false)
local waitCard = box(waitGui, { Size = UDim2.fromOffset(360, 150), Position = UDim2.new(0.5, 0, 1, -50), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = CREAM, BackgroundTransparency = 0.04 })
autoScale(waitCard)
corner(waitCard, 22)
stroke(waitCard, ROSE, 2, 0.2)
local waitTitle = text(waitCard, { Size = UDim2.new(1, -40, 0, 36), Position = UDim2.fromOffset(20, 12), FontFace = SERIF_BOLD, TextColor3 = PLUM, Text = "Table for Two" })
local waitSeats = box(waitCard, { Size = UDim2.new(1, -40, 0, 18), Position = UDim2.fromOffset(20, 54), BackgroundTransparency = 1 })
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10) }, waitSeats)
local waitInfo = text(waitCard, { Size = UDim2.new(1, -40, 0, 24), Position = UDim2.fromOffset(20, 80), FontFace = SOFT_BOLD, TextColor3 = ROSE, Text = "" })
local waitBarBack = box(waitCard, { Size = UDim2.new(1, -60, 0, 6), Position = UDim2.fromOffset(30, 114), BackgroundColor3 = BLUSH })
corner(waitBarBack)
local waitBar = box(waitBarBack, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = ROSE })
corner(waitBar)
text(waitCard, { Size = UDim2.new(1, -40, 0, 16), Position = UDim2.fromOffset(20, 126), TextColor3 = Color3.fromRGB(170, 130, 145), Text = "step outside to leave" })
local NUMBER_WORDS = { "One", "Two", "Three", "Four", "Five" }

local function onLobbyStatus(status)
	if not status then
		waitGui.Enabled = false
		return
	end
	waitGui.Enabled = true
	waitTitle.Text = "Table for " .. (NUMBER_WORDS[status.capacity] or tostring(status.capacity))
	for _, child in ipairs(waitSeats:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for i = 1, status.capacity do
		local seat = box(waitSeats, { Size = UDim2.fromOffset(18, 18), BackgroundColor3 = i <= status.count and ROSE or BLUSH, LayoutOrder = i })
		corner(seat)
	end
	if status.full then
		waitInfo.Text = "This table is full. Try another one."
		waitBar.Size = UDim2.fromScale(0, 1)
	elseif status.countdown then
		waitInfo.Text = (status.count == 1 and "waiting for friends" or (status.count .. " here")) .. "  ·  opening in " .. status.countdown
		tween(waitBar, 0.5, { Size = UDim2.fromScale(math.clamp(status.countdown / 30, 0, 1), 1) }, Enum.EasingStyle.Linear)
	else
		waitInfo.Text = status.count .. " here"
	end
end

-- Petals you collected hide on your screen for a minute
local function hidePetal(petal)
	if typeof(petal) ~= "Instance" or not petal:IsA("BasePart") then
		return
	end
	local old = petal:GetAttribute("ShownTransparency") or petal.Transparency
	petal:SetAttribute("ShownTransparency", old)
	petal.Transparency = 1
	local emitter = petal:FindFirstChildOfClass("ParticleEmitter")
	if emitter then
		emitter.Enabled = false
	end
	task.delay(60, function()
		if petal.Parent then
			petal.Transparency = old
			if emitter then
				emitter.Enabled = true
			end
		end
	end)
end

-- Gentle spin + bob for the lobby petals (on your screen only)
task.spawn(function()
	local lobby = workspace:WaitForChild("SakuraLobby", 60)
	local folder = lobby and lobby:WaitForChild("Petals", 10)
	if not folder then
		return
	end
	local list = {}
	for _, p in ipairs(folder:GetChildren()) do
		if p:IsA("BasePart") then
			table.insert(list, { part = p, base = p.CFrame, phase = math.random() * 6 })
		end
	end
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		if not lobbyHud.Enabled then
			return
		end
		for _, item in ipairs(list) do
			item.part.CFrame = item.base * CFrame.new(0, math.sin(t * 2 + item.phase) * 0.35, 0) * CFrame.Angles(0, t * 1.5 + item.phase, 0)
		end
	end)
end)

---------------------------------------------------------------------
-- Fades, day title cards, endings, loading
---------------------------------------------------------------------

local fadeGui = screen("MochiFade", 10)
local fadeFrame = box(fadeGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 6, 12), BackgroundTransparency = 1, ZIndex = 1 })

local card = box(fadeGui, { Size = UDim2.fromOffset(700, 200), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
autoScale(card)
local cardKicker = text(card, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 0), FontFace = SOFT_BOLD, TextColor3 = ROSE, TextTransparency = 1, ZIndex = 3 })
local cardTitle = text(card, { Size = UDim2.new(1, 0, 0, 96), Position = UDim2.fromOffset(0, 32), FontFace = SERIF, TextColor3 = CREAM, TextTransparency = 1, ZIndex = 3 })
local cardLine = box(card, { Size = UDim2.fromOffset(0, 1), Position = UDim2.new(0.5, 0, 0, 138), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = ROSE, ZIndex = 3 })
local cardSub = text(card, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 150), FontFace = SOFT, TextColor3 = BLUSH, TextTransparency = 1, ZIndex = 3 })

local function fade(direction)
	tween(fadeFrame, 1.2, { BackgroundTransparency = direction == "out" and 0 or 1 })
end

local cardToken = 0
local function showCard(kicker, title, subtitle, seconds, creepy)
	cardToken += 1
	local token = cardToken
	cardKicker.Text = string.upper(kicker or "")
	cardKicker.FontFace = creepy and CREEPY or SOFT_BOLD
	cardKicker.TextColor3 = creepy and Color3.fromRGB(220, 70, 90) or ROSE
	cardTitle.Text = fillName(title or "")
	cardTitle.MaxVisibleGraphemes = 0
	cardSub.Text = fillName(subtitle or "")
	tween(cardKicker, 0.8, { TextTransparency = 0 })
	cardTitle.TextTransparency = 0
	cardLine.Size = UDim2.fromOffset(0, 1)
	tween(cardLine, 1.2, { Size = UDim2.fromOffset(220, 1) }, Enum.EasingStyle.Sine)
	task.spawn(function()
		local count = utf8.len(cardTitle.Text) or 0
		for i = 1, count do
			if token ~= cardToken then
				return
			end
			cardTitle.MaxVisibleGraphemes = i
			task.wait(0.06)
		end
		cardTitle.MaxVisibleGraphemes = -1
	end)
	task.delay(0.9, function()
		if token == cardToken then
			tween(cardSub, 1, { TextTransparency = 0.1 })
		end
	end)
	if seconds then
		task.delay(seconds, function()
			if token == cardToken then
				tween(cardKicker, 0.8, { TextTransparency = 1 })
				tween(cardTitle, 0.8, { TextTransparency = 1 })
				tween(cardSub, 0.8, { TextTransparency = 1 })
				tween(cardLine, 0.8, { Size = UDim2.fromOffset(0, 1) })
			end
		end)
	end
end

-- Loading screen
local TIPS = {
	"Be nice to the regulars. They notice everything.",
	"Every choice you make is remembered.",
	"Theo loves a hard worker.",
	"Look closely at the photos on the wall.",
	"If someone warns you, maybe listen.",
	"There are four endings. Can you find them all?",
}
local loading = box(fadeGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(60, 34, 58), Visible = false, ZIndex = 20 })
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(120, 70, 105), Color3.fromRGB(40, 24, 44)) }, loading)
local loadingInner = box(loading, { Size = UDim2.fromOffset(520, 260), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 21 })
autoScale(loadingInner)
local cupHolder = box(loadingInner, { Size = UDim2.fromOffset(90, 90), Position = UDim2.fromOffset(260, 60), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 21 })
local cupBody = box(cupHolder, { Size = UDim2.fromOffset(54, 46), Position = UDim2.fromOffset(18, 34), BackgroundColor3 = CREAM, ZIndex = 22 })
corner(cupBody, 14)
local cupHandle = box(cupHolder, { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(64, 44), BackgroundTransparency = 1, ZIndex = 22 })
corner(cupHandle)
stroke(cupHandle, CREAM, 5)
box(cupBody, { Size = UDim2.new(1, -12, 0, 6), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = ROSE, ZIndex = 23 })
local steam = {}
for i = 1, 3 do
	local s = box(cupHolder, { Size = UDim2.fromOffset(5, 18), Position = UDim2.fromOffset(28 + (i - 1) * 14, 20), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = CREAM, BackgroundTransparency = 0.4, ZIndex = 22 })
	corner(s)
	steam[i] = s
end
local loadingText = text(loadingInner, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 130), FontFace = SERIF, TextColor3 = CREAM, Text = "Opening the café", ZIndex = 21 })
local loadingTip = text(loadingInner, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 186), FontFace = SOFT, TextColor3 = BLUSH, Text = "", ZIndex = 21 })

local function showLoading()
	if loading.Visible then
		return
	end
	loading.Visible = true
	fadeFrame.BackgroundTransparency = 0
	loadingTip.Text = TIPS[math.random(#TIPS)]
	task.spawn(function()
		local t = 0
		while loading.Visible do
			t += task.wait()
			loadingText.Text = "Opening the café" .. string.rep(".", math.floor(t * 2) % 4)
			for i, s in ipairs(steam) do
				local k = (t * 0.8 + i * 0.33) % 1
				s.Position = UDim2.fromOffset(28 + (i - 1) * 14 + math.sin(t * 3 + i) * 3, 30 - k * 24)
				s.BackgroundTransparency = 0.3 + k * 0.7
			end
		end
	end)
end
local function hideLoading()
	loading.Visible = false
end

---------------------------------------------------------------------
-- Dialogue box
---------------------------------------------------------------------

local THEMES = {
	cute = { bg = Color3.fromRGB(40, 26, 42), bgT = 0.08, stroke = ROSE, text = CREAM, font = SOFT, button = CREAM, buttonText = PLUM, hint = BLUSH },
	dark = { bg = Color3.fromRGB(14, 8, 12), bgT = 0.04, stroke = WINE, text = Color3.fromRGB(240, 212, 220), font = CREEPY, button = Color3.fromRGB(60, 18, 30), buttonText = Color3.fromRGB(255, 205, 215), hint = Color3.fromRGB(200, 90, 110) },
}
local theme = THEMES.cute

local SPEAKERS = {
	Theo = { name = "Theo", color = Color3.fromRGB(236, 130, 160) },
	Hooded = { name = "Hooded Stranger", color = Color3.fromRGB(96, 96, 118) },
	Milo = { name = "Milo", color = Color3.fromRGB(100, 140, 220) },
	You = { name = "You", color = Color3.fromRGB(160, 125, 220) },
	Note = { name = "Note", color = Color3.fromRGB(184, 146, 100) },
	Phone = { name = "Phone", color = Color3.fromRGB(80, 170, 140) },
}

local dialogueGui = screen("MochiDialogue", 40, false)
local dialogBox = box(dialogueGui, { Size = UDim2.fromOffset(820, 190), Position = UDim2.new(0.5, 0, 1, -28), AnchorPoint = Vector2.new(0.5, 1) })
autoScale(dialogBox)
corner(dialogBox, 22)
local boxStroke = stroke(dialogBox, ROSE, 2, 0.15)
local nameTag = text(dialogBox, { Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(26, -18), BackgroundTransparency = 0, TextScaled = false, TextSize = 22, FontFace = SERIF_BOLD, TextColor3 = CREAM, ZIndex = 3 })
corner(nameTag)
make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, nameTag)
local bodyText = text(dialogBox, { Size = UDim2.new(1, -56, 1, -58), Position = UDim2.fromOffset(28, 30), TextScaled = false, TextSize = 24, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.15 })
local hint = text(dialogBox, { Size = UDim2.fromOffset(160, 20), Position = UDim2.new(1, -22, 1, -14), AnchorPoint = Vector2.new(1, 1), TextScaled = false, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, Text = "tap to continue" })
local clickCatcher = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, dialogBox)
local choiceFrame = box(dialogueGui, { Size = UDim2.fromOffset(520, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(0.5, 0, 1, -240), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false })
autoScale(choiceFrame)
make("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, choiceFrame)

applyTheme = function(name)
	theme = THEMES[name] or THEMES.cute
	dialogBox.BackgroundColor3 = theme.bg
	dialogBox.BackgroundTransparency = theme.bgT
	boxStroke.Color = theme.stroke
	bodyText.FontFace = theme.font
	bodyText.TextColor3 = theme.text
	hint.FontFace = theme.font
	hint.TextColor3 = theme.hint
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
	if not processed and (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
		onPress()
	end
end)

local handleEffect -- defined at the bottom

local function typeText(str)
	bodyText.Text = str
	local total = utf8.len(str) or #str
	typing, skipTyping = true, false
	for i = 1, total do
		if skipTyping then
			break
		end
		bodyText.MaxVisibleGraphemes = i
		local ch = string.sub(str, i, i)
		task.wait((ch == "." or ch == "?" or ch == "!") and 0.12 or (ch == "," and 0.06 or 0.022))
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
	for i, choiceText in ipairs(choices) do
		local b = make("TextButton", { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = theme.button, AutoButtonColor = true, FontFace = theme.font == CREEPY and CREEPY or SOFT_BOLD, TextScaled = true, TextColor3 = theme.buttonText, Text = fillName(choiceText), LayoutOrder = i, BackgroundTransparency = 1, TextTransparency = 1 }, choiceFrame)
		corner(b, 14)
		stroke(b, theme.stroke, 1.5, 0.2)
		make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, b)
		task.delay(i * 0.07, function()
			tween(b, 0.25, { BackgroundTransparency = 0.04, TextTransparency = 0 })
		end)
		b.Activated:Connect(function()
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

local function showLine(line)
	local speaker = line.speaker and SPEAKERS[line.speaker]
	nameTag.Visible = speaker ~= nil
	if speaker then
		nameTag.Text = speaker.name
		nameTag.BackgroundColor3 = speaker.color
	end
	bodyText.FontFace = (line.speaker == nil) and SERIF or theme.font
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

local remotes -- filled in once the server is found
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
		if item.id and remotes then
			remotes.DialogueDone:FireServer(item.id, pick)
			if pick and groupSize > 1 and #queue == 0 then
				showPopup("waiting for everyone to choose...")
			end
		end
	end
	running = false
end

local function queueDialogue(id, lines)
	table.insert(queue, { id = id, lines = lines })
	task.spawn(runQueue)
end

---------------------------------------------------------------------
-- Shop + premium panels
---------------------------------------------------------------------

local shopGui = screen("MochiShop", 35, false)
local shopDim = box(shopGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5 })
local shopPanel = box(shopGui, { Size = UDim2.fromOffset(560, 470), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CREAM })
autoScale(shopPanel)
corner(shopPanel, 26)
stroke(shopPanel, ROSE, 3, 0.1)
local shopHeader = box(shopPanel, { Size = UDim2.new(1, 0, 0, 86), BackgroundColor3 = ROSE })
corner(shopHeader, 26)
box(shopHeader, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -26), BackgroundColor3 = ROSE })
local shopTitle = text(shopHeader, { Size = UDim2.new(1, -40, 0, 42), Position = UDim2.fromOffset(20, 10), FontFace = SERIF_BOLD, TextColor3 = CREAM, Text = "Sakura Goods" })
local shopSubtitle = text(shopHeader, { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 54), FontFace = SOFT, TextColor3 = CREAM, Text = "" })
local shopList = make("ScrollingFrame", { Size = UDim2.new(1, -36, 1, -170), Position = UDim2.fromOffset(18, 100), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = ROSE, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, shopPanel)
make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, shopList)
local shopClose = button(shopPanel, "Close", UDim2.fromOffset(160, 44), UDim2.new(0.5, 0, 1, -36), "rose")
local function closeShop()
	shopGui.Enabled = false
end
shopClose.Activated:Connect(closeShop)
shopDim.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		closeShop()
	end
end)

local function shopRow(order, name, desc, priceText, iconKind, state, onBuy)
	local row = box(shopList, { Size = UDim2.new(1, -8, 0, 84), BackgroundColor3 = Color3.fromRGB(255, 238, 242), LayoutOrder = order })
	corner(row, 16)
	local badge = circle(row, UDim2.fromOffset(52, 52), UDim2.fromOffset(42, 42), CREAM, 2)
	stroke(badge, ROSE, 2, 0.3)
	if iconKind == "petal" then
		petalIcon(badge, 34, UDim2.fromScale(0.5, 0.5))
	else
		local moon = circle(badge, UDim2.fromOffset(30, 30), UDim2.fromScale(0.5, 0.5), GOLD, 3)
		circle(moon, UDim2.fromOffset(24, 24), UDim2.fromScale(0.75, 0.35), CREAM, 4)
	end
	text(row, { Size = UDim2.new(1, -230, 0, 26), Position = UDim2.fromOffset(80, 12), FontFace = SERIF_BOLD, TextColor3 = PLUM, TextXAlignment = Enum.TextXAlignment.Left, Text = name })
	text(row, { Size = UDim2.new(1, -230, 0, 36), Position = UDim2.fromOffset(80, 40), TextScaled = false, TextSize = 15, TextWrapped = true, TextColor3 = Color3.fromRGB(140, 100, 120), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = desc or "" })
	local label = state == "owned" and "Owned" or (state == "soon" and "Coming soon" or priceText)
	local b = button(row, label, UDim2.fromOffset(130, 42), UDim2.new(1, -76, 0.5, 0), state == "buy" and "rose" or "cream")
	if state == "buy" then
		b.Activated:Connect(onBuy)
	else
		b.AutoButtonColor = false
		b.TextTransparency = 0.35
	end
end

local function clearShop()
	for _, child in ipairs(shopList:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

local function openShop(state)
	clearShop()
	shopTitle.Text = "Sakura Goods"
	shopSubtitle.Text = "you have " .. tostring(state.petals or petalsNow) .. " petals"
	setPetals(state.petals or petalsNow)
	for i, item in ipairs(state.items or {}) do
		shopRow(i, item.name, item.desc, item.price .. " petals", "petal", item.owned and "owned" or "buy", function()
			if remotes then
				remotes.Shop:FireServer("buy", item.id)
			end
		end)
	end
	shopGui.Enabled = true
end

local function openPremium(passes)
	clearShop()
	shopTitle.Text = "Premium Passes"
	shopSubtitle.Text = "support the café with Robux"
	for i, pass in ipairs(passes or {}) do
		local state = pass.owned and "owned" or ((pass.id or 0) == 0 and "soon" or "buy")
		shopRow(i, pass.name, pass.desc, "Buy", "moon", state, function()
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end)
	end
	shopGui.Enabled = true
end

---------------------------------------------------------------------
-- Title screen
---------------------------------------------------------------------

local profile = { soloDay = nil, endings = 0, totalEndings = 4 }

local titleGui = screen("MochiTitle", 30, false)
local titleRoot = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, titleGui)

-- Dusky sky wash over the 3D lobby behind it
local sky = box(titleRoot, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15 })
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 46, 96)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(214, 128, 160)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 196, 196)),
	}),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.55, 0.55),
		NumberSequenceKeypoint.new(1, 0.25),
	}),
}, sky)

-- Stars
local stars = {}
for i = 1, 28 do
	local size = math.random(2, 4)
	local s = circle(titleRoot, UDim2.fromOffset(size, size), UDim2.fromScale(math.random(), math.random() * 0.4), CREAM, 2)
	stars[i] = { frame = s, phase = math.random() * 6 }
end

-- Sleepy moon
local moon = circle(titleRoot, UDim2.fromOffset(150, 150), UDim2.fromScale(0.83, 0.2), Color3.fromRGB(255, 244, 214), 3)
autoScale(moon)
local glows = {}
for i = 1, 3 do
	local glow = circle(moon, UDim2.fromScale(1 + i * 0.3, 1 + i * 0.3), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(255, 236, 210), 2)
	glow.BackgroundTransparency = 0.6 + i * 0.12
	glows[i] = glow
end
for _, spot in ipairs({ { 0.3, 0.3, 0.16 }, { 0.68, 0.72, 0.12 }, { 0.75, 0.3, 0.08 } }) do
	local crater = circle(moon, UDim2.fromScale(spot[3], spot[3]), UDim2.fromScale(spot[1], spot[2]), Color3.fromRGB(246, 226, 190), 4)
	crater.BackgroundTransparency = 0.3
end
for _, x in ipairs({ 0.36, 0.64 }) do
	local lid = box(moon, { Size = UDim2.fromOffset(22, 4), Position = UDim2.fromScale(x, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(140, 100, 90), ZIndex = 5 })
	corner(lid)
end
for _, x in ipairs({ 0.26, 0.74 }) do
	local blush = circle(moon, UDim2.fromOffset(20, 10), UDim2.fromScale(x, 0.62), Color3.fromRGB(255, 176, 190), 5)
	blush.BackgroundTransparency = 0.25
end
local zzz = text(moon, { Size = UDim2.fromOffset(40, 30), Position = UDim2.new(1, 6, 0, -10), FontFace = SERIF_BOLD, TextColor3 = CREAM, Text = "z", ZIndex = 6 })

-- Title lettering
local titleBlock = box(titleRoot, { Size = UDim2.fromOffset(760, 220), Position = UDim2.fromScale(0.5, 0.2), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 6 })
autoScale(titleBlock)
local welcome = text(titleBlock, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 0), FontFace = SOFT_BOLD, TextColor3 = CREAM, Text = "w e l c o m e   t o", ZIndex = 7 })
local titleText = text(titleBlock, { Size = UDim2.new(1, 0, 0, 120), Position = UDim2.fromOffset(0, 26), FontFace = SERIF, TextColor3 = CREAM, Text = "Mochi Moon", ZIndex = 7 })
make("UIStroke", { Color = Color3.fromRGB(150, 70, 110), Thickness = 3, Transparency = 0.25 }, titleText)
local titleScale = make("UIScale", {}, titleText)
local cafeRow = box(titleBlock, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 150), BackgroundTransparency = 1, ZIndex = 7 })
text(cafeRow, { Size = UDim2.fromOffset(200, 34), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), FontFace = SOFT_BOLD, TextColor3 = CREAM, Text = "C  A  F  É", ZIndex = 7 })
box(cafeRow, { Size = UDim2.fromOffset(120, 2), Position = UDim2.new(0.5, -120, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = CREAM, ZIndex = 7 })
box(cafeRow, { Size = UDim2.fromOffset(120, 2), Position = UDim2.new(0.5, 120, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = CREAM, ZIndex = 7 })
local subtitle = text(titleBlock, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 194), FontFace = SOFT, TextColor3 = Color3.fromRGB(255, 232, 240), Text = "a cosy café life sim", ZIndex = 7 })

-- Bunny barista, drawn by hand
local bunny = box(titleRoot, { Size = UDim2.fromOffset(240, 320), Position = UDim2.fromScale(0.2, 0.66), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 8 })
local bunnyScale = autoScale(bunny)
local WHITE = Color3.fromRGB(255, 252, 250)
local OUTLINE = Color3.fromRGB(226, 160, 180)
local function blob(parent, size, pos, color, z, radius)
	local f = box(parent, { Size = size, Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, ZIndex = z })
	corner(f, radius)
	return f
end
local ears = {}
for i, x in ipairs({ 88, 152 }) do
	local ear = blob(bunny, UDim2.fromOffset(46, 124), UDim2.fromOffset(x, 74), WHITE, 8, 23)
	stroke(ear, OUTLINE, 2.5)
	blob(ear, UDim2.fromOffset(20, 84), UDim2.fromScale(0.5, 0.55), Color3.fromRGB(255, 196, 212), 9, 10)
	ear.Rotation = i == 1 and -10 or 10
	ears[i] = ear
end
-- one ear flops down a bit, which is cuter
local body = blob(bunny, UDim2.fromOffset(140, 100), UDim2.fromOffset(120, 262), WHITE, 9, 46)
stroke(body, OUTLINE, 2.5)
local apron = blob(body, UDim2.fromOffset(84, 70), UDim2.fromScale(0.5, 0.62), Color3.fromRGB(246, 160, 184), 10, 20)
blob(apron, UDim2.fromOffset(30, 16), UDim2.fromScale(0.5, 0.6), Color3.fromRGB(255, 214, 226), 11, 6)
local head = blob(bunny, UDim2.fromOffset(196, 158), UDim2.fromOffset(120, 180), WHITE, 10, 79)
stroke(head, OUTLINE, 2.5)
local eyes, pupils = {}, {}
for _, x in ipairs({ 0.32, 0.68 }) do
	local eye = blob(head, UDim2.fromOffset(22, 28), UDim2.fromScale(x, 0.5), Color3.fromRGB(58, 36, 50), 11, 11)
	local shine = blob(eye, UDim2.fromOffset(8, 8), UDim2.fromScale(0.34, 0.3), WHITE, 12)
	blob(eye, UDim2.fromOffset(4, 4), UDim2.fromScale(0.66, 0.68), WHITE, 12)
	table.insert(eyes, eye)
	table.insert(pupils, shine)
end
for _, x in ipairs({ 0.18, 0.82 }) do
	local blush = blob(head, UDim2.fromOffset(32, 14), UDim2.fromScale(x, 0.66), Color3.fromRGB(255, 170, 192), 11)
	blush.BackgroundTransparency = 0.25
end
blob(head, UDim2.fromOffset(12, 8), UDim2.fromScale(0.5, 0.62), Color3.fromRGB(240, 130, 160), 12, 4)
local mouthL = blob(head, UDim2.fromOffset(10, 3), UDim2.fromScale(0.475, 0.7), Color3.fromRGB(110, 60, 80), 12)
local mouthR = blob(head, UDim2.fromOffset(10, 3), UDim2.fromScale(0.525, 0.7), Color3.fromRGB(110, 60, 80), 12)
mouthL.Rotation = 30
mouthR.Rotation = -30
-- The cup it's holding out to you
local cup = box(bunny, { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(120, 250), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 13 })
local mug = blob(cup, UDim2.fromOffset(44, 38), UDim2.fromOffset(28, 36), CREAM, 14, 12)
stroke(mug, OUTLINE, 2)
blob(mug, UDim2.new(1, -10, 0, 5), UDim2.new(0.5, 0, 0, 7), Color3.fromRGB(196, 130, 100), 15, 3)
local handle = box(cup, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(52, 36), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 13 })
corner(handle)
stroke(handle, CREAM, 4)
for _, x in ipairs({ 88, 152 }) do
	local paw = blob(bunny, UDim2.fromOffset(34, 26), UDim2.fromOffset(x, 254), WHITE, 15, 13)
	stroke(paw, OUTLINE, 2)
end
local cupSteam = {}
for i = 1, 3 do
	local s = blob(cup, UDim2.fromOffset(4, 14), UDim2.fromOffset(16 + i * 8, 10), CREAM, 13)
	cupSteam[i] = s
end
-- Speech bubble when you poke the bunny
local bubble = box(bunny, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(200, 60), BackgroundColor3 = CREAM, Visible = false, ZIndex = 16 })
corner(bubble)
stroke(bubble, ROSE, 2)
make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, bubble)
local bubbleText = text(bubble, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 18, FontFace = SOFT_BOLD, TextColor3 = PLUM, ZIndex = 17 })
local poke = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 18 }, bunny)
local BUNNY_LINES = { "welcome in!", "fresh mochi today", "you look tired. sit down?", "have some tea", "stay as long as you like", "don't drink the tea." }
local pokes = 0
local bubbleToken = 0
poke.Activated:Connect(function()
	pokes += 1
	bubbleToken += 1
	local token = bubbleToken
	local line = pokes % 7 == 0 and BUNNY_LINES[#BUNNY_LINES] or BUNNY_LINES[(pokes - 1) % (#BUNNY_LINES - 1) + 1]
	bubbleText.Text = line
	bubbleText.FontFace = line == BUNNY_LINES[#BUNNY_LINES] and CREEPY or SOFT_BOLD
	bubble.Visible = true
	bunnyScale.Scale = currentScale() * 0.94
	tween(bunnyScale, 0.4, { Scale = currentScale() }, Enum.EasingStyle.Back)
	task.delay(2.4, function()
		if token == bubbleToken then
			bubble.Visible = false
		end
	end)
end)

-- Falling petals
local petals = {}
for i = 1, 34 do
	local size = math.random(10, 18)
	local p = box(titleRoot, { Size = UDim2.fromOffset(size, math.floor(size * 0.65)), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 236, 242) or Color3.fromRGB(255, 176, 202), BackgroundTransparency = 0.1, ZIndex = 19 })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, p)
	petals[i] = { frame = p, x = math.random(), y = math.random() * 1.2 - 0.2, speed = 0.035 + math.random() * 0.05, sway = 0.015 + math.random() * 0.03, phase = math.random() * 6, spin = math.random(-90, 90) }
end

-- Menus
local menuArea = box(titleRoot, { Size = UDim2.fromOffset(560, 300), Position = UDim2.fromScale(0.5, 0.72), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 20 })
autoScale(menuArea)
local startButton, startScale = button(menuArea, "Start", UDim2.fromOffset(260, 62), UDim2.new(0.5, 0, 0, 170), "cream")
local pressHint = text(menuArea, { Size = UDim2.fromOffset(300, 18), Position = UDim2.new(0.5, 0, 0, 216), AnchorPoint = Vector2.new(0.5, 0), TextColor3 = CREAM, Text = "the kettle is already on", ZIndex = 20 })

local function panel(height)
	local p = box(menuArea, { Size = UDim2.fromOffset(500, height), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CREAM, BackgroundTransparency = 0.04, Visible = false, ZIndex = 20 })
	corner(p, 28)
	stroke(p, ROSE, 2, 0.2)
	return p
end

local modePanel = panel(290)
text(modePanel, { Size = UDim2.new(1, -40, 0, 34), Position = UDim2.fromOffset(20, 18), FontFace = SERIF_BOLD, TextColor3 = PLUM, Text = "How would you like to play?", ZIndex = 21 })

local function modeCard(x, title, sub, people, color)
	local c = make("TextButton", { Size = UDim2.fromOffset(210, 150), Position = UDim2.new(0.5, x, 0, 140), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, AutoButtonColor = false, Text = "", ZIndex = 21 }, modePanel)
	corner(c, 20)
	stroke(c, CREAM, 2, 0.2)
	local s = make("UIScale", {}, c)
	c.MouseEnter:Connect(function()
		tween(s, 0.15, { Scale = 1.05 })
	end)
	c.MouseLeave:Connect(function()
		tween(s, 0.15, { Scale = 1 })
	end)
	local heads = box(c, { Size = UDim2.fromOffset(120, 44), Position = UDim2.new(0.5, 0, 0, 36), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 22 })
	for i = 1, people do
		local offset = (i - (people + 1) / 2) * 28
		local h = circle(heads, UDim2.fromOffset(30, 30), UDim2.new(0.5, offset, 0.6, 0), CREAM, 22 + i)
		stroke(h, color, 2)
		for _, ex in ipairs({ -7, 7 }) do
			local ear = blob(heads, UDim2.fromOffset(8, 18), UDim2.new(0.5, offset + ex, 0.6, -18), CREAM, 21 + i, 4)
			ear.Rotation = ex
		end
	end
	text(c, { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 66), FontFace = SERIF_BOLD, TextColor3 = CREAM, Text = title, ZIndex = 22 })
	text(c, { Size = UDim2.new(1, -24, 0, 40), Position = UDim2.fromOffset(12, 100), TextScaled = false, TextSize = 15, TextWrapped = true, TextColor3 = CREAM, Text = sub, ZIndex = 22 })
	return c
end
local soloCard = modeCard(-112, "Play Alone", "the whole story, at your own pace", 1, ROSE)
local friendsCard = modeCard(112, "With Friends", "2 to 5 players. vote on every choice together", 3, Color3.fromRGB(150, 120, 200))
local modeBack = button(modePanel, "Back", UDim2.fromOffset(120, 36), UDim2.new(0.5, 0, 1, -28), "cream")

local soloPanel = panel(290)
local soloHeader = text(soloPanel, { Size = UDim2.new(1, -40, 0, 34), Position = UDim2.fromOffset(20, 18), FontFace = SERIF_BOLD, TextColor3 = PLUM, Text = "Welcome back", ZIndex = 21 })
local endingDots = box(soloPanel, { Size = UDim2.new(1, -40, 0, 18), Position = UDim2.fromOffset(20, 60), BackgroundTransparency = 1, ZIndex = 21 })
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center }, endingDots)
local continueButton = button(soloPanel, "Continue", UDim2.fromOffset(280, 54), UDim2.new(0.5, 0, 0, 120), "rose")
local newGameButton = button(soloPanel, "New Game", UDim2.fromOffset(280, 54), UDim2.new(0.5, 0, 0, 184), "cream")
local soloBack = button(soloPanel, "Back", UDim2.fromOffset(120, 36), UDim2.new(0.5, 0, 1, -28), "cream")

local function showMenu(which)
	startButton.Visible = which == "start"
	pressHint.Visible = which == "start"
	modePanel.Visible = which == "mode"
	soloPanel.Visible = which == "solo"
	bunny.Visible = which == "start"
end

-- Camera drifting around the lobby behind the title screen
local titleOpen = false
local titleConnection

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

local function openTitle()
	if titleOpen then
		return
	end
	titleOpen = true
	queue = {}
	hudGui.Enabled = false
	lobbyHud.Enabled = false
	waitGui.Enabled = false
	shopGui.Enabled = false
	hideLoading()
	fade("in")
	titleGui.Enabled = true
	titleRoot.GroupTransparency = 1
	tween(titleRoot, 1.5, { GroupTransparency = 0 })
	showMenu("start")
	setMood("title")
	playMusic("title")

	-- the title writes itself in
	titleText.MaxVisibleGraphemes = 0
	welcome.TextTransparency = 1
	subtitle.TextTransparency = 1
	task.spawn(function()
		task.wait(0.6)
		tween(welcome, 1, { TextTransparency = 0 })
		for i = 1, 10 do
			titleText.MaxVisibleGraphemes = i
			task.wait(0.09)
		end
		titleText.MaxVisibleGraphemes = -1
		tween(subtitle, 1.2, { TextTransparency = 0 })
	end)

	local t = 0
	local angle = 0
	local nextBlink, nextGlitch = 3, 24 + math.random() * 10
	titleConnection = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local lobby = workspace:FindFirstChild("SakuraLobby")
		local focus = lobby and lobby:GetAttribute("CameraFocus") or Vector3.new(0, 10, 40)
		angle += dt * 0.05
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(math.cos(angle) * 70, 26 + math.sin(t * 0.3) * 3, math.sin(angle) * 70), focus)

		-- bunny: soft bounce, ear wiggle, steam
		bunny.Position = UDim2.new(0.2, 0, 0.66, math.sin(t * 2) * 6)
		bunny.Rotation = math.sin(t * 1.1) * 2
		ears[1].Rotation = -10 + math.sin(t * 3) * 4
		ears[2].Rotation = 18 + math.sin(t * 2.4 + 0.6) * 6
		for i, s in ipairs(cupSteam) do
			local k = (t * 0.7 + i * 0.33) % 1
			s.Position = UDim2.fromOffset(16 + i * 8 + math.sin(t * 3 + i) * 2, 14 - k * 22)
			s.BackgroundTransparency = 0.2 + k * 0.8
		end

		nextBlink -= dt
		if nextBlink <= 0 then
			for _, eye in ipairs(eyes) do
				eye.Size = UDim2.fromOffset(22, 3)
			end
			task.delay(0.12, function()
				for _, eye in ipairs(eyes) do
					eye.Size = UDim2.fromOffset(22, 28)
				end
			end)
			nextBlink = 2.5 + math.random() * 3
		end

		-- ...did the bunny just look at you?
		nextGlitch -= dt
		if nextGlitch <= 0 then
			nextGlitch = 26 + math.random() * 16
			for _, eye in ipairs(eyes) do
				eye.BackgroundColor3 = Color3.fromRGB(190, 0, 30)
			end
			for _, p in ipairs(pupils) do
				p.Visible = false
			end
			subtitle.Text = "you'll never want to leave"
			subtitle.FontFace = CREEPY
			titleText.TextColor3 = Color3.fromRGB(255, 200, 205)
			sky.BackgroundColor3 = Color3.fromRGB(90, 0, 24)
			task.delay(0.16, function()
				for _, eye in ipairs(eyes) do
					eye.BackgroundColor3 = Color3.fromRGB(58, 36, 50)
				end
				for _, p in ipairs(pupils) do
					p.Visible = true
				end
				subtitle.Text = "a cosy café life sim"
				subtitle.FontFace = SOFT
				titleText.TextColor3 = CREAM
				sky.BackgroundColor3 = Color3.new(1, 1, 1)
			end)
		end

		titleScale.Scale = 1 + math.sin(t * 1.6) * 0.015
		moon.Position = UDim2.fromScale(0.83, 0.2 + math.sin(t * 0.7) * 0.01)
		moon.Rotation = math.sin(t * 0.5) * 4
		zzz.Position = UDim2.new(1, 6 + math.sin(t) * 4, 0, -10 - (t * 8) % 20)
		zzz.TextTransparency = ((t * 8) % 20) / 20
		for i, glow in ipairs(glows) do
			glow.BackgroundTransparency = 0.6 + i * 0.12 + math.sin(t * 1.4 + i) * 0.04
		end
		startScale.Scale = 1 + math.sin(t * 2.6) * 0.03
		pressHint.TextTransparency = 0.3 + (math.sin(t * 2) + 1) * 0.25

		for _, s in ipairs(stars) do
			s.frame.BackgroundTransparency = 0.2 + (math.sin(t * 1.7 + s.phase) + 1) * 0.35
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

local function enterLobby()
	closeTitle()
	setMood("lobby")
	playMusic("lobby")
	lobbyHud.Enabled = true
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
	if not remotes then
		showPopup("still connecting to the café... try again in a second")
		return
	end
	closeTitle()
	showLoading()
	remotes.Menu:FireServer("solo", newGame)
end

soloCard.Activated:Connect(function()
	if profile.soloDay and profile.soloDay > 1 then
		continueButton.Text = "Continue  ·  " .. (DAY_WORDS[profile.soloDay] or "Day Six")
		soloHeader.Text = "Welcome back, " .. player.DisplayName
		for _, child in ipairs(endingDots:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for i = 1, profile.totalEndings or 4 do
			local dot = box(endingDots, { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = i <= (profile.endings or 0) and ROSE or BLUSH, LayoutOrder = i, ZIndex = 22 })
			corner(dot)
		end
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
friendsCard.Activated:Connect(function()
	enterLobby()
	showPopup("walk into one of the little cafés at the end of the street")
end)

---------------------------------------------------------------------
-- Effects from the server
---------------------------------------------------------------------

handleEffect = function(name, arg)
	if name == "fade" then
		if arg == "in" then
			hideLoading()
		end
		fade(arg)
	elseif name == "fadeout" then
		fade("out")
	elseif name == "title" then
		local title, sub = arg, nil
		if type(arg) == "table" then
			title, sub = arg[1], arg[2]
		end
		lobbyHud.Enabled = false
		hideLoading()
		showCard("", title, sub, 4)
	elseif name == "ending" then
		local kind, title = "Ending", tostring(arg)
		if type(arg) == "table" then
			kind, title = arg[1], arg[2]
		end
		fade("out")
		task.delay(1.2, function()
			showCard(kind, title, "thank you for playing", 6, kind == "Bad Ending")
		end)
	elseif name == "lighting" then
		setMood(arg)
	elseif name == "flicker" then
		flicker()
	elseif name == "whisper" then
		showPopup(arg, "whisper")
	elseif name == "popup" then
		showPopup(arg)
	elseif name == "music" then
		playMusic(arg)
	elseif name == "loading" then
		closeTitle()
		lobbyHud.Enabled = false
		waitGui.Enabled = false
		showLoading()
	elseif name == "title_screen" then
		openTitle()
	elseif name == "lobbyDialogue" then
		queueDialogue(nil, arg)
	elseif name == "shop" then
		openShop(arg)
	elseif name == "premium" then
		openPremium(arg)
	elseif name == "petals" then
		setPetals(arg)
	elseif name == "hidePetal" then
		hidePetal(arg)
	end
end

-- Show the title screen straight away
openTitle()

---------------------------------------------------------------------
-- Connect to the server (after the screen is already up)
---------------------------------------------------------------------

task.spawn(function()
	local found = ReplicatedStorage:WaitForChild("Remotes", 20)
	if not found then
		warn("[MochiMoon] Can't find the game server. Make sure the GameServer Script is inside ServerScriptService.")
		found = ReplicatedStorage:WaitForChild("Remotes")
	end
	for _, remoteName in ipairs({ "Dialogue", "DialogueDone", "HUD", "Effect", "Lobby", "Menu", "Profile", "Shop" }) do
		found:WaitForChild(remoteName)
	end
	remotes = found
	remotes.HUD.OnClientEvent:Connect(onHUD)
	remotes.Lobby.OnClientEvent:Connect(onLobbyStatus)
	remotes.Profile.OnClientEvent:Connect(function(data)
		if type(data) == "table" then
			profile = data
		end
	end)
	remotes.Dialogue.OnClientEvent:Connect(queueDialogue)
	remotes.Effect.OnClientEvent:Connect(handleEffect)
	print("[MochiMoon] Screen UI connected to the server")
end)
