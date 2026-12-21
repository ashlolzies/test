--[[
	Build  (helper functions for making parts and props)
	Used by CafeWorld and Lobby.
]]

local Build = {}

local M = Enum.Material

-- Fonts used for everything in the world
-- One rounded font family for the whole game (the same one as the on-screen text),
-- just in different weights so signs still feel different from each other.
local NUNITO = Font.fromEnum(Enum.Font.Nunito).Family
Build.SERIF = Font.new(NUNITO, Enum.FontWeight.Heavy) -- big signs and titles
Build.SOFT = Font.new(NUNITO, Enum.FontWeight.Bold) -- labels
Build.HAND = Font.new(NUNITO, Enum.FontWeight.SemiBold) -- notes and handwriting
-- World signs, stall names, billboards, banners and floating name tags use ONE font.
-- GameServer sets this from Config.FONTS.signs before anything is built.
Build.SIGN_FONT = Font.fromEnum(Enum.Font.PatrickHand)
Build.SIGN_INK = Color3.fromRGB(88, 58, 44) -- dark warm brown, no outline
Build.SIGN_INK_LIGHT = Color3.fromRGB(252, 240, 222) -- for the rare dark board

function Build.make(className, props, parent)
	local inst = Instance.new(className)
	if props then
		for key, value in pairs(props) do
			inst[key] = value
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

-- `where` can be a Vector3 (position) or a CFrame (position + rotation)
function Build.part(parent, name, size, where, color, material, extra)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Color = color or Color3.new(1, 1, 1)
	part.Material = material or M.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if extra and extra.Shape then
		part.Shape = extra.Shape
		part.Size = size
	end
	if typeof(where) == "CFrame" then
		part.CFrame = where
	else
		part.Position = where
	end
	if extra then
		for key, value in pairs(extra) do
			if key ~= "Shape" then
				part[key] = value
			end
		end
	end
	part.Parent = parent
	return part
end

function Build.ball(parent, name, diameter, position, color, material, extra)
	extra = extra or {}
	extra.Shape = Enum.PartType.Ball
	return Build.part(parent, name, Vector3.new(diameter, diameter, diameter), position, color, material, extra)
end

-- A standing cylinder. `bottom` is the point at the bottom center.
function Build.cylinder(parent, name, height, diameter, bottom, color, material, extra)
	extra = extra or {}
	extra.Shape = Enum.PartType.Cylinder
	local cf = CFrame.new(bottom + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	return Build.part(parent, name, Vector3.new(height, diameter, diameter), cf, color, material, extra)
end

function Build.sign(part, text, face, options)
	options = options or {}
	local gui = Build.make("SurfaceGui", {
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50,
		LightInfluence = options.lightInfluence or 1,
	}, part)
	local label = Build.make("TextLabel", {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = options.bg or Color3.new(1, 1, 1),
		BackgroundTransparency = options.bg and 0 or 1,
		Text = text,
		TextScaled = true,
		FontFace = Build.SIGN_FONT,
		TextColor3 = options.onDark and Build.SIGN_INK_LIGHT or Build.SIGN_INK,
	}, gui)
	Build.make("UIPadding", {
		PaddingLeft = UDim.new(0.05, 0),
		PaddingRight = UDim.new(0.05, 0),
		PaddingTop = UDim.new(0.08, 0),
		PaddingBottom = UDim.new(0.08, 0),
	}, label)
	return label
end

-- Floating text above a part
function Build.label(part, text, offsetY, width, height)
	-- AlwaysOnTop = false: walls and counters in front of it hide it
	local gui = Build.make("BillboardGui", {
		Size = UDim2.fromOffset(width or 220, height or 50),
		StudsOffset = Vector3.new(0, offsetY or 3, 0),
		MaxDistance = 60,
		AlwaysOnTop = false,
		LightInfluence = 0.3,
	}, part)
	local label = Build.make("TextLabel", {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(250, 242, 228),
		BackgroundTransparency = 0.12,
		Text = text,
		TextScaled = true,
		FontFace = Build.SIGN_FONT,
		TextColor3 = Build.SIGN_INK,
	}, gui)
	Build.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, label)
	Build.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, label)
	return label
end

function Build.prompt(part, actionText, objectText, hold, distance, seeThrough)
	-- RequiresLineOfSight: the "E" prompt does not show through walls and counters
	local prompt = Build.make("ProximityPrompt", {
		ActionText = actionText,
		ObjectText = objectText or "",
		HoldDuration = hold or 0,
		MaxActivationDistance = distance or 10,
		RequiresLineOfSight = not seeThrough,
	}, part)
	-- every E press shows up in the Output window, so you can see the server got it
	prompt.Triggered:Connect(function(player)
		print("[MochiMoon] E pressed: " .. prompt.ActionText .. " (" .. prompt.ObjectText .. ") by " .. player.Name)
	end)
	return prompt
end

function Build.light(part, brightness, range, color, shadows)
	return Build.make("PointLight", {
		Brightness = brightness or 1,
		Range = range or 16,
		Color = color or Color3.fromRGB(255, 214, 170),
		Shadows = shadows == true,
	}, part)
end

---------------------------------------------------------------------
-- Props
---------------------------------------------------------------------

local SAKURA = {
	Color3.fromRGB(255, 183, 206),
	Color3.fromRGB(255, 204, 222),
	Color3.fromRGB(248, 168, 198),
	Color3.fromRGB(255, 218, 232),
}

function Build.sakuraTree(parent, ground, scale, seed)
	scale = scale or 1
	local rng = Random.new(seed or math.floor(ground.X * 7 + ground.Z * 13))
	local tree = Build.make("Model", { Name = "SakuraTree" }, parent)
	local trunkColor = Color3.fromRGB(110, 78, 66)
	local height = 9 * scale
	Build.cylinder(tree, "Trunk", height, 1.6 * scale, ground, trunkColor, M.Wood)
	-- branches
	for i = 1, 3 do
		local angle = (i / 3) * math.pi * 2 + rng:NextNumber(0, 1)
		local dir = Vector3.new(math.cos(angle), 0.9, math.sin(angle)).Unit
		local start = ground + Vector3.new(0, height * 0.75, 0)
		local length = 4.5 * scale
		Build.part(tree, "Branch", Vector3.new(0.7 * scale, 0.7 * scale, length), CFrame.lookAt(start + dir * length / 2, start + dir * length), trunkColor, M.Wood)
	end
	-- fluffy pink canopy
	local top = ground + Vector3.new(0, height + 1.5 * scale, 0)
	local first
	for i = 1, 8 do
		local offset = Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-1.5, 2.5), rng:NextNumber(-5, 5)) * scale
		local ball = Build.ball(tree, "Blossom", rng:NextNumber(5, 8) * scale, top + offset, SAKURA[rng:NextInteger(1, #SAKURA)], M.LeafyGrass, { CanCollide = false, CastShadow = true })
		first = first or ball
	end
	-- falling petals
	Build.make("ParticleEmitter", {
		Color = ColorSequence.new(Color3.fromRGB(255, 190, 214)),
		Size = NumberSequence.new(0.35 * scale),
		Lifetime = NumberRange.new(6, 9),
		Rate = 3,
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0.6, -1.4, 0.3),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-90, 90),
		LightInfluence = 1,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	}, first)
	return tree
end

function Build.paperLantern(parent, position, color)
	local lantern = Build.make("Model", { Name = "PaperLantern" }, parent)
	Build.cylinder(lantern, "Cap", 0.3, 1.2, position + Vector3.new(0, 1.1, 0), Color3.fromRGB(40, 30, 30), M.Wood)
	local body = Build.ball(lantern, "Body", 2, position + Vector3.new(0, 0.1, 0), color or Color3.fromRGB(235, 70, 70), M.Neon, { CanCollide = false, Transparency = 0.1 })
	Build.cylinder(lantern, "Bottom", 0.3, 1.2, position + Vector3.new(0, -1.1, 0), Color3.fromRGB(40, 30, 30), M.Wood)
	Build.light(body, 1, 16, Color3.fromRGB(255, 218, 186)) -- warm white, so the grey paths stay grey at night
	return lantern
end

-- Japanese stone lantern (tōrō)
function Build.stoneLantern(parent, ground)
	-- every piece sits exactly on the one below (no gaps, nothing floating)
	local stone = Color3.fromRGB(165, 160, 155)
	local lantern = Build.make("Model", { Name = "StoneLantern" }, parent)
	local up = function(y)
		return ground + Vector3.new(0, y, 0)
	end
	Build.part(lantern, "Base", Vector3.new(2.6, 0.6, 2.6), up(0.3), stone, M.Slate)
	Build.cylinder(lantern, "Post", 2.4, 1.1, up(0.6), stone, M.Slate)
	Build.part(lantern, "Platform", Vector3.new(2.4, 0.4, 2.4), up(3.2), stone, M.Slate)
	-- the firebox: a warm paper box between four little stone posts
	local paper = Build.part(lantern, "PaperBox", Vector3.new(1.4, 1.4, 1.4), up(4.1), Color3.fromRGB(255, 226, 186), M.SmoothPlastic, { CastShadow = false })
	Build.light(paper, 1, 16, Color3.fromRGB(255, 222, 192))
	for _, x in ipairs({ -0.85, 0.85 }) do
		for _, z in ipairs({ -0.85, 0.85 }) do
			Build.part(lantern, "Corner", Vector3.new(0.35, 1.4, 0.35), up(4.1) + Vector3.new(x, 0, z), stone, M.Slate)
		end
	end
	Build.part(lantern, "Roof", Vector3.new(3.2, 0.5, 3.2), up(5.05), stone, M.Slate)
	Build.part(lantern, "RoofTop", Vector3.new(2.2, 0.4, 2.2), up(5.5), stone, M.Slate)
	Build.ball(lantern, "Top", 0.8, up(6.05), stone, M.Slate)
	return lantern
end

function Build.torii(parent, center, width, height, label)
	-- A wooden gate in the game's warm wood colours (no writing unless you give it a label)
	local wood = Color3.fromRGB(150, 104, 74)
	local dark = Color3.fromRGB(96, 66, 52)
	local torii = Build.make("Model", { Name = "Gate" }, parent)
	local half = width / 2
	for _, x in ipairs({ -half, half }) do
		Build.cylinder(torii, "Pillar", height, 1.4, center + Vector3.new(x, 0, 0), wood, M.Wood)
		Build.cylinder(torii, "Foot", 0.8, 1.9, center + Vector3.new(x, 0, 0), Color3.fromRGB(190, 180, 170), M.Slate)
	end
	Build.part(torii, "TopBeam", Vector3.new(width + 5, 1.1, 2), center + Vector3.new(0, height + 1.05, 0), dark, M.Wood)
	Build.part(torii, "UnderBeam", Vector3.new(width + 3.4, 0.8, 1.6), center + Vector3.new(0, height, 0), wood, M.Wood)
	Build.part(torii, "CrossBeam", Vector3.new(width + 1.6, 0.7, 1), center + Vector3.new(0, height - 3.4, 0), wood, M.Wood)
	if label then
		local plaque = Build.part(torii, "Plaque", Vector3.new(math.min(width - 2, 9), 1.8, 0.3), center + Vector3.new(0, height - 1.7, 0), Color3.fromRGB(255, 246, 235), M.Wood)
		Build.sign(plaque, label, Enum.NormalId.Back, { font = Build.SOFT, color = Color3.fromRGB(120, 70, 80) })
		Build.sign(plaque, label, Enum.NormalId.Front, { font = Build.SOFT, color = Color3.fromRGB(120, 70, 80) })
	end
	return torii
end

-- A chair you can actually sit in. cf faces toward the table.
function Build.chair(parent, cf, color)
	local chair = Build.make("Model", { Name = "Chair" }, parent)
	local seat = Build.make("Seat", {
		Name = "Seat",
		Anchored = true,
		Size = Vector3.new(2.2, 0.4, 2.2),
		CFrame = cf * CFrame.new(0, 1.9, 0),
		Color = color,
		Material = M.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth,
	}, chair)
	Build.part(chair, "Back", Vector3.new(2.2, 2.2, 0.3), cf * CFrame.new(0, 3.2, 1), color, M.SmoothPlastic)
	local gold = Color3.fromRGB(215, 180, 120)
	for _, x in ipairs({ -0.85, 0.85 }) do
		for _, z in ipairs({ -0.85, 0.85 }) do
			Build.part(chair, "Leg", Vector3.new(0.22, 1.7, 0.22), cf * CFrame.new(x, 0.85, z), gold, M.Metal)
		end
	end
	print(string.format("[MochiMoon] Seat check (chair in %s): floor %.2f, seat top %.2f", parent and parent.Name or "?", cf.Position.Y, seat.Position.Y + seat.Size.Y / 2))
	return chair, seat
end

function Build.roundTable(parent, ground, topColor)
	local tbl = Build.make("Model", { Name = "Table" }, parent)
	local gold = Color3.fromRGB(215, 180, 120)
	Build.cylinder(tbl, "Base", 0.2, 2.4, ground, gold, M.Metal)
	Build.cylinder(tbl, "Pole", 3.1, 0.5, ground + Vector3.new(0, 0.2, 0), gold, M.Metal)
	Build.cylinder(tbl, "Top", 0.3, 5, ground + Vector3.new(0, 3.3, 0), topColor or Color3.fromRGB(250, 248, 245), M.Marble)
	return tbl
end

function Build.cake(parent, bottom, scale, frosting)
	scale = scale or 1
	local cake = Build.make("Model", { Name = "Cake" }, parent)
	Build.cylinder(cake, "Plate", 0.1 * scale, 2.4 * scale, bottom, Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
	Build.cylinder(cake, "Layer1", 0.9 * scale, 2 * scale, bottom + Vector3.new(0, 0.1 * scale, 0), Color3.fromRGB(255, 245, 230), M.SmoothPlastic, { CanCollide = false })
	Build.cylinder(cake, "Layer2", 0.7 * scale, 1.4 * scale, bottom + Vector3.new(0, 1 * scale, 0), frosting or Color3.fromRGB(255, 190, 210), M.SmoothPlastic, { CanCollide = false })
	Build.ball(cake, "Strawberry", 0.45 * scale, bottom + Vector3.new(0, 1.9 * scale, 0), Color3.fromRGB(230, 50, 70), M.SmoothPlastic, { CanCollide = false })
	return cake
end

function Build.cup(parent, bottom, color)
	local cup = Build.cylinder(parent, "Cup", 0.6, 0.6, bottom, color or Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
	Build.cylinder(parent, "Saucer", 0.08, 0.95, bottom - Vector3.new(0, 0.05, 0), color or Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
	return cup
end

function Build.plant(parent, ground, size)
	size = size or 1
	local plant = Build.make("Model", { Name = "Plant" }, parent)
	Build.cylinder(plant, "Pot", 1.6 * size, 1.8 * size, ground, Color3.fromRGB(240, 235, 228), M.SmoothPlastic)
	Build.ball(plant, "Leaves", 2.8 * size, ground + Vector3.new(0, 2.6 * size, 0), Color3.fromRGB(120, 190, 120), M.LeafyGrass, { CanCollide = false })
	Build.ball(plant, "Leaves2", 2 * size, ground + Vector3.new(0.6 * size, 3.5 * size, 0.3 * size), Color3.fromRGB(140, 205, 130), M.LeafyGrass, { CanCollide = false })
	return plant
end

-- Invisible wall so players can't walk off the map
function Build.boundary(parent, size, position)
	return Build.part(parent, "Boundary", size, position, Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CastShadow = false })
end

---------------------------------------------------------------------
-- Signs, stalls and festival decorations
---------------------------------------------------------------------

-- A chalkboard menu in a wooden frame. `face` is the side people look at.
function Build.chalkboard(parent, size, cf, title, body, face)
	local board = Build.make("Model", { Name = "Chalkboard" }, parent)
	Build.part(board, "Frame", size + Vector3.new(0.4, 0.4, 0), cf, Color3.fromRGB(120, 85, 62), M.Wood)
	local slate = Build.part(board, "Slate", size, cf * CFrame.new(0, 0, face == Enum.NormalId.Front and -0.06 or 0.06), Color3.fromRGB(42, 52, 48), M.Slate)
	slate.Size = Vector3.new(size.X, size.Y, size.Z + 0.1)
	local gui = Build.make("SurfaceGui", { Face = face or Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50 }, slate)
	local titleLabel = Build.make("TextLabel", {
		Name = "Title", Size = UDim2.fromScale(0.9, 0.3), Position = UDim2.fromScale(0.05, 0.05),
		BackgroundTransparency = 1, Text = title, TextScaled = true, FontFace = Build.HAND,
		TextColor3 = Color3.fromRGB(255, 205, 220),
	}, gui)
	local bodyLabel = Build.make("TextLabel", {
		Name = "Body", Size = UDim2.fromScale(0.9, 0.58), Position = UDim2.fromScale(0.05, 0.37),
		BackgroundTransparency = 1, Text = body, TextScaled = true, FontFace = Build.HAND,
		TextColor3 = Color3.fromRGB(240, 236, 225),
	}, gui)
	return board, titleLabel, bodyLabel
end

-- A polaroid with a little silhouette drawn on it. scribbled = face crossed out in pink.
function Build.polaroid(part, face, tint, scribbled)
	local gui = Build.make("SurfaceGui", { Face = face, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60 }, part)
	local paper = Build.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(252, 250, 244), BorderSizePixel = 0 }, gui)
	local photo = Build.make("Frame", { Size = UDim2.fromScale(0.84, 0.66), Position = UDim2.fromScale(0.08, 0.07), BackgroundColor3 = tint, BorderSizePixel = 0, ClipsDescendants = true }, paper)
	local shade = Color3.fromRGB(70, 52, 60)
	local head = Build.make("Frame", { Size = UDim2.fromScale(0.36, 0.42), Position = UDim2.fromScale(0.32, 0.18), BackgroundColor3 = shade, BorderSizePixel = 0 }, photo)
	Build.make("UICorner", { CornerRadius = UDim.new(1, 0) }, head)
	local shoulders = Build.make("Frame", { Size = UDim2.fromScale(0.8, 0.5), Position = UDim2.fromScale(0.1, 0.66), BackgroundColor3 = shade, BorderSizePixel = 0 }, photo)
	Build.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, shoulders)
	if scribbled then
		for i = 1, 7 do
			Build.make("Frame", {
				Size = UDim2.fromScale(0.55, 0.035), Position = UDim2.fromScale(0.22 + (i % 3) * 0.02, 0.2 + i * 0.045),
				Rotation = (i % 2 == 0) and 28 or -22, BackgroundColor3 = Color3.fromRGB(255, 105, 160), BorderSizePixel = 0,
			}, photo)
		end
	end
	return gui
end

-- A market stall facing the direction of `cf`'s LookVector.
function Build.stall(parent, cf, width, name, clothA, clothB)
	local stall = Build.make("Model", { Name = "Stall_" .. name }, parent)
	local wood = Color3.fromRGB(140, 98, 70)
	local counter = Build.part(stall, "Counter", Vector3.new(width, 3.4, 2.6), cf * CFrame.new(0, 1.7, 0), wood, M.WoodPlanks)
	Build.part(stall, "CounterTop", Vector3.new(width + 0.4, 0.3, 3), cf * CFrame.new(0, 3.55, 0), Color3.fromRGB(225, 200, 170), M.Wood)
	for _, x in ipairs({ -width / 2, width / 2 }) do
		for _, z in ipairs({ -3.4, 1.1 }) do
			Build.part(stall, "Post", Vector3.new(0.5, 9, 0.5), cf * CFrame.new(x, 4.5, z), Color3.fromRGB(95, 65, 50), M.Wood)
		end
	end
	local strips = math.max(4, math.floor(width / 1.6))
	for i = 0, strips - 1 do
		local x = -width / 2 + (i + 0.5) * (width / strips)
		Build.part(stall, "Roof", Vector3.new(width / strips, 0.2, 6), cf * CFrame.new(x, 9.2, -1.2) * CFrame.Angles(math.rad(-14), 0, 0), (i % 2 == 0) and clothA or clothB, M.SmoothPlastic)
	end
	local signPart = Build.part(stall, "Sign", Vector3.new(width * 0.7, 1.6, 0.25), cf * CFrame.new(0, 8, 1.4), Color3.fromRGB(232, 210, 178), M.Wood)
	Build.sign(signPart, name, Enum.NormalId.Front, { color = Color3.fromRGB(255, 236, 210) })
	Build.sign(signPart, name, Enum.NormalId.Back, { color = Color3.fromRGB(255, 236, 210) })
	Build.paperLantern(stall, (cf * CFrame.new(width / 2 - 0.6, 6.4, 1.4)).Position, Color3.fromRGB(255, 150, 160))
	return stall, counter
end

-- A string of small lanterns hanging between two points
function Build.lanternString(parent, a, b, count, colors)
	local line = Build.make("Model", { Name = "LanternString" }, parent)
	local points = {}
	for i = 0, count + 1 do
		local t = i / (count + 1)
		local sag = math.sin(t * math.pi) * 2.2
		table.insert(points, a:Lerp(b, t) - Vector3.new(0, sag, 0))
	end
	for i = 1, #points - 1 do
		local p1, p2 = points[i], points[i + 1]
		Build.part(line, "Rope", Vector3.new(0.08, 0.08, (p2 - p1).Magnitude), CFrame.lookAt((p1 + p2) / 2, p2), Color3.fromRGB(50, 40, 40), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
	end
	for i = 2, #points - 1 do
		local color = colors[(i % #colors) + 1]
		local lantern = Build.ball(line, "Lantern", 1.3, points[i] - Vector3.new(0, 0.9, 0), color, M.Neon, { CanCollide = false, CastShadow = false, Transparency = 0.05 })
		if i % 3 == 0 then
			Build.light(lantern, 0.7, 12, color:Lerp(Color3.fromRGB(255, 220, 170), 0.5))
		end
	end
	return line
end

-- A tall festival banner (nobori)
function Build.nobori(parent, ground, color, options)
	-- A tall soft cloth banner on a wooden pole (no writing, just colour and a trim)
	options = options or {}
	local flag = Build.make("Model", { Name = "Banner" }, parent)
	local height = options.height or 11
	local wood = Color3.fromRGB(110, 76, 58)
	Build.cylinder(flag, "Pole", height, 0.25, ground, wood, M.Wood)
	local clothHeight = height - 4.5
	Build.part(flag, "Cloth", Vector3.new(1.8, clothHeight, 0.08), ground + Vector3.new(1, height - 0.6 - clothHeight / 2, 0), color, M.SmoothPlastic, { CanCollide = false })
	if options.trim then
		Build.part(flag, "TrimTop", Vector3.new(1.8, 0.45, 0.1), ground + Vector3.new(1, height - 0.82, 0), options.trim, M.SmoothPlastic, { CanCollide = false })
		Build.part(flag, "TrimBottom", Vector3.new(1.8, 0.3, 0.1), ground + Vector3.new(1, height - 0.6 - clothHeight + 0.15, 0), options.trim, M.SmoothPlastic, { CanCollide = false })
	end
	Build.part(flag, "CrossBar", Vector3.new(2, 0.12, 0.12), ground + Vector3.new(1, height - 0.55, 0), wood, M.Wood, { CanCollide = false })
	return flag
end

-- A picture on a surface. With an image ID it shows your picture; without one
-- it shows a grey placeholder box with its name, so you know what goes there.
function Build.artSurface(part, face, imageId, label, style)
	-- With an image ID it shows your picture. Without one it shows a stand-in
	-- in the game's own style: a warm wood frame, cream (or dark screen) inside,
	-- and soft brown writing. style = { title = "...", sub = "...", dark = true }
	style = style or {}
	local gui = Build.make("SurfaceGui", {
		Name = "Art",
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50,
		LightInfluence = 1,
	}, part)
	imageId = imageId and tostring(imageId):match("%d+") or nil -- "rbxassetid://123" or "123"
	if imageId and imageId ~= "" then
		Build.make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. imageId, ScaleType = Enum.ScaleType.Crop }, gui)
	else
		local frame = Build.make("Frame", { Name = "Placeholder_" .. label, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(150, 104, 74), BorderSizePixel = 0 }, gui)
		local inner = Build.make("Frame", { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), BorderSizePixel = 0,
			BackgroundColor3 = style.dark and Color3.fromRGB(70, 52, 44) or Color3.fromRGB(248, 238, 222) }, frame)
		Build.make("UICorner", { CornerRadius = UDim.new(0, 6) }, inner)
		local ink = style.dark and Color3.fromRGB(248, 232, 214) or Color3.fromRGB(110, 74, 58)
		-- style.top = true keeps the writing in the top part (room for something underneath)
		local titleH = style.top and 0.32 or (style.sub and 0.5 or 0.7)
		local titleY = style.top and 0.06 or (style.sub and 0.12 or 0.15)
		Build.make("TextLabel", { Size = UDim2.fromScale(0.9, titleH), Position = UDim2.fromScale(0.05, titleY), BackgroundTransparency = 1,
			Text = style.title or label, TextScaled = true, FontFace = Build.SOFT, TextColor3 = ink }, inner)
		if style.sub then
			Build.make("TextLabel", { Size = UDim2.fromScale(0.8, style.top and 0.16 or 0.2), Position = UDim2.fromScale(0.1, style.top and 0.42 or 0.66), BackgroundTransparency = 1,
				Text = style.sub, TextScaled = true, FontFace = Build.SOFT, TextColor3 = Color3.fromRGB(214, 160, 168) }, inner)
		end
	end
	return gui
end

-- Glowing fireflies floating inside an invisible box
function Build.fireflies(parent, size, position, rate)
	local area = Build.part(parent, "Fireflies", size, position, Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	Build.make("ParticleEmitter", {
		Color = ColorSequence.new(Color3.fromRGB(255, 240, 160)),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.8, 0.25), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(4, 7),
		Rate = rate or 6,
		Speed = NumberRange.new(0.3, 1),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 0.2, 0),
	}, area)
	return area
end

-- Rain falling inside an invisible box
function Build.rain(parent, size, position)
	local area = Build.part(parent, "Rain", size, position, Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	local emitter = Build.make("ParticleEmitter", {
		Name = "RainDrops",
		Enabled = false,
		Color = ColorSequence.new(Color3.fromRGB(200, 215, 235)),
		Size = NumberSequence.new(0.08),
		Squash = NumberSequence.new(3),
		Transparency = NumberSequence.new(0.45),
		Lifetime = NumberRange.new(1.2, 1.6),
		Rate = 400,
		Speed = NumberRange.new(55, 65),
		EmissionDirection = Enum.NormalId.Bottom,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
	}, area)
	return area, emitter
end

return Build
