--[[
	CafeWorld
	Builds one copy of the café world for one group of players:
		- the café + a sakura plaza outside
		- the "bedroom" (the fake room under the café), 300 studs to the side
	Every group gets its own copy far away from the lobby, so several groups
	can play at the same time in one server.

	Also makes the characters (Theo, Milo, customers).
]]

local Players = game:GetService("Players")
local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua
local People = require(script.Parent:WaitForChild("People")) --@inline server/People.lua
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")

local CafeWorld = {}

local M = Enum.Material
local P = Build.part
local V = Vector3.new

local C = {
	plaster = Color3.fromRGB(255, 222, 230),
	cream = Color3.fromRGB(255, 246, 235),
	white = Color3.fromRGB(250, 248, 245),
	wood = Color3.fromRGB(160, 112, 84),
	darkWood = Color3.fromRGB(105, 72, 55),
	tileA = Color3.fromRGB(255, 244, 228),
	tileB = Color3.fromRGB(226, 178, 132),
	mint = Color3.fromRGB(190, 236, 215),
	pink = Color3.fromRGB(255, 182, 205),
	red = Color3.fromRGB(215, 65, 75),
	lavender = Color3.fromRGB(226, 214, 248),
	stone = Color3.fromRGB(222, 214, 206),
	warm = Color3.fromRGB(255, 214, 170),
	text = Color3.fromRGB(150, 80, 100),
}

local SPACING = 900 -- distance between copies of the world

---------------------------------------------------------------------
-- The café inside
---------------------------------------------------------------------

local function buildInterior(model, refs, StoryData)
	local cafe = Build.make("Model", { Name = "Cafe" }, model)

	-- Checkered floor
	local floor = Build.make("Model", { Name = "Floor" }, cafe)
	for ix = 0, 14 do
		for iz = 0, 9 do
			local color = ((ix + iz) % 2 == 0) and C.tileA or C.tileB
			P(floor, "Tile", V(4, 1, 4), V(-28 + ix * 4, -0.5, -18 + iz * 4), color, M.Marble)
		end
	end

	-- Walls: white wood on the bottom, pink plaster on top
	local function wall(name, size, x, z)
		P(cafe, name .. "Bottom", V(size.X, 4, size.Z), V(x, 2, z), C.white, M.Wood)
		P(cafe, name .. "Top", V(size.X, 12, size.Z), V(x, 10, z), C.plaster, M.Plaster)
		P(cafe, name .. "Trim", V(size.X + (size.X > 1 and 0 or 0.3), 0.35, size.Z + (size.Z > 1 and 0 or 0.3)), V(x, 4.1, z), C.wood, M.Wood)
	end
	wall("BackWall", V(60, 0, 1), 0, -20.5)
	wall("LeftWall", V(1, 0, 40), -30.5, 0)
	wall("RightWall", V(1, 0, 40), 30.5, 0)

	-- Front wall with big windows and an open door in the middle
	for _, sx in ipairs({ -17, 17 }) do
		P(cafe, "FrontBottom", V(26, 3, 1), V(sx, 1.5, 20.5), C.white, M.Wood)
		P(cafe, "FrontTop", V(26, 5, 1), V(sx, 13.5, 20.5), C.plaster, M.Plaster)
		P(cafe, "PillarOuter", V(2, 8, 1), V(sx + (sx < 0 and -12 or 12), 7, 20.5), C.plaster, M.Plaster)
		P(cafe, "PillarInner", V(2, 8, 1), V(sx + (sx < 0 and 12 or -12), 7, 20.5), C.plaster, M.Plaster)
		P(cafe, "Mullion", V(0.6, 8, 1), V(sx, 7, 20.5), C.white, M.Wood)
		P(cafe, "Window", V(22, 8, 0.3), V(sx, 7, 20.5), Color3.fromRGB(205, 230, 255), M.Glass, { Transparency = 0.6 })
	end
	P(cafe, "AboveDoor", V(8, 6, 1), V(0, 13, 20.5), C.plaster, M.Plaster)

	-- Short door curtain (plain cloth, no writing)
	P(cafe, "CurtainRod", V(8.4, 0.25, 0.25), V(0, 9.9, 21.2), C.darkWood, M.Wood)
	for i = 1, 2 do
		P(cafe, "DoorCurtain", V(3.9, 2.8, 0.08), V(-2 + (i - 1) * 4, 8.5, 21.2), C.pink, M.SmoothPlastic, { CanCollide = false })
	end

	-- Ceiling + wooden beams
	P(cafe, "Ceiling", V(62, 1, 42), V(0, 16.5, 0), C.white, M.Plaster)
	for _, z in ipairs({ -10, 0, 10 }) do
		P(cafe, "Beam", V(60, 0.8, 1), V(0, 15.6, z), C.wood, M.Wood)
	end

	-- Front counter + cake display case
	local counter = P(cafe, "Counter", V(22, 4, 3), V(0, 2, -8), C.pink, M.SmoothPlastic)
	P(cafe, "CounterTop", V(22.6, 0.5, 3.6), V(0, 4.25, -8), C.white, M.Marble)
	refs.counterPrompt = Build.prompt(counter, "Serve order", "Counter", 0, 9)
	P(cafe, "CaseBase", V(7, 0.3, 3), V(-6, 4.65, -8), C.white, M.SmoothPlastic)
	P(cafe, "CaseGlass", V(7, 2.8, 3), V(-6, 6.2, -8), Color3.fromRGB(230, 245, 255), M.Glass, { Transparency = 0.75 })
	Build.cake(cafe, V(-8, 4.8, -8), 0.55)
	Build.cake(cafe, V(-6, 4.8, -8), 0.55, Color3.fromRGB(255, 240, 200))
	Build.cake(cafe, V(-4, 4.8, -8), 0.55, Color3.fromRGB(200, 235, 210))
	P(cafe, "Register", V(1.8, 1.2, 1.4), V(6, 5.1, -8.3), Color3.fromRGB(240, 235, 235), M.SmoothPlastic)
	P(cafe, "RegisterScreen", V(1.4, 0.9, 0.1), V(6, 6.1, -8.9), C.mint, M.Neon)
	Build.cylinder(cafe, "TipJar", 1, 0.8, V(8.5, 4.5, -7.6), Color3.fromRGB(230, 245, 255), M.Glass, { Transparency = 0.4 })

	refs.customerSpot = V(0, 0, -4.5)
	refs.customerDoor = V(0, 0, 50)

	-- Back counter
	P(cafe, "BackCounter", V(40, 4, 4.4), V(0, 2, -17.6), C.white, M.Wood)
	P(cafe, "BackCounterTop", V(40.6, 0.4, 4.8), V(0, 4.2, -17.6), C.white, M.Marble)

	refs.stations = {}

	-- Station: red espresso machine
	local espresso = Build.make("Model", { Name = "Espresso" }, cafe)
	local machine = P(espresso, "Machine", V(4, 3, 2.6), V(-8, 5.9, -18), Color3.fromRGB(220, 60, 75), M.SmoothPlastic, { Reflectance = 0.15 })
	P(espresso, "Top", V(4.1, 0.3, 2.7), V(-8, 7.55, -18), Color3.fromRGB(200, 200, 205), M.Metal)
	for _, x in ipairs({ -9, -7 }) do
		Build.cylinder(espresso, "GroupHead", 0.8, 0.7, V(x, 4.6, -16.5), Color3.fromRGB(190, 190, 195), M.Metal)
		Build.cup(espresso, V(x + 0.3, 7.7, -18), Color3.new(1, 1, 1))
	end
	refs.stations.Latte = { part = machine, model = espresso }

	-- Station: pastry fridge (hollow so you can see the bottles)
	local fridge = Build.make("Model", { Name = "Fridge" }, cafe)
	local fridgeColor = Color3.fromRGB(255, 236, 240)
	local fridgeBack = P(fridge, "Back", V(5, 8, 0.4), V(-25, 4, -19.6), fridgeColor)
	P(fridge, "SideL", V(0.4, 8, 4), V(-27.3, 4, -17.6), fridgeColor)
	P(fridge, "SideR", V(0.4, 8, 4), V(-22.7, 4, -17.6), fridgeColor)
	P(fridge, "Top", V(5, 0.4, 4), V(-25, 7.8, -17.6), fridgeColor)
	P(fridge, "Bottom", V(5, 0.6, 4), V(-25, 0.3, -17.6), fridgeColor)
	P(fridge, "Shelf", V(4.2, 0.15, 3.6), V(-25, 4, -17.6), Color3.new(1, 1, 1), M.Glass, { Transparency = 0.3 })
	P(fridge, "Door", V(4.6, 7.2, 0.15), V(-25, 4, -15.6), Color3.fromRGB(230, 245, 255), M.Glass, { Transparency = 0.7 })
	P(fridge, "Glow", V(4.2, 0.2, 0.2), V(-25, 7.4, -16), Color3.new(1, 1, 1), M.Neon)
	for i = 0, 3 do
		for _, y in ipairs({ 0.6, 4.08 }) do
			local color = (i % 2 == 0) and C.pink or Color3.new(1, 1, 1)
			Build.cylinder(fridge, "Bottle", 1.4, 0.6, V(-26.5 + i, y, -17.6), color, M.SmoothPlastic, { CanCollide = false })
		end
	end
	refs.stations.StrawberryMilk = { part = fridgeBack, model = fridge }

	-- Station: mochi / dango tray
	local mochi = Build.make("Model", { Name = "MochiTray" }, cafe)
	local tray = P(mochi, "Tray", V(4, 0.3, 2.6), V(8, 4.55, -17.6), C.mint, M.Wood)
	for i, z in ipairs({ -18.4, -17.6, -16.8 }) do
		P(mochi, "Stick", V(2.6, 0.08, 0.08), V(8, 5.05, z), C.wood, M.Wood)
		for j, color in ipairs({ Color3.fromRGB(255, 190, 205), Color3.new(1, 1, 1), Color3.fromRGB(170, 220, 160) }) do
			Build.ball(mochi, "Dango", 0.65, V(7.3 + (j - 1) * 0.65 + (i - 2) * 0.1, 5.05, z), color, M.SmoothPlastic, { CanCollide = false })
		end
	end
	refs.stations.Mochi = { part = tray, model = mochi }

	for item, station in pairs(refs.stations) do
		local info = StoryData.Menu[item]
		station.prompt = Build.prompt(station.part, "Make " .. info.label, "Station", 1.2, 9)
		Build.label(station.part, info.label, station.part.Size.Y / 2 + 2, 200, 34)
	end

	-- Decorations on the back counter
	Build.cylinder(cafe, "CakeStandFoot", 0.9, 0.4, V(0, 4.4, -17.6), Color3.new(1, 1, 1))
	Build.cylinder(cafe, "CakeStandPlate", 0.1, 2.8, V(0, 5.3, -17.6), Color3.new(1, 1, 1))
	Build.cake(cafe, V(0, 5.4, -17.6), 0.8)
	for i = 0, 3 do
		Build.cup(cafe, V(14 + i * 1.2, 4.45, -17), (i % 2 == 0) and C.pink or Color3.new(1, 1, 1))
	end

	-- Arched-style shelves: Coffee / Cake / Tea
	for i, name in ipairs({ "Coffee", "Cake", "Tea" }) do
		local x = -12 + (i - 1) * 12
		P(cafe, "ShelfBack", V(7, 8, 0.3), V(x, 11.5, -19.8), C.cream, M.Plaster)
		for _, dx in ipairs({ -3.4, 3.4 }) do
			P(cafe, "ShelfPost", V(0.5, 8.6, 1.6), V(x + dx, 11.5, -19.2), C.wood, M.Wood)
		end
		local board = P(cafe, "ShelfSign", V(7.4, 1.4, 0.3), V(x, 15.2, -19.4), Color3.fromRGB(232, 210, 178), M.Wood)
		Build.sign(board, name, Enum.NormalId.Back, { font = Build.SERIF, color = C.cream })
		for _, y in ipairs({ 8.2, 11, 13.8 }) do
			P(cafe, "Shelf", V(7, 0.3, 1.6), V(x, y, -19.2), C.wood, M.Wood)
			for k = -1, 1 do
				local spot = V(x + k * 2, y + 0.15, -19.1)
				if name == "Coffee" then
					Build.cylinder(cafe, "Jar", 1.3, 0.9, spot, Color3.fromRGB(150, 100, 70), M.Glass, { Transparency = 0.25, CanCollide = false })
				elseif name == "Cake" then
					Build.cake(cafe, spot, 0.4, (k == 0) and Color3.fromRGB(255, 240, 200) or nil)
				else
					Build.cup(cafe, spot + V(0, 0.05, 0), (k == 0) and C.mint or Color3.new(1, 1, 1))
				end
			end
		end
	end

	-- Warm hanging lamps
	local function lamp(x, z)
		P(cafe, "LampCord", V(0.1, 2.6, 0.1), V(x, 14.7, z), Color3.fromRGB(40, 35, 35))
		local shade = Build.ball(cafe, "LampShade", 1.4, V(x, 12.9, z), Color3.fromRGB(255, 235, 205), M.Neon, { CanCollide = false })
		Build.light(shade, 1.1, 22, C.warm, true)
	end
	for _, pos in ipairs({ { -18, 2 }, { -18, 13 }, { 14, 2 }, { 14, 13 }, { -6, -8 }, { 6, -8 }, { 0, -14 }, { 24, 5 }, { 0, 10 } }) do
		lamp(pos[1], pos[2])
	end

	-- Tables + chairs you can sit on
	local chairColors = { Color3.fromRGB(255, 190, 210), Color3.fromRGB(255, 225, 140), Color3.fromRGB(175, 210, 255), Color3.new(1, 1, 1) }
	for i, pos in ipairs({ V(-18, 0, 2), V(-18, 0, 13), V(14, 0, 2), V(14, 0, 13) }) do
		Build.roundTable(cafe, pos)
		Build.cup(cafe, pos + V(0.6, 3.6, 0.4), chairColors[i])
		Build.ball(cafe, "Flower", 0.7, pos + V(-0.6, 4, -0.3), C.pink, M.SmoothPlastic, { CanCollide = false })
		Build.cylinder(cafe, "Candle", 0.7, 0.45, pos + V(0, 3.6, 0.9), C.cream, M.SmoothPlastic, { CanCollide = false })
		local flame = Build.ball(cafe, "Flame", 0.3, pos + V(0, 4.45, 0.9), Color3.fromRGB(255, 200, 120), M.Neon, { CanCollide = false, CastShadow = false })
		Build.light(flame, 0.8, 9, Color3.fromRGB(255, 180, 110))
		for side = -1, 1, 2 do
			local chairPos = pos + V(3.6 * side, 0, 0)
			Build.chair(cafe, CFrame.lookAt(chairPos, pos), chairColors[(i + side) % #chairColors + 1])
		end
	end

	-- Photo wall (clue)
	local tints = { Color3.fromRGB(255, 214, 200), Color3.fromRGB(210, 225, 255), Color3.fromRGB(220, 240, 210), Color3.fromRGB(255, 236, 190), Color3.fromRGB(240, 210, 235) }
	for i, tint in ipairs(tints) do
		local frame = P(cafe, "Polaroid", V(0.15, 2.8, 2.3), V(-29.92, 9 + ((i % 2 == 0) and 0.25 or -0.2), -8 + (i - 1) * 4), Color3.new(1, 1, 1))
		frame.CFrame = frame.CFrame * CFrame.Angles(math.rad((i % 2 == 0) and 4 or -3), 0, 0)
		Build.polaroid(frame, Enum.NormalId.Right, tint, i == #tints)
		Build.ball(cafe, "Pin", 0.25, frame.Position + V(0.1, 1.25, 0), C.pink, M.SmoothPlastic, { CanCollide = false })
	end
	local photoHeader = P(cafe, "PhotoHeader", V(0.2, 1.2, 12), V(-29.9, 11.4, 0), C.cream)
	Build.sign(photoHeader, "Employee of the Month", Enum.NormalId.Right, { font = Build.SERIF, color = C.text })
	local photoArea = P(cafe, "PhotoArea", V(0.6, 4.5, 21), V(-29.5, 9.5, 0), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false })
	refs.photosPrompt = Build.prompt(photoArea, "Look", "Photo Wall")

	local nameBoard = P(cafe, "NameBoard", V(0.3, 2.4, 16), V(-29.85, 14, 0), C.cream)
	Build.sign(nameBoard, "Mochi Moon Café", Enum.NormalId.Right, { font = Build.SERIF, color = C.text })

	-- Your locker + the camera (clues)
	local locker = P(cafe, "Locker", V(4, 8, 3), V(26, 4, -18), Color3.fromRGB(175, 200, 235), M.Metal)
	Build.label(locker, "Your Locker", 5, 160, 34)
	refs.lockerPrompt = Build.prompt(locker, "Open", "Locker")
	local camera = P(cafe, "Camera", V(1.2, 1.2, 2), V(22, 13.5, -19), Color3.fromRGB(35, 35, 35))
	camera.CFrame = CFrame.lookAt(camera.Position, locker.Position)
	P(cafe, "CameraLight", V(0.25, 0.25, 0.25), camera.Position + V(0, 0.75, 0), Color3.fromRGB(255, 0, 0), M.Neon, { CanCollide = false })
	refs.cameraPrompt = Build.prompt(camera, "Look", "Camera", 0, 16)

	-- Upgrade boards along the right wall
	refs.shop = {}
	local rugColors = { Color3.fromRGB(255, 215, 230), Color3.fromRGB(255, 235, 200), Color3.fromRGB(220, 210, 255) }
	for i, upgrade in ipairs(StoryData.Upgrades) do
		local z = -4 + (i - 1) * 9
		local rug = P(cafe, "ShopRug_" .. upgrade.id, V(6, 0.15, 6), V(26, 0.08, z), rugColors[i], M.Fabric)
		local pos = V(29.7, 7.5, z)
		local _, _, body = Build.chalkboard(cafe, V(5, 4.2, 0.2), CFrame.lookAt(pos, pos + V(-1, 0, 0)), upgrade.name, "", Enum.NormalId.Front)
		refs.shop[upgrade.id] = {
			prompt = Build.prompt(rug, "Buy for " .. upgrade.cost .. " coins", upgrade.name),
			label = body,
			baseText = upgrade.desc .. "\n" .. upgrade.cost .. " coins",
			ownedText = upgrade.desc .. "\nowned",
		}
		body.Text = refs.shop[upgrade.id].baseText
	end

	-- Decor upgrade (hidden until bought)
	local decor = Build.make("Model", { Name = "Decor" }, cafe)
	for _, z in ipairs({ -10, 0, 10 }) do
		for x = -28, 28, 4 do
			local color = ((x // 4) % 2 == 0) and C.pink or Color3.fromRGB(255, 245, 220)
			Build.ball(decor, "FairyLight", 0.5, V(x, 15, z), color, M.Neon, { CanCollide = false })
		end
	end
	for k = 0, 12 do
		local angle = math.pi * k / 12
		local color = ({ C.pink, Color3.new(1, 1, 1), Color3.fromRGB(170, 220, 160) })[k % 3 + 1]
		Build.ball(decor, "ArchFlower", 1.2, V(5.6 * math.cos(angle), 5.2 + 5.6 * math.sin(angle), 19.7), color, M.SmoothPlastic, { CanCollide = false })
	end
	for _, pos in ipairs({ V(-27.5, 0, 18), V(27.5, 0, 18), V(-27.5, 0, -12) }) do
		Build.plant(decor, pos, 1.1)
	end
	local heart = P(decor, "ThankYouSign", V(0.3, 2.2, 7), V(-29.85, 8, 15), C.pink)
	Build.sign(heart, "thank you for visiting", Enum.NormalId.Right, { font = Build.SERIF, color = Color3.new(1, 1, 1) })
	refs.decor = decor

	refs.spawn = CFrame.lookAt(V(-4, 3, 4), V(-4, 3, -10))
	refs.theoSpot = V(13.5, 0, -12.5)
end

---------------------------------------------------------------------
-- The plaza outside the café
---------------------------------------------------------------------

local function buildExterior(model, refs)
	local ext = Build.make("Model", { Name = "Outside" }, model)
	P(ext, "Plaza", V(170, 1, 150), V(0, -0.56, 25), C.stone, M.Pavement)
	for z = 23, 92, 4.5 do
		P(ext, "PathStone", V(8, 0.3, 3.6), V(((z * 7) % 3 - 1) * 0.3, 0.1, z), Color3.fromRGB(200, 190, 182), M.Slate)
	end

	-- Roof
	P(ext, "Roof", V(64, 1.2, 44), V(0, 17.6, 0), C.darkWood, M.WoodPlanks)
	P(ext, "RoofTrim", V(64.4, 1.6, 0.6), V(0, 17.4, 22.2), C.wood, M.Wood)

	-- Striped awnings over the windows
	for _, sx in ipairs({ -17, 17 }) do
		for i = 0, 7 do
			local color = (i % 2 == 0) and C.pink or Color3.new(1, 1, 1)
			local cf = CFrame.new(sx - 13 + 3.25 * (i + 0.5), 12.2, 22.6) * CFrame.Angles(math.rad(25), 0, 0)
			P(ext, "Awning", V(3.25, 0.2, 4.4), cf, color, M.SmoothPlastic)
		end
	end

	-- Café sign + glowing moon
	local board = P(ext, "CafeSign", V(16, 3.4, 0.5), V(0, 14.2, 21.3), C.cream, M.Wood)
	Build.sign(board, "Mochi Moon Café", Enum.NormalId.Back, { font = Build.SERIF, color = Color3.fromRGB(200, 90, 130) })
	local moon = Build.ball(ext, "Moon", 2.4, V(9.6, 14.6, 21.8), Color3.fromRGB(255, 240, 190), M.Neon)
	Build.light(moon, 1, 16, Color3.fromRGB(255, 230, 180))
	local open = P(ext, "OpenSign", V(3.4, 1.5, 0.2), V(-6.5, 6.5, 21.1), Color3.fromRGB(232, 210, 178), M.Wood)
	Build.sign(open, "OPEN", Enum.NormalId.Back, { color = Color3.fromRGB(255, 240, 225) })

	-- Sakura trees, lanterns, benches, a vending machine
	for i, pos in ipairs({ V(-40, 0, 12), V(40, 0, 10), V(-50, 0, 48), V(50, 0, 52), V(-24, 0, 74), V(24, 0, 76), V(-62, 0, -14), V(62, 0, -16), V(-68, 0, 80), V(68, 0, 30) }) do
		Build.sakuraTree(ext, pos, 1 + (i % 3) * 0.15, i * 31)
	end
	for _, z in ipairs({ 34, 56, 78 }) do
		Build.stoneLantern(ext, V(-8, 0, z))
		Build.stoneLantern(ext, V(8, 0, z))
	end
	for _, x in ipairs({ -22, 22 }) do
		P(ext, "BenchSeat", V(7, 0.5, 2.2), V(x, 1.7, 40), C.wood, M.Wood)
		P(ext, "BenchBack", V(7, 1.6, 0.3), V(x, 2.9, 41.1), C.wood, M.Wood)
		for _, dx in ipairs({ -3, 3 }) do
			P(ext, "BenchLeg", V(0.4, 1.5, 2), V(x + dx, 0.75, 40), Color3.fromRGB(60, 60, 65), M.Metal)
		end
	end
	local vending = P(ext, "VendingMachine", V(4, 7, 3), V(-36, 3.5, 30), Color3.fromRGB(245, 245, 250), M.Metal)
	vending.CFrame = CFrame.lookAt(vending.Position, vending.Position + V(1, 0, 0))
	local display = P(ext, "VendingDisplay", V(3.2, 3.5, 0.1), vending.CFrame * CFrame.new(0, 1, -1.55), Color3.fromRGB(150, 205, 255), M.Neon)
	Build.sign(display, "Cold drinks", Enum.NormalId.Front, { lightInfluence = 0, font = Build.SOFT, color = Color3.fromRGB(40, 70, 120) })
	Build.light(display, 0.8, 10, Color3.fromRGB(180, 220, 255))
	for _, x in ipairs({ -16, 16 }) do
		P(ext, "LanternPost", V(0.4, 9, 0.4), V(x, 4.5, 26), C.darkWood, M.Wood)
		P(ext, "LanternArm", V(1.8, 0.3, 0.3), V(x, 8.8, 26), C.darkWood, M.Wood)
		Build.paperLantern(ext, V(x + (x < 0 and 0.8 or -0.8), 7.2, 26))
	end

	-- Low wooden fence + invisible walls around the plaza
	local fence = Build.make("Model", { Name = "Fence" }, ext)
	for _, side in ipairs({ { V(170, 0.4, 0.4), V(0, 1.8, 99.5) }, { V(170, 0.4, 0.4), V(0, 1.8, -49.5) }, { V(0.4, 0.4, 150), V(-84.5, 1.8, 25) }, { V(0.4, 0.4, 150), V(84.5, 1.8, 25) } }) do
		P(fence, "Rail", side[1], side[2], C.wood, M.Wood)
	end
	Build.boundary(ext, V(170, 40, 1), V(0, 20, 100))
	Build.boundary(ext, V(170, 40, 1), V(0, 20, -50))
	Build.boundary(ext, V(1, 40, 150), V(-85, 20, 25))
	Build.boundary(ext, V(1, 40, 150), V(85, 20, 25))

	-- Lantern strings over the plaza
	local lanternColors = { Color3.fromRGB(255, 150, 170), Color3.fromRGB(255, 225, 170), Color3.fromRGB(255, 120, 120) }
	for _, z in ipairs({ 32, 52, 72 }) do
		Build.lanternString(ext, V(-24, 13, z), V(24, 13, z), 9, lanternColors)
		for _, x in ipairs({ -24, 24 }) do
			P(ext, "StringPost", V(0.5, 13, 0.5), V(x, 6.5, z), C.darkWood, M.Wood)
		end
	end
	Build.fireflies(ext, V(150, 10, 60), V(0, 6, 65), 8)

	-- Rain (only switched on for the later days). Four boxes so it doesn't rain inside.
	refs.rain = {}
	for _, box in ipairs({ { V(170, 1, 76), V(0, 60, 61) }, { V(170, 1, 26), V(0, 60, -37) }, { V(52, 1, 46), V(-58, 60, 0) }, { V(52, 1, 46), V(58, 60, 0) } }) do
		local _, emitter = Build.rain(ext, box[1], box[2])
		table.insert(refs.rain, emitter)
	end

	refs.outsideSpawn = CFrame.lookAt(V(0, 3, 44), V(0, 3, 0))
	refs.miloSpot = V(5, 0, 34)
end

---------------------------------------------------------------------
-- The "bedroom" (a copy of your room... under the café)
---------------------------------------------------------------------

local function buildBedroom(model, refs)
	local O = V(300, 0, 0)
	local room = Build.make("Model", { Name = "Bedroom" }, model)
	local prompts = {}

	P(room, "Floor", V(30, 1, 30), O + V(0, -0.5, 0), Color3.fromRGB(215, 172, 140), M.WoodPlanks)
	P(room, "Ceiling", V(32, 1, 32), O + V(0, 12.5, 0), C.white, M.Plaster)
	for _, w in ipairs({ { V(30, 0, 1), V(0, 0, -15.5) }, { V(30, 0, 1), V(0, 0, 15.5) }, { V(1, 0, 30), V(-15.5, 0, 0) }, { V(1, 0, 30), V(15.5, 0, 0) } }) do
		P(room, "WallBottom", V(w[1].X, 3.5, w[1].Z), O + w[2] + V(0, 1.75, 0), C.white, M.Wood)
		P(room, "WallTop", V(w[1].X, 8.5, w[1].Z), O + w[2] + V(0, 7.75, 0), C.lavender, M.Plaster)
	end

	local lamp = Build.ball(room, "CeilingLamp", 1.8, O + V(0, 11.4, 0), Color3.fromRGB(255, 240, 215), M.Neon)
	Build.light(lamp, 1.6, 30, Color3.fromRGB(255, 220, 200), true)
	Build.cylinder(room, "Rug", 0.1, 10, O + V(2, 0, 2), C.pink, M.Fabric)

	-- Bed
	P(room, "BedFrame", V(8, 1.4, 12), O + V(-9, 0.7, -8), C.white, M.Wood)
	P(room, "Mattress", V(7.6, 1, 11.6), O + V(-9, 1.9, -8), Color3.new(1, 1, 1), M.Fabric)
	P(room, "Blanket", V(7.8, 0.4, 7.5), O + V(-9, 2.55, -5.5), Color3.fromRGB(255, 195, 215), M.Fabric)
	P(room, "Headboard", V(8, 5, 0.6), O + V(-9, 2.5, -14.4), C.white, M.Wood)
	for _, x in ipairs({ -10.7, -7.3 }) do
		P(room, "Pillow", V(3, 0.8, 2), O + V(x, 2.8, -12.6), Color3.new(1, 1, 1), M.Fabric)
	end

	-- Bunny plushie
	local plushie = Build.ball(room, "Plushie", 1.6, O + V(-6.8, 3.2, -10), Color3.new(1, 1, 1), M.Fabric)
	Build.ball(room, "PlushieHead", 1.25, O + V(-6.8, 4.4, -10), Color3.new(1, 1, 1), M.Fabric)
	for _, dx in ipairs({ -0.3, 0.3 }) do
		P(room, "PlushieEar", V(0.3, 1.1, 0.2), O + V(-6.8 + dx, 5.4, -10), Color3.new(1, 1, 1), M.Fabric)
	end
	prompts.plushie = Build.prompt(plushie, "Hug", "Bunny Plushie")

	-- Nightstand
	P(room, "Nightstand", V(2.6, 2.6, 2.6), O + V(-3.2, 1.3, -13), C.white, M.Wood)
	local nightLamp = Build.ball(room, "NightLamp", 1, O + V(-3.2, 3.2, -13), Color3.fromRGB(255, 225, 200), M.Neon)
	Build.light(nightLamp, 0.6, 10, Color3.fromRGB(255, 200, 170))

	-- The painted "window"
	P(room, "WindowFrame", V(8.6, 5.6, 0.3), O + V(4, 7, -14.85), C.white, M.Wood)
	local sky = P(room, "Window", V(8, 5, 0.2), O + V(4, 7, -14.7), Color3.fromRGB(165, 210, 255))
	local skyGui = Build.make("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40 }, sky)
	local paint = Build.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(165, 210, 255), BorderSizePixel = 0 }, skyGui)
	Build.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(140, 195, 250), Color3.fromRGB(215, 235, 255)) }, paint)
	local sun = Build.make("Frame", { Size = UDim2.fromScale(0.16, 0.26), Position = UDim2.fromScale(0.72, 0.15), BackgroundColor3 = Color3.fromRGB(255, 236, 150), BorderSizePixel = 0 }, paint)
	Build.make("UICorner", { CornerRadius = UDim.new(1, 0) }, sun)
	for _, cloud in ipairs({ { 0.1, 0.25, 0.3 }, { 0.35, 0.55, 0.26 }, { 0.6, 0.62, 0.2 } }) do
		local puff = Build.make("Frame", { Size = UDim2.fromScale(cloud[3], 0.16), Position = UDim2.fromScale(cloud[1], cloud[2]), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, paint)
		Build.make("UICorner", { CornerRadius = UDim.new(1, 0) }, puff)
	end
	for _, dx in ipairs({ -4.8, 4.8 }) do
		P(room, "Curtain", V(1.4, 6.2, 0.4), O + V(4 + dx, 7, -14.5), Color3.fromRGB(255, 180, 200), M.SmoothPlastic)
	end
	prompts.window = Build.prompt(sky, "Look outside", "Window")

	-- Calendar
	local calendar = P(room, "Calendar", V(0.2, 4, 3), O + V(14.85, 7, -6), Color3.new(1, 1, 1))
	Build.sign(calendar, "DECEMBER\n\nDay One", Enum.NormalId.Left, { bg = Color3.new(1, 1, 1), color = Color3.fromRGB(200, 80, 120) })
	prompts.calendar = Build.prompt(calendar, "Read", "Calendar")

	-- Desk with a locked drawer
	P(room, "DeskTop", V(6, 0.4, 3), O + V(11.5, 3, 8), C.white, M.Wood)
	for _, dx in ipairs({ -2.7, 2.7 }) do
		P(room, "DeskLeg", V(0.4, 2.8, 2.8), O + V(11.5 + dx, 1.4, 8), C.white, M.Wood)
	end
	local drawer = P(room, "Drawer", V(4.8, 1.1, 2.6), O + V(11.5, 2.2, 8), Color3.fromRGB(255, 205, 220), M.Wood)
	Build.ball(room, "DrawerKnob", 0.35, O + V(10.2, 2.2, 8), Color3.fromRGB(215, 180, 120), M.Metal)
	prompts.drawer = Build.prompt(drawer, "Open drawer", "Desk")

	-- Wall of polaroids
	local cork = P(room, "Polaroids", V(0.2, 4.5, 8), O + V(-14.85, 7, 6), Color3.fromRGB(205, 165, 125), M.Cardboard)
	for k = 0, 5 do
		local photo = P(room, "Photo", V(0.08, 1.5, 1.25), O + V(-14.72, 6.1 + (k // 3) * 1.9, 3.6 + (k % 3) * 2.4), Color3.new(1, 1, 1))
		photo.CFrame = photo.CFrame * CFrame.Angles(math.rad((k % 2 == 0) and 6 or -5), 0, 0)
		Build.polaroid(photo, Enum.NormalId.Right, ({ Color3.fromRGB(80, 90, 120), Color3.fromRGB(255, 220, 200), Color3.fromRGB(60, 60, 80) })[k % 3 + 1], false)
	end
	prompts.polaroids = Build.prompt(cork, "Look", "Photos")

	-- Fairy lights
	for x = -13, 13, 2 do
		Build.ball(room, "FairyLight", 0.4, O + V(x, 10.6, -14.8), (x % 4 == 1) and C.pink or Color3.fromRGB(255, 245, 210), M.Neon, { CanCollide = false })
	end

	-- Door out
	local door = P(room, "Door", V(5, 9, 0.4), O + V(0, 4.5, 14.75), Color3.fromRGB(235, 200, 210), M.Wood)
	Build.ball(room, "DoorKnob", 0.45, O + V(1.8, 4.3, 14.45), Color3.fromRGB(215, 180, 120), M.Metal)
	prompts.door = Build.prompt(door, "Open", "Door")

	for _, p in pairs(prompts) do
		p.Enabled = false
	end
	refs.bedroomPrompts = prompts
	refs.bedroomSpawn = CFrame.lookAt(O + V(-4, 3, -4), O + V(4, 3, -14))
	refs.bedroomDoorSpot = O + V(0, 0, 11)
end

---------------------------------------------------------------------
-- Characters
---------------------------------------------------------------------

local function weld(part, to)
	Build.make("WeldConstraint", { Part0 = part, Part1 = to }, part)
end

---------------------------------------------------------------------
-- Collision groups: customers pass through each other (and through
-- players) so nobody blocks the doorway, but never through walls.
---------------------------------------------------------------------

CafeWorld.CUSTOMER_GROUP = "MochiCustomers"
CafeWorld.PLAYER_GROUP = "MochiPlayers"
do
	local ok, err = pcall(function()
		for _, group in ipairs({ CafeWorld.CUSTOMER_GROUP, CafeWorld.PLAYER_GROUP }) do
			if not PhysicsService:IsCollisionGroupRegistered(group) then
				PhysicsService:RegisterCollisionGroup(group)
			end
		end
		PhysicsService:CollisionGroupSetCollidable(CafeWorld.CUSTOMER_GROUP, CafeWorld.CUSTOMER_GROUP, false)
		PhysicsService:CollisionGroupSetCollidable(CafeWorld.CUSTOMER_GROUP, CafeWorld.PLAYER_GROUP, false)
	end)
	if ok then
		print("[MochiMoon] Collision groups ready (customers pass through each other)")
	else
		warn("[MochiMoon] Collision groups FAILED: " .. tostring(err))
	end
end

function CafeWorld.setGroup(model, group)
	local function set(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = group
		end
	end
	for _, part in ipairs(model:GetDescendants()) do
		set(part)
	end
	model.DescendantAdded:Connect(set)
end

-- kind: "theo", "milo", "hooded", "ichika" or "customer"
function CafeWorld.makeCharacter(name, kind, ground, facing, parent)
	local look = (kind == "customer") and People.customerSpec(name, ground, ground + (facing or V(0, 0, -1)))
		or People.castSpec(kind, name, ground, ground + (facing or V(0, 0, -1)))
	if kind ~= "theo" then
		look.walker = true
	end
	local person = People.spawn(parent, look)
	local character = person and person.model
	if not character then
		warn("[MochiMoon] Couldn't make " .. tostring(name) .. ", using a plain stand-in")
		character = Build.make("Model", { Name = name }, parent)
		local body = P(character, "HumanoidRootPart", V(2, 5, 1), ground + V(0, 2.5, 0), Color3.fromRGB(236, 226, 214))
		Build.ball(character, "Head", 2, ground + V(0, 6, 0), Color3.fromRGB(234, 196, 170), M.SmoothPlastic, { Anchored = true })
		character.PrimaryPart = body
		Build.make("Humanoid", {}, character)
		return character
	end
	local humanoid = person.humanoid
	humanoid.DisplayName = name
	humanoid.WalkSpeed = 11
	local head = character:FindFirstChild("Head")
	if head then
		local gui = Build.make("BillboardGui", { Name = "Bubble", Size = UDim2.fromOffset(190, 46), StudsOffset = V(0, 3.4, 0), MaxDistance = 60, Enabled = false, AlwaysOnTop = false }, head)
		local pill = Build.make("TextLabel", {
			Name = "Text",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(250, 242, 228),
			Text = "",
			TextScaled = true,
			FontFace = Build.SIGN_FONT,
			TextColor3 = Color3.fromRGB(96, 66, 52),
		}, gui)
		Build.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
		Build.make("UIStroke", { Color = Color3.fromRGB(196, 160, 128), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
		Build.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, pill)
	end
	if kind == "customer" or kind == "ichika" then
		CafeWorld.setGroup(character, CafeWorld.CUSTOMER_GROUP)
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and not root.Anchored then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	return character
end

function CafeWorld.setBubble(character, text)
	local head = character:FindFirstChild("Head")
	local bubble = head and head:FindFirstChild("Bubble")
	if bubble then
		bubble.Text.Text = text or ""
		bubble.Enabled = text ~= nil and text ~= ""
	end
end

function CafeWorld.anchor(character, anchored)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = anchored
	end
end

local function flat(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Walks along a real path (PathfindingService) with stuck detection:
-- no progress for 3 seconds -> find a new path; for 8 seconds -> move them to the spot.
function CafeWorld.walkTo(character, ground, timeout)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end
	if root.Anchored then
		character:PivotTo(CFrame.new(ground + V(0, 3.2, 0)))
		return
	end
	local name = character.Name
	-- agent: a body 2 studs wide fits the 8-stud café door with room to spare
	local path = PathfindingService:CreatePath({ AgentRadius = 1.4, AgentHeight = 5.5, AgentCanJump = false, WaypointSpacing = 4 })
	local function compute()
		local ok = pcall(function()
			path:ComputeAsync(root.Position, ground)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			local list = {}
			for _, wp in ipairs(path:GetWaypoints()) do
				table.insert(list, wp.Position)
			end
			table.remove(list, 1) -- the first point is where they already stand
			if #list > 0 then
				return list
			end
		end
		return { ground } -- no path found: walk straight (stuck detection still watches)
	end
	local points = compute()
	local index = 1
	local started = os.clock()
	local best = flat(root.Position, ground)
	local lastProgress, lastRepath = os.clock(), os.clock()
	while character.Parent and root.Parent do
		if flat(root.Position, ground) < 1.6 then
			break
		end
		local target = points[index] or ground
		humanoid:MoveTo(target)
		task.wait(0.2)
		if flat(root.Position, target) < 2 then
			index += 1
		end
		local d = flat(root.Position, ground)
		if d < best - 0.4 then
			best = d
			lastProgress = os.clock()
		end
		local stuckFor = os.clock() - lastProgress
		if stuckFor > 8 or os.clock() - started > (timeout or 30) + 10 then
			print(string.format("[MochiMoon] %s was stuck for 8s at (%.0f, %.0f): moved them straight to their spot", name, root.Position.X, root.Position.Z))
			-- same floor height inside and outside, so keep their height and slide them over
			local pivot = character:GetPivot()
			character:PivotTo(CFrame.new(ground.X, pivot.Position.Y, ground.Z) * pivot.Rotation)
			break
		elseif stuckFor > 3 and os.clock() - lastRepath > 3 then
			print(string.format("[MochiMoon] %s stuck for 3s at (%.0f, %.0f): finding a new path", name, root.Position.X, root.Position.Z))
			lastRepath = os.clock()
			points = compute()
			index = 1
		end
	end
	if humanoid.Parent and root.Parent then
		humanoid:MoveTo(root.Position)
	end
end

function CafeWorld.face(character, direction)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + V(direction.X, 0, direction.Z))
	end
end

---------------------------------------------------------------------

-- Builds copy number `slot` and returns everything the game needs.
function CafeWorld.create(StoryData, slot)
	local offset = V(0, 0, SPACING * slot)
	local model = Build.make("Model", { Name = "CafeWorld_" .. slot })
	local refs = {}
	buildInterior(model, refs, StoryData)
	buildExterior(model, refs)
	buildBedroom(model, refs)

	model.WorldPivot = CFrame.new()
	model.Parent = workspace
	model:PivotTo(CFrame.new(offset))

	-- Move the saved positions too
	for key, value in pairs(refs) do
		if typeof(value) == "Vector3" then
			refs[key] = value + offset
		elseif typeof(value) == "CFrame" then
			refs[key] = value + offset
		end
	end

	refs.model = model
	refs.npcFolder = Build.make("Folder", { Name = "NPCs" }, model)
	refs.theo = CafeWorld.makeCharacter("Theo", "theo", refs.theoSpot, V(0, 0, 1), model)
	CafeWorld.anchor(refs.theo, true)
	return refs
end

function CafeWorld.destroy(refs)
	if refs and refs.model then
		refs.model:Destroy()
	end
end

return CafeWorld
