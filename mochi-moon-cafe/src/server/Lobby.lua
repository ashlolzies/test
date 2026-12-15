--[[
	Lobby
	"Sakura Street": a little lantern festival at dusk.

		- Spawn plaza with a notice board (read the posters...)
		- Festival street with stalls: Sakura Goods (shop), Premium (gamepasses),
		  free snacks (taiyaki, dango, ramune)
		- A shrine with a bell and fortune papers (omikuji)
		- A koi pond with a bridge. You can feed the koi.
		- Glowing petals to collect everywhere (spend them at Sakura Goods)
		- Four party cafés for 2-5 players
]]

local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua

local Lobby = {}

local M = Enum.Material
local P = Build.part
local V = Vector3.new

local PINK = Color3.fromRGB(255, 205, 220)
local CREAM = Color3.fromRGB(255, 246, 235)
local DARK_WOOD = Color3.fromRGB(100, 70, 55)
local STONE = Color3.fromRGB(205, 196, 188)
local PATH = Color3.fromRGB(196, 188, 180)
local TEXT = Color3.fromRGB(150, 70, 100)
local LANTERNS = { Color3.fromRGB(255, 150, 170), Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 120, 120), Color3.fromRGB(250, 245, 235) }

local HUTS = { { 2, "Table for Two" }, { 3, "Table for Three" }, { 4, "Table for Four" }, { 5, "Table for Five" } }

local function stoneRow(parent, from, to, width)
	local dir = to - from
	local steps = math.floor(dir.Magnitude / 4.5)
	for i = 0, steps do
		local pos = from + dir.Unit * (i * 4.5)
		local jitter = ((i * 37) % 7 - 3) * 0.08
		P(parent, "PathStone", V(width, 0.4, 3.6), CFrame.lookAt(pos + V(jitter, 0.1, 0), pos + dir + V(0, 0.1, 0)), PATH, M.Slate)
	end
end

local function buildTerrain()
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if not terrain then
		return false
	end
	terrain:FillBlock(CFrame.new(0, -6, 0), V(420, 12, 420), M.Grass)
	terrain:FillBlock(CFrame.new(-78, -2, 30), V(48, 4, 38), M.Water)
	terrain:FillBlock(CFrame.new(-78, -4.5, 30), V(48, 1, 38), M.Sand)
	for i, x in ipairs({ -170, -40, 90, 200 }) do
		local radius = 95 + (i % 2) * 25
		local center = V(x, -40, -300)
		terrain:FillBall(center, radius, M.Rock)
		terrain:FillBall(center + V(0, radius * 0.72, 0), radius * 0.38, M.Snow)
	end
	return true
end

---------------------------------------------------------------------
-- Party cafés
---------------------------------------------------------------------

local function buildHut(parent, center, capacity, name)
	local hut = Build.make("Model", { Name = "PartyCafe_" .. capacity }, parent)
	local c = center
	local wall = Color3.fromRGB(250, 222, 230)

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

	for i = -1, 1 do
		local panel = P(hut, "Noren", V(3.9, 2.4, 0.08), c + V(i * 4, 7.4, 7.05), Color3.fromRGB(235, 140, 170), M.Fabric, { CanCollide = false })
		Build.sign(panel, ({ "カ", "フ", "ェ" })[i + 2], Enum.NormalId.Back, { color = Color3.new(1, 1, 1) })
	end

	-- Inside: a cozy table, a window painting, a lamp
	local rug = P(hut, "Rug", V(13, 0.1, 9), c + V(0, 0.65, 0), Color3.fromRGB(255, 232, 238), M.Fabric)
	Build.sign(rug, "wait here for your friends", Enum.NormalId.Top, { color = TEXT })
	Build.roundTable(hut, c + V(0, 0.6, -2.5))
	for side = -1, 1, 2 do
		local pos = c + V(3.6 * side, 0.6, -2.5)
		Build.chair(hut, CFrame.lookAt(pos, c + V(0, 0.6, -2.5)), side < 0 and Color3.fromRGB(255, 225, 150) or Color3.fromRGB(185, 212, 255))
	end
	Build.cylinder(hut, "Candle", 0.6, 0.4, c + V(0, 4.2, -2.5), CREAM)
	local flame = Build.ball(hut, "Flame", 0.28, c + V(0, 4.95, -2.5), Color3.fromRGB(255, 200, 120), M.Neon, { CanCollide = false })
	Build.light(flame, 0.8, 10, Color3.fromRGB(255, 180, 110))
	local lamp = Build.ball(hut, "Lamp", 1.2, c + V(0, 9.5, 0), Color3.fromRGB(255, 235, 205), M.Neon, { CanCollide = false })
	Build.light(lamp, 1, 18, Color3.fromRGB(255, 214, 170), true)
	Build.paperLantern(hut, c + V(-9.6, 8.6, 7.6), LANTERNS[1])
	Build.paperLantern(hut, c + V(9.6, 8.6, 7.6), LANTERNS[1])

	local zone = P(hut, "Zone", V(15, 9, 12), c + V(0, 5, 0.5), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local status = Build.label(lintel, "0 / " .. capacity, 6, 220, 48)

	return { capacity = capacity, zone = zone, status = status, model = hut }
end

---------------------------------------------------------------------
-- Shrine
---------------------------------------------------------------------

local function buildShrine(parent, center, refs)
	local shrine = Build.make("Model", { Name = "Shrine" }, parent)
	local red = Color3.fromRGB(200, 55, 45)
	local c = center

	-- stone platform + steps
	P(shrine, "Platform", V(30, 1.2, 26), c + V(0, 0.6, 0), STONE, M.Slate)
	for i = 0, 2 do
		P(shrine, "Step", V(10, 0.4, 1.6), c + V(-16 - i * 1.6, 1.0 - i * 0.4, 0) , STONE, M.Slate)
	end

	-- the shrine building (faces west, toward the festival)
	local base = c + V(6, 1.2, 0)
	P(shrine, "Floor", V(12, 1, 14), base + V(0, 0.5, 0), Color3.fromRGB(140, 100, 75), M.WoodPlanks)
	for _, x in ipairs({ -5.5, 5.5 }) do
		for _, z in ipairs({ -6.5, 6.5 }) do
			Build.cylinder(shrine, "Pillar", 9, 0.9, base + V(x, 1, z), red, M.SmoothPlastic)
		end
	end
	P(shrine, "BackWall", V(0.6, 8, 13), base + V(5.5, 5, 0), Color3.fromRGB(240, 230, 215), M.Plaster)
	P(shrine, "Roof", V(16, 1.2, 18), base + V(0, 10.6, 0), Color3.fromRGB(55, 45, 45), M.Slate)
	P(shrine, "Roof2", V(12, 1, 14), base + V(0, 11.6, 0), Color3.fromRGB(55, 45, 45), M.Slate)
	P(shrine, "Beam", V(0.8, 0.8, 14), base + V(-5.5, 9.4, 0), red)

	-- bell + rope
	local bell = Build.ball(shrine, "Bell", 1.6, base + V(-5.2, 8.2, 0), Color3.fromRGB(215, 175, 90), M.Metal)
	P(shrine, "Rope", V(0.35, 5.5, 0.35), base + V(-5.6, 4.6, 0), Color3.fromRGB(230, 70, 60), M.Fabric, { CanCollide = false })
	local box = P(shrine, "OfferingBox", V(2.4, 2, 4), base + V(-4, 2, 0), Color3.fromRGB(120, 80, 55), M.Wood)
	refs.bell = bell
	refs.bellPrompt = Build.prompt(box, "Ring the bell", "Shrine", 0, 10)

	-- omikuji (fortune papers)
	local omikuji = P(shrine, "OmikujiBox", V(2, 3, 2), c + V(-6, 2.7, 9), red, M.Wood)
	local sign = P(shrine, "OmikujiSign", V(2.6, 1, 0.2), c + V(-6, 4.8, 9), CREAM, M.Wood)
	sign.CFrame = CFrame.lookAt(sign.Position, sign.Position + V(-1, 0, 0))
	Build.sign(sign, "おみくじ", Enum.NormalId.Front, { color = red })
	refs.fortunePrompt = Build.prompt(omikuji, "Draw a fortune", "Omikuji", 0.5, 10)

	-- a rack full of tied fortunes
	P(shrine, "RackTop", V(0.3, 0.3, 8), c + V(-8, 5, -9), DARK_WOOD, M.Wood)
	P(shrine, "RackPost", V(0.4, 4.5, 0.4), c + V(-8, 3.5, -12.8), DARK_WOOD, M.Wood)
	P(shrine, "RackPost", V(0.4, 4.5, 0.4), c + V(-8, 3.5, -5.2), DARK_WOOD, M.Wood)
	for k = 0, 13 do
		P(shrine, "Paper", V(0.1, 0.9, 0.3), c + V(-8, 4.4, -12.4 + k * 0.55), Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
	end

	Build.stoneLantern(shrine, c + V(-12, 1.2, -8))
	Build.stoneLantern(shrine, c + V(-12, 1.2, 8))
	Build.sakuraTree(shrine, c + V(4, 1.2, -16), 1.3, 99)
	Build.sakuraTree(shrine, c + V(4, 1.2, 16), 1.2, 98)

	-- torii in front, turned to face the path
	local torii = Build.torii(shrine, c + V(-22, 0, 0), 10, 13)
	torii.WorldPivot = CFrame.new(c + V(-22, 0, 0))
	torii:PivotTo(CFrame.new(c + V(-22, 0, 0)) * CFrame.Angles(0, math.rad(90), 0))
end

---------------------------------------------------------------------
-- Koi pond
---------------------------------------------------------------------

local function buildPond(parent, center, refs)
	local pond = Build.make("Model", { Name = "Pond" }, parent)
	local c = center
	local bridgeColor = Color3.fromRGB(200, 60, 50)

	-- rocks around the edge
	for k = 0, 21 do
		local angle = k / 22 * math.pi * 2
		local pos = c + V(math.cos(angle) * 25, 0.3, math.sin(angle) * 20)
		Build.ball(pond, "Rock", 2 + (k % 3) * 0.7, pos, Color3.fromRGB(150, 145, 140), M.Rock)
	end

	-- arched red bridge
	for i = -5, 5 do
		local z = i * 3.6
		local y = 1.6 + math.cos(i / 5 * math.pi / 2) * 2.2
		P(pond, "BridgeDeck", V(6, 0.5, 3.8), c + V(0, y, z), Color3.fromRGB(150, 100, 72), M.WoodPlanks)
		for _, dx in ipairs({ -3, 3 }) do
			P(pond, "BridgePost", V(0.4, 2.4, 0.4), c + V(dx, y + 1.2, z), bridgeColor)
		end
	end
	for _, dx in ipairs({ -3, 3 }) do
		for i = -5, 4 do
			local y1 = 1.6 + math.cos(i / 5 * math.pi / 2) * 2.2 + 2.3
			local y2 = 1.6 + math.cos((i + 1) / 5 * math.pi / 2) * 2.2 + 2.3
			local a, b = c + V(dx, y1, i * 3.6), c + V(dx, y2, (i + 1) * 3.6)
			P(pond, "BridgeRail", V(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), bridgeColor)
		end
	end

	-- lily pads + lotus flowers
	for k = 1, 10 do
		local pos = c + V(((k * 53) % 36) - 18, 0.05, ((k * 29) % 28) - 14)
		if math.abs(pos.X - c.X) > 4 then
			Build.cylinder(pond, "LilyPad", 0.08, 2.4, pos, Color3.fromRGB(110, 170, 100), M.SmoothPlastic, { CanCollide = false })
			if k % 2 == 0 then
				Build.ball(pond, "Lotus", 0.8, pos + V(0, 0.35, 0), Color3.fromRGB(255, 190, 210), M.SmoothPlastic, { CanCollide = false })
			end
		end
	end

	-- little dock with a sign for feeding the koi
	local dock = P(pond, "Dock", V(6, 0.5, 5), c + V(22, 0.6, -10), Color3.fromRGB(150, 100, 72), M.WoodPlanks)
	refs.koiPrompt = Build.prompt(dock, "Feed the koi", "Koi Pond", 0.5, 10)

	-- koi fish
	refs.koi = {}
	local colors = { Color3.fromRGB(255, 130, 50), Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 70), Color3.fromRGB(240, 70, 50), Color3.fromRGB(255, 240, 220), Color3.fromRGB(255, 120, 40) }
	for i, color in ipairs(colors) do
		local fish = P(pond, "Koi", V(0.7, 0.35, 2), c + V(0, -0.5, 0), color, M.SmoothPlastic, { CanCollide = false, CanQuery = false, CanTouch = false })
		table.insert(refs.koi, { part = fish, radius = 8 + i * 1.6, speed = 0.25 + (i % 3) * 0.08, phase = i * 1.1 })
	end
	refs.pondCenter = c
	refs.dockSpot = c + V(19, -0.5, -10)

	Build.fireflies(pond, V(60, 8, 50), c + V(0, 5, 0), 10)
	for _, z in ipairs({ -26, 26 }) do
		P(pond, "BenchSeat", V(6, 0.5, 2), c + V(30, 1.7, z), Color3.fromRGB(150, 100, 72), M.Wood)
		P(pond, "BenchLegs", V(5, 1.5, 1.6), c + V(30, 0.75, z), Color3.fromRGB(90, 65, 50), M.Wood)
	end
end

---------------------------------------------------------------------
-- The whole lobby
---------------------------------------------------------------------

function Lobby.build(StoryData)
	local old = workspace:FindFirstChild("SakuraLobby")
	if old then
		old:Destroy()
	end
	local lobby = Build.make("Model", { Name = "SakuraLobby" }, workspace)
	local refs = { snacks = {}, petals = {} }

	if not buildTerrain() then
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
		local gui = Build.make("SurfaceGui", { Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60 }, paper)
		Build.make("TextLabel", { Size = UDim2.fromScale(0.9, 0.22), Position = UDim2.fromScale(0.05, 0.04), BackgroundTransparency = 1, Text = notice.title, TextScaled = true, FontFace = Build.SERIF, TextColor3 = (notice.title == "MISSING") and Color3.fromRGB(170, 30, 40) or TEXT }, gui)
		if notice.title == "MISSING" then
			Build.make("Frame", { Size = UDim2.fromScale(0.5, 0.3), Position = UDim2.fromScale(0.25, 0.27), BackgroundColor3 = Color3.fromRGB(70, 70, 80), BorderSizePixel = 0 }, gui)
		end
		Build.make("TextLabel", { Size = UDim2.fromScale(0.9, notice.title == "MISSING" and 0.36 or 0.66), Position = UDim2.fromScale(0.05, notice.title == "MISSING" and 0.6 or 0.28), BackgroundTransparency = 1, Text = notice.body, TextScaled = true, FontFace = Build.HAND, TextColor3 = Color3.fromRGB(70, 60, 60) }, gui)
		Build.ball(lobby, "Pin", 0.3, paper.Position + V(0.15, 1.5, 0), LANTERNS[i], M.SmoothPlastic, { CanCollide = false })
	end

	-- Welcome sign
	local welcome = P(lobby, "WelcomeSign", V(0.5, 3.4, 12), V(13, 5, 84), Color3.fromRGB(80, 56, 46), M.Wood)
	Build.sign(welcome, "Sakura Street\nlantern festival", Enum.NormalId.Left, { color = Color3.fromRGB(255, 232, 214) })
	for _, z in ipairs({ 78.6, 89.4 }) do
		P(lobby, "SignPost", V(0.6, 7, 0.6), V(13, 3.5, z), DARK_WOOD, M.Wood)
	end

	-- Main festival street
	local paths = Build.make("Model", { Name = "Paths" }, lobby)
	stoneRow(paths, V(0, 0, 80), V(0, 0, -36), 8)
	stoneRow(paths, V(-66, 0, -34), V(66, 0, -34), 8)
	stoneRow(paths, V(4, 0, 30), V(52, 0, 30), 5) -- to the shrine
	stoneRow(paths, V(-4, 0, 30), V(-48, 0, 30), 5) -- to the pond

	Build.torii(lobby, V(0, 0, 76), 14, 16)
	Build.torii(lobby, V(0, 0, -24), 12, 13)

	-- Stalls along the street
	local function stall(side, z, name, clothA, clothB)
		local pos = V(13 * side, 0, z)
		return Build.stall(lobby, CFrame.lookAt(pos, pos + V(side, 0, 0)), 10, name, clothA, clothB)
	end
	local pink, white, red, blue = Color3.fromRGB(255, 170, 195), Color3.fromRGB(255, 250, 245), Color3.fromRGB(220, 70, 70), Color3.fromRGB(150, 185, 235)

	local goods, goodsCounter = stall(-1, 58, "Sakura Goods", pink, white)
	refs.shopPrompt = Build.prompt(goodsCounter, "Browse", "Sakura Goods", 0, 10)
	Build.cake(goods, (goodsCounter.CFrame * CFrame.new(-2.5, 1.85, 0)).Position, 0.5)
	Build.paperLantern(goods, (goodsCounter.CFrame * CFrame.new(2.5, 2.7, 0)).Position, LANTERNS[2])

	local premium, premiumCounter = stall(1, 58, "Premium", Color3.fromRGB(200, 170, 255), white)
	refs.premiumPrompt = Build.prompt(premiumCounter, "Browse", "Premium Passes", 0, 10)
	Build.ball(premium, "Orb", 1.2, (premiumCounter.CFrame * CFrame.new(0, 2.4, 0)).Position, Color3.fromRGB(230, 210, 255), M.Neon)

	for _, snack in ipairs({
		{ -1, 38, "Taiyaki", red, white, "Taiyaki" },
		{ 1, 38, "Dango", pink, Color3.fromRGB(200, 235, 200), "Dango" },
		{ -1, 16, "Ramune", blue, white, "Ramune" },
		{ 1, 16, "Kakigori", Color3.fromRGB(170, 215, 255), white, "Shaved Ice" },
	}) do
		local _, counter = stall(snack[1], snack[2], snack[3], snack[4], snack[5])
		table.insert(refs.snacks, { prompt = Build.prompt(counter, "Take one", snack[6], 0, 10), item = snack[6] })
	end

	-- Lantern strings + banners over the street
	for _, z in ipairs({ 68, 48, 27, 6 }) do
		for _, x in ipairs({ -9, 9 }) do
			P(lobby, "StringPost", V(0.5, 13, 0.5), V(x, 6.5, z), DARK_WOOD, M.Wood)
		end
		Build.lanternString(lobby, V(-9, 13, z), V(9, 13, z), 7, LANTERNS)
	end
	for i, z in ipairs({ 72, 52, 35, 10, -12 }) do
		local text = ({ "まつり", "さくら", "だんご", "おちゃ", "カフェ" })[i]
		Build.nobori(lobby, V(-6.5, 0, z), text, (i % 2 == 0) and Color3.fromRGB(230, 110, 140) or Color3.fromRGB(200, 60, 70))
		Build.nobori(lobby, V(5.3, 0, z + 2), text, (i % 2 == 0) and Color3.fromRGB(200, 60, 70) or Color3.fromRGB(230, 110, 140))
	end

	-- Big sakura in the middle of the café row
	Build.cylinder(lobby, "TreePlaza", 0.5, 30, V(0, -0.25, -6), STONE, M.Slate)
	Build.sakuraTree(lobby, V(0, 0, -6), 1.9, 7)

	buildShrine(lobby, V(72, 0, 30), refs)
	buildPond(lobby, V(-78, 0, 30), refs)

	-- Trees all around
	local treeSpots = {
		V(-26, 0, 70), V(26, 0, 74), V(-34, 0, 96), V(34, 0, 100), V(-36, 0, 4), V(36, 0, 2),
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

	-- Party cafés
	refs.huts = {}
	for i, hut in ipairs(HUTS) do
		local x = -54 + (i - 1) * 36
		table.insert(refs.huts, buildHut(lobby, V(x, 0, -52), hut[1], hut[2]))
	end

	-- Glowing petals to collect
	local petalFolder = Build.make("Folder", { Name = "Petals" }, lobby)
	local rng = Random.new(2024)
	local count = 0
	while count < 34 do
		local pos = V(rng:NextNumber(-120, 120), 1.6, rng:NextNumber(-80, 110))
		local inPond = ((pos.X + 78) / 25) ^ 2 + ((pos.Z - 30) / 20) ^ 2 < 1.1
		local onStreet = math.abs(pos.X) < 18 and pos.Z > 0 and pos.Z < 75
		if not inPond and not onStreet then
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
					target = refs.pondCenter + Vector3.new(math.cos(angle) * fish.radius, -0.5, math.sin(angle) * fish.radius * 0.7)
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
