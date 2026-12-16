--[[
	Lobby: "Sakura Street", a quiet little lantern festival at dusk.

	One place, one palette (soft cream, warm wood, muted pink), and every
	building is made the same way as Sakura Goods: wooden deck, cream plaster
	wall, grey slate roof, a hanging wooden sign with plain English on it.

	Layout (spawn is at the south end, you look north up the street):
		Spawn plaza  (z 150)  leaderboards on the left, Pip's Lantern Fund on the right
		Market street (z 104 to 44)  Sakura Goods, Premium, four snack stalls
		Crossroads   (z 10)  big tree; paths west (koi pond) and east (Break Room, shrine)
		Waiting rooms (z -120) four little cafés on a lawn, each with its own path
	Every area is joined to the spawn by a stone path (cobbles on the big
	paths, stepping stones on the small ones).
]]

local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua
local People = require(script.Parent:WaitForChild("People")) --@inline server/People.lua

local Lobby = {}

local M = Enum.Material
local P = Build.part
local V = Vector3.new
local CF = CFrame.new

-- The palette (everything in the lobby uses these)
local CREAM = Color3.fromRGB(255, 246, 235)
local PLASTER = Color3.fromRGB(245, 232, 215)
local WOOD = Color3.fromRGB(150, 104, 74)
local DECK = Color3.fromRGB(170, 120, 85)
local DARK_WOOD = Color3.fromRGB(100, 70, 55)
local SIGN_WOOD = Color3.fromRGB(110, 76, 58)
local SIGN_TEXT = Color3.fromRGB(255, 236, 214)
local LIGHT_WOOD = Color3.fromRGB(230, 205, 175)
local ROOF = Color3.fromRGB(70, 58, 62)
local RIDGE = Color3.fromRGB(55, 45, 48)
local ROSE = Color3.fromRGB(230, 156, 174)
local DUSTY_ROSE = Color3.fromRGB(196, 120, 138)
local PLUM = Color3.fromRGB(150, 100, 125)
local SAGE = Color3.fromRGB(170, 192, 150)
local PEACH = Color3.fromRGB(248, 200, 168)
local GOLD = Color3.fromRGB(222, 184, 112)
local STONE = Color3.fromRGB(205, 196, 188)
local PATH_STONE = Color3.fromRGB(198, 188, 178)
local PATH_BED = Color3.fromRGB(214, 196, 170)
local LANTERNS = { Color3.fromRGB(246, 172, 188), Color3.fromRGB(255, 226, 182), Color3.fromRGB(250, 202, 172), Color3.fromRGB(252, 244, 232) }

local HUTS = { { 2, "Table for Two" }, { 3, "Table for Three" }, { 4, "Table for Four" }, { 5, "Table for Five" } }

-- where everything is
local SPAWN = V(0, 0, 150)
local CROSS = V(0, 0, 10)
local POND = V(-140, 0, 10)
local SHRINE = V(150, 0, 10)
local BREAK_ROOM = V(70, 0, 46)
local HUT_Z = -120
local HUT_XS = { -78, -26, 26, 78 }
local LAWN_Z = -90 -- the path in front of the waiting rooms
local STALL_ZS = { 104, 74, 44 } -- market rows, south to north
local STALL_X = 18

-- small parts you can't bump into
local function box(parent, name, size, where, color, material)
	return P(parent, name, size, where, color, material or M.SmoothPlastic, { CanCollide = false })
end

-- a point in a building's own space (x right, y up, +z toward the front)
local function at(cf, x, y, z)
	return (cf * CF(x, y, z)).Position
end

---------------------------------------------------------------------
-- Paths: a soft sandy bed with flat stones on top
---------------------------------------------------------------------

local function pathLine(parent, from, to, width)
	local dir = V(to.X - from.X, 0, to.Z - from.Z)
	local length = dir.Magnitude
	if length < 0.5 then
		return
	end
	local forward = dir.Unit
	local side = V(-forward.Z, 0, forward.X)
	local mid = (from + to) / 2
	local darker = PATH_STONE:Lerp(Color3.fromRGB(120, 112, 108), 0.35)
	if width <= 4 then
		-- narrow paths: round stepping stones set into the grass
		local steps = math.max(1, math.floor(length / 3.3))
		for i = 0, steps do
			local pos = from + forward * (i * length / steps) + side * (((i % 2) * 2 - 1) * 0.45)
			local size = 2.5 + ((i * 37) % 5) * 0.15
			Build.cylinder(parent, "SteppingStone", 0.35, size, V(pos.X, 0.02, pos.Z), (i % 3 == 0) and darker or PATH_STONE, M.Slate)
		end
		return
	end
	-- wide paths: rows of cobbles on a packed-earth bed
	P(parent, "PathBed", V(width + 1.2, 0.3, length + 1.2), CFrame.lookAt(V(mid.X, 0.05, mid.Z), V(to.X, 0.05, to.Z)), PATH_BED, M.Ground)
	local perRow = math.max(2, math.ceil(width / 2.5))
	local stoneW = width / perRow
	local rows = math.floor(length / 2.1)
	for i = 0, rows do
		local center = from + forward * (i * length / math.max(rows, 1))
		local shift = (i % 2 == 0) and 0 or stoneW * 0.5
		for j = 0, perRow - 1 do
			local across = -width / 2 + stoneW * (j + 0.5) + shift
			if across < width / 2 then
				local w = stoneW - 0.3
				if across + w / 2 > width / 2 then
					w = (width / 2 - (across - w / 2))
					across = width / 2 - w / 2
				end
				local pos = center + side * across
				local turn = (((i * 7 + j * 13) % 5) - 2) * 2.5
				local tone = ((i * 3 + j * 5) % 4 == 0) and darker or PATH_STONE
				P(parent, "Cobble", V(w, 0.4, 1.8), CFrame.lookAt(V(pos.X, 0.15, pos.Z), V(pos.X + dir.X, 0.15, pos.Z + dir.Z)) * CFrame.Angles(0, math.rad(turn), 0), tone, M.Slate)
			end
		end
	end
end

-- a cushion (or bench) you can sit on: walk onto it, or press E.
-- With a color, the seat IS the visible cushion (sitting on top of the floor);
-- without one it is an invisible seat on top of something else (a bench).
local function sitSpot(parent, cf, size, label, color)
	local seat = Build.make("Seat", { Name = "CushionSeat", Size = size, CFrame = cf, Anchored = true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, parent)
	if color then
		seat.Color = color
		seat.Material = M.SmoothPlastic -- soft painted look (no knit texture)
		seat.CanCollide = true
	else
		seat.Transparency = 1
		seat.CanCollide = false
	end
	local prompt = Build.prompt(seat, "Sit", label or "Cushion", 0, 7)
	prompt.Triggered:Connect(function(player)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end
		if seat.Occupant then
			print("[MochiMoon] " .. player.Name .. " tried to sit, but someone is already there")
			return
		end
		if humanoid.SeatPart then
			humanoid.Sit = false
			task.wait()
		end
		local ok, err = pcall(function()
			seat:Sit(humanoid)
		end)
		task.wait(0.2)
		if ok and seat.Occupant == humanoid then
			print("[MochiMoon] " .. player.Name .. " sat down on a " .. string.lower(label or "cushion"))
		else
			warn("[MochiMoon] Sitting FAILED for " .. player.Name .. ": " .. tostring(err or "the seat did not take them"))
		end
	end)
	-- no "Sit" prompt while someone is already sitting there
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		prompt.Enabled = seat.Occupant == nil
	end)
	return seat
end

-- a hanging wooden sign with plain English on it (both sides)
local function hangingSign(parent, cf, width, text)
	local sign = P(parent, "Sign", V(width, 1.6, 0.3), cf * CFrame.Angles(0, 0, math.rad(-1.5)), SIGN_WOOD, M.Wood, { CanCollide = false })
	Build.sign(sign, text, Enum.NormalId.Front, { color = SIGN_TEXT, font = Build.SOFT })
	Build.sign(sign, text, Enum.NormalId.Back, { color = SIGN_TEXT, font = Build.SOFT })
	for _, x in ipairs({ -width * 0.4, width * 0.4 }) do
		box(parent, "Cord", V(0.08, 1.4, 0.08), cf * CF(x, 1.5, 0), Color3.fromRGB(60, 40, 35))
	end
	return sign
end

-- a standing wooden sign on two posts (for path ends)
local function postSign(parent, ground, facing, text)
	local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z))
	for _, x in ipairs({ -2, 2 }) do
		P(parent, "SignPost", V(0.4, 4.6, 0.4), cf * CF(x, 2.3, 0), DARK_WOOD, M.Wood)
	end
	local board = P(parent, "PathSign", V(5, 1.5, 0.3), cf * CF(0, 3.9, 0) * CFrame.Angles(0, 0, math.rad(1.2)), SIGN_WOOD, M.Wood)
	Build.sign(board, text, Enum.NormalId.Front, { color = SIGN_TEXT, font = Build.SOFT })
	Build.sign(board, text, Enum.NormalId.Back, { color = SIGN_TEXT, font = Build.SOFT })
end

local function jar(parent, bottom, height, diameter, color, lidColor)
	-- lifted a hair off the surface so the glass never flickers against it
	Build.cylinder(parent, "Jar", height, diameter, bottom + V(0, 0.02, 0), color, M.Glass, { CanCollide = false, Transparency = 0.15 })
	Build.cylinder(parent, "JarLid", 0.18, diameter * 1.06, bottom + V(0, height + 0.02, 0), lidColor or LIGHT_WOOD, M.Wood, { CanCollide = false })
end

---------------------------------------------------------------------
-- Terrain (grass + far mountains). The pond is dug in buildPond.
---------------------------------------------------------------------

local function buildTerrain()
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if not terrain then
		return nil
	end
	terrain:FillBlock(CF(0, -6, 0), V(440, 12, 440), M.Grass)
	for i, x in ipairs({ -170, -40, 90, 200 }) do
		local radius = 95 + (i % 2) * 25
		local center = V(x, -40, -320)
		terrain:FillBall(center, radius, M.Rock)
		terrain:FillBall(center + V(0, radius * 0.72, 0), radius * 0.38, M.Snow)
	end
	return terrain
end

---------------------------------------------------------------------
-- THE STALL (Sakura Goods is the model for every building here)
-- cf: where it stands; its front (+z) faces the path.
---------------------------------------------------------------------

local function buildStall(parent, cf, options)
	local w = options.width or 13
	local shop = Build.make("Model", { Name = options.model or ("Stall_" .. options.sign) }, parent)
	local half = w / 2

	P(shop, "Deck", V(w, 0.5, 9), cf * CF(0, 0.25, -1), DECK, M.WoodPlanks)
	P(shop, "BackWall", V(w, 9, 0.6), cf * CF(0, 4.8, -5.2), PLASTER, M.Plaster)
	P(shop, "Skirting", V(w + 0.1, 0.8, 0.7), cf * CF(0, 0.9, -5.15), DARK_WOOD, M.Wood)
	for _, x in ipairs({ -half + 0.3, half - 0.3 }) do
		P(shop, "Post", V(0.6, 10, 0.6), cf * CF(x, 5, 3.2), DARK_WOOD, M.Wood)
		P(shop, "SideWall", V(0.4, 9, 7.6), cf * CF(x, 4.8, -1.2), PLASTER, M.Plaster)
		P(shop, "CornerPost", V(0.7, 10, 0.7), cf * CF(x, 5, -5.2), DARK_WOOD, M.Wood)
	end
	-- slate roof, two slopes and a ridge
	P(shop, "RoofFront", V(w + 2, 0.5, 6.4), cf * CF(0, 10.6, 1.6) * CFrame.Angles(math.rad(22), 0, 0), ROOF, M.Slate)
	P(shop, "RoofBack", V(w + 2, 0.5, 6.4), cf * CF(0, 10.6, -3.6) * CFrame.Angles(math.rad(-22), 0, 0), ROOF, M.Slate)
	P(shop, "Ridge", V(w + 2.4, 0.6, 0.8), cf * CF(0, 11.9, -1), RIDGE, M.Slate)

	hangingSign(shop, cf * CF(0, 8.3, 3.6), math.min(6.5, w - 3), options.sign)
	-- short curtain under the roof edge
	local strips = math.max(3, math.floor(w / 2.6))
	for i = 0, strips - 1 do
		local x = -half + 0.6 + (i + 0.5) * ((w - 1.2) / strips)
		box(shop, "Noren", V((w - 1.2) / strips - 0.1, 1.2, 0.06), cf * CF(x, 9.3, 3.9), (i % 2 == 0) and (options.cloth or ROSE) or CREAM, M.SmoothPlastic)
	end

	-- the counter
	local counter = P(shop, "Counter", V(w - 3, 3.2, 2.4), cf * CF(0, 2.1, 1.6), WOOD, M.WoodPlanks)
	P(shop, "CounterTop", V(w - 2.6, 0.25, 2.8), cf * CF(0, 3.8, 1.6), LIGHT_WOOD, M.Wood)
	box(shop, "Runner", V(w - 2.5, 0.05, 1.2), cf * CF(0, 3.96, 1.6), options.cloth or ROSE, M.SmoothPlastic)
	local topCF = cf * CF(0, 4.0, 1.6) -- the counter's surface (items sit on this)

	-- back shelves
	local shelves = {}
	for level = 0, 2 do
		local shelfCF = cf * CF(0, 2.6 + level * 2, -4.4)
		box(shop, "Shelf", V(w - 2, 0.2, 1.2), shelfCF, WOOD, M.Wood)
		table.insert(shelves, shelfCF * CF(0, 0.12, 0)) -- the shelf's surface
	end

	-- a lantern on each front post
	Build.paperLantern(shop, at(cf, -half + 0.3, 7.6, 3.7), LANTERNS[2])
	Build.paperLantern(shop, at(cf, half - 0.3, 7.6, 3.7), LANTERNS[1])

	if options.items then
		options.items(shop, topCF, w)
	end
	if options.shelfItems then
		options.shelfItems(shop, shelves, w)
	end
	return shop, counter, topCF
end

-- things that sit on shelves (big enough to read from the path)
local function fillShelves(shop, shelves, w, kinds, colors)
	for level, shelfCF in ipairs(shelves) do
		local count = math.floor((w - 3) / 1.3)
		for k = 0, count - 1 do
			local x = -(count - 1) * 0.65 + k * 1.3
			local kind = kinds[(k + level) % #kinds + 1]
			local color = colors[(k * 3 + level) % #colors + 1]
			local spot = shelfCF * CF(x, 0, 0)
			if kind == "jar" then
				jar(shop, spot.Position, 0.8, 0.7, color)
			elseif kind == "plush" then
				Build.ball(shop, "Plush", 0.8, at(spot, 0, 0.42, 0), color, M.SmoothPlastic, { CanCollide = false })
				for _, dx in ipairs({ -0.22, 0.22 }) do
					box(shop, "PlushEar", V(0.18, 0.26, 0.16), spot * CF(dx, 0.85, 0), color, M.SmoothPlastic)
				end
			elseif kind == "box" then
				box(shop, "GiftBox", V(0.8, 0.7, 0.7), spot * CF(0, 0.37, 0) * CFrame.Angles(0, math.rad(k * 13 % 20 - 10), 0), color)
				box(shop, "GiftRibbon", V(0.82, 0.12, 0.72), spot * CF(0, 0.6, 0) * CFrame.Angles(0, math.rad(k * 13 % 20 - 10), 0), CREAM, M.SmoothPlastic)
			elseif kind == "bowl" then
				Build.cylinder(shop, "Bowl", 0.45, 0.9, at(spot, 0, 0.02, 0), color, M.SmoothPlastic, { CanCollide = false })
			elseif kind == "bottle" then
				Build.cylinder(shop, "Bottle", 0.9, 0.42, at(spot, 0, 0.02, 0), color, M.Glass, { CanCollide = false, Transparency = 0.1 })
				Build.cylinder(shop, "BottleNeck", 0.3, 0.2, at(spot, 0, 0.92, 0), color, M.Glass, { CanCollide = false, Transparency = 0.1 })
			end
		end
	end
end

---------------------------------------------------------------------
-- What sits on each counter
---------------------------------------------------------------------

local COUNTER_ITEMS = {}

COUNTER_ITEMS.goods = function(shop, top)
	-- tray of little fabric charms
	box(shop, "CharmTray", V(2.4, 0.2, 1.3), top * CF(-3.6, 0.1, 0), DARK_WOOD, M.Wood)
	for k = 0, 4 do
		box(shop, "Charm", V(0.36, 0.62, 0.1), top * CF(-4.4 + k * 0.42, 0.52, (k % 2) * 0.2 - 0.1) * CFrame.Angles(math.rad(-18), 0, math.rad((k % 3 - 1) * 6)), ({ ROSE, CREAM, SAGE, GOLD, PLUM })[k + 1], M.SmoothPlastic)
	end
	-- candy jar
	jar(shop, at(top, -1.6, 0, 0.1), 1.3, 1, Color3.fromRGB(240, 248, 248), DUSTY_ROSE)
	for k = 0, 6 do
		Build.ball(shop, "Candy", 0.3, at(top, -1.6 + math.cos(k) * 0.24, 0.25 + (k % 3) * 0.26, 0.1 + math.sin(k) * 0.24), ({ ROSE, PEACH, CREAM })[k % 3 + 1], M.SmoothPlastic, { CanCollide = false })
	end
	-- a round wish doll (dusty rose, not bright red)
	local doll = Build.ball(shop, "WishDoll", 1.1, at(top, 0, 0.56, -0.2), DUSTY_ROSE, M.SmoothPlastic, { CanCollide = false })
	box(shop, "WishDollFace", V(0.6, 0.5, 0.12), doll.CFrame * CF(0, 0.06, 0.5), CREAM)
	-- a waving cat
	local cat = box(shop, "LuckyCat", V(0.8, 0.9, 0.7), top * CF(1.4, 0.47, -0.1), CREAM)
	box(shop, "LuckyCatHead", V(0.86, 0.68, 0.7), cat.CFrame * CF(0, 0.76, 0), CREAM)
	for _, dx in ipairs({ -0.26, 0.26 }) do
		box(shop, "LuckyCatEar", V(0.2, 0.26, 0.2), cat.CFrame * CF(dx, 1.2, 0), CREAM)
	end
	box(shop, "LuckyCatPaw", V(0.24, 0.5, 0.24), cat.CFrame * CF(0.48, 0.9, 0.05) * CFrame.Angles(0, 0, math.rad(-15)), CREAM)
	box(shop, "LuckyCatBib", V(0.6, 0.22, 0.74), cat.CFrame * CF(0, 0.4, 0), ROSE, M.SmoothPlastic)
	-- postcard stand
	box(shop, "CardStand", V(1.4, 1, 0.5), top * CF(3, 0.5, -0.2) * CFrame.Angles(math.rad(-15), 0, 0), DARK_WOOD, M.Wood)
	for k = 0, 2 do
		box(shop, "Postcard", V(0.42, 0.6, 0.05), top * CF(2.58 + k * 0.44, 0.9, 0.05) * CFrame.Angles(math.rad(-15), 0, math.rad((k - 1) * 4)), ({ ROSE, CREAM, PEACH })[k + 1])
	end
	Build.ball(shop, "CounterBell", 0.45, at(top, 4.4, 0.23, 0.5), GOLD, M.Metal, { CanCollide = false })
end

COUNTER_ITEMS.premium = function(shop, top)
	-- a soft glowing charm under a glass dome, on a little cushion
	box(shop, "Cushion", V(1.6, 0.35, 1.3), top * CF(0, 0.18, 0), PLUM, M.SmoothPlastic)
	Build.ball(shop, "Charm", 0.8, at(top, 0, 0.8, 0), ROSE, M.Neon, { CanCollide = false })
	Build.ball(shop, "Dome", 1.7, at(top, 0, 0.95, 0), Color3.fromRGB(250, 250, 255), M.Glass, { CanCollide = false, Transparency = 0.6 })
	Build.cylinder(shop, "DomeBase", 0.2, 1.9, at(top, 0, 0.36, 0), DARK_WOOD, M.Wood, { CanCollide = false })
	-- stacked gift boxes
	for k, info in ipairs({ { -3, 0, 1.1, ROSE }, { -3, 1.1, 0.8, CREAM }, { 3, 0, 1, PLUM } }) do
		box(shop, "GiftBox", V(info[3], info[3] * 0.8, info[3]), top * CF(info[1], info[2] * 0.8 + info[3] * 0.4, 0) * CFrame.Angles(0, math.rad(k * 9), 0), info[4])
		box(shop, "GiftRibbon", V(info[3] + 0.02, 0.14, info[3] + 0.02), top * CF(info[1], info[2] * 0.8 + info[3] * 0.65, 0) * CFrame.Angles(0, math.rad(k * 9), 0), GOLD, M.SmoothPlastic)
	end
	-- a brass key on a tag
	box(shop, "KeyTag", V(0.5, 0.06, 0.7), top * CF(1.6, 0.04, 0.3) * CFrame.Angles(0, math.rad(20), 0), CREAM)
	box(shop, "Key", V(1, 0.08, 0.16), top * CF(1.2, 0.05, 0.1) * CFrame.Angles(0, math.rad(20), 0), GOLD, M.Metal)
end

COUNTER_ITEMS.taiyaki = function(shop, top)
	local golden = Color3.fromRGB(214, 160, 92)
	-- the iron mould with three fish cooking
	box(shop, "Mould", V(3, 0.35, 1.6), top * CF(-2.6, 0.18, 0), Color3.fromRGB(70, 62, 60), M.Metal)
	-- a board of finished fish cakes
	box(shop, "Board", V(3.6, 0.2, 1.6), top * CF(2, 0.1, 0), LIGHT_WOOD, M.Wood)
	local function fish(cf)
		box(shop, "FishBody", V(1.2, 0.4, 0.7), cf, golden)
		box(shop, "FishTail", V(0.45, 0.36, 0.45), cf * CF(0.75, 0, 0) * CFrame.Angles(0, math.rad(45), 0), golden)
		box(shop, "FishEye", V(0.12, 0.12, 0.72), cf * CF(-0.36, 0.08, 0), DARK_WOOD)
	end
	for k = 0, 2 do
		fish(top * CF(-3.6 + k * 1, 0.45, 0) * CFrame.Angles(0, math.rad(90), 0))
	end
	for k = 0, 2 do
		fish(top * CF(1 + k * 1.1, 0.42, (k % 2) * 0.3 - 0.15) * CFrame.Angles(0, math.rad(80 + k * 12), 0))
	end
end

COUNTER_ITEMS.dango = function(shop, top)
	local colors = { ROSE, CREAM, SAGE }
	Build.cylinder(shop, "Plate", 0.14, 3, at(top, 1.8, 0.02, 0), CREAM, M.SmoothPlastic, { CanCollide = false })
	for s = 0, 2 do
		local base = top * CF(1.8, 0.45, -0.6 + s * 0.6) * CFrame.Angles(0, math.rad(s * 6 - 6), 0)
		box(shop, "Skewer", V(2.4, 0.1, 0.1), base, LIGHT_WOOD, M.Wood)
		for b = 0, 2 do
			Build.ball(shop, "Dango", 0.56, (base * CF(-0.6 + b * 0.6, 0, 0)).Position, colors[b + 1], M.SmoothPlastic, { CanCollide = false })
		end
	end
	-- a cup of skewers standing up
	Build.cylinder(shop, "SkewerCup", 1, 1, at(top, -2.4, 0.02, 0), DARK_WOOD, M.Wood, { CanCollide = false })
	for s = 0, 3 do
		local base = top * CF(-2.4 + (s % 2) * 0.3 - 0.15, 1.9, math.floor(s / 2) * 0.3 - 0.15) * CFrame.Angles(0, 0, math.rad((s - 1.5) * 6))
		box(shop, "Skewer", V(0.1, 2.2, 0.1), base, LIGHT_WOOD, M.Wood)
		for b = 0, 2 do
			Build.ball(shop, "Dango", 0.5, (base * CF(0, 0.2 + b * 0.5, 0)).Position, colors[b + 1], M.SmoothPlastic, { CanCollide = false })
		end
	end
end

-- a real ramune bottle: body, pinched waist, marble chamber, thin neck, cap
local RAMUNE_GLASS = Color3.fromRGB(176, 214, 206)
local function ramuneBottle(parent, bottom, scale, capColor)
	local k = scale or 1
	local nc = { CanCollide = false, CanQuery = false }
	local function glass(name, h, d, y, t)
		Build.cylinder(parent, name, h * k, d * k, bottom + V(0, y * k, 0), RAMUNE_GLASS, M.Glass, { CanCollide = false, CanQuery = false, Transparency = t or 0.15 })
	end
	glass("BottleBody", 0.72, 0.5, 0)
	glass("BottleWaist", 0.16, 0.32, 0.72)
	Build.ball(parent, "MarbleChamber", 0.4 * k, bottom + V(0, 0.98 * k, 0), RAMUNE_GLASS, M.Glass, { CanCollide = false, CanQuery = false, Transparency = 0.3 })
	Build.ball(parent, "Marble", 0.18 * k, bottom + V(0, 0.92 * k, 0), Color3.fromRGB(236, 246, 244), M.Glass, nc)
	glass("BottleNeck", 0.26, 0.24, 1.14)
	Build.cylinder(parent, "BottleCap", 0.12 * k, 0.3 * k, bottom + V(0, 1.4 * k, 0), capColor or ROSE, M.SmoothPlastic, nc)
	-- a paper label band so it reads as a drink, not a test tube
	Build.cylinder(parent, "BottleLabel", 0.26 * k, 0.51 * k, bottom + V(0, 0.2 * k, 0), CREAM, M.SmoothPlastic, nc)
end

COUNTER_ITEMS.ramune = function(shop, top)
	-- a wooden tub of ice with bottles standing in it
	Build.cylinder(shop, "Tub", 1, 2.4, at(top, -2.2, 0.02, 0), WOOD, M.Wood, { CanCollide = false })
	Build.cylinder(shop, "TubBand", 0.2, 2.46, at(top, -2.2, 0.5, 0), DARK_WOOD, M.Metal, { CanCollide = false })
	box(shop, "Ice", V(1.9, 0.2, 1.9), top * CF(-2.2, 0.95, 0) * CFrame.Angles(0, math.rad(20), 0), Color3.fromRGB(240, 248, 250), M.Ice)
	for k = 0, 3 do
		ramuneBottle(shop, at(top, -2.2 + math.cos(k * 1.6) * 0.55, 0.55, math.sin(k * 1.6) * 0.55), 0.95, (k % 2 == 0) and ROSE or SAGE)
	end
	-- a neat row of bottles
	for k = 0, 3 do
		ramuneBottle(shop, at(top, 0.8 + k * 0.8, 0.02, 0), 1, (k % 2 == 0) and ROSE or SAGE)
	end
end

COUNTER_ITEMS.ice = function(shop, top)
	-- the ice shaver: a box with a wheel on top
	box(shop, "Shaver", V(1.3, 1.8, 1.3), top * CF(-3, 0.9, -0.1), CREAM)
	box(shop, "ShaverTop", V(1.5, 0.3, 1.5), top * CF(-3, 1.95, -0.1), DUSTY_ROSE)
	P(shop, "Wheel", V(0.2, 1.3, 1.3), top * CF(-2.2, 1.5, -0.1), DARK_WOOD, M.Wood, { CanCollide = false, Shape = Enum.PartType.Cylinder })
	box(shop, "CrankArm", V(0.12, 0.6, 0.12), top * CF(-2.05, 1.75, -0.1), DARK_WOOD, M.Wood)
	Build.cylinder(shop, "CrankKnob", 0.3, 0.22, at(top, -1.95, 1.95, -0.1), CREAM, M.Wood, { CanCollide = false })
	box(shop, "ShaverChute", V(0.9, 0.12, 0.9), top * CF(-3, 0.75, 0.55), Color3.fromRGB(235, 232, 228), M.Metal)
	-- three cups of shaved ice with syrup
	for k, syrup in ipairs({ ROSE, PEACH, SAGE }) do
		local pos = at(top, -0.8 + k * 1.2, 0.02, 0.1)
		Build.cylinder(shop, "Cup", 0.7, 0.9, pos, CREAM, M.SmoothPlastic, { CanCollide = false })
		Build.ball(shop, "Ice", 1.05, pos + V(0, 0.95, 0), Color3.fromRGB(252, 252, 255), M.Snow, { CanCollide = false })
		Build.ball(shop, "Syrup", 0.75, pos + V(0, 1.3, 0), syrup, M.SmoothPlastic, { CanCollide = false })
		box(shop, "Spoon", V(0.08, 0.7, 0.05), CF(pos + V(0.2, 1.4, 0)) * CFrame.Angles(0, 0, math.rad(-20)), Color3.fromRGB(240, 236, 230))
	end
	-- syrup bottles at the back of the counter
	for k, syrup in ipairs({ ROSE, PEACH, SAGE }) do
		Build.cylinder(shop, "SyrupBottle", 1.2, 0.45, at(top, 3.6 + (k - 2) * 0.55, 0.02, -0.7), syrup, M.Glass, { CanCollide = false, Transparency = 0.05 })
	end
end

COUNTER_ITEMS.fund = function(shop, top, refs)
	-- the donation box (a wooden box with a slot) and its little sign
	local boxPart = P(shop, "DonationBox", V(2.2, 1.6, 1.4), top * CF(-1.4, 0.8, 0), WOOD, M.WoodPlanks)
	box(shop, "Slot", V(1.2, 0.06, 0.22), top * CF(-1.4, 1.62, 0), Color3.fromRGB(40, 28, 26))
	box(shop, "BoxTrim", V(2.26, 0.2, 1.46), top * CF(-1.4, 1.4, 0), DARK_WOOD, M.Wood)
	local plaque = P(shop, "BoxPlaque", V(1.7, 0.6, 0.1), top * CF(-1.4, 0.75, 0.72), CREAM, M.Wood, { CanCollide = false })
	Build.sign(plaque, "Lantern Fund", Enum.NormalId.Front, { color = DUSTY_ROSE, font = Build.SOFT })
	-- a jar of coins and a stack of folded paper lanterns
	jar(shop, at(top, 1, 0, 0.1), 1.1, 0.9, Color3.fromRGB(248, 248, 244), LIGHT_WOOD)
	for k = 0, 5 do
		Build.cylinder(shop, "Coin", 0.08, 0.36, at(top, 1 + math.cos(k) * 0.2, 0.12 + k * 0.09, 0.1 + math.sin(k) * 0.2), GOLD, M.Metal, { CanCollide = false })
	end
	for k = 0, 2 do
		Build.cylinder(shop, "FoldedLantern", 0.3, 0.9, at(top, 2.6, 0.02 + k * 0.32, 0), LANTERNS[k + 1], M.SmoothPlastic, { CanCollide = false })
	end
	refs.donatePrompt = Build.prompt(boxPart, "Donate", "Lantern Fund", 0, 9)
end

---------------------------------------------------------------------
-- Waiting rooms (the party cafés), same style as the stalls
---------------------------------------------------------------------

local HUT_ACCENTS = { ROSE, PEACH, SAGE, PLUM }

local function buildHut(parent, center, capacity, name, index, Config)
	local hut = Build.make("Model", { Name = "PartyCafe_" .. capacity }, parent)
	local c = center
	local accent = HUT_ACCENTS[index]

	P(hut, "Step", V(14, 0.5, 2), c + V(0, 0.05, 8), STONE, M.Slate)
	P(hut, "Floor", V(18, 1, 14), c + V(0, 0.1, 0), DECK, M.WoodPlanks)
	P(hut, "BackWall", V(18, 11, 1), c + V(0, 5.6, -6.5), PLASTER, M.Plaster)
	P(hut, "SideWallL", V(1, 11, 14), c + V(-8.5, 5.6, 0), PLASTER, M.Plaster)
	P(hut, "SideWallR", V(1, 11, 14), c + V(8.5, 5.6, 0), PLASTER, M.Plaster)
	P(hut, "Wainscot", V(17, 3, 0.3), c + V(0, 2, -5.9), LIGHT_WOOD, M.Wood)
	for _, x in ipairs({ -8.5, 8.5 }) do
		for _, z in ipairs({ -6.5, 6.5 }) do
			P(hut, "CornerPost", V(1.3, 11.2, 1.3), c + V(x, 5.6, z), DARK_WOOD, M.Wood)
		end
	end
	P(hut, "PillarL", V(3, 8, 1), c + V(-7.2, 4.6, 6.5), PLASTER, M.Plaster)
	P(hut, "PillarR", V(3, 8, 1), c + V(7.2, 4.6, 6.5), PLASTER, M.Plaster)
	local lintel = P(hut, "Lintel", V(18, 3, 1), c + V(0, 10.1, 6.5), PLASTER, M.Plaster)

	-- slate roof, two slopes and a ridge (like the stalls)
	P(hut, "RoofFront", V(21, 0.5, 9.4), CFrame.new(c + V(0, 12.7, 3.5)) * CFrame.Angles(math.rad(20), 0, 0), ROOF, M.Slate)
	P(hut, "RoofBack", V(21, 0.5, 9.4), CFrame.new(c + V(0, 12.7, -3.5)) * CFrame.Angles(math.rad(-20), 0, 0), ROOF, M.Slate)
	P(hut, "Ridge", V(21.4, 0.7, 1), c + V(0, 14.3, 0), RIDGE, M.Slate)
	for _, x in ipairs({ -8.5, 8.5 }) do -- fill the triangle under the roof
		local gable = Build.make("WedgePart", { Name = "Gable", Size = V(0.8, 2.6, 7), Anchored = true, Color = PLASTER, Material = M.Plaster }, hut)
		gable.CFrame = CFrame.new(c + V(x, 12.4, 3.4)) * CFrame.Angles(0, math.rad(180), 0)
		local gable2 = gable:Clone()
		gable2.CFrame = CFrame.new(c + V(x, 12.4, -3.4))
		gable2.Parent = hut
	end

	hangingSign(hut, CFrame.new(c + V(0, 10.1, 7.4)), 8, name)
	-- curtain strips over the door
	for i = -1, 1 do
		box(hut, "Noren", V(3.6, 2.4 + (i == 0 and 0.15 or 0), 0.08), c + V(i * 3.8, 7.4, 7.1), (i == 0) and CREAM or accent, M.SmoothPlastic)
	end

	-- Inside: low table, cushions you can sit on, a tea set
	P(hut, "Rug", V(12, 0.1, 8), c + V(0, 0.66, -0.5), CREAM, M.Fabric)
	P(hut, "RugBorder", V(12.4, 0.08, 8.4), c + V(0, 0.63, -0.5), accent, M.Fabric)
	P(hut, "LowTable", V(5, 0.4, 3.2), c + V(0, 2, -1), WOOD, M.Wood)
	for _, x in ipairs({ -2.2, 2.2 }) do
		for _, z in ipairs({ -2.3, 0.3 }) do
			P(hut, "TableLeg", V(0.4, 1.3, 0.4), c + V(x, 1.15, z), DARK_WOOD, M.Wood)
		end
	end
	for k = 1, capacity do
		local angle = (k / capacity) * math.pi * 2 + 0.3
		-- floor top is 0.6 and the rug top 0.71: the cushion rests right on the rug
		local pos = c + V(math.cos(angle) * 4.4, 0.71 + 0.35, -1 + math.sin(angle) * 3.4)
		local facing = CFrame.lookAt(pos, V(c.X, pos.Y, c.Z - 1))
		sitSpot(hut, facing, V(2.2, 0.7, 2.2), "Cushion", (k % 2 == 0) and accent or CREAM)
	end
	local top = c + V(0, 2.22, -1)
	Build.ball(hut, "Teapot", 0.9, top + V(-1, 0.45, 0), SAGE, M.SmoothPlastic, { CanCollide = false })
	box(hut, "TeapotSpout", V(0.5, 0.15, 0.15), CFrame.new(top + V(-0.4, 0.55, 0)) * CFrame.Angles(0, 0, math.rad(30)), SAGE)
	box(hut, "TeapotLid", V(0.35, 0.12, 0.35), CFrame.new(top + V(-1, 0.95, 0)), DARK_WOOD)
	for k = 1, math.min(capacity, 4) do
		Build.cylinder(hut, "TeaCup", 0.35, 0.42, top + V(0.4 + (k % 2) * 0.7, 0.01, -0.8 + math.floor((k - 1) / 2) * 1.4), CREAM, M.SmoothPlastic, { CanCollide = false })
	end
	Build.cylinder(hut, "Plate", 0.08, 1.2, top + V(1.5, 0.01, 0.6), CREAM, M.SmoothPlastic, { CanCollide = false })
	for k = 0, 2 do
		Build.ball(hut, "Dango", 0.34, top + V(1.15 + k * 0.34, 0.27, 0.6), ({ ROSE, CREAM, SAGE })[k + 1], M.SmoothPlastic, { CanCollide = false })
	end

	-- Back wall: hanging scroll (your art), shelves, a clock
	-- (the back wall's inside face is at z = -6: everything below hangs flat on it)
	local scroll = P(hut, "Scroll", V(2.2, 5.4, 0.1), c + V(-4.5, 6.4, -5.94), CREAM, M.SmoothPlastic, { CanCollide = false })
	Build.artSurface(scroll, Enum.NormalId.Front, Config.ART.hutScroll, "Waiting room scroll")
	box(hut, "ScrollRod", V(2.6, 0.2, 0.2), CFrame.new(c + V(-4.5, 9.15, -5.88)), DARK_WOOD, M.Wood)
	box(hut, "ScrollWeight", V(2.4, 0.16, 0.16), CFrame.new(c + V(-4.5, 3.65, -5.9)), DARK_WOOD, M.Wood)
	box(hut, "ScrollCord", V(0.05, 0.6, 0.05), CFrame.new(c + V(-4.5, 9.5, -5.95)), DARK_WOOD, M.Wood)
	local shelfCF = CFrame.new(c + V(3.4, 6.2, -5.5))
	box(hut, "Shelf", V(6, 0.2, 1), shelfCF, WOOD, M.Wood)
	box(hut, "Shelf2", V(6, 0.2, 1), shelfCF * CF(0, 1.8, 0), WOOD, M.Wood)
	for k = 0, 3 do
		box(hut, "Book", V(0.3, 0.9 + (k % 2) * 0.15, 0.7), shelfCF * CF(-2.6 + k * 0.34, 0.57 + (k % 2) * 0.07, 0), ({ ROSE, CREAM, SAGE, PLUM })[k + 1])
	end
	jar(hut, at(shelfCF, 0.6, 0.1, 0), 0.8, 0.6, Color3.fromRGB(250, 236, 238))
	Build.plant(hut, at(shelfCF, 2, 0.1, 0), 0.45)
	-- a cat plush on the top shelf, looking slightly the wrong way
	local cat = Build.ball(hut, "CatPlush", 0.9, at(shelfCF, 1.6, 2.36, 0), CREAM, M.SmoothPlastic, { CanCollide = false })
	for _, dx in ipairs({ -0.24, 0.24 }) do
		box(hut, "CatEar", V(0.2, 0.26, 0.2), cat.CFrame * CF(dx, 0.45, 0) * CFrame.Angles(0, math.rad(60), 0), CREAM, M.SmoothPlastic)
	end
	local clock = Build.make("Part", { Name = "Clock", Shape = Enum.PartType.Cylinder, Size = V(0.15, 1.4, 1.4), CFrame = CFrame.new(c + V(0, 8.6, -5.925)) * CFrame.Angles(0, math.rad(90), 0), Color = LIGHT_WOOD, Material = M.Wood, Anchored = true }, hut)
	clock.TopSurface = Enum.SurfaceType.Smooth
	box(hut, "ClockHand", V(0.07, 0.5, 0.04), CFrame.new(c + V(0, 8.6, -5.83)) * CFrame.Angles(0, 0, math.rad(-35)) * CF(0, 0.22, 0), DARK_WOOD)

	-- side walls: a warm window with curtains, coat hooks, a lamp
	box(hut, "Window", V(0.2, 3.2, 4), CFrame.new(c + V(-7.95, 6, -1)), Color3.fromRGB(255, 225, 190), M.Neon)
	box(hut, "WindowFrame", V(0.3, 0.3, 4.4), CFrame.new(c + V(-7.88, 6, -1)), DARK_WOOD, M.Wood)
	for _, z in ipairs({ -3.4, 1.4 }) do
		box(hut, "Curtain", V(0.15, 3.8, 1.2), CFrame.new(c + V(-7.92, 6, z)), accent, M.SmoothPlastic)
	end
	for k = 0, 2 do
		box(hut, "Hook", V(0.4, 0.15, 0.15), CFrame.new(c + V(7.85, 7, -3 + k * 1.5)), DARK_WOOD, M.Wood)
	end
	box(hut, "Scarf", V(0.15, 2.2, 0.8), CFrame.new(c + V(7.9, 6.0, -1.5)), accent, M.SmoothPlastic)
	Build.cylinder(hut, "LampPole", 4, 0.2, c + V(6.3, 0.6, -4.6), DARK_WOOD, M.Wood, { CanCollide = false })
	local shade = Build.cylinder(hut, "LampShade", 1.1, 1.5, c + V(6.3, 4.6, -4.6), CREAM, M.SmoothPlastic, { CanCollide = false })
	Build.light(shade, 0.9, 14, Color3.fromRGB(255, 205, 160), true)
	Build.plant(hut, c + V(-6.6, 0.6, 4.6), 1)
	for k = 0, 2 do
		box(hut, "BoardGame", V(1.8 - k * 0.15, 0.3, 1.2), CFrame.new(c + V(6.2, 0.76 + k * 0.32, 4.4)) * CFrame.Angles(0, math.rad(k * 9 - 6), 0), ({ accent, CREAM, ROSE })[k + 1])
	end
	Build.paperLantern(hut, c + V(-9.6, 8.6, 7.8), LANTERNS[1])
	Build.paperLantern(hut, c + V(9.6, 8.6, 7.8), LANTERNS[2])
	local lamp = Build.ball(hut, "CeilingLamp", 1.2, c + V(0, 9.5, -1), Color3.fromRGB(255, 235, 205), M.Neon, { CanCollide = false })
	Build.light(lamp, 1, 18, Color3.fromRGB(255, 214, 170), true)

	local zone = P(hut, "Zone", V(15, 9, 12), c + V(0, 5, 0.5), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local status = Build.label(lintel, "0 / " .. capacity, 6, 220, 48)

	return { capacity = capacity, zone = zone, status = status, model = hut }
end

---------------------------------------------------------------------
-- Break Room: arcade machines, a ball, snacks, places to sit
-- cf: centre of the room, front (+z) faces the path.
---------------------------------------------------------------------

local function buildBreakRoom(parent, cf, refs, Config)
	local room = Build.make("Model", { Name = "BreakRoom" }, parent)
	local W, D = 34, 24 -- width, depth
	local hw, hd = W / 2, D / 2

	P(room, "Deck", V(W, 0.6, D), cf * CF(0, 0.3, 0), DECK, M.WoodPlanks)
	P(room, "Step", V(10, 0.3, 2), cf * CF(0, 0.15, hd + 1), STONE, M.Slate)
	P(room, "BackWall", V(W, 9, 0.6), cf * CF(0, 5.1, -hd + 0.3), PLASTER, M.Plaster)
	P(room, "Skirting", V(W + 0.1, 0.8, 0.7), cf * CF(0, 1, -hd + 0.3), DARK_WOOD, M.Wood)
	for _, x in ipairs({ -hw + 0.3, hw - 0.3 }) do
		P(room, "SideWall", V(0.6, 4, D - 2), cf * CF(x, 2.6, -1), PLASTER, M.Plaster) -- low half walls
		P(room, "SideRail", V(0.8, 0.3, D - 2), cf * CF(x, 4.7, -1), WOOD, M.Wood)
	end
	for _, x in ipairs({ -hw + 0.3, 0, hw - 0.3 }) do
		for _, z in ipairs({ -hd + 0.3, hd - 0.4 }) do
			P(room, "Post", V(0.8, 10, 0.8), cf * CF(x, 5.5, z), DARK_WOOD, M.Wood)
		end
	end
	P(room, "RoofFront", V(W + 3, 0.5, 14), cf * CF(0, 12.6, 6.2) * CFrame.Angles(math.rad(18), 0, 0), ROOF, M.Slate)
	P(room, "RoofBack", V(W + 3, 0.5, 14), cf * CF(0, 12.6, -6.2) * CFrame.Angles(math.rad(-18), 0, 0), ROOF, M.Slate)
	P(room, "Ridge", V(W + 3.4, 0.7, 1), cf * CF(0, 14.8, 0), RIDGE, M.Slate)

	for i = 0, 7 do
		box(room, "Noren", V(3.9, 1.2, 0.06), cf * CF(-14 + i * 4, 9.9, hd + 0.1), (i % 2 == 0) and ROSE or CREAM, M.SmoothPlastic)
	end
	Build.lanternString(room, at(cf, -hw + 0.3, 10.6, -hd + 1.2), at(cf, hw - 0.3, 10.6, -hd + 1.2), 10, LANTERNS)

	-- two arcade machines against the back wall (rose and warm wood)
	refs.arcade = {}
	local backZ = -hd + 2.2
	for i, x in ipairs({ -11, -6 }) do
		local base = cf * CF(x, 0.6, backZ)
		local body = (i == 1) and ROSE or Color3.fromRGB(196, 150, 112)
		P(room, "Cabinet", V(3.4, 6.4, 2.6), base * CF(0, 3.2, 0), body, M.SmoothPlastic)
		P(room, "CabinetSide", V(3.5, 6.5, 0.3), base * CF(0, 3.2, -1.2), CREAM, M.SmoothPlastic)
		local screen = P(room, "Screen", V(2.6, 2, 0.1), base * CF(0, 4.3, 1.32) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(32, 24, 34), M.SmoothPlastic, { CanCollide = false })
		local screenGui = Build.artSurface(screen, Enum.NormalId.Back, Config.ART.arcadeScreen, "Arcade attract screen", { dark = true, title = "Mochi Catch", sub = "press E to play" })
		local best = Build.make("TextLabel", { Name = "Best", Size = UDim2.fromScale(1, 0.22), Position = UDim2.fromScale(0, 0.78), BackgroundTransparency = 0.3, BackgroundColor3 = Color3.fromRGB(40, 28, 40), BorderSizePixel = 0, Text = "best: nobody yet", TextScaled = true, FontFace = Build.SOFT, TextColor3 = SIGN_TEXT }, screenGui)
		local marquee = P(room, "Marquee", V(3.4, 0.9, 0.2), base * CF(0, 6.1, 1.4), CREAM, M.SmoothPlastic, { CanCollide = false })
		Build.artSurface(marquee, Enum.NormalId.Back, Config.ART.arcadeMarquee, "Arcade sign", { title = "Mochi Catch" })
		local panel = P(room, "Controls", V(3.2, 0.3, 1.2), base * CF(0, 3.1, 1.9) * CFrame.Angles(math.rad(15), 0, 0), Color3.fromRGB(60, 46, 50), M.SmoothPlastic)
		for b = 0, 2 do
			Build.cylinder(room, "Button", 0.16, 0.38, at(panel.CFrame, 0.2 + b * 0.55, 0.14, 0), ({ ROSE, GOLD, SAGE })[b + 1], M.SmoothPlastic, { CanCollide = false })
		end
		box(room, "Joystick", V(0.12, 0.5, 0.12), panel.CFrame * CF(-0.8, 0.38, 0), Color3.fromRGB(40, 32, 34))
		Build.ball(room, "JoystickTop", 0.34, at(panel.CFrame, -0.8, 0.68, 0), DUSTY_ROSE, M.SmoothPlastic, { CanCollide = false })
		Build.light(screen, 0.6, 8, Color3.fromRGB(255, 196, 214))
		table.insert(refs.arcade, { prompt = Build.prompt(panel, "Play Mochi Catch", "Arcade", 0, 8), best = best })
	end
	-- Daichi leans on the side of the first machine
	refs.arcadeSpot = { ground = at(cf, -13.6, 0.6, backZ + 1.6), facing = at(cf, -9, 0.6, backZ + 7) }

	-- capsule toy machine
	Build.cylinder(room, "GachaBase", 2.2, 1.8, at(cf, -1, 0.6, backZ), DUSTY_ROSE, M.SmoothPlastic)
	Build.ball(room, "GachaGlobe", 1.9, at(cf, -1, 3.7, backZ), Color3.fromRGB(245, 250, 250), M.Glass, { Transparency = 0.35, CanCollide = false })
	for k = 0, 5 do
		Build.ball(room, "Capsule", 0.5, at(cf, -1 + math.cos(k) * 0.45, 3.25 + (k % 2) * 0.4, backZ + math.sin(k) * 0.45), LANTERNS[k % 4 + 1], M.SmoothPlastic, { CanCollide = false })
	end

	-- vending machine in cream and wood (rows of drinks behind glass)
	local vb = cf * CF(4, 0, backZ)
	P(room, "VendingMachine", V(3.6, 6.6, 1.6), vb * CF(0, 3.9, -0.5), CREAM, M.SmoothPlastic)
	P(room, "VendBase", V(3.6, 2, 1.1), vb * CF(0, 1.6, 0.8), CREAM, M.SmoothPlastic)
	P(room, "VendTop", V(3.6, 0.6, 1.1), vb * CF(0, 6.9, 0.8), CREAM, M.SmoothPlastic)
	for _, x in ipairs({ -1.65, 1.65 }) do
		P(room, "VendSide", V(0.3, 4, 1.1), vb * CF(x, 4.6, 0.8), CREAM, M.SmoothPlastic)
	end
	P(room, "VendTrim", V(3.8, 0.5, 2.9), vb * CF(0, 7.3, 0), WOOD, M.Wood)
	box(room, "VendGlass", V(3, 4, 0.1), vb * CF(0, 4.6, 1.3), Color3.fromRGB(255, 248, 236), M.Glass).Transparency = 0.5
	local glow = box(room, "VendBack", V(3, 4, 0.1), vb * CF(0, 4.6, 0.38), Color3.fromRGB(255, 236, 214), M.Neon)
	for row = 0, 2 do
		for col = 0, 3 do
			Build.cylinder(room, "Can", 0.7, 0.45, at(vb, -1.08 + col * 0.72, 2.75 + row * 1.25, 0.8), ({ ROSE, PEACH, SAGE, CREAM })[(row + col) % 4 + 1], M.SmoothPlastic, { CanCollide = false })
		end
	end
	local vendSign = P(room, "VendSign", V(3, 0.45, 0.1), vb * CF(0, 7.3, 1.5), SIGN_WOOD, M.Wood, { CanCollide = false })
	Build.sign(vendSign, "Cold drinks", Enum.NormalId.Front, { color = SIGN_TEXT, font = Build.SOFT })
	Build.light(glow, 0.6, 10, Color3.fromRGB(255, 230, 200))

	-- snack shelf
	local snackShelf = cf * CF(11, 0, backZ)
	for level = 0, 2 do
		box(room, "SnackShelf", V(5, 0.2, 1.4), snackShelf * CF(0, 1.6 + level * 1.6, 0), WOOD, M.Wood)
		for k = 0, 3 do
			box(room, "SnackBag", V(0.8, 1, 0.5), snackShelf * CF(-1.8 + k * 1.2, 2.22 + level * 1.6, 0) * CFrame.Angles(0, 0, math.rad((k % 2) * 6 - 3)), ({ ROSE, PEACH, CREAM, SAGE })[(k + level) % 4 + 1])
		end
	end

	-- seating: a low table with a board game, cushions you can sit on, two chairs
	local tableCF = cf * CF(8, 0.6, 3)
	P(room, "LowTable", V(4.4, 0.4, 3.2), tableCF * CF(0, 1.2, 0), WOOD, M.Wood)
	P(room, "TableBase", V(3, 1, 2), tableCF * CF(0, 0.5, 0), DARK_WOOD, M.Wood)
	for gx = 0, 3 do
		for gz = 0, 3 do
			box(room, "BoardSquare", V(0.6, 0.06, 0.6), tableCF * CF(-0.9 + gx * 0.6, 1.43, -0.9 + gz * 0.6), ((gx + gz) % 2 == 0) and CREAM or DARK_WOOD)
		end
	end
	for k, off in ipairs({ V(-3.4, 0, 0), V(3.4, 0, 0), V(0, 0, 2.8) }) do
		local spot = tableCF * CF(off)
		-- the deck top is at the table's base height: the cushion rests on it
		sitSpot(room, CFrame.lookAt(spot.Position + V(0, 0.35, 0), tableCF.Position + V(0, 0.35, 0)), V(2, 0.7, 2), "Cushion", ({ ROSE, CREAM, SAGE })[k])
	end
	local chairColor = { PEACH, CREAM }
	for k, off in ipairs({ V(-10, 0, 6), V(-6.5, 0, 7.6) }) do
		Build.chair(room, CFrame.lookAt(at(cf, off.X, 0.6, off.Z), at(cf, -8, 0.6, 2)), chairColor[k])
	end
	Build.plant(room, at(cf, hw - 2, 0.6, hd - 2), 1.2)
	Build.plant(room, at(cf, -hw + 2, 0.6, hd - 2), 1)
	Build.cylinder(room, "Bin", 1.4, 1, at(cf, hw - 2, 0.6, -hd + 5), WOOD, M.Wood)

	-- a soft ball to kick around together (real physics)
	local ball = Build.ball(room, "TemariBall", 2.2, at(cf, -3, 2.6, 4), ROSE, M.SmoothPlastic, { Anchored = false })
	ball.CustomPhysicalProperties = PhysicalProperties.new(0.2, 0.4, 0.6)
	refs.ball = { part = ball, home = ball.Position }
	return room
end

---------------------------------------------------------------------
-- Leaderboard board
---------------------------------------------------------------------

local function buildLeaderboard(parent, ground, facing)
	local model = Build.make("Model", { Name = "Leaderboards" }, parent)
	local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z))
	P(model, "Deck", V(18, 0.4, 4), cf * CF(0, 0.2, 0), DECK, M.WoodPlanks)
	for _, x in ipairs({ -7.6, 7.6 }) do
		P(model, "Post", V(0.8, 13, 0.8), cf * CF(x, 6.5, 0), DARK_WOOD, M.Wood)
	end
	P(model, "RoofFront", V(19, 0.5, 2.4), cf * CF(0, 13.3, -1) * CFrame.Angles(math.rad(-20), 0, 0), ROOF, M.Slate)
	P(model, "RoofBack", V(19, 0.5, 2.4), cf * CF(0, 13.3, 1) * CFrame.Angles(math.rad(20), 0, 0), ROOF, M.Slate)
	P(model, "Ridge", V(19.4, 0.5, 0.6), cf * CF(0, 13.8, 0), RIDGE, M.Slate)
	P(model, "Backing", V(15, 10, 0.5), cf * CF(0, 7.4, 0), PLASTER, M.Plaster)
	local screen = P(model, "LeaderboardScreen", V(14, 9, 0.2), cf * CF(0, 7.4, -0.35), Color3.fromRGB(56, 40, 50), M.SmoothPlastic)
	screen:SetAttribute("Leaderboard", true)
	Build.light(screen, 0.4, 12, Color3.fromRGB(255, 214, 220))
	Build.paperLantern(model, at(cf, -8.6, 11, -0.8), LANTERNS[1])
	Build.paperLantern(model, at(cf, 8.6, 11, -0.8), LANTERNS[2])
	return screen
end

---------------------------------------------------------------------
-- Shrine (warm wood, no bright red, plain English signs)
-- cf: centre of the platform, front (+z) faces the path.
---------------------------------------------------------------------

local function foxStatue(parent, cf)
	P(parent, "Pedestal", V(2.2, 2.4, 2.2), cf * CF(0, 1.2, 0), STONE, M.Slate)
	local stone = Color3.fromRGB(225, 220, 212)
	box(parent, "FoxBody", V(1, 1.6, 1.4), cf * CF(0, 3.2, -0.1), stone, M.Slate)
	local head = box(parent, "FoxHead", V(0.9, 0.8, 0.9), cf * CF(0, 4.4, 0.2), stone, M.Slate)
	box(parent, "FoxSnout", V(0.4, 0.35, 0.5), head.CFrame * CF(0, -0.1, 0.6), stone, M.Slate)
	for _, x in ipairs({ -0.28, 0.28 }) do
		box(parent, "FoxEar", V(0.25, 0.5, 0.15), head.CFrame * CF(x, 0.55, 0), stone, M.Slate)
	end
	box(parent, "FoxBib", V(1.05, 0.5, 0.2), cf * CF(0, 3.7, 0.62), DUSTY_ROSE, M.SmoothPlastic)
	box(parent, "FoxTail", V(0.5, 1.4, 0.5), cf * CF(0.3, 3.2, -0.85) * CFrame.Angles(math.rad(20), 0, 0), stone, M.Slate)
end

local function buildShrine(parent, cf, refs)
	local shrine = Build.make("Model", { Name = "Shrine" }, parent)

	-- a wide stone platform with plenty of room to walk around
	P(shrine, "Platform", V(40, 1.2, 46), cf * CF(0, 0.6, 0), STONE, M.Slate)
	for i = 0, 2 do
		P(shrine, "Step", V(12, 0.4, 1.6), cf * CF(0, 1.0 - i * 0.4, 23.8 + i * 1.6), STONE, M.Slate)
	end
	-- a paved walk from the steps to the bell
	for k = 0, 6 do
		P(shrine, "WalkStone", V(5, 0.12, 2.4), cf * CF(((k % 2) * 2 - 1) * 0.3, 1.24, 21 - k * 3.3), Color3.fromRGB(176, 166, 158), M.Slate)
	end

	-- the shrine building, at the back of the platform
	local base = cf * CF(0, 1.2, -12)
	P(shrine, "Floor", V(14, 1, 12), base * CF(0, 0.5, 0), DECK, M.WoodPlanks)
	for _, x in ipairs({ -6.5, 6.5 }) do
		for _, z in ipairs({ -5.5, 5.5 }) do
			Build.cylinder(shrine, "Pillar", 9, 0.9, at(base, x, 1, z), WOOD, M.Wood)
		end
	end
	P(shrine, "BackWall", V(13, 8, 0.6), base * CF(0, 5, -5.5), PLASTER, M.Plaster)
	P(shrine, "RoofFront", V(18, 0.6, 9), base * CF(0, 11.3, 3.4) * CFrame.Angles(math.rad(24), 0, 0), ROOF, M.Slate)
	P(shrine, "RoofBack", V(18, 0.6, 9), base * CF(0, 11.3, -3.4) * CFrame.Angles(math.rad(-24), 0, 0), ROOF, M.Slate)
	P(shrine, "Ridge", V(18.4, 0.8, 1), base * CF(0, 13.2, 0), RIDGE, M.Slate)
	P(shrine, "Beam", V(14, 0.8, 0.8), base * CF(0, 9.4, 5.5), DARK_WOOD, M.Wood)
	-- thick rope across the front with paper streamers
	P(shrine, "Rope", V(13, 0.7, 0.7), base * CF(0, 8.6, 5.9), Color3.fromRGB(215, 190, 140), M.SmoothPlastic, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	for k = 0, 4 do
		local x = -4.8 + k * 2.4
		for seg = 0, 2 do
			box(shrine, "Streamer", V(0.35, 0.5, 0.05), base * CF(x + ((seg % 2) * 0.2 - 0.1), 8 - seg * 0.45, 5.95), CREAM)
		end
	end

	-- bell + rope + offering box
	local bell = Build.ball(shrine, "Bell", 1.6, at(base, 0, 8.2, 5.2), GOLD, M.Metal)
	P(shrine, "BellRope", V(0.35, 5.5, 0.35), base * CF(0, 4.6, 5.6), DUSTY_ROSE, M.SmoothPlastic, { CanCollide = false })
	local offering = P(shrine, "OfferingBox", V(4, 2, 2.4), base * CF(0, 2, 4), WOOD, M.Wood)
	for k = 0, 4 do
		box(shrine, "Slat", V(0.2, 0.1, 2.42), base * CF(-1.6 + k * 0.8, 3.02, 4), DARK_WOOD, M.Wood)
	end
	refs.bell = bell
	refs.bellPrompt = Build.prompt(offering, "Ring the bell", "Shrine", 0, 10)
	-- fruit offering on a little stand inside
	P(shrine, "OfferingStand", V(1.6, 1.4, 1.6), base * CF(0, 1.7, -3.5), LIGHT_WOOD, M.Wood)
	for k = 0, 3 do
		Build.ball(shrine, "Orange", 0.55, at(base, (k % 3) * 0.4 - 0.4, 2.7 + math.floor(k / 3) * 0.4, -3.5 + (k % 2) * 0.4 - 0.2), PEACH, M.SmoothPlastic, { CanCollide = false })
	end
	-- barrels stacked neatly by the wall: two on the floor, one centred on top
	for k, spot in ipairs({ { 9.2, 0 }, { 10.9, 0 }, { 10.05, 1.6 } }) do
		local pos = at(base, spot[1], spot[2], -4)
		Build.cylinder(shrine, "Barrel", 1.6, 1.6, pos, CREAM, M.SmoothPlastic)
		Build.cylinder(shrine, "BarrelBand", 0.3, 1.66, pos + V(0, 0.6, 0), DUSTY_ROSE, M.SmoothPlastic)
	end

	-- fortunes box + paper rack
	local fortune = P(shrine, "FortuneBox", V(2, 3, 2), cf * CF(-13, 2.7, 6), WOOD, M.Wood)
	local sign = P(shrine, "FortuneSign", V(3, 1, 0.2), cf * CF(-13, 4.7, 6), SIGN_WOOD, M.Wood)
	Build.sign(sign, "Fortunes", Enum.NormalId.Back, { color = SIGN_TEXT, font = Build.SOFT })
	Build.sign(sign, "Fortunes", Enum.NormalId.Front, { color = SIGN_TEXT, font = Build.SOFT })
	refs.fortunePrompt = Build.prompt(fortune, "Draw a fortune", "Fortunes", 0.5, 10)
	P(shrine, "RackTop", V(8, 0.3, 0.3), cf * CF(13, 5, 10), DARK_WOOD, M.Wood)
	for _, x in ipairs({ 9.2, 16.8 }) do
		P(shrine, "RackPost", V(0.4, 4.5, 0.4), cf * CF(x, 3.5, 10), DARK_WOOD, M.Wood)
	end
	for k = 0, 11 do
		box(shrine, "Paper", V(0.35, 0.9, 0.1), cf * CF(9.8 + k * 0.6, 4.4, 10) * CFrame.Angles(0, 0, math.rad((k % 3 - 1) * 8)), CREAM)
	end

	-- wish plaques hanging on a frame
	P(shrine, "PlaqueFrame", V(6.6, 0.4, 0.4), cf * CF(13, 5.4, 0), DARK_WOOD, M.Wood)
	for _, x in ipairs({ 9.9, 16.1 }) do
		P(shrine, "PlaquePost", V(0.4, 4.2, 0.4), cf * CF(x, 3.3, 0), DARK_WOOD, M.Wood)
	end
	P(shrine, "PlaqueRoof", V(7.2, 0.25, 1.6), cf * CF(13, 5.8, 0), ROOF, M.Slate)
	for k = 0, 9 do
		local row = k % 2
		box(shrine, "WishPlaque", V(0.9, 0.7, 0.08), cf * CF(10.5 + math.floor(k / 2) * 1.2 + row * 0.5, 4.7 - row * 0.8, 0.26) * CFrame.Angles(0, 0, math.rad((k % 3 - 1) * 7)), LIGHT_WOOD, M.Wood)
	end

	-- water basin with ladles
	P(shrine, "BasinStone", V(2.4, 2, 4), cf * CF(-13, 2.2, -2), STONE, M.Slate)
	box(shrine, "BasinWater", V(1.8, 0.1, 3.4), cf * CF(-13, 3.22, -2), Color3.fromRGB(140, 180, 196), M.Glass).Transparency = 0.25
	for k = 0, 1 do
		box(shrine, "LadleHandle", V(1.8, 0.08, 0.08), cf * CF(-13, 3.3, -2.6 + k * 1.1) * CFrame.Angles(0, math.rad(20 - k * 30), 0), LIGHT_WOOD, M.Wood)
	end

	-- incense burner with smoke
	Build.cylinder(shrine, "IncenseBurner", 1.4, 1.6, at(cf, 6, 1.2, 12), Color3.fromRGB(120, 95, 70), M.Metal)
	local smoke = box(shrine, "IncenseTop", V(1.2, 0.1, 1.2), cf * CF(6, 2.65, 12), Color3.fromRGB(80, 70, 60))
	Build.make("ParticleEmitter", { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(235, 228, 232)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) }), Size = NumberSequence.new(0.4, 2), Lifetime = NumberRange.new(3, 5), Rate = 4, Speed = NumberRange.new(1, 1.6), SpreadAngle = Vector2.new(10, 10), Acceleration = V(0.3, 0.2, 0) }, smoke)

	foxStatue(shrine, cf * CF(-6, 1.2, 19))
	foxStatue(shrine, cf * CF(6, 1.2, 19))
	Build.stoneLantern(shrine, at(cf, -15, 1.2, 17))
	Build.stoneLantern(shrine, at(cf, 15, 1.2, 17))
	Build.sakuraTree(shrine, at(cf, -25, 0, -14), 1.3, 99)
	Build.sakuraTree(shrine, at(cf, 25, 0, -14), 1.2, 98)
	-- a broom leaning on a pillar and a bucket
	box(shrine, "LeaningBroom", V(0.2, 4.5, 0.2), base * CF(7.2, 2.2, 4.9) * CFrame.Angles(0, 0, math.rad(-14)), LIGHT_WOOD, M.Wood)
	Build.cylinder(shrine, "Bucket", 1, 1, at(base, 7.8, 0, 3.5), WOOD, M.Wood)

	-- the wooden gate in front, with a plain English plaque
	local gate = Build.torii(shrine, V(0, 0, 0), 12, 14, "Shrine")
	gate.WorldPivot = CFrame.new()
	gate:PivotTo(cf * CF(0, 0, 30))

	refs.keeperSpot = { ground = at(cf, -5, 1.2, 12), facing = at(cf, 0, 1.2, 20) }
	refs.bellSpot = { ground = at(base, 2.6, 1, 5.2), facing = at(base, 0, 1, 3) }
end

---------------------------------------------------------------------
-- Koi pond: real water dug below the grass, a rocky bank, a bridge with
-- a little roof, and Hina's dock. Everything here is relative to its centre.
---------------------------------------------------------------------

local POND_BLOBS = { { V(-8, 0, 0), 16 }, { V(8, 0, -4), 14 }, { V(6, 0, 9), 10 } }
local WATER_LEVEL = -0.9 -- the water sits a little below the grass, so the bank shows

local function inPond(c, pos, margin)
	for _, blob in ipairs(POND_BLOBS) do
		local d = (V(pos.X, 0, pos.Z) - V(c.X + blob[1].X, 0, c.Z + blob[1].Z)).Magnitude
		if d < blob[2] - (margin or 0) then
			return true
		end
	end
	return false
end

local function buildPond(parent, c, refs, terrain)
	local pond = Build.make("Model", { Name = "Pond" }, parent)
	local rockColors = { Color3.fromRGB(150, 145, 140), Color3.fromRGB(128, 124, 120), Color3.fromRGB(172, 164, 152) }

	if terrain then
		for _, blob in ipairs(POND_BLOBS) do
			local centre = c + blob[1]
			-- 1) dig the hole, 2) mud floor, 3) fill with water up to WATER_LEVEL
			terrain:FillCylinder(CFrame.new(centre + V(0, -3, 0)), 8, blob[2], M.Air)
			terrain:FillCylinder(CFrame.new(centre + V(0, -6.5, 0)), 1.4, blob[2], M.Mud)
		end
		for _, blob in ipairs(POND_BLOBS) do
			local centre = c + blob[1]
			local bottom, top = -5.8, WATER_LEVEL
			terrain:FillCylinder(CFrame.new(centre + V(0, (bottom + top) / 2, 0)), top - bottom, blob[2], M.Water)
		end
		-- rocky bank: terrain rock all around the edge
		for _, blob in ipairs(POND_BLOBS) do
			for k = 0, 31 do
				local angle = k / 32 * math.pi * 2
				local pos = c + blob[1] + V(math.cos(angle) * (blob[2] + 0.4), -1, math.sin(angle) * (blob[2] + 0.4))
				if not inPond(c, pos, 1.2) then
					terrain:FillBall(pos, 1.4 + (k % 3) * 0.5, M.Rock)
				end
			end
		end
	else
		for _, blob in ipairs(POND_BLOBS) do
			P(pond, "Water", V(0.3, blob[2] * 2, blob[2] * 2), CFrame.new(c + blob[1] + V(0, WATER_LEVEL, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(110, 160, 180), M.Glass, { Transparency = 0.3, CanCollide = false, Shape = Enum.PartType.Cylinder })
		end
	end

	-- big rocks along the bank, half sunk, all different (not where the bridge and dock land)
	local function clear(pos)
		local lx, lz = pos.X - c.X, pos.Z - c.Z
		local onBridge = math.abs(lx) < 5 and math.abs(lz) > 14
		local onDock = lx > 15 and math.abs(lz + 3) < 4
		local onPath = lx > 20 and math.abs(lz) < 5
		return not onBridge and not onDock and not onPath
	end
	for b, blob in ipairs(POND_BLOBS) do
		for k = 0, 13 do
			local angle = k / 14 * math.pi * 2 + b
			local pos = c + blob[1] + V(math.cos(angle) * (blob[2] + 0.6), 0, math.sin(angle) * (blob[2] + 0.6))
			if not inPond(c, pos, 0.6) and clear(pos) then
				local size = 1.8 + ((k * 7) % 5) * 0.45
				P(pond, "BankRock", V(size * 1.3, size * 0.8, size), CFrame.new(pos + V(0, -0.1, 0)) * CFrame.Angles(math.rad((k * 31) % 20 - 10), math.rad(k * 47), math.rad((k * 13) % 16 - 8)), rockColors[k % 3 + 1], M.Rock)
			end
		end
	end

	-- arched bridge across the middle (runs north-south), a smooth ramp you can walk up
	local function point(i)
		return c + V(0, 0.3 + math.cos(i / 5 * math.pi / 2) * 2.4, i * 3.9)
	end
	for i = -5, 4 do
		local a, b = point(i), point(i + 1)
		P(pond, "BridgeDeck", V(6, 0.5, (b - a).Magnitude + 0.3), CFrame.lookAt((a + b) / 2, b), WOOD, M.WoodPlanks)
	end
	for _, dx in ipairs({ -3, 3 }) do
		for i = -5, 5 do
			local p = point(i)
			if math.abs(i) ~= 1 then
				P(pond, "BridgePost", V(0.4, 2.6, 0.4), p + V(dx, 1.2, 0), DARK_WOOD, M.Wood)
			end
			-- posts reach down into the water too
			P(pond, "BridgeLeg", V(0.5, 4, 0.5), p + V(dx, -2, 0), DARK_WOOD, M.Wood)
		end
		for i = -5, 4 do
			local a, b = point(i) + V(dx, 2.5, 0), point(i + 1) + V(dx, 2.5, 0)
			P(pond, "BridgeRail", V(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), WOOD, M.Wood)
		end
	end
	-- the little roof over the top of the bridge
	local topY = point(0).Y
	for _, dx in ipairs({ -3, 3 }) do
		for _, z in ipairs({ -3.9, 3.9 }) do
			P(pond, "CanopyPost", V(0.45, 6.2, 0.45), V(c.X + dx, topY + 3, c.Z + z), DARK_WOOD, M.Wood)
		end
	end
	P(pond, "CanopyL", V(4.4, 0.35, 10.4), CFrame.new(c + V(-1.9, topY + 6.8, 0)) * CFrame.Angles(0, 0, math.rad(24)), ROOF, M.Slate)
	P(pond, "CanopyR", V(4.4, 0.35, 10.4), CFrame.new(c + V(1.9, topY + 6.8, 0)) * CFrame.Angles(0, 0, math.rad(-24)), ROOF, M.Slate)
	P(pond, "CanopyRidge", V(0.6, 0.5, 10.8), c + V(0, topY + 7.7, 0), RIDGE, M.Slate)
	Build.paperLantern(pond, V(c.X, topY + 5.2, c.Z - 3.9), LANTERNS[2])
	Build.paperLantern(pond, V(c.X, topY + 5.2, c.Z + 3.9), LANTERNS[1])

	-- lily pads, lotus flowers, reeds
	for k = 1, 22 do
		local pos = c + V(((k * 53) % 44) - 22, WATER_LEVEL + 0.02, ((k * 29) % 30) - 15)
		if inPond(c, pos, 2) and math.abs(pos.X - c.X) > 4.5 then
			Build.cylinder(pond, "LilyPad", 0.08, 2 + (k % 3) * 0.5, pos, Color3.fromRGB(120, 168, 104), M.SmoothPlastic, { CanCollide = false })
			if k % 3 == 0 then
				Build.ball(pond, "Lotus", 0.8, pos + V(0, 0.35, 0), Color3.fromRGB(250, 200, 214), M.SmoothPlastic, { CanCollide = false })
			end
		end
	end
	for b, blob in ipairs(POND_BLOBS) do
		for k = 0, 3 do
			local angle = k * 1.7 + b
			local pos = c + blob[1] + V(math.cos(angle) * (blob[2] - 1.2), WATER_LEVEL - 0.6, math.sin(angle) * (blob[2] - 1.2))
			if clear(pos) and math.abs(pos.X - c.X) > 4.5 then
				for r = 0, 4 do
					box(pond, "Reed", V(0.14, 3 + (r % 3) * 0.6, 0.14), CFrame.new(pos + V((r % 3) * 0.3 - 0.3, 1.5, math.floor(r / 3) * 0.3)) * CFrame.Angles(math.rad((r - 2) * 5), 0, math.rad((r % 2) * 6 - 3)), Color3.fromRGB(118, 150, 88), M.Grass)
				end
			end
		end
	end

	-- the dock where Hina feeds the koi (sticks out over the water from the east bank)
	local dockCenter = c + V(19.5, 0.7, -3)
	local dock = P(pond, "Dock", V(9, 0.5, 4.4), dockCenter, DECK, M.WoodPlanks)
	for _, dx in ipairs({ -4, 0, 4 }) do
		for _, dz in ipairs({ -1.9, 1.9 }) do
			P(pond, "DockPost", V(0.5, 5, 0.5), dockCenter + V(dx, -2.2, dz), DARK_WOOD, M.Wood)
		end
	end
	refs.koiPrompt = Build.prompt(dock, "Feed the koi", "Koi Pond", 0.5, 10)
	refs.feederSpot = { ground = dockCenter + V(-2.5, 0.25, -0.6), facing = dockCenter + V(-10, 0.25, -0.6) }
	refs.dockSpot = c + V(13, WATER_LEVEL - 0.7, -3)

	-- koi fish (they swim just under the surface)
	refs.koi = {}
	local colors = { Color3.fromRGB(250, 140, 70), CREAM, Color3.fromRGB(250, 170, 90), Color3.fromRGB(230, 100, 80), Color3.fromRGB(255, 236, 220), Color3.fromRGB(245, 130, 60), Color3.fromRGB(250, 200, 130) }
	for i, color in ipairs(colors) do
		local fish = P(pond, "Koi", V(0.7, 0.35, 2), c + V(0, WATER_LEVEL - 0.7, 0), color, M.SmoothPlastic, { CanCollide = false, CanQuery = false, CanTouch = false })
		table.insert(refs.koi, { part = fish, radius = 4 + i * 1.1, speed = 0.22 + (i % 3) * 0.07, phase = i * 1.1 })
	end
	refs.pondCenter = c + V(0, WATER_LEVEL - 0.7, -1)

	-- a bench on the bank to sit and watch
	local benchCF = CFrame.lookAt(c + V(31, 0, 14), c + V(10, 0, 0))
	P(pond, "BenchSeat", V(5, 0.4, 1.8), benchCF * CF(0, 1.7, 0), WOOD, M.Wood)
	P(pond, "BenchLegs", V(4.4, 1.5, 1.4), benchCF * CF(0, 0.75, 0), DARK_WOOD, M.Wood)
	sitSpot(pond, benchCF * CF(-1.2, 2, 0), V(2, 0.2, 1.6), "Bench")
	sitSpot(pond, benchCF * CF(1.2, 2, 0), V(2, 0.2, 1.6), "Bench")

	Build.stoneLantern(pond, c + V(-14, 0, 19))
	Build.stoneLantern(pond, c + V(29, 0, -16))
	Build.fireflies(pond, V(60, 8, 44), c + V(0, 4, 0), 10)
end

---------------------------------------------------------------------
-- The people
---------------------------------------------------------------------

local function spawnPeople(lobby, refs, StoryData, Config)
	local people = {}
	local looks = Config.NPC_LOOKS or {}
	local function add(id, spec)
		spec.id = id
		spec.name = StoryData.LobbyPeople[id] and StoryData.LobbyPeople[id].name or id
		spec.catalog = looks[id]
		local ok, person = pcall(People.spawn, lobby, spec)
		if ok and person then
			people[id] = person
			return person
		end
		warn("[MochiMoon] Couldn't add " .. id .. ":", person)
		return nil
	end

	-- Fumiko: cream blouse, soft pink apron, low bun with a flower pin. Her smile stays a little too long.
	add("fumiko", {
		ground = refs.shopkeeperSpot.ground, facing = refs.shopkeeperSpot.facing,
		look = { skin = Color3.fromRGB(240, 208, 184), top = Color3.fromRGB(252, 242, 226), bottom = Color3.fromRGB(120, 96, 104), shoes = Color3.fromRGB(90, 66, 60), apron = Color3.fromRGB(240, 186, 200) },
		hair = { "lowBun", Color3.fromRGB(70, 50, 46), Color3.fromRGB(246, 176, 196) },
		face = "gentle", pieces = { "apron" }, prop = "cloth", action = "wipe",
	})
	-- Pip: small, oversized mustard sweater, shorts, messy hair, a paper lantern charm on his belt
	add("pip", {
		ground = refs.pipSpot.ground, facing = refs.pipSpot.facing, small = true,
		look = { skin = Color3.fromRGB(214, 164, 132), top = Color3.fromRGB(214, 172, 80), bottom = Color3.fromRGB(110, 96, 82), legs = "shorts", socks = CREAM, shoes = Color3.fromRGB(150, 100, 80), sole = CREAM },
		hair = { "messy", Color3.fromRGB(60, 42, 36) },
		face = "bright", pieces = { "sweater", "lanternCharm", "sneakers" }, prop = "jar", action = "jar",
	})
	-- Mr. Sato: older, calm. Plain dark jacket, simple trousers, grey hair, kind tired eyes
	add("sato", {
		ground = refs.keeperSpot.ground, facing = refs.keeperSpot.facing,
		look = { skin = Color3.fromRGB(226, 188, 156), top = Color3.fromRGB(66, 62, 70), inner = Color3.fromRGB(236, 230, 220), bottom = Color3.fromRGB(84, 78, 80), shoes = Color3.fromRGB(50, 42, 40) },
		hair = { "short", Color3.fromRGB(170, 168, 166) },
		face = "tired", pieces = { "jacket" }, prop = "broom", action = "sweep",
	})
	-- Grandma Ume: muted plum cardigan, long skirt, white bun, a little bell charm. Hums while she works.
	add("ume", {
		ground = refs.bellSpot.ground, facing = refs.bellSpot.facing,
		look = { skin = Color3.fromRGB(236, 204, 180), top = PLUM, inner = Color3.fromRGB(246, 236, 226), skirt = Color3.fromRGB(150, 130, 120), shoes = Color3.fromRGB(80, 60, 58) },
		hair = { "topBun", Color3.fromRGB(244, 242, 238) },
		face = "cozy", pieces = { "cardigan", "longSkirt" }, prop = "duster", action = "ring",
	})
	-- Hina: relaxed teen. Light blue hoodie, rolled jeans, loose ponytail, fishing cap pushed back
	add("hina", {
		ground = refs.feederSpot.ground, facing = refs.feederSpot.facing,
		look = { skin = Color3.fromRGB(244, 214, 194), top = Color3.fromRGB(176, 204, 228), bottom = Color3.fromRGB(96, 118, 150), shoes = CREAM, sole = Color3.fromRGB(200, 190, 180), cap = Color3.fromRGB(226, 214, 186) },
		hair = { "ponytail", Color3.fromRGB(88, 60, 48) },
		face = "relaxed", pieces = { "hoodie", "rolledJeans", "fishingCap", "sneakers" }, prop = "foodBag", action = "feed",
	})
	-- Daichi: friendly gamer. Faded tee (no words), cargo shorts, headband, sneakers, leaning on the arcade
	add("daichi", {
		ground = refs.arcadeSpot.ground, facing = refs.arcadeSpot.facing,
		look = { skin = Color3.fromRGB(206, 160, 128), top = Color3.fromRGB(150, 160, 170), print = CREAM, print2 = SAGE, sleeves = "short", bottom = Color3.fromRGB(150, 140, 110), legs = "shorts", socks = CREAM, shoes = Color3.fromRGB(240, 236, 230), sole = DUSTY_ROSE, headband = DUSTY_ROSE },
		hair = { "short", Color3.fromRGB(40, 32, 30) },
		face = "grin", pieces = { "graphicTee", "cargoShorts", "headband", "sneakers" }, action = "lean",
	})
	-- Kenji: the delivery guy, walking up and down the street
	local kenji = add("kenji", {
		ground = V(2.5, 0, 110), facing = V(2.5, 0, 0), walker = true,
		look = { skin = Color3.fromRGB(230, 190, 160), top = Color3.fromRGB(196, 150, 112), bottom = Color3.fromRGB(80, 76, 84), shoes = Color3.fromRGB(60, 50, 48), cap = DARK_WOOD },
		hair = { "short", Color3.fromRGB(50, 38, 34) },
		face = "plain", pieces = { "deliveryCap" }, carry = true, action = "carry",
	})
	if kenji then
		People.wander(kenji, { V(2.5, 0, 34), V(-2.5, 0, 24), V(-2.5, 0, 76), V(2.5, 0, 116) }, 3)
	end
	refs.people = people
end

---------------------------------------------------------------------
-- The whole lobby
---------------------------------------------------------------------

function Lobby.build(StoryData, Config)
	local old = workspace:FindFirstChild("SakuraLobby")
	if old then
		old:Destroy()
	end
	local lobby = Build.make("Model", { Name = "SakuraLobby" }, workspace)
	local refs = { snacks = {}, petals = {} }

	local terrain = buildTerrain()
	if not terrain then
		P(lobby, "Ground", V(440, 2, 440), V(0, -1, 0), Color3.fromRGB(110, 160, 90), M.Grass)
	end
	local paths = Build.make("Model", { Name = "Paths" }, lobby)

	-----------------------------------------------------------------
	-- Spawn plaza
	-----------------------------------------------------------------
	Build.cylinder(lobby, "SpawnCircle", 0.6, 30, SPAWN + V(0, -0.3, 0), STONE, M.Slate)
	Build.cylinder(lobby, "SpawnInner", 0.62, 22, SPAWN + V(0, -0.3, 0), Color3.fromRGB(234, 222, 210), M.Marble)
	Build.cylinder(lobby, "SpawnPattern", 0.64, 8, SPAWN + V(0, -0.3, 0), Color3.fromRGB(236, 200, 208), M.Marble)
	Build.make("SpawnLocation", {
		Name = "LobbySpawn", Size = V(10, 1, 10), Position = SPAWN + V(0, -0.2, 0), Anchored = true,
		Neutral = true, Transparency = 1, CanCollide = false, Duration = 0,
	}, lobby)
	for _, degrees in ipairs({ 45, 90, 135, 225, 315 }) do -- not on the paths (0, 180, 270)
		local angle = math.rad(degrees)
		Build.stoneLantern(lobby, SPAWN + V(math.cos(angle) * 17, 0, math.sin(angle) * 17))
	end
	-- flower planters around the plaza (gaps left for the paths)
	for k = 0, 7 do
		local angle = k / 8 * math.pi * 2 + math.pi / 8
		local pos = SPAWN + V(math.cos(angle) * 21, 0, math.sin(angle) * 21)
		P(lobby, "Planter", V(3, 1.2, 1.6), CFrame.lookAt(pos + V(0, 0.6, 0), SPAWN + V(0, 0.6, 0)), WOOD, M.WoodPlanks)
		for f = 0, 3 do
			Build.ball(lobby, "Flower", 0.6, pos + V(math.cos(angle + f) * 0.6, 1.5, math.sin(angle + f) * 0.4), LANTERNS[(k + f) % 4 + 1], M.SmoothPlastic, { CanCollide = false })
		end
	end

	-- Leaderboards (left) and Pip's Lantern Fund stall (right), each on a short path
	refs.leaderboard = buildLeaderboard(lobby, SPAWN + V(-36, 0, 2), SPAWN)
	pathLine(paths, SPAWN + V(-15, 0, 0.5), SPAWN + V(-32, 0, 1.5), 4)
	local fundCF = CFrame.lookAt(SPAWN + V(36, 0, 0), SPAWN + V(37, 0, 0))
	buildStall(lobby, fundCF, { sign = "Lantern Fund", model = "LanternFund", width = 10, items = function(shop, top)
		COUNTER_ITEMS.fund(shop, top, refs)
	end, shelfItems = function(shop, shelves, w)
		fillShelves(shop, shelves, w, { "jar", "box", "bowl" }, LANTERNS)
	end })
	refs.pipSpot = { ground = at(fundCF, 3.2, 0, 5.4), facing = at(fundCF, 1, 0, 12) }
	pathLine(paths, SPAWN + V(15, 0, 0), SPAWN + V(31, 0, 0), 4)

	-- Notice board (read the posters) and the welcome sign, either side of the street
	local boardPos = SPAWN + V(-12, 0, -20)
	P(lobby, "BoardPostL", V(0.5, 8, 0.5), boardPos + V(0, 4, -5), DARK_WOOD, M.Wood)
	P(lobby, "BoardPostR", V(0.5, 8, 0.5), boardPos + V(0, 4, 5), DARK_WOOD, M.Wood)
	P(lobby, "BoardRoof", V(2.4, 0.4, 11.4), boardPos + V(0, 8.2, 0), ROOF, M.Slate)
	local board = P(lobby, "NoticeBoard", V(0.4, 5, 10), boardPos + V(0, 4.8, 0), Color3.fromRGB(196, 160, 120), M.Cardboard)
	refs.noticePrompt = Build.prompt(board, "Read", "Notice Board")
	for i, notice in ipairs(StoryData.Notices) do
		local paper = P(lobby, "Poster", V(0.1, 3.4, 2.8), boardPos + V(0.25, 4.8, -3.3 + (i - 1) * 3.3), Color3.fromRGB(252, 248, 238))
		paper.CFrame = paper.CFrame * CFrame.Angles(math.rad(({ -3, 2, -1 })[i] or 0), 0, 0)
		local missing = notice.title == "MISSING"
		local gui = Build.make("SurfaceGui", { Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60 }, paper)
		Build.make("TextLabel", { Size = UDim2.fromScale(0.9, 0.2), Position = UDim2.fromScale(0.05, 0.04), BackgroundTransparency = 1, Text = notice.title, TextScaled = true, FontFace = Build.SOFT, TextColor3 = missing and Color3.fromRGB(150, 40, 60) or DUSTY_ROSE }, gui)
		Build.make("TextLabel", { Size = UDim2.fromScale(0.9, missing and 0.34 or 0.66), Position = UDim2.fromScale(0.05, missing and 0.62 or 0.28), BackgroundTransparency = 1, Text = notice.body, TextScaled = true, FontFace = Build.HAND, TextColor3 = Color3.fromRGB(70, 60, 60) }, gui)
		if missing then
			local photo = P(lobby, "MissingPhoto", V(0.05, 1.1, 1.1), paper.CFrame * CF(0.06, 0.25, 0), Color3.fromRGB(150, 150, 150), M.SmoothPlastic, { CanCollide = false })
			Build.artSurface(photo, Enum.NormalId.Right, Config.ART.miloPoster, "Milo poster photo")
		end
		Build.ball(lobby, "Pin", 0.3, paper.Position + V(0.15, 1.5, 0), LANTERNS[i] or ROSE, M.SmoothPlastic, { CanCollide = false })
	end
	local welcome = P(lobby, "WelcomeSign", V(0.5, 3.4, 12), SPAWN + V(12, 5, -20), SIGN_WOOD, M.Wood)
	Build.sign(welcome, "Sakura Street\nlantern festival", Enum.NormalId.Left, { color = SIGN_TEXT, font = Build.SOFT })
	for _, dz in ipairs({ -25.4, -14.6 }) do
		P(lobby, "SignPost", V(0.6, 7, 0.6), SPAWN + V(12, 3.5, dz), DARK_WOOD, M.Wood)
	end
	Build.torii(lobby, SPAWN + V(0, 0, -26), 14, 15, "Sakura Street")

	-----------------------------------------------------------------
	-- Main street + the paths to every area
	-----------------------------------------------------------------
	-- cobbles on the big paths, stepping stones on the small ones
	pathLine(paths, SPAWN + V(0, 0, -15), CROSS + V(0, 0, 12), 8) -- spawn -> market street -> crossroads
	pathLine(paths, CROSS + V(0, 0, -12), V(0, 0, LAWN_Z), 7) -- crossroads -> waiting rooms
	pathLine(paths, CROSS + V(-12, 0, 0), POND + V(28, 0, 0), 6) -- crossroads -> pond
	pathLine(paths, CROSS + V(12, 0, 0), SHRINE + V(-32, 0, 0), 6) -- crossroads -> shrine
	pathLine(paths, V(BREAK_ROOM.X, 0, CROSS.Z + 3), V(BREAK_ROOM.X, 0, BREAK_ROOM.Z - 14), 4) -- -> Break Room
	pathLine(paths, V(HUT_XS[1] - 6, 0, LAWN_Z), V(HUT_XS[4] + 6, 0, LAWN_Z), 6) -- the lawn in front of the waiting rooms
	for _, x in ipairs(HUT_XS) do
		pathLine(paths, V(x, 0, LAWN_Z), V(x, 0, HUT_Z + 10), 4)
	end
	-- round the pond to both ends of the bridge
	local pc = POND
	pathLine(paths, pc + V(28, 0, 0), pc + V(19, 0, 23), 4)
	pathLine(paths, pc + V(19, 0, 23), pc + V(0, 0, 23), 4)
	pathLine(paths, pc + V(28, 0, 0), pc + V(20, 0, -23), 4)
	pathLine(paths, pc + V(20, 0, -23), pc + V(0, 0, -23), 4)

	-- signs only for the far places, where the paths leave the crossroads
	-- (the Break Room is right there, so it needs no sign)
	postSign(lobby, CROSS + V(-16, 0, -8), CROSS + V(-28, 0, 0), "Koi Pond")
	postSign(lobby, CROSS + V(16, 0, -8), CROSS + V(28, 0, 0), "Shrine")
	postSign(lobby, CROSS + V(7, 0, -16), CROSS + V(7, 0, 0), "Waiting Rooms")

	-- the crossroads: a round paved plaza with the big tree in the middle
	Build.cylinder(lobby, "CrossroadsPlaza", 0.5, 26, CROSS + V(0, -0.2, 0), STONE, M.Slate)
	Build.cylinder(lobby, "TreeBed", 1, 8, CROSS + V(0, -0.2, 0), WOOD, M.WoodPlanks)
	Build.sakuraTree(lobby, CROSS + V(0, 0.8, 0), 1.9, 7)
	-- only the two lanterns on the market side: the other two stood inside
	-- the Koi Pond and Shrine signposts and looked like floating lights
	for k = 0, 1 do
		local angle = k / 4 * math.pi * 2 + math.pi / 4
		Build.stoneLantern(lobby, CROSS + V(math.cos(angle) * 15, 0.3, math.sin(angle) * 15))
	end

	-----------------------------------------------------------------
	-- Market street: all stalls share the Sakura Goods look
	-----------------------------------------------------------------
	local function stallCF(side, z)
		local pos = V(STALL_X * side, 0, z)
		return CFrame.lookAt(pos, pos + V(side, 0, 0)) -- front faces the street
	end
	local goodsCF = stallCF(-1, STALL_ZS[1])
	local _, goodsCounter = buildStall(lobby, goodsCF, { sign = "Sakura Goods", model = "SakuraGoods", items = COUNTER_ITEMS.goods, shelfItems = function(shop, shelves, w)
		fillShelves(shop, shelves, w, { "jar", "plush", "box", "plush" }, { ROSE, CREAM, PEACH, SAGE, PLUM })
	end })
	refs.shopPrompt = Build.prompt(goodsCounter, "Browse", "Sakura Goods", 0, 10)
	refs.shopkeeperSpot = { ground = at(goodsCF, 0, 0.5, -1.2), facing = at(goodsCF, 0, 0.5, 6) }

	local _, premiumCounter = buildStall(lobby, stallCF(1, STALL_ZS[1]), { sign = "Premium", cloth = PLUM, items = COUNTER_ITEMS.premium, shelfItems = function(shop, shelves, w)
		fillShelves(shop, shelves, w, { "box", "jar" }, { PLUM, ROSE, CREAM, GOLD })
	end })
	refs.premiumPrompt = Build.prompt(premiumCounter, "Browse", "Premium Passes", 0, 10)
	Build.light(premiumCounter, 0.6, 10, Color3.fromRGB(255, 210, 225))

	for _, snack in ipairs({
		{ -1, STALL_ZS[2], "Taiyaki", "taiyaki", { "bowl", "box" } },
		{ 1, STALL_ZS[2], "Dango", "dango", { "bowl", "jar" } },
		{ -1, STALL_ZS[3], "Ramune", "ramune", { "bottle", "box" } },
		{ 1, STALL_ZS[3], "Shaved Ice", "ice", { "bowl", "bottle" } },
	}) do
		local _, counter = buildStall(lobby, stallCF(snack[1], snack[2]), { sign = snack[3], items = COUNTER_ITEMS[snack[4]], shelfItems = function(shop, shelves, w)
			fillShelves(shop, shelves, w, snack[5], { ROSE, CREAM, PEACH, SAGE })
		end })
		table.insert(refs.snacks, { prompt = Build.prompt(counter, "Take one", snack[3], 0, 10), item = snack[3] })
	end

	-- lantern strings across the street, plain cloth banners in the gaps between stalls
	for _, z in ipairs({ STALL_ZS[1] + 14, STALL_ZS[1] - 15, STALL_ZS[2] - 15, STALL_ZS[3] - 15 }) do
		for _, x in ipairs({ -10, 10 }) do
			P(lobby, "StringPost", V(0.5, 13, 0.5), V(x, 6.5, z), DARK_WOOD, M.Wood)
		end
		Build.lanternString(lobby, V(-10, 13, z), V(10, 13, z), 7, LANTERNS)
	end
	for i, z in ipairs({ STALL_ZS[1] - 15, STALL_ZS[2] - 15, STALL_ZS[3] - 15 }) do
		Build.nobori(lobby, V(-8, 0, z - 3), (i % 2 == 0) and ROSE or CREAM, { trim = WOOD, height = 11 })
		Build.nobori(lobby, V(7, 0, z - 4), (i % 2 == 0) and CREAM or ROSE, { trim = DUSTY_ROSE, height = 10.5 })
	end
	for _, x in ipairs({ -46, 46 }) do -- a few along the side paths too
		Build.nobori(lobby, V(x, 0, CROSS.Z - 6), ROSE, { trim = WOOD, height = 10 })
	end

	-----------------------------------------------------------------
	-- The areas
	-----------------------------------------------------------------
	buildShrine(lobby, CFrame.lookAt(SHRINE, SHRINE + V(1, 0, 0)), refs) -- front faces west, toward the street
	buildPond(lobby, POND, refs, terrain)
	buildBreakRoom(lobby, CFrame.lookAt(BREAK_ROOM, BREAK_ROOM + V(0, 0, 1)), refs, Config) -- front faces the path (north)

	refs.huts = {}
	for i, hut in ipairs(HUTS) do
		table.insert(refs.huts, buildHut(lobby, V(HUT_XS[i], 0, HUT_Z), hut[1], hut[2], i, Config))
	end
	Build.paperLantern(lobby, V(0, 7, LAWN_Z), LANTERNS[1])
	for _, x in ipairs({ -52, 0, 52 }) do
		Build.stoneLantern(lobby, V(x, 0, LAWN_Z - 7))
	end

	-- Trees: around the edges and between areas, never on a path
	local treeSpots = {
		-- around the spawn
		V(-44, 0, 128), V(44, 0, 130), V(-60, 0, 170), V(58, 0, 174), V(-80, 0, 146), V(82, 0, 140),
		-- behind the market stalls
		V(-44, 0, 92), V(44, 0, 108), V(-46, 0, 62), V(36, 0, 74), V(-40, 0, 34),
		-- around the pond and the west path
		V(-56, 0, 34), V(-92, 0, 42), V(-186, 0, 50), V(-190, 0, -34), V(-86, 0, -26),
		-- the east side, Break Room and shrine
		V(104, 0, 66), V(104, 0, -22), V(194, 0, 52), V(194, 0, -30), V(42, 0, -24),
		-- behind the waiting rooms
		V(-110, 0, -140), V(-52, 0, -150), V(0, 0, -152), V(52, 0, -150), V(110, 0, -140),
		-- far corners
		V(-130, 0, 100), V(130, 0, 96), V(-170, 0, 150), V(170, 0, 150),
	}
	for i, pos in ipairs(treeSpots) do
		Build.sakuraTree(lobby, pos, 1 + (i % 4) * 0.15, i * 17)
	end
	Build.fireflies(lobby, V(260, 12, 240), V(0, 6, 20), 18)

	-- Glowing petals to collect (scattered on the grass, not inside buildings or water)
	local keepOut = {
		{ -30, 30, 28, 128 }, -- market street + stalls
		{ -48, -24, 140, 162 }, { 26, 48, 138, 160 }, -- leaderboard, lantern fund
		{ 50, 90, 30, 62 }, -- Break Room
		{ 112, 192, -26, 46 }, -- shrine
		{ -92, 92, -132, -106 }, -- waiting rooms
	}
	local function blocked(pos)
		if inPond(POND, pos, -4) then
			return true
		end
		for _, r in ipairs(keepOut) do
			if pos.X > r[1] and pos.X < r[2] and pos.Z > r[3] and pos.Z < r[4] then
				return true
			end
		end
		return (pos - CROSS).Magnitude < 15
	end
	local petalFolder = Build.make("Folder", { Name = "Petals" }, lobby)
	local rng = Random.new(2024)
	local count, tries = 0, 0
	while count < 34 and tries < 2000 do
		tries += 1
		local pos = V(rng:NextNumber(-180, 180), 1.6, rng:NextNumber(-140, 175))
		if not blocked(pos) then
			count += 1
			local petal = P(petalFolder, "Petal", V(1, 0.2, 1.4), CFrame.new(pos) * CFrame.Angles(math.rad(20), rng:NextNumber(0, 6), 0), Color3.fromRGB(255, 170, 200), M.Neon, { CanCollide = false, CastShadow = false })
			Build.make("ParticleEmitter", { Color = ColorSequence.new(Color3.fromRGB(255, 222, 234)), LightEmission = 1, Size = NumberSequence.new(0.18), Lifetime = NumberRange.new(1, 1.6), Rate = 3, Speed = NumberRange.new(0.6, 1), SpreadAngle = Vector2.new(180, 180) }, petal)
			table.insert(refs.petals, petal)
		end
	end

	Build.boundary(lobby, V(420, 60, 1), V(0, 30, 200))
	Build.boundary(lobby, V(420, 60, 1), V(0, 30, -170))
	Build.boundary(lobby, V(1, 60, 370), V(-205, 30, 15))
	Build.boundary(lobby, V(1, 60, 370), V(205, 30, 15))

	spawnPeople(lobby, refs, StoryData, Config)

	lobby:SetAttribute("CameraFocus", V(0, 10, 80))
	lobby:SetAttribute("SpawnPoint", SPAWN + V(0, 3, 0)) -- the title screen films around this spot
	refs.model = lobby
	refs.spawn = CFrame.lookAt(SPAWN + V(0, 3, 0), SPAWN + V(0, 3, -30))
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
					target = refs.pondCenter + Vector3.new(math.cos(angle) * fish.radius, 0, math.sin(angle) * fish.radius * 0.6)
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
