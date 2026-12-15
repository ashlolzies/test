-- ============================================================
-- MOCHI MOON CAFE - ClientUI
-- Make a *LocalScript* inside StarterPlayer > StarterPlayerScripts and paste ALL of this in.
-- (Generated from src/ by tools/build.py - edit the src files, not this one.)
-- ============================================================

--[[
	Mochi Moon Café - ClientUI  (LocalScript in StarterPlayer > StarterPlayerScripts)

	Everything you see on your own screen:
		- Title screen: the bunny and the moon, a slow "film" of the lobby behind it
		- Play Alone / With Friends cards
		- First-person hands that only appear while you're doing something
		- HUD, dialogue, day cards, endings, shop
		- Lighting moods for every day

	The screen is built FIRST, then it connects to the server, so the title
	screen shows up even if something on the server is slow.

	EASY-TO-EDIT LISTS at the top of this file:
		MUSIC   - background music IDs
		SOUNDS  - sound effect IDs
		ART     - your own pictures for the title screen buttons and cards
]]

---------------------------------------------------------------------
-- MUSIC: paste Roblox audio IDs here (just the number, inside the quotes)
---------------------------------------------------------------------
local MUSIC = {
	title = "", -- title screen
	lobby = "", -- Sakura Street (the lobby)
	cafe = "", -- normal café days
	uneasy = "", -- later days, when things feel off
	creepy = "", -- the escape
	ending = "", -- ending screen
}
local MUSIC_VOLUME = 0.5

---------------------------------------------------------------------
-- SOUNDS: short sound effects (paste audio IDs the same way)
---------------------------------------------------------------------
local SOUNDS = {
	hover = "", -- mouse goes over a button
	click = "", -- button pressed
	cardsIn = "", -- the two play cards slide in
	brew = "", -- espresso machine hiss
	pour = "", -- milk pouring
	grab = "", -- picking up a plate
	serve = "", -- cup set down on the counter
	mix = "", -- whisking
	bake = "", -- oven tray sliding in
	clean = "", -- cloth wiping
	popup = "", -- little notification
	whisper = "", -- creepy notification
	dayCard = "", -- "Day One" title appears
	textBlip = "", -- soft blip while dialogue types out
}
local SFX_VOLUME = 0.6

---------------------------------------------------------------------
-- ART: your own pictures. Upload an image to Roblox, copy its ID, paste it here.
-- While a slot is empty you'll see a grey box with its name on it.
---------------------------------------------------------------------
local ART = {
	startButton = "", -- "Start button"        draw at 600 x 220 px, transparent background
	soloCard = "", -- "Play Alone card"        draw at 480 x 628 px
	friendsCard = "", -- "With Friends card"   draw at 480 x 628 px
}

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
-- Style: one font family (the rounded one from the grey objective pill)
---------------------------------------------------------------------

local NUNITO = Font.fromEnum(Enum.Font.Nunito).Family
local F_REG = Font.new(NUNITO, Enum.FontWeight.Regular)
local F_SEMI = Font.new(NUNITO, Enum.FontWeight.SemiBold)
local F_BOLD = Font.new(NUNITO, Enum.FontWeight.Bold)
local F_HEAVY = Font.new(NUNITO, Enum.FontWeight.Heavy)

local CREAM = Color3.fromRGB(255, 247, 240)
local BLUSH = Color3.fromRGB(255, 214, 224)
local PLUM = Color3.fromRGB(104, 52, 78)
local PILL = Color3.fromRGB(34, 22, 38) -- the grey pill colour
local PILL_T = 0.25
local SOFT_TEXT = Color3.fromRGB(205, 190, 200)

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
	local l = make("TextLabel", { BackgroundTransparency = 1, FontFace = F_BOLD, TextScaled = true, TextColor3 = CREAM, Text = "", BorderSizePixel = 0 }, parent)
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

-- The grey pill look, used for every panel so everything matches
local function pill(parent, props, radius)
	local f = box(parent, { BackgroundColor3 = PILL, BackgroundTransparency = PILL_T })
	for key, value in pairs(props) do
		f[key] = value
	end
	corner(f, radius)
	return f
end

local function screen(name, order, enabled)
	return make("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, Enabled = enabled ~= false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
end

local function fillName(str)
	return (string.gsub(str or "", "{name}", player.DisplayName))
end

local function ease(alpha, style, direction)
	return TweenService:GetValue(math.clamp(alpha, 0, 1), style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.InOut)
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

---------------------------------------------------------------------
-- Sound
---------------------------------------------------------------------

local currentMusic, currentTrack
local musicSounds = {}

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
	local sound = musicSounds[name]
	if not sound then
		sound = make("Sound", { Name = "Music_" .. name, SoundId = "rbxassetid://" .. id, Looped = true, Volume = 0 }, SoundService)
		musicSounds[name] = sound
	end
	currentMusic = sound
	sound.TimePosition = 0
	sound:Play()
	tween(sound, 2, { Volume = MUSIC_VOLUME })
end

local sfxSounds = {}
local function sfx(name, volume)
	local id = SOUNDS[name]
	if not id or id == "" then
		return
	end
	local sound = sfxSounds[name]
	if not sound then
		sound = make("Sound", { Name = "Sfx_" .. name, SoundId = "rbxassetid://" .. id }, SoundService)
		sfxSounds[name] = sound
	end
	sound.Volume = (volume or 1) * SFX_VOLUME
	sound.TimePosition = 0
	sound:Play()
end

---------------------------------------------------------------------
-- First person: keep your own body hidden (hands are drawn separately)
---------------------------------------------------------------------

local bodyParts = {}
local function trackCharacter(character)
	table.clear(bodyParts)
	local function add(inst)
		if inst:IsA("BasePart") and not inst:FindFirstAncestorOfClass("Tool") then
			table.insert(bodyParts, inst)
		end
	end
	for _, inst in ipairs(character:GetDescendants()) do
		add(inst)
	end
	character.DescendantAdded:Connect(add)
end
if player.Character then
	trackCharacter(player.Character)
end
player.CharacterAdded:Connect(trackCharacter)
RunService:BindToRenderStep("MochiHideBody", Enum.RenderPriority.Camera.Value + 1, function()
	for _, part in ipairs(bodyParts) do
		if part.Parent then
			part.LocalTransparencyModifier = 1
		end
	end
end)

-- In first person the mouse is locked to the middle of the screen.
-- This invisible "modal" button frees it whenever a menu needs clicking.
local modalGui = screen("MochiMouse", 100)
local modalButton = make("TextButton", { Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Text = "", Modal = true, Visible = false }, modalGui)
local mouseNeeded = {}
local function needMouse(reason, on)
	mouseNeeded[reason] = on or nil
	modalButton.Visible = next(mouseNeeded) ~= nil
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
	local f = box(vignetteGui, { Size = spec[1], Position = spec[2], BackgroundColor3 = Color3.fromRGB(20, 8, 18), BackgroundTransparency = 1 })
	make("UIGradient", { Rotation = spec[3], Transparency = NumberSequence.new(0, 1) }, f)
	vignetteParts[i] = f
end
local function setVignette(strength, color)
	for _, f in ipairs(vignetteParts) do
		tween(f, 2.5, { BackgroundTransparency = 1 - strength, BackgroundColor3 = color or Color3.fromRGB(20, 8, 18) }, Enum.EasingStyle.Sine)
	end
end

---------------------------------------------------------------------
-- Lighting moods: warm and cosy first, then slowly darker
---------------------------------------------------------------------

local colorFx = Lighting:FindFirstChild("MochiColor") or make("ColorCorrectionEffect", { Name = "MochiColor" }, Lighting)
local bloom = Lighting:FindFirstChild("MochiBloom") or make("BloomEffect", { Name = "MochiBloom", Intensity = 0.7, Size = 30, Threshold = 1.4 }, Lighting)
local blur = Lighting:FindFirstChild("MochiBlur") or make("BlurEffect", { Name = "MochiBlur", Size = 0 }, Lighting)
if not Lighting:FindFirstChild("MochiDepth") then
	make("DepthOfFieldEffect", { Name = "MochiDepth", FarIntensity = 0.18, FocusDistance = 30, InFocusRadius = 40, NearIntensity = 0 }, Lighting)
end

local MOODS = {
	title = { clock = 17.9, bright = 2, ambient = Color3.fromRGB(160, 120, 130), tint = Color3.fromRGB(255, 232, 222), sat = 0.12, contrast = 0.06, haze = 1.8, density = 0.33, atmo = Color3.fromRGB(255, 190, 170), bloom = 0.9, vignette = 0.45, theme = "cute" },
	lobby = { clock = 17.7, bright = 2.1, ambient = Color3.fromRGB(160, 125, 130), tint = Color3.fromRGB(255, 236, 224), sat = 0.1, contrast = 0.05, haze = 1.6, density = 0.32, atmo = Color3.fromRGB(255, 195, 175), bloom = 0.8, vignette = 0.3, theme = "cute" },
	day1 = { clock = 16.2, bright = 2.6, ambient = Color3.fromRGB(170, 140, 130), tint = Color3.fromRGB(255, 238, 222), sat = 0.12, contrast = 0.05, haze = 1.2, density = 0.3, atmo = Color3.fromRGB(255, 210, 180), bloom = 0.7, vignette = 0.22, theme = "cute" },
	day2 = { clock = 17.4, bright = 2.1, ambient = Color3.fromRGB(165, 128, 135), tint = Color3.fromRGB(255, 228, 224), sat = 0.1, contrast = 0.07, haze = 1.6, density = 0.33, atmo = Color3.fromRGB(250, 185, 175), bloom = 0.8, vignette = 0.3, theme = "cute" },
	day3 = { clock = 18.3, bright = 1.6, ambient = Color3.fromRGB(145, 112, 140), tint = Color3.fromRGB(245, 222, 240), sat = 0.04, contrast = 0.1, haze = 2, density = 0.36, atmo = Color3.fromRGB(205, 160, 200), bloom = 0.9, vignette = 0.4, theme = "cute" },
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
	local info = TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(Lighting, info, { ClockTime = mood.clock, Brightness = mood.bright, Ambient = mood.ambient, OutdoorAmbient = mood.ambient }):Play()
	TweenService:Create(colorFx, info, { TintColor = mood.tint, Saturation = mood.sat, Contrast = mood.contrast }):Play()
	TweenService:Create(bloom, info, { Intensity = mood.bloom }):Play()
	TweenService:Create(blur, info, { Size = mood.blur or 0 }):Play()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		TweenService:Create(atmosphere, info, { Haze = mood.haze, Color = mood.atmo, Density = mood.density }):Play()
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
-- First-person hands
-- Built from soft rounded shapes and moved with smooth eased keyframes.
-- These are the TEMPORARY versions until real Animation Editor animations
-- exist (the README says what each one should look like).
---------------------------------------------------------------------

local Hands = {}
do
	local SKIN = Color3.fromRGB(242, 205, 180)
	local SLEEVE = Color3.fromRGB(250, 238, 226) -- cream knit sleeves
	local CUFF = Color3.fromRGB(236, 158, 178) -- pink café cuffs

	local model = make("Model", { Name = "MochiHands" })
	local function newPart(name, color, shape)
		local p = make("Part", {
			Name = name,
			Size = Vector3.one,
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.SmoothPlastic,
			Color = color,
			TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth,
		}, model)
		if shape then
			p.Shape = shape
		end
		return p
	end
	local function ellipsoid(name, size, color)
		local p = newPart(name, color)
		make("SpecialMesh", { MeshType = Enum.MeshType.Sphere, Scale = size }, p)
		return p
	end
	local function cylinder(name, length, diameter, color)
		local p = newPart(name, color, Enum.PartType.Cylinder)
		p.Size = Vector3.new(length, diameter, diameter)
		return p
	end

	-- A hand: origin at the wrist, fingers point forward (-Z), palm faces down (-Y)
	local function buildHand(side)
		local pieces = {}
		local function add(part, offset)
			table.insert(pieces, { part = part, offset = offset })
		end
		add(cylinder("Sleeve", 1.7, 0.36, SLEEVE), function()
			return CFrame.new(0, 0.01, 0.92) * CFrame.Angles(0, math.rad(90), 0)
		end)
		add(cylinder("Cuff", 0.14, 0.39, CUFF), function()
			return CFrame.new(0, 0.01, 0.1) * CFrame.Angles(0, math.rad(90), 0)
		end)
		add(ellipsoid("Wrist", Vector3.new(0.26, 0.17, 0.3), SKIN), function()
			return CFrame.new(0, 0, -0.04)
		end)
		add(ellipsoid("Palm", Vector3.new(0.34, 0.15, 0.36), SKIN), function()
			return CFrame.new(0, 0, -0.22)
		end)
		local lengths = { 0.22, 0.25, 0.23, 0.18 }
		for i = 1, 4 do
			local x = side * (-0.115 + (i - 1) * 0.078)
			local length = lengths[i]
			add(ellipsoid("Finger" .. i, Vector3.new(0.075, 0.075, length), SKIN), function(grip)
				local curl = grip * (1.3 + i * 0.06)
				return CFrame.new(x, -0.005, -0.37) * CFrame.Angles(-curl, 0, 0) * CFrame.new(0, 0, -length / 2 + 0.02)
			end)
		end
		add(ellipsoid("Thumb", Vector3.new(0.09, 0.085, 0.22), SKIN), function(grip)
			return CFrame.new(side * -0.165, -0.025, -0.13) * CFrame.Angles(0, side * (0.75 - grip * 0.35), 0) * CFrame.Angles(-grip * 0.7, 0, 0) * CFrame.new(0, 0, -0.1)
		end)
		return pieces
	end
	local right = buildHand(1)
	local left = buildHand(-1)

	-- Props (things your hands hold). Offsets are relative to the holding hand.
	local props = {}
	local function prop(name, pieces)
		props[name] = { pieces = pieces, visible = false }
		for _, piece in ipairs(pieces) do
			piece.part.Transparency = 1
		end
	end
	local function at(x, y, z, rx, ry, rz)
		local c = CFrame.new(x, y, z) * CFrame.Angles(rx or 0, ry or 0, rz or 0)
		return function()
			return c
		end
	end

	-- Cup (held with the palm facing inward, so "up" for the cup is the hand's -X)
	local cupLiquid = cylinder("CupLiquid", 0.02, 0.27, Color3.fromRGB(214, 170, 120))
	local cupFoam = cylinder("CupFoam", 0.03, 0.22, Color3.fromRGB(255, 240, 225))
	local cupFill = 1
	prop("cup", {
		{ part = cylinder("CupBody", 0.36, 0.3, CREAM), offset = at(0, -0.23, -0.27) },
		{ part = cylinder("CupSleeve", 0.14, 0.31, Color3.fromRGB(200, 150, 110)), offset = at(0.02, -0.23, -0.27) },
		{ part = cupLiquid, offset = function()
			return CFrame.new(0.16 - 0.32 * cupFill, -0.23, -0.27)
		end },
		{ part = cupFoam, offset = function()
			return CFrame.new(0.15 - 0.32 * cupFill, -0.23, -0.27)
		end },
	})

	-- Plate with mochi, carried palm-up
	prop("plate", {
		{ part = cylinder("Plate", 0.04, 0.55, Color3.fromRGB(255, 252, 246)), offset = at(0, -0.11, -0.32, 0, 0, math.rad(90)) },
		{ part = ellipsoid("MochiA", Vector3.new(0.17, 0.14, 0.17), Color3.fromRGB(255, 205, 220)), offset = at(0.07, -0.19, -0.3) },
		{ part = ellipsoid("MochiB", Vector3.new(0.16, 0.13, 0.16), Color3.fromRGB(250, 245, 238)), offset = at(-0.08, -0.18, -0.36) },
		{ part = ellipsoid("Leaf", Vector3.new(0.12, 0.02, 0.2), Color3.fromRGB(140, 180, 110)), offset = at(0.02, -0.14, -0.46, 0, 0.4, 0) },
	})

	-- Milk bottle (left hand, palm facing inward, so "up" is the hand's +X)
	prop("bottle", {
		{ part = cylinder("Bottle", 0.5, 0.2, Color3.fromRGB(255, 232, 238)), offset = at(0.05, -0.2, -0.26) },
		{ part = cylinder("BottleLabel", 0.18, 0.21, Color3.fromRGB(240, 150, 175)), offset = at(0.02, -0.2, -0.26) },
		{ part = cylinder("BottleCap", 0.06, 0.12, Color3.fromRGB(255, 255, 255)), offset = at(0.33, -0.2, -0.26) },
	})

	-- Whisk (right) and mixing bowl (left)
	prop("whisk", {
		{ part = cylinder("WhiskHandle", 0.4, 0.06, Color3.fromRGB(190, 140, 95)), offset = at(0.05, -0.12, -0.24) },
		{ part = ellipsoid("WhiskHead", Vector3.new(0.26, 0.12, 0.12), Color3.fromRGB(215, 215, 222)), offset = at(0.32, -0.12, -0.24) },
	})
	prop("bowl", {
		{ part = ellipsoid("Bowl", Vector3.new(0.7, 0.3, 0.7), Color3.fromRGB(235, 225, 215)), offset = at(0, -0.2, -0.3) },
		{ part = ellipsoid("Dough", Vector3.new(0.42, 0.14, 0.42), Color3.fromRGB(255, 244, 236)), offset = at(0, -0.3, -0.3) },
	})

	-- Cleaning cloth
	local cloth = newPart("Cloth", Color3.fromRGB(170, 205, 230))
	cloth.Size = Vector3.new(0.48, 0.05, 0.46)
	prop("cloth", { { part = cloth, offset = at(0, -0.1, -0.24, 0, 0.2, 0) } })

	-- Baking tray (rests on both palms; follows the right hand)
	local tray = newPart("Tray", Color3.fromRGB(150, 150, 158))
	tray.Size = Vector3.new(1.15, 0.05, 0.62)
	tray.Material = Enum.Material.Metal
	local trayPieces = { { part = tray, offset = at(0.46, -0.1, -0.28) } }
	for i, spot in ipairs({ { 0.2, -0.16 }, { 0.48, -0.4 }, { 0.74, -0.2 }, { 0.36, -0.36 }, { 0.62, -0.12 } }) do
		table.insert(trayPieces, { part = ellipsoid("Bun" .. i, Vector3.new(0.17, 0.1, 0.17), Color3.fromRGB(255, 236, 222)), offset = at(spot[1], -0.15, spot[2]) })
	end
	prop("tray", trayPieces)

	local PROP_HAND = { cup = "R", plate = "R", bottle = "L", whisk = "R", bowl = "L", cloth = "R", tray = "R" }

	-------------------------------------------------------------------
	-- Poses (camera space: x = right, y = up, -z = forward). Angles in degrees.
	-------------------------------------------------------------------
	local rad = math.rad
	local function cf(x, y, z, rx, ry, rz)
		return CFrame.new(x, y, z) * CFrame.Angles(rad(rx or 0), rad(ry or 0), rad(rz or 0))
	end
	local REST_R = cf(0.75, -2.3, -1.1, 40, 0, -20)
	local REST_L = cf(-0.75, -2.3, -1.1, 40, 0, 20)
	local HOLD = {
		cup = cf(0.52, -0.78, -1.35, 6, -12, -90),
		plate = cf(0.48, -0.85, -1.45, -4, -10, 180),
	}
	local HOLD_GRIP = { cup = 0.9, plate = 0.4 }

	local function circleKeys(list, from, to, step, center, radius, hand, grip)
		local t, i = from, 0
		while t < to do
			local a = i * 1.2
			local key = { t = t }
			key[hand] = center * CFrame.new(math.cos(a) * radius, 0, math.sin(a) * radius * 0.6)
			key[hand == "R" and "gr" or "gl"] = grip
			table.insert(list, key)
			t += step
			i += 1
		end
	end

	-- Each action: how long it lasts, which props show (from, until), and keyframes.
	-- In a keyframe, R/L/gr/gl left out = keep the previous value.
	local ACTIONS = {}

	-- Brew: cup under the machine, press the button, it fills, bring it back
	ACTIONS.brew = {
		duration = 2.3,
		holds = "cup",
		props = { cup = { 0 } },
		fill = { 0.8, 1.75 },
		sound = "brew",
		keys = {
			{ t = 0.4, R = cf(0.12, -0.72, -1.6, -4, 0, -90), gr = 0.9, L = cf(-0.6, -0.25, -1.7, 15, 10, 0), gl = 0.7 },
			{ t = 0.62, L = cf(-0.52, -0.16, -1.98, 22, 8, 0), gl = 0.75 },
			{ t = 0.8, L = cf(-0.58, -0.24, -1.72, 15, 10, 0) },
			{ t = 1.15, L = REST_L, gl = 0.2 },
			{ t = 1.45, R = cf(0.13, -0.7, -1.6, -4, 0, -92) },
			{ t = 1.75, R = cf(0.12, -0.72, -1.6, -4, 0, -89) },
			{ t = 2.3, R = HOLD.cup },
		},
	}

	-- Pour: cup in the right hand, the milk bottle tips over it
	ACTIONS.pour = {
		duration = 1.9,
		holds = "cup",
		props = { cup = { 0 }, bottle = { 0, 1.85 } },
		fill = { 0.75, 1.35 },
		sound = "pour",
		keys = {
			{ t = 0.35, R = cf(0.25, -0.85, -1.5, 0, -6, -90), gr = 0.9, L = cf(-0.35, -0.32, -1.5, 0, 0, 90), gl = 0.85 },
			{ t = 0.75, L = cf(-0.08, -0.22, -1.5, 0, 0, 28) },
			{ t = 1.35, L = cf(-0.06, -0.26, -1.48, 0, 0, 22) },
			{ t = 1.6, L = cf(-0.4, -0.4, -1.45, 0, 0, 90) },
			{ t = 1.9, R = HOLD.cup, L = REST_L, gl = 0.3 },
		},
	}

	-- Grab: reach forward, close the hand, bring the plate back
	ACTIONS.grab = {
		duration = 1,
		holds = "plate",
		props = { plate = { 0.42 } },
		sound = "grab",
		keys = {
			{ t = 0.38, R = cf(0.28, -0.95, -2.05, -18, 0, 180), gr = 0.05 },
			{ t = 0.5, R = cf(0.28, -0.92, -2.0, -14, 0, 180), gr = 0.55 },
			{ t = 1, R = HOLD.plate },
		},
	}

	-- Serve: set it down on the counter and let go (the reach is filled in from what you hold)
	ACTIONS.serve = {
		duration = 0.8,
		props = {},
		releases = 0.45,
		sound = "serve",
		keys = {
			{ t = 0.38 },
			{ t = 0.5, gr = 0.1 },
			{ t = 0.8, R = REST_R, gr = 0.2 },
		},
	}

	-- Mix: bowl in the left hand, whisk circling in the right
	local mixKeys = {
		{ t = 0.35, L = cf(-0.12, -0.92, -1.5, 0, 0, 180), gl = 0.5, R = cf(0.05, -0.45, -1.55, 0, 0, -90), gr = 0.9 },
	}
	circleKeys(mixKeys, 0.5, 1.75, 0.14, cf(0.02, -0.5, -1.55, 0, 0, -90), 0.07, "R", 0.9)
	table.insert(mixKeys, { t = 2.1, R = REST_R, L = REST_L, gr = 0.2, gl = 0.2 })
	ACTIONS.mix = { duration = 2.1, props = { whisk = { 0, 2.05 }, bowl = { 0, 2.05 } }, sound = "mix", keys = mixKeys }

	-- Bake: carry the tray forward into the oven, then pull the hands back
	ACTIONS.bake = {
		duration = 2.6,
		props = { tray = { 0, 1.55 } },
		sound = "bake",
		keys = {
			{ t = 0.45, R = cf(0.46, -0.88, -1.5, -5, 0, 180), L = cf(-0.46, -0.88, -1.5, -5, 0, 180), gr = 0.25, gl = 0.25 },
			{ t = 1.3, R = cf(0.46, -0.72, -2.7, -10, 0, 180), L = cf(-0.46, -0.72, -2.7, -10, 0, 180) },
			{ t = 1.55, gr = 0, gl = 0 },
			{ t = 2.05, R = cf(0.5, -0.95, -1.6, 5, 0, 180), L = cf(-0.5, -0.95, -1.6, 5, 0, 180) },
			{ t = 2.6, R = REST_R, L = REST_L, gr = 0.2, gl = 0.2 },
		},
	}

	-- Clean: wipe the counter in circles, other hand flat on the table
	local cleanKeys = {
		{ t = 0.4, R = cf(0.2, -0.95, -1.85, -38, 0, 0), gr = 0.15, L = cf(-0.5, -1.02, -1.7, -30, 15, 0), gl = 0.05 },
	}
	circleKeys(cleanKeys, 0.55, 2.0, 0.16, cf(0.18, -0.96, -1.85, -38, 0, 0), 0.16, "R", 0.15)
	table.insert(cleanKeys, { t = 2.4, R = REST_R, L = REST_L, gr = 0.2, gl = 0.2 })
	ACTIONS.clean = { duration = 2.4, props = { cloth = { 0, 2.3 } }, sound = "clean", keys = cleanKeys }

	-------------------------------------------------------------------
	-- Playback
	-------------------------------------------------------------------
	local pose = { R = REST_R, L = REST_L, gr = 0.2, gl = 0.2 }
	local holding = nil -- "cup" / "plate" / nil
	local current = nil
	local wantHold = false
	local holdGrace = 0 -- keep a fresh item in hand while the server catches up
	local visible = false

	local function setProp(name, on)
		local p = props[name]
		if not p or p.visible == on then
			return
		end
		p.visible = on
		for _, piece in ipairs(p.pieces) do
			piece.part.Transparency = on and 0 or 1
		end
	end

	local function hideAllProps(except)
		for name in pairs(props) do
			if name ~= except then
				setProp(name, false)
			end
		end
	end

	function Hands.play(actionName, data)
		local action = ACTIONS[actionName]
		if not action then
			return
		end
		local serving = actionName == "serve"
		-- start from wherever the hands are right now, so nothing ever snaps
		local keys = { { t = 0, R = pose.R, L = pose.L, gr = pose.gr, gl = pose.gl } }
		local last = keys[1]
		for index, k in ipairs(action.keys) do
			local key = { t = k.t, R = k.R or last.R, L = k.L or last.L, gr = k.gr or last.gr, gl = k.gl or last.gl }
			if serving and index == 1 then
				local from = HOLD[holding or "cup"]
				key.R = from * CFrame.new(-0.1, -0.22, -0.75)
				key.gr = HOLD_GRIP[holding or "cup"]
			end
			table.insert(keys, key)
			last = key
		end
		if data and data.color then
			cupLiquid.Color = data.color
		end
		if serving then
			hideAllProps(holding)
		else
			hideAllProps(nil)
			holding = nil
		end
		if action.fill then
			cupFill = 0
		end
		current = { action = action, serving = serving, keys = keys, start = os.clock() }
		sfx(action.sound)
	end

	function Hands.setHolding(on)
		wantHold = on
	end

	local function sample(keys, t)
		for i = 2, #keys do
			local a, b = keys[i - 1], keys[i]
			if t <= b.t then
				local alpha = ease((t - a.t) / math.max(b.t - a.t, 0.001))
				return { R = a.R:Lerp(b.R, alpha), L = a.L:Lerp(b.L, alpha), gr = a.gr + (b.gr - a.gr) * alpha, gl = a.gl + (b.gl - a.gl) * alpha }
			end
		end
		local k = keys[#keys]
		return { R = k.R, L = k.L, gr = k.gr, gl = k.gl }
	end

	-- the little "alive" movements: look sway, walking bob, breathing
	local sway = CFrame.new()
	local lastLook = camera.CFrame.LookVector
	local bobTime, clock = 0, 0

	local function placePieces(pieces, root, grip)
		for _, piece in ipairs(pieces) do
			piece.part.CFrame = root * piece.offset(grip)
		end
	end

	RunService:BindToRenderStep("MochiHands", Enum.RenderPriority.Camera.Value + 2, function(dt)
		clock += dt
		local camCF = camera.CFrame

		if current then
			local t = os.clock() - current.start
			local action = current.action
			pose = sample(current.keys, t)
			for name, window in pairs(action.props) do
				setProp(name, t >= window[1] and (window[2] == nil or t < window[2]))
			end
			if current.serving and holding and t >= action.releases then
				setProp(holding, false)
				holding = nil
			end
			if action.fill then
				cupFill = math.clamp((t - action.fill[1]) / (action.fill[2] - action.fill[1]), 0, 1)
			end
			if t >= action.duration then
				if action.holds then
					holding = action.holds
					holdGrace = os.clock() + 1.5
				end
				current = nil
			end
		else
			if holding and not wantHold and os.clock() > holdGrace then
				setProp(holding, false)
				holding = nil
			end
			local target
			if holding then
				target = { R = HOLD[holding], L = REST_L, gr = HOLD_GRIP[holding], gl = 0.2 }
			else
				target = { R = REST_R, L = REST_L, gr = 0.2, gl = 0.2 }
			end
			local k = 1 - math.exp(-dt * 7)
			pose = { R = pose.R:Lerp(target.R, k), L = pose.L:Lerp(target.L, k), gr = pose.gr + (target.gr - pose.gr) * k, gl = pose.gl + (target.gl - pose.gl) * k }
		end

		-- completely hidden when the hands are tucked away (you don't see your arms)
		local tucked = (pose.R.Position - REST_R.Position).Magnitude < 0.05 and (pose.L.Position - REST_L.Position).Magnitude < 0.05
		local shouldShow = current ~= nil or not tucked
		if shouldShow ~= visible then
			visible = shouldShow
			model.Parent = visible and camera or nil
		end
		if not visible then
			lastLook = camCF.LookVector
			return
		end

		-- sway: the hands lag a little behind when you look around
		local delta = camCF:VectorToObjectSpace(lastLook)
		lastLook = camCF.LookVector
		local targetSway = CFrame.new(math.clamp(delta.X * 0.9, -0.08, 0.08), math.clamp(delta.Y * 0.9, -0.08, 0.08), 0) * CFrame.Angles(0, math.clamp(delta.X * 0.6, -0.1, 0.1), 0)
		sway = sway:Lerp(targetSway, 1 - math.exp(-dt * 10))

		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.1
		if moving then
			bobTime += dt * 8.5
		end
		local walk = moving and 1 or 0
		local bob = CFrame.new(math.sin(bobTime) * 0.02 * walk, -math.abs(math.cos(bobTime)) * 0.025 * walk + math.sin(clock * 1.6) * 0.006, 0)

		local base = camCF * sway * bob
		local rootR = base * pose.R
		local rootL = base * pose.L
		placePieces(right, rootR, pose.gr)
		placePieces(left, rootL, pose.gl)
		for name, p in pairs(props) do
			if p.visible then
				placePieces(p.pieces, PROP_HAND[name] == "L" and rootL or rootR)
			end
		end
	end)
end

-- In Studio only: hold Left Shift and press 1-7 to preview each hand animation
if RunService:IsStudio() then
	local TEST = { "brew", "pour", "grab", "serve", "mix", "bake", "clean" }
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
			return
		end
		local name = TEST[input.KeyCode.Value - Enum.KeyCode.One.Value + 1]
		if name then
			Hands.play(name, { color = Color3.fromRGB(214, 170, 120) })
			Hands.setHolding(name == "brew" or name == "pour" or name == "grab")
		end
	end)
end

---------------------------------------------------------------------
-- Popups (coins, petals, whispers) - same grey pills
---------------------------------------------------------------------

local popupGui = screen("MochiPopups", 25)
local popupHolder = box(popupGui, { Size = UDim2.fromOffset(620, 300), Position = UDim2.new(0.5, 0, 0, 112), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1 })
autoScale(popupHolder)
make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, popupHolder)
local popupCount = 0

local function showPopup(message, kind)
	popupCount += 1
	local creepy = kind == "whisper"
	sfx(creepy and "whisper" or "popup")
	local p = pill(popupHolder, { Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = creepy and Color3.fromRGB(42, 14, 24) or PILL, BackgroundTransparency = 1, LayoutOrder = popupCount })
	make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, p)
	local scale = make("UIScale", { Scale = 0.85 }, p)
	local label = text(p, { Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 19, TextColor3 = creepy and Color3.fromRGB(255, 180, 190) or CREAM, Text = fillName(message), TextTransparency = 1 })
	tween(p, 0.35, { BackgroundTransparency = PILL_T })
	tween(label, 0.35, { TextTransparency = 0 })
	tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(creepy and 4 or 3, function()
		tween(p, 0.6, { BackgroundTransparency = 1 })
		tween(label, 0.6, { TextTransparency = 1 }).Completed:Wait()
		p:Destroy()
	end)
end

---------------------------------------------------------------------
-- In-game HUD (grey pills)
---------------------------------------------------------------------

local hudGui = screen("MochiHUD", 2, false)
local DAY_WORDS = { "Day One", "Day Two", "Day Three", "Day Four", "Day Five" }

local function pillLabel(parent, height, textSize)
	make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, parent)
	return text(parent, { Size = UDim2.fromOffset(0, height), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = textSize, RichText = true })
end

local statsPill = pill(hudGui, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(18, 58) })
autoScale(statsPill)
local statsLabel = pillLabel(statsPill, 40, 19)

local objectivePill = pill(hudGui, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, 0, 0, 58), AnchorPoint = Vector2.new(0.5, 0), Visible = false })
local objectiveScale = autoScale(objectivePill)
local objectiveLabel = pillLabel(objectivePill, 40, 20)

local orderPill = pill(hudGui, { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(18, 106), Visible = false })
autoScale(orderPill)
local orderLabel = pillLabel(orderPill, 34, 17)

local timerPill = pill(hudGui, { Size = UDim2.fromOffset(120, 44), Position = UDim2.new(1, -18, 0, 58), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = Color3.fromRGB(42, 12, 20), Visible = false })
autoScale(timerPill)
local timerLabel = text(timerPill, { Size = UDim2.new(1, -24, 1, -14), Position = UDim2.fromOffset(12, 7), FontFace = F_HEAVY, TextColor3 = Color3.fromRGB(255, 120, 135) })

local function soft(str)
	return '<font color="#CDBEC8" weight="semibold">' .. str .. "</font>"
end

local groupSize = 1
local lastObjective = ""
local function onHUD(state)
	if not state or state.hidden then
		hudGui.Enabled = false
		Hands.setHolding(false)
		return
	end
	hudGui.Enabled = true
	groupSize = state.players or 1
	local day = state.day or 1
	statsPill.Visible = day <= 5
	statsLabel.Text = (DAY_WORDS[day] or "Day Six") .. "     " .. tostring(state.coins or 0) .. " " .. soft("coins")
	local objective = state.objective or ""
	objectivePill.Visible = objective ~= ""
	if objective ~= lastObjective then
		lastObjective = objective
		objectiveLabel.Text = objective
		if objective ~= "" then
			objectiveScale.Scale = currentScale() * 0.9
			tween(objectiveScale, 0.5, { Scale = currentScale() }, Enum.EasingStyle.Back)
		end
	end
	local lines = {}
	if state.order then
		table.insert(lines, soft("order  ") .. state.order)
	end
	if state.holding then
		table.insert(lines, soft("holding  ") .. state.holding)
	end
	orderPill.Visible = #lines > 0
	orderLabel.Text = table.concat(lines, "      ")
	Hands.setHolding(state.holding ~= nil)
	if state.timer then
		timerPill.Visible = true
		timerLabel.Text = string.format("%d:%02d", state.timer // 60, state.timer % 60)
	else
		timerPill.Visible = false
	end
end

---------------------------------------------------------------------
-- Lobby: waiting at a café table (gets its full redesign in the lobby stage)
---------------------------------------------------------------------

local waitGui = screen("MochiWaiting", 3, false)
local waitCard = pill(waitGui, { Size = UDim2.fromOffset(340, 104), Position = UDim2.new(0.5, 0, 1, -40), AnchorPoint = Vector2.new(0.5, 1) }, 22)
autoScale(waitCard)
local waitTitle = text(waitCard, { Size = UDim2.new(1, -40, 0, 30), Position = UDim2.fromOffset(20, 12), FontFace = F_HEAVY, Text = "Table for Two" })
local waitInfo = text(waitCard, { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 46), FontFace = F_SEMI, TextColor3 = SOFT_TEXT, Text = "" })
local waitBarBack = box(waitCard, { Size = UDim2.new(1, -60, 0, 4), Position = UDim2.fromOffset(30, 80), BackgroundColor3 = Color3.fromRGB(90, 70, 90) })
corner(waitBarBack)
local waitBar = box(waitBarBack, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLUSH })
corner(waitBar)
local NUMBER_WORDS = { "One", "Two", "Three", "Four", "Five" }

local function onLobbyStatus(status)
	if not status then
		waitGui.Enabled = false
		return
	end
	waitGui.Enabled = true
	waitTitle.Text = "Table for " .. (NUMBER_WORDS[status.capacity] or tostring(status.capacity))
	if status.full then
		waitInfo.Text = "this table is full, try another one"
		waitBar.Size = UDim2.fromScale(0, 1)
	elseif status.countdown then
		waitInfo.Text = status.count .. " of " .. status.capacity .. " seats taken  ·  opening in " .. status.countdown
		tween(waitBar, 0.5, { Size = UDim2.fromScale(math.clamp(status.countdown / 30, 0, 1), 1) }, Enum.EasingStyle.Linear)
	else
		waitInfo.Text = status.count .. " of " .. status.capacity .. " seats taken"
	end
end

-- Petals you collected fade out on your screen for a minute
local function hidePetal(petal)
	if typeof(petal) ~= "Instance" or not petal:IsA("BasePart") then
		return
	end
	local old = petal:GetAttribute("ShownTransparency") or petal.Transparency
	petal:SetAttribute("ShownTransparency", old)
	tween(petal, 0.3, { Transparency = 1 })
	local emitter = petal:FindFirstChildOfClass("ParticleEmitter")
	if emitter then
		emitter.Enabled = false
	end
	task.delay(60, function()
		if petal.Parent then
			tween(petal, 1, { Transparency = old })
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
		for _, item in ipairs(list) do
			item.part.CFrame = item.base * CFrame.new(0, math.sin(t * 1.7 + item.phase) * 0.3, 0) * CFrame.Angles(math.sin(t + item.phase) * 0.3, t * 1.2 + item.phase, 0)
		end
	end)
end)

---------------------------------------------------------------------
-- Fades, day cards, endings, loading
---------------------------------------------------------------------

local fadeGui = screen("MochiFade", 10)
local fadeFrame = box(fadeGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 6, 12), BackgroundTransparency = 1, ZIndex = 1 })

local card = box(fadeGui, { Size = UDim2.fromOffset(720, 200), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
autoScale(card)
local cardKicker = text(card, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 0), TextColor3 = BLUSH, TextTransparency = 1, ZIndex = 3 })
local cardTitle = text(card, { Size = UDim2.new(1, 0, 0, 84), Position = UDim2.fromOffset(0, 30), FontFace = F_HEAVY, TextColor3 = CREAM, TextTransparency = 1, ZIndex = 3 })
local cardLine = box(card, { Size = UDim2.fromOffset(0, 2), Position = UDim2.new(0.5, 0, 0, 128), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = BLUSH, BackgroundTransparency = 0.3, ZIndex = 3 })
corner(cardLine)
local cardSub = text(card, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 142), FontFace = F_SEMI, TextColor3 = SOFT_TEXT, TextTransparency = 1, ZIndex = 3 })
local cardScale = make("UIScale", {}, cardTitle)

local function fade(direction)
	tween(fadeFrame, 1.4, { BackgroundTransparency = direction == "out" and 0 or 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end

local cardToken = 0
local function showCard(kicker, title, subtitle, seconds, scary)
	cardToken += 1
	local token = cardToken
	sfx("dayCard")
	cardKicker.Text = string.upper(kicker or "")
	cardKicker.TextColor3 = scary and Color3.fromRGB(235, 90, 110) or BLUSH
	cardTitle.Text = fillName(title or "")
	cardSub.Text = fillName(subtitle or "")
	cardTitle.TextTransparency = 1
	cardTitle.Position = UDim2.fromOffset(0, 44)
	cardScale.Scale = 0.96
	tween(cardKicker, 0.9, { TextTransparency = 0 })
	tween(cardTitle, 1.2, { TextTransparency = 0, Position = UDim2.fromOffset(0, 30) }, Enum.EasingStyle.Quint)
	tween(cardScale, 3.5, { Scale = 1.02 }, Enum.EasingStyle.Sine)
	cardLine.Size = UDim2.fromOffset(0, 2)
	tween(cardLine, 1.4, { Size = UDim2.fromOffset(200, 2) }, Enum.EasingStyle.Quint)
	task.delay(0.8, function()
		if token == cardToken then
			tween(cardSub, 1.2, { TextTransparency = 0 })
		end
	end)
	if seconds then
		task.delay(seconds, function()
			if token == cardToken then
				for _, l in ipairs({ cardKicker, cardTitle, cardSub }) do
					tween(l, 1, { TextTransparency = 1 }, Enum.EasingStyle.Sine)
				end
				tween(cardLine, 1, { Size = UDim2.fromOffset(0, 2) }, Enum.EasingStyle.Sine)
			end
		end)
	end
end

-- Loading screen: calm, just words
local TIPS = {
	"Be nice to the regulars. They notice everything.",
	"Every choice you make is remembered.",
	"Theo loves a hard worker.",
	"Look closely at the photos on the wall.",
	"If someone warns you, maybe listen.",
}
local loading = box(fadeGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(26, 16, 28), Visible = false, ZIndex = 20 })
local loadingInner = box(loading, { Size = UDim2.fromOffset(560, 140), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 21 })
autoScale(loadingInner)
local loadingText = text(loadingInner, { Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 10), FontFace = F_HEAVY, Text = "Opening the café", ZIndex = 21 })
local tipPill = pill(loadingInner, { Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, 0, 0, 70), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 21, BackgroundTransparency = 0.5 })
make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, tipPill)
local loadingTip = text(tipPill, { Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 17, FontFace = F_SEMI, TextColor3 = SOFT_TEXT, ZIndex = 22 })

local function showLoading()
	if loading.Visible then
		return
	end
	loading.Visible = true
	loading.BackgroundTransparency = 1
	tween(loading, 0.6, { BackgroundTransparency = 0 })
	fadeFrame.BackgroundTransparency = 0
	loadingTip.Text = TIPS[math.random(#TIPS)]
	task.spawn(function()
		local t = 0
		while loading.Visible do
			t += task.wait()
			loadingText.Text = "Opening the café" .. string.rep(".", math.floor(t * 2) % 4)
			loadingText.TextTransparency = 0.1 + (math.sin(t * 2) + 1) * 0.08
		end
	end)
end
local function hideLoading()
	loading.Visible = false
end

---------------------------------------------------------------------
-- Dialogue box (grey pill style)
---------------------------------------------------------------------

local THEMES = {
	cute = { bg = PILL, bgT = 0.12, text = CREAM, accent = BLUSH, button = PILL, buttonText = CREAM },
	dark = { bg = Color3.fromRGB(16, 8, 12), bgT = 0.06, text = Color3.fromRGB(240, 212, 220), accent = Color3.fromRGB(220, 90, 110), button = Color3.fromRGB(40, 12, 20), buttonText = Color3.fromRGB(255, 205, 215) },
}
local theme = THEMES.cute

local SPEAKERS = {
	Theo = { name = "Theo", color = Color3.fromRGB(236, 140, 165) },
	Hooded = { name = "Hooded Stranger", color = Color3.fromRGB(140, 140, 160) },
	Milo = { name = "Milo", color = Color3.fromRGB(130, 165, 235) },
	You = { name = "You", color = Color3.fromRGB(185, 160, 235) },
	Note = { name = "Note", color = Color3.fromRGB(215, 180, 130) },
	Phone = { name = "Phone", color = Color3.fromRGB(120, 200, 170) },
}

local dialogueGui = screen("MochiDialogue", 40, false)
local dialogBox = box(dialogueGui, { Size = UDim2.fromOffset(820, 178), Position = UDim2.new(0.5, 0, 1, -30), AnchorPoint = Vector2.new(0.5, 1) })
autoScale(dialogBox)
corner(dialogBox, 26)
local nameText = text(dialogBox, { Size = UDim2.new(1, -60, 0, 24), Position = UDim2.fromOffset(30, 18), TextScaled = false, TextSize = 21, FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Left })
local bodyText = text(dialogBox, { Size = UDim2.new(1, -60, 1, -78), Position = UDim2.fromOffset(30, 50), TextScaled = false, TextSize = 23, FontFace = F_SEMI, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.15 })
local hint = text(dialogBox, { Size = UDim2.fromOffset(200, 18), Position = UDim2.new(1, -28, 1, -14), AnchorPoint = Vector2.new(1, 1), TextScaled = false, TextSize = 14, FontFace = F_SEMI, TextXAlignment = Enum.TextXAlignment.Right, Text = "tap to continue" })
local clickCatcher = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, dialogBox)
local choiceFrame = box(dialogueGui, { Size = UDim2.fromOffset(540, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(0.5, 0, 1, -232), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false })
autoScale(choiceFrame)
make("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, choiceFrame)

applyTheme = function(name)
	theme = THEMES[name] or THEMES.cute
	dialogBox.BackgroundColor3 = theme.bg
	dialogBox.BackgroundTransparency = theme.bgT
	bodyText.TextColor3 = theme.text
	hint.TextColor3 = theme.accent
end
applyTheme("cute")

local function openDialogue(on)
	if on == dialogueGui.Enabled then
		return
	end
	needMouse("dialogue", on)
	if on then
		dialogueGui.Enabled = true
		dialogBox.Position = UDim2.new(0.5, 0, 1, 10)
		dialogBox.BackgroundTransparency = 1
		tween(dialogBox, 0.45, { Position = UDim2.new(0.5, 0, 1, -30), BackgroundTransparency = theme.bgT }, Enum.EasingStyle.Quint)
	else
		dialogueGui.Enabled = false
	end
end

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
	local graphemes = {}
	for first, last in utf8.graphemes(str) do
		table.insert(graphemes, string.sub(str, first, last))
	end
	typing, skipTyping = true, false
	for i, ch in ipairs(graphemes) do
		if skipTyping then
			break
		end
		bodyText.MaxVisibleGraphemes = i
		if i % 3 == 0 and ch ~= " " then
			sfx("textBlip", 0.4)
		end
		task.wait((ch == "." or ch == "?" or ch == "!") and 0.14 or (ch == "," and 0.07 or 0.024))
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
		local b = make("TextButton", { Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = theme.button, BackgroundTransparency = 1, AutoButtonColor = false, FontFace = F_BOLD, TextSize = 19, TextColor3 = theme.buttonText, TextTransparency = 1, Text = fillName(choiceText), LayoutOrder = i }, choiceFrame)
		corner(b)
		local line = stroke(b, theme.accent, 1.5, 1)
		make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, b)
		local s = make("UIScale", { Scale = 0.92 }, b)
		task.delay(i * 0.08, function()
			tween(b, 0.35, { BackgroundTransparency = PILL_T, TextTransparency = 0 })
			tween(s, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
		b.MouseEnter:Connect(function()
			sfx("hover", 0.5)
			tween(line, 0.2, { Transparency = 0.2 })
			tween(s, 0.2, { Scale = 1.03 })
		end)
		b.MouseLeave:Connect(function()
			tween(line, 0.2, { Transparency = 1 })
			tween(s, 0.2, { Scale = 1 })
		end)
		b.Activated:Connect(function()
			sfx("click")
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
	nameText.Visible = speaker ~= nil
	if speaker then
		nameText.Text = speaker.name
		nameText.TextColor3 = speaker.color
	end
	-- narration (no speaker) sits a little softer
	bodyText.FontFace = speaker and F_SEMI or F_REG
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
		openDialogue(true)
		local pick
		for _, line in ipairs(item.lines) do
			pick = showLine(line) or pick
		end
		if #queue == 0 then
			openDialogue(false)
		end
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
-- Shop + premium panels (fully redesigned in the lobby stage)
---------------------------------------------------------------------

local shopGui = screen("MochiShop", 35, false)
local shopDim = box(shopGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55 })
local shopPanel = pill(shopGui, { Size = UDim2.fromOffset(540, 460), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.08 }, 28)
local shopScale = autoScale(shopPanel)
local shopTitle = text(shopPanel, { Size = UDim2.new(1, -48, 0, 36), Position = UDim2.fromOffset(24, 20), FontFace = F_HEAVY, Text = "Sakura Goods" })
local shopSubtitle = text(shopPanel, { Size = UDim2.new(1, -48, 0, 20), Position = UDim2.fromOffset(24, 60), FontFace = F_SEMI, TextColor3 = SOFT_TEXT })
local shopList = make("ScrollingFrame", { Size = UDim2.new(1, -36, 1, -170), Position = UDim2.fromOffset(18, 96), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = BLUSH, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, shopPanel)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, shopList)

local function pillButton(parent, label, size, position, filled)
	local b = make("TextButton", { Size = size, Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = filled and BLUSH or PILL, BackgroundTransparency = filled and 0 or 0.4, AutoButtonColor = false, FontFace = F_BOLD, TextSize = 17, TextColor3 = filled and PLUM or CREAM, Text = label }, parent)
	corner(b)
	local s = make("UIScale", {}, b)
	b.MouseEnter:Connect(function()
		sfx("hover", 0.5)
		tween(s, 0.2, { Scale = 1.05 })
	end)
	b.MouseLeave:Connect(function()
		tween(s, 0.2, { Scale = 1 })
	end)
	b.Activated:Connect(function()
		sfx("click")
	end)
	return b
end

local shopClose = pillButton(shopPanel, "Close", UDim2.fromOffset(140, 40), UDim2.new(0.5, 0, 1, -38), true)
local function closeShop()
	shopGui.Enabled = false
	needMouse("shop", false)
end
shopClose.Activated:Connect(closeShop)
shopDim.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		closeShop()
	end
end)

local petalsNow = 0
local function shopRow(order, name, desc, priceText, state, onBuy)
	local row = box(shopList, { Size = UDim2.new(1, -8, 0, 76), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.93, LayoutOrder = order })
	corner(row, 18)
	text(row, { Size = UDim2.new(1, -190, 0, 24), Position = UDim2.fromOffset(18, 12), FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Left, Text = name })
	text(row, { Size = UDim2.new(1, -190, 0, 32), Position = UDim2.fromOffset(18, 38), TextScaled = false, TextSize = 14, FontFace = F_SEMI, TextWrapped = true, TextColor3 = SOFT_TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = desc or "" })
	local label = state == "owned" and "Owned" or (state == "soon" and "Coming soon" or priceText)
	local b = pillButton(row, label, UDim2.fromOffset(136, 40), UDim2.new(1, -82, 0.5, 0), state == "buy")
	if state == "buy" then
		b.Activated:Connect(onBuy)
	else
		b.TextTransparency = 0.4
	end
end

local function clearShop()
	for _, child in ipairs(shopList:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

local function showShop()
	if not shopGui.Enabled then
		shopGui.Enabled = true
		needMouse("shop", true)
		shopScale.Scale = currentScale() * 0.92
		tween(shopScale, 0.4, { Scale = currentScale() }, Enum.EasingStyle.Back)
	end
end

local function openShop(state)
	clearShop()
	petalsNow = state.petals or petalsNow
	shopTitle.Text = "Sakura Goods"
	shopSubtitle.Text = "you have " .. tostring(petalsNow) .. " petals"
	for i, item in ipairs(state.items or {}) do
		shopRow(i, item.name, item.desc, item.price .. " petals", item.owned and "owned" or "buy", function()
			if remotes then
				remotes.Shop:FireServer("buy", item.id)
			end
		end)
	end
	showShop()
end

local function openPremium(passes)
	clearShop()
	shopTitle.Text = "Premium Passes"
	shopSubtitle.Text = "support the café with Robux"
	for i, pass in ipairs(passes or {}) do
		local state = pass.owned and "owned" or ((pass.id or 0) == 0 and "soon" or "buy")
		shopRow(i, pass.name, pass.desc, "Buy", state, function()
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end)
	end
	showShop()
end

---------------------------------------------------------------------
-- Title screen
---------------------------------------------------------------------

local titleGui = screen("MochiTitle", 30, false)
local titleRoot = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, titleGui)

-- Dark dip used between camera shots (sits under everything else)
local shotFade = box(titleRoot, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 8, 16), BackgroundTransparency = 1, ZIndex = 0 })

-- Soft colour wash only at the top and bottom, so the lobby film shows through
local topWash = box(titleRoot, { Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.fromRGB(70, 42, 86), ZIndex = 1 })
make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, topWash)
local bottomWash = box(titleRoot, { Size = UDim2.fromScale(1, 0.45), Position = UDim2.fromScale(0, 0.55), BackgroundColor3 = Color3.fromRGB(60, 30, 52), ZIndex = 1 })
make("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }) }, bottomWash)

local function circle(parent, size, position, color, z)
	local f = box(parent, { Size = size, Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, ZIndex = z or 1 })
	corner(f)
	return f
end

-- Sleepy moon (kept)
local moon = circle(titleRoot, UDim2.fromOffset(150, 150), UDim2.fromScale(0.83, 0.2), Color3.fromRGB(255, 244, 214), 3)
autoScale(moon)
local glows = {}
for i = 1, 3 do
	local glow = circle(moon, UDim2.fromScale(1 + i * 0.3, 1 + i * 0.3), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(255, 236, 210), 2)
	glow.BackgroundTransparency = 0.6 + i * 0.12
	glows[i] = glow
end
for _, spot in ipairs({ { 0.3, 0.3, 0.16 }, { 0.68, 0.74, 0.12 }, { 0.77, 0.32, 0.08 } }) do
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
local zzz = text(moon, { Size = UDim2.fromOffset(40, 30), Position = UDim2.new(1, 6, 0, -10), FontFace = F_HEAVY, Text = "z", ZIndex = 6 })

-- Title lettering: same rounded font, heavy weight, soft drop shadow
local titleBlock = box(titleRoot, { Size = UDim2.fromOffset(760, 210), Position = UDim2.fromScale(0.5, 0.2), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 6 })
autoScale(titleBlock)
local welcome = text(titleBlock, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 0), TextColor3 = BLUSH, Text = "welcome to", ZIndex = 7 })
local titleShadow = text(titleBlock, { Size = UDim2.new(1, 0, 0, 110), Position = UDim2.fromOffset(4, 34), FontFace = F_HEAVY, TextColor3 = Color3.fromRGB(80, 30, 60), TextTransparency = 0.55, Text = "Mochi Moon", ZIndex = 6 })
local titleText = text(titleBlock, { Size = UDim2.new(1, 0, 0, 110), Position = UDim2.fromOffset(0, 28), FontFace = F_HEAVY, Text = "Mochi Moon", ZIndex = 7 })
local titleScale = make("UIScale", {}, titleText)
local cafeText = text(titleBlock, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 140), FontFace = F_HEAVY, TextColor3 = BLUSH, Text = "café", ZIndex = 7 })
local subtitle = text(titleBlock, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 184), FontFace = F_SEMI, TextColor3 = Color3.fromRGB(255, 232, 240), Text = "a cosy café life sim", ZIndex = 7 })

-- Bunny barista (kept)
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
	ears[i] = ear
end
local body = blob(bunny, UDim2.fromOffset(140, 100), UDim2.fromOffset(120, 262), WHITE, 9, 46)
stroke(body, OUTLINE, 2.5)
local apron = blob(body, UDim2.fromOffset(84, 70), UDim2.fromScale(0.5, 0.62), Color3.fromRGB(246, 160, 184), 10, 20)
blob(apron, UDim2.fromOffset(30, 16), UDim2.fromScale(0.5, 0.6), Color3.fromRGB(255, 214, 226), 11, 6)
local head = blob(bunny, UDim2.fromOffset(196, 158), UDim2.fromOffset(120, 180), WHITE, 10, 79)
stroke(head, OUTLINE, 2.5)
local eyes, shines = {}, {}
for _, x in ipairs({ 0.32, 0.68 }) do
	local eye = blob(head, UDim2.fromOffset(22, 28), UDim2.fromScale(x, 0.5), Color3.fromRGB(58, 36, 50), 11, 11)
	table.insert(shines, blob(eye, UDim2.fromOffset(8, 8), UDim2.fromScale(0.34, 0.3), WHITE, 12))
	blob(eye, UDim2.fromOffset(4, 4), UDim2.fromScale(0.66, 0.68), WHITE, 12)
	table.insert(eyes, eye)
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
	cupSteam[i] = blob(cup, UDim2.fromOffset(4, 14), UDim2.fromOffset(16 + i * 8, 10), CREAM, 13)
end
local bubble = pill(bunny, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(200, 60), Visible = false, ZIndex = 16 })
make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, bubble)
local bubbleText = text(bubble, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 18, ZIndex = 17 })
local poke = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 18 }, bunny)
local BUNNY_LINES = { "welcome in!", "fresh mochi today", "you look tired. sit down?", "have some tea", "stay as long as you like", "don't drink the tea." }
local pokes, bubbleToken, squish = 0, 0, 0
poke.Activated:Connect(function()
	pokes += 1
	bubbleToken += 1
	local token = bubbleToken
	local line = pokes % 7 == 0 and BUNNY_LINES[#BUNNY_LINES] or BUNNY_LINES[(pokes - 1) % (#BUNNY_LINES - 1) + 1]
	bubbleText.Text = line
	bubble.BackgroundColor3 = line == BUNNY_LINES[#BUNNY_LINES] and Color3.fromRGB(60, 10, 24) or PILL
	bubble.Visible = true
	squish = 1
	sfx("click")
	task.delay(2.4, function()
		if token == bubbleToken then
			bubble.Visible = false
		end
	end)
end)

-- Falling petals
local petals = {}
for i = 1, 30 do
	local size = math.random(9, 17)
	local p = box(titleRoot, { Size = UDim2.fromOffset(size, math.floor(size * 0.65)), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 236, 242) or Color3.fromRGB(255, 176, 202), BackgroundTransparency = 0.1, ZIndex = 19 })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, p)
	petals[i] = { frame = p, x = math.random(), y = math.random() * 1.2 - 0.2, speed = 0.03 + math.random() * 0.04, sway = 0.015 + math.random() * 0.03, phase = math.random() * 6, spin = math.random(-90, 90) }
end

-- Art buttons: your own picture, or a grey placeholder box with its name on it
local function artButton(parent, key, placeholderName, size, position)
	local id = ART[key] or ""
	local b = make("ImageButton", {
		Name = placeholderName,
		Size = size,
		Position = position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(150, 150, 150),
		BackgroundTransparency = id == "" and 0 or 1,
		Image = id == "" and "" or ("rbxassetid://" .. id),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 20,
	}, parent)
	if id == "" then
		corner(b, 14)
		stroke(b, Color3.fromRGB(95, 95, 95), 2)
		text(b, { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.new(0.5, 0, 0.5, -8), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = F_HEAVY, TextColor3 = Color3.fromRGB(55, 55, 55), Text = placeholderName, ZIndex = 21 })
		text(b, { Size = UDim2.new(1, -24, 0, 14), Position = UDim2.new(0.5, 0, 0.5, 16), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = F_SEMI, TextColor3 = Color3.fromRGB(80, 80, 80), Text = "placeholder  ·  ART." .. key, ZIndex = 21 })
	end
	return b
end

-- Hand-made feel: buttons rest at a slight tilt, bob gently, lean in when hovered, squash when pressed
local wobblers = {}
local function wobbly(b, restTilt, phase)
	local w = { button = b, scale = make("UIScale", {}, b), tilt = restTilt, phase = phase, hover = 0, hoverGoal = 0, press = 0, base = b.Position, entering = false }
	b.MouseEnter:Connect(function()
		w.hoverGoal = 1
		sfx("hover", 0.5)
	end)
	b.MouseLeave:Connect(function()
		w.hoverGoal = 0
	end)
	b.MouseButton1Down:Connect(function()
		w.press = 1
	end)
	b.Activated:Connect(function()
		sfx("click")
	end)
	table.insert(wobblers, w)
	return w
end

local menuArea = box(titleRoot, { Size = UDim2.fromOffset(640, 380), Position = UDim2.fromScale(0.5, 0.7), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 20 })
autoScale(menuArea)

local startButton = artButton(menuArea, "startButton", "Start button", UDim2.fromOffset(300, 110), UDim2.new(0.5, 0, 0, 230))
wobbly(startButton, -2, 0)
local soloCard = artButton(menuArea, "soloCard", "Play Alone card", UDim2.fromOffset(240, 314), UDim2.new(0.5, -140, 0.5, 0))
local friendsCard = artButton(menuArea, "friendsCard", "With Friends card", UDim2.fromOffset(240, 314), UDim2.new(0.5, 140, 0.5, 0))
local soloW = wobbly(soloCard, -3, 1.3)
local friendsW = wobbly(friendsCard, 2.5, 2.4)
local backButton = make("TextButton", { Size = UDim2.fromOffset(110, 34), Position = UDim2.new(0.5, 0, 1, 14), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = PILL, BackgroundTransparency = PILL_T, AutoButtonColor = false, FontFace = F_BOLD, TextSize = 16, TextColor3 = CREAM, Text = "back", ZIndex = 20, Visible = false }, menuArea)
corner(backButton)

local menuState = "start"
local function showMenu(which)
	menuState = which
	local cardsOn = which == "mode"
	startButton.Visible = not cardsOn
	bunny.Visible = not cardsOn
	backButton.Visible = cardsOn
	soloCard.Visible = cardsOn
	friendsCard.Visible = cardsOn
	if cardsOn then
		sfx("cardsIn")
		for i, w in ipairs({ soloW, friendsW }) do
			-- slide up from below with a little spin, one after the other
			w.entering = true
			w.button.Position = w.base + UDim2.fromOffset(0, 140)
			w.button.Rotation = w.tilt + (i == 1 and -12 or 12)
			task.delay((i - 1) * 0.12, function()
				tween(w.button, 0.75, { Position = w.base, Rotation = w.tilt }, Enum.EasingStyle.Back).Completed:Connect(function()
					w.entering = false
				end)
			end)
		end
	end
end

-- Title camera: a slow "film" of the lobby spawn, gentle shots that dip through dark
local SHOTS = {
	-- { start position, start look-at, end position, end look-at }  (relative to the spawn point)
	{ Vector3.new(0, 4.5, 24), Vector3.new(0, 5, -40), Vector3.new(0, 3.6, 11), Vector3.new(0, 5.5, -40) },
	{ Vector3.new(-15, 3, -4), Vector3.new(-2, 4, -22), Vector3.new(-8, 3.4, -13), Vector3.new(6, 5, -26) },
	{ Vector3.new(10, 3.5, 6), Vector3.new(0, 2, -8), Vector3.new(17, 17, 19), Vector3.new(0, 3, -22) },
	{ Vector3.new(4, 1.3, -1), Vector3.new(-6, 2.5, -20), Vector3.new(-3, 1.5, -7), Vector3.new(-6, 3.2, -32) },
}
local SHOT_LENGTH = 12
local CROSSFADE = 1.3

local titleOpen = false
local titleConnection
local cameraFlight

local function spawnPoint()
	local lobby = workspace:FindFirstChild("SakuraLobby")
	return lobby and lobby:GetAttribute("SpawnPoint") or Vector3.new(0, 3, 95)
end

local function shotCFrame(shotTime)
	local index = math.floor(shotTime / SHOT_LENGTH) % #SHOTS + 1
	local alpha = (shotTime % SHOT_LENGTH) / SHOT_LENGTH
	local shot = SHOTS[index]
	local a = ease(alpha)
	local origin = spawnPoint()
	local pos = origin + shot[1]:Lerp(shot[3], a)
	local look = origin + shot[2]:Lerp(shot[4], a)
	-- tiny handheld drift so it feels filmed, not robotic
	local drift = Vector3.new(math.sin(shotTime * 0.7) * 0.15, math.sin(shotTime * 0.53) * 0.1, 0)
	return CFrame.lookAt(pos + drift, look), alpha
end

-- Smoothly fly the camera from the film into your own eyes, then hand control back
local function glideToPlayer()
	local character = player.Character
	local headPart = character and character:FindFirstChild("Head")
	local startCF = camera.CFrame
	local t0 = os.clock()
	if cameraFlight then
		cameraFlight:Disconnect()
	end
	cameraFlight = RunService.RenderStepped:Connect(function()
		local alpha = (os.clock() - t0) / 1.6
		local target = startCF
		if headPart and headPart.Parent then
			target = CFrame.new(headPart.Position + Vector3.new(0, 0.4, 0)) * headPart.CFrame.Rotation
		end
		camera.CFrame = startCF:Lerp(target, ease(alpha, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut))
		if alpha >= 1 then
			cameraFlight:Disconnect()
			cameraFlight = nil
			camera.CameraType = Enum.CameraType.Custom
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				camera.CameraSubject = humanoid
			end
		end
	end)
end

local function closeTitle(flyIn)
	if not titleOpen then
		return
	end
	titleOpen = false
	needMouse("title", false)
	tween(titleRoot, 0.9, { GroupTransparency = 1 }, Enum.EasingStyle.Sine).Completed:Connect(function()
		if not titleOpen then
			titleGui.Enabled = false
		end
	end)
	if titleConnection then
		titleConnection:Disconnect()
		titleConnection = nil
	end
	if flyIn then
		glideToPlayer()
	else
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

local function openTitle()
	if titleOpen then
		return
	end
	titleOpen = true
	needMouse("title", true)
	queue = {}
	openDialogue(false)
	hudGui.Enabled = false
	waitGui.Enabled = false
	closeShop()
	hideLoading()
	fade("in")
	titleGui.Enabled = true
	titleRoot.GroupTransparency = 1
	tween(titleRoot, 2, { GroupTransparency = 0 }, Enum.EasingStyle.Sine)
	showMenu("start")
	setMood("title")
	playMusic("title")

	-- the title writes itself in, letter by letter
	titleText.MaxVisibleGraphemes = 0
	titleShadow.MaxVisibleGraphemes = 0
	for _, l in ipairs({ welcome, cafeText, subtitle }) do
		l.TextTransparency = 1
	end
	task.spawn(function()
		task.wait(0.8)
		tween(welcome, 1.2, { TextTransparency = 0 })
		for i = 1, 10 do
			titleText.MaxVisibleGraphemes = i
			titleShadow.MaxVisibleGraphemes = i
			task.wait(0.085)
		end
		titleText.MaxVisibleGraphemes = -1
		titleShadow.MaxVisibleGraphemes = -1
		tween(cafeText, 1, { TextTransparency = 0 })
		task.wait(0.3)
		tween(subtitle, 1.4, { TextTransparency = 0 })
	end)

	local t = 0
	local shotTime = 0
	local nextBlink, nextGlitch = 3, 26 + math.random() * 10
	titleConnection = RunService.RenderStepped:Connect(function(dt)
		t += dt
		shotTime += dt
		camera.CameraType = Enum.CameraType.Scriptable
		local shotCF, alpha = shotCFrame(shotTime)
		camera.CFrame = shotCF
		-- dip to dark at the end and start of each shot
		local edge = math.min(alpha * SHOT_LENGTH, (1 - alpha) * SHOT_LENGTH)
		shotFade.BackgroundTransparency = math.clamp(edge / CROSSFADE, 0, 1)

		-- bunny: soft bounce, ear wiggle, steam, squish when poked
		squish = math.max(0, squish - dt * 3)
		bunny.Position = UDim2.new(0.2, 0, 0.66, math.sin(t * 2) * 6)
		bunny.Rotation = math.sin(t * 1.1) * 2
		bunnyScale.Scale = currentScale() * (1 - math.sin(squish * math.pi) * 0.06)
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
				tween(eye, 0.06, { Size = UDim2.fromOffset(22, 3) })
			end
			task.delay(0.13, function()
				for _, eye in ipairs(eyes) do
					tween(eye, 0.08, { Size = UDim2.fromOffset(22, 28) })
				end
			end)
			nextBlink = 2.5 + math.random() * 3
		end

		-- ...did the bunny just look at you?
		nextGlitch -= dt
		if nextGlitch <= 0 then
			nextGlitch = 28 + math.random() * 16
			for _, eye in ipairs(eyes) do
				eye.BackgroundColor3 = Color3.fromRGB(190, 0, 30)
			end
			for _, s in ipairs(shines) do
				s.Visible = false
			end
			subtitle.Text = "you'll never want to leave"
			titleText.TextColor3 = Color3.fromRGB(255, 200, 205)
			shotFade.BackgroundColor3 = Color3.fromRGB(90, 0, 24)
			task.delay(0.16, function()
				for _, eye in ipairs(eyes) do
					eye.BackgroundColor3 = Color3.fromRGB(58, 36, 50)
				end
				for _, s in ipairs(shines) do
					s.Visible = true
				end
				subtitle.Text = "a cosy café life sim"
				titleText.TextColor3 = CREAM
				shotFade.BackgroundColor3 = Color3.fromRGB(16, 8, 16)
			end)
		end

		titleScale.Scale = 1 + math.sin(t * 1.6) * 0.012
		moon.Position = UDim2.fromScale(0.83, 0.2 + math.sin(t * 0.7) * 0.01)
		moon.Rotation = math.sin(t * 0.5) * 4
		zzz.Position = UDim2.new(1, 6 + math.sin(t) * 4, 0, -10 - (t * 8) % 20)
		zzz.TextTransparency = ((t * 8) % 20) / 20
		for i, glow in ipairs(glows) do
			glow.BackgroundTransparency = 0.6 + i * 0.12 + math.sin(t * 1.4 + i) * 0.04
		end

		-- the hand-made buttons: tilt, bob, lean in on hover, squash on press
		for _, w in ipairs(wobblers) do
			w.hover += (w.hoverGoal - w.hover) * (1 - math.exp(-dt * 12))
			w.press = math.max(0, w.press - dt * 5)
			if w.button.Visible and not w.entering then
				local calm = 1 - w.hover
				w.button.Position = w.base + UDim2.fromOffset(0, math.sin(t * 1.8 + w.phase) * 3 * calm - w.hover * 6)
				w.button.Rotation = w.tilt * calm + math.sin(t * 1.2 + w.phase) * 0.6 * calm
				w.scale.Scale = 1 + w.hover * 0.06 - math.sin(w.press * math.pi) * 0.05
			end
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

startButton.Activated:Connect(function()
	showMenu("mode")
end)
backButton.Activated:Connect(function()
	showMenu("start")
end)

-- Play Alone: straight into the café (your saved progress continues)
soloCard.Activated:Connect(function()
	if menuState ~= "mode" then
		return
	end
	if not remotes then
		showPopup("still connecting to the café... try again in a second")
		return
	end
	closeTitle(false)
	showLoading()
	remotes.Menu:FireServer("solo", false)
end)

-- With Friends: the camera glides down into your eyes on Sakura Street
friendsCard.Activated:Connect(function()
	if menuState ~= "mode" then
		return
	end
	closeTitle(true)
	setMood("lobby")
	playMusic("lobby")
	task.delay(1.8, function()
		showPopup("walk into one of the little cafés at the end of the street")
	end)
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
		hideLoading()
		showCard("", title, sub, 4)
	elseif name == "ending" then
		local kind, title = "Ending", tostring(arg)
		if type(arg) == "table" then
			kind, title = arg[1], arg[2]
		end
		fade("out")
		task.delay(1.4, function()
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
		closeTitle(false)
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
		petalsNow = arg
	elseif name == "hidePetal" then
		hidePetal(arg)
	elseif name == "hands" then
		if type(arg) == "table" then
			Hands.play(arg.action, arg)
		end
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
	remotes.Dialogue.OnClientEvent:Connect(queueDialogue)
	remotes.Profile.OnClientEvent:Connect(function() end) -- saved progress info (not shown yet)
	remotes.Effect.OnClientEvent:Connect(handleEffect)
	print("[MochiMoon] Screen UI connected to the server")
end)
