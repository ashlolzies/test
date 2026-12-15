--[[
	Build  (helper functions for making parts and props)
	Used by CafeWorld and Lobby.
]]

local Build = {}

local M = Enum.Material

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
		Font = options.font or Enum.Font.FredokaOne,
		TextColor3 = options.color or Color3.fromRGB(90, 60, 70),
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
	local gui = Build.make("BillboardGui", {
		Size = UDim2.fromOffset(width or 220, height or 50),
		StudsOffset = Vector3.new(0, offsetY or 3, 0),
		MaxDistance = 90,
	}, part)
	return Build.make("TextLabel", {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.25,
		TextStrokeColor3 = Color3.fromRGB(200, 90, 130),
	}, gui)
end

function Build.prompt(part, actionText, objectText, hold, distance)
	return Build.make("ProximityPrompt", {
		ActionText = actionText,
		ObjectText = objectText or "",
		HoldDuration = hold or 0,
		MaxActivationDistance = distance or 10,
		RequiresLineOfSight = false,
	}, part)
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
	Build.light(body, 0.9, 14, Color3.fromRGB(255, 170, 130))
	return lantern
end

-- Japanese stone lantern (tōrō)
function Build.stoneLantern(parent, ground)
	local stone = Color3.fromRGB(165, 160, 155)
	local lantern = Build.make("Model", { Name = "StoneLantern" }, parent)
	Build.part(lantern, "Base", Vector3.new(2.4, 0.8, 2.4), ground + Vector3.new(0, 0.4, 0), stone, M.Slate)
	Build.cylinder(lantern, "Post", 2.6, 1, ground + Vector3.new(0, 0.8, 0), stone, M.Slate)
	Build.part(lantern, "Platform", Vector3.new(2.2, 0.5, 2.2), ground + Vector3.new(0, 3.65, 0), stone, M.Slate)
	local light = Build.part(lantern, "Light", Vector3.new(1.4, 1.4, 1.4), ground + Vector3.new(0, 4.6, 0), Color3.fromRGB(255, 210, 150), M.Neon)
	Build.light(light, 1, 14, Color3.fromRGB(255, 190, 130))
	Build.part(lantern, "Roof", Vector3.new(3, 0.6, 3), ground + Vector3.new(0, 5.6, 0), stone, M.Slate)
	Build.ball(lantern, "Top", 0.9, ground + Vector3.new(0, 6.2, 0), stone, M.Slate)
	return lantern
end

function Build.torii(parent, center, width, height)
	local red = Color3.fromRGB(205, 45, 40)
	local torii = Build.make("Model", { Name = "Torii" }, parent)
	local half = width / 2
	for _, x in ipairs({ -half, half }) do
		Build.cylinder(torii, "Pillar", height, 1.6, center + Vector3.new(x, 0, 0), red, M.SmoothPlastic)
		Build.cylinder(torii, "Foot", 1, 2, center + Vector3.new(x, 0, 0), Color3.fromRGB(30, 30, 30), M.SmoothPlastic)
	end
	Build.part(torii, "Kasagi", Vector3.new(width + 6, 1.2, 2.2), center + Vector3.new(0, height + 1.1, 0), Color3.fromRGB(35, 30, 30))
	Build.part(torii, "Shimaki", Vector3.new(width + 4, 1, 1.8), center + Vector3.new(0, height, 0), red)
	Build.part(torii, "Nuki", Vector3.new(width + 2, 0.8, 1.1), center + Vector3.new(0, height - 3.5, 0), red)
	local plaque = Build.part(torii, "Plaque", Vector3.new(2.4, 2.4, 0.4), center + Vector3.new(0, height - 1.75, 0), Color3.fromRGB(35, 30, 30))
	Build.sign(plaque, "桜", Enum.NormalId.Back, { color = Color3.fromRGB(240, 200, 120) })
	Build.sign(plaque, "桜", Enum.NormalId.Front, { color = Color3.fromRGB(240, 200, 120) })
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
		Material = M.Fabric,
		TopSurface = Enum.SurfaceType.Smooth,
	}, chair)
	Build.part(chair, "Back", Vector3.new(2.2, 2.2, 0.3), cf * CFrame.new(0, 3.2, 1), color, M.SmoothPlastic)
	local gold = Color3.fromRGB(215, 180, 120)
	for _, x in ipairs({ -0.85, 0.85 }) do
		for _, z in ipairs({ -0.85, 0.85 }) do
			Build.part(chair, "Leg", Vector3.new(0.22, 1.7, 0.22), cf * CFrame.new(x, 0.85, z), gold, M.Metal)
		end
	end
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

return Build
