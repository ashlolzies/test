--[[
	Lobby: "Sakura Street", a little lantern festival at dusk.

		- Spawn plaza: notice board, leaderboards, Pip's lantern fund
		- Festival street: Sakura Goods (Fumiko's trinket stall), Premium,
		  free snacks, lots of different banners, Kenji doing deliveries
		- Break Room: arcade machines (Mochi Catch), a ball to kick around
		- Shrine: Mr. Sato sweeping, Grandma Ume ringing the bell, fortunes
		- Koi pond: real water, rocky banks, a bridge with a little roof, Hina feeding the koi
		- Waiting rooms (Table for Two...Five) at the end of the street
]]

local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua
local People = require(script.Parent:WaitForChild("People")) --@inline server/People.lua

local Lobby = {}

local M = Enum.Material
local P = Build.part
local V = Vector3.new

local CREAM = Color3.fromRGB(255, 246, 235)
local DARK_WOOD = Color3.fromRGB(100, 70, 55)
local MID_WOOD = Color3.fromRGB(150, 100, 72)
local STONE = Color3.fromRGB(205, 196, 188)
local PATH = Color3.fromRGB(196, 188, 180)
local RED = Color3.fromRGB(200, 55, 45)
local LANTERNS = { Color3.fromRGB(255, 150, 170), Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 120, 120), Color3.fromRGB(250, 245, 235) }

local HUTS = { { 2, "Table for Two" }, { 3, "Table for Three" }, { 4, "Table for Four" }, { 5, "Table for Five" } }

local function stoneRow(parent, from, to, width)
	local dir = to - from
	local steps = math.floor(dir.Magnitude / 4.5)
	for i = 0, steps do
		local pos = from + dir.Unit * (i * 4.5)
		local jitter = ((i * 37) % 7 - 3) * 0.08
		local turn = ((i * 53) % 5 - 2) * 1.5
		P(parent, "PathStone", V(width, 0.4, 3.6), CFrame.lookAt(pos + V(jitter, 0.1, 0), pos + dir + V(0, 0.1, 0)) * CFrame.Angles(0, math.rad(turn), 0), PATH, M.Slate)
	end
end

-- small helpers for clutter
local function box(parent, name, size, cf, color, material)
	return P(parent, name, size, cf, color, material or M.SmoothPlastic, { CanCollide = false })
end
local function jar(parent, bottom, height, diameter, color, lidColor)
	Build.cylinder(parent, "Jar", height, diameter, bottom, color, M.Glass, { CanCollide = false, Transparency = 0.25 })
	Build.cylinder(parent, "JarLid", 0.12, diameter * 1.05, bottom + V(0, height, 0), lidColor or Color3.fromRGB(230, 200, 160), M.Wood, { CanCollide = false })
end
local function books(parent, cf, count, seed)
	local x = 0
	for i = 1, count do
		local w = 0.18 + ((i * seed) % 3) * 0.06
		local h = 0.8 + ((i * seed * 7) % 4) * 0.1
		local colors = { Color3.fromRGB(180, 90, 100), Color3.fromRGB(110, 140, 180), Color3.fromRGB(230, 200, 140), Color3.fromRGB(140, 170, 120), Color3.fromRGB(200, 160, 200), Color3.fromRGB(240, 235, 225) }
		local tilt = (i == count and seed % 2 == 0) and 12 or 0
		box(parent, "Book", V(w, h, 0.7), cf * CFrame.new(x + w / 2, h / 2, 0) * CFrame.Angles(0, 0, math.rad(tilt)), colors[(i * seed) % #colors + 1])
		x += w + 0.02
	end
end

---------------------------------------------------------------------
-- Terrain (grass + far mountains). The pond water is dug in buildPond.
---------------------------------------------------------------------

local function buildTerrain()
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if not terrain then
		return nil
	end
	terrain:FillBlock(CFrame.new(0, -6, 0), V(420, 12, 420), M.Grass)
	for i, x in ipairs({ -170, -40, 90, 200 }) do
		local radius = 95 + (i % 2) * 25
		local center = V(x, -40, -300)
		terrain:FillBall(center, radius, M.Rock)
		terrain:FillBall(center + V(0, radius * 0.72, 0), radius * 0.38, M.Snow)
	end
	return terrain
end

---------------------------------------------------------------------
-- Waiting rooms (the party cafés)
---------------------------------------------------------------------

local HUT_PALETTES = {
	{ wall = Color3.fromRGB(250, 222, 230), accent = Color3.fromRGB(235, 140, 170), cushion = Color3.fromRGB(255, 225, 150) },
	{ wall = Color3.fromRGB(232, 228, 250), accent = Color3.fromRGB(160, 140, 220), cushion = Color3.fromRGB(255, 200, 210) },
	{ wall = Color3.fromRGB(226, 242, 230), accent = Color3.fromRGB(120, 180, 140), cushion = Color3.fromRGB(250, 235, 200) },
	{ wall = Color3.fromRGB(252, 236, 214), accent = Color3.fromRGB(230, 150, 100), cushion = Color3.fromRGB(200, 220, 255) },
}

local function buildHut(parent, center, capacity, name, index, Config)
	local hut = Build.make("Model", { Name = "PartyCafe_" .. capacity }, parent)
	local c = center
	local pal = HUT_PALETTES[index]
	local wall = pal.wall

	P(hut, "Step", V(14, 0.5, 2), c + V(0, 0.05, 8), STONE, M.Slate)
	P(hut, "Floor", V(18, 1, 14), c + V(0, 0.1, 0), Color3.fromRGB(196, 146, 112), M.WoodPlanks)
	P(hut, "BackWall", V(18, 11, 1), c + V(0, 5.6, -6.5), wall, M.Plaster)
	P(hut, "SideWallL", V(1, 11, 14), c + V(-8.5, 5.6, 0), wall, M.Plaster)
	P(hut, "SideWallR", V(1, 11, 14), c + V(8.5, 5.6, 0), wall, M.Plaster)
	P(hut, "Wainscot", V(17, 3, 0.3), c + V(0, 2, -5.9), CREAM, M.Wood)
	P(hut, "PillarL", V(3, 8, 1), c + V(-7.5, 4.6, 6.5), wall, M.Plaster)
	P(hut, "PillarR", V(3, 8, 1), c + V(7.5, 4.6, 6.5), wall, M.Plaster)
	local lintel = P(hut, "Lintel", V(18, 3, 1), c + V(0, 10.1, 6.5), Color3.fromRGB(80, 56, 46), M.Wood)
	Build.sign(lintel, name, Enum.NormalId.Back, { color = Color3.fromRGB(255, 232, 214) })

	P(hut, "Roof", V(21, 1, 17), c + V(0, 12, 0), DARK_WOOD, M.WoodPlanks)
	P(hut, "RoofTop", V(15, 1, 11), c + V(0, 13, 0), DARK_WOOD, M.WoodPlanks)
	P(hut, "Ridge", V(16, 0.6, 1.2), c + V(0, 13.8, 0), Color3.fromRGB(70, 50, 40), M.Wood)

	-- curtain strips over the door (plain cloth, slightly uneven)
	for i = -1, 1 do
		P(hut, "Noren", V(3.9, 2.4 + (i == 0 and 0.15 or 0), 0.08), c + V(i * 4, 7.4, 7.05), pal.accent, M.Fabric, { CanCollide = false })
	end

	-- Inside: low table, cushions, tea set
	P(hut, "Rug", V(12, 0.1, 8), c + V(0, 0.65, -0.5), Color3.fromRGB(255, 240, 232), M.Fabric)
	P(hut, "RugBorder", V(12.4, 0.08, 8.4), c + V(0, 0.62, -0.5), pal.accent, M.Fabric)
	P(hut, "LowTable", V(5, 0.4, 3.2), c + V(0, 2, -1), Color3.fromRGB(150, 100, 72), M.Wood)
	for _, x in ipairs({ -2.2, 2.2 }) do
		for _, z in ipairs({ -2.3, 0.3 }) do
			P(hut, "TableLeg", V(0.4, 1.3, 0.4), c + V(x, 1.15, z), DARK_WOOD, M.Wood)
		end
	end
	for k = 1, capacity do
		local angle = (k / capacity) * math.pi * 2 + 0.3
		local pos = c + V(math.cos(angle) * 4.2, 0.85, -1 + math.sin(angle) * 3.2)
		local cushion = P(hut, "Cushion", V(2.2, 0.5, 2.2), CFrame.new(pos) * CFrame.Angles(0, angle + k * 0.2, 0), (k % 2 == 0) and pal.cushion or CREAM, M.Fabric)
		Build.make("Seat", { Name = "CushionSeat", Size = V(2, 0.2, 2), CFrame = cushion.CFrame * CFrame.new(0, 0.2, 0), Anchored = true, Transparency = 1, CanCollide = false }, hut)
	end
	-- teapot + cups + a plate of dango on the table
	local top = c + V(0, 2.2, -1)
	Build.ball(hut, "Teapot", 0.9, top + V(-1, 0.4, 0), Color3.fromRGB(120, 150, 130), M.SmoothPlastic, { CanCollide = false })
	box(hut, "TeapotSpout", V(0.5, 0.15, 0.15), CFrame.new(top + V(-0.4, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(30)), Color3.fromRGB(120, 150, 130))
	box(hut, "TeapotLid", V(0.35, 0.12, 0.35), CFrame.new(top + V(-1, 0.9, 0)), Color3.fromRGB(100, 130, 110))
	for k = 1, math.min(capacity, 4) do
		Build.cylinder(hut, "TeaCup", 0.35, 0.4, top + V(0.4 + (k % 2) * 0.7, 0, -0.8 + math.floor((k - 1) / 2) * 1.4), CREAM, M.SmoothPlastic, { CanCollide = false })
	end
	Build.cylinder(hut, "Plate", 0.08, 1.1, top + V(1.5, 0, 0.6), Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
	for k = 0, 2 do
		Build.ball(hut, "Dango", 0.3, top + V(1.2 + k * 0.3, 0.2, 0.6), ({ Color3.fromRGB(255, 190, 205), Color3.fromRGB(255, 250, 240), Color3.fromRGB(170, 210, 150) })[k + 1], M.SmoothPlastic, { CanCollide = false })
	end

	-- Back wall: hanging scroll (your art), shelf with books and jars, clock
	local scroll = P(hut, "Scroll", V(2.2, 5.4, 0.1), c + V(-4.5, 6.4, -5.9), Color3.fromRGB(245, 238, 225), M.Fabric, { CanCollide = false })
	Build.artSurface(scroll, Enum.NormalId.Front, Config.ART.hutScroll, "Waiting room scroll")
	box(hut, "ScrollRod", V(2.6, 0.2, 0.2), CFrame.new(c + V(-4.5, 9.2, -5.85)), DARK_WOOD, M.Wood)
	box(hut, "ScrollWeight", V(2.4, 0.18, 0.18), CFrame.new(c + V(-4.5, 3.6, -5.85)), DARK_WOOD, M.Wood)
	local shelfCF = CFrame.new(c + V(3.2, 6.2, -5.6))
	box(hut, "Shelf", V(6, 0.2, 1), shelfCF, MID_WOOD, M.Wood)
	box(hut, "Shelf2", V(6, 0.2, 1), shelfCF * CFrame.new(0, 1.8, 0), MID_WOOD, M.Wood)
	books(hut, shelfCF * CFrame.new(-2.8, 0.1, 0), 6, index + 2)
	jar(hut, (shelfCF * CFrame.new(0.9, 0.1, 0)).Position, 0.7, 0.55, Color3.fromRGB(255, 220, 230))
	jar(hut, (shelfCF * CFrame.new(1.8, 0.1, 0)).Position, 0.5, 0.45, Color3.fromRGB(220, 240, 255), Color3.fromRGB(200, 120, 140))
	Build.plant(hut, (shelfCF * CFrame.new(-1.8, 1.9, 0)).Position, 0.6)
	books(hut, shelfCF * CFrame.new(0, 1.9, 0), 4, index + 5)
	-- a little cat plush on the top shelf, looking slightly the wrong way
	local cat = Build.ball(hut, "CatPlush", 0.8, (shelfCF * CFrame.new(2.4, 2.35, 0)).Position, Color3.fromRGB(250, 245, 240), M.Fabric, { CanCollide = false })
	for _, dx in ipairs({ -0.22, 0.22 }) do
		box(hut, "CatEar", V(0.2, 0.25, 0.2), cat.CFrame * CFrame.new(dx, 0.4, 0) * CFrame.Angles(0, math.rad(60), 0), Color3.fromRGB(250, 245, 240), M.Fabric)
	end
	box(hut, "Clock", V(1.3, 1.3, 0.15), CFrame.new(c + V(0, 8.5, -5.9)), CREAM, M.Wood)
	box(hut, "ClockHand", V(0.06, 0.5, 0.05), CFrame.new(c + V(0, 8.7, -5.8)) * CFrame.Angles(0, 0, math.rad(-35)), Color3.fromRGB(60, 40, 40))

	-- side walls: window with curtains, coat hooks, a lamp
	box(hut, "Window", V(0.2, 3.2, 4), CFrame.new(c + V(-7.95, 6, -1)), Color3.fromRGB(255, 225, 190), M.Neon)
	box(hut, "WindowFrame", V(0.25, 0.25, 4.4), CFrame.new(c + V(-7.9, 6, -1)), DARK_WOOD, M.Wood)
	for _, z in ipairs({ -3.3, 1.3 }) do
		box(hut, "Curtain", V(0.15, 3.8, 1.2), CFrame.new(c + V(-7.85, 6, z)), pal.accent, M.Fabric)
	end
	for k = 0, 2 do
		box(hut, "Hook", V(0.4, 0.15, 0.15), CFrame.new(c + V(7.85, 7, -3 + k * 1.5)), DARK_WOOD, M.Wood)
	end
	box(hut, "Scarf", V(0.15, 2.2, 0.8), CFrame.new(c + V(7.8, 5.9, -1.5)) * CFrame.Angles(math.rad(6), 0, 0), pal.cushion, M.Fabric)
	Build.cylinder(hut, "LampPole", 4, 0.2, c + V(6.3, 0.6, -4.6), DARK_WOOD, M.Wood, { CanCollide = false })
	local shade = Build.cylinder(hut, "LampShade", 1.1, 1.5, c + V(6.3, 4.4, -4.6), Color3.fromRGB(255, 240, 220), M.Fabric, { CanCollide = false })
	Build.light(shade, 0.9, 14, Color3.fromRGB(255, 205, 160), true)
	Build.plant(hut, c + V(-6.6, 0.6, 4.6), 1)
	-- a stack of board games in the corner
	for k = 0, 2 do
		box(hut, "BoardGame", V(1.8 - k * 0.15, 0.3, 1.2), CFrame.new(c + V(6.2, 0.8 + k * 0.32, 4.4)) * CFrame.Angles(0, math.rad(k * 9 - 6), 0), ({ pal.accent, CREAM, pal.cushion })[k + 1])
	end
	Build.paperLantern(hut, c + V(-9.6, 8.6, 7.6), LANTERNS[1])
	Build.paperLantern(hut, c + V(9.6, 8.6, 7.6), LANTERNS[2])
	local lamp = Build.ball(hut, "CeilingLamp", 1.2, c + V(0, 9.5, -1), Color3.fromRGB(255, 235, 205), M.Neon, { CanCollide = false })
	Build.light(lamp, 1, 18, Color3.fromRGB(255, 214, 170), true)

	local zone = P(hut, "Zone", V(15, 9, 12), c + V(0, 5, 0.5), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local status = Build.label(lintel, "0 / " .. capacity, 6, 220, 48)

	return { capacity = capacity, zone = zone, status = status, model = hut }
end

---------------------------------------------------------------------
-- Sakura Goods: Fumiko's trinket stall
---------------------------------------------------------------------

local function buildGoods(parent, cf, refs)
	local shop = Build.make("Model", { Name = "SakuraGoods" }, parent)
	local wood = Color3.fromRGB(150, 104, 74)
	local rose = Color3.fromRGB(236, 150, 172)

	P(shop, "Deck", V(13, 0.5, 9), cf * CFrame.new(0, 0.25, -1), Color3.fromRGB(170, 120, 85), M.WoodPlanks)
	P(shop, "BackWall", V(13, 9, 0.6), cf * CFrame.new(0, 4.8, -5.2), Color3.fromRGB(245, 232, 215), M.Plaster)
	for _, x in ipairs({ -6.2, 6.2 }) do
		P(shop, "Post", V(0.6, 10, 0.6), cf * CFrame.new(x, 5, 3.2), DARK_WOOD, M.Wood)
		P(shop, "SideWall", V(0.4, 9, 8), cf * CFrame.new(x, 4.8, -1), Color3.fromRGB(245, 232, 215), M.Plaster)
	end
	-- tiled roof, two slopes and a ridge
	P(shop, "RoofFront", V(15, 0.5, 6.4), cf * CFrame.new(0, 10.6, 1.6) * CFrame.Angles(math.rad(22), 0, 0), Color3.fromRGB(70, 58, 62), M.Slate)
	P(shop, "RoofBack", V(15, 0.5, 6.4), cf * CFrame.new(0, 10.6, -3.6) * CFrame.Angles(math.rad(-22), 0, 0), Color3.fromRGB(70, 58, 62), M.Slate)
	P(shop, "Ridge", V(15.4, 0.6, 0.8), cf * CFrame.new(0, 11.9, -1), Color3.fromRGB(55, 45, 48), M.Slate)

	-- hanging wooden sign on two cords
	local sign = P(shop, "Sign", V(6.5, 1.6, 0.3), cf * CFrame.new(0, 8.3, 3.6) * CFrame.Angles(0, 0, math.rad(-1.5)), Color3.fromRGB(110, 76, 58), M.Wood)
	Build.sign(sign, "Sakura Goods", Enum.NormalId.Front, { color = Color3.fromRGB(255, 236, 214) })
	for _, x in ipairs({ -2.6, 2.6 }) do
		box(shop, "Cord", V(0.08, 1.4, 0.08), cf * CFrame.new(x, 9.7, 3.6), Color3.fromRGB(60, 40, 35))
	end
	-- short noren curtain under the roof edge
	for i = -2, 2 do
		box(shop, "Noren", V(2.4, 1.2, 0.06), cf * CFrame.new(i * 2.5, 9.3, 3.9), (i % 2 == 0) and rose or CREAM, M.Fabric)
	end

	-- the counter, covered in trinkets
	local counter = P(shop, "Counter", V(10, 3.2, 2.4), cf * CFrame.new(0, 2.1, 1.6), wood, M.WoodPlanks)
	P(shop, "CounterTop", V(10.4, 0.25, 2.8), cf * CFrame.new(0, 3.8, 1.6), Color3.fromRGB(230, 205, 175), M.Wood)
	box(shop, "Runner", V(10.5, 0.05, 1.2), cf * CFrame.new(0, 3.95, 1.6), rose, M.Fabric)
	local topCF = cf * CFrame.new(0, 3.93, 1.6)
	-- tray of omamori charms
	box(shop, "CharmTray", V(2.2, 0.15, 1.2), topCF * CFrame.new(-3.6, 0.08, 0), Color3.fromRGB(120, 80, 60), M.Wood)
	for k = 0, 5 do
		box(shop, "Omamori", V(0.28, 0.5, 0.08), topCF * CFrame.new(-4.4 + k * 0.32, 0.4, (k % 2) * 0.2 - 0.1) * CFrame.Angles(math.rad(-20), 0, math.rad((k % 3 - 1) * 6)), ({ RED, rose, Color3.fromRGB(120, 160, 220), Color3.fromRGB(240, 200, 90) })[k % 4 + 1], M.Fabric)
	end
	-- candy jar
	jar(shop, (topCF * CFrame.new(-1.6, 0, 0.1)).Position, 1.1, 0.9, Color3.fromRGB(230, 245, 255), Color3.fromRGB(230, 120, 150))
	for k = 0, 7 do
		Build.ball(shop, "Candy", 0.22, (topCF * CFrame.new(-1.6 + math.cos(k) * 0.22, 0.2 + (k % 3) * 0.2, 0.1 + math.sin(k) * 0.22)).Position, ({ Color3.fromRGB(255, 160, 190), Color3.fromRGB(255, 230, 140), Color3.fromRGB(170, 220, 255) })[k % 3 + 1], M.SmoothPlastic, { CanCollide = false })
	end
	-- daruma doll
	local daruma = Build.ball(shop, "Daruma", 0.9, (topCF * CFrame.new(0, 0.42, -0.2)).Position, RED, M.SmoothPlastic, { CanCollide = false })
	box(shop, "DarumaFace", V(0.5, 0.42, 0.1), daruma.CFrame * CFrame.new(0, 0.05, 0.4), Color3.fromRGB(255, 240, 225))
	-- lucky cat
	local catBody = box(shop, "LuckyCat", V(0.7, 0.8, 0.6), topCF * CFrame.new(1.3, 0.4, -0.1), Color3.new(1, 1, 1))
	box(shop, "LuckyCatHead", V(0.75, 0.6, 0.6), catBody.CFrame * CFrame.new(0, 0.65, 0), Color3.new(1, 1, 1))
	box(shop, "LuckyCatPaw", V(0.2, 0.45, 0.2), catBody.CFrame * CFrame.new(0.4, 0.75, 0.05) * CFrame.Angles(0, 0, math.rad(-15)), Color3.new(1, 1, 1))
	box(shop, "LuckyCatBib", V(0.5, 0.2, 0.62), catBody.CFrame * CFrame.new(0, 0.35, 0), RED, M.Fabric)
	-- postcard stand
	box(shop, "CardStand", V(1.2, 0.9, 0.5), topCF * CFrame.new(2.8, 0.45, -0.2) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(120, 80, 60), M.Wood)
	for k = 0, 2 do
		box(shop, "Postcard", V(0.35, 0.5, 0.04), topCF * CFrame.new(2.45 + k * 0.38, 0.75, 0) * CFrame.Angles(math.rad(-15), 0, math.rad((k - 1) * 4)), ({ Color3.fromRGB(255, 210, 220), Color3.fromRGB(200, 230, 250), Color3.fromRGB(250, 240, 200) })[k + 1])
	end
	-- tiny shop bell and a cash box
	Build.ball(shop, "CounterBell", 0.35, (topCF * CFrame.new(4.3, 0.18, 0.5)).Position, Color3.fromRGB(220, 180, 90), M.Metal, { CanCollide = false })
	box(shop, "CashBox", V(0.9, 0.5, 0.6), topCF * CFrame.new(4.2, 0.25, -0.4), Color3.fromRGB(150, 160, 170), M.Metal)

	-- back shelves full of little things
	for level = 0, 2 do
		local shelfCF = cf * CFrame.new(0, 2.6 + level * 2, -4.5)
		box(shop, "Shelf", V(11, 0.2, 1.2), shelfCF, MID_WOOD, M.Wood)
		for k = 0, 9 do
			local x = -5 + k * 1.1 + ((k * level) % 3) * 0.08
			local kind = (k + level) % 4
			local color = ({ rose, CREAM, Color3.fromRGB(170, 210, 240), Color3.fromRGB(250, 220, 140), Color3.fromRGB(190, 220, 170) })[(k * 3 + level) % 5 + 1]
			if kind == 0 then
				jar(shop, (shelfCF * CFrame.new(x, 0.1, 0)).Position, 0.6, 0.5, color)
			elseif kind == 1 then
				Build.ball(shop, "Plush", 0.6, (shelfCF * CFrame.new(x, 0.4, 0)).Position, color, M.Fabric, { CanCollide = false })
			elseif kind == 2 then
				box(shop, "GiftBox", V(0.6, 0.5, 0.6), shelfCF * CFrame.new(x, 0.35, 0) * CFrame.Angles(0, math.rad(k * 13), 0), color)
			else
				Build.ball(shop, "MiniDaruma", 0.5, (shelfCF * CFrame.new(x, 0.35, 0)).Position, RED, M.SmoothPlastic, { CanCollide = false })
			end
		end
	end

	-- wind chimes along the front
	for k = 0, 3 do
		local pos = cf * CFrame.new(-4.5 + k * 3, 8.6, 3.2)
		box(shop, "ChimeString", V(0.04, 1, 0.04), pos * CFrame.new(0, -0.5, 0), Color3.fromRGB(240, 240, 240))
		Build.ball(shop, "Chime", 0.45, (pos * CFrame.new(0, -1.2, 0)).Position, ({ Color3.fromRGB(200, 230, 255), rose, Color3.fromRGB(255, 240, 200), Color3.fromRGB(200, 240, 210) })[k + 1], M.Glass, { CanCollide = false, Transparency = 0.2 })
	end
	-- crates, a potted plant and lanterns outside
	for k = 0, 2 do
		box(shop, "Crate", V(1.6, 1.2, 1.6), cf * CFrame.new(7.4, 0.6 + (k == 2 and 1.2 or 0), 1 + (k == 1 and 1.7 or 0)) * CFrame.Angles(0, math.rad(k * 11), 0), Color3.fromRGB(190, 150, 105), M.WoodPlanks)
	end
	Build.plant(shop, (cf * CFrame.new(-7.4, 0, 2.2)).Position, 1.2)
	Build.paperLantern(shop, (cf * CFrame.new(-6.2, 7.6, 3.6)).Position, LANTERNS[2])
	Build.paperLantern(shop, (cf * CFrame.new(6.2, 7.6, 3.6)).Position, LANTERNS[1])

	refs.shopPrompt = Build.prompt(counter, "Browse", "Sakura Goods", 0, 10)
	refs.shopkeeperSpot = { ground = (cf * CFrame.new(0, 0.5, -1.2)).Position, facing = (cf * CFrame.new(0, 0.5, 6)).Position }
	return shop
end

---------------------------------------------------------------------
-- Break Room: arcade machines, a ball, snacks, places to sit
---------------------------------------------------------------------

local function buildArcade(parent, center, refs, Config)
	local room = Build.make("Model", { Name = "BreakRoom" }, parent)
	local c = center
	P(room, "Deck", V(26, 0.6, 18), c + V(0, 0.3, 0), Color3.fromRGB(176, 128, 92), M.WoodPlanks)
	for _, x in ipairs({ -12.5, 0, 12.5 }) do
		for _, z in ipairs({ -8.5, 8.5 }) do
			P(room, "Post", V(0.7, 10, 0.7), c + V(x, 5.3, z), DARK_WOOD, M.Wood)
		end
	end
	P(room, "RoofL", V(28, 0.5, 10.5), CFrame.new(c + V(0, 11.4, -4.6)) * CFrame.Angles(math.rad(-16), 0, 0), Color3.fromRGB(80, 62, 66), M.Slate)
	P(room, "RoofR", V(28, 0.5, 10.5), CFrame.new(c + V(0, 11.4, 4.6)) * CFrame.Angles(math.rad(16), 0, 0), Color3.fromRGB(80, 62, 66), M.Slate)
	P(room, "Ridge", V(28.4, 0.6, 0.9), c + V(0, 12.9, 0), Color3.fromRGB(60, 46, 50), M.Slate)
	P(room, "BackWall", V(26, 8, 0.4), c + V(0, 4.6, -8.8), Color3.fromRGB(245, 230, 215), M.Plaster)
	Build.lanternString(room, c + V(-12.5, 9.6, -8.5), c + V(12.5, 9.6, -8.5), 9, LANTERNS)
	Build.lanternString(room, c + V(-12.5, 9.6, 8.5), c + V(12.5, 9.6, 8.5), 9, LANTERNS)
	local sign = P(room, "Sign", V(6, 1.4, 0.3), c + V(0, 9, 8.9), Color3.fromRGB(110, 76, 58), M.Wood)
	Build.sign(sign, "Break Room", Enum.NormalId.Back, { color = Color3.fromRGB(255, 236, 214) })
	Build.sign(sign, "Break Room", Enum.NormalId.Front, { color = Color3.fromRGB(255, 236, 214) })

	-- two arcade machines against the back wall
	refs.arcade = {}
	for i, x in ipairs({ -8, -3.5 }) do
		local base = c + V(x, 0.6, -7)
		local body = (i == 1) and Color3.fromRGB(236, 150, 172) or Color3.fromRGB(150, 140, 220)
		P(room, "Cabinet", V(3.4, 6.4, 2.6), base + V(0, 3.2, 0), body, M.SmoothPlastic)
		local screen = P(room, "Screen", V(2.6, 2, 0.1), CFrame.new(base + V(0, 4.3, 1.2)) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(20, 16, 24), M.SmoothPlastic, { CanCollide = false })
		local screenGui = Build.artSurface(screen, Enum.NormalId.Back, Config.ART.arcadeScreen, "Arcade attract screen")
		local best = Build.make("TextLabel", { Name = "Best", Size = UDim2.fromScale(1, 0.22), Position = UDim2.fromScale(0, 0.78), BackgroundTransparency = 0.3, BackgroundColor3 = Color3.fromRGB(30, 20, 34), BorderSizePixel = 0, Text = "best: nobody yet", TextScaled = true, FontFace = Build.SOFT, TextColor3 = Color3.fromRGB(255, 230, 240) }, screenGui)
		local marquee = P(room, "Marquee", V(3.4, 0.9, 0.2), base + V(0, 6.1, 1.3), Color3.fromRGB(255, 240, 230), M.SmoothPlastic, { CanCollide = false })
		Build.artSurface(marquee, Enum.NormalId.Back, Config.ART.arcadeMarquee, "Arcade sign")
		local panel = P(room, "Controls", V(3.2, 0.3, 1.2), CFrame.new(base + V(0, 3.1, 1.8)) * CFrame.Angles(math.rad(15), 0, 0), Color3.fromRGB(40, 32, 46), M.SmoothPlastic)
		for b = 0, 2 do
			Build.cylinder(room, "Button", 0.15, 0.35, (panel.CFrame * CFrame.new(0.2 + b * 0.5, 0.12, 0)).Position, ({ RED, Color3.fromRGB(255, 220, 90), Color3.fromRGB(110, 180, 240) })[b + 1], M.SmoothPlastic, { CanCollide = false })
		end
		box(room, "Joystick", V(0.12, 0.5, 0.12), panel.CFrame * CFrame.new(-0.8, 0.3, 0), Color3.fromRGB(30, 30, 30))
		Build.ball(room, "JoystickTop", 0.3, (panel.CFrame * CFrame.new(-0.8, 0.6, 0)).Position, RED, M.SmoothPlastic, { CanCollide = false })
		Build.light(screen, 0.6, 8, Color3.fromRGB(255, 180, 220))
		table.insert(refs.arcade, { prompt = Build.prompt(panel, "Play Mochi Catch", "Arcade", 0, 8), best = best })
	end
	refs.arcadeSpot = { ground = c + V(-8, 0.6, -4.2), facing = c + V(-8, 0.6, -8) }

	-- capsule toy machine
	Build.cylinder(room, "GachaBase", 2.2, 1.8, c + V(1, 0.6, -7.4), RED, M.SmoothPlastic)
	Build.ball(room, "GachaGlobe", 1.9, c + V(1, 3.7, -7.4), Color3.fromRGB(230, 245, 255), M.Glass, { Transparency = 0.3, CanCollide = false })
	for k = 0, 5 do
		Build.ball(room, "Capsule", 0.45, c + V(1 + math.cos(k) * 0.45, 3.2 + (k % 2) * 0.4, -7.4 + math.sin(k) * 0.45), LANTERNS[k % 4 + 1], M.SmoothPlastic, { CanCollide = false })
	end

	-- vending machine (glowing front, rows of drinks)
	local vend = P(room, "VendingMachine", V(3.6, 6.6, 2.6), c + V(5.6, 3.9, -7.2), Color3.fromRGB(220, 230, 240), M.SmoothPlastic)
	box(room, "VendGlass", V(3, 4, 0.1), CFrame.new(c + V(5.6, 4.8, -5.85)), Color3.fromRGB(255, 250, 240), M.Neon).Transparency = 0.3
	for row = 0, 2 do
		for col = 0, 3 do
			Build.cylinder(room, "Can", 0.6, 0.4, c + V(4.5 + col * 0.72, 3.3 + row * 1.25, -5.95), ({ RED, Color3.fromRGB(120, 180, 240), Color3.fromRGB(255, 200, 90), Color3.fromRGB(150, 210, 150) })[(row + col) % 4 + 1], M.SmoothPlastic, { CanCollide = false })
		end
	end
	Build.light(vend, 0.7, 10, Color3.fromRGB(230, 240, 255))

	-- seating: low table with a board game, cushions, a bench
	P(room, "LowTable", V(4, 0.4, 3), c + V(6, 1.8, 2), MID_WOOD, M.Wood)
	P(room, "TableBase", V(3, 1, 2), c + V(6, 1.1, 2), DARK_WOOD, M.Wood)
	for gx = 0, 3 do
		for gz = 0, 3 do
			box(room, "BoardSquare", V(0.6, 0.05, 0.6), CFrame.new(c + V(5.1 + gx * 0.6, 2.03, 1.1 + gz * 0.6)), ((gx + gz) % 2 == 0) and CREAM or Color3.fromRGB(90, 70, 70))
		end
	end
	for k, off in ipairs({ V(3.3, 0, 2), V(8.7, 0, 2), V(6, 0, 4.6) }) do
		local cushion = P(room, "Cushion", V(2, 0.5, 2), c + off + V(0, 0.85, 0), ({ Color3.fromRGB(255, 205, 215), Color3.fromRGB(200, 220, 255), Color3.fromRGB(255, 235, 180) })[k], M.Fabric)
		Build.make("Seat", { Name = "CushionSeat", Size = V(1.8, 0.2, 1.8), CFrame = cushion.CFrame * CFrame.new(0, 0.2, 0), Anchored = true, Transparency = 1, CanCollide = false }, room)
	end
	Build.chair(room, CFrame.lookAt(c + V(-10, 0.6, 5), c + V(-6, 0.6, 2)), Color3.fromRGB(255, 220, 160))
	Build.chair(room, CFrame.lookAt(c + V(-7.5, 0.6, 6.4), c + V(-6, 0.6, 2)), Color3.fromRGB(200, 230, 210))
	Build.plant(room, c + V(11.5, 0.6, -7.5), 1.2)
	Build.plant(room, c + V(-11.5, 0.6, 7.5), 1)
	Build.cylinder(room, "Bin", 1.4, 1, c + V(10.8, 0.6, 7.4), Color3.fromRGB(150, 160, 150), M.Metal)

	-- a temari ball to kick around together (real physics)
	local ball = Build.ball(room, "TemariBall", 2.2, c + V(-4, 2.5, 3), Color3.fromRGB(255, 120, 150), M.Fabric, { Anchored = false })
	ball.CustomPhysicalProperties = PhysicalProperties.new(0.2, 0.4, 0.6)
	refs.ball = { part = ball, home = ball.Position }
	return room
end

---------------------------------------------------------------------
-- Leaderboard board + donation box near the spawn
---------------------------------------------------------------------

local function buildLeaderboard(parent, ground, facing)
	local model = Build.make("Model", { Name = "Leaderboards" }, parent)
	local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z))
	for _, x in ipairs({ -7.6, 7.6 }) do
		P(model, "Post", V(0.8, 13, 0.8), cf * CFrame.new(x, 6.5, 0), DARK_WOOD, M.Wood)
	end
	P(model, "Roof", V(18, 0.6, 3), cf * CFrame.new(0, 13.2, 0.3), Color3.fromRGB(70, 58, 62), M.Slate)
	P(model, "Backing", V(15, 10, 0.5), cf * CFrame.new(0, 7.4, 0), Color3.fromRGB(120, 84, 62), M.Wood)
	local screen = P(model, "LeaderboardScreen", V(14, 9, 0.2), cf * CFrame.new(0, 7.4, -0.35), Color3.fromRGB(46, 32, 48), M.SmoothPlastic)
	screen:SetAttribute("Leaderboard", true)
	Build.light(screen, 0.4, 12, Color3.fromRGB(255, 210, 220))
	Build.paperLantern(model, (cf * CFrame.new(-8.6, 11, -0.8)).Position, LANTERNS[1])
	Build.paperLantern(model, (cf * CFrame.new(8.6, 11, -0.8)).Position, LANTERNS[2])
	return screen
end

local function buildDonationBox(parent, ground, refs)
	local model = Build.make("Model", { Name = "LanternFund" }, parent)
	local boxPart = P(model, "DonationBox", V(2.6, 2.4, 2), ground + V(0, 1.2, 0), Color3.fromRGB(150, 100, 72), M.WoodPlanks)
	box(model, "Slot", V(1.4, 0.05, 0.2), CFrame.new(ground + V(0, 2.42, 0)), Color3.fromRGB(30, 20, 20))
	local sign = P(model, "FundSign", V(3.2, 1.2, 0.2), ground + V(0, 3.5, -0.2), CREAM, M.Wood, { CanCollide = false })
	Build.sign(sign, "lantern fund", Enum.NormalId.Front, { color = Color3.fromRGB(150, 70, 100), font = Build.HAND })
	Build.sign(sign, "lantern fund", Enum.NormalId.Back, { color = Color3.fromRGB(150, 70, 100), font = Build.HAND })
	for k = 0, 2 do
		Build.paperLantern(model, ground + V(-2 + k * 2, 0.8, 1.8), LANTERNS[k + 1])
	end
	refs.donatePrompt = Build.prompt(boxPart, "Donate", "Lantern Fund", 0, 9)
end

---------------------------------------------------------------------
-- Shrine
---------------------------------------------------------------------

local function foxStatue(parent, ground, facing)
	local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z))
	P(parent, "Pedestal", V(2.2, 2.4, 2.2), cf * CFrame.new(0, 1.2, 0), STONE, M.Slate)
	local stone = Color3.fromRGB(225, 220, 212)
	box(parent, "FoxBody", V(1, 1.6, 1.4), cf * CFrame.new(0, 3.2, 0.1), stone, M.Slate)
	local head = box(parent, "FoxHead", V(0.9, 0.8, 0.9), cf * CFrame.new(0, 4.3, -0.3) * CFrame.Angles(0, math.rad(8), 0), stone, M.Slate)
	box(parent, "FoxSnout", V(0.4, 0.35, 0.5), head.CFrame * CFrame.new(0, -0.1, -0.6), stone, M.Slate)
	for _, x in ipairs({ -0.28, 0.28 }) do
		box(parent, "FoxEar", V(0.25, 0.5, 0.15), head.CFrame * CFrame.new(x, 0.55, 0), stone, M.Slate)
	end
	box(parent, "FoxBib", V(1.05, 0.5, 0.2), cf * CFrame.new(0, 3.7, -0.62), RED, M.Fabric)
	box(parent, "FoxTail", V(0.5, 1.4, 0.5), cf * CFrame.new(0.35, 3.4, 0.95) * CFrame.Angles(math.rad(-25), 0, math.rad(-15)), stone, M.Slate)
end

local function buildShrine(parent, center, refs)
	local shrine = Build.make("Model", { Name = "Shrine" }, parent)
	local c = center

	P(shrine, "Platform", V(30, 1.2, 26), c + V(0, 0.6, 0), STONE, M.Slate)
	for i = 0, 2 do
		P(shrine, "Step", V(10, 0.4, 1.6), c + V(-16 - i * 1.6, 1.0 - i * 0.4, 0), STONE, M.Slate)
	end

	-- the shrine building (faces west, toward the festival)
	local base = c + V(6, 1.2, 0)
	P(shrine, "Floor", V(12, 1, 14), base + V(0, 0.5, 0), Color3.fromRGB(140, 100, 75), M.WoodPlanks)
	for _, x in ipairs({ -5.5, 5.5 }) do
		for _, z in ipairs({ -6.5, 6.5 }) do
			Build.cylinder(shrine, "Pillar", 9, 0.9, base + V(x, 1, z), RED, M.SmoothPlastic)
		end
	end
	P(shrine, "BackWall", V(0.6, 8, 13), base + V(5.5, 5, 0), Color3.fromRGB(240, 230, 215), M.Plaster)
	P(shrine, "Roof", V(16, 1.2, 18), base + V(0, 10.6, 0), Color3.fromRGB(55, 45, 45), M.Slate)
	P(shrine, "Roof2", V(12, 1, 14), base + V(0, 11.6, 0), Color3.fromRGB(55, 45, 45), M.Slate)
	P(shrine, "Beam", V(0.8, 0.8, 14), base + V(-5.5, 9.4, 0), RED)
	-- thick rope across the front with paper streamers
	P(shrine, "Shimenawa", V(13, 0.7, 0.7), CFrame.new(base + V(-5.9, 8.6, 0)) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(215, 190, 140), M.Fabric, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	for k = 0, 4 do
		local z = -4.8 + k * 2.4
		for seg = 0, 2 do
			box(shrine, "Shide", V(0.05, 0.5, 0.35), CFrame.new(base + V(-5.95, 8 - seg * 0.45, z + ((seg % 2) * 0.2 - 0.1))), Color3.new(1, 1, 1))
		end
	end

	-- bell + rope + offering box
	local bell = Build.ball(shrine, "Bell", 1.6, base + V(-5.2, 8.2, 0), Color3.fromRGB(215, 175, 90), M.Metal)
	P(shrine, "BellRope", V(0.35, 5.5, 0.35), base + V(-5.6, 4.6, 0), Color3.fromRGB(230, 70, 60), M.Fabric, { CanCollide = false })
	local offering = P(shrine, "OfferingBox", V(2.4, 2, 4), base + V(-4, 2, 0), Color3.fromRGB(120, 80, 55), M.Wood)
	for k = 0, 4 do
		box(shrine, "Slat", V(2.42, 0.1, 0.2), CFrame.new(base + V(-4, 3.02, -1.6 + k * 0.8)), DARK_WOOD, M.Wood)
	end
	refs.bell = bell
	refs.bellPrompt = Build.prompt(offering, "Ring the bell", "Shrine", 0, 10)
	-- fruit offering on a little stand inside
	P(shrine, "OfferingStand", V(1.6, 1.4, 1.6), base + V(3.5, 1.7, 0), Color3.fromRGB(230, 220, 200), M.Wood)
	for k = 0, 3 do
		Build.ball(shrine, "Orange", 0.55, base + V(3.5 + (k % 2) * 0.4 - 0.2, 2.7 + math.floor(k / 3) * 0.4, (k % 3) * 0.4 - 0.4), Color3.fromRGB(255, 160, 60), M.SmoothPlastic, { CanCollide = false })
	end
	-- sake barrels stacked by the wall
	for k = 0, 2 do
		local pos = base + V(4, (k == 2 and 1.6 or 0), 8.6 + (k == 1 and 1.7 or 0) - (k == 2 and 0.85 or 0))
		Build.cylinder(shrine, "Barrel", 1.6, 1.6, pos, Color3.fromRGB(250, 248, 240), M.SmoothPlastic)
		Build.cylinder(shrine, "BarrelBand", 0.3, 1.65, pos + V(0, 0.6, 0), RED, M.Fabric)
	end

	-- omikuji (the lucky box) + fortune rack
	local omikuji = P(shrine, "OmikujiBox", V(2, 3, 2), c + V(-6, 2.7, 9), RED, M.Wood)
	local sign = P(shrine, "OmikujiSign", V(2.6, 1, 0.2), c + V(-6, 4.8, 9), CREAM, M.Wood)
	sign.CFrame = CFrame.lookAt(sign.Position, sign.Position + V(-1, 0, 0))
	Build.sign(sign, "おみくじ", Enum.NormalId.Front, { color = RED })
	refs.fortunePrompt = Build.prompt(omikuji, "Draw a fortune", "Omikuji", 0.5, 10)
	P(shrine, "RackTop", V(0.3, 0.3, 8), c + V(-8, 5, -9), DARK_WOOD, M.Wood)
	P(shrine, "RackPost", V(0.4, 4.5, 0.4), c + V(-8, 3.5, -12.8), DARK_WOOD, M.Wood)
	P(shrine, "RackPost", V(0.4, 4.5, 0.4), c + V(-8, 3.5, -5.2), DARK_WOOD, M.Wood)
	for k = 0, 13 do
		box(shrine, "Paper", V(0.1, 0.9, 0.3), CFrame.new(c + V(-8, 4.4, -12.4 + k * 0.55)) * CFrame.Angles(math.rad((k % 3 - 1) * 8), 0, 0), Color3.new(1, 1, 1))
	end

	-- ema: wooden wish plaques hanging on a frame
	P(shrine, "EmaFrame", V(0.4, 0.4, 6.6), c + V(-3, 5.4, -9.5), DARK_WOOD, M.Wood)
	for _, z in ipairs({ -12.6, -6.4 }) do
		P(shrine, "EmaPost", V(0.4, 4.2, 0.4), c + V(-3, 3.3, z), DARK_WOOD, M.Wood)
	end
	P(shrine, "EmaRoof", V(1.6, 0.25, 7.2), c + V(-3, 5.8, -9.5), Color3.fromRGB(70, 58, 62), M.Slate)
	for k = 0, 9 do
		local row = k % 2
		box(shrine, "Ema", V(0.08, 0.7, 0.9), CFrame.new(c + V(-3 + row * 0.12, 4.7 - row * 0.8, -12 + math.floor(k / 2) * 1.2 + row * 0.5)) * CFrame.Angles(math.rad((k % 3 - 1) * 7), 0, 0), Color3.fromRGB(225, 190, 140), M.Wood)
	end

	-- water basin with ladles
	P(shrine, "BasinStone", V(4, 2, 2.4), c + V(-9, 2.2, 3.6), STONE, M.Slate)
	box(shrine, "BasinWater", V(3.4, 0.1, 1.8), CFrame.new(c + V(-9, 3.2, 3.6)), Color3.fromRGB(120, 170, 200), M.Glass).Transparency = 0.3
	for k = 0, 1 do
		box(shrine, "LadleHandle", V(0.08, 0.08, 1.8), CFrame.new(c + V(-9.6 + k * 1.1, 3.35, 3.6)) * CFrame.Angles(math.rad(-10), math.rad(20 - k * 30), 0), Color3.fromRGB(200, 170, 120), M.Wood)
	end

	-- incense burner with smoke
	Build.cylinder(shrine, "IncenseBurner", 1.4, 1.6, c + V(-11, 1.2, -3), Color3.fromRGB(120, 95, 60), M.Metal)
	local smoke = box(shrine, "IncenseTop", V(1.2, 0.1, 1.2), CFrame.new(c + V(-11, 2.65, -3)), Color3.fromRGB(80, 70, 60))
	Build.make("ParticleEmitter", { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(230, 225, 235)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) }), Size = NumberSequence.new(0.4, 2), Lifetime = NumberRange.new(3, 5), Rate = 4, Speed = NumberRange.new(1, 1.6), SpreadAngle = Vector2.new(10, 10), Acceleration = V(0.3, 0.2, 0) }, smoke)

	foxStatue(shrine, c + V(-14, 1.2, -5), c + V(-30, 1.2, -5))
	foxStatue(shrine, c + V(-14, 1.2, 5), c + V(-30, 1.2, 5))
	Build.stoneLantern(shrine, c + V(-12, 1.2, -8))
	Build.stoneLantern(shrine, c + V(-12, 1.2, 8))
	Build.sakuraTree(shrine, c + V(4, 1.2, -16), 1.3, 99)
	Build.sakuraTree(shrine, c + V(4, 1.2, 16), 1.2, 98)
	-- a broom leaning on a pillar and a bucket
	box(shrine, "LeaningBroom", V(0.2, 4.5, 0.2), CFrame.new(base + V(-4.9, 2.2, 7.2)) * CFrame.Angles(math.rad(14), 0, 0), Color3.fromRGB(170, 130, 90), M.Wood)
	Build.cylinder(shrine, "Bucket", 1, 1, base + V(-3.5, 0, 7.8), Color3.fromRGB(150, 110, 75), M.Wood)

	local torii = Build.torii(shrine, c + V(-22, 0, 0), 10, 13)
	torii.WorldPivot = CFrame.new(c + V(-22, 0, 0))
	torii:PivotTo(CFrame.new(c + V(-22, 0, 0)) * CFrame.Angles(0, math.rad(90), 0))

	refs.keeperSpot = { ground = c + V(-19, 0, -4), facing = c + V(-19, 0, 4) }
	refs.bellSpot = { ground = c + V(-2.6, 1.2, 0), facing = base + V(-4, 1.2, 0) }
end

---------------------------------------------------------------------
-- Koi pond: real water, rocky banks, a bridge with a little roof
---------------------------------------------------------------------

local POND_BLOBS = { { V(-10, 0, 0), 13 }, { V(6, 0, -2), 12 }, { V(15, 0, 3), 9 } }

local function inPond(c, pos, margin)
	for _, blob in ipairs(POND_BLOBS) do
		local d = (V(pos.X, 0, pos.Z) - V(c.X + blob[1].X, 0, c.Z + blob[1].Z)).Magnitude
		if d < blob[2] - (margin or 0) then
			return true
		end
	end
	return false
end

local function buildPond(parent, center, refs, terrain)
	local pond = Build.make("Model", { Name = "Pond" }, parent)
	local c = center
	local rockColors = { Color3.fromRGB(150, 145, 140), Color3.fromRGB(125, 122, 118), Color3.fromRGB(170, 162, 150) }

	if terrain then
		for _, blob in ipairs(POND_BLOBS) do
			terrain:FillCylinder(CFrame.new(c + blob[1] + V(0, -2, 0)), 4, blob[2], M.Water)
			terrain:FillCylinder(CFrame.new(c + blob[1] + V(0, -4.6, 0)), 1.2, blob[2], M.Mud)
		end
		-- rocky bank: terrain rock all around the edge
		for _, blob in ipairs(POND_BLOBS) do
			for k = 0, 27 do
				local angle = k / 28 * math.pi * 2
				local pos = c + blob[1] + V(math.cos(angle) * blob[2], -0.6, math.sin(angle) * blob[2])
				if not inPond(c, pos, 1.5) then
					terrain:FillBall(pos, 1.3 + (k % 3) * 0.5, M.Rock)
				end
			end
		end
	else
		P(pond, "Water", V(46, 0.3, 26), c + V(2, 0.1, 0), Color3.fromRGB(110, 160, 190), M.Glass, { Transparency = 0.3, CanCollide = false })
	end

	-- big rocks along the bank, half sunk, all different
	for _, blob in ipairs(POND_BLOBS) do
		for k = 0, 9 do
			local angle = k / 10 * math.pi * 2 + blob[2]
			local pos = c + blob[1] + V(math.cos(angle) * (blob[2] + 0.5), 0.1, math.sin(angle) * (blob[2] + 0.5))
			if not inPond(c, pos, 0.5) and math.abs(pos.X - c.X) > 4 then
				local size = 1.6 + ((k * 7) % 5) * 0.4
				P(pond, "BankRock", V(size * 1.3, size * 0.8, size), CFrame.new(pos) * CFrame.Angles(math.rad((k * 31) % 20 - 10), math.rad(k * 47), math.rad((k * 13) % 16 - 8)), rockColors[k % 3 + 1], M.Rock)
			end
		end
	end

	-- arched bridge across the middle (runs north-south)
	local bridgeWood = Color3.fromRGB(150, 100, 72)
	local railRed = Color3.fromRGB(200, 60, 50)
	local function bridgeY(i)
		return 1.6 + math.cos(i / 5 * math.pi / 2) * 2.2
	end
	for i = -5, 5 do
		local z = i * 3.6
		P(pond, "BridgeDeck", V(6, 0.5, 3.8), c + V(0, bridgeY(i), z), bridgeWood, M.WoodPlanks)
		for _, dx in ipairs({ -3, 3 }) do
			P(pond, "BridgePost", V(0.4, 2.4, 0.4), c + V(dx, bridgeY(i) + 1.2, z), railRed)
		end
	end
	for _, dx in ipairs({ -3, 3 }) do
		for i = -5, 4 do
			local a, b = c + V(dx, bridgeY(i) + 2.3, i * 3.6), c + V(dx, bridgeY(i + 1) + 2.3, (i + 1) * 3.6)
			P(pond, "BridgeRail", V(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), railRed)
		end
	end
	-- the little canopy over the top of the bridge
	local topY = bridgeY(0)
	for _, dx in ipairs({ -3, 3 }) do
		for _, z in ipairs({ -3.6, 3.6 }) do
			P(pond, "CanopyPost", V(0.45, 6, 0.45), c + V(dx, topY + 3.2, z), railRed)
		end
	end
	P(pond, "CanopyL", V(4.4, 0.35, 10), CFrame.new(c + V(-1.9, topY + 6.8, 0)) * CFrame.Angles(0, 0, math.rad(24)), Color3.fromRGB(70, 58, 62), M.Slate)
	P(pond, "CanopyR", V(4.4, 0.35, 10), CFrame.new(c + V(1.9, topY + 6.8, 0)) * CFrame.Angles(0, 0, math.rad(-24)), Color3.fromRGB(70, 58, 62), M.Slate)
	P(pond, "CanopyRidge", V(0.6, 0.5, 10.4), c + V(0, topY + 7.7, 0), Color3.fromRGB(55, 45, 48), M.Slate)
	Build.paperLantern(pond, c + V(0, topY + 5.2, -3.6), LANTERNS[2])
	Build.paperLantern(pond, c + V(0, topY + 5.2, 3.6), LANTERNS[1])

	-- lily pads, lotus, reeds
	for k = 1, 16 do
		local pos = c + V(((k * 53) % 44) - 22, 0.05, ((k * 29) % 22) - 11)
		if inPond(c, pos, 2) and math.abs(pos.X - c.X) > 4 then
			Build.cylinder(pond, "LilyPad", 0.08, 2 + (k % 3) * 0.5, pos, Color3.fromRGB(110, 170, 100), M.SmoothPlastic, { CanCollide = false })
			if k % 3 == 0 then
				Build.ball(pond, "Lotus", 0.8, pos + V(0, 0.35, 0), Color3.fromRGB(255, 190, 210), M.SmoothPlastic, { CanCollide = false })
			end
		end
	end
	for _, blob in ipairs(POND_BLOBS) do
		for k = 0, 3 do
			local angle = k * 1.7 + blob[2]
			local pos = c + blob[1] + V(math.cos(angle) * (blob[2] - 1), -1, math.sin(angle) * (blob[2] - 1))
			if math.abs(pos.X - c.X) > 4 then
				for r = 0, 4 do
					box(pond, "Reed", V(0.12, 3 + (r % 3) * 0.6, 0.12), CFrame.new(pos + V((r % 3) * 0.3 - 0.3, 1.5, math.floor(r / 3) * 0.3)) * CFrame.Angles(math.rad((r - 2) * 5), 0, math.rad((r % 2) * 6 - 3)), Color3.fromRGB(110, 150, 80), M.Grass)
				end
			end
		end
	end

	-- the dock where Hina feeds the koi
	local dockCenter = c + V(22, 0.7, 3)
	local dock = P(pond, "Dock", V(7, 0.5, 4), dockCenter, MID_WOOD, M.WoodPlanks)
	for _, dx in ipairs({ -3, 3 }) do
		for _, dz in ipairs({ -1.7, 1.7 }) do
			P(pond, "DockPost", V(0.5, 3, 0.5), dockCenter + V(dx, -1.2, dz), DARK_WOOD, M.Wood)
		end
	end
	refs.koiPrompt = Build.prompt(dock, "Feed the koi", "Koi Pond", 0.5, 10)
	refs.feederSpot = { ground = dockCenter + V(-1.5, 0.25, -1), facing = dockCenter + V(-8, 0.25, -1) }
	refs.dockSpot = c + V(16, -0.6, 3)

	-- stepping stones from the path
	for k = 0, 4 do
		Build.cylinder(pond, "SteppingStone", 0.4, 2.2 - (k % 2) * 0.3, c + V(30 - k * 2.6, -0.1, 0 + math.sin(k) * 1.5), STONE, M.Slate)
	end

	-- koi fish
	refs.koi = {}
	local colors = { Color3.fromRGB(255, 130, 50), Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 70), Color3.fromRGB(240, 70, 50), Color3.fromRGB(255, 240, 220), Color3.fromRGB(255, 120, 40), Color3.fromRGB(255, 200, 120) }
	for i, color in ipairs(colors) do
		local fish = P(pond, "Koi", V(0.7, 0.35, 2), c + V(0, -0.6, 0), color, M.SmoothPlastic, { CanCollide = false, CanQuery = false, CanTouch = false })
		table.insert(refs.koi, { part = fish, radius = 4 + i * 1.1, speed = 0.22 + (i % 3) * 0.07, phase = i * 1.1 })
	end
	refs.pondCenter = c + V(2, 0, 0)

	Build.stoneLantern(pond, c + V(-8, 0, 15))
	Build.stoneLantern(pond, c + V(12, 0, -13))
	Build.fireflies(pond, V(60, 8, 40), c + V(0, 5, 0), 10)
	for _, z in ipairs({ -18, 18 }) do
		P(pond, "BenchSeat", V(6, 0.5, 2), c + V(30, 1.7, z), MID_WOOD, M.Wood)
		P(pond, "BenchLegs", V(5, 1.5, 1.6), c + V(30, 0.75, z), Color3.fromRGB(90, 65, 50), M.Wood)
	end
end

---------------------------------------------------------------------
-- Banners: every one different
---------------------------------------------------------------------

local BANNERS = {
	{ "甘味処", Color3.fromRGB(250, 240, 225), Color3.fromRGB(120, 60, 80), Color3.fromRGB(236, 150, 172) },
	{ "だんご", Color3.fromRGB(240, 150, 175), Color3.new(1, 1, 1), Color3.fromRGB(150, 200, 140) },
	{ "かき氷", Color3.fromRGB(170, 215, 245), Color3.fromRGB(200, 50, 60), Color3.new(1, 1, 1) },
	{ "お茶", Color3.fromRGB(120, 160, 110), Color3.fromRGB(255, 248, 235), Color3.fromRGB(220, 200, 150) },
	{ "祭", Color3.fromRGB(200, 55, 50), Color3.new(1, 1, 1), Color3.fromRGB(250, 210, 90) },
	{ "たい焼き", Color3.fromRGB(70, 70, 120), Color3.fromRGB(255, 236, 200), Color3.fromRGB(230, 150, 90) },
	{ "縁日", Color3.fromRGB(240, 150, 80), Color3.new(1, 1, 1), Color3.fromRGB(120, 60, 50) },
	{ "ラムネ", Color3.fromRGB(200, 235, 245), Color3.fromRGB(40, 80, 140), Color3.fromRGB(110, 180, 220) },
	{ "福", Color3.fromRGB(255, 252, 245), Color3.fromRGB(200, 40, 50), Color3.fromRGB(200, 40, 50) },
	{ "花見", Color3.fromRGB(200, 180, 235), Color3.new(1, 1, 1), Color3.fromRGB(255, 200, 220) },
}

---------------------------------------------------------------------
-- The whole lobby
---------------------------------------------------------------------

local function spawnPeople(lobby, refs, StoryData)
	local people = {}
	local function add(id, spec)
		spec.id = id
		spec.name = StoryData.LobbyPeople[id] and StoryData.LobbyPeople[id].name or id
		local person = People.spawn(lobby, spec)
		if person then
			people[id] = person
		end
		return person
	end
	add("fumiko", {
		ground = refs.shopkeeperSpot.ground, facing = refs.shopkeeperSpot.facing,
		skin = Color3.fromRGB(240, 205, 180), shirt = Color3.fromRGB(90, 100, 150), pants = Color3.fromRGB(70, 60, 70),
		apron = Color3.fromRGB(236, 150, 172), hat = { "bun", Color3.fromRGB(190, 185, 185) }, prop = "cloth", action = "wipe",
	})
	add("pip", {
		ground = V(26.5, 0, 101.5), facing = V(0, 0, 95), small = true,
		skin = Color3.fromRGB(200, 150, 120), shirt = Color3.fromRGB(255, 215, 100), pants = Color3.fromRGB(90, 130, 200),
		hat = { "cap", Color3.fromRGB(220, 80, 90) }, prop = "jar", action = "jar",
	})
	add("sato", {
		ground = refs.keeperSpot.ground, facing = refs.keeperSpot.facing,
		skin = Color3.fromRGB(225, 185, 150), shirt = Color3.fromRGB(250, 248, 242), pants = Color3.fromRGB(110, 80, 130),
		hat = { "strawHat", Color3.fromRGB(225, 200, 140) }, prop = "broom", action = "sweep",
	})
	add("ume", {
		ground = refs.bellSpot.ground, facing = refs.bellSpot.facing,
		skin = Color3.fromRGB(235, 200, 175), shirt = Color3.fromRGB(150, 100, 140), pants = Color3.fromRGB(80, 60, 80),
		scarf = Color3.fromRGB(200, 180, 230), hat = { "bun", Color3.fromRGB(240, 240, 240) }, action = "ring",
	})
	add("hina", {
		ground = refs.feederSpot.ground, facing = refs.feederSpot.facing,
		skin = Color3.fromRGB(245, 215, 195), shirt = Color3.fromRGB(170, 225, 200), pants = Color3.fromRGB(60, 70, 110),
		hat = { "headband", Color3.fromRGB(255, 170, 190) }, prop = "foodBag", action = "feed",
	})
	add("daichi", {
		ground = refs.arcadeSpot.ground, facing = refs.arcadeSpot.facing,
		skin = Color3.fromRGB(215, 170, 140), shirt = Color3.fromRGB(210, 80, 80), pants = Color3.fromRGB(60, 60, 70),
		hat = { "beanie", Color3.fromRGB(110, 170, 120) }, action = "play",
	})
	local kenji = add("kenji", {
		ground = V(2.5, 0, 70), facing = V(2.5, 0, 0), walker = true,
		skin = Color3.fromRGB(230, 190, 160), shirt = Color3.fromRGB(240, 150, 80), pants = Color3.fromRGB(70, 70, 90),
		hat = { "cap", Color3.fromRGB(60, 70, 120) }, carry = true, action = "carry",
	})
	if kenji then
		People.wander(kenji, { V(2.5, 0, 20), V(-2.5, 0, -20), V(-2.5, 0, 40), V(2.5, 0, 70) }, 3)
	end
	refs.people = people
end

function Lobby.build(StoryData, Config)
	local old = workspace:FindFirstChild("SakuraLobby")
	if old then
		old:Destroy()
	end
	local lobby = Build.make("Model", { Name = "SakuraLobby" }, workspace)
	local refs = { snacks = {}, petals = {} }

	local terrain = buildTerrain()
	if not terrain then
		P(lobby, "Ground", V(420, 2, 420), V(0, -1, 0), Color3.fromRGB(110, 160, 90), M.Grass)
	end

	-- Spawn plaza
	Build.cylinder(lobby, "SpawnCircle", 0.6, 30, V(0, -0.3, 95), STONE, M.Slate)
	Build.cylinder(lobby, "SpawnInner", 0.62, 22, V(0, -0.3, 95), Color3.fromRGB(232, 220, 208), M.Marble)
	Build.cylinder(lobby, "SpawnPattern", 0.64, 8, V(0, -0.3, 95), Color3.fromRGB(240, 190, 205), M.Marble)
	Build.make("SpawnLocation", {
		Name = "LobbySpawn", Size = V(10, 1, 10), Position = V(0, -0.2, 95), Anchored = true,
		Neutral = true, Transparency = 1, CanCollide = false, Duration = 0,
	}, lobby)
	for k = 0, 5 do
		local angle = k / 6 * math.pi * 2
		Build.stoneLantern(lobby, V(math.cos(angle) * 17, 0, 95 + math.sin(angle) * 17))
	end
	-- flower planters around the plaza edge
	for k = 0, 7 do
		local angle = k / 8 * math.pi * 2 + 0.4
		local pos = V(math.cos(angle) * 21, 0, 95 + math.sin(angle) * 21)
		if not (pos.Z < 90 and math.abs(pos.X) < 12) then
			P(lobby, "Planter", V(3, 1.2, 1.6), CFrame.lookAt(pos + V(0, 0.6, 0), V(0, 0.6, 95)), MID_WOOD, M.WoodPlanks)
			for f = 0, 3 do
				Build.ball(lobby, "Flower", 0.6, pos + V(math.cos(angle + f) * 0.6, 1.5, math.sin(angle + f) * 0.4), LANTERNS[(k + f) % 4 + 1], M.SmoothPlastic, { CanCollide = false })
			end
		end
	end

	-- Notice board (read the posters)
	local boardPos = V(-12, 0, 84)
	P(lobby, "BoardPostL", V(0.5, 8, 0.5), boardPos + V(0, 4, -5), DARK_WOOD, M.Wood)
	P(lobby, "BoardPostR", V(0.5, 8, 0.5), boardPos + V(0, 4, 5), DARK_WOOD, M.Wood)
	P(lobby, "BoardRoof", V(2.4, 0.4, 11.4), boardPos + V(0, 8.2, 0), Color3.fromRGB(70, 50, 42), M.WoodPlanks)
	local board = P(lobby, "NoticeBoard", V(0.4, 5, 10), boardPos + V(0, 4.8, 0), Color3.fromRGB(190, 150, 110), M.Cardboard)
	refs.noticePrompt = Build.prompt(board, "Read", "Notice Board")
	for i, notice in ipairs(StoryData.Notices) do
		local paper = P(lobby, "Poster", V(0.1, 3.4, 2.8), boardPos + V(0.25, 4.8, -3.3 + (i - 1) * 3.3), Color3.fromRGB(252, 248, 238))
		paper.CFrame = paper.CFrame * CFrame.Angles(math.rad(({ -3, 2, -1 })[i]), 0, 0)
		local missing = notice.title == "MISSING"
		local gui = Build.make("SurfaceGui", { Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60 }, paper)
		Build.make("TextLabel", { Size = UDim2.fromScale(0.9, 0.2), Position = UDim2.fromScale(0.05, 0.04), BackgroundTransparency = 1, Text = notice.title, TextScaled = true, FontFace = Build.SERIF, TextColor3 = missing and Color3.fromRGB(170, 30, 40) or Color3.fromRGB(150, 70, 100) }, gui)
		Build.make("TextLabel", { Size = UDim2.fromScale(0.9, missing and 0.34 or 0.66), Position = UDim2.fromScale(0.05, missing and 0.62 or 0.28), BackgroundTransparency = 1, Text = notice.body, TextScaled = true, FontFace = Build.HAND, TextColor3 = Color3.fromRGB(70, 60, 60) }, gui)
		if missing then
			local photo = P(lobby, "MissingPhoto", V(0.05, 1.1, 1.1), paper.CFrame * CFrame.new(0.06, 0.25, 0), Color3.fromRGB(150, 150, 150), M.SmoothPlastic, { CanCollide = false })
			Build.artSurface(photo, Enum.NormalId.Right, Config.ART.miloPoster, "Milo poster photo")
		end
		Build.ball(lobby, "Pin", 0.3, paper.Position + V(0.15, 1.5, 0), LANTERNS[i], M.SmoothPlastic, { CanCollide = false })
	end

	-- Welcome sign
	local welcome = P(lobby, "WelcomeSign", V(0.5, 3.4, 12), V(13, 5, 84), Color3.fromRGB(80, 56, 46), M.Wood)
	Build.sign(welcome, "Sakura Street\nlantern festival", Enum.NormalId.Left, { color = Color3.fromRGB(255, 232, 214) })
	for _, z in ipairs({ 78.6, 89.4 }) do
		P(lobby, "SignPost", V(0.6, 7, 0.6), V(13, 3.5, z), DARK_WOOD, M.Wood)
	end

	refs.leaderboard = buildLeaderboard(lobby, V(-24, 0, 101), V(0, 0, 95))
	buildDonationBox(lobby, V(24, 0, 98), refs)

	-- Main festival street
	local paths = Build.make("Model", { Name = "Paths" }, lobby)
	stoneRow(paths, V(0, 0, 80), V(0, 0, -36), 8)
	stoneRow(paths, V(-66, 0, -34), V(66, 0, -34), 8)
	stoneRow(paths, V(4, 0, 30), V(52, 0, 30), 5) -- to the shrine
	stoneRow(paths, V(-4, 0, 30), V(-46, 0, 30), 5) -- to the pond
	stoneRow(paths, V(9, 0, -8), V(26, 0, -8), 4) -- to the break room
	stoneRow(paths, V(-6, 0, 98), V(-17, 0, 100), 4) -- to the leaderboards

	Build.torii(lobby, V(0, 0, 76), 14, 16)
	Build.torii(lobby, V(0, 0, -24), 12, 13)

	-- Sakura Goods (left side) and the other stalls
	buildGoods(lobby, CFrame.lookAt(V(-14, 0, 58), V(-15, 0, 58)), refs)
	local function stall(side, z, name, clothA, clothB)
		local pos = V(13 * side, 0, z)
		return Build.stall(lobby, CFrame.lookAt(pos, pos + V(side, 0, 0)), 10, name, clothA, clothB)
	end
	local pink, white, red, blue = Color3.fromRGB(255, 170, 195), Color3.fromRGB(255, 250, 245), Color3.fromRGB(220, 70, 70), Color3.fromRGB(150, 185, 235)
	local premium, premiumCounter = stall(1, 58, "Premium", Color3.fromRGB(200, 170, 255), white)
	refs.premiumPrompt = Build.prompt(premiumCounter, "Browse", "Premium Passes", 0, 10)
	Build.ball(premium, "Orb", 1.2, (premiumCounter.CFrame * CFrame.new(0, 2.4, 0)).Position, Color3.fromRGB(230, 210, 255), M.Neon)

	for _, snack in ipairs({
		{ -1, 38, "Taiyaki", red, white, "Taiyaki" },
		{ 1, 38, "Dango", pink, Color3.fromRGB(200, 235, 200), "Dango" },
		{ -1, 16, "Ramune", blue, white, "Ramune" },
		{ 1, 16, "Kakigori", Color3.fromRGB(170, 215, 255), white, "Shaved Ice" },
	}) do
		local s, counter = stall(snack[1], snack[2], snack[3], snack[4], snack[5])
		table.insert(refs.snacks, { prompt = Build.prompt(counter, "Take one", snack[6], 0, 10), item = snack[6] })
		-- a few things on each counter so none look empty
		for k = 0, 2 do
			Build.cylinder(s, "Dish", 0.15, 1, (counter.CFrame * CFrame.new(-3 + k * 3, 1.85, 0.3)).Position, CREAM, M.SmoothPlastic, { CanCollide = false })
		end
	end

	-- Lantern strings, streamers and banners over the street
	for i, z in ipairs({ 68, 48, 27, 6 }) do
		for _, x in ipairs({ -9, 9 }) do
			P(lobby, "StringPost", V(0.5, 13, 0.5), V(x, 6.5, z), DARK_WOOD, M.Wood)
		end
		Build.lanternString(lobby, V(-9, 13, z), V(9, 13, z), 7, LANTERNS)
		if i % 2 == 0 then
			for k = 0, 4 do
				box(lobby, "Streamer", V(0.4, 3.5 - (k % 2) * 0.8, 0.05), CFrame.new(V(9.4, 10.6 + (k % 2) * 0.4, z - 1 + k * 0.5)), LANTERNS[k % 4 + 1], M.Fabric)
			end
		end
	end
	for i, z in ipairs({ 72, 52, 35, 10, -12 }) do
		local a, b = BANNERS[i * 2 - 1], BANNERS[i * 2]
		Build.nobori(lobby, V(-6.5, 0, z), a[1], a[2], { textColor = a[3], trim = a[4], dots = (i % 2 == 0) and a[4] or nil, height = 11 + (i % 3) * 0.5 })
		Build.nobori(lobby, V(5.3, 0, z + 2), b[1], b[2], { textColor = b[3], trim = b[4], height = 10.5 + (i % 2) })
	end

	-- Big sakura in the middle
	Build.cylinder(lobby, "TreePlaza", 0.5, 30, V(0, -0.25, -6), STONE, M.Slate)
	Build.sakuraTree(lobby, V(0, 0, -6), 1.9, 7)

	buildShrine(lobby, V(72, 0, 30), refs)
	buildPond(lobby, V(-78, 0, 30), refs, terrain)
	buildArcade(lobby, V(40, 0, -6), refs, Config)

	-- Trees all around
	local treeSpots = {
		V(-26, 0, 70), V(26, 0, 74), V(-34, 0, 96), V(34, 0, 108), V(-36, 0, 4),
		V(-110, 0, -10), V(110, 0, -15), V(-110, 0, 80), V(100, 0, 75), V(-40, 0, -82), V(0, 0, -88),
		V(40, 0, -82), V(-120, 0, 40), V(80, 0, -66), V(-82, 0, -62), V(28, 0, 48), V(-28, 0, 50), V(60, 0, 70), V(-60, 0, 80),
	}
	for i, pos in ipairs(treeSpots) do
		Build.sakuraTree(lobby, pos, 1 + (i % 4) * 0.15, i * 17)
	end
	for _, z in ipairs({ 22, -2, -18 }) do
		Build.stoneLantern(lobby, V(-7.5, 0, z))
		Build.stoneLantern(lobby, V(7.5, 0, z))
	end
	Build.fireflies(lobby, V(180, 12, 140), V(0, 6, 20), 14)

	-- Waiting rooms
	refs.huts = {}
	for i, hut in ipairs(HUTS) do
		local x = -54 + (i - 1) * 36
		table.insert(refs.huts, buildHut(lobby, V(x, 0, -52), hut[1], hut[2], i, Config))
	end

	-- Glowing petals to collect
	local petalFolder = Build.make("Folder", { Name = "Petals" }, lobby)
	local rng = Random.new(2024)
	local count = 0
	while count < 34 do
		local pos = V(rng:NextNumber(-120, 120), 1.6, rng:NextNumber(-80, 110))
		local wet = inPond(V(-78, 0, 30), pos, -3)
		local onStreet = math.abs(pos.X) < 18 and pos.Z > 0 and pos.Z < 75
		local inBreakRoom = math.abs(pos.X - 40) < 15 and math.abs(pos.Z + 6) < 11
		if not wet and not onStreet and not inBreakRoom then
			count += 1
			local petal = P(petalFolder, "Petal", V(1, 0.2, 1.4), CFrame.new(pos) * CFrame.Angles(math.rad(20), rng:NextNumber(0, 6), 0), Color3.fromRGB(255, 160, 200), M.Neon, { CanCollide = false, CastShadow = false })
			Build.make("ParticleEmitter", { Color = ColorSequence.new(Color3.fromRGB(255, 220, 235)), LightEmission = 1, Size = NumberSequence.new(0.18), Lifetime = NumberRange.new(1, 1.6), Rate = 3, Speed = NumberRange.new(0.6, 1), SpreadAngle = Vector2.new(180, 180) }, petal)
			table.insert(refs.petals, petal)
		end
	end

	Build.boundary(lobby, V(340, 60, 1), V(0, 30, 140))
	Build.boundary(lobby, V(340, 60, 1), V(0, 30, -140))
	Build.boundary(lobby, V(1, 60, 280), V(-165, 30, 0))
	Build.boundary(lobby, V(1, 60, 280), V(165, 30, 0))

	spawnPeople(lobby, refs, StoryData)

	lobby:SetAttribute("CameraFocus", V(0, 10, 40))
	lobby:SetAttribute("SpawnPoint", V(0, 3, 95)) -- the title screen films around this spot
	refs.model = lobby
	refs.spawn = CFrame.lookAt(V(0, 3, 95), V(0, 3, 60))
	return refs
end

-- Koi swim in slow circles. Feeding makes them gather at the dock for a while.
function Lobby.animateKoi(refs)
	task.spawn(function()
		local t = 0
		while refs.model.Parent do
			local dt = task.wait(0.05)
			t += dt
			local feeding = refs.feedUntil and os.clock() < refs.feedUntil
			for _, fish in ipairs(refs.koi) do
				local angle = t * fish.speed + fish.phase
				local target
				if feeding then
					target = refs.dockSpot + Vector3.new(math.cos(angle * 3) * 2.5, 0, math.sin(angle * 3) * 2.5)
				else
					target = refs.pondCenter + Vector3.new(math.cos(angle) * fish.radius, -0.6, math.sin(angle) * fish.radius * 0.6)
				end
				local current = fish.part.Position
				local nextPos = current:Lerp(target, feeding and 0.06 or 0.08)
				if (nextPos - current).Magnitude > 0.01 then
					fish.part.CFrame = CFrame.lookAt(nextPos, nextPos + (nextPos - current))
				end
			end
		end
	end)
end

return Lobby
