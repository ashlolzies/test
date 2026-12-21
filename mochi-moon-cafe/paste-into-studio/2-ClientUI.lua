-- ============================================================
-- MOCHI MOON CAFE - ClientUI
-- Make a *LocalScript* inside StarterPlayer > StarterPlayerScripts and paste ALL of this in.
-- (Generated from src/ by tools/build.py - edit the src files, not this one.)
-- ============================================================

--[[
	Mochi Moon Café - ClientUI  (LocalScript in StarterPlayer > StarterPlayerScripts)

	Everything you see on your own screen:
		- Title screen: your logo, the bunny and the moon, a slow "film" of the lobby
		- Play Alone / With Friends cards
		- First-person hands (your own avatar's) that only appear during tasks
		- HUD, the dialogue box, day cards, endings, shop
		- Lobby menu: Rewards, Endings, Profile, Settings, Invite Friends
		- The plaza leaderboard, the lobby people's little movements, Mochi Catch
		- Lighting moods for every day

	The screen is built FIRST, then it connects to the server, so the title
	screen shows up even if something on the server is slow.

	EASY-TO-EDIT LISTS at the top of this file:
		MUSIC   - background music IDs
		SOUNDS  - sound effect IDs
	Your pictures (logo, buttons, posters...) are listed in Config.lua > ART.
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
	hum = "", -- Grandma Ume humming (a short, quiet, looping tune)
	bite = "", -- one bite of a snack
	sip = "", -- one sip of a drink
	paper = "", -- a note or fortune being unfolded
	toss = "", -- koi food leaving your fingers
	koiSplash = "", -- a koi gulping at the surface
	cameraClick = "", -- the ending polaroid's camera click
}
local SFX_VOLUME = 0.6

-- ART: your pictures now live in ONE list, Config.lua > ART (next to GameServer),
-- so every screen uses the same pictures. These are the sizes to draw them at:
local ART = {}
local ART_SIZES = {
	logo = "1200 x 600",
	startButton = "600 x 200",
	signBoard = "420 x 270",
	nameTab = "240 x 72",
	mouseIcon = "128 x 128",
	mochiPiece = "128 x 128",
	basketPiece = "256 x 128",
	arcadeBackdrop = "1024 x 768",
	dialogueBox = "600 x 200 (9-slice: keep 48 px corners)",
	endingCard = "1600 x 900",
	readPhoto = "600 x 600",
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local MarketplaceService = game:GetService("MarketplaceService")
local StarterGui = game:GetService("StarterGui")
local ContentProvider = game:GetService("ContentProvider")

-- The Roblox hotbar (your lobby snacks) hides while the dialogue box or the
-- waiting card is open, so it never sits on top of them.
local hotbarBlocks = {}
local setLobbyPetals = function(_n) end -- (the lobby petal counter, made with the menu)
local talkingSpeaker = nil -- the name of whoever's line is typing out right now (their head bobs)
local customHotbar = nil -- (the hand-made hotbar, made below) customHotbar(show)
local function blockHotbar(reason, on)
	hotbarBlocks[reason] = on and true or nil
	local show = next(hotbarBlocks) == nil
	if customHotbar then
		customHotbar(show)
		return
	end
	local ok = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, show)
	end)
	if not ok then
		warn("[MochiMoon] Could not " .. (show and "show" or "hide") .. " the hotbar")
	end
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

---------------------------------------------------------------------
-- Style: one font family (the rounded one from the grey objective pill)
---------------------------------------------------------------------

local NUNITO = Font.fromEnum(Enum.Font.Nunito).Family
local F_REG = Font.new(NUNITO, Enum.FontWeight.Regular)
local F_SEMI = Font.new(NUNITO, Enum.FontWeight.SemiBold)
-- Buttons, titles, name tabs, the HUD and the hotbar use the rounded FredokaOne font.
-- (Body text such as the dialogue lines stays in the easy-to-read Nunito above.)
local F_ROUND = Font.fromEnum(Enum.Font.FredokaOne)
local F_BOLD = F_ROUND
local F_HEAVY = F_ROUND

-- One style everywhere: soft cream paper, warm wood, muted pink, brown writing.
-- The palette (your colours):
local PAPER = Color3.fromHex("#FBF1E3") -- cream paper
local PAPER_LIGHT = Color3.fromHex("#FFFDF8") -- lighter cream paper
local BLUSH_PALE = Color3.fromHex("#FFE3E1") -- blush
local CANDY = Color3.fromHex("#FFB8C8") -- candy pink (selected slots, pink buttons)
local CANDY_DEEP = Color3.fromHex("#F58FAE") -- deeper candy pink
local DUSTY_ROSE = Color3.fromHex("#DDAFB0") -- dusty rose (quiet details)
local WOOD = Color3.fromHex("#B98A62") -- warm wood
local EDGE = Color3.fromHex("#7A4E34") -- the thick dark brown edge on every piece
local INK_BROWN = Color3.fromHex("#4E2F24") -- ink brown writing
local RING = Color3.fromRGB(255, 255, 255) -- the thin white ring inside the edge

local CREAM = PAPER_LIGHT -- backgrounds
local INK = INK_BROWN -- writing
local BLUSH = CANDY -- pink (filled buttons, highlights)
local PLUM = INK_BROWN -- (old name) writing on pink buttons
local PILL = PAPER -- the cream paper panel colour
local PILL_T = 0
local WOOD_EDGE = EDGE -- (old name) the edge colour
local SOFT_TEXT = Color3.fromRGB(150, 112, 96) -- quieter writing
local EDGE_THICK = 3.5 -- the dark brown edge
local RING_THICK = 1.5 -- the thin white ring just inside it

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

-- THE RECIPE for every piece of UI: thick dark brown edge, a thin white ring
-- just inside it, then the fill, with rounded corners.
-- (The white ring is a see-through frame inset inside the piece with its own thin stroke.)
local function recipe(frame, fill, radius)
	frame.BackgroundColor3 = fill or frame.BackgroundColor3
	frame.BorderSizePixel = 0
	local r = radius or 18
	local c = frame:FindFirstChildOfClass("UICorner") or make("UICorner", {}, frame)
	c.CornerRadius = (radius == "round") and UDim.new(1, 0) or UDim.new(0, r)
	local edge = frame:FindFirstChild("Edge")
	if not edge then
		edge = make("UIStroke", { Name = "Edge", ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, frame)
	end
	edge.Color = EDGE
	edge.Thickness = EDGE_THICK
	edge.Transparency = 0
	edge.Enabled = true
	local ring = frame:FindFirstChild("WhiteRing")
	if not ring then
		ring = make("Frame", { Name = "WhiteRing", BackgroundTransparency = 1, BorderSizePixel = 0, Active = false, Size = UDim2.new(1, -RING_THICK * 2, 1, -RING_THICK * 2), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = frame.ZIndex }, frame)
		make("UICorner", { CornerRadius = (radius == "round") and UDim.new(1, 0) or UDim.new(0, math.max(0, r - RING_THICK)) }, ring)
		make("UIStroke", { Color = RING, Thickness = RING_THICK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	end
	ring.Visible = true
	return frame
end
-- turn the recipe off (when your own picture is showing instead)
local function recipeOff(frame)
	local edge = frame:FindFirstChild("Edge")
	if edge then
		edge.Enabled = false
	end
	local ring = frame:FindFirstChild("WhiteRing")
	if ring then
		ring.Visible = false
	end
end

local function tween(inst, seconds, goal, style, direction)
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function text(parent, props)
	local l = make("TextLabel", { BackgroundTransparency = 1, FontFace = F_BOLD, TextScaled = true, TextColor3 = INK, Text = "", BorderSizePixel = 0 }, parent)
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
	recipe(f, f.BackgroundColor3, radius or 18) -- brown edge, white ring, cream fill
	return f
end

local function screen(name, order, enabled)
	return make("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, Enabled = enabled ~= false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
end

-- The little name tab that sits on the top-left corner of boxes and panels.
-- Soft pink, slightly crooked (the small "off" detail that shows up everywhere).
local TAB_PINK = CANDY
local TAB_INK = INK_BROWN
local registerArt -- (filled in below) registerArt(key, function(url) ... end)
-- Your pink name tab picture (ART.nameTab, 240 x 72) behind the name, stretched
-- like a 9-slice so long names fit. Without it: a pink rounded tab with the brown edge.
local function styleTab(tab)
	local art = make("ImageLabel", { Name = "NameTabArt", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(36, 24, 204, 48), SliceScale = 0.5, ZIndex = tab.ZIndex, Visible = false }, tab)
	recipe(tab, TAB_PINK, 12)
	registerArt("nameTab", function(url)
		art.Image = url or ""
		art.Visible = url ~= nil
		if url then
			tab.BackgroundTransparency = 1
			recipeOff(tab)
		else
			tab.BackgroundTransparency = 0
			recipe(tab, TAB_PINK, 12)
		end
	end)
end
local function makeTab(parent, label)
	local tab = box(parent, { Name = "NameTab", Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(26, -22), Rotation = -2, BackgroundColor3 = TAB_PINK, ZIndex = 4 })
	make("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }, tab)
	local label_ = text(tab, { Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 20, FontFace = F_ROUND, TextColor3 = TAB_INK, Text = label, ZIndex = 5 })
	styleTab(tab)
	return tab, label_
end

-- Picture slots. With an image ID (in Config.lua > ART) they show your picture;
-- without one they show a cream card with the slot's name and size on it.
local artSlots = {}
local ART_STATE = {} -- key -> "ok" or "failed" (after the picture is checked)
-- the picture's address, or nil if the slot is empty or the picture didn't load
local function artUrl(key)
	local id = ART[key] or ""
	if id == "" or ART_STATE[key] == "failed" then
		return nil
	end
	return "rbxassetid://" .. id
end
local function refreshArtSlot(slot)
	local id = (ART_STATE[slot.key] == "failed") and "" or (ART[slot.key] or "")
	if slot.refresh then
		slot.refresh(id)
		return
	end
	slot.gui.Image = (id ~= "") and ("rbxassetid://" .. id) or ""
	slot.gui.BackgroundTransparency = (id ~= "") and 1 or 0
	slot.placeholder.Visible = id == ""
	slot.outline.Enabled = id == ""
end
local function artSlot(parent, key, label, props, className)
	local gui = make(className or "ImageLabel", { Name = label, BackgroundColor3 = Color3.fromRGB(248, 238, 222), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit }, parent)
	if gui:IsA("ImageButton") then
		gui.AutoButtonColor = false
	end
	for k, v in pairs(props) do
		gui[k] = v
	end
	local z = gui.ZIndex
	local placeholder = box(gui, { Name = "Placeholder", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z })
	local outline = stroke(gui, Color3.fromRGB(176, 132, 100), 3, 0)
	text(placeholder, { Size = UDim2.new(0.86, 0, 0.3, 0), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = F_HEAVY, TextColor3 = Color3.fromRGB(110, 74, 58), Text = label, ZIndex = z + 1 })
	text(placeholder, { Size = UDim2.new(0.86, 0, 0.12, 0), Position = UDim2.fromScale(0.5, 0.66), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = F_SEMI, TextColor3 = Color3.fromRGB(196, 140, 150), Text = "ART." .. key .. " - " .. (ART_SIZES[key] or ""), ZIndex = z + 1 })
	local slot = { key = key, gui = gui, placeholder = placeholder, outline = outline }
	artSlots[key] = artSlots[key] or {}
	table.insert(artSlots[key], slot)
	refreshArtSlot(slot)
	return gui
end

-- registerArt(key, fn): fn(url) runs now and again whenever that picture changes or
-- fails to load. url is nil when there's no picture (then draw the plain fallback).
registerArt = function(key, fn)
	artSlots[key] = artSlots[key] or {}
	table.insert(artSlots[key], { key = key, refresh = function()
		fn(artUrl(key))
	end })
	local ok, err = pcall(fn, artUrl(key))
	if not ok then
		warn("[MochiMoon] FAILED: showing ART." .. key .. ": " .. tostring(err))
	end
end

-- Your pictures come from Config.lua (the server shares them in ReplicatedStorage > MochiArt)
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("MochiArt", 30)
	if not folder then
		return
	end
	local function refreshKey(key)
		for _, slot in ipairs(artSlots[key] or {}) do
			local ok, err = pcall(refreshArtSlot, slot)
			if not ok then
				warn("[MochiMoon] FAILED: showing ART." .. key .. ": " .. tostring(err))
			end
		end
	end
	-- check each picture really loads; if it doesn't, its slot falls back to a
	-- plain cream frame with a brown edge so the game still works
	local checking = {}
	local function checkArt(key, id)
		checking[key] = id
		task.spawn(function()
			local status
			local ok, err = pcall(function()
				ContentProvider:PreloadAsync({ "rbxassetid://" .. id }, function(_, s)
					status = s
				end)
			end)
			if checking[key] ~= id then
				return -- changed while loading
			end
			if ok and status ~= Enum.AssetFetchStatus.Failure and status ~= Enum.AssetFetchStatus.TimedOut then
				ART_STATE[key] = "ok"
				print("[MochiMoon] art loaded: ART." .. key)
			else
				ART_STATE[key] = "failed"
				warn("[MochiMoon] art failed to load: ART." .. key .. " (" .. tostring(ok and status or err) .. "). Using a plain cream frame instead. Check the number is the IMAGE id, not the Decal id.")
			end
			refreshKey(key)
		end)
	end
	local function update(key)
		ART[key] = folder:GetAttribute(key) or ""
		ART_STATE[key] = nil
		refreshKey(key)
		if ART[key] ~= "" then
			checkArt(key, ART[key])
		end
	end
	for key in pairs(folder:GetAttributes()) do
		update(key)
	end
	folder.AttributeChanged:Connect(update)
end)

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
-- Safety: each big part of the screen runs on its own. If one part breaks,
-- the Output window says which one, and everything else still works.
---------------------------------------------------------------------

local function runSection(name, fn)
	local ok, err = xpcall(fn, debug.traceback)
	if ok then
		print("[MochiMoon] screen part ready: " .. name)
	else
		warn("[MochiMoon] screen part FAILED: " .. name .. "\n" .. tostring(err))
	end
	return ok
end

---------------------------------------------------------------------
-- First-person hands
-- Copies of your own avatar's hands and lower arms, moved with smooth eased
-- keyframes. They only show up while you're doing something.
-- (Real Animation Editor animations can replace these later; see the README.)
---------------------------------------------------------------------

local Hands = {}
runSection("Hands", function()
	-- The hands are copies of YOUR avatar's lower arms and hands (same skin tone,
	-- same shirt). If your avatar is R6 or has no arm parts, simple blocky hands
	-- in your skin colour are used instead.
	local model = make("Model", { Name = "MochiHands" })
	local right, left -- { hand = part, arm = part, handLen, armLen }
	local rad = math.rad
	local function cf(x, y, z, rx, ry, rz)
		return CFrame.new(x, y, z) * CFrame.Angles(rad(rx or 0), rad(ry or 0), rad(rz or 0))
	end
	-- maps a Roblox arm part (fingers along -Y) into hand space (fingers along -Z, palm down)
	local ORIENT_R = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 1, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0))
	local ORIENT_L = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0))
	local HAND_WIDTH = 0.5 -- how wide a hand looks, in studs (smaller, like a real Roblox hand)
	local LOWER = CFrame.new(0, -0.22, 0.05) -- everything sits a little lower, coming up from the bottom of the screen

	local function quiet(p)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		p.LocalTransparencyModifier = 0
		p.Transparency = 0
	end

	local function clearModel()
		for _, child in ipairs(model:GetChildren()) do
			if not child:GetAttribute("Prop") then
				child:Destroy()
			end
		end
	end

	local function blockySide(skin, sleeve)
		local hand = make("Part", { Name = "Hand", Size = Vector3.new(HAND_WIDTH, HAND_WIDTH, 0.42), Color = skin, Material = Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, model)
		local arm = make("Part", { Name = "Arm", Size = Vector3.new(HAND_WIDTH + 0.04, HAND_WIDTH + 0.04, 0.9), Color = sleeve, Material = Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, model)
		quiet(hand)
		quiet(arm)
		return { hand = hand, arm = arm, handLen = 0.42, armLen = 0.9, orient = CFrame.new() }
	end

	local function cloneSide(character, side)
		local handSrc = character:FindFirstChild(side .. "Hand")
		local armSrc = character:FindFirstChild(side .. "LowerArm")
		if not (handSrc and armSrc and handSrc:IsA("BasePart") and armSrc:IsA("BasePart")) then
			return nil
		end
		local scale = HAND_WIDTH / math.max(handSrc.Size.X, handSrc.Size.Z, 0.1)
		local parts = {}
		for _, src in ipairs({ handSrc, armSrc }) do
			local ok, copy = pcall(function()
				return src:Clone()
			end)
			if not ok or not copy then
				return nil
			end
			for _, child in ipairs(copy:GetChildren()) do
				if not (child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance") or child:IsA("Decal")) then
					child:Destroy()
				end
			end
			copy.Size = copy.Size * scale
			quiet(copy)
			copy.Parent = model
			table.insert(parts, copy)
		end
		return { hand = parts[1], arm = parts[2], handLen = parts[1].Size.Y, armLen = parts[2].Size.Y, orient = (side == "Right") and ORIENT_R or ORIENT_L }
	end

	local function rebuild()
		clearModel()
		local character = player.Character
		local skin = Color3.fromRGB(234, 196, 170)
		local sleeve = skin
		if character then
			local colors = character:FindFirstChildOfClass("BodyColors")
			if colors then
				skin = colors.RightArmColor3
				sleeve = colors.TorsoColor3
			end
			sleeve = skin -- a plain Roblox arm in your skin tone (no sleeve texture)
		end
		-- a Humanoid inside the model is what makes the shirt texture show on the copied arms
		make("Humanoid", { RigType = Enum.HumanoidRigType.R15, DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None, HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff, RequiresNeck = false, BreakJointsOnDeath = false, EvaluateStateMachine = false }, model)
		right = character and cloneSide(character, "Right")
		left = character and cloneSide(character, "Left")
		if not right or not left then
			if right then
				right.hand:Destroy()
				right.arm:Destroy()
			end
			if left then
				left.hand:Destroy()
				left.arm:Destroy()
			end
			right = blockySide(skin, sleeve)
			left = blockySide(skin, sleeve)
		end
	end
	local needRebuild = true
	local function queueRebuild()
		needRebuild = true
	end
	player.CharacterAdded:Connect(queueRebuild)
	player.CharacterAppearanceLoaded:Connect(queueRebuild)

	-------------------------------------------------------------------
	-- Things you hold. Built "upright" (y = up); each has a grip that
	-- puts it in the right spot next to the holding hand.
	-------------------------------------------------------------------
	local CYL = CFrame.Angles(0, 0, rad(90)) -- Roblox cylinders lie along X; this stands them up
	local props = {}
	local function propPart(name, size, color, shape, material)
		local p = make("Part", { Name = name, Size = size, Color = color, Material = material or Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, model)
		if shape then
			p.Shape = shape
		end
		quiet(p)
		p.Transparency = 1
		p:SetAttribute("Prop", true)
		return p
	end
	local function cyl(name, height, diameter, color, material)
		return propPart(name, Vector3.new(height, diameter, diameter), color, Enum.PartType.Cylinder, material), CYL
	end
	local function ball(name, diameter, color)
		return propPart(name, Vector3.one * diameter, color, Enum.PartType.Ball)
	end
	local function addProp(name, hand, grip, pieces)
		props[name] = { hand = hand, grip = grip, pieces = pieces, visible = false }
	end
	local function piece(part, offset, extra)
		return { part = part, offset = function()
			return offset * (extra or CFrame.new())
		end }
	end

	-- Cup (right hand, palm facing in, the cup beside the palm)
	local cupFill = 1
	local cupLiquid = propPart("CupLiquid", Vector3.new(0.02, 0.4, 0.4), Color3.fromRGB(214, 170, 120), Enum.PartType.Cylinder)
	do
		local body, r1 = cyl("CupBody", 0.6, 0.48, CREAM)
		local sleeveBand, r2 = cyl("CupSleeve", 0.24, 0.5, Color3.fromRGB(200, 150, 110), Enum.Material.Cardboard)
		local lid, r3 = cyl("CupRim", 0.04, 0.52, Color3.fromRGB(240, 230, 222))
		local lidTop, r5 = cyl("CupLidTop", 0.07, 0.4, Color3.fromRGB(236, 226, 218))
		local sip, r6 = cyl("CupSip", 0.04, 0.1, Color3.fromRGB(150, 110, 90))
		addProp("cup", "R", CFrame.new(0, -0.58, -0.04) * CFrame.Angles(0, 0, rad(90)), {
			piece(body, CFrame.new(0, 0, 0), r1),
			piece(sleeveBand, CFrame.new(0, -0.02, 0), r2),
			piece(lid, CFrame.new(0, 0.3, 0), r3),
			piece(lidTop, CFrame.new(0, 0.35, 0), r5),
			piece(sip, CFrame.new(0.12, 0.4, 0), r6),
			{ part = cupLiquid, offset = function()
				return CFrame.new(0, -0.26 + 0.52 * cupFill, 0) * CYL
			end },
		})
	end

	-- Plate of mochi (right hand, palm up, the plate resting on it)
	do
		local plate, r1 = cyl("Plate", 0.05, 1.05, Color3.fromRGB(255, 252, 246))
		addProp("plate", "R", CFrame.new(0.05, -0.34, -0.25) * CFrame.Angles(0, 0, rad(180)), {
			piece(plate, CFrame.new(0, 0, 0), r1),
			piece(ball("MochiA", 0.34, Color3.fromRGB(255, 205, 220)), CFrame.new(0.15, 0.15, 0.05)),
			piece(ball("MochiB", 0.32, Color3.fromRGB(250, 245, 238)), CFrame.new(-0.17, 0.14, -0.08)),
			piece(ball("MochiC", 0.3, Color3.fromRGB(190, 225, 170)), CFrame.new(0.02, 0.13, -0.3)),
		})
	end

	-- Milk bottle (left hand, palm facing in)
	do
		local bottle, r1 = cyl("Bottle", 0.78, 0.36, Color3.fromRGB(255, 236, 240), Enum.Material.Glass)
		local label, r2 = cyl("BottleLabel", 0.26, 0.37, Color3.fromRGB(240, 150, 175))
		local neck, r3 = cyl("BottleNeck", 0.16, 0.22, Color3.fromRGB(255, 236, 240), Enum.Material.Glass)
		local cap, r4 = cyl("BottleCap", 0.07, 0.25, Color3.new(1, 1, 1))
		addProp("bottle", "L", CFrame.new(0, -0.5, -0.04) * CFrame.Angles(0, 0, rad(-90)), {
			piece(bottle, CFrame.new(0, 0, 0), r1),
			piece(label, CFrame.new(0, -0.05, 0), r2),
			piece(neck, CFrame.new(0, 0.47, 0), r3),
			piece(cap, CFrame.new(0, 0.58, 0), r4),
		})
	end

	-- Whisk (right) and mixing bowl (left, palm up)
	do
		local handle, r1 = cyl("WhiskHandle", 0.6, 0.1, Color3.fromRGB(190, 140, 95), Enum.Material.Wood)
		addProp("whisk", "R", CFrame.new(0, -0.38, -0.04) * CFrame.Angles(0, 0, rad(90)), {
			piece(handle, CFrame.new(0, 0, 0), r1),
			piece(propPart("WhiskHead", Vector3.new(0.22, 0.42, 0.22), Color3.fromRGB(215, 215, 222), Enum.PartType.Ball, Enum.Material.Metal), CFrame.new(0, -0.45, 0)),
		})
		local bowl, r2 = cyl("Bowl", 0.36, 1.1, Color3.fromRGB(235, 225, 215))
		local dough, r3 = cyl("Dough", 0.05, 0.9, Color3.fromRGB(255, 244, 236))
		addProp("bowl", "L", CFrame.new(0, -0.5, -0.2) * CFrame.Angles(0, 0, rad(180)), {
			piece(bowl, CFrame.new(0, 0, 0), r2),
			piece(dough, CFrame.new(0, 0.16, 0), r3),
		})
	end

	-- Cleaning cloth (right hand, palm down, cloth under it)
	addProp("cloth", "R", CFrame.new(0, -0.34, -0.05), {
		piece(propPart("Cloth", Vector3.new(0.75, 0.05, 0.7), Color3.fromRGB(170, 205, 230), nil, Enum.Material.Fabric), CFrame.Angles(0, rad(12), 0)),
	})

	-- Baking tray (both palms up; it follows the right hand)
	do
		local trayPieces = { piece(propPart("Tray", Vector3.new(2.2, 0.06, 1.1), Color3.fromRGB(150, 150, 158), nil, Enum.Material.Metal), CFrame.new()) }
		for i, spot in ipairs({ { -0.7, -0.25 }, { -0.2, 0.2 }, { 0.3, -0.2 }, { 0.75, 0.22 }, { -0.55, 0.25 } }) do
			table.insert(trayPieces, piece(ball("Bun" .. i, 0.3, Color3.fromRGB(255, 236, 222)), CFrame.new(spot[1], 0.12, spot[2])))
		end
		addProp("tray", "R", CFrame.new(0.9, -0.34, -0.2) * CFrame.Angles(0, 0, rad(180)), trayPieces)
	end

	-- Key (for Stage 3: pinched beside the palm, pointing forward)
	do
		local bow, r1 = cyl("KeyBow", 0.06, 0.26, Color3.fromRGB(215, 180, 90), Enum.Material.Metal)
		addProp("key", "R", CFrame.new(0, -0.38, -0.2) * CFrame.Angles(0, 0, rad(90)), {
			piece(bow, CFrame.new(0, 0, 0.05) * CFrame.Angles(rad(90), 0, 0), r1),
			piece(propPart("KeyShaft", Vector3.new(0.05, 0.05, 0.4), Color3.fromRGB(215, 180, 90), nil, Enum.Material.Metal), CFrame.new(0, 0, -0.25)),
			piece(propPart("KeyTooth", Vector3.new(0.05, 0.1, 0.08), Color3.fromRGB(215, 180, 90), nil, Enum.Material.Metal), CFrame.new(0, -0.06, -0.38)),
		})
	end

	-- Note (for Stage 3: a folded-open paper held up to read)
	addProp("note", "R", CFrame.new(0, -0.62, -0.05) * CFrame.Angles(0, 0, rad(90)), {
		piece(propPart("Note", Vector3.new(0.85, 1.05, 0.02), Color3.fromRGB(252, 247, 236), nil, Enum.Material.SmoothPlastic), CFrame.new(0, 0.12, 0) * CFrame.Angles(0, rad(-8), rad(-3))),
	})

	-------------------------------------------------------------------
	-- Poses: where your wrists are, in camera space (x right, y up, -z forward).
	-- Kept low and well away from the camera so nothing covers the screen.
	-------------------------------------------------------------------
	local REST_R = cf(1.35, -2.7, -1.9, 40, 0, -20) -- tucked away below the screen
	local REST_L = cf(-1.35, -2.7, -1.9, 40, 0, 20)
	local HOLD = {
		cup = cf(0.95, -1.38, -2.45, 8, -10, -90),
		plate = cf(0.85, -1.5, -2.55, -4, -10, 180),
		key = cf(0.8, -1.25, -2.35, 10, -12, -90),
		note = cf(0.55, -1.05, -2.3, 0, -8, -90),
	}
	local HOLD_FOR = { cup = "cup", plate = "plate", key = "key", note = "note" }

	local function circleKeys(list, from, to, step, center, radius, hand)
		local t, i = from, 0
		while t < to do
			local a = i * 1.2
			local key = { t = t }
			key[hand] = center * CFrame.new(math.cos(a) * radius, 0, math.sin(a) * radius * 0.6)
			table.insert(list, key)
			t += step
			i += 1
		end
	end

	-- Each action: duration, which props show (from, until), keyframes.
	-- A keyframe without R or L keeps that hand where it was.
	local ACTIONS = {}

	ACTIONS.brew = { -- cup under the machine, press the button, it fills, bring it back
		duration = 2.3, holds = "cup", props = { cup = { 0 } }, fill = { 0.8, 1.75 }, sound = "brew",
		keys = {
			{ t = 0.4, R = cf(0.25, -1.25, -2.75, -4, 0, -90), L = cf(-0.95, -0.55, -2.9, 15, 10, 0) },
			{ t = 0.62, L = cf(-0.85, -0.4, -3.3, 22, 8, 0) },
			{ t = 0.8, L = cf(-0.95, -0.55, -2.9, 15, 10, 0) },
			{ t = 1.15, L = REST_L },
			{ t = 1.45, R = cf(0.26, -1.22, -2.75, -4, 0, -92) },
			{ t = 1.75, R = cf(0.25, -1.25, -2.75, -4, 0, -89) },
			{ t = 2.3, R = HOLD.cup },
		},
	}

	ACTIONS.pour = { -- cup in the right hand, the milk bottle tips over it
		duration = 1.9, holds = "cup", props = { cup = { 0 }, bottle = { 0, 1.85 } }, fill = { 0.75, 1.35 }, sound = "pour",
		keys = {
			{ t = 0.35, R = cf(0.45, -1.45, -2.6, 0, -6, -90), L = cf(-0.55, -0.7, -2.6, 0, 0, 90) },
			{ t = 0.75, L = cf(-0.12, -0.5, -2.6, 0, 0, 30) },
			{ t = 1.35, L = cf(-0.1, -0.55, -2.58, 0, 0, 24) },
			{ t = 1.6, L = cf(-0.6, -0.8, -2.55, 0, 0, 90) },
			{ t = 1.9, R = HOLD.cup, L = REST_L },
		},
	}

	ACTIONS.grab = { -- reach out over the counter, pick up the plate, bring it back
		duration = 1, holds = "plate", props = { plate = { 0.45 } }, sound = "grab",
		keys = {
			{ t = 0.4, R = cf(0.45, -1.55, -3.3, -18, 0, 180) },
			{ t = 0.52, R = cf(0.45, -1.5, -3.2, -12, 0, 180) },
			{ t = 1, R = HOLD.plate },
		},
	}

	ACTIONS.serve = { -- set it down and let go (the reach starts from what you're holding)
		duration = 0.8, props = {}, releases = 0.45, sound = "serve",
		keys = {
			{ t = 0.38 },
			{ t = 0.5 },
			{ t = 0.8, R = REST_R },
		},
	}

	do -- mix: bowl in the left hand, whisk circling in the right
		local keys = { { t = 0.35, L = cf(-0.2, -1.6, -2.6, 0, 0, 180), R = cf(0.12, -0.85, -2.65, 0, 0, -90) } }
		circleKeys(keys, 0.5, 1.75, 0.14, cf(0.08, -0.9, -2.65, 0, 0, -90), 0.12, "R")
		table.insert(keys, { t = 2.1, R = REST_R, L = REST_L })
		ACTIONS.mix = { duration = 2.1, props = { whisk = { 0, 2.05 }, bowl = { 0, 2.05 } }, sound = "mix", keys = keys }
	end

	ACTIONS.bake = { -- carry the tray into the oven, pull the hands back
		duration = 2.6, props = { tray = { 0, 1.55 } }, sound = "bake",
		keys = {
			{ t = 0.45, R = cf(0.9, -1.55, -2.6, -5, 0, 180), L = cf(-0.9, -1.55, -2.6, -5, 0, 180) },
			{ t = 1.3, R = cf(0.9, -1.3, -4.4, -10, 0, 180), L = cf(-0.9, -1.3, -4.4, -10, 0, 180) },
			{ t = 2.05, R = cf(0.95, -1.65, -2.7, 5, 0, 180), L = cf(-0.95, -1.65, -2.7, 5, 0, 180) },
			{ t = 2.6, R = REST_R, L = REST_L },
		},
	}

	do -- clean: wipe in circles, other hand flat on the counter
		local keys = { { t = 0.4, R = cf(0.35, -1.6, -3.1, -38, 0, 0), L = cf(-0.9, -1.72, -2.9, -30, 15, 0) } }
		circleKeys(keys, 0.55, 2.0, 0.16, cf(0.32, -1.62, -3.1, -38, 0, 0), 0.26, "R")
		table.insert(keys, { t = 2.4, R = REST_R, L = REST_L })
		ACTIONS.clean = { duration = 2.4, props = { cloth = { 0, 2.3 } }, sound = "clean", keys = keys }
	end

	ACTIONS.drawer = { -- (Stage 3) reach for a drawer handle and slide it open
		duration = 1.5, props = {}, sound = "grab",
		keys = {
			{ t = 0.4, R = cf(0.35, -1.5, -3.2, -10, 0, -90) },
			{ t = 0.55, R = cf(0.35, -1.5, -3.15, -10, 0, -90) },
			{ t = 1.05, R = cf(0.4, -1.55, -2.5, -6, 0, -90) },
			{ t = 1.5, R = REST_R },
		},
	}

	ACTIONS.pickup = { -- (Stage 3) reach down, pick up a key, look at it
		duration = 1.3, holds = "key", props = { key = { 0.55 } }, sound = "grab",
		keys = {
			{ t = 0.45, R = cf(0.4, -1.85, -2.9, -40, 0, -90) },
			{ t = 0.6, R = cf(0.4, -1.8, -2.85, -35, 0, -90) },
			{ t = 1.3, R = HOLD.key },
		},
	}

	ACTIONS.readNote = { -- (Stage 3) pick up a note and hold it up to read
		duration = 1.2, holds = "note", props = { note = { 0.45 } }, sound = "grab",
		keys = {
			{ t = 0.4, R = cf(0.45, -1.8, -2.9, -40, 0, -90) },
			{ t = 0.55, R = cf(0.45, -1.75, -2.85, -30, 0, -90) },
			{ t = 1.2, R = HOLD.note },
		},
	}

	-------------------------------------------------------------------
	-- Playback
	-------------------------------------------------------------------
	local pose = { R = REST_R, L = REST_L }
	local holding = nil
	local current = nil
	local wantHold = false
	local holdGrace = 0 -- keep a fresh item while the server catches up
	local visible = false
	Hands.bobEnabled = true

	local function setProp(name, on)
		local p = props[name]
		if not p or p.visible == on then
			return
		end
		p.visible = on
		for _, item in ipairs(p.pieces) do
			item.part.Transparency = on and 0 or 1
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
		if needRebuild then
			needRebuild = false
			rebuild()
		end
		local serving = actionName == "serve"
		-- start from wherever the hands are right now, so nothing snaps
		local keys = { { t = 0, R = pose.R, L = pose.L } }
		local last = keys[1]
		for index, k in ipairs(action.keys) do
			local key = { t = k.t, R = k.R or last.R, L = k.L or last.L }
			if serving and index == 1 then
				key.R = HOLD[holding or "cup"] * CFrame.new(-0.15, -0.3, -1.1)
			elseif serving and index == 2 then
				key.R = HOLD[holding or "cup"] * CFrame.new(-0.15, -0.35, -1.15)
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
		else
			cupFill = 1
		end
		current = { action = action, serving = serving, keys = keys, start = os.clock() }
		sfx(action.sound)
	end

	function Hands.setHolding(on)
		wantHold = on
	end

	-- For testing: show a held item straight away (or nil to put everything away)
	function Hands.hold(name)
		if needRebuild then
			needRebuild = false
			rebuild()
		end
		current = nil
		hideAllProps(name)
		holding = name and HOLD_FOR[name] or nil
		if holding then
			cupFill = 1
			setProp(holding, true)
			wantHold = true
		else
			wantHold = false
		end
	end

	Hands.actions = { "brew", "pour", "grab", "serve", "mix", "bake", "clean", "drawer", "pickup", "readNote" }
	Hands.REST_R, Hands.REST_L = REST_R, REST_L
	Hands.cf = cf
	Hands.model = model
	function Hands.prepare()
		if needRebuild then
			needRebuild = false
			rebuild()
		end
		current = nil
		hideAllProps(nil)
		holding = nil
		wantHold = false
	end

	local function sample(keys, t)
		for i = 2, #keys do
			local a, b = keys[i - 1], keys[i]
			if t <= b.t then
				local alpha = ease((t - a.t) / math.max(b.t - a.t, 0.001))
				return { R = a.R:Lerp(b.R, alpha), L = a.L:Lerp(b.L, alpha) }
			end
		end
		local k = keys[#keys]
		return { R = k.R, L = k.L }
	end

	-- little "alive" movements: look sway, walking bob, breathing
	local sway = CFrame.new()
	local lastLook = camera.CFrame.LookVector
	local bobTime, clock = 0, 0

	local function placeSide(side, wrist)
		if not side then
			return
		end
		side.hand.CFrame = wrist * CFrame.new(0, 0, -side.handLen / 2) * side.orient
		side.arm.CFrame = wrist * CFrame.new(0, 0, side.armLen / 2) * side.orient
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
			local target = holding and { R = HOLD[holding], L = REST_L } or { R = REST_R, L = REST_L }
			local k = 1 - math.exp(-dt * 7)
			pose = { R = pose.R:Lerp(target.R, k), L = pose.L:Lerp(target.L, k) }
		end

		-- hidden completely while tucked away (you only see your hands during tasks)
		local tucked = (pose.R.Position - REST_R.Position).Magnitude < 0.05 and (pose.L.Position - REST_L.Position).Magnitude < 0.05
		local shouldShow = current ~= nil or not tucked or Hands.custom ~= nil
		if shouldShow ~= visible then
			visible = shouldShow
			model.Parent = visible and camera or nil
		end
		if not visible then
			lastLook = camCF.LookVector
			return
		end

		-- the hands lag a tiny bit behind when you look around
		local delta = camCF:VectorToObjectSpace(lastLook)
		lastLook = camCF.LookVector
		local targetSway = CFrame.new(math.clamp(delta.X * 1.2, -0.12, 0.12), math.clamp(delta.Y * 1.2, -0.12, 0.12), 0) * CFrame.Angles(0, math.clamp(delta.X * 0.5, -0.08, 0.08), 0)
		sway = sway:Lerp(targetSway, 1 - math.exp(-dt * 10))

		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.1
		if moving then
			bobTime += dt * 8.5
		end
		local walk = (moving and Hands.bobEnabled) and 1 or 0
		local bob = CFrame.new(math.sin(bobTime) * 0.03 * walk, -math.abs(math.cos(bobTime)) * 0.035 * walk + math.sin(clock * 1.6) * 0.008, 0)

		local base = camCF * sway * bob * LOWER
		local rootR = base * pose.R
		local rootL = base * pose.L
		if Hands.custom then
			-- reading, koi food and eating drive the wrists themselves (in camera space)
			local okCustom, cR, cL = pcall(Hands.custom, dt, base)
			if okCustom and cR then
				rootR, rootL = base * cR, base * (cL or REST_L)
			end
		end
		placeSide(right, rootR)
		placeSide(left, rootL)
		for _, p in pairs(props) do
			if p.visible then
				local side = (p.hand == "L") and left or right
				local wrist = (p.hand == "L") and rootL or rootR
				local handCenter = wrist * CFrame.new(0, 0, -(side and side.handLen or 0.4) / 2)
				local propCF = handCenter * p.grip
				for _, item in ipairs(p.pieces) do
					item.part.CFrame = propCF * item.offset()
				end
			end
		end
	end)
end)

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
	local p = pill(popupHolder, { Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = creepy and Color3.fromRGB(244, 230, 226) or PILL, BackgroundTransparency = 1, LayoutOrder = popupCount })
	make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, p)
	local scale = make("UIScale", { Scale = 0.85 }, p)
	local label = text(p, { Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 19, TextColor3 = creepy and Color3.fromRGB(150, 84, 92) or INK, Text = fillName(message), TextTransparency = 1 })
	tween(p, 0.35, { BackgroundTransparency = PILL_T })
	tween(label, 0.35, { TextTransparency = 0 })
	tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(creepy and 4 or 3, function()
		tween(p, 0.6, { BackgroundTransparency = 1 })
		tween(label, 0.6, { TextTransparency = 1 }).Completed:Wait()
		p:Destroy()
	end)
end

-- (shared with the rest of the screen)
local hudGui, soft, groupSize, onHUD
---------------------------------------------------------------------
-- Hands, part 2: reading papers, feeding the koi, eating and drinking.
-- These drive the wrists through Hands.custom (camera space).
---------------------------------------------------------------------
runSection("Hands: reading, koi food, eating", function()
	local cf = Hands.cf
	local rad = math.rad
	local holder = make("Model", { Name = "MochiHeldThings" })
	local function quietPart(props, shape)
		local p = make("Part", props, holder)
		if shape then
			p.Shape = shape
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		return p
	end
	local function clearHolder()
		holder:ClearAllChildren()
		holder.Parent = nil
	end
	local function lerpTo(a, b, t)
		return a:Lerp(b, ease(t))
	end
	local HAND_FONT = Font.fromEnum(Enum.Font.IndieFlower) -- built-in handwriting
	local INK = Color3.fromRGB(78, 54, 44)

	-------------------------------------------------------------------
	-- Reading: pick it up from the table, bring it close, hold, lower
	-------------------------------------------------------------------
	-- (sizes in studs; the paper is held far enough away that it fills about half
	-- the screen's height, whatever the camera's field of view)
	local PAPER = {
		note = { size = Vector2.new(0.92, 1.15), color = Color3.fromRGB(252, 247, 236) },
		fortune = { size = Vector2.new(0.75, 1.15), color = Color3.fromRGB(250, 242, 226) },
		photo = { size = Vector2.new(0.95, 1.15), color = Color3.fromRGB(252, 252, 248) },
		flyer = { size = Vector2.new(0.95, 1.25), color = Color3.fromRGB(250, 248, 240) },
	}
	local SCREEN_SHARE_H, SCREEN_SHARE_W = 0.5, 0.42 -- how much of the screen the paper may cover
	local TABLE_X = cf(0.4, -1.95, -2.4, -75, 0, 8)
	-- held straight in front of your eyes, centred on the screen
	-- (+0.22 cancels the hands' "sit a little lower" offset)
	local function readX(w, h)
		local okView, fovDeg, vp = pcall(function()
			return camera.FieldOfView, camera.ViewportSize
		end)
		if not okView or type(fovDeg) ~= "number" or typeof(vp) ~= "Vector2" then
			fovDeg, vp = 70, Vector2.new(16, 9)
		end
		local fov = math.rad(fovDeg)
		local viewH = 2 * math.tan(fov / 2)
		local viewW = viewH * (vp.X / math.max(vp.Y, 1))
		local d = math.max(h / (SCREEN_SHARE_H * viewH), w / (SCREEN_SHARE_W * viewW), 1.2)
		return CFrame.new(0, 0.22, -d)
	end
	local READ_X = cf(0, 0.22, -1.75, 0, 0, 0)
	local DOWN_X = cf(0.35, -2.5, -2.0, -60, 0, 0)
	local reading = nil

	local function buildPaper(info)
		local look = PAPER[info.kind or "note"] or PAPER.note
		local w, h = look.size.X, look.size.Y
		local paper = quietPart({ Name = "Paper", Size = Vector3.new(w, h, 0.02), Color = look.color, Material = Enum.Material.SmoothPlastic })
		local gui = make("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 260, LightInfluence = 0.2 }, paper)
		local title = info.title or ""
		if info.kind == "photo" then
			artSlot(gui, info.art or "readPhoto", "Photo", { Size = UDim2.fromScale(0.86, 0.7), Position = UDim2.fromScale(0.07, 0.06) })
			text(gui, { Size = UDim2.fromScale(0.86, 0.18), Position = UDim2.fromScale(0.07, 0.79), FontFace = HAND_FONT, TextColor3 = INK, Text = fillName(info.body or ""), TextWrapped = true })
		else
			local top = 0.05
			if title ~= "" then
				text(gui, { Size = UDim2.fromScale(0.86, 0.12), Position = UDim2.fromScale(0.07, top), FontFace = F_HEAVY, TextColor3 = (title == "MISSING") and Color3.fromRGB(150, 62, 70) or INK, Text = title })
				top = 0.2
			end
			-- the words shrink to fit the paper (TextScaled + wrapped), so every word shows
			local body = text(gui, { Size = UDim2.fromScale(0.86, 0.9 - top), Position = UDim2.fromScale(0.07, top), FontFace = HAND_FONT, TextColor3 = INK, Text = fillName(info.body or ""), TextWrapped = true, TextScaled = true, TextYAlignment = Enum.TextYAlignment.Top })
			make("UITextSizeConstraint", { MaxTextSize = 40, MinTextSize = 8 }, body)
		end
		return paper, w, h
	end

	-- the hands hold the paper by its bottom corners from BEHIND and below,
	-- so the fingers never cover a word
	local function gripFor(w, h, sideSign)
		return CFrame.new(sideSign * (w / 2 - 0.02), -h / 2 - 0.08, -0.06) * CFrame.Angles(rad(72), 0, rad(-sideSign * 12))
	end

	local function readStep(dt)
		local r = reading
		local t = os.clock() - r.start
		READ_X = readX(r.w, r.h)
		local X
		if r.phase == "up" then
			X = (t < 0.45) and TABLE_X or lerpTo(TABLE_X, READ_X, (t - 0.45) / 0.65)
			if t >= 1.1 then
				r.phase, r.start = "hold", os.clock()
			end
		elseif r.phase == "hold" then
			X = READ_X * CFrame.new(0, math.sin(os.clock() * 1.4) * 0.008, 0)
			if r.auto and t > r.auto then
				Hands.endRead()
			end
		else
			X = lerpTo(READ_X, DOWN_X, t / 0.7)
			if t >= 0.75 then
				reading = nil
				Hands.custom = nil
				clearHolder()
				Hands.readDone:Fire()
				return nil
			end
		end
		r.paper.CFrame = r.base * X
		-- fortune slips come up folded and open on the way to your face
		-- (the bottom edge stays in your fingers, the top unfolds upward)
		if r.fold then
			local open = 1
			if r.phase == "up" then
				open = math.clamp((t - 0.55) / 0.5, 0, 1)
				open = open * open * (3 - 2 * open)
			end
			local hNow = r.h * (0.3 + 0.7 * open)
			r.paper.Size = Vector3.new(r.w, hNow, 0.02 + (1 - open) * 0.04)
			r.paper.CFrame = r.base * X * CFrame.new(0, -(r.h - hNow) / 2, 0)
		end
		local R = X * r.gripR
		if r.phase == "up" and t < 0.45 then
			R = lerpTo(Hands.REST_R, TABLE_X * r.gripR, t / 0.45)
		end
		local wantL = r.phase == "hold" or (r.phase == "up" and t > 0.75) or (r.phase == "down" and t < 0.35)
		r.L = r.L:Lerp(wantL and X * r.gripL or Hands.REST_L, 1 - math.exp(-dt * 12))
		return R, r.L
	end

	-- info = { kind = "note" | "fortune" | "photo" | "flyer", title, body, auto = seconds }
	function Hands.read(info)
		Hands.prepare()
		clearHolder()
		local paper, w, h = buildPaper(info)
		-- held up until you click, tap or press a key (auto = seconds, only for the test panel)
		reading = { phase = "up", start = os.clock(), paper = paper, w = w, h = h, fold = info.kind == "fortune", gripR = gripFor(w, h, 1), gripL = gripFor(w, h, -1), L = Hands.REST_L, auto = info.auto, base = camera.CFrame }
		holder.Parent = camera
		sfx("paper")
		Hands.custom = function(dt, base)
			reading.base = base
			return readStep(dt)
		end
		print("[MochiMoon] Reading a " .. (info.kind or "note") .. ": " .. string.sub(info.title or info.body or "", 1, 30))
	end

	function Hands.endRead()
		if reading and reading.phase ~= "down" then
			reading.phase, reading.start = "down", os.clock()
		end
	end
	Hands.readDone = Instance.new("BindableEvent")
	function Hands.isReading()
		return reading ~= nil
	end
	-- click, tap or any key lowers the paper (once it is fully up)
	UserInputService.InputBegan:Connect(function(input)
		if reading and reading.phase == "hold" and os.clock() - reading.start > 0.3 then
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1 then
				print("[MochiMoon] Reading: put the paper down")
				Hands.endRead()
			end
		end
	end)

	-------------------------------------------------------------------
	-- Koi food: dip into the bowl, pinch, lift, toss
	-------------------------------------------------------------------
	local FEED_KEYS = {
		{ t = 0, R = Hands.REST_R },
		{ t = 0.4, R = cf(0.55, -1.7, -2.2, -55, 0, -10) },
		{ t = 0.65, R = cf(0.5, -1.62, -2.15, -45, 0, -10) },
		{ t = 1.0, R = cf(0.35, -0.95, -2.4, 10, 0, -10) },
		{ t = 1.2, R = cf(0.22, -0.8, -3.0, -28, 0, -10) },
		{ t = 1.85, R = Hands.REST_R },
	}
	local function sampleR(keys, t)
		for i = 2, #keys do
			local a, b = keys[i - 1], keys[i]
			if t <= b.t then
				return lerpTo(a.R, b.R, (t - a.t) / math.max(b.t - a.t, 0.001))
			end
		end
		return keys[#keys].R
	end

	function Hands.feed()
		Hands.prepare()
		clearHolder()
		local pinch = {}
		for i = 1, 4 do
			table.insert(pinch, quietPart({ Name = "Pellet", Size = Vector3.one * 0.08, Color = Color3.fromRGB(168, 112, 70), Material = Enum.Material.SmoothPlastic, Transparency = 1 }, Enum.PartType.Ball))
		end
		holder.Parent = camera
		local start = os.clock()
		local flying = nil
		Hands.custom = function(_, base)
			local t = os.clock() - start
			local R = sampleR(FEED_KEYS, t)
			local tip = base * R * CFrame.new(0, -0.05, -0.55)
			if t >= 0.6 and t < 1.2 then
				for i, p in ipairs(pinch) do
					p.Transparency = 0
					p.CFrame = tip * CFrame.new((i % 2) * 0.06 - 0.03, 0, -(i * 0.03))
				end
			elseif t >= 1.2 then
				if not flying then
					flying = { from = tip.Position, vel = camera.CFrame.LookVector * 16 + Vector3.new(0, 6, 0), at = os.clock() }
					sfx("toss")
				end
				local ft = os.clock() - flying.at
				for i, p in ipairs(pinch) do
					p.CFrame = CFrame.new(flying.from + flying.vel * ft * (0.9 + i * 0.05) + Vector3.new(0, -16 * ft * ft, 0))
					p.Transparency = math.clamp((ft - 0.5) * 3, 0, 1)
				end
			end
			if t >= 1.85 then
				Hands.custom = nil
				clearHolder()
				return nil
			end
			return R, nil
		end
		print("[MochiMoon] Hands: tossing koi food")
	end

	-------------------------------------------------------------------
	-- Eating and drinking: lift the real snack, bite (it gets smaller),
	-- chew (the camera bobs), crumbs fall, "nom". Drinks tilt and the level drops.
	-------------------------------------------------------------------
	local bitesTaken = {} -- item name -> bites taken so far (resets when it is gone)
	local chewUntil = 0
	RunService:BindToRenderStep("MochiChew", Enum.RenderPriority.Camera.Value + 1, function()
		local left = chewUntil - os.clock()
		if left > 0 then
			camera.CFrame = camera.CFrame * CFrame.new(0, math.abs(math.sin(left * 18)) * 0.035, 0) * CFrame.Angles(rad(math.sin(left * 18) * 0.6), 0, 0)
		end
	end)

	local function copySnack(tool, scale)
		local handle = tool:FindFirstChild("Handle")
		if not handle then
			return nil
		end
		local pieces = {}
		for _, src in ipairs(tool:GetDescendants()) do
			if src:IsA("BasePart") then
				local copy = quietPart({ Name = src.Name, Size = src.Size * scale, Color = src.Color, Material = src.Material, Transparency = src.Transparency })
				if src:IsA("Part") then
					copy.Shape = src.Shape
				end
				table.insert(pieces, { part = copy, offset = handle.CFrame:ToObjectSpace(src.CFrame), size = src.Size * scale })
				src.LocalTransparencyModifier = 1
			end
		end
		return pieces, handle
	end

	-- info = { item, drink, left (bites left after this one), total }
	function Hands.eat(info)
		local character = player.Character
		local tool = info.source or (character and character:FindFirstChild(info.item))
		if not tool then
			return
		end
		Hands.prepare()
		clearHolder()
		local SCALE = 0.6 -- real size in your hand
		local pieces, handle = copySnack(tool, SCALE)
		if not pieces then
			return
		end
		holder.Parent = camera
		local taken = bitesTaken[info.item] or 0
		local long = handle.Size.Z > handle.Size.Y * 1.4
		local orient = long and CFrame.Angles(0, rad(80), rad(8)) or CFrame.new()
		local tilt = info.drink and CFrame.Angles(rad(55), 0, 0) or CFrame.new()
		local HOLD_X = CFrame.new(0.55, -0.9, -2.3) * orient
		local MOUTH_X = CFrame.new(0.06, -0.38, -1.2) * tilt * orient
		local START_X = CFrame.new(0.8, -2.5, -2.0) * orient
		local grip = CFrame.new(0.2, -0.25, 0.22) * CFrame.Angles(0, 0, rad(-90))
		local function sizeFor(bites)
			return info.drink and 1 or math.max(0.25, 1 - bites * 0.28)
		end
		-- the drink level (a cream-white band inside the glass that goes down)
		local level
		if info.drink then
			level = quietPart({ Name = "DrinkLevel", Size = Vector3.new(handle.Size.X * SCALE * 0.9, handle.Size.Y * SCALE * 0.8, handle.Size.Z * SCALE * 0.9), Color = Color3.fromRGB(200, 236, 250), Material = Enum.Material.Glass, Transparency = 0.2 }, nil)
		end
		local crumbs = quietPart({ Name = "Crumbs", Size = Vector3.one * 0.1, Transparency = 1 })
		local emitter = make("ParticleEmitter", { Color = ColorSequence.new(handle.Color), Size = NumberSequence.new(0.05, 0.02), Lifetime = NumberRange.new(0.5, 0.8), Rate = 0, Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -12, 0), LightEmission = 0 }, crumbs)
		local start = os.clock()
		local bitten = false
		Hands.custom = function(_, base)
			local t = os.clock() - start
			local X
			if t < 0.35 then
				X = lerpTo(START_X, HOLD_X, t / 0.35)
			elseif t < 0.7 then
				X = lerpTo(HOLD_X, MOUTH_X, (t - 0.35) / 0.35)
			elseif t < 0.95 then
				X = MOUTH_X
				if not bitten then
					bitten = true
					taken += 1
					bitesTaken[info.item] = taken
					if info.drink then
						sfx("sip")
						showPopup(info.left <= 0 and "*gulp* ...all gone. So fizzy." or "*sip* Cold and fizzy.", "whisper")
					else
						sfx("bite")
						emitter:Emit(10)
						showPopup("*nom*", "whisper")
						chewUntil = os.clock() + 0.9
					end
				end
			elseif t < 1.3 then
				X = lerpTo(MOUTH_X, HOLD_X, (t - 0.95) / 0.35)
			elseif t < 1.75 then
				X = lerpTo(HOLD_X, START_X, (t - 1.3) / 0.45)
			else
				Hands.custom = nil
				clearHolder()
				if info.left <= 0 then
					bitesTaken[info.item] = nil
				end
				return nil
			end
			local k = sizeFor(bitten and taken or taken)
			local snackCF = base * X
			for _, piece in ipairs(pieces) do
				piece.part.Size = piece.size * k
				piece.part.CFrame = snackCF * CFrame.new(piece.offset.Position * SCALE * k) * piece.offset.Rotation
			end
			if level then
				local full = 1 - (taken / math.max(info.total, 1))
				level.Size = Vector3.new(level.Size.X, math.max(0.02, handle.Size.Y * SCALE * 0.8 * full), level.Size.Z)
				level.Transparency = full <= 0.01 and 1 or 0.2
				level.CFrame = snackCF * CFrame.new(0, -handle.Size.Y * SCALE * 0.4 + level.Size.Y / 2, 0)
			end
			crumbs.CFrame = base * CFrame.new(0.05, -0.55, -1.1)
			return X * grip, nil
		end
		print("[MochiMoon] Hands: " .. (info.drink and "sip of " or "bite of ") .. info.item .. " (" .. info.left .. " left)")
	end
end)


---------------------------------------------------------------------
-- Talking heads: while someone's line types out, their head bobs a little,
-- and if People.lua > FACES has a "talk" face for them, it swaps back and forth.
-- Also: no blue selection box around buttons or hotbar slots.
---------------------------------------------------------------------
runSection("Talking heads", function()
	local CollectionService = game:GetService("CollectionService")
	local GuiService = game:GetService("GuiService")
	-- an empty selection image = no blue box when a button or slot is selected
	local noSelect = make("Frame", { Name = "NoSelectionBox", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local playerGui = player:WaitForChild("PlayerGui")
	playerGui.SelectionImageObject = noSelect
	pcall(function()
		GuiService.AutoSelectGuiEnabled = false
	end)
	local talking = {} -- model -> { neck, c0, face }
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		local name = talkingSpeaker
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		for _, model in ipairs(CollectionService:GetTagged("MochiNPC")) do
			local isTalking = name ~= nil and model:GetAttribute("SpeakerName") == name
			local head = model:FindFirstChild("Head")
			if isTalking and head and root and (head.Position - root.Position).Magnitude > 80 then
				isTalking = false
			end
			local state = talking[model]
			if isTalking and head then
				if not state then
					local neck = head:FindFirstChild("Neck")
					local okC0, c0 = pcall(function()
						return neck and neck:IsA("Motor6D") and neck.C0
					end)
					state = { neck = okC0 and c0 and neck or nil, c0 = okC0 and c0 or nil, face = head:FindFirstChildOfClass("Decal") }
					talking[model] = state
				end
				if state.neck and state.neck:IsA("Motor6D") then
					pcall(function()
						state.neck.C0 = state.c0 * CFrame.Angles(math.rad(math.sin(clock * 9) * 4), math.rad(math.sin(clock * 2.3) * 3), 0)
					end)
				end
				local talkFace = model:GetAttribute("TalkTexture")
				if state.face and talkFace then
					state.face.Texture = (math.floor(clock * 7) % 2 == 0) and talkFace or (model:GetAttribute("FaceTexture") or state.face.Texture)
				end
			elseif state then
				if state.neck and state.c0 and state.neck:IsA("Motor6D") then
					pcall(function()
						state.neck.C0 = state.c0
					end)
				end
				if state.face and model:GetAttribute("FaceTexture") then
					state.face.Texture = model:GetAttribute("FaceTexture")
				end
				talking[model] = nil
			end
		end
	end)
	print("[MochiMoon] Talking heads ready (no selection box on buttons)")
end)

runSection("HUD", function()
	---------------------------------------------------------------------
	-- In-game HUD (grey pills)
	---------------------------------------------------------------------

	hudGui = screen("MochiHUD", 2, false)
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

	-- Order tickets: one small paper slip per waiting customer, down the left side.
	-- The slip for the drink in your hands gets a "ready" stamp.
	local TICKET_PAPER = Color3.fromRGB(250, 242, 228)
	local TICKET_INK = Color3.fromRGB(110, 74, 58)
	local TICKET_PINK = Color3.fromRGB(214, 160, 168)
	local ticketHolder = box(hudGui, { Name = "OrderTickets", Size = UDim2.fromOffset(210, 300), Position = UDim2.fromOffset(18, 112), BackgroundTransparency = 1 })
	autoScale(ticketHolder)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, ticketHolder)
	local tickets = {}
	local function makeTicket(index)
		local slip = box(ticketHolder, { Name = "Ticket" .. index, Size = UDim2.fromOffset(196, 58), BackgroundColor3 = TICKET_PAPER, LayoutOrder = index, Rotation = (index % 2 == 0) and 1 or -1 })
		corner(slip, 6)
		stroke(slip, Color3.fromRGB(205, 178, 150), 1.5, 0)
		box(slip, { Size = UDim2.new(0, 6, 1, -12), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = TICKET_PINK })
		local forWho = text(slip, { Size = UDim2.new(1, -30, 0, 16), Position = UDim2.fromOffset(22, 6), TextScaled = false, TextSize = 14, FontFace = F_SEMI, TextColor3 = TICKET_PINK, TextXAlignment = Enum.TextXAlignment.Left })
		local what = text(slip, { Size = UDim2.new(1, -30, 0, 24), Position = UDim2.fromOffset(22, 24), TextScaled = false, TextSize = 20, FontFace = F_HEAVY, TextColor3 = TICKET_INK, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		local ready = text(slip, { Size = UDim2.fromOffset(56, 20), Position = UDim2.new(1, -8, 0, 6), AnchorPoint = Vector2.new(1, 0), TextScaled = false, TextSize = 13, FontFace = F_HEAVY, TextColor3 = Color3.fromRGB(120, 150, 110), Text = "ready", Visible = false })
		return { slip = slip, forWho = forWho, what = what, ready = ready }
	end
	local lastTicketCount = 0
	local function showTickets(orders, holding)
		orders = orders or {}
		for i, order in ipairs(orders) do
			local t = tickets[i] or makeTicket(i)
			tickets[i] = t
			t.slip.Visible = true
			t.forWho.Text = "for " .. tostring(order.name or "a customer")
			t.what.Text = tostring(order.label)
			t.ready.Visible = holding ~= nil and holding == order.label
		end
		for i = #orders + 1, #tickets do
			tickets[i].slip.Visible = false
		end
		if #orders ~= lastTicketCount then
			print("[MochiMoon] Order tickets on screen: " .. #orders)
			lastTicketCount = #orders
		end
	end

	local timerPill = pill(hudGui, { Size = UDim2.fromOffset(120, 44), Position = UDim2.new(1, -18, 0, 58), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = PILL, Visible = false })
	autoScale(timerPill)
	local timerLabel = text(timerPill, { Size = UDim2.new(1, -24, 1, -14), Position = UDim2.fromOffset(12, 7), FontFace = F_HEAVY, TextColor3 = Color3.fromRGB(176, 84, 92) })

	soft = function(str)
		return '<font color="#A07C6C" weight="semibold">' .. str .. "</font>"
	end

	groupSize = 1
	local lastObjective = ""
	onHUD = function(state)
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
		showTickets(state.orders, state.holding)
		Hands.setHolding(state.holding ~= nil)
		if state.timer then
			timerPill.Visible = true
			timerLabel.Text = string.format("%d:%02d", state.timer // 60, state.timer % 60)
		else
			timerPill.Visible = false
		end
	end

end)

-- (shared with the rest of the screen)
local waitGui, onLobbyStatus, hidePetal
runSection("Waiting room UI", function()
	---------------------------------------------------------------------
	-- Lobby: waiting at a café table (same box + name tab as the dialogue)
	---------------------------------------------------------------------

	waitGui = screen("MochiWaiting", 3, false)
	local waitHolder = box(waitGui, { Size = UDim2.fromOffset(400, 96), Position = UDim2.new(0.5, 0, 1, -36), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 })
	autoScale(waitHolder)
	local waitCard = box(waitHolder, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(250, 242, 228), BackgroundTransparency = 0.03 })
	corner(waitCard, 18)
	stroke(waitCard, Color3.fromRGB(196, 160, 128), 2, 0)
	local _, waitTitle = makeTab(waitHolder, "Table for Two")
	local waitInfo = text(waitCard, { Size = UDim2.new(1, -48, 0, 22), Position = UDim2.fromOffset(24, 28), TextScaled = false, TextSize = 18, FontFace = F_SEMI, TextColor3 = TAB_INK, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local waitBarBack = box(waitCard, { Size = UDim2.new(1, -48, 0, 5), Position = UDim2.fromOffset(24, 66), BackgroundColor3 = Color3.fromRGB(226, 210, 192) })
	corner(waitBarBack)
	local waitBar = box(waitBarBack, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(214, 150, 160) })
	corner(waitBar)
	local NUMBER_WORDS = { "One", "Two", "Three", "Four", "Five" }

	onLobbyStatus = function(status)
		if not status then
			if waitGui.Enabled then
				print("[MochiMoon] Waiting card hidden")
			end
			waitGui.Enabled = false
			blockHotbar("waiting", false)
			return
		end
		if not waitGui.Enabled then
			print("[MochiMoon] Waiting card shown: Table for " .. tostring(status.capacity))
		end
		waitGui.Enabled = true
		blockHotbar("waiting", true)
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
	hidePetal = function(petal)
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

end)

-- (shared with the rest of the screen)
local card, fade, showCard, loading, showLoading, hideLoading
runSection("Fades + loading screen", function()
	---------------------------------------------------------------------
	-- Fades, day cards, endings, loading
	---------------------------------------------------------------------

	local fadeGui = screen("MochiFade", 10)
	local fadeFrame = box(fadeGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 6, 12), BackgroundTransparency = 1, ZIndex = 1 })

	card = box(fadeGui, { Size = UDim2.fromOffset(720, 200), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
	autoScale(card)
	local cardKicker = text(card, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 0), TextColor3 = BLUSH, TextTransparency = 1, ZIndex = 3 })
	local cardTitle = text(card, { Size = UDim2.new(1, 0, 0, 84), Position = UDim2.fromOffset(0, 30), FontFace = F_HEAVY, TextColor3 = CREAM, TextTransparency = 1, ZIndex = 3 })
	local cardLine = box(card, { Size = UDim2.fromOffset(0, 2), Position = UDim2.new(0.5, 0, 0, 128), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = BLUSH, BackgroundTransparency = 0.3, ZIndex = 3 })
	corner(cardLine)
	local cardSub = text(card, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 142), FontFace = F_SEMI, TextColor3 = Color3.fromRGB(226, 206, 192), TextTransparency = 1, ZIndex = 3 })
	local cardScale = make("UIScale", {}, cardTitle)

	fade = function(direction)
		tween(fadeFrame, 1.4, { BackgroundTransparency = direction == "out" and 0 or 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end

	local cardToken = 0
	showCard = function(kicker, title, subtitle, seconds, scary)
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
	loading = box(fadeGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(246, 234, 216), Visible = false, ZIndex = 20 })
	local loadingInner = box(loading, { Size = UDim2.fromOffset(560, 140), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 21 })
	autoScale(loadingInner)
	local loadingText = text(loadingInner, { Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 10), FontFace = F_HEAVY, Text = "Opening the café", ZIndex = 21 })
	local tipPill = pill(loadingInner, { Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, 0, 0, 70), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 21, BackgroundTransparency = 0.5 })
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, tipPill)
	local loadingTip = text(tipPill, { Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 17, FontFace = F_SEMI, TextColor3 = SOFT_TEXT, ZIndex = 22 })

	showLoading = function()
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
	hideLoading = function()
		loading.Visible = false
	end

end)

-- (shared with the rest of the screen)
local theme, textSpeed, arrow, setTextSpeed, openDialogue, handleEffect, remotes, queue, queueDialogue, showEndingCard
runSection("Dialogue box", function()
	---------------------------------------------------------------------
	-- Dialogue box (visual-novel style)
	-- A wide, rounded, slightly see-through box at the bottom with a little
	-- name tab on its top-left corner. It grows and shrinks to fit the text.
	-- The same box is used for people talking, notes, thoughts and the endings.
	---------------------------------------------------------------------

	local TextService = game:GetService("TextService")

	local THEMES = {
		-- cream paper, warm wood edge, soft brown writing
		cute = { bg = Color3.fromRGB(250, 242, 228), bgT = 0.03, text = Color3.fromRGB(96, 66, 52), narration = Color3.fromRGB(146, 116, 102), accent = Color3.fromRGB(196, 160, 128), arrow = Color3.fromRGB(214, 150, 160), button = Color3.fromRGB(250, 242, 228), buttonText = Color3.fromRGB(96, 66, 52), art = Color3.new(1, 1, 1), dark = false },
		-- after dark (Milo, the escape, the endings): the SAME cream box, a touch dimmer,
		-- so there are no dark plum boxes left anywhere
		dark = { bg = Color3.fromRGB(242, 230, 214), bgT = 0.03, text = Color3.fromRGB(88, 60, 48), narration = Color3.fromRGB(140, 110, 96), accent = Color3.fromRGB(176, 136, 104), arrow = Color3.fromRGB(196, 132, 142), button = Color3.fromRGB(242, 230, 214), buttonText = Color3.fromRGB(88, 60, 48), art = Color3.fromRGB(236, 226, 214), dark = false },
	}
	theme = THEMES.cute

	local SPEAKERS = {
		Theo = { name = "Theo", color = Color3.fromRGB(236, 140, 165) },
		Hooded = { name = "Hooded Stranger", color = Color3.fromRGB(150, 150, 170) },
		Milo = { name = "Milo", color = Color3.fromRGB(130, 165, 235) },
		You = { name = "You", color = Color3.fromRGB(185, 160, 235) },
		Note = { name = "Note", color = Color3.fromRGB(215, 180, 130) },
		Phone = { name = "Phone", color = Color3.fromRGB(120, 200, 170) },
	}
	local NAME_COLORS = { Color3.fromRGB(255, 190, 150), Color3.fromRGB(170, 215, 160), Color3.fromRGB(255, 205, 120), Color3.fromRGB(160, 205, 235), Color3.fromRGB(240, 170, 210), Color3.fromRGB(200, 185, 240) }
	local function speakerInfo(name)
		if not name then
			return nil
		end
		if SPEAKERS[name] then
			return SPEAKERS[name]
		end
		-- anyone else (lobby people, the ending card) gets a steady colour from their name
		local sum = 0
		for i = 1, #name do
			sum += string.byte(name, i)
		end
		return { name = name, color = NAME_COLORS[sum % #NAME_COLORS + 1] }
	end

	local BOX_WIDTH = 860
	local TEXT_SIZE = 23
	local PAD_X, PAD_TOP, PAD_BOTTOM = 34, 30, 30
	local MIN_HEIGHT, MAX_HEIGHT = 104, 300
	local TEXT_SPEED = { slow = 1.7, normal = 1, fast = 0.45 }
	textSpeed = 1

	local dialogueGui = screen("MochiDialogue", 40, false)
	-- tapping anywhere moves the story on (so it's easy on phones)
	local clickCatcher = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 1 }, dialogueGui)
	local dialogHolder = box(dialogueGui, { Size = UDim2.fromOffset(BOX_WIDTH, MIN_HEIGHT), Position = UDim2.new(0.5, 0, 1, -30), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, ZIndex = 2 })
	autoScale(dialogHolder)
	local dialogBox = box(dialogHolder, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = THEMES.cute.bg, ZIndex = 2 })
	-- without your picture: the plain cream box with the brown edge and white ring
	recipe(dialogBox, THEMES.cute.bg, 18)
	-- ART.dialogueBox: your own box picture. It stretches like a 9-slice:
	-- the 48 px corners stay sharp, the middle stretches to fit the text.
	local boxArt = make("ImageLabel", { Name = "DialogueBoxArt", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(48, 48, 552, 152), Visible = false, ZIndex = 2 }, dialogBox)
	local boxArtOn = false
	local function boxBackgroundT()
		return boxArtOn and 1 or theme.bgT
	end
	artSlots.dialogueBox = artSlots.dialogueBox or {}
	table.insert(artSlots.dialogueBox, { key = "dialogueBox", refresh = function(id)
		boxArtOn = id ~= ""
		boxArt.Image = boxArtOn and ("rbxassetid://" .. id) or ""
		boxArt.Visible = boxArtOn
		if boxArtOn then
			recipeOff(dialogBox)
		else
			recipe(dialogBox, theme.bg, 18)
		end
		dialogBox.BackgroundTransparency = boxBackgroundT()
		if boxArtOn then
			print("[MochiMoon] Dialogue box uses your picture (ART.dialogueBox)")
		end
	end })
	-- (show the picture now if it already arrived before the box was built)
	pcall(artSlots.dialogueBox[#artSlots.dialogueBox].refresh, artUrl("dialogueBox") and ART.dialogueBox or "")

	-- the name tab: its own little pill sitting on the top-left corner, slightly crooked
	-- (your pink tab picture, ART.nameTab, with the name as real text on top)
	local nameTab = box(dialogHolder, { Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(28, -20), Rotation = -2, BackgroundColor3 = TAB_PINK, ZIndex = 4 })
	make("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }, nameTab)
	local nameText = text(nameTab, { Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 20, FontFace = F_ROUND, TextColor3 = TAB_INK, ZIndex = 5 })
	styleTab(nameTab)

	local bodyText = text(dialogBox, { Size = UDim2.new(1, -PAD_X * 2, 1, -(PAD_TOP + PAD_BOTTOM)), Position = UDim2.fromOffset(PAD_X, PAD_TOP), TextScaled = false, TextSize = TEXT_SIZE, FontFace = F_SEMI, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.15, ZIndex = 3 })

	-- the little bouncing arrow (two short bars making a "v"), instead of "tap to continue"
	arrow = box(dialogBox, { Size = UDim2.fromOffset(22, 14), Position = UDim2.new(1, -26, 1, -16), AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 4 })
	local arrowBars = {}
	for _, side in ipairs({ -1, 1 }) do
		local bar = box(arrow, { Size = UDim2.fromOffset(13, 3), Position = UDim2.new(0.5, side * 4.5, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = side * -38, BackgroundColor3 = THEMES.cute.arrow, ZIndex = 4 })
		corner(bar)
		table.insert(arrowBars, bar)
	end
	RunService.RenderStepped:Connect(function()
		if arrow.Visible then
			local t = os.clock()
			arrow.Position = UDim2.new(1, -26, 1, -16 + math.abs(math.sin(t * 4)) * -5)
		end
	end)

	local choiceFrame = box(dialogueGui, { Size = UDim2.fromOffset(540, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(0.5, 0, 1, -200), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 10 })
	autoScale(choiceFrame)
	make("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, choiceFrame)

	applyTheme = function(name)
		theme = THEMES[name] or THEMES.cute
		dialogBox.BackgroundColor3 = theme.bg
		dialogBox.BackgroundTransparency = boxBackgroundT()
		bodyText.TextColor3 = theme.text
		boxArt.ImageColor3 = theme.art
		for _, bar in ipairs(arrowBars) do
			bar.BackgroundColor3 = theme.arrow
		end
	end
	applyTheme("cute")

	setTextSpeed = function(name)
		textSpeed = TEXT_SPEED[name] or 1
	end

	-- how tall the box needs to be for this text
	local function heightFor(str)
		local width = BOX_WIDTH - PAD_X * 2
		local height
		local ok = pcall(function()
			local params = Instance.new("GetTextBoundsParams")
			params.Text = str
			params.Font = bodyText.FontFace
			params.Size = TEXT_SIZE
			params.Width = width
			height = TextService:GetTextBoundsAsync(params).Y
		end)
		if not ok or not height then
			height = TextService:GetTextSize(str, TEXT_SIZE, Enum.Font.Nunito, Vector2.new(width, 2000)).Y
		end
		height = height * 1.15 -- line spacing
		return math.clamp(math.ceil(height) + PAD_TOP + PAD_BOTTOM, MIN_HEIGHT, MAX_HEIGHT)
	end

	openDialogue = function(on)
		if on == dialogueGui.Enabled then
			return
		end
		needMouse("dialogue", on)
		blockHotbar("dialogue", on)
		if on then
			dialogueGui.Enabled = true
			dialogHolder.Position = UDim2.new(0.5, 0, 1, 20)
			dialogBox.BackgroundTransparency = 1
			tween(dialogHolder, 0.45, { Position = UDim2.new(0.5, 0, 1, -30) }, Enum.EasingStyle.Quint)
			tween(dialogBox, 0.45, { BackgroundTransparency = boxBackgroundT() }, Enum.EasingStyle.Quint)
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
			skipTyping = true -- one tap finishes the line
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


	local function typeText(str)
		bodyText.MaxVisibleGraphemes = 0
		bodyText.Text = str
		local goal = heightFor(str)
		tween(dialogHolder, 0.25, { Size = UDim2.fromOffset(BOX_WIDTH, goal) }, Enum.EasingStyle.Quint)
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
			task.wait(((ch == "." or ch == "?" or ch == "!") and 0.14 or (ch == "," and 0.07 or 0.024)) * textSpeed)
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
			local b = make("TextButton", { Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = theme.button, BackgroundTransparency = 1, AutoButtonColor = false, FontFace = F_BOLD, TextSize = 19, TextColor3 = theme.buttonText, TextTransparency = 1, Text = fillName(choiceText), LayoutOrder = i, ZIndex = 11 }, choiceFrame)
			corner(b, 14)
			local line = stroke(b, theme.accent, 2, 0.4)
			make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, b)
			local s = make("UIScale", { Scale = 0.92 }, b)
			task.delay(i * 0.08, function()
				tween(b, 0.35, { BackgroundTransparency = theme.bgT, TextTransparency = 0 })
				tween(s, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
			b.MouseEnter:Connect(function()
				sfx("hover", 0.5)
				tween(line, 0.2, { Transparency = 0.2 })
				tween(s, 0.2, { Scale = 1.03 })
			end)
			b.MouseLeave:Connect(function()
				tween(line, 0.2, { Transparency = 0.4 })
				tween(s, 0.2, { Scale = 1 })
			end)
			b.Activated:Connect(function()
				sfx("click")
				picked:Fire(i)
			end)
		end
		choiceFrame.Visible = true
		arrow.Visible = false
		local index = picked.Event:Wait()
		choiceFrame.Visible = false
		picked:Destroy()
		return index
	end

	local function showLine(line)
		local speaker = speakerInfo(line.speaker)
		nameTab.Visible = speaker ~= nil
		if speaker then
			nameText.Text = speaker.name
			-- each person's tab is a soft wash of their colour; the writing stays brown
			if theme.dark then
				nameTab.BackgroundColor3 = Color3.fromRGB(52, 36, 42)
				nameText.TextColor3 = speaker.color
			else
				nameTab.BackgroundColor3 = speaker.color:Lerp(CREAM, 0.5)
				nameText.TextColor3 = TAB_INK
			end
		end
		-- narration (nobody talking) is a little softer
		bodyText.FontFace = speaker and F_SEMI or F_REG
		bodyText.TextColor3 = speaker and theme.text or theme.narration
		if line.effect then
			handleEffect(line.effect)
		end
		if line.read and Hands.read and Hands.readDone then
			-- Reading: the dialogue box and the E prompts hide, the paper comes up
			-- in your hands and stays until you click or press a key.
			if not line.speaker and line.text and line.text ~= "" then
				-- (a narration line, like "You open the slip", is shown first)
				arrow.Visible = false
				typeText(fillName(line.text))
				arrow.Visible = true
				advance.Event:Wait()
				arrow.Visible = false
			end
			dialogueGui.Enabled = false
			local promptService = game:GetService("ProximityPromptService")
			local promptsWere = true
			pcall(function()
				promptsWere = promptService.Enabled
				promptService.Enabled = false
			end)
			Hands.read(line.read)
			Hands.readDone.Event:Wait()
			pcall(function()
				promptService.Enabled = promptsWere
			end)
			dialogueGui.Enabled = true
			return nil
		end
		arrow.Visible = false
		talkingSpeaker = line.speaker and speaker and speaker.name or nil
		typeText(fillName(line.text or ""))
		talkingSpeaker = nil
		if line.choices then
			return askChoice(line.choices)
		end
		arrow.Visible = true
		advance.Event:Wait()
		arrow.Visible = false
		return nil
	end

	queue = {}
	local running = false
	local function runQueue()
		if running then
			return
		end
		running = true
		while #queue > 0 do
			local item = table.remove(queue, 1)
			print("[MochiMoon] Dialogue box opened (" .. #item.lines .. " line(s))")
			openDialogue(true)
			local pick
			for _, line in ipairs(item.lines) do
				pick = showLine(line) or pick
			end
			if #queue == 0 then
				openDialogue(false)
			end
			if Hands.endRead then
				Hands.endRead() -- lower the paper and put it away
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

	queueDialogue = function(id, lines)
		table.insert(queue, { id = id, lines = lines })
		task.spawn(runQueue)
	end

	---------------------------------------------------------------------
	-- Ending card: a full-screen cream card that fades in after the last scene.
	-- Big picture (ART.endingCard), "Ending 1 of 4", the ending's name,
	-- one line of text, and a Continue button.
	---------------------------------------------------------------------

	local endingGui = screen("MochiEnding", 45, false)
	local endingGroup = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(250, 242, 228), BorderSizePixel = 0, GroupTransparency = 1 }, endingGui)
	local endingInner = box(endingGroup, { Size = UDim2.fromOffset(900, 700), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 })
	local endingScale = autoScale(endingInner)
	-- the picture: a wood-framed 16:9 slot
	local endingFrame = box(endingInner, { Size = UDim2.fromOffset(640, 360), Position = UDim2.fromOffset(450, 30), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(196, 160, 128) })
	corner(endingFrame, 14)
	local endingPicture = artSlot(endingFrame, "endingCard", "Ending picture", { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), ScaleType = Enum.ScaleType.Crop, ZIndex = 2 })
	corner(endingPicture, 10)
	local endingNumber = text(endingInner, { Size = UDim2.fromOffset(640, 26), Position = UDim2.fromOffset(450, 414), AnchorPoint = Vector2.new(0.5, 0), TextScaled = false, TextSize = 20, FontFace = F_BOLD, TextColor3 = Color3.fromRGB(214, 150, 160) })
	local endingTitle = text(endingInner, { Size = UDim2.fromOffset(760, 64), Position = UDim2.fromOffset(450, 444), AnchorPoint = Vector2.new(0.5, 0), TextScaled = false, TextSize = 52, FontFace = F_HEAVY, TextColor3 = Color3.fromRGB(96, 66, 52) })
	local endingLine = text(endingInner, { Size = UDim2.fromOffset(700, 60), Position = UDim2.fromOffset(450, 516), AnchorPoint = Vector2.new(0.5, 0), TextScaled = false, TextSize = 22, TextWrapped = true, FontFace = F_SEMI, TextColor3 = Color3.fromRGB(146, 116, 102) })
	local endingButton = make("TextButton", { Size = UDim2.fromOffset(200, 50), Position = UDim2.fromOffset(450, 610), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(234, 196, 200), AutoButtonColor = false, FontFace = F_HEAVY, TextSize = 20, TextColor3 = Color3.fromRGB(96, 66, 52), Text = "Continue" }, endingInner)
	corner(endingButton, 14)
	local endingButtonScale = make("UIScale", {}, endingButton)
	endingButton.MouseEnter:Connect(function()
		tween(endingButtonScale, 0.2, { Scale = 1.05 })
	end)
	endingButton.MouseLeave:Connect(function()
		tween(endingButtonScale, 0.2, { Scale = 1 })
	end)

	local endingId = nil
	local endingOpen = false
	local function closeEnding()
		if not endingOpen then
			return
		end
		endingOpen = false
		sfx("click")
		needMouse("ending", false)
		blockHotbar("ending", false)
		if endingId and remotes then
			remotes.DialogueDone:FireServer(endingId, true)
		end
		print("[MochiMoon] Ending card closed")
		tween(endingGroup, 1.2, { GroupTransparency = 1 }, Enum.EasingStyle.Sine)
		task.delay(1.25, function()
			if not endingOpen then
				endingGui.Enabled = false
			end
		end)
	end
	endingButton.Activated:Connect(closeEnding)

	showEndingCard = function(card)
		endingId = card.id
		endingNumber.Text = (card.kind or "Ending") .. "  -  Ending " .. tostring(card.number or 1) .. " of " .. tostring(card.total or 4)
		endingTitle.Text = card.title or ""
		endingLine.Text = fillName(card.line or "")
		endingGroup.GroupTransparency = 1
		endingGui.Enabled = true
		endingOpen = true
		needMouse("ending", true)
		blockHotbar("ending", true)
		endingButton.Visible = false
		print("[MochiMoon] Ending card shown: " .. tostring(card.title))
		endingScale.Scale = currentScale() * 0.97
		tween(endingGroup, 1.8, { GroupTransparency = 0 }, Enum.EasingStyle.Sine)
		tween(endingScale, 2.4, { Scale = currentScale() }, Enum.EasingStyle.Sine)
		-- the button shows up after a moment so nobody skips it by accident
		task.delay(2.2, function()
			if endingOpen then
				endingButton.Visible = true
			end
		end)
	end

end)

---------------------------------------------------------------------
-- Shop + premium panels
---------------------------------------------------------------------

local shopGui = screen("MochiShop", 35, false)
local shopDim = box(shopGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55 })
local shopHolder = box(shopGui, { Size = UDim2.fromOffset(560, 470), Position = UDim2.fromScale(0.5, 0.53), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 })
local shopScale = autoScale(shopHolder)
local shopPanel = pill(shopHolder, { Size = UDim2.fromScale(1, 1) }, 18)
local _, shopTitle = makeTab(shopHolder, "Sakura Goods")
local shopSubtitle = text(shopPanel, { Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(28, 30), TextScaled = false, TextSize = 17, FontFace = F_SEMI, TextColor3 = SOFT_TEXT, TextXAlignment = Enum.TextXAlignment.Left })
local shopList = make("ScrollingFrame", { Size = UDim2.new(1, -36, 1, -136), Position = UDim2.fromOffset(18, 62), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = BLUSH, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, shopPanel)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, shopList)

local function pillButton(parent, label, size, position, filled)
	local b = make("TextButton", { Size = size, Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = filled and BLUSH or PILL, BackgroundTransparency = 0, AutoButtonColor = false, FontFace = F_ROUND, TextSize = 18, TextColor3 = INK_BROWN, Text = label }, parent)
	recipe(b, filled and CANDY or PAPER_LIGHT, "round")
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

-- The round pink close button with a brown X, on the top-right corner of a panel
local function closeX(panel, onClick)
	local b = make("TextButton", { Name = "CloseX", Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -8, 0, 8), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CANDY, AutoButtonColor = false, FontFace = F_ROUND, TextSize = 22, TextColor3 = INK_BROWN, Text = "X", ZIndex = (panel.ZIndex or 1) + 5 }, panel)
	recipe(b, CANDY, "round")
	local sc = make("UIScale", {}, b)
	b.MouseEnter:Connect(function()
		sfx("hover", 0.5)
		tween(sc, 0.15, { Scale = 1.08 })
	end)
	b.MouseLeave:Connect(function()
		tween(sc, 0.15, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		tween(sc, 0.1, { Scale = 0.92 })
	end)
	b.Activated:Connect(function()
		sfx("click")
		onClick()
	end)
	return b
end

local shopClose = pillButton(shopPanel, "Close", UDim2.fromOffset(140, 40), UDim2.new(0.5, 0, 1, -38), true)
local function closeShop()
	shopGui.Enabled = false
	needMouse("shop", false)
end
shopClose.Activated:Connect(closeShop)
pcall(closeX, shopPanel, function()
	closeShop()
end)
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
	setLobbyPetals(petalsNow)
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

-- (shared with the rest of the screen)
local panels, rewardsDot, openRewards, wantedProfile, openEndings, openProfile, settings, applySettings, openDonate, setLobbyMenu, leaderboard, drawLeaderboard, startArcade
runSection("Menus, leaderboard, NPC life, Mochi Catch", function()
	---------------------------------------------------------------------
	-- Panels: Rewards, Endings, Profile, Settings, Lantern Fund, Mochi Catch.
	-- Every panel looks the same: the rounded see-through box with a name tab.
	---------------------------------------------------------------------

	panels = {}
	local function makePanel(key, title, width, height, noList)
		local gui = screen("MochiPanel_" .. key, 36, false)
		local dim = box(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6 })
		local holder = box(gui, { Size = UDim2.fromOffset(width, height), Position = UDim2.fromScale(0.5, 0.53), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 })
		local scale = autoScale(holder)
		local panel = pill(holder, { Size = UDim2.fromScale(1, 1) }, 18)
		local _, tabText = makeTab(holder, title)
		local subtitle = text(panel, { Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(28, 30), TextScaled = false, TextSize = 17, FontFace = F_SEMI, TextColor3 = SOFT_TEXT, TextXAlignment = Enum.TextXAlignment.Left })
		local p = { gui = gui, panel = panel, subtitle = subtitle, tabText = tabText }
		if not noList then
			p.body = make("ScrollingFrame", { Size = UDim2.new(1, -36, 1, -136), Position = UDim2.fromOffset(18, 62), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = BLUSH, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, panel)
			make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, p.body)
			make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, p.body)
		end
		local closeButton = pillButton(panel, "Close", UDim2.fromOffset(140, 40), UDim2.new(0.5, 0, 1, -36), true)
		pcall(closeX, panel, function()
			p.close()
		end)
		function p.close()
			if not gui.Enabled then
				return
			end
			gui.Enabled = false
			needMouse("panel_" .. key, false)
			if p.onClose then
				p.onClose()
			end
		end
		function p.open()
			for _, other in pairs(panels) do
				if other ~= p then
					other.close()
				end
			end
			if gui.Enabled then
				return
			end
			closeShop()
			gui.Enabled = true
			needMouse("panel_" .. key, true)
			scale.Scale = currentScale() * 0.92
			tween(scale, 0.4, { Scale = currentScale() }, Enum.EasingStyle.Back)
		end
		function p.clear()
			for _, child in ipairs(p.body:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		closeButton.Activated:Connect(p.close)
		dim.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				p.close()
			end
		end)
		panels[key] = p
		return p
	end

	local function rowFrame(p, order, height)
		local row = box(p.body, { Size = UDim2.new(1, -8, 0, height), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, LayoutOrder = order })
		corner(row, 18)
		return row
	end

	-- A row with a title, a small line under it and a button on the right
	local function actionRow(p, order, title, detail, buttonText, state, onClick)
		local row = rowFrame(p, order, 70)
		text(row, { Size = UDim2.new(1, -190, 0, 24), Position = UDim2.fromOffset(18, 11), FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Left, Text = title })
		text(row, { Size = UDim2.new(1, -190, 0, 20), Position = UDim2.fromOffset(18, 38), TextScaled = false, TextSize = 15, FontFace = F_SEMI, TextColor3 = SOFT_TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = detail or "" })
		if buttonText then
			local b = pillButton(row, buttonText, UDim2.fromOffset(136, 40), UDim2.new(1, -82, 0.5, 0), state == "go")
			if state == "go" and onClick then
				b.Activated:Connect(onClick)
			else
				b.TextTransparency = 0.45
			end
		end
		return row
	end

	-- A row with a label on the left and a value on the right
	local function statRow(p, order, label, value)
		local row = rowFrame(p, order, 48)
		text(row, { Size = UDim2.new(0.6, -18, 0, 22), Position = UDim2.new(0, 18, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), FontFace = F_SEMI, TextColor3 = SOFT_TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = label })
		text(row, { Size = UDim2.new(0.4, -18, 0, 24), Position = UDim2.new(1, -18, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Right, Text = value })
		return row
	end

	local function fmtTime(seconds)
		seconds = math.floor(seconds or 0)
		local h, m, s = seconds // 3600, (seconds % 3600) // 60, seconds % 60
		if h > 0 then
			return h .. "h " .. m .. "m"
		elseif m > 0 then
			return m .. "m " .. s .. "s"
		end
		return s .. "s"
	end

	---------------------------------------------------------------------
	-- Rewards
	---------------------------------------------------------------------

	local rewardsPanel = makePanel("rewards", "Rewards", 600, 560)

	openRewards = function(state)
		local p = rewardsPanel
		p.clear()
		p.subtitle.Text = tostring(state.petals or 0) .. " petals   ·   " .. tostring(state.revives or 0) .. " revives"
		setLobbyPetals(state.petals or 0)
		-- daily strip: seven little days, today's one outlined
		local daily = state.daily or {}
		local strip = rowFrame(p, 1, 132)
		text(strip, { Size = UDim2.new(1, -36, 0, 22), Position = UDim2.fromOffset(18, 10), FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Left, Text = "Daily reward" })
		text(strip, { Size = UDim2.new(0, 200, 0, 18), Position = UDim2.new(1, -18, 0, 13), AnchorPoint = Vector2.new(1, 0), TextScaled = false, TextSize = 15, FontFace = F_SEMI, TextColor3 = SOFT_TEXT, TextXAlignment = Enum.TextXAlignment.Right, Text = "streak: " .. tostring(daily.streak or 1) .. (daily.streak == 1 and " day" or " days") })
		local days = box(strip, { Size = UDim2.new(1, -170, 0, 76), Position = UDim2.fromOffset(14, 42), BackgroundTransparency = 1 })
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center }, days)
		for i, amount in ipairs(daily.amounts or {}) do
			local isToday = i == daily.index
			local done = i < (daily.index or 1) or (isToday and not daily.ready)
			local d = box(days, { Size = UDim2.fromOffset(52, 66), BackgroundColor3 = isToday and BLUSH or Color3.new(1, 1, 1), BackgroundTransparency = isToday and 0.1 or (done and 0.94 or 0.86), LayoutOrder = i, Rotation = (i % 2 == 0) and 1.5 or -1 })
			corner(d, 12)
			text(d, { Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 8), FontFace = F_SEMI, TextColor3 = isToday and PLUM or SOFT_TEXT, Text = "day " .. i })
			text(d, { Size = UDim2.new(1, -8, 0, 24), Position = UDim2.fromOffset(4, 30), FontFace = F_HEAVY, TextColor3 = isToday and PLUM or INK, TextTransparency = done and 0.5 or 0, Text = tostring(amount) })
		end
		local claim = pillButton(strip, daily.ready and "Claim" or "Come back tomorrow", UDim2.fromOffset(140, 40), UDim2.new(1, -86, 0, 80), daily.ready)
		if daily.ready then
			claim.Activated:Connect(function()
				remotes.Menu:FireServer("claim", "daily")
			end)
		else
			claim.TextTransparency = 0.45
			claim.TextSize = 13
		end
		for i, reward in ipairs(state.list or {}) do
			local label, buttonState
			if reward.claimed then
				label, buttonState = "Claimed", "done"
			elseif reward.ready then
				label, buttonState = "Claim", "go"
			elseif reward.progress == "coming soon" then
				label, buttonState = "Coming soon", "done"
			else
				label, buttonState = "Not yet", "done"
			end
			actionRow(p, i + 1, reward.title, reward.prize .. "   ·   " .. reward.progress, label, buttonState, function()
				remotes.Menu:FireServer("claim", reward.id)
			end)
		end
		p.open()
	end

	---------------------------------------------------------------------
	-- Endings + Profile
	---------------------------------------------------------------------

	local endingsPanel = makePanel("endings", "Endings", 560, 470)
	local profilePanel = makePanel("profile", "Profile", 520, 520)
	wantedProfile = "profile" -- which panel the profile data is for

	openEndings = function(data)
		local p = endingsPanel
		p.clear()
		p.subtitle.Text = "Endings found: " .. data.endingsFound .. " / " .. data.totalEndings
		for i, ending in ipairs(data.endings or {}) do
			local row = actionRow(p, i, ending.title, ending.kind)
			if not ending.found then
				row.BackgroundTransparency = 0.96
			end
		end
		p.open()
	end

	openProfile = function(data)
		local p = profilePanel
		p.clear()
		p.subtitle.Text = data.name or player.DisplayName
		statRow(p, 1, "Time played", fmtTime(data.playtime))
		statRow(p, 2, "Chapters finished", data.chapters .. " / " .. data.totalChapters)
		statRow(p, 3, "Endings found", data.endingsFound .. " / " .. data.totalEndings)
		statRow(p, 4, "Longest run", fmtTime(data.longestRun))
		statRow(p, 5, "Petals", tostring(data.petals))
		statRow(p, 6, "Revives", tostring(data.revives))
		statRow(p, 7, "Mochi Catch best", tostring(data.arcadeBest))
		p.open()
	end

	---------------------------------------------------------------------
	-- Settings (saved to your profile)
	---------------------------------------------------------------------

	settings = { music = 0.6, sfx = 0.8, bob = true, textSpeed = "normal" }
	local headBob = true

	applySettings = function()
		MUSIC_VOLUME = settings.music * 0.8
		SFX_VOLUME = settings.sfx * 0.8
		if currentMusic then
			currentMusic.Volume = MUSIC_VOLUME
		end
		Hands.bobEnabled = settings.bob
		headBob = settings.bob
		setTextSpeed(settings.textSpeed)
	end

	local settingsPanel = makePanel("settings", "Settings", 520, 470)
	local settingsDirty = false
	settingsPanel.onClose = function()
		if settingsDirty and remotes then
			remotes.Menu:FireServer("settings", settings)
		end
		settingsDirty = false
	end

	local function sliderRow(p, order, label, key)
		local row = rowFrame(p, order, 70)
		text(row, { Size = UDim2.new(0.4, 0, 0, 22), Position = UDim2.new(0, 18, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Left, Text = label })
		local track = make("TextButton", { Size = UDim2.new(0.52, 0, 0, 8), Position = UDim2.new(1, -24, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Color3.fromRGB(90, 70, 90), AutoButtonColor = false, Text = "" }, row)
		corner(track)
		local fill = box(track, { Size = UDim2.fromScale(settings[key], 1), BackgroundColor3 = BLUSH })
		corner(fill)
		local knob = box(track, { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromScale(settings[key], 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CREAM })
		corner(knob)
		stroke(knob, BLUSH, 2)
		local dragging = false
		local function setFrom(x)
			local value = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			value = math.floor(value * 20 + 0.5) / 20
			settings[key] = value
			fill.Size = UDim2.fromScale(value, 1)
			knob.Position = UDim2.fromScale(value, 0.5)
			settingsDirty = true
			applySettings()
		end
		track.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setFrom(input.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setFrom(input.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if dragging and key == "sfx" then
					sfx("click")
				end
				dragging = false
			end
		end)
	end

	local function choiceRow(p, order, label, options, getValue, setValue)
		local row = rowFrame(p, order, 70)
		text(row, { Size = UDim2.new(0.4, 0, 0, 22), Position = UDim2.new(0, 18, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Left, Text = label })
		local buttons = {}
		local function refresh()
			for _, item in ipairs(buttons) do
				local on = getValue() == item.value
				item.button.BackgroundColor3 = on and BLUSH or PILL
				item.button.BackgroundTransparency = on and 0 or 0.4
				item.button.TextColor3 = on and PLUM or INK
			end
		end
		local width = 80
		for i, option in ipairs(options) do
			local x = -24 - (#options - i) * (width + 6) - width / 2
			local b = pillButton(row, option[1], UDim2.fromOffset(width, 36), UDim2.new(1, x, 0.5, 0), false)
			b.TextSize = 15
			table.insert(buttons, { button = b, value = option[2] })
			b.Activated:Connect(function()
				setValue(option[2])
				settingsDirty = true
				applySettings()
				refresh()
			end)
		end
		refresh()
	end

	local function openSettings()
		local p = settingsPanel
		p.clear()
		p.subtitle.Text = "changes save when you close this"
		sliderRow(p, 1, "Music", "music")
		sliderRow(p, 2, "Sound effects", "sfx")
		choiceRow(p, 3, "Camera bobbing", { { "On", true }, { "Off", false } }, function()
			return settings.bob
		end, function(v)
			settings.bob = v
		end)
		choiceRow(p, 4, "Text speed", { { "Slow", "slow" }, { "Normal", "normal" }, { "Fast", "fast" } }, function()
			return settings.textSpeed
		end, function(v)
			settings.textSpeed = v
		end)
		p.open()
	end

	-- a gentle head bob while you walk (Settings > Camera bobbing)
	do
		local bobT, amount = 0, 0
		RunService:BindToRenderStep("MochiHeadBob", Enum.RenderPriority.Camera.Value + 1, function(dt)
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.1 and humanoid.FloorMaterial ~= Enum.Material.Air
			local goal = (headBob and moving and camera.CameraType == Enum.CameraType.Custom) and 1 or 0
			amount += (goal - amount) * (1 - math.exp(-dt * 6))
			if amount < 0.01 then
				return
			end
			bobT += dt * 9
			camera.CFrame = camera.CFrame * CFrame.new(math.sin(bobT * 0.5) * 0.04 * amount, math.abs(math.sin(bobT * 0.5)) * 0.06 * amount, 0) * CFrame.Angles(0, 0, math.sin(bobT * 0.5) * 0.004 * amount)
		end)
	end

	---------------------------------------------------------------------
	-- Lantern Fund (donations)
	---------------------------------------------------------------------

	local donatePanel = makePanel("donate", "Lantern Fund", 500, 440)
	openDonate = function(options)
		local p = donatePanel
		p.clear()
		p.subtitle.Text = "Pip is saving up for more lanterns"
		for i, option in ipairs(options or {}) do
			actionRow(p, i, option.robux .. " Robux", option.ready and "lights a lantern on Sakura Street" or "coming soon", option.ready and "Donate" or "Coming soon", option.ready and "go" or "done", function()
				remotes.Menu:FireServer("donate", option.index)
			end)
		end
		p.open()
	end

	---------------------------------------------------------------------
	-- Invite friends
	---------------------------------------------------------------------

	local function inviteFriends()
		local SocialService = game:GetService("SocialService")
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if ok and can then
			pcall(function()
				SocialService:PromptGameInvite(player)
			end)
		else
			showPopup("invites only work in the published game")
		end
	end

	---------------------------------------------------------------------
	-- Lobby menu: the buttons down the left side (only in the lobby)
	---------------------------------------------------------------------

	local menuGui = screen("MochiLobbyMenu", 5, false)
	-- your petals, top left in the lobby (spend them at Sakura Goods)
	local petalPill = pill(menuGui, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(18, 58) })
	autoScale(petalPill)
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, petalPill)
	local petalLabel = text(petalPill, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 19, FontFace = F_HEAVY, RichText = true, Text = "0 petals" })
	setLobbyPetals = function(n)
		petalLabel.Text = tostring(n or 0) .. ' <font color="#C48C96">petals</font>'
	end
	local menuStack = box(menuGui, { Size = UDim2.fromOffset(180, 300), Position = UDim2.new(0, 18, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1 })
	autoScale(menuStack)
	make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, menuStack)
	local menuMouse = false
	local function menuButton(order, label, tilt, onClick)
		local holder = box(menuStack, { Size = UDim2.fromOffset(170, 46), BackgroundTransparency = 1, LayoutOrder = order })
		local b = pillButton(holder, label, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), false)
		b.BackgroundTransparency = PILL_T
		b.TextSize = 18
		b.Rotation = tilt
		b.Activated:Connect(function()
			if not remotes then
				showPopup("still connecting to the café...")
				return
			end
			onClick()
		end)
		return holder, b
	end
	local rewardsHolder = menuButton(1, "Rewards", -1.5, function()
		remotes.Menu:FireServer("rewards")
	end)
	rewardsDot = box(rewardsHolder, { Size = UDim2.fromOffset(12, 12), Position = UDim2.new(1, -6, 0, 2), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = BLUSH, Visible = false, ZIndex = 3 })
	corner(rewardsDot)
	stroke(rewardsDot, PLUM, 2)
	menuButton(2, "Endings", 1, function()
		wantedProfile = "endings"
		remotes.Menu:FireServer("profile")
	end)
	menuButton(3, "Profile", -0.5, function()
		wantedProfile = "profile"
		remotes.Menu:FireServer("profile")
	end)
	menuButton(4, "Settings", 1.5, openSettings)
	menuButton(5, "Invite Friends", -1, inviteFriends)
	-- on a computer the mouse is locked in first person: press M to use the menu
	local menuHint = pill(menuGui, { Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0, 22, 0.5, 170), BackgroundTransparency = 0.45 })
	autoScale(menuHint)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, menuHint)
	local menuHintText = text(menuHint, { Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 14, FontFace = F_SEMI, TextColor3 = SOFT_TEXT, Text = "press M to use the menu" })
	menuHint.Visible = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled

	local inLobby = false
	setLobbyMenu = function(on)
		inLobby = on
		menuGui.Enabled = on
		if not on then
			menuMouse = false
			needMouse("lobbymenu", false)
			for _, p in pairs(panels) do
				p.close()
			end
		end
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not inLobby or input.KeyCode ~= Enum.KeyCode.M then
			return
		end
		menuMouse = not menuMouse
		needMouse("lobbymenu", menuMouse)
		menuHintText.Text = menuMouse and "press M to look around again" or "press M to use the menu"
	end)

	---------------------------------------------------------------------
	-- The big leaderboard in the plaza (tap a tab, or use the prompt to switch)
	---------------------------------------------------------------------

	leaderboard = { data = {}, index = 1 }
	local function formatValue(kind, value)
		if kind == "longestRun" then
			return fmtTime(value)
		elseif kind == "playtime" then
			return fmtTime((value or 0) * 60)
		elseif kind == "spent" then
			return tostring(value) .. " Robux"
		end
		return tostring(value)
	end

	drawLeaderboard = function()
		local ui = leaderboard.ui
		if not ui then
			return
		end
		for i, tab in ipairs(ui.tabs) do
			local on = i == leaderboard.index
			tab.BackgroundColor3 = on and BLUSH or PILL
			tab.BackgroundTransparency = on and 0 or 0.35
			tab.TextColor3 = on and PLUM or INK
		end
		for _, child in ipairs(ui.list:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local board = leaderboard.data[leaderboard.index]
		if not board then
			ui.note.Text = "loading..."
			return
		end
		ui.note.Text = board.sample and "(sample names until real players set records)" or ""
		for rank, row in ipairs(board.rows) do
			local r = box(ui.list, { Size = UDim2.new(1, -10, 0, 44), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = (rank % 2 == 0) and 0.96 or 0.91, LayoutOrder = rank })
			corner(r, 12)
			text(r, { Size = UDim2.fromOffset(50, 26), Position = UDim2.new(0, 10, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), FontFace = F_HEAVY, TextColor3 = rank <= 3 and BLUSH or SOFT_TEXT, Text = tostring(rank) })
			text(r, { Size = UDim2.new(0.55, -60, 0, 24), Position = UDim2.new(0, 64, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), FontFace = F_BOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = row.name })
			text(r, { Size = UDim2.new(0.4, -16, 0, 24), Position = UDim2.new(1, -16, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Right, Text = formatValue(board.kind, row.value) })
		end
	end

	local function switchBoard(index)
		local count = math.max(#leaderboard.data, 3)
		leaderboard.index = ((index - 1) % count) + 1
		sfx("click", 0.6)
		drawLeaderboard()
	end

	task.spawn(function()
		local lobby = workspace:WaitForChild("SakuraLobby", 60)
		local boardModel = lobby and lobby:WaitForChild("Leaderboards", 20)
		local part = boardModel and boardModel:WaitForChild("LeaderboardScreen", 10)
		if not part then
			return
		end
		local gui = make("SurfaceGui", { Name = "MochiLeaderboard", Adornee = part, Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50, LightInfluence = 0.2, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
		local bg = box(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PILL, BackgroundTransparency = 0.05 })
		local boardTab, title = makeTab(bg, "Leaderboards")
		boardTab.Position = UDim2.fromOffset(18, 8)
		title.TextSize = 26
		local tabs = {}
		local names = { "Longest Run", "Most Time Played", "Most Spent" }
		for i, name in ipairs(names) do
			local tab = make("TextButton", { Size = UDim2.new(1 / 3, -14, 0, 44), Position = UDim2.new((i - 1) / 3, 7, 0, 54), BackgroundColor3 = PILL, AutoButtonColor = false, FontFace = F_BOLD, TextSize = 20, TextColor3 = INK, Text = name, Rotation = (i == 2) and 0.8 or -0.6 }, bg)
			corner(tab)
			tab.Activated:Connect(function()
				switchBoard(i)
			end)
			tabs[i] = tab
		end
		local list = make("ScrollingFrame", { Size = UDim2.new(1, -30, 1, -148), Position = UDim2.fromOffset(15, 110), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = BLUSH, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, bg)
		make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local note = text(bg, { Size = UDim2.new(1, -30, 0, 20), Position = UDim2.new(0, 15, 1, -28), TextScaled = false, TextSize = 16, FontFace = F_SEMI, TextColor3 = SOFT_TEXT })
		leaderboard.ui = { tabs = tabs, list = list, note = note }
		local switchPrompt = make("ProximityPrompt", { ActionText = "Switch board", ObjectText = "Leaderboards", HoldDuration = 0, MaxActivationDistance = 14, RequiresLineOfSight = false }, part)
		switchPrompt.Triggered:Connect(function()
			switchBoard(leaderboard.index + 1)
		end)
		drawLeaderboard()
	end)

	---------------------------------------------------------------------
	-- Lobby people: little movements on top of their idle animation,
	-- and they turn their head to look at you when you're close.
	---------------------------------------------------------------------

	task.spawn(function()
		local lobby = workspace:WaitForChild("SakuraLobby", 60)
		if not lobby then
			return
		end
		local people = {}
		local A = CFrame.Angles
		local r = math.rad

		-- Grandma Ume's little "hm, hm-hm" bubble (and her humming, if you add SOUNDS.hum)
		local function addHum(p)
			local head = p.model:FindFirstChild("Head")
			if not head then
				return
			end
			local gui = Instance.new("BillboardGui")
			gui.Name = "Hum"
			gui.Size = UDim2.fromOffset(120, 30)
			gui.StudsOffset = Vector3.new(1.4, 1.6, 0)
			gui.MaxDistance = 22
			gui.Parent = head
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.FontFace = F_SEMI
			label.TextScaled = true
			label.TextColor3 = Color3.fromRGB(255, 244, 236)
			label.TextStrokeColor3 = Color3.fromRGB(80, 50, 60)
			label.TextStrokeTransparency = 0.6
			label.TextTransparency = 1
			label.Text = "hm, hm-hm..."
			label.Parent = gui
			p.humLabel = label
			if SOUNDS.hum ~= "" then
				local sound = Instance.new("Sound")
				sound.SoundId = SOUNDS.hum
				sound.Looped = true
				sound.Volume = 0.25
				sound.RollOffMaxDistance = 24
				sound.Parent = head
				sound:Play()
			end
		end

		local function addPerson(model)
			if not (model:IsA("Model") and model:GetAttribute("Person")) then
				return
			end
			local function motor(partName, motorName)
				local part = model:WaitForChild(partName, 10)
				return part and part:WaitForChild(motorName, 10)
			end
			local face = model:FindFirstChild("Face")
			local p = {
				model = model,
				id = model:GetAttribute("Person"),
				root = model:WaitForChild("HumanoidRootPart", 10),
				action = model:GetAttribute("Action"),
				neck = motor("Head", "Neck"),
				waist = motor("UpperTorso", "Waist"),
				rShoulder = motor("RightUpperArm", "RightShoulder"),
				lShoulder = motor("LeftUpperArm", "LeftShoulder"),
				rElbow = motor("RightLowerArm", "RightElbow"),
				lElbow = motor("LeftLowerArm", "LeftElbow"),
				smile = face and face:FindFirstChild("MouthSmile", true),
				flat = face and face:FindFirstChild("MouthFlat", true),
				look = CFrame.new(),
				wave = 0,
				lastNear = -100,
				phase = math.random() * 6,
			}
			if p.id == "ume" then
				addHum(p)
			end
			table.insert(people, p)
			print("[MochiMoon] NPC ready: " .. tostring(p.id))
		end
		for _, child in ipairs(lobby:GetChildren()) do
			task.spawn(addPerson, child)
		end
		lobby.ChildAdded:Connect(function(child)
			task.wait(0.5)
			addPerson(child)
		end)

		-- Adds a small bend on top of the joint's animation for this frame.
		-- If nothing reset the joint since last frame (no animation playing on it),
		-- it starts from last frame's base, so bends never pile up and twist an arm out.
		local frame = 0
		local stamp, baseOf, lastSet = {}, {}, {}
		local function layer(m, extra)
			if not m then
				return
			end
			local cur = m.Transform
			local base
			if stamp[m] == frame then
				base = cur -- a second bend on the same joint this frame
			else
				base = (lastSet[m] and cur == lastSet[m]) and baseOf[m] or cur
				baseOf[m] = base
				stamp[m] = frame
			end
			local new = base * extra
			lastSet[m] = new
			m.Transform = new
		end
		local function showMouth(folder, visible)
			if folder then
				for _, part in ipairs(folder:GetDescendants()) do
					if part:IsA("BasePart") then
						part.Transparency = visible and 0 or 1
					end
				end
			end
		end

		RunService.Stepped:Connect(function(_, dt)
			frame += 1
			local t = os.clock()
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			for _, p in ipairs(people) do
				if p.root and p.root.Parent and not p.broken then
					local ok, err = pcall(function()
					local s = t + p.phase
					local near = myRoot and (myRoot.Position - p.root.Position).Magnitude < 14
					if near then
						p.lastNear = t
					end
					-- "still watching": they keep looking (and Fumiko keeps smiling) a beat after you leave
					local watching = (t - p.lastNear) < 0.6
					if p.action == "sweep" then
						local swing = math.sin(s * 2.2)
						layer(p.rShoulder, A(r(-35 + swing * 18), 0, r(swing * 14)))
						layer(p.lShoulder, A(r(-45 + swing * 18), 0, r(swing * 14)))
						layer(p.waist, A(r(8), r(swing * 8), 0))
					elseif p.action == "wipe" then
						if not near then -- she stops wiping while she smiles at you
							layer(p.rShoulder, A(r(-45 + math.sin(s * 3) * 8), r(math.cos(s * 3) * 16), 0))
							layer(p.rElbow, A(r(-35), 0, 0))
						end
						layer(p.waist, A(r(6), 0, 0))
					elseif p.action == "feed" then
						-- arms rest at the sides; every few seconds one small toss of food
						local k = (s % 6) / 6
						local throw = k < 0.18 and math.sin(k / 0.18 * math.pi) or 0
						layer(p.rShoulder, A(r(-throw * 70), 0, r(-throw * 8)))
						layer(p.rElbow, A(r(-throw * 30), 0, 0))
					elseif p.action == "ring" then
						local ringAt = p.model:GetAttribute("RingAt") or 0
						local since = workspace:GetServerTimeNow() - ringAt
						local pull = (since >= 0 and since < 1.6) and math.abs(math.sin(since / 1.6 * math.pi * 3)) or 0
						local up = (since >= 0 and since < 1.8) and 1 or 0
						if up > 0 then
							layer(p.rShoulder, A(r(-20 - up * 120 + pull * 30), 0, 0))
							layer(p.lShoulder, A(r(-20 - up * 115 + pull * 30), 0, 0))
						else
							-- between rings she dusts the offering box with her feather duster
							layer(p.rShoulder, A(r(-50 + math.sin(s * 4) * 10), r(math.cos(s * 4) * 14), 0))
							layer(p.rElbow, A(r(-30), 0, 0))
							layer(p.waist, A(r(10), 0, 0))
						end
						-- humming: a slow sway of the head, and the little bubble now and then
						layer(p.neck, A(0, 0, r(math.sin(s * 1.6) * 5)))
						if p.humLabel then
							local cycle = s % 9
							local alpha = cycle < 4 and math.clamp(math.min(cycle, 4 - cycle) * 1.5, 0, 1) or 0
							p.humLabel.TextTransparency = 1 - alpha * 0.85
							p.humLabel.TextStrokeTransparency = 1 - alpha * 0.4
							p.humLabel.Rotation = math.sin(s * 1.6) * 4
						end
					elseif p.action == "jar" then
						p.wave += ((near and 1 or 0) - p.wave) * (1 - math.exp(-dt * 5))
						-- the jar is held low in one arm; the other arm waves when you come close
						layer(p.lShoulder, A(r(-25), 0, r(6)))
						layer(p.lElbow, A(r(-45), 0, 0))
						layer(p.rShoulder, A(r(-p.wave * 150), 0, r(p.wave * math.sin(s * 9) * 22)))
					elseif p.action == "carry" then
						layer(p.rShoulder, A(r(-70), 0, r(8)))
						layer(p.lShoulder, A(r(-70), 0, r(-8)))
						layer(p.rElbow, A(r(-25), 0, 0))
						layer(p.lElbow, A(r(-25), 0, 0))
					elseif p.action == "play" then
						local mash = math.sin(s * 18) * 4
						layer(p.rShoulder, A(r(-62 + mash), 0, 0))
						layer(p.lShoulder, A(r(-62 - mash), 0, 0))
						layer(p.rElbow, A(r(-30), 0, 0))
						layer(p.lElbow, A(r(-30), 0, 0))
						layer(p.waist, A(r(6), r(math.sin(s * 1.3) * 6), 0))
					elseif p.action == "lean" then
						-- standing by the arcade, relaxed: arms at the sides, a slow weight shift
						layer(p.waist, A(0, 0, r(math.sin(s * 0.6) * 1.5)))
					end
					-- Fumiko's smile: on when you come close, and it stays a moment too long after
					if p.smile then
						showMouth(p.smile, watching)
						showMouth(p.flat, not watching)
					end
					-- head: look at you when you're near, otherwise glance around now and then
					local goal = CFrame.new()
					if watching and myRoot then
						local rel = p.root.CFrame:PointToObjectSpace(myRoot.Position + Vector3.new(0, 1.5, 0))
						local yaw = math.clamp(math.atan2(-rel.X, -rel.Z), r(-65), r(65))
						local pitch = math.clamp(math.atan2(rel.Y, math.sqrt(rel.X * rel.X + rel.Z * rel.Z)), r(-20), r(25))
						goal = A(pitch, yaw, 0)
					elseif p.action == "lean" then
						goal = A(r(-4), r(30), 0) -- watching the arcade screen
					elseif p.action ~= "play" then
						goal = A(0, math.sin(s * 0.4) * r(20) * math.clamp(math.sin(s * 0.17) * 3, 0, 1), 0)
					end
					p.look = p.look:Lerp(goal, 1 - math.exp(-dt * 5))
					layer(p.neck, p.look)
					end)
					if not ok then
						p.broken = true -- stop moving this one person, keep the rest going
						warn("[MochiMoon] NPC movement FAILED for " .. tostring(p.id) .. ": " .. tostring(err))
					end
				end
			end
		end)
	end)

	---------------------------------------------------------------------
	-- Mochi Catch (the arcade game). Move the basket, catch the falling mochi.
	-- 30 seconds. Mouse, finger, or A / D (arrow keys) to move.
	---------------------------------------------------------------------

	local arcadePanel = makePanel("arcade", "Mochi Catch", 600, 560, true)
	local arcadeArea = artSlot(arcadePanel.panel, "arcadeBackdrop", "Mochi Catch: background", { Size = UDim2.new(1, -40, 1, -150), Position = UDim2.fromOffset(20, 64), ClipsDescendants = true })
	corner(arcadeArea, 16)
	local arcadeScore = text(arcadePanel.panel, { Size = UDim2.new(0.5, -28, 0, 22), Position = UDim2.fromOffset(28, 30), TextScaled = false, TextSize = 18, FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local arcadeTimer = text(arcadePanel.panel, { Size = UDim2.new(0.5, -28, 0, 22), Position = UDim2.new(1, -28, 0, 30), AnchorPoint = Vector2.new(1, 0), TextScaled = false, TextSize = 18, FontFace = F_HEAVY, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = BLUSH, Text = "" })
	arcadePanel.subtitle.Visible = false
	local basket = artSlot(arcadeArea, "basketPiece", "basket", { Size = UDim2.fromOffset(110, 55), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), ZIndex = 3 })
	local arcadeMessage = text(arcadeArea, { Size = UDim2.new(1, -40, 0, 34), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = F_HEAVY, ZIndex = 5, Text = "" })
	local arcadeRunning = false
	local arcadeConnection

	local function stopArcade()
		arcadeRunning = false
		blockHotbar("arcade", false)
		if arcadeConnection then
			arcadeConnection:Disconnect()
			arcadeConnection = nil
		end
		for _, child in ipairs(arcadeArea:GetChildren()) do
			if child:GetAttribute("Mochi") then
				child:Destroy()
			end
		end
	end
	arcadePanel.onClose = stopArcade

	startArcade = function(info)
		print("[MochiMoon] Mochi Catch started")
		stopArcade()
		arcadePanel.open()
		blockHotbar("arcade", true) -- no hotbar over the game
		arcadeRunning = true
		local score, timeLeft, spawnIn = 0, 30, 0.6
		local basketX = 0.5
		local falling = {}
		arcadeScore.Text = "score  0"
		arcadeTimer.Text = "0:30"
		arcadeMessage.Text = "catch the mochi!"
		task.delay(1.2, function()
			if arcadeMessage.Text == "catch the mochi!" then
				arcadeMessage.Text = ""
			end
		end)
		arcadeConnection = RunService.RenderStepped:Connect(function(dt)
			if not arcadeRunning then
				return
			end
			timeLeft -= dt
			arcadeTimer.Text = string.format("0:%02d", math.max(0, math.ceil(timeLeft)))
			-- move the basket
			local size = arcadeArea.AbsoluteSize
			local mouse = UserInputService:GetMouseLocation()
			local dir = 0
			if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
				dir -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
				dir += 1
			end
			if dir ~= 0 then
				basketX += dir * dt * 1.1
			elseif size.X > 0 then
				local inset = game:GetService("GuiService"):GetGuiInset()
				local rel = (mouse.X - arcadeArea.AbsolutePosition.X) / size.X
				local relY = (mouse.Y - inset.Y - arcadeArea.AbsolutePosition.Y) / math.max(size.Y, 1)
				if rel >= 0 and rel <= 1 and relY >= -0.2 and relY <= 1.2 then
					basketX += (rel - basketX) * (1 - math.exp(-dt * 14))
				end
			end
			basketX = math.clamp(basketX, 0.08, 0.92)
			basket.Position = UDim2.new(basketX, 0, 1, -8)
			-- drop new mochi, faster near the end
			spawnIn -= dt
			if spawnIn <= 0 and timeLeft > 0.5 then
				spawnIn = 0.45 + math.random() * 0.4 * (timeLeft / 30)
				local m = artSlot(arcadeArea, "mochiPiece", "mochi", { Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 2 })
				m:SetAttribute("Mochi", true)
				corner(m)
				table.insert(falling, { gui = m, x = 0.06 + math.random() * 0.88, y = -0.05, speed = 0.32 + (30 - timeLeft) * 0.012 + math.random() * 0.1 })
			end
			for i = #falling, 1, -1 do
				local f = falling[i]
				f.y += f.speed * dt
				f.gui.Position = UDim2.fromScale(f.x, f.y)
				if f.y > 0.84 and f.y < 0.95 and math.abs(f.x - basketX) < 0.1 then
					score += 1
					arcadeScore.Text = "score  " .. score
					sfx("grab", 0.5)
					f.gui:Destroy()
					table.remove(falling, i)
				elseif f.y > 1.05 then
					f.gui:Destroy()
					table.remove(falling, i)
				end
			end
			if timeLeft <= 0 then
				arcadeRunning = false
				local winScore = (info and info.winScore) or 25
				if score >= winScore then
					arcadeMessage.Text = "you win!  score " .. score .. "  (+3 petals)"
				else
					arcadeMessage.Text = "time's up!  score " .. score .. "  (catch " .. winScore .. " to win)"
				end
				if remotes then
					remotes.Menu:FireServer("arcade", score)
				end
				task.delay(1, stopArcade)
			end
		end)
	end

	---------------------------------------------------------------------
	-- Studio only: a little "Hand test" button (bottom right) to preview
	-- every hand animation and held item. Players never see it.
	---------------------------------------------------------------------

	if RunService:IsStudio() then
		local testGui = screen("MochiHandTest", 60)
		local toggle = pillButton(testGui, "Hand test", UDim2.fromOffset(130, 36), UDim2.new(1, -84, 1, -40), false)
		-- a scrolling list: mouse wheel, finger drag, or the Up / Down arrow keys
		local panel = pill(testGui, { Size = UDim2.fromOffset(190, 330), Position = UDim2.new(1, -18, 1, -66), AnchorPoint = Vector2.new(1, 1), Visible = false }, 14)
		text(panel, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 8), TextScaled = false, TextSize = 16, FontFace = F_HEAVY, Text = "Hand test (Studio only)" })
		local list = make("ScrollingFrame", { Size = UDim2.new(1, -16, 1, -88), Position = UDim2.fromOffset(8, 36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = WOOD_EDGE, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y, ScrollingEnabled = true, Selectable = false }, panel)
		make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, list)
		make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, list)
		local closeTest = pillButton(panel, "Close", UDim2.fromOffset(120, 34), UDim2.new(0.5, 0, 1, -26), true)
		local count = 0
		local function testButton(label, onClick)
			count += 1
			local holder = box(list, { Size = UDim2.new(1, -12, 0, 32), BackgroundTransparency = 1, LayoutOrder = count })
			local b = pillButton(holder, label, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), false)
			b.TextSize = 15
			b.Activated:Connect(function()
				print("[MochiMoon] Hand test: " .. label)
				onClick()
			end)
		end
		local function fakeSnack(drink)
			local folder = make("Folder", { Name = "HandTestSnack" })
			local handle = make("Part", { Name = "Handle", Anchored = true, CanCollide = false, Size = drink and Vector3.new(0.5, 1.4, 0.5) or Vector3.new(0.35, 0.9, 1.6), Color = drink and Color3.fromRGB(150, 210, 240) or Color3.fromRGB(205, 140, 70), Material = drink and Enum.Material.Glass or Enum.Material.SmoothPlastic, Transparency = drink and 0.3 or 0 }, folder)
			handle:SetAttribute("TestOnly", true)
			return folder
		end
		local testBites = { eat = 3, drink = 3 }
		for _, name in ipairs({ "brew", "pour", "grab", "serve", "mix", "bake", "clean", "drawer", "pickup", "readNote" }) do
			testButton(name, function()
				Hands.play(name, { color = Color3.fromRGB(214, 170, 120) })
				Hands.setHolding(true)
			end)
		end
		testButton("holdCup", function()
			Hands.hold("cup")
		end)
		testButton("holdKey", function()
			Hands.hold("key")
		end)
		testButton("holdNote", function()
			Hands.hold("note")
		end)
		testButton("putAway", function()
			Hands.hold(nil)
			if Hands.endRead then
				Hands.endRead()
			end
		end)
		testButton("eat", function()
			testBites.eat = (testBites.eat <= 1) and 3 or testBites.eat - 1
			Hands.eat({ item = "Test snack", source = fakeSnack(false), drink = false, left = testBites.eat - 1, total = 3 })
		end)
		testButton("drink", function()
			testBites.drink = (testBites.drink <= 1) and 3 or testBites.drink - 1
			Hands.eat({ item = "Test drink", source = fakeSnack(true), drink = true, left = testBites.drink - 1, total = 3 })
		end)
		testButton("read note", function()
			Hands.read({ kind = "note", title = "Day Three", body = "This is a test note. You should be able to read every word of it.", auto = 5 })
		end)
		testButton("read fortune", function()
			Hands.read({ kind = "fortune", title = "Great Blessing", body = "Something sweet is waiting for you.", auto = 5 })
		end)
		testButton("read photo", function()
			Hands.read({ kind = "photo", body = "you, asleep", auto = 5 })
		end)
		testButton("read flyer", function()
			Hands.read({ kind = "flyer", title = "MISSING", body = "Have you seen Haruto? He said he was just closing up.", auto = 5 })
		end)
		testButton("feed koi", function()
			Hands.feed()
		end)
		local function setOpen(on)
			panel.Visible = on
			toggle.Visible = not on
			needMouse("handtest", on)
		end
		toggle.Activated:Connect(function()
			setOpen(true)
		end)
		closeTest.Activated:Connect(function()
			setOpen(false)
		end)
		UserInputService.InputBegan:Connect(function(input)
			if not panel.Visible then
				return
			end
			local step = (input.KeyCode == Enum.KeyCode.Down or input.KeyCode == Enum.KeyCode.PageDown) and 74 or ((input.KeyCode == Enum.KeyCode.Up or input.KeyCode == Enum.KeyCode.PageUp) and -74 or 0)
			if step ~= 0 then
				local maxY = math.max(0, list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y)
				list.CanvasPosition = Vector2.new(0, math.clamp(list.CanvasPosition.Y + step, 0, maxY))
			end
		end)
		print("[MochiMoon] Studio only: hand test panel ready (bottom right)")
	end

end)

-- (shared with the rest of the screen)
local moon, logo, bunny, body, head, cup, handle, petals, startButton, soloCard, friendsCard, closeTitle, openTitle
runSection("Title screen", function()
	---------------------------------------------------------------------
	-- Title screen
	---------------------------------------------------------------------

	local titleGui = screen("MochiTitle", 30, false)
	local titleRoot = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, titleGui)

	-- Dark dip used between camera shots (sits under everything else)
	local shotFade = box(titleRoot, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 8, 16), BackgroundTransparency = 1, ZIndex = 0 })

	-- Soft colour wash only at the top and bottom, so the lobby film shows through
	local topWash = box(titleRoot, { Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.fromRGB(110, 82, 74), ZIndex = 1 })
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, topWash)
	local bottomWash = box(titleRoot, { Size = UDim2.fromScale(1, 0.45), Position = UDim2.fromScale(0, 0.55), BackgroundColor3 = Color3.fromRGB(96, 68, 60), ZIndex = 1 })
	make("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }) }, bottomWash)

	local function circle(parent, size, position, color, z)
		local f = box(parent, { Size = size, Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, ZIndex = z or 1 })
		corner(f)
		return f
	end

	-- Sleepy moon (kept)
	moon = circle(titleRoot, UDim2.fromOffset(150, 150), UDim2.fromScale(0.83, 0.2), Color3.fromRGB(255, 244, 214), 3)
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

	-- Your logo (Config.lua > ART.logo). Until you add it, a grey box shows where it goes.
	local logoHolder = box(titleRoot, { Size = UDim2.fromOffset(520, 260), Position = UDim2.fromScale(0.5, 0.22), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 6 })
	autoScale(logoHolder)
	logo = artSlot(logoHolder, "logo", "Mochi Moon logo", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 6 })
	corner(logo, 22)
	local logoScale = make("UIScale", {}, logo)

	-- Bunny barista (kept)
	bunny = box(titleRoot, { Size = UDim2.fromOffset(240, 320), Position = UDim2.fromScale(0.2, 0.66), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 8 })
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
	body = blob(bunny, UDim2.fromOffset(140, 100), UDim2.fromOffset(120, 262), WHITE, 9, 46)
	stroke(body, OUTLINE, 2.5)
	local apron = blob(body, UDim2.fromOffset(84, 70), UDim2.fromScale(0.5, 0.62), Color3.fromRGB(246, 160, 184), 10, 20)
	blob(apron, UDim2.fromOffset(30, 16), UDim2.fromScale(0.5, 0.6), Color3.fromRGB(255, 214, 226), 11, 6)
	head = blob(bunny, UDim2.fromOffset(196, 158), UDim2.fromOffset(120, 180), WHITE, 10, 79)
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
	cup = box(bunny, { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(120, 250), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 13 })
	local mug = blob(cup, UDim2.fromOffset(44, 38), UDim2.fromOffset(28, 36), CREAM, 14, 12)
	stroke(mug, OUTLINE, 2)
	blob(mug, UDim2.new(1, -10, 0, 5), UDim2.new(0.5, 0, 0, 7), Color3.fromRGB(196, 130, 100), 15, 3)
	handle = box(cup, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(52, 36), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 13 })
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
		bubble.BackgroundColor3 = line == BUNNY_LINES[#BUNNY_LINES] and Color3.fromRGB(244, 222, 220) or PILL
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
	petals = {}
	for i = 1, 30 do
		local size = math.random(9, 17)
		local p = box(titleRoot, { Size = UDim2.fromOffset(size, math.floor(size * 0.65)), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 236, 242) or Color3.fromRGB(255, 176, 202), BackgroundTransparency = 0.1, ZIndex = 19 })
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, p)
		petals[i] = { frame = p, x = math.random(), y = math.random() * 1.2 - 0.2, speed = 0.03 + math.random() * 0.04, sway = 0.015 + math.random() * 0.03, phase = math.random() * 6, spin = math.random(-90, 90) }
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

	-- START: your pink pill picture (ART.startButton) with the word "Start" as real text on top.
	-- Without the picture: a pink rounded pill with the brown edge and white ring.
	startButton = make("ImageButton", { Name = "StartButton", Size = UDim2.fromOffset(300, 100), Position = UDim2.new(0.5, 0, 0, 230), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CANDY, BackgroundTransparency = 1, AutoButtonColor = false, ScaleType = Enum.ScaleType.Fit, ZIndex = 20 }, menuArea)
	local startFallback = box(startButton, { Name = "Fallback", Size = UDim2.new(1, -24, 1, -24), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 20 })
	recipe(startFallback, CANDY, "round")
	text(startButton, { Name = "Words", Size = UDim2.fromScale(0.56, 0.42), Position = UDim2.fromScale(0.5, 0.47), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = F_ROUND, TextColor3 = INK_BROWN, Text = "Start", ZIndex = 22 })
	registerArt("startButton", function(url)
		startButton.Image = url or ""
		startFallback.Visible = url == nil
	end)
	wobbly(startButton, -2, 0)

	---------------------------------------------------------------------
	-- The "By myself / With friends" choice screen. Only four things on it:
	-- a pale pink wall with a darker band at the bottom, a thin wood rail on the
	-- band's top edge, your logo at the top, and two hanging wood signs.
	---------------------------------------------------------------------
	local choiceScreen
	local signs = {}
	local ok, err = pcall(function()
		choiceScreen = box(titleRoot, { Name = "ChoiceScreen", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#FFE3E1"), Visible = false, ZIndex = 40 })
		local BAND_H, RAIL_H = 0.22, 0.017
		box(choiceScreen, { Name = "Band", Size = UDim2.fromScale(1, BAND_H), Position = UDim2.fromScale(0, 1 - BAND_H), BackgroundColor3 = Color3.fromHex("#F2C9C9"), ZIndex = 41 })
		box(choiceScreen, { Name = "Rail", Size = UDim2.fromScale(1, RAIL_H), Position = UDim2.fromScale(0, 1 - BAND_H), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = WOOD, ZIndex = 42 })

		-- your logo, top centre, kept at its own 2:1 shape (never stretched)
		local choiceLogo = make("ImageLabel", { Name = "Logo", Size = UDim2.fromScale(0.5, 0.27), Position = UDim2.fromScale(0.5, 0.04), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = PAPER_LIGHT, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 43 }, choiceScreen)
		make("UIAspectRatioConstraint", { AspectRatio = 2, DominantAxis = Enum.DominantAxis.Height }, choiceLogo)
		local logoWords = text(choiceLogo, { Size = UDim2.fromScale(0.8, 0.4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = F_ROUND, TextColor3 = INK_BROWN, Text = "Mochi Moon Café", Visible = false, ZIndex = 44 })
		registerArt("logo", function(url)
			choiceLogo.Image = url or ""
			-- without the picture: a plain cream rounded frame with the brown edge
			choiceLogo.BackgroundTransparency = url and 1 or 0
			logoWords.Visible = url == nil
			if url then
				recipeOff(choiceLogo)
			else
				recipe(choiceLogo, PAPER_LIGHT, 22)
			end
		end)

		-- the sign font (Config.FONTS.signs, your handwritten one)
		local signFont = Font.fromEnum(Enum.Font.PatrickHand)
		pcall(function()
			local name = ReplicatedStorage:GetAttribute("MochiSignFont")
			if name and Enum.Font[name] then
				signFont = Font.fromEnum(Enum.Font[name])
			end
		end)

		local function makeSign(words, x, tilt)
			local sign = make("ImageButton", { Name = "Sign_" .. words, Size = UDim2.fromScale(0.3, 1), Position = UDim2.fromScale(x, 0.555), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = tilt, BackgroundColor3 = WOOD, BackgroundTransparency = 1, AutoButtonColor = false, ScaleType = Enum.ScaleType.Fit, ZIndex = 45 }, choiceScreen)
			make("UIAspectRatioConstraint", { AspectRatio = 420 / 270, DominantAxis = Enum.DominantAxis.Width }, sign)
			make("UISizeConstraint", { MaxSize = Vector2.new(470, 302) }, sign)
			local scale = make("UIScale", { Scale = 1 }, sign)
			local fallback = box(sign, { Name = "Fallback", Size = UDim2.fromScale(1, 1), BackgroundColor3 = PAPER, Visible = false, ZIndex = 45 })
			recipe(fallback, PAPER, 18)
			local label = text(sign, { Name = "Words", Size = UDim2.fromScale(0.74, 0.4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = signFont, TextColor3 = INK_BROWN, Text = words, ZIndex = 47 })
			make("UITextSizeConstraint", { MaxTextSize = 72, MinTextSize = 14 }, label)
			registerArt("signBoard", function(url)
				sign.Image = url or ""
				fallback.Visible = url == nil
			end)

			-- hover: lifts a tiny bit and grows a little. Press: shrinks a little.
			local base = sign.Position
			local hovering, pressing = false, false
			local function settle()
				local lift = hovering and -6 or 0
				local size = pressing and 0.95 or (hovering and 1.05 or 1)
				tween(sign, 0.14, { Position = base + UDim2.fromOffset(0, lift) }, Enum.EasingStyle.Quad)
				tween(scale, 0.14, { Scale = size }, Enum.EasingStyle.Quad)
			end
			sign.MouseEnter:Connect(function()
				hovering = true
				sfx("hover", 0.5)
				settle()
			end)
			sign.MouseLeave:Connect(function()
				hovering, pressing = false, false
				settle()
			end)
			sign.MouseButton1Down:Connect(function()
				pressing = true
				settle()
			end)
			sign.MouseButton1Up:Connect(function()
				pressing = false
				settle()
			end)
			sign.Activated:Connect(function()
				sfx("click")
			end)
			signs[#signs + 1] = { sign = sign, scale = scale, base = base }
			return sign
		end
		soloCard = makeSign("By myself", 0.3, -2.5)
		friendsCard = makeSign("With friends", 0.7, 1.8)
	end)
	if ok then
		print("[MochiMoon] choice screen built")
	else
		warn("[MochiMoon] FAILED: choice screen: " .. tostring(err))
	end
	-- (if the choice screen ever fails to build, these keep the rest of the screen working)
	soloCard = soloCard or make("TextButton", { Visible = false, Text = "" }, menuArea)
	friendsCard = friendsCard or make("TextButton", { Visible = false, Text = "" }, menuArea)

	local menuState = "start"
	local function showMenu(which)
		menuState = which
		local cardsOn = which == "mode"
		startButton.Visible = not cardsOn
		bunny.Visible = not cardsOn
		if choiceScreen then
			choiceScreen.Visible = cardsOn
		end
		if cardsOn then
			sfx("cardsIn")
			for _, s_ in ipairs(signs) do
				s_.sign.Position = s_.base
				s_.scale.Scale = 1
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
		return lobby and lobby:GetAttribute("SpawnPoint") or Vector3.new(0, 3, 150)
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
		print("[MochiMoon] Flying the camera into your eyes")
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

	closeTitle = function(flyIn)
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

	openTitle = function()
		if titleOpen then
			return
		end
		titleOpen = true
		print("[MochiMoon] Title screen open (camera film running)")
		needMouse("title", true)
		setLobbyMenu(false)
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

		-- the logo floats in
		logoScale.Scale = 0.86
		logo.ImageTransparency = 1
		task.delay(0.6, function()
			tween(logoScale, 1.1, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(logo, 1.2, { ImageTransparency = 0 })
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
				logo.ImageColor3 = Color3.fromRGB(255, 150, 160)
				shotFade.BackgroundColor3 = Color3.fromRGB(90, 0, 24)
				task.delay(0.16, function()
					for _, eye in ipairs(eyes) do
						eye.BackgroundColor3 = Color3.fromRGB(58, 36, 50)
					end
					for _, s in ipairs(shines) do
						s.Visible = true
					end
					logo.ImageColor3 = Color3.new(1, 1, 1)
					shotFade.BackgroundColor3 = Color3.fromRGB(16, 8, 16)
				end)
			end

			if logoScale.Scale > 0.99 then
				logoScale.Scale = 1 + math.sin(t * 1.6) * 0.012
			end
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
		task.delay(1.6, function()
			setLobbyMenu(true)
		end)
		task.delay(1.8, function()
			showPopup("walk into one of the little cafés at the end of the street")
		end)
	end)

end)

---------------------------------------------------------------------
-- The hotbar (your lobby snacks, the flashlight), hand-made to match the rest:
-- cream slots with the brown edge and white ring; the one in your hand is pink.
-- Keys 1-9 or a click/tap pick a slot, the same as Roblox's own hotbar did.
---------------------------------------------------------------------
runSection("Hotbar", function()
	local hotbarGui = screen("MochiHotbar", 20)
	local bar = box(hotbarGui, { Name = "Hotbar", Size = UDim2.fromOffset(0, 66), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, 0, 1, -18), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false })
	autoScale(bar)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, bar)

	local order = {} -- tools, in the order you got them
	local slots = {}
	local allowed = next(hotbarBlocks) == nil
	local backpack, character

	local function inHand(tool)
		return character ~= nil and tool.Parent == character
	end

	local function toggle(index)
		local tool = order[index]
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not tool or not humanoid then
			return
		end
		if inHand(tool) then
			humanoid:UnequipTools()
		else
			humanoid:EquipTool(tool)
		end
		sfx("click")
	end

	local function redraw()
		for _, slot in ipairs(slots) do
			slot:Destroy()
		end
		slots = {}
		for i, tool in ipairs(order) do
			if i > 9 then
				break
			end
			local selected = inHand(tool)
			local slot = make("TextButton", { Name = "Slot" .. i, Size = UDim2.fromOffset(62, 62), BackgroundColor3 = selected and CANDY or PAPER_LIGHT, AutoButtonColor = false, Text = "", LayoutOrder = i, ZIndex = 2 }, bar)
			recipe(slot, selected and CANDY or PAPER_LIGHT, 14)
			text(slot, { Name = "Number", Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(6, 4), TextScaled = false, TextSize = 14, FontFace = F_ROUND, TextColor3 = INK_BROWN, TextXAlignment = Enum.TextXAlignment.Left, Text = tostring(i), ZIndex = 4 })
			if tool.TextureId ~= "" then
				make("ImageLabel", { Size = UDim2.fromScale(0.66, 0.66), Position = UDim2.fromScale(0.5, 0.55), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = tool.TextureId, ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }, slot)
			else
				local name = text(slot, { Name = "ItemName", Size = UDim2.new(1, -10, 0.56, 0), Position = UDim2.new(0.5, 0, 0.6, 0), AnchorPoint = Vector2.new(0.5, 0.5), FontFace = F_ROUND, TextColor3 = INK_BROWN, TextWrapped = true, Text = tool.Name, ZIndex = 3 })
				make("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, name)
			end
			local sc = make("UIScale", {}, slot)
			slot.MouseEnter:Connect(function()
				tween(sc, 0.12, { Scale = 1.06 })
			end)
			slot.MouseLeave:Connect(function()
				tween(sc, 0.12, { Scale = 1 })
			end)
			slot.Activated:Connect(function()
				toggle(i)
			end)
			slots[i] = slot
		end
		bar.Visible = allowed and #order > 0
	end

	local function sync()
		-- keep tools you still have (in the same order), then add new ones at the end
		local have = {}
		for _, holder in ipairs({ backpack, character }) do
			if holder then
				for _, child in ipairs(holder:GetChildren()) do
					if child:IsA("Tool") then
						have[child] = true
					end
				end
			end
		end
		local kept = {}
		for _, tool in ipairs(order) do
			if have[tool] then
				table.insert(kept, tool)
				have[tool] = nil
			end
		end
		for tool in pairs(have) do
			table.insert(kept, tool)
		end
		order = kept
		redraw()
	end

	local watching = {}
	local function watch(holder)
		if not holder then
			return
		end
		table.insert(watching, holder.ChildAdded:Connect(function()
			task.defer(sync)
		end))
		table.insert(watching, holder.ChildRemoved:Connect(function()
			task.defer(sync)
		end))
	end
	local function hookUp()
		for _, c in ipairs(watching) do
			c:Disconnect()
		end
		watching = {}
		backpack = player:FindFirstChildOfClass("Backpack")
		character = player.Character
		watch(backpack)
		watch(character)
		sync()
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.2) -- the new Backpack arrives with the new body
		hookUp()
	end)
	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			hookUp()
		end
	end)
	hookUp()

	local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not allowed then
			return
		end
		for i, key in ipairs(KEYS) do
			if input.KeyCode == key then
				toggle(i)
				return
			end
		end
	end)

	-- hide Roblox's own hotbar for good; ours shows and hides instead
	local ok = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
	if not ok then
		warn("[MochiMoon] Could not hide Roblox's own hotbar")
	end
	customHotbar = function(show)
		allowed = show
		bar.Visible = allowed and #order > 0
	end
	print("[MochiMoon] Hotbar built (" .. #order .. " items)")
end)

---------------------------------------------------------------------
-- The moon cursor (Config.lua > ART.mouseIcon, 128 x 128).
-- UserInputService.MouseIcon is set to it. Roblox draws MouseIcon at the
-- picture's full size (128 px is huge), so the moon is also drawn here at a
-- normal cursor size, on every screen, and in the middle when first person
-- locks the mouse. The Roblox menu (Esc) gets the normal cursor back.
---------------------------------------------------------------------
runSection("Moon cursor", function()
	local GuiService = game:GetService("GuiService")
	local CURSOR_SIZE = 32
	local cursorGui = screen("MochiCursor", 1000)
	local moonCursor = make("ImageLabel", { Name = "MoonCursor", Size = UDim2.fromOffset(CURSOR_SIZE, CURSOR_SIZE), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Active = false, Visible = false, ScaleType = Enum.ScaleType.Fit, ZIndex = 10 }, cursorGui)
	local url = nil
	local menuOpen = false
	pcall(function()
		GuiService.MenuOpened:Connect(function()
			menuOpen = true
		end)
		GuiService.MenuClosed:Connect(function()
			menuOpen = false
		end)
	end)
	registerArt("mouseIcon", function(u)
		url = u
		moonCursor.Image = u or ""
		local ok = pcall(function()
			UserInputService.MouseIcon = u or ""
		end)
		if u and ok then
			print("[MochiMoon] Moon cursor on (UserInputService.MouseIcon set, drawn " .. CURSOR_SIZE .. " px)")
		end
	end)
	local function usingMouse()
		local last = UserInputService:GetLastInputType()
		if last == Enum.UserInputType.Touch or string.sub(last.Name, 1, 7) == "Gamepad" then
			return false
		end
		return UserInputService.MouseEnabled
	end
	local shownLast = nil
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local ok = pcall(function()
			local on = url ~= nil and not menuOpen and usingMouse()
			if on ~= shownLast then
				shownLast = on
				-- while our small moon shows, the big system one is hidden;
				-- when it doesn't (Esc menu), the plain cursor comes back, not a 128 px moon
				UserInputService.MouseIcon = on and url or ""
				UserInputService.MouseIconEnabled = not on
				moonCursor.Visible = on
			end
			if on then
				local at = UserInputService:GetMouseLocation()
				moonCursor.Position = UDim2.fromOffset(at.X, at.Y)
			end
		end)
		if not ok then
			connection:Disconnect()
			moonCursor.Visible = false
			pcall(function()
				UserInputService.MouseIconEnabled = true
			end)
			warn("[MochiMoon] Moon cursor stopped; using the normal cursor")
		end
	end)
end)

---------------------------------------------------------------------
-- Effects from the server
---------------------------------------------------------------------

local function handleEffectNow(name, arg)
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
		local card = type(arg) == "table" and arg or { title = tostring(arg) }
		showEndingCard(card)
	elseif name == "lighting" then
		setMood(arg)
	elseif name == "flicker" then
		flicker()
	elseif name == "whisper" then
		showPopup(arg, "whisper")
	elseif name == "read" and Hands.read then
		Hands.read(arg)
	elseif name == "eat" and Hands.eat then
		Hands.eat(arg)
	elseif name == "koiFeed" and Hands.feed then
		Hands.feed()
	elseif name == "popup" then
		showPopup(arg)
	elseif name == "music" then
		playMusic(arg)
	elseif name == "loading" then
		closeTitle(false)
		setLobbyMenu(false)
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
		setLobbyPetals(arg)
	elseif name == "hidePetal" then
		hidePetal(arg)
	elseif name == "hands" then
		if type(arg) == "table" then
			Hands.play(arg.action, arg)
		end
	elseif name == "rewards" then
		openRewards(arg)
	elseif name == "rewardsDot" then
		rewardsDot.Visible = arg == true
	elseif name == "profileData" then
		if wantedProfile == "endings" then
			openEndings(arg)
		else
			openProfile(arg)
		end
	elseif name == "leaderboard" then
		leaderboard.data = arg or {}
		drawLeaderboard()
	elseif name == "donate" then
		openDonate(arg)
	elseif name == "arcade" then
		startArcade(arg)
	end
end

local QUIET_EFFECTS = { petals = true, leaderboard = true, rewardsDot = true, music = true, lighting = true, popup = true }
handleEffect = function(name, arg)
	if not QUIET_EFFECTS[name] then
		print("[MochiMoon] screen got: " .. tostring(name))
	end
	local ok, err = pcall(handleEffectNow, name, arg)
	if not ok then
		warn("[MochiMoon] couldn't show \"" .. tostring(name) .. "\": " .. tostring(err))
	end
end

-- Show the title screen straight away
runSection("Open the title screen", function()
	openTitle()
end)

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
	remotes.Profile.OnClientEvent:Connect(function(info)
		if type(info) == "table" and type(info.settings) == "table" then
			for key, value in pairs(info.settings) do
				settings[key] = value
			end
			applySettings()
		end
	end)
	remotes.Effect.OnClientEvent:Connect(handleEffect)
	print("[MochiMoon] Screen UI connected to the server")
end)
