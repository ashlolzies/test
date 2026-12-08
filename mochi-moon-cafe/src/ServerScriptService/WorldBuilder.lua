--[[
	WorldBuilder  (ModuleScript)
	Put in: ServerScriptService > WorldBuilder

	Builds a simple placeholder world when the game starts:
		- the café        (around 0, 0, 0)
		- the "bedroom"   (around 300, 0, 0)  <- the fake room under the café
		- the street      (around 600, 0, 0)  <- where you end up if you escape
	Everything goes in Workspace > MochiMoon. It's all plain blocks so you can
	test right away. Later you can replace pieces with your own builds.
]]

local WorldBuilder = {}

local PINK = Color3.fromRGB(255, 214, 224)
local CREAM = Color3.fromRGB(255, 244, 230)
local BROWN = Color3.fromRGB(170, 120, 95)
local MINT = Color3.fromRGB(190, 240, 220)
local LAVENDER = Color3.fromRGB(225, 210, 250)
local TEXT = Color3.fromRGB(90, 60, 70)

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

local function block(parent, name, size, position, color, extra)
	local part = make("Part", {
		Name = name,
		Size = size,
		Position = position,
		Color = color,
		Anchored = true,
		Material = Enum.Material.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	})
	if extra then
		for key, value in pairs(extra) do
			part[key] = value
		end
	end
	part.Parent = parent
	return part
end

-- Text painted on one face of a part
local function sign(part, text, face, background)
	local gui = make("SurfaceGui", {
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 40,
	}, part)
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = background or Color3.new(1, 1, 1),
		BackgroundTransparency = background and 0 or 1,
		Text = text,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = TEXT,
	}, gui)
	return gui
end

-- Text floating above a part
local function floatingLabel(part, text, offsetY)
	local gui = make("BillboardGui", {
		Size = UDim2.fromOffset(200, 50),
		StudsOffset = Vector3.new(0, offsetY or 3, 0),
		AlwaysOnTop = false,
		MaxDistance = 60,
	}, part)
	return make("TextLabel", {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3,
	}, gui)
end

local function prompt(part, actionText, objectText, holdDuration)
	return make("ProximityPrompt", {
		ActionText = actionText,
		ObjectText = objectText or "",
		HoldDuration = holdDuration or 0,
		MaxActivationDistance = 10,
		RequiresLineOfSight = false,
	}, part)
end

---------------------------------------------------------------------
-- NPCs (simple blocky characters, no Humanoid needed)
---------------------------------------------------------------------

-- position = spot on the ground. facing = direction the NPC looks.
function WorldBuilder.makeNPC(name, bodyColor, headColor, position, facing, parent)
	local model = make("Model", { Name = name })
	local look = CFrame.lookAt(Vector3.zero, facing or Vector3.new(0, 0, -1))

	local torso = block(model, "Torso", Vector3.new(3, 3, 1.5), Vector3.zero, bodyColor, { CanCollide = false })
	torso.CFrame = CFrame.new(position + Vector3.new(0, 3.5, 0)) * look
	local legs = block(model, "Legs", Vector3.new(2.6, 2, 1.4), Vector3.zero, bodyColor:Lerp(Color3.new(0, 0, 0), 0.35), { CanCollide = false })
	legs.CFrame = torso.CFrame * CFrame.new(0, -2.5, 0)
	local head = block(model, "Head", Vector3.new(2.4, 2.4, 2.4), Vector3.zero, headColor, { Shape = Enum.PartType.Ball, CanCollide = false })
	head.CFrame = torso.CFrame * CFrame.new(0, 2.7, 0)
	make("Decal", { Texture = "rbxasset://textures/face.png", Face = Enum.NormalId.Front }, head)

	model.PrimaryPart = torso

	local gui = make("BillboardGui", {
		Name = "Info",
		Size = UDim2.fromOffset(180, 70),
		StudsOffset = Vector3.new(0, 3, 0),
		MaxDistance = 80,
	}, head)
	make("TextLabel", {
		Name = "Bubble",
		Size = UDim2.fromScale(1, 0.6),
		BackgroundTransparency = 1,
		Text = "",
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.new(1, 1, 1),
	}, gui)
	make("TextLabel", {
		Name = "NameTag",
		Size = UDim2.fromScale(1, 0.4),
		Position = UDim2.fromScale(0, 0.6),
		BackgroundTransparency = 1,
		Text = name,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.4,
	}, gui)

	model.Parent = parent
	return model
end

function WorldBuilder.setBubble(npc, text)
	local head = npc:FindFirstChild("Head")
	local info = head and head:FindFirstChild("Info")
	if info then
		info.Bubble.Text = text or ""
	end
end

-- Slide an NPC to a ground position over `duration` seconds.
function WorldBuilder.walk(npc, groundPosition, duration)
	local start = npc:GetPivot()
	local target = groundPosition + Vector3.new(0, 3.5, 0)
	local direction = target - start.Position
	local goal
	if direction.Magnitude > 0.1 then
		goal = CFrame.lookAt(target, target + Vector3.new(direction.X, 0, direction.Z))
	else
		goal = start
	end
	local elapsed = 0
	while elapsed < duration and npc.Parent do
		elapsed += task.wait()
		npc:PivotTo(start:Lerp(goal, math.min(elapsed / duration, 1)))
	end
	if npc.Parent then
		npc:PivotTo(goal)
	end
end

-- Turn an NPC to face a direction without moving it.
function WorldBuilder.face(npc, direction)
	local pos = npc:GetPivot().Position
	npc:PivotTo(CFrame.lookAt(pos, pos + direction))
end

---------------------------------------------------------------------
-- The café
---------------------------------------------------------------------

local function buildCafe(root, StoryData)
	local cafe = make("Folder", { Name = "Cafe" }, root)
	local refs = { stations = {}, shop = {} }

	block(cafe, "Floor", Vector3.new(60, 1, 40), Vector3.new(0, -0.5, 0), PINK)
	block(cafe, "BackWall", Vector3.new(60, 14, 1), Vector3.new(0, 7, -20.5), CREAM)
	block(cafe, "LeftWall", Vector3.new(1, 14, 40), Vector3.new(-30.5, 7, 0), CREAM)
	block(cafe, "RightWall", Vector3.new(1, 14, 40), Vector3.new(30.5, 7, 0), CREAM)
	block(cafe, "FrontWallL", Vector3.new(26, 14, 1), Vector3.new(-17, 7, 20.5), CREAM)
	block(cafe, "FrontWallR", Vector3.new(26, 14, 1), Vector3.new(17, 7, 20.5), CREAM)
	block(cafe, "DoorFrame", Vector3.new(8, 4, 1), Vector3.new(0, 12, 20.5), CREAM)

	local nameSign = block(cafe, "CafeSign", Vector3.new(24, 4, 0.5), Vector3.new(0, 11, -19.75), CREAM)
	sign(nameSign, "🌙 Mochi Moon Café ☕", Enum.NormalId.Back)

	-- Counter
	local counter = block(cafe, "Counter", Vector3.new(20, 4, 3), Vector3.new(0, 2, -8), BROWN)
	block(cafe, "CounterTop", Vector3.new(20.4, 0.4, 3.4), Vector3.new(0, 4.2, -8), CREAM)
	refs.counterPrompt = prompt(counter, "Serve order", "Counter")
	refs.customerSpot = Vector3.new(0, 0, -4)
	refs.customerDoor = Vector3.new(0, 0, 19)

	-- Stations behind the counter
	local stationLayout = {
		{ item = "Latte", name = "Espresso", pos = Vector3.new(-8, 2, -17.5), size = Vector3.new(4, 4, 3), color = Color3.fromRGB(90, 80, 85), label = "☕ Espresso" },
		{ item = "StrawberryMilk", name = "Fridge", pos = Vector3.new(0, 3, -17.5), size = Vector3.new(4, 6, 3), color = Color3.fromRGB(255, 235, 240), label = "🍓 Fridge" },
		{ item = "Mochi", name = "MochiTray", pos = Vector3.new(8, 2, -17.5), size = Vector3.new(4, 4, 3), color = MINT, label = "🍡 Mochi" },
	}
	for _, s in ipairs(stationLayout) do
		local part = block(cafe, s.name, s.size, s.pos, s.color)
		floatingLabel(part, s.label, s.size.Y / 2 + 1)
		local info = StoryData.Menu[s.item]
		refs.stations[s.item] = { part = part, prompt = prompt(part, "Make " .. info.label, s.label, 1.2) }
	end

	-- Theo stands behind the counter
	refs.theo = WorldBuilder.makeNPC("Theo ☕", Color3.fromRGB(255, 160, 185), Color3.fromRGB(255, 220, 190), Vector3.new(14, 0, -13), Vector3.new(0, 0, 1), cafe)

	-- Shop pads along the right wall
	for i, upgrade in ipairs(StoryData.Upgrades) do
		local pad = block(cafe, "Shop_" .. upgrade.id, Vector3.new(6, 0.4, 6), Vector3.new(25, 0.2, -10 + (i - 1) * 9), Color3.fromRGB(255, 190, 210), { Material = Enum.Material.Neon })
		local label = floatingLabel(pad, upgrade.name .. "\n" .. upgrade.cost .. " coins — " .. upgrade.desc, 3)
		label.Parent.Size = UDim2.fromOffset(240, 70)
		refs.shop[upgrade.id] = { pad = pad, prompt = prompt(pad, "Buy (" .. upgrade.cost .. " coins)", upgrade.name), label = label }
	end

	-- Photo wall (clue)
	local photos = block(cafe, "PhotoWall", Vector3.new(0.4, 6, 12), Vector3.new(-29.8, 7, 0), CREAM)
	sign(photos, "📸 Employee of the Month 📸\n🙂 🙂 🙂 🙂 🙂", Enum.NormalId.Right, Color3.fromRGB(255, 250, 240))
	refs.photosPrompt = prompt(photos, "Look", "Photo Wall")

	-- Locker + camera (clues)
	local locker = block(cafe, "Locker", Vector3.new(4, 8, 3), Vector3.new(-24, 4, -18.5), Color3.fromRGB(170, 190, 230))
	floatingLabel(locker, "Your Locker", 5)
	refs.lockerPrompt = prompt(locker, "Open", "Locker")

	local camera = block(cafe, "Camera", Vector3.new(1.2, 1.2, 2), Vector3.new(-16, 12, -19.5), Color3.fromRGB(30, 30, 30))
	camera.CFrame = CFrame.lookAt(camera.Position, locker.Position)
	block(cafe, "CameraLight", Vector3.new(0.3, 0.3, 0.3), camera.Position + Vector3.new(0, 0.8, 0), Color3.fromRGB(255, 0, 0), { Material = Enum.Material.Neon, CanCollide = false })
	refs.cameraPrompt = prompt(camera, "Look", "Camera")
	refs.cameraPrompt.MaxActivationDistance = 16

	-- Tables
	for _, pos in ipairs({ Vector3.new(-16, 0, 8), Vector3.new(-6, 0, 12), Vector3.new(12, 0, 10) }) do
		local top = block(cafe, "TableTop", Vector3.new(0.4, 5, 5), Vector3.zero, CREAM, { Shape = Enum.PartType.Cylinder })
		top.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		block(cafe, "TableLeg", Vector3.new(0.6, 3, 0.6), pos + Vector3.new(0, 1.5, 0), BROWN)
	end

	-- Decor (hidden until you buy Cute Decor)
	local decor = make("Folder", { Name = "Decor" }, cafe)
	for x = -26, 26, 4 do
		block(decor, "FairyLight", Vector3.new(0.8, 0.8, 0.8), Vector3.new(x, 13, -19.6), Color3.fromRGB(255, 150, 200), { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, CanCollide = false })
	end
	for _, x in ipairs({ -6, 6 }) do
		block(decor, "Pot", Vector3.new(2, 2, 2), Vector3.new(x, 1, 18), BROWN)
		block(decor, "Plant", Vector3.new(3, 3, 3), Vector3.new(x, 3.5, 18), Color3.fromRGB(140, 210, 150), { Shape = Enum.PartType.Ball })
	end
	local heart = block(decor, "HeartSign", Vector3.new(8, 4, 0.4), Vector3.new(-18, 8, -19.8), PINK)
	sign(heart, "💖 thank u for visiting 💖", Enum.NormalId.Back)
	refs.decor = decor

	make("SpawnLocation", {
		Name = "CafeSpawn",
		Size = Vector3.new(6, 1, 6),
		Position = Vector3.new(0, 0.5, 10),
		Anchored = true,
		Neutral = true,
		Color = PINK,
		Material = Enum.Material.SmoothPlastic,
		Duration = 0,
	}, cafe)
	refs.spawn = CFrame.new(-4, 4, 0) -- facing the counter

	return refs
end

---------------------------------------------------------------------
-- The fake bedroom (secretly under the café)
---------------------------------------------------------------------

local function buildBedroom(root)
	local O = Vector3.new(300, 0, 0)
	local room = make("Folder", { Name = "Bedroom" }, root)
	local refs = { prompts = {} }

	block(room, "Floor", Vector3.new(30, 1, 30), O + Vector3.new(0, -0.5, 0), Color3.fromRGB(230, 200, 180), { Material = Enum.Material.WoodPlanks })
	block(room, "Ceiling", Vector3.new(32, 1, 32), O + Vector3.new(0, 12.5, 0), LAVENDER)
	block(room, "BackWall", Vector3.new(30, 12, 1), O + Vector3.new(0, 6, -15.5), LAVENDER)
	block(room, "FrontWall", Vector3.new(30, 12, 1), O + Vector3.new(0, 6, 15.5), LAVENDER)
	block(room, "LeftWall", Vector3.new(1, 12, 30), O + Vector3.new(-15.5, 6, 0), LAVENDER)
	block(room, "RightWall", Vector3.new(1, 12, 30), O + Vector3.new(15.5, 6, 0), LAVENDER)

	local lamp = block(room, "Lamp", Vector3.new(2, 0.5, 2), O + Vector3.new(0, 11.8, 0), Color3.fromRGB(255, 240, 200), { Material = Enum.Material.Neon })
	make("PointLight", { Brightness = 1.5, Range = 30, Color = Color3.fromRGB(255, 220, 200) }, lamp)

	-- Bed + plushie
	block(room, "Bed", Vector3.new(8, 2, 12), O + Vector3.new(-9, 1, -8), PINK)
	block(room, "Pillow", Vector3.new(6, 1, 2.5), O + Vector3.new(-9, 2.5, -12.5), Color3.new(1, 1, 1))
	local plushie = block(room, "Plushie", Vector3.new(1.8, 1.8, 1.8), O + Vector3.new(-7, 3, -10), Color3.new(1, 1, 1), { Shape = Enum.PartType.Ball })
	refs.prompts.plushie = prompt(plushie, "Hug", "Bunny Plushie")

	-- The "window" (it's painted on)
	local window = block(room, "Window", Vector3.new(8, 5, 0.2), O + Vector3.new(3, 7, -14.9), Color3.fromRGB(170, 215, 255))
	sign(window, "☀️     ☁️\n   ☁️", Enum.NormalId.Back, Color3.fromRGB(170, 215, 255))
	block(room, "CurtainL", Vector3.new(1.2, 6, 0.4), O + Vector3.new(-1.4, 7, -14.6), Color3.fromRGB(255, 180, 200))
	block(room, "CurtainR", Vector3.new(1.2, 6, 0.4), O + Vector3.new(7.4, 7, -14.6), Color3.fromRGB(255, 180, 200))
	refs.prompts.window = prompt(window, "Look outside", "Window")

	-- Calendar
	local calendar = block(room, "Calendar", Vector3.new(3, 4, 0.2), O + Vector3.new(14.9, 7, -6), Color3.new(1, 1, 1))
	calendar.CFrame = CFrame.new(calendar.Position) * CFrame.Angles(0, math.rad(90), 0)
	sign(calendar, "📅\nDAY 1 ♡", Enum.NormalId.Front, Color3.new(1, 1, 1))
	refs.prompts.calendar = prompt(calendar, "Read", "Calendar")

	-- Desk with locked drawer
	local desk = block(room, "Desk", Vector3.new(6, 3, 3), O + Vector3.new(10, 1.5, 8), BROWN)
	refs.prompts.drawer = prompt(desk, "Open drawer", "Desk")

	-- Door out
	local door = block(room, "Door", Vector3.new(5, 9, 0.4), O + Vector3.new(0, 4.5, 15.1), Color3.fromRGB(200, 150, 170))
	sign(door, "🚪", Enum.NormalId.Front)
	refs.prompts.door = prompt(door, "Open", "Door")

	for _, p in pairs(refs.prompts) do
		p.Enabled = false
	end

	refs.spawn = CFrame.new(O + Vector3.new(-4, 3, -6))
	refs.doorSpot = O + Vector3.new(0, 0, 12)
	return refs
end

---------------------------------------------------------------------
-- The street outside
---------------------------------------------------------------------

local function buildOutside(root)
	local O = Vector3.new(600, 0, 0)
	local street = make("Folder", { Name = "Outside" }, root)
	block(street, "Road", Vector3.new(60, 1, 40), O + Vector3.new(0, -0.5, 0), Color3.fromRGB(60, 60, 70), { Material = Enum.Material.Asphalt })
	block(street, "Sidewalk", Vector3.new(60, 1.2, 8), O + Vector3.new(0, -0.4, -16), Color3.fromRGB(150, 150, 160), { Material = Enum.Material.Concrete })
	block(street, "CafeBack", Vector3.new(30, 14, 1), O + Vector3.new(0, 7, -20.5), CREAM)
	for _, x in ipairs({ -15, 15 }) do
		block(street, "LampPost", Vector3.new(0.6, 12, 0.6), O + Vector3.new(x, 6, -12), Color3.fromRGB(40, 40, 50))
		local bulb = block(street, "Bulb", Vector3.new(1.4, 1.4, 1.4), O + Vector3.new(x, 12.5, -12), Color3.fromRGB(255, 230, 170), { Material = Enum.Material.Neon, Shape = Enum.PartType.Ball })
		make("PointLight", { Brightness = 2, Range = 24, Color = Color3.fromRGB(255, 220, 160) }, bulb)
	end
	return {
		spawn = CFrame.new(O + Vector3.new(0, 3, -12)) * CFrame.Angles(0, math.rad(180), 0),
		miloSpot = O + Vector3.new(6, 0, 4),
	}
end

---------------------------------------------------------------------

function WorldBuilder.build(StoryData)
	local old = workspace:FindFirstChild("MochiMoon")
	if old then
		old:Destroy()
	end
	local root = make("Folder", { Name = "MochiMoon" }, workspace)
	local npcs = make("Folder", { Name = "NPCs" }, root)
	return {
		cafe = buildCafe(root, StoryData),
		bedroom = buildBedroom(root),
		outside = buildOutside(root),
		npcFolder = npcs,
	}
end

return WorldBuilder
