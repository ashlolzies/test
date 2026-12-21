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
local SIGN_WOOD = Color3.fromRGB(232, 210, 178) -- painted light wood, so the brown letters read
local SIGN_TEXT = Color3.fromRGB(88, 58, 44)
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
-- (everything is about 25% closer to the crossroads than before; the shrine did not move)
local SPAWN = V(0, 0, 115)
local CROSS = V(0, 0, 10)
local POND = V(-105, 0, 10)
local SHRINE = V(150, 0, 10) -- DO NOT MOVE: the shrine stays exactly where it is
local BREAK_ROOM = V(52, 0, 37)
local FORTUNE = V(96, 0, 27) -- the fortune teller's tent, beside the shrine path
local HUT_Z = -88
local HUT_XS = { -58, -19.5, 19.5, 58 }
local LAWN_Z = -65 -- the path in front of the waiting rooms
local STALL_ZS = { 80, 58, 36 } -- market rows, south to north
local EDGE = { west = -160, east = 196, north = -108, south = 148 } -- the hedge around the map
local buildEdge, decorateLobby -- (defined further down)
local STALL_X = 18

-- Runs one piece of the lobby. If it breaks, it prints a clear FAILED line and
-- the rest of the lobby (and the whole game) keeps going.
local function safe(name, fn, ...)
	local results = table.pack(pcall(fn, ...))
	if not results[1] then
		warn("[MochiMoon] FAILED: lobby part '" .. name .. "': " .. tostring(results[2]))
		return nil
	end
	return table.unpack(results, 2, results.n)
end

-- Under buildings: swap the grass for plain ground, so grass blades never poke
-- through a wooden floor. (The ground colour is set to warm grey in buildTerrain.)
local TERRAIN_REF
local function clearGrass(cf, size)
	if TERRAIN_REF then
		pcall(function()
			TERRAIN_REF:FillBlock(cf * CFrame.new(0, -2, 0), Vector3.new(size.X, 4, size.Z), Enum.Material.Pavement)
		end)
	end
end

-- small parts you can't bump into
local function box(parent, name, size, where, color, material)
	return P(parent, name, size, where, color, material or M.SmoothPlastic, { CanCollide = false })
end

-- Is this space free of other things? (GetPartBoundsInBox.) The ground and
-- walkable surfaces don't count; anything else in the box does.
local surfaceAt -- (defined with the paths, below)
local WALKABLE = { Cobble = true, PathBed = true, BorderStone = true, PlazaBed = true, SpawnCircle = true, SpawnInner = true, SpawnPattern = true, LobbySpawn = true, Ground = true }
local function spaceFree(center, size, ignore)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore or {}
	local ok, parts = pcall(function()
		return workspace:GetPartBoundsInBox(CFrame.new(center), size, params)
	end)
	if not ok or not parts then
		return true
	end
	for _, part in ipairs(parts) do
		if not part:IsA("Terrain") and not WALKABLE[part.Name] and part.Transparency < 1 then
			return false, part
		end
	end
	return true
end

-- Places one prop only where its footprint is free. If something is already
-- there it tries spots nearby; if none is free it skips the prop. Every move
-- and skip prints a line. build(pos) makes the prop at pos (on the ground).
-- footprint = V(width, height, depth) of the prop, measured from its base.
local function placeProp(label, pos, footprint, build, ...)
	local tries = { V(0, 0, 0), V(2, 0, 0), V(-2, 0, 0), V(0, 0, 2), V(0, 0, -2), V(3, 0, 3), V(-3, 0, 3), V(3, 0, -3), V(-3, 0, -3), V(4, 0, 0), V(-4, 0, 0), V(0, 0, 4), V(0, 0, -4) }
	local firstHit
	local _, kind = surfaceAt(pos.X, pos.Z)
	for _, off in ipairs(tries) do
		local spot = pos + off
		local _, kindHere = surfaceAt(spot.X, spot.Z)
		-- (a prop meant for the grass never slides onto a path, and the other way round)
		local sameGround = kindHere == kind
		-- the box starts a little above the ground, so the floor itself never counts
		local free, hit = spaceFree(spot + V(0, 0.4 + footprint.Y / 2, 0), V(footprint.X, footprint.Y, footprint.Z))
		if free and not sameGround then
			free = false
		end
		if free then
			if off.Magnitude > 0 then
				print(string.format("[MochiMoon] Overlap: %s at (%.0f, %.0f) hit %s, moved %.0f studs to a clear spot", label, pos.X, pos.Z, firstHit and firstHit:GetFullName() or "?", off.Magnitude))
			end
			return safe(label, build, spot, ...)
		end
		firstHit = firstHit or hit
	end
	print(string.format("[MochiMoon] Overlap: %s at (%.0f, %.0f) hit %s and no clear spot nearby: skipped", label, pos.X, pos.Z, firstHit and firstHit:GetFullName() or "?"))
	return nil
end

-- a point in a building's own space (x right, y up, +z toward the front)
local function at(cf, x, y, z)
	return (cf * CF(x, y, z)).Position
end

---------------------------------------------------------------------
-- Paths: a soft sandy bed with flat stones on top
---------------------------------------------------------------------

local TERRAIN -- set in Lobby.build
-- Light warm grey cobble. SmoothPlastic keeps the colour true (Slate and the
-- terrain "Ground" made the paths look black and dirty).
-- (very light, only slightly warm: the pink dusk light and orange lanterns
-- made the old greys read as red-brown at night)
local PATH_COBBLE = Color3.fromRGB(236, 233, 228)
local PATH_COBBLE2 = Color3.fromRGB(224, 221, 216)
local PATH_MORTAR = Color3.fromRGB(204, 200, 194)
local PATH_BORDER = Color3.fromRGB(214, 210, 204)
local PATH_MAT = Enum.Material.SmoothPlastic
local PATH_LIFT = 0.25 -- the cobbles' tops sit this far above the grass
local PATH_SEGMENTS = {} -- every path built so far (for the known-height lookup below)

-- the top of the ground (terrain) under a spot, ignoring the lobby's own parts
local function groundTop(parent, pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { parent }
	local hit = workspace:Raycast(V(pos.X, 60, pos.Z), V(0, -120, 0), params)
	return hit and hit.Position.Y or 0
end

-- A cobbled path: warm grey cobbles, a darker mortar bed, border stones on both edges.
-- The grass under it is swapped for bare ground, so grass blades never cover the stones.
-- label: printed with the measured heights. keepWidth: for the narrow paths round the pond.
local function pathLineRaw(parent, from, to, width, label, keepWidth)
	local dir = V(to.X - from.X, 0, to.Z - from.Z)
	local length = dir.Magnitude
	if length < 0.5 then
		return
	end
	width = keepWidth and width or math.clamp(width, 6, 8)
	local forward = dir.Unit
	local side = V(-forward.Z, 0, forward.X)
	local mid = (from + to) / 2
	local base = groundTop(parent.Parent or parent, mid)
	local along = CFrame.lookAt(V(mid.X, 0, mid.Z), V(to.X, 0, to.Z))
	if TERRAIN and not keepWidth then
		pcall(function()
			TERRAIN:FillBlock(along * CF(0, base - 2, 0), V(width, 4, length), M.Pavement)
		end)
	end
	local top = base + PATH_LIFT
	table.insert(PATH_SEGMENTS, { from = V(from.X, 0, from.Z), forward = forward, side = side, length = length, half = width / 2 + 0.9, top = top })
	if label then
		print(string.format("[MochiMoon] Path check (%s): ground top %.2f, path top %.2f", label, base, top))
	end
	-- the mortar bed (shows in the gaps between cobbles)
	P(parent, "PathBed", V(width + 0.4, 0.3, length + 0.6), along * CF(0, top - 0.17, 0), PATH_MORTAR, PATH_MAT)
	-- rows of cobbles, every other row shifted half a stone
	local perRow = math.max(2, math.floor(width / 2.2))
	local stoneW = width / perRow
	local rows = math.floor(length / 2)
	for i = 0, rows do
		local center = from + forward * (i * length / math.max(rows, 1))
		local shift = (i % 2 == 0) and 0 or stoneW * 0.5
		for k = 0, perRow - 1 do
			local across = -width / 2 + stoneW * (k + 0.5) + shift
			local w = stoneW - 0.28
			if across + w / 2 > width / 2 then
				w = width / 2 - (across - w / 2)
				across = width / 2 - w / 2
			end
			if w > 0.4 then
				local pos = center + side * across
				local turn = (((i * 7 + k * 13) % 5) - 2) * 2.5
				local tone = ((i * 3 + k * 5) % 3 == 0) and PATH_COBBLE2 or PATH_COBBLE
				P(parent, "Cobble", V(w, 0.4, 1.7), CFrame.lookAt(V(pos.X, top - 0.2, pos.Z), V(pos.X + dir.X, top - 0.2, pos.Z + dir.Z)) * CFrame.Angles(0, math.rad(turn), 0), tone, PATH_MAT)
			end
		end
	end
	-- border stones along both edges
	local steps = math.floor(length / 2.2)
	for i = 0, steps do
		local center = from + forward * (i * length / math.max(steps, 1))
		for _, sgn in ipairs({ -1, 1 }) do
			local pos = center + side * sgn * (width / 2 + 0.45)
			local h = 0.5 + ((i * 11 + (sgn + 1) * 3) % 3) * 0.06
			P(parent, "BorderStone", V(0.9, h, 1.9), CFrame.lookAt(V(pos.X, top + h / 2 - 0.2, pos.Z), V(pos.X + dir.X, top + h / 2 - 0.2, pos.Z + dir.Z)), PATH_BORDER, PATH_MAT)
		end
	end
end

local function pathLine(...)
	safe("path", pathLineRaw, ...)
end

-- KNOWN surface heights in the open lobby (no raycasts, so nothing is fooled by
-- trees or props): grass 0.00, path and plaza cobbles 0.25, spawn plaza 0.32.
-- Buildings pass their own known floor heights instead.
local GRASS_Y = 0
local SPAWN_TOP = 0.32 -- top of the spawn plaza's stone circles
local PLAZA_R = 12 -- the fountain plaza at the crossroads
function surfaceAt(x, z)
	local p = V(x, 0, z)
	if (p - V(SPAWN.X, 0, SPAWN.Z)).Magnitude <= 15 then
		return SPAWN_TOP, "spawn plaza"
	end
	if (p - V(CROSS.X, 0, CROSS.Z)).Magnitude <= PLAZA_R + 0.8 then
		return PATH_LIFT, "plaza cobbles"
	end
	for _, seg in ipairs(PATH_SEGMENTS) do
		local rel = p - seg.from
		local along = rel:Dot(seg.forward)
		if along >= -0.3 and along <= seg.length + 0.3 and math.abs(rel:Dot(seg.side)) <= seg.half then
			return seg.top, "path"
		end
	end
	return GRASS_Y, "grass"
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
	local prompt = Build.prompt(seat, "Sit", label or "Cushion", 0, 7, true) -- (no line-of-sight check: the cushion's own parts would block it)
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

-- A real cushion: thick (0.7 studs), rounded corners, a soft domed top and a
-- button in the middle. Its bottom is measured onto the floor under it, so it
-- never sinks into the floor or floats. The Seat is the cushion's own shape.
-- spot: where it goes (only X and Z are used), toward: what it faces.
local CUSHION_H, CUSHION_W = 0.7, 2.2
local function cushion(parent, spot, toward, where, color)
	local model = Build.make("Model", { Name = "Cushion" }, parent)
	local floor = spot.Y -- the caller gives the known floor height (rug top, deck top)
	local base = CFrame.lookAt(V(spot.X, floor, spot.Z), V(toward.X, floor, toward.Z))
	local mid = base * CF(0, CUSHION_H / 2, 0)
	local w, r = CUSHION_W, 0.35 -- r: how round the corners are
	local seat = sitSpot(model, mid, V(w, CUSHION_H, w), "Cushion", color)
	seat.Transparency = 1 -- the parts below are what you see
	local edge = color:Lerp(Color3.new(0, 0, 0), 0.08)
	box(model, "CushionBody", V(w - 2 * r, CUSHION_H, w), mid, color)
	box(model, "CushionBody", V(w, CUSHION_H, w - 2 * r), mid, color)
	for _, x in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -1, 1 }) do
			Build.cylinder(model, "CushionCorner", CUSHION_H, 2 * r, (base * CF(x * (w / 2 - r), 0, z * (w / 2 - r))).Position, color, M.SmoothPlastic, { CanCollide = false })
		end
	end
	-- the soft dome on top, and a sewn button in the middle
	local dome = box(model, "CushionTop", V(w - 0.2, 0.3, w - 0.2), base * CF(0, CUSHION_H, 0), color)
	Build.make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, dome)
	Build.ball(model, "CushionButton", 0.22, (base * CF(0, CUSHION_H + 0.14, 0)).Position, edge, M.SmoothPlastic, { CanCollide = false })
	box(model, "CushionSeam", V(w + 0.02, 0.06, w - 2 * r), mid, edge)
	print(string.format("[MochiMoon] Seat check (%s): cushion bottom %.2f on floor %.2f, top %.2f (%.1f thick) at (%.0f, %.0f)", where or "cushion", mid.Position.Y - CUSHION_H / 2, floor, floor + CUSHION_H, CUSHION_H, spot.X, spot.Z))
	return seat
end

-- a hanging wooden sign with plain English on it (both sides)
local function hangingSign(parent, cf, width, text)
	local sign = P(parent, "Sign", V(width, 1.6, 0.3), cf, SIGN_WOOD, M.Wood, { CanCollide = false })
	Build.sign(sign, text, Enum.NormalId.Front, { color = SIGN_TEXT, font = Build.SOFT })
	Build.sign(sign, text, Enum.NormalId.Back, { color = SIGN_TEXT, font = Build.SOFT })
	for _, x in ipairs({ -width * 0.4, width * 0.4 }) do
		box(parent, "Cord", V(0.08, 1.4, 0.08), cf * CF(x, 1.5, 0), Color3.fromRGB(60, 40, 35))
	end
	return sign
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
	-- wide enough that the edge of the grass is never visible past the hedge
	terrain:FillBlock(CF(0, -6, 0), V(760, 12, 760), M.Grass)
	-- no grass blades: they grew over bench legs and cushions and made them look sunk
	pcall(function()
		terrain.Decoration = false
	end)
	-- under paths and buildings: light warm grey (never dark dirt)
	pcall(function()
		terrain:SetMaterialColor(M.Pavement, Color3.fromRGB(222, 218, 212))
	end)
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

	clearGrass(cf * CF(0, 0, -1), V(w + 1, 0, 10))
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
	clearGrass(CFrame.new(c), V(19, 0, 17)) -- no grass coming up through the floor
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
		-- the cushion measures the rug under it and rests right on top
		local pos = c + V(math.cos(angle) * 4.4, 0.71, -1 + math.sin(angle) * 3.4)
		cushion(hut, pos, V(c.X, 0, c.Z - 1), "cushion in " .. name, (k % 2 == 0) and accent or CREAM)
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

	clearGrass(cf, V(W + 1, 0, D + 3))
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
		-- the screen sits flat on the front (the old tilt pushed its top edge into the cabinet)
		local screen = P(room, "Screen", V(2.6, 2.2, 0.1), base * CF(0, 4.4, 1.37), Color3.fromRGB(70, 52, 44), M.SmoothPlastic, { CanCollide = false })
		local screenGui = Build.artSurface(screen, Enum.NormalId.Back, Config.ART.arcadeScreen, "Arcade attract screen", { dark = true, top = true, title = "Mochi Catch", sub = "press E to play" })
		local best = Build.make("TextLabel", { Name = "Best", Size = UDim2.fromScale(0.84, 0.17), Position = UDim2.fromScale(0.08, 0.74), BackgroundTransparency = 0.1, BackgroundColor3 = Color3.fromRGB(240, 226, 206), BorderSizePixel = 0, Text = "best: nobody yet", TextScaled = true, FontFace = Build.SOFT, TextColor3 = SIGN_TEXT }, screenGui)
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
		-- the cushion measures the deck under it and rests right on top
		cushion(room, spot.Position, tableCF.Position, "cushion in the Break Room", ({ ROSE, CREAM, SAGE })[k])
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

	-- (the old fortunes box was removed: fortunes are at Madame Lune's tent now)
	-- paper rack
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
				-- a lotus: a ring of pointed petals round a little yellow middle
				for petal = 0, 5 do
					local leaf = P(pond, "LotusPetal", V(0.32, 0.5, 0.1), CFrame.new(pos + V(0, 0.3, 0)) * CFrame.Angles(0, petal * math.pi / 3, 0) * CF(0, 0, -0.2) * CFrame.Angles(math.rad(-30), 0, 0), Color3.fromRGB(250, 206, 218), M.SmoothPlastic, { CanCollide = false })
					leaf.Shape = Enum.PartType.Wedge
				end
				Build.ball(pond, "LotusMiddle", 0.25, pos + V(0, 0.3, 0), Color3.fromRGB(246, 214, 120), M.SmoothPlastic, { CanCollide = false })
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
	-- a wooden food bowl with a little scoop, at the end of the dock
	local bowlSpot = dockCenter + V(-3, 0.25, 1.3)
	Build.cylinder(pond, "FoodBowl", 0.5, 1.4, bowlSpot, Color3.fromRGB(176, 124, 84), M.Wood)
	Build.cylinder(pond, "FoodBowlRim", 0.1, 1.5, bowlSpot + V(0, 0.45, 0), Color3.fromRGB(150, 104, 70), M.Wood)
	Build.cylinder(pond, "FoodPellets", 0.08, 1.15, bowlSpot + V(0, 0.4, 0), Color3.fromRGB(168, 112, 70), M.Pebble)
	local scoopCF = CFrame.new(bowlSpot + V(0.2, 0.62, 0)) * CFrame.Angles(0, math.rad(30), math.rad(-18))
	P(pond, "ScoopHandle", V(1.2, 0.1, 0.12), scoopCF * CF(0.5, 0, 0), Color3.fromRGB(210, 170, 120), M.Wood, { CanCollide = false })
	local cup = P(pond, "ScoopCup", V(0.3, 0.35, 0.35), scoopCF * CF(-0.15, 0, 0), Color3.fromRGB(210, 170, 120), M.Wood, { CanCollide = false })
	cup.Shape = Enum.PartType.Cylinder
	refs.koiPrompt = Build.prompt(cup, "Feed the koi", "Food Bowl", 0, 8)
	refs.feederSpot = { ground = dockCenter + V(-2.5, 0.25, -0.6), facing = dockCenter + V(-10, 0.25, -0.6) }
	refs.dockSpot = c + V(13, WATER_LEVEL - 0.7, -3)

	-- koi fish (they swim just under the surface)
	refs.koi = {}
	local colors = { Color3.fromRGB(250, 140, 70), CREAM, Color3.fromRGB(250, 170, 90), Color3.fromRGB(230, 100, 80), Color3.fromRGB(255, 236, 220), Color3.fromRGB(245, 130, 60), Color3.fromRGB(250, 200, 130) }
	local KOI_SPOT = { Color3.fromRGB(240, 120, 60), CREAM, Color3.fromRGB(250, 250, 246) }
	for i, color in ipairs(colors) do
		-- a real koi shape: a long rounded body, a head, a forked tail fin, a back fin
		-- and two little side fins, with a patch of a second colour
		local fishModel = Build.make("Model", { Name = "Koi" }, pond)
		local quiet = { CanCollide = false, CanQuery = false, CanTouch = false }
		local function fishPart(name, size, offset, partColor, shape)
			local part = P(fishModel, name, size, CFrame.new(), partColor, M.SmoothPlastic, quiet)
			if shape == "ball" then
				Build.make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, part)
			elseif shape == "wedge" then
				part.Shape = Enum.PartType.Wedge
			end
			return { part = part, offset = offset }
		end
		local patch = KOI_SPOT[i % 3 + 1]
		local parts = {
			fishPart("Body", V(0.62, 0.45, 2.1), CF(0, 0, 0), color, "ball"),
			fishPart("Head", V(0.5, 0.4, 0.7), CF(0, 0.02, -0.9), color, "ball"),
			fishPart("Patch", V(0.5, 0.3, 0.8), CF(0, 0.1, -0.15), patch, "ball"),
			fishPart("BackFin", V(0.06, 0.3, 0.7), CF(0, 0.3, 0.05) * CFrame.Angles(0, math.rad(180), 0), patch, "wedge"),
			fishPart("SideFinL", V(0.4, 0.04, 0.3), CF(-0.38, -0.1, -0.45) * CFrame.Angles(0, math.rad(-30), math.rad(-20)), color, nil),
			fishPart("SideFinR", V(0.4, 0.04, 0.3), CF(0.38, -0.1, -0.45) * CFrame.Angles(0, math.rad(30), math.rad(20)), color, nil),
		}
		local tailA = fishPart("TailTop", V(0.05, 0.5, 0.6), CF(0, 0.12, 1.25) * CFrame.Angles(math.rad(-35), 0, 0), patch, "ball")
		local tailB = fishPart("TailBottom", V(0.05, 0.5, 0.6), CF(0, -0.12, 1.25) * CFrame.Angles(math.rad(35), 0, 0), patch, "ball")
		table.insert(refs.koi, {
			model = fishModel, parts = parts, tail = { tailA, tailB },
			cf = CFrame.new(c + V(0, WATER_LEVEL - 0.7, 0)),
			radius = 4 + i * 1.1, speed = 0.16 + (i % 3) * 0.05, phase = i * 1.1,
		})
	end
	refs.waterLevel = c.Y + WATER_LEVEL
	refs.pondCenter = c + V(0, WATER_LEVEL - 0.7, -1)

	-- a bench on the bank to sit and watch
	local benchCF = CFrame.lookAt(c + V(31, 0, 14), c + V(10, 0, 0))
	P(pond, "BenchSeat", V(5, 0.4, 1.8), benchCF * CF(0, 1.7, 0), WOOD, M.Wood)
	P(pond, "BenchLegs", V(4.4, 1.5, 1.4), benchCF * CF(0, 0.75, 0), DARK_WOOD, M.Wood)
	sitSpot(pond, benchCF * CF(-1.2, 2, 0), V(2, 0.2, 1.6), "Bench")
	sitSpot(pond, benchCF * CF(1.2, 2, 0), V(2, 0.2, 1.6), "Bench")
	print(string.format("[MochiMoon] Bench check at (%.0f, %.0f): legs bottom %.2f, grass %.2f (koi pond bench)", benchCF.X, benchCF.Z, benchCF.Y, surfaceAt(benchCF.X, benchCF.Z)))

	Build.stoneLantern(pond, c + V(-14, 0, 19))
	Build.stoneLantern(pond, c + V(29, 0, -16))
	Build.fireflies(pond, V(60, 8, 44), c + V(0, 4, 0), 10)
end

---------------------------------------------------------------------
-- The people
---------------------------------------------------------------------

---------------------------------------------------------------------
-- The map edge: a tall hedge, a low wooden fence in front of it and a
-- line of trees behind it, so the end of the grass is never visible.
---------------------------------------------------------------------

local HEDGE = Color3.fromRGB(86, 120, 78)

local FENCE_WOOD = Color3.fromRGB(150, 108, 80) -- warm brown (not orange)

-- a low wooden fence from a to b: upright posts, two straight rails
local function lowFence(parent, a, b, color)
	local dir = V(b.X - a.X, 0, b.Z - a.Z)
	local length = dir.Magnitude
	if length < 1 then
		return
	end
	local wood = color or FENCE_WOOD
	local posts = math.max(1, math.floor(length / 4))
	for i = 0, posts do
		local pos = a + dir * (i / posts)
		P(parent, "FencePost", V(0.4, 2.6, 0.4), CF(pos.X, 1.3, pos.Z), wood, M.Wood)
		box(parent, "FenceCap", V(0.55, 0.15, 0.55), CF(pos.X, 2.65, pos.Z), wood:Lerp(Color3.new(0, 0, 0), 0.15))
	end
	local mid = V((a.X + b.X) / 2, 0, (a.Z + b.Z) / 2)
	for _, y in ipairs({ 1.0, 2.0 }) do
		-- each rail lies along the fence, upright on its edge, level with the ground
		P(parent, "FenceRail", V(0.16, 0.3, length), CFrame.lookAt(V(mid.X, y, mid.Z), V(b.X, y, b.Z)), wood, M.Wood, { CanCollide = false })
	end
end

local LEAF_GREENS = { Color3.fromRGB(128, 164, 104), Color3.fromRGB(112, 150, 96), Color3.fromRGB(146, 176, 116), Color3.fromRGB(120, 156, 110) }
local HEDGE = Color3.fromRGB(118, 154, 98)

-- a soft round tree (several overlapping leaf balls, so no two look the same)
local function roundTree(parent, ground, scale, seed)
	local k = scale or 1
	Build.cylinder(parent, "EdgeTrunk", 6 * k, 1.1 * k, ground, Color3.fromRGB(122, 90, 70), M.Wood)
	local blobs = 3 + seed % 3
	for b = 1, blobs do
		local a = (seed * 1.7 + b * 2.1)
		local r = (b == 1) and 0 or 2.2 * k
		local size = (7 - b * 0.6 + (seed % 2)) * k
		Build.ball(parent, "EdgeLeaves", size, ground + V(math.cos(a) * r, (6.5 + (b % 2) * 1.6) * k, math.sin(a) * r), LEAF_GREENS[(seed + b) % 4 + 1], M.Grass, { CanCollide = false })
	end
end

-- a tall narrow cypress-like tree
local function tallTree(parent, ground, scale, seed)
	local k = scale or 1
	Build.cylinder(parent, "EdgeTrunk", 3 * k, 0.8 * k, ground, Color3.fromRGB(110, 82, 64), M.Wood)
	for b = 0, 2 do
		local leaf = P(parent, "EdgeLeaves", V(4 - b, 5, 4 - b) * k, CFrame.new(ground + V(0, (4.5 + b * 3.2) * k, 0)), LEAF_GREENS[(seed + b) % 4 + 1], M.Grass, { CanCollide = false })
		Build.make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, leaf)
	end
end

-- a clump of bamboo
local function bamboo(parent, ground, seed)
	for c = 0, 6 + seed % 4 do
		local a = c * 2.4 + seed
		local pos = ground + V(math.cos(a) * (0.5 + (c % 3) * 0.6), 0, math.sin(a) * (0.5 + (c % 3) * 0.6))
		local h = 12 + ((c * 7 + seed) % 5) * 1.5
		local lean = CFrame.Angles(math.rad(((c * 3) % 5 - 2) * 2), 0, math.rad(((c * 5) % 5 - 2) * 2))
		local stalk = P(parent, "Bamboo", V(0.35, h, 0.35), CFrame.new(pos + V(0, h / 2, 0)) * lean, Color3.fromRGB(150, 176, 104), M.SmoothPlastic, { CanCollide = false })
		for ring = 1, math.floor(h / 2.5) do
			box(parent, "BambooRing", V(0.42, 0.1, 0.42), stalk.CFrame * CF(0, -h / 2 + ring * 2.5, 0), Color3.fromRGB(128, 152, 88))
		end
		Build.ball(parent, "BambooLeaves", 2.6, (stalk.CFrame * CF(0, h / 2, 0)).Position, LEAF_GREENS[(c + seed) % 4 + 1], M.Grass, { CanCollide = false })
	end
end

-- a low dry-stone wall from a to b (rounded grey stones)
local function stoneWall(parent, a, b)
	local dir = V(b.X - a.X, 0, b.Z - a.Z)
	local length = dir.Magnitude
	local f = dir.Unit
	local count = math.floor(length / 1.8)
	for i = 0, count do
		for row = 0, 1 do
			local pos = a + f * (i * 1.8 + row * 0.9)
			if (pos - a).Magnitude <= length then
				local size = V(1.9, 1.2, 1.5) * (0.85 + ((i * 3 + row) % 3) * 0.1)
				local stone = P(parent, "WallStone", size, CFrame.lookAt(pos + V(0, 0.55 + row * 1.0, 0), pos + V(0, 0.55 + row * 1.0, 0) + f) * CFrame.Angles(0, math.rad(((i + row) % 3 - 1) * 6), 0), ((i + row) % 2 == 0) and Color3.fromRGB(196, 188, 178) or Color3.fromRGB(178, 170, 162), M.SmoothPlastic)
				Build.make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, stone)
			end
		end
	end
end

-- The map edge: never a perfect ring. Each stretch is a different mix of
-- cherry trees, round and tall trees, bamboo, hedges, stone walls and wooden
-- fences, pushed in and out a little so the line looks natural.
function buildEdge(lobby)
	local edge = Build.make("Model", { Name = "MapEdge" }, lobby)
	local w, e, n, so = EDGE.west, EDGE.east, EDGE.north, EDGE.south
	local sides = {
		{ V(w, 0, so), V(e, 0, so), V(0, 0, 1) },
		{ V(e, 0, n), V(w, 0, n), V(0, 0, -1) },
		{ V(w, 0, n), V(w, 0, so), V(-1, 0, 0) },
		{ V(e, 0, so), V(e, 0, n), V(1, 0, 0) },
	}
	local rng = Random.new(77)
	local count = 0
	for sideIndex, side in ipairs(sides) do
		local a, b, out = side[1], side[2], side[3]
		local length = (b - a).Magnitude
		local f = (b - a).Unit
		local d = 0
		local stretch = 0
		while d < length do
			local segment = math.min(length - d, rng:NextInteger(18, 34))
			local from = a + f * d
			local to = a + f * (d + segment)
			local wobble = out * rng:NextNumber(-1.5, 2.5)
			local kind = (stretch + sideIndex) % 4
			safe("map edge stretch", function()
				if kind == 0 then
					-- hedge with a wooden fence in front
					local mid = (from + to) / 2 + out * 1.5 + wobble
					P(edge, "Hedge", V(3.2, 4.5 + rng:NextNumber(0, 1.2), segment + 0.5), CFrame.lookAt(mid + V(0, 2.4, 0), mid + V(0, 2.4, 0) + f), HEDGE, M.Grass)
					lowFence(edge, from - out * 1.2, to - out * 1.2)
				elseif kind == 1 then
					-- low stone wall with bamboo behind it
					stoneWall(edge, from + wobble * 0.3, to + wobble * 0.3)
					bamboo(edge, (from + to) / 2 + out * 5 + wobble, stretch)
				elseif kind == 2 then
					-- wooden fence with shrubs
					lowFence(edge, from, to)
					for k = 0, math.floor(segment / 7) do
						Build.ball(edge, "Shrub", 3 + rng:NextNumber(0, 1.5), from + f * (k * 7 + 3) + out * 2.5 + V(0, 1.2, 0), LEAF_GREENS[(k + stretch) % 4 + 1], M.Grass, { CanCollide = false })
					end
				else
					-- a thick hedge, nothing in front
					local mid = (from + to) / 2 + out * 1.2 + wobble
					P(edge, "Hedge", V(4, 6 + rng:NextNumber(0, 1.5), segment + 0.5), CFrame.lookAt(mid + V(0, 3, 0), mid + V(0, 3, 0) + f), LEAF_GREENS[stretch % 4 + 1], M.Grass)
				end
				-- trees behind every stretch: cherry, round and tall, different sizes
				for t = 0, math.floor(segment / 12) do
					local pos = from + f * (t * 12 + rng:NextNumber(2, 8)) + out * rng:NextNumber(7, 15)
					local pick = rng:NextInteger(1, 4)
					local size = rng:NextNumber(0.8, 1.35)
					if pick == 1 then
						Build.sakuraTree(edge, pos, size, count * 13)
					elseif pick == 2 then
						tallTree(edge, pos, size, count)
					else
						roundTree(edge, pos, size, count)
					end
					count += 1
				end
			end)
			d += segment
			stretch += 1
		end
	end
	print("[MochiMoon] Map edge built: hedges, fences, stone walls, bamboo and " .. count .. " trees")
end

---------------------------------------------------------------------
-- Small things that make the lobby feel lived in
---------------------------------------------------------------------

-- surfaceY: the known height of what the bench stands on (nil = look it up:
-- grass 0.00, path or plaza cobbles 0.25). The legs' bottoms rest exactly on it.
local function bench(parent, ground, facing, surfaceY)
	local surface, kind = surfaceAt(ground.X, ground.Z)
	surface = surfaceY or surface
	ground = V(ground.X, surface, ground.Z)
	-- level: always turn flat (facing at the same height), never tilted
	local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z)) -- you sit facing -Z
	local model = Build.make("Model", { Name = "Bench" }, parent)
	-- four upright legs, a seat of three planks, a backrest of two slats on posts, armrests
	for _, x in ipairs({ -2.1, 2.1 }) do
		for _, z in ipairs({ -0.55, 0.55 }) do
			P(model, "BenchLeg", V(0.3, 1.5, 0.3), cf * CF(x, 0.75, z), DARK_WOOD, M.Wood)
		end
		P(model, "BenchBackPost", V(0.3, 2.3, 0.3), cf * CF(x, 2.6, 0.62), DARK_WOOD, M.Wood)
		P(model, "BenchArm", V(0.3, 0.2, 1.5), cf * CF(x + (x > 0 and 0.05 or -0.05), 2.5, 0), DARK_WOOD, M.Wood)
		P(model, "BenchArmPost", V(0.22, 0.75, 0.22), cf * CF(x, 2.05, -0.6), DARK_WOOD, M.Wood)
	end
	for k, z in ipairs({ -0.5, 0, 0.5 }) do
		P(model, "BenchPlank", V(4.8, 0.2, 0.46), cf * CF(0, 1.6, z), (k == 2) and WOOD:Lerp(LIGHT_WOOD, 0.12) or WOOD, M.Wood)
	end
	for _, y in ipairs({ 2.55, 3.35 }) do
		P(model, "BenchSlat", V(4.5, 0.45, 0.16), cf * CF(0, y, 0.66), WOOD, M.Wood)
	end
	local seat = sitSpot(model, cf * CF(0, 1.8, 0), V(4, 0.2, 1.4), "Bench")
	local lowest = math.huge
	for _, leg in ipairs(model:GetChildren()) do
		if leg.Name == "BenchLeg" then
			lowest = math.min(lowest, leg.Position.Y - leg.Size.Y / 2)
		end
	end
	print(string.format("[MochiMoon] Bench check at (%.0f, %.0f): legs bottom %.2f, %s %.2f%s", ground.X, ground.Z, lowest, surfaceY and "floor" or kind, surface, math.abs(lowest - surface) < 0.01 and "" or "  MISMATCH"))
	return seat
end

local function lanternPost(parent, ground)
	P(parent, "LanternPost", V(0.45, 7, 0.45), CF(ground + V(0, 3.5, 0)), DARK_WOOD, M.Wood)
	P(parent, "LanternArm", V(1.6, 0.25, 0.25), CF(ground + V(0.7, 6.8, 0)), DARK_WOOD, M.Wood)
	Build.paperLantern(parent, ground + V(1.3, 5.9, 0), LANTERNS[(math.floor(ground.X + ground.Z) % 4) + 1])
end

local function flowerBed(parent, ground, seed)
	-- a ring of grey stones round soft soil, with flowers you can actually see
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local stone = P(parent, "BedStone", V(1, 0.6, 0.8), CFrame.new(ground + V(math.cos(a) * 2, 0.3, math.sin(a) * 1.3)) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and Color3.fromRGB(196, 188, 178) or Color3.fromRGB(180, 172, 164), M.SmoothPlastic)
		Build.make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, stone)
	end
	P(parent, "FlowerBedSoil", V(3.6, 0.3, 2.2), CF(ground + V(0, 0.2, 0)), Color3.fromRGB(122, 96, 78), M.SmoothPlastic, { CanCollide = false })
	for f = 0, 6 do
		local x = -1.3 + (f % 4) * 0.85
		local z = (f < 4) and -0.4 or 0.4
		local h = 1.1 + ((seed + f) % 3) * 0.3
		box(parent, "Stem", V(0.1, h, 0.1), CF(ground + V(x, 0.3 + h / 2, z)), Color3.fromRGB(110, 150, 96))
		Build.ball(parent, "Flower", 0.6, ground + V(x, 0.35 + h, z), LANTERNS[(seed + f) % 4 + 1], M.SmoothPlastic, { CanCollide = false })
		Build.ball(parent, "Leaf", 0.4, ground + V(x + 0.2, 0.6, z), Color3.fromRGB(124, 164, 104), M.SmoothPlastic, { CanCollide = false })
	end
end

local function hedgeBlock(parent, ground, length, facing)
	P(parent, "LowHedge", V(1.8, 2.2, length), CFrame.lookAt(ground + V(0, 1.1, 0), V(facing.X, 1.1, facing.Z)), HEDGE, M.LeafyGrass)
end

-- a cat loafing on the grass (ginger, cream paws), tail curled round
local function sittingCat(parent, ground, facing)
	local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z))
	local fur, paw = Color3.fromRGB(226, 158, 98), Color3.fromRGB(252, 240, 226)
	local body = P(parent, "CatBody", V(1.1, 1.05, 1.5), cf * CF(0, 0.55, 0.15), fur, M.SmoothPlastic)
	Build.make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, body)
	local head = Build.ball(parent, "CatHead", 0.85, (cf * CF(0, 1.2, -0.45)).Position, fur, M.SmoothPlastic)
	head.CFrame = cf * CF(0, 1.2, -0.45)
	for _, x in ipairs({ -0.22, 0.22 }) do
		local ear = P(parent, "CatEar", V(0.24, 0.3, 0.12), cf * CF(x, 1.66, -0.45) * CFrame.Angles(0, 0, math.rad(x > 0 and -14 or 14)), fur, M.SmoothPlastic, { CanCollide = false })
		ear.Shape = Enum.PartType.Wedge
		Build.ball(parent, "CatPaw", 0.3, (cf * CF(x, 0.13, -0.6)).Position, paw, M.SmoothPlastic, { CanCollide = false })
	end
	box(parent, "CatMuzzle", V(0.34, 0.2, 0.1), cf * CF(0, 1.08, -0.87), paw)
	box(parent, "CatTail", V(0.22, 0.22, 1.3), cf * CF(0.55, 0.2, 0.4) * CFrame.Angles(0, math.rad(-30), 0), fur)
end

-- a bicycle leaning on its kickstand
local function parkedBike(parent, ground, facing)
	local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z)) * CFrame.Angles(0, 0, math.rad(6))
	local frame, tyre = Color3.fromRGB(176, 214, 206), Color3.fromRGB(56, 50, 50)
	for _, z in ipairs({ -1.7, 1.7 }) do
		local wheel = P(parent, "BikeWheel", V(0.2, 2.4, 2.4), cf * CF(0, 1.2, z), tyre, M.SmoothPlastic)
		wheel.Shape = Enum.PartType.Cylinder
		local hub = P(parent, "BikeHub", V(0.24, 1.8, 1.8), cf * CF(0, 1.2, z), Color3.fromRGB(220, 216, 210), M.Metal, { CanCollide = false })
		hub.Shape = Enum.PartType.Cylinder
	end
	box(parent, "BikeFrameTop", V(0.18, 0.18, 2.6), cf * CF(0, 2.5, 0), frame)
	box(parent, "BikeFrameDown", V(0.18, 0.18, 2.4), cf * CF(0, 1.85, -0.35) * CFrame.Angles(math.rad(-35), 0, 0), frame)
	box(parent, "BikeSeatPost", V(0.16, 1.4, 0.16), cf * CF(0, 2.4, 0.9), frame)
	box(parent, "BikeSeat", V(0.5, 0.18, 0.9), cf * CF(0, 3.15, 0.95), Color3.fromRGB(110, 76, 58))
	box(parent, "BikeFork", V(0.16, 1.5, 0.16), cf * CF(0, 1.95, -1.6) * CFrame.Angles(math.rad(12), 0, 0), frame)
	box(parent, "BikeBars", V(1.5, 0.16, 0.16), cf * CF(0, 2.8, -1.45), Color3.fromRGB(80, 74, 72))
	box(parent, "BikeBasket", V(1, 0.7, 0.8), cf * CF(0, 2.6, -2.1), Color3.fromRGB(214, 180, 130))
end

-- a little round fountain with a bowl on a column
local function fountain(parent, ground)
	Build.cylinder(parent, "FountainRim", 1.2, 10, ground, STONE, M.Slate)
	local water = Build.cylinder(parent, "FountainWater", 0.2, 9, ground + V(0, 1, 0), Color3.fromRGB(150, 196, 210), M.Glass, { CanCollide = false })
	water.Transparency = 0.3
	Build.cylinder(parent, "FountainColumn", 3.2, 1.2, ground + V(0, 1, 0), STONE, M.Slate)
	Build.cylinder(parent, "FountainBowl", 0.6, 3.6, ground + V(0, 4.2, 0), STONE, M.Slate)
	local spout = Build.ball(parent, "FountainTop", 0.8, ground + V(0, 5.1, 0), STONE, M.Slate)
	Build.make("ParticleEmitter", {
		Color = ColorSequence.new(Color3.fromRGB(220, 236, 244)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new(0.18, 0.05),
		Lifetime = NumberRange.new(0.8, 1.1), Rate = 40, Speed = NumberRange.new(3, 4), SpreadAngle = Vector2.new(25, 25),
		Acceleration = V(0, -14, 0),
	}, spout)
end

-- The fountain plaza at the crossroads: a mortar disc, rings of cobbles,
-- border stones (with gaps where the four paths come in), the fountain,
-- four real benches facing it, and the ginger cat loafing by one of them.
local function buildPlaza(lobby, paths)
	local plaza = Build.make("Model", { Name = "FountainPlaza" }, lobby)
	local top = PATH_LIFT -- same height as the path cobbles
	if TERRAIN then
		pcall(function()
			TERRAIN:FillCylinder(CFrame.new(CROSS + V(0, -2, 0)), 4, PLAZA_R + 1.5, M.Pavement)
		end)
	end
	-- the mortar bed under the cobbles (a little lower, so the two never flicker)
	Build.cylinder(plaza, "PlazaBed", 0.3, PLAZA_R * 2 + 1.2, CROSS + V(0, top - 0.37, 0), PATH_MORTAR, PATH_MAT)
	-- rings of cobbles round the fountain
	-- (the outer ring stops just short of where the path cobbles begin, so no two
	-- stones ever overlap and flicker)
	for ring, r in ipairs({ 6.2, 7.95, 9.7, 11.25 }) do
		local deep = (ring == 4) and 1.1 or 1.5
		local count = math.floor(2 * math.pi * r / 1.85)
		for k = 0, count - 1 do
			local a = (k + (ring % 2) * 0.5) / count * math.pi * 2
			local pos = CROSS + V(math.cos(a) * r, 0, math.sin(a) * r)
			local tone = ((k * 3 + ring) % 3 == 0) and PATH_COBBLE2 or PATH_COBBLE
			P(plaza, "Cobble", V(1.55, 0.4, deep), CFrame.lookAt(V(pos.X, top - 0.2, pos.Z), V(CROSS.X, top - 0.2, CROSS.Z)), tone, PATH_MAT)
		end
	end
	-- border stones, with an opening at each path
	local count = math.floor(2 * math.pi * (PLAZA_R + 0.3) / 2)
	for k = 0, count - 1 do
		local a = k / count * math.pi * 2
		local nearPath = false
		for _, pathAngle in ipairs({ 0, math.pi / 2, math.pi, math.pi * 1.5, math.pi * 2 }) do
			if math.abs(a - pathAngle) < 0.36 then
				nearPath = true
			end
		end
		if not nearPath then
			local pos = CROSS + V(math.cos(a) * (PLAZA_R + 0.3), 0, math.sin(a) * (PLAZA_R + 0.3))
			P(plaza, "BorderStone", V(1.9, 0.55, 0.9), CFrame.lookAt(V(pos.X, top + 0.07, pos.Z), V(CROSS.X, top + 0.07, CROSS.Z)), PATH_BORDER, PATH_MAT)
		end
	end
	fountain(plaza, CROSS + V(0, top - 0.2, 0))
	-- four benches between the paths, each facing the fountain
	local benchSpots = {}
	for k = 0, 3 do
		local a = math.pi / 4 + k * math.pi / 2
		local pos = CROSS + V(math.cos(a) * 9, top, math.sin(a) * 9)
		bench(plaza, pos, CROSS)
		table.insert(benchSpots, { pos = pos, a = a })
	end
	-- the cat, curled up beside the first bench
	local b = benchSpots[1]
	local side = V(-math.sin(b.a), 0, math.cos(b.a))
	sittingCat(plaza, b.pos + side * 3.4, CROSS)
	print("[MochiMoon] Fountain plaza built at the crossroads (cobble circle, fountain, 4 benches)")
end

-- a vending machine: a real front with a lit window of drinks on shelves,
-- a label strip, buttons, a coin slot and the pick-up flap at the bottom
local function vendingMachine(parent, ground, facing)
	local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z)) -- front = local -Z
	local shell = Color3.fromRGB(246, 236, 222)
	P(parent, "VendingBack", V(4, 7, 2.2), cf * CF(0, 3.5, 0.4), shell, M.SmoothPlastic)
	P(parent, "VendingTop", V(4.2, 0.5, 3.2), cf * CF(0, 7.2, -0.1), ROSE, M.SmoothPlastic)
	for _, x in ipairs({ -1.85, 1.85 }) do
		P(parent, "VendingSide", V(0.3, 7, 1), cf * CF(x, 3.5, -1.1), shell, M.SmoothPlastic)
	end
	-- the window: a warm-lit back panel, three shelves of little bottles, glass in front
	P(parent, "WindowBack", V(3.4, 3.8, 0.1), cf * CF(0, 4.6, -0.75), Color3.fromRGB(255, 244, 228), M.Neon)
	for row = 0, 2 do
		box(parent, "Shelf", V(3.3, 0.08, 0.7), cf * CF(0, 3.05 + row * 1.2, -1.1), Color3.fromRGB(200, 196, 192))
		for col = 0, 4 do
			local bottom = (cf * CF(-1.3 + col * 0.65, 3.1 + row * 1.2, -1.15)).Position
			local color = ({ ROSE, SAGE, PEACH, Color3.fromRGB(176, 214, 230), GOLD })[(row + col) % 5 + 1]
			Build.cylinder(parent, "Bottle", 0.7, 0.36, bottom, color, M.SmoothPlastic, { CanCollide = false })
			Build.cylinder(parent, "BottleCap", 0.12, 0.2, bottom + V(0, 0.7, 0), CREAM, M.SmoothPlastic, { CanCollide = false })
			box(parent, "PriceTag", V(0.4, 0.14, 0.05), cf * CF(-1.3 + col * 0.65, 2.98 + row * 1.2, -1.47), CREAM)
		end
	end
	local glass = P(parent, "VendingGlass", V(3.4, 3.8, 0.08), cf * CF(0, 4.6, -1.55), Color3.fromRGB(226, 240, 244), M.Glass, { CanCollide = false })
	glass.Transparency = 0.6
	-- frame round the glass
	box(parent, "Frame", V(3.6, 0.2, 0.2), cf * CF(0, 6.55, -1.55), ROSE)
	box(parent, "Frame", V(3.6, 0.2, 0.2), cf * CF(0, 2.65, -1.55), ROSE)
	-- lower front panel: the label strip, buttons, a coin slot, the flap
	P(parent, "LowerFront", V(3.4, 2.5, 0.9), cf * CF(0, 1.25, -1.1), shell, M.SmoothPlastic)
	local label = P(parent, "DrinksLabel", V(2.2, 0.5, 0.05), cf * CF(-0.4, 2.15, -1.57), Color3.fromRGB(240, 200, 206), M.SmoothPlastic, { CanCollide = false })
	Build.sign(label, "Cold drinks", Enum.NormalId.Front)
	for b = 0, 3 do
		Build.ball(parent, "Button", 0.22, (cf * CF(-1.2 + b * 0.55, 1.75, -1.58)).Position, ({ ROSE, SAGE, PEACH, GOLD })[b + 1], M.SmoothPlastic, { CanCollide = false })
	end
	box(parent, "CoinPlate", V(0.6, 0.9, 0.06), cf * CF(1.3, 1.9, -1.58), Color3.fromRGB(206, 198, 190))
	box(parent, "CoinSlot", V(0.08, 0.4, 0.04), cf * CF(1.3, 2.0, -1.62), Color3.fromRGB(60, 52, 50))
	box(parent, "Flap", V(2.4, 0.6, 0.06), cf * CF(0, 0.7, -1.58), Color3.fromRGB(80, 70, 70))
	Build.light(glass, 0.5, 9, Color3.fromRGB(255, 236, 214))
end

---------------------------------------------------------------------
-- The fortune teller's tent (its own little stall beside the shrine path)
---------------------------------------------------------------------

-- Bends an NPC's hips and knees to sit. First it measures the legs while
-- standing (hip to knee = thigh, knee to sole = shin), so the caller can lower
-- the body and size the stool: thighs flat on the stool, feet flat on the floor.
-- Returns the measurements, and whether the joints could be bent here.
local function sitPose(model)
	local torso = model:FindFirstChild("LowerTorso")
	local upper = model:FindFirstChild("LeftUpperLeg")
	local lower = model:FindFirstChild("LeftLowerLeg")
	local foot = model:FindFirstChild("LeftFoot")
	local hip = upper and upper:FindFirstChild("LeftHip")
	local knee = lower and lower:FindFirstChild("LeftKnee")
	if not (torso and upper and foot and hip and knee) then
		return nil
	end
	local hipY = (torso.CFrame * hip.C0).Position.Y
	local kneeY = (upper.CFrame * knee.C0).Position.Y
	local soleY = foot.Position.Y - foot.Size.Y / 2
	local legs = { hipY = hipY, thigh = hipY - kneeY, shin = kneeY - soleY, thick = upper.Size.Z, bent = true }
	for _, side in ipairs({ "Left", "Right" }) do
		local u = model:FindFirstChild(side .. "UpperLeg")
		local l = model:FindFirstChild(side .. "LowerLeg")
		local h = u and u:FindFirstChild(side .. "Hip")
		local k = l and l:FindFirstChild(side .. "Knee")
		-- (some Roblox rigs don't allow changing C0: then the sit animation is used)
		local ok = pcall(function()
			if h and h:IsA("Motor6D") then
				h.C0 = h.C0 * CFrame.Angles(math.rad(90), 0, 0) -- thighs forward
			end
			if k and k:IsA("Motor6D") then
				k.C0 = k.C0 * CFrame.Angles(math.rad(-90), 0, 0) -- shins straight down
			end
		end)
		if not ok then
			legs.bent = false
		end
	end
	return legs
end

local function buildFortuneTent(parent, refs, StoryData)
	local tent = Build.make("Model", { Name = "FortuneTent" }, parent)
	-- the open front (local -Z) faces the shrine path. Every part is built
	-- straight from this one frame, so nothing ends up tilted by accident.
	local cf = CFrame.lookAt(FORTUNE, FORTUNE + V(0, 0, -1))
	local W, D, H = 10, 8, 7.4 -- width, depth, wall height
	local FLOOR = 0.4 -- top of the wooden floor
	clearGrass(cf, V(W + 2, 0, D + 2))
	P(tent, "TentFloor", V(W + 1, FLOOR, D + 1), cf * CF(0, FLOOR / 2, 0), DECK, M.WoodPlanks)
	P(tent, "Step", V(4, 0.2, 1.2), cf * CF(0, 0.1, -D / 2 - 1.1), STONE, M.SmoothPlastic)
	-- (no rug: the flat pink pad by the entrance looked like a sunk cushion)

	-- four upright corner posts
	for _, x in ipairs({ -W / 2, W / 2 }) do
		for _, z in ipairs({ -D / 2, D / 2 }) do
			P(tent, "TentPost", V(0.45, H + 0.6, 0.45), cf * CF(x, FLOOR + (H + 0.6) / 2, z), DARK_WOOD, M.Wood)
		end
	end
	-- the walls: a back wall and two side walls (soft cloth colours, smooth)
	P(tent, "BackWall", V(W, H, 0.2), cf * CF(0, FLOOR + H / 2, D / 2), Color3.fromRGB(214, 168, 176), M.SmoothPlastic)
	for _, x in ipairs({ -W / 2, W / 2 }) do
		P(tent, "SideWall", V(0.2, H, D), cf * CF(x, FLOOR + H / 2, 0), Color3.fromRGB(232, 200, 204), M.SmoothPlastic)
	end
	-- a wooden frame along the top edge
	P(tent, "BeamFront", V(W + 0.4, 0.4, 0.4), cf * CF(0, FLOOR + H + 0.2, -D / 2), DARK_WOOD, M.Wood)
	P(tent, "BeamBack", V(W + 0.4, 0.4, 0.4), cf * CF(0, FLOOR + H + 0.2, D / 2), DARK_WOOD, M.Wood)

	-- the roof: a gentle two-sided slope in cream and muted pink stripes.
	-- Each half runs from the eave (low, outside) up to the ridge (high, middle).
	local eaveY, ridgeY = FLOOR + H + 0.4, FLOOR + H + 2
	local half = D / 2 + 0.8 -- how far each half reaches out from the middle
	local slope = math.atan((ridgeY - eaveY) / half)
	local length = math.sqrt(half * half + (ridgeY - eaveY) ^ 2)
	local stripes = 6
	for i = 0, stripes - 1 do
		local x = -W / 2 - 0.4 + (W + 0.8) / stripes * (i + 0.5)
		local color = (i % 2 == 0) and CREAM or ROSE
		for _, side in ipairs({ -1, 1 }) do -- -1 = front half, 1 = back half
			local midY = (eaveY + ridgeY) / 2
			-- tilt so the outer edge goes down and the middle edge goes up
			local roofCF = cf * CF(x, midY, side * half / 2) * CFrame.Angles(side * slope, 0, 0)
			P(tent, "TentRoof", V((W + 0.8) / stripes, 0.16, length), roofCF, color, M.SmoothPlastic)
		end
	end
	P(tent, "TentRidge", V(W + 1, 0.3, 0.3), cf * CF(0, ridgeY + 0.08, 0), DARK_WOOD, M.Wood)
	-- the triangles under the roof, front and back
	for _, z in ipairs({ -D / 2, D / 2 }) do
		for _, sx in ipairs({ -1, 1 }) do
			local gable = Build.make("WedgePart", { Name = "Gable", Anchored = true, Color = CREAM, Material = M.SmoothPlastic, Size = V(0.15, ridgeY - eaveY, W / 2) }, tent)
			gable.CFrame = cf * CF(sx * W / 4, (eaveY + ridgeY) / 2, z) * CFrame.Angles(0, math.rad(sx > 0 and -90 or 90), 0) -- tall side toward the middle
		end
	end
	-- a scalloped valance along the front edge
	for i = 0, 9 do
		local x = -W / 2 + W / 10 * (i + 0.5)
		local flap = box(tent, "Valance", V(W / 10 - 0.05, 0.7, 0.06), cf * CF(x, FLOOR + H - 0.15, -D / 2 - 0.25), (i % 2 == 0) and ROSE or CREAM)
		Build.make("SpecialMesh", { MeshType = Enum.MeshType.Sphere, Scale = V(1, 1, 1) }, flap)
	end

	-- the front counter: a wooden counter across the front, with a gap on the left
	-- for the slip rack
	local counterCF = cf * CF(0.8, FLOOR, -1.2)
	local CH = 3 -- counter height
	P(tent, "Counter", V(6.8, CH - 0.2, 1.4), counterCF * CF(0, (CH - 0.2) / 2, 0), WOOD, M.Wood)
	P(tent, "CounterTop", V(7.2, 0.2, 1.8), counterCF * CF(0, CH - 0.1, 0), LIGHT_WOOD, M.Wood)
	P(tent, "CounterCloth", V(6.9, 1.4, 0.05), counterCF * CF(0, CH - 0.9, -0.73), Color3.fromRGB(200, 140, 152), M.SmoothPlastic, { CanCollide = false })
	local top = (counterCF * CF(0, CH, 0)).Position
	Build.cylinder(tent, "BallStand", 0.35, 1, top, DARK_WOOD, M.Wood)
	Build.cylinder(tent, "BallStandRing", 0.2, 0.75, top + V(0, 0.35, 0), GOLD, M.Metal)
	local ball = Build.ball(tent, "CrystalBall", 1.3, top + V(0, 1.15, 0), Color3.fromRGB(220, 226, 240), M.Glass)
	ball.Transparency = 0.25
	Build.light(ball, 0.5, 6, Color3.fromRGB(230, 214, 255))
	for k = 0, 4 do -- fanned cards, flat on the counter
		local cardCF = counterCF * CF(1.9, CH + 0.02 + k * 0.006, 0) * CFrame.Angles(0, math.rad(-30 + k * 15), 0) * CF(0, 0, -0.25)
		box(tent, "Card", V(0.55, 0.03, 0.85), cardCF, (k % 2 == 0) and CREAM or Color3.fromRGB(236, 206, 212))
	end
	Build.paperLantern(tent, (cf * CF(0, FLOOR + H - 1.6, -1)).Position, LANTERNS[1])

	-- the rack of paper fortune slips, standing at the front left where you can reach it
	local rack = cf * CF(-3.6, FLOOR, -3)
	P(tent, "RackBase", V(2.6, 0.3, 0.8), rack * CF(0, 0.15, 0), DARK_WOOD, M.Wood)
	for _, x in ipairs({ -1.15, 1.15 }) do
		P(tent, "RackSide", V(0.2, 3.8, 0.2), rack * CF(x, 2.05, 0), DARK_WOOD, M.Wood)
	end
	for _, y in ipairs({ 2.4, 3.6 }) do
		P(tent, "RackBar", V(2.4, 0.12, 0.12), rack * CF(0, y, 0), DARK_WOOD, M.Wood, { CanCollide = false })
	end
	local words = { "luck", "soon", "sweet", "listen", "home", "wait", "smile", "careful" }
	for k = 0, 7 do
		local row = math.floor(k / 4)
		local slip = P(tent, "FortuneSlip", V(0.45, 0.9, 0.03), rack * CF(-0.85 + (k % 4) * 0.56, 1.95 + row * 1.2, -0.08) * CFrame.Angles(0, 0, math.rad((k % 3 - 1) * 4)), Color3.fromRGB(250, 244, 230), M.SmoothPlastic, { CanCollide = false })
		local gui = Build.make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 90 }, slip)
		Build.make("TextLabel", { Size = UDim2.fromScale(1, 0.4), Position = UDim2.fromScale(0, 0.3), Rotation = 90, BackgroundTransparency = 1, Text = words[k + 1], TextScaled = true, FontFace = Build.SIGN_FONT, TextColor3 = Build.SIGN_INK }, gui)
	end
	-- the E prompt sits on its own little point in front of the rack
	-- (no line-of-sight check, so the rack's bars never hide it)
	local rackPoint = P(tent, "RackPrompt", V(2.4, 3, 0.4), rack * CF(0, 2.2, -0.5), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false })
	refs.fortunePrompt = Build.prompt(rackPoint, "Take a fortune", "Fortune slips", 0, 10, true)

	-- the sign over the front
	local sign = P(tent, "FortuneSign", V(4.4, 1.1, 0.2), cf * CF(0, ridgeY - 0.9, -D / 2 - 0.15), SIGN_WOOD, M.Wood, { CanCollide = false })
	Build.sign(sign, "Fortunes", Enum.NormalId.Front)
	Build.sign(sign, "Fortunes", Enum.NormalId.Back)

	-- Madame Lune's stool behind the counter. Its height is set when she sits,
	-- so her feet rest flat on the floor.
	local stoolSpot = cf * CF(0.8, FLOOR, 0.9)
	local stool = Build.cylinder(tent, "Stool", 1.5, 1.6, stoolSpot.Position, DARK_WOOD, M.Wood)
	refs.fortuneSeat = { ground = stoolSpot.Position, facing = (cf * CF(0.8, FLOOR, -8)).Position, stool = stool, floorY = stoolSpot.Position.Y }
	print("[MochiMoon] Fortune tent built (four posts, striped roof, walls, front counter, slip rack)")
end

function decorateLobby(lobby, refs, StoryData, Config)
	local decor = Build.make("Model", { Name = "Decor" }, lobby)
	-- the tent first, so the small props after it can see it and keep clear
	safe("fortune tent", buildFortuneTent, decor, refs, StoryData)
	-- along the long path to the shrine: benches, lantern posts, flower beds and low fences
	local function alongPath(from, to, sideOffset, skipNear)
		local dir = (to - from)
		local length = dir.Magnitude
		local f = dir.Unit
		local sideV = V(-f.Z, 0, f.X)
		local spots = math.floor(length / 14)
		for i = 1, spots - 1 do
			local pos = from + f * (i * length / spots)
			local skip = false
			for _, p in ipairs(skipNear or {}) do
				if (V(pos.X, 0, pos.Z) - V(p.X, 0, p.Z)).Magnitude < 10 then
					skip = true
				end
			end
			if not skip then
				local left = pos + sideV * sideOffset
				local right = pos - sideV * sideOffset
				local kind = i % 4
				local alongX = math.abs(f.X) > math.abs(f.Z)
				local function hedgeSize(len)
					return alongX and V(len, 2.2, 1.8) or V(1.8, 2.2, len)
				end
				local benchSize = alongX and V(5.2, 3.4, 2) or V(2, 3.4, 5.2)
				local function lantern(spot)
					placeProp("lamp post", spot, V(2.4, 7, 1.2), function(at)
						lanternPost(decor, at)
					end)
				end
				local function bed(spot, seed)
					placeProp("flower bed", spot, V(4.4, 1.6, 4.4), function(at)
						flowerBed(decor, at, seed)
					end)
				end
				local function hedge(spot, len)
					placeProp("hedge", spot, hedgeSize(len), function(at)
						hedgeBlock(decor, at, len, at + f)
					end)
				end
				if kind == 1 then
					lantern(left)
					bed(right, i)
				elseif kind == 2 then
					placeProp("bench", right - sideV * 1, benchSize, function(at)
						bench(decor, at, at + sideV * 6) -- faces the path
					end)
					hedge(left + sideV * 1, 6)
				elseif kind == 3 then
					bed(left, i + 2)
					lantern(right)
				else
					hedge(left + sideV * 1, 7)
					hedge(right - sideV * 1, 7)
				end
			end
		end
	end
	local branches = { V(BREAK_ROOM.X, 0, CROSS.Z), V(FORTUNE.X, 0, CROSS.Z), CROSS }
	alongPath(CROSS + V(14, 0, 0), SHRINE + V(-34, 0, 0), 6.5, branches)
	alongPath(CROSS + V(-14, 0, 0), POND + V(30, 0, 0), 6.5, branches)
	alongPath(CROSS + V(0, 0, -14), V(0, 0, LAWN_Z + 4), 6.5, {})

	-- right at the edge of the waiting-room path: a vending machine, a bench and a
	-- flower bed for the people waiting. (No lone props out in the grass: the
	-- fountain is in the plaza now, the cat sits by a plaza bench.)
	placeProp("vending machine", V(-34, 0, LAWN_Z - 6.2), V(4.4, 7.6, 3.4), function(at)
		vendingMachine(decor, at, V(at.X, 0, LAWN_Z))
	end)
	placeProp("flower bed", V(34, 0, LAWN_Z - 6), V(4.4, 1.6, 4.4), function(at)
		flowerBed(decor, at, 3)
	end)
	placeProp("bench", V(12, 0, LAWN_Z - 6), V(5.2, 3.4, 2), function(at)
		bench(decor, at, V(at.X, 0, LAWN_Z))
	end)

	-- Studio only: a test sign showing four fonts side by side (pick one for Config.FONTS.signs)
	if game:GetService("RunService"):IsStudio() then safe("font test sign", function()
		local fonts = { "PatrickHand", "Kalam", "Fondamento", "Merriweather" }
		local base = SPAWN + V(-22, 0, -10)
		for i, fontName in ipairs(fonts) do
			local pos = base + V(0, 0, (i - 2.5) * 5)
			P(decor, "FontTestPost", V(0.3, 3.2, 0.3), CF(pos + V(0, 1.6, 0)), DARK_WOOD, M.Wood)
			local board = P(decor, "FontTest_" .. fontName, V(0.3, 2.2, 4.6), CF(pos + V(0, 4.1, 0)), SIGN_WOOD, M.Wood)
			local gui = Build.make("SurfaceGui", { Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60 }, board)
			Build.make("TextLabel", { Size = UDim2.fromScale(0.92, 0.6), Position = UDim2.fromScale(0.04, 0.05), BackgroundTransparency = 1, Text = "Sakura Goods", TextScaled = true, FontFace = Font.fromEnum(Enum.Font[fontName]), TextColor3 = Build.SIGN_INK }, gui)
			Build.make("TextLabel", { Size = UDim2.fromScale(0.92, 0.28), Position = UDim2.fromScale(0.04, 0.68), BackgroundTransparency = 1, Text = fontName, TextScaled = true, FontFace = Font.fromEnum(Enum.Font.SourceSans), TextColor3 = Color3.fromRGB(140, 110, 96) }, gui)
		end
		print("[MochiMoon] Studio only: font test sign at the spawn (PatrickHand, Kalam, Fondamento, Merriweather)")
	end) end
	print("[MochiMoon] Lobby decorations placed")
end

local function spawnPeople(lobby, refs, StoryData, Config)
	local people = {}
	local function add(id, spec)
		spec.id = id
		spec.name = StoryData.LobbyPeople[id] and StoryData.LobbyPeople[id].name or id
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
		pieces = { "apron" }, prop = "cloth", action = "wipe",
	})
	-- Pip: small, oversized mustard sweater, shorts, messy hair, a paper lantern charm on his belt
	add("pip", {
		ground = V(refs.pipSpot.ground.X, surfaceAt(refs.pipSpot.ground.X, refs.pipSpot.ground.Z), refs.pipSpot.ground.Z), facing = refs.pipSpot.facing, small = true,
		look = { skin = Color3.fromRGB(214, 164, 132), top = Color3.fromRGB(214, 172, 80), bottom = Color3.fromRGB(110, 96, 82), legs = "shorts", socks = CREAM, shoes = Color3.fromRGB(150, 100, 80), sole = CREAM },
		hair = { "messy", Color3.fromRGB(60, 42, 36) },
		pieces = { "sweater", "lanternCharm", "sneakers" }, prop = "jar", action = "jar",
	})
	-- Mr. Sato: older, calm. Plain dark jacket, simple trousers, grey hair, kind tired eyes
	add("sato", {
		ground = refs.keeperSpot.ground, facing = refs.keeperSpot.facing,
		look = { skin = Color3.fromRGB(226, 188, 156), top = Color3.fromRGB(66, 62, 70), inner = Color3.fromRGB(236, 230, 220), bottom = Color3.fromRGB(84, 78, 80), shoes = Color3.fromRGB(50, 42, 40) },
		hair = { "short", Color3.fromRGB(170, 168, 166) },
		pieces = { "jacket" }, prop = "broom", action = "sweep",
	})
	-- Grandma Ume: muted plum cardigan, long skirt, white bun, a little bell charm. Hums while she works.
	add("ume", {
		ground = refs.bellSpot.ground, facing = refs.bellSpot.facing,
		look = { skin = Color3.fromRGB(236, 204, 180), top = PLUM, inner = Color3.fromRGB(246, 236, 226), skirt = Color3.fromRGB(150, 130, 120), shoes = Color3.fromRGB(80, 60, 58) },
		hair = { "topBun", Color3.fromRGB(244, 242, 238) },
		pieces = { "cardigan", "longSkirt" }, prop = "duster", action = "ring",
	})
	-- Hina: relaxed teen. Light blue hoodie, rolled jeans, loose ponytail, fishing cap pushed back
	add("hina", {
		ground = refs.feederSpot.ground, facing = refs.feederSpot.facing,
		look = { skin = Color3.fromRGB(244, 214, 194), top = Color3.fromRGB(176, 204, 228), bottom = Color3.fromRGB(96, 118, 150), shoes = CREAM, sole = Color3.fromRGB(200, 190, 180), cap = Color3.fromRGB(226, 214, 186) },
		hair = { "ponytail", Color3.fromRGB(88, 60, 48) },
		pieces = { "hoodie", "rolledJeans", "fishingCap", "sneakers" }, prop = "foodBag", action = "feed",
	})
	-- Daichi: friendly gamer. Faded tee (no words), cargo shorts, headband, sneakers, leaning on the arcade
	add("daichi", {
		ground = refs.arcadeSpot.ground, facing = refs.arcadeSpot.facing,
		look = { skin = Color3.fromRGB(206, 160, 128), top = Color3.fromRGB(150, 160, 170), print = CREAM, print2 = SAGE, sleeves = "short", bottom = Color3.fromRGB(150, 140, 110), legs = "shorts", socks = CREAM, shoes = Color3.fromRGB(240, 236, 230), sole = DUSTY_ROSE, headband = DUSTY_ROSE },
		hair = { "short", Color3.fromRGB(40, 32, 30) },
		pieces = { "graphicTee", "cargoShorts", "headband", "sneakers" }, action = "lean",
	})
	-- Kenji: the delivery guy, walking up and down the street
	local kenji = add("kenji", {
		ground = V(2.5, surfaceAt(2.5, 90), 90), facing = V(2.5, 0, 0), walker = true,
		look = { skin = Color3.fromRGB(230, 190, 160), top = Color3.fromRGB(196, 150, 112), bottom = Color3.fromRGB(80, 76, 84), shoes = Color3.fromRGB(60, 50, 48), cap = DARK_WOOD },
		hair = { "short", Color3.fromRGB(50, 38, 34) },
		pieces = { "deliveryCap" }, carry = true, action = "carry",
	})
	if kenji then
		People.wander(kenji, { V(2.5, 0, 28), V(-2.5, 0, 26), V(-2.5, 0, 60), V(2.5, 0, 88) }, 3)
	end
	-- Madame Lune: sits on her stool behind the counter, feet flat on the floor
	if refs.fortuneSeat then
		local seat = refs.fortuneSeat
		local madame = add("madame", {
			ground = seat.ground, facing = seat.facing,
			look = { skin = Color3.fromRGB(224, 182, 150), top = Color3.fromRGB(176, 120, 132), bottom = Color3.fromRGB(120, 92, 110), skirt = Color3.fromRGB(120, 92, 110), shoes = Color3.fromRGB(80, 60, 56) },
			hair = { "lowBun", Color3.fromRGB(150, 146, 150), Color3.fromRGB(222, 184, 112) },
			pieces = { "longSkirt" },
		})
		if madame then
			safe("Madame Lune sitting", function()
				local legs = sitPose(madame.model)
				if not legs then
					warn("[MochiMoon] FAILED: Madame Lune's legs were not found, she stands")
					return
				end
				if not legs.bent then
					-- this rig won't let us bend the joints: use Roblox's own sitting animation instead
					local animator = madame.humanoid:FindFirstChildOfClass("Animator") or Build.make("Animator", {}, madame.humanoid)
					local track = animator:LoadAnimation(Build.make("Animation", { AnimationId = "rbxassetid://2506281703" }))
					track.Priority = Enum.AnimationPriority.Action
					track.Looped = true
					track:Play()
				end
				-- thighs level: the hip joint goes down to one shin-length above the floor
				local drop = legs.hipY - (seat.floorY + legs.shin)
				madame.model:PivotTo(madame.model:GetPivot() - V(0, drop, 0))
				-- the stool's top meets the underside of her thighs
				local stoolH = math.max(0.8, legs.shin - legs.thick / 2)
				seat.stool.Size = V(stoolH, seat.stool.Size.Y, seat.stool.Size.Z)
				seat.stool.CFrame = CFrame.new(seat.ground + V(0, stoolH / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
				print(string.format("[MochiMoon] Madame Lune is sitting in her tent (%s): floor %.2f, stool top %.2f, feet at %.2f",
					legs.bent and "legs bent" or "Roblox sit animation", seat.floorY, seat.floorY + stoolH, seat.floorY))
			end)
		end
	end
	-- two people out for a walk round the paths (no story, just life)
	local walkers = {
		-- (only along the middle of the paths, never across the grass or the fountain)
		walkerA = { V(-15, 0, 10), V(-72, 0, 10) },
		walkerB = { V(15, 0, 10), V(88, 0, 10) },
	}
	for id, points in pairs(walkers) do
		local person = add(id, {
			ground = V(points[1].X, surfaceAt(points[1].X, points[1].Z), points[1].Z), facing = points[2], walker = true,
			-- Aiko: soft pink cardigan over a cream top, long skirt, ponytail.
			-- Taro: warm brown jacket over a cream shirt, dark trousers, sneakers.
			look = id == "walkerA"
				and { skin = Color3.fromRGB(238, 204, 178), top = Color3.fromRGB(226, 170, 180), inner = Color3.fromRGB(250, 240, 228), bottom = Color3.fromRGB(140, 112, 120), skirt = Color3.fromRGB(140, 112, 120), shoes = Color3.fromRGB(120, 90, 80) }
				or { skin = Color3.fromRGB(190, 140, 110), top = Color3.fromRGB(140, 102, 80), inner = Color3.fromRGB(246, 238, 226), bottom = Color3.fromRGB(78, 72, 76), shoes = Color3.fromRGB(70, 56, 50), sole = Color3.fromRGB(236, 230, 222) },
			hair = id == "walkerA" and { "ponytail", Color3.fromRGB(70, 48, 40) } or { "short", Color3.fromRGB(40, 32, 30) },
			pieces = id == "walkerA" and { "cardigan", "longSkirt" } or { "jacket", "sneakers" },
		})
		if person then
			People.wander(person, points, 4)
		end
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
	TERRAIN = terrain
	TERRAIN_REF = terrain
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
	-- stone lanterns round the plaza: not on the paths (0, 180, 270 degrees), and
	-- none at 225 (front left), so nothing stands between you and the info board
	for _, degrees in ipairs({ 45, 90, 135, 315 }) do
		local angle = math.rad(degrees)
		placeProp("stone lantern", SPAWN + V(math.cos(angle) * 17, 0, math.sin(angle) * 17), V(2.6, 5, 2.6), function(pos)
			Build.stoneLantern(lobby, pos)
		end)
	end
	-- flower planters around the plaza (gaps left for the paths, and none in
	-- front of the info board at 247.5 degrees)
	for k = 0, 7 do
		local angle = k / 8 * math.pi * 2 + math.pi / 8
		if k ~= 5 then
			placeProp("planter", SPAWN + V(math.cos(angle) * 21, 0, math.sin(angle) * 21), V(3.2, 1.4, 3.2), function(pos)
				P(lobby, "Planter", V(3, 1.2, 1.6), CFrame.lookAt(pos + V(0, 0.6, 0), SPAWN + V(0, 0.6, 0)), WOOD, M.WoodPlanks)
				for f = 0, 3 do
					Build.ball(lobby, "Flower", 0.6, pos + V(math.cos(angle + f) * 0.6, 1.5, math.sin(angle + f) * 0.4), LANTERNS[(k + f) % 4 + 1], M.SmoothPlastic, { CanCollide = false })
				end
			end)
		end
	end

	-- Leaderboards (left) and Pip's Lantern Fund stall (right), each on a short path
	refs.leaderboard = safe("leaderboards", buildLeaderboard, lobby, SPAWN + V(-36, 0, 2), SPAWN)
	pathLine(paths, SPAWN + V(-15, 0, 0.5), SPAWN + V(-30, 0, 1.5), 6, "spawn -> leaderboards")
	local fundCF = CFrame.lookAt(SPAWN + V(36, 0, 0), SPAWN + V(37, 0, 0))
	buildStall(lobby, fundCF, { sign = "Lantern Fund", model = "LanternFund", width = 10, items = function(shop, top)
		COUNTER_ITEMS.fund(shop, top, refs)
	end, shelfItems = function(shop, shelves, w)
		fillShelves(shop, shelves, w, { "jar", "box", "bowl" }, LANTERNS)
	end })
	refs.pipSpot = { ground = at(fundCF, 3.2, 0, 5.4), facing = at(fundCF, 1, 0, 12) }
	pathLine(paths, SPAWN + V(15, 0, 0), SPAWN + V(29, 0, 0), 6, "spawn -> lantern fund")

	-- The ONE info board: beside the main path on the left, just before the gate,
	-- turned 25 degrees toward the spawn. The walkway through the gate stays clear.
	-- Four flyers: Help Wanted, Missing, Lost Cat, Lantern Festival.
	safe("info board", function()
		local spot = V(-12.5, 0, 95.5)
		local toward = V(math.sin(math.rad(25)), 0, math.cos(math.rad(25))) -- +Z is toward the spawn
		local boardCF = CFrame.lookAt(spot, spot + toward) -- the front (with the flyers) faces the spawn side
		local made = {}
		local function part(...)
			local p = P(...)
			table.insert(made, p)
			return p
		end
		for _, x in ipairs({ -5.2, 5.2 }) do
			part(lobby, "BoardLeg", V(0.5, 7.2, 0.5), boardCF * CF(x, 3.6, 0.1), DARK_WOOD, M.Wood)
		end
		part(lobby, "BoardRoof", V(11.8, 0.4, 1.6), boardCF * CF(0, 7.4, 0.1), ROOF, M.Slate)
		part(lobby, "BoardFrame", V(10.6, 4.9, 0.3), boardCF * CF(0, 4.4, 0.15), DARK_WOOD, M.Wood)
		local board = part(lobby, "InfoBoard", V(10, 4.4, 0.35), boardCF * CF(0, 4.4, 0), Color3.fromRGB(206, 172, 132), M.Wood)
		refs.noticePrompt = Build.prompt(board, "Read", "Info Board", 0, 12)
		for i, notice in ipairs(StoryData.Notices) do
			local x = -3.75 + (i - 1) * 2.5
			local tilt = ({ -2.5, 1.5, -1, 2.5 })[i] or 0
			local paper = P(lobby, "Flyer", V(2.1, 3.3, 0.05), boardCF * CF(x, 4.4, -0.22) * CFrame.Angles(0, 0, math.rad(tilt)), Color3.fromRGB(252, 248, 238), M.SmoothPlastic, { CanCollide = false })
			local missing = notice.title == "MISSING"
			local gui = Build.make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 70, LightInfluence = 1 }, paper)
			Build.make("TextLabel", { Size = UDim2.fromScale(0.9, 0.16), Position = UDim2.fromScale(0.05, 0.04), BackgroundTransparency = 1, Text = notice.title, TextScaled = true, FontFace = Build.SOFT, TextColor3 = missing and Color3.fromRGB(150, 40, 60) or DUSTY_ROSE }, gui)
			Build.make("TextLabel", { Size = UDim2.fromScale(0.9, missing and 0.34 or 0.7), Position = UDim2.fromScale(0.05, missing and 0.62 or 0.24), BackgroundTransparency = 1, Text = notice.body, TextScaled = true, TextWrapped = true, FontFace = Build.HAND, TextColor3 = Color3.fromRGB(70, 60, 60) }, gui)
			if missing then
				local photo = P(lobby, "MissingPhoto", V(1.2, 1.2, 0.03), paper.CFrame * CF(0, 0.35, -0.04), Color3.fromRGB(200, 196, 190), M.SmoothPlastic, { CanCollide = false })
				Build.artSurface(photo, Enum.NormalId.Front, Config.ART.miloPoster, "Milo poster photo")
			end
			Build.ball(lobby, "Pin", 0.22, (paper.CFrame * CF(0, 1.5, -0.06)).Position, LANTERNS[i] or ROSE, M.SmoothPlastic, { CanCollide = false })
		end
		-- how close the board's nearest corner comes to the middle of the path (x = 0)
		local nearest = math.huge
		for _, p in ipairs(made) do
			for _, sx in ipairs({ -0.5, 0.5 }) do
				for _, sz in ipairs({ -0.5, 0.5 }) do
					local corner = p.CFrame * V(p.Size.X * sx, 0, p.Size.Z * sz)
					nearest = math.min(nearest, math.abs(corner.X - SPAWN.X))
				end
			end
		end
		print(string.format("[MochiMoon] Info board built left of the main path at (%.1f, %.1f), turned 25 degrees to the spawn: nearest edge %.2f studs from the path centre line (walkway through the gate: %.1f studs clear)", spot.X, spot.Z, nearest, nearest + 6.3))
	end)
	Build.torii(lobby, SPAWN + V(0, 0, -26), 14, 15, "Sakura Street")

	-----------------------------------------------------------------
	-- Main street + the paths to every area
	-----------------------------------------------------------------
	-- cobbles on the big paths, stepping stones on the small ones
	pathLine(paths, SPAWN + V(0, 0, -15), CROSS + V(0, 0, 12), 8, "spawn -> market street -> crossroads")
	pathLine(paths, CROSS + V(0, 0, -12), V(0, 0, LAWN_Z), 7, "crossroads -> waiting rooms")
	pathLine(paths, CROSS + V(-12, 0, 0), POND + V(28, 0, 0), 7, "crossroads -> koi pond")
	pathLine(paths, CROSS + V(12, 0, 0), SHRINE + V(-32, 0, 0), 7, "crossroads -> shrine")
	pathLine(paths, V(BREAK_ROOM.X, 0, CROSS.Z + 4), V(BREAK_ROOM.X, 0, BREAK_ROOM.Z - 14), 6, "shrine path -> Break Room + arcade")
	pathLine(paths, V(FORTUNE.X, 0, CROSS.Z + 4), V(FORTUNE.X, 0, FORTUNE.Z - 5), 6, "shrine path -> fortune teller")
	pathLine(paths, V(HUT_XS[1] - 6, 0, LAWN_Z), V(HUT_XS[4] + 6, 0, LAWN_Z), 7, "waiting room lawn")
	for _, x in ipairs(HUT_XS) do
		pathLine(paths, V(x, 0, LAWN_Z - 4), V(x, 0, HUT_Z + 10), 6)
	end
	-- round the pond to both ends of the bridge
	local pc = POND
	pathLine(paths, pc + V(28, 0, 0), pc + V(19, 0, 23), 4, nil, true)
	pathLine(paths, pc + V(19, 0, 23), pc + V(0, 0, 23), 4, nil, true)
	pathLine(paths, pc + V(28, 0, 0), pc + V(20, 0, -23), 4, nil, true)
	pathLine(paths, pc + V(20, 0, -23), pc + V(0, 0, -23), 4, nil, true)

	-- (no direction signs: the paths and the buildings' own name signs are enough)

	-- the crossroads: a round cobbled plaza with the fountain in the middle and
	-- four benches round it, facing the water. All four paths lead into it.
	safe("fountain plaza", buildPlaza, lobby, paths)
	-- only the two lanterns on the market side: the other two stood inside
	-- the Koi Pond and Shrine signposts and looked like floating lights
	for k = 0, 1 do
		local angle = k / 4 * math.pi * 2 + math.pi / 4
		placeProp("stone lantern", CROSS + V(math.cos(angle) * 15, 0, math.sin(angle) * 15), V(2.6, 5, 2.6), function(pos)
			Build.stoneLantern(lobby, pos)
		end)
	end

	-----------------------------------------------------------------
	-- Market street: all stalls share the Sakura Goods look
	-----------------------------------------------------------------
	safe("market street", function()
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
	-- (the first row is just inside the gate, so it is not in front of the info
	-- board; the last row is clear of the crossroads lanterns, whose posts it ran through)
	for _, z in ipairs({ STALL_ZS[1] + 6, STALL_ZS[1] - 15, STALL_ZS[2] - 15, STALL_ZS[3] - 10 }) do
		local free = true
		for _, x in ipairs({ -10, 10 }) do
			if not spaceFree(V(x, 6.9, z), V(0.6, 12.8, 0.6)) then
				free = false
			end
		end
		if free then
			for _, x in ipairs({ -10, 10 }) do
				P(lobby, "StringPost", V(0.5, 13, 0.5), V(x, 6.5, z), DARK_WOOD, M.Wood)
			end
			Build.lanternString(lobby, V(-10, 13, z), V(10, 13, z), 7, LANTERNS)
		else
			print(string.format("[MochiMoon] Overlap: lantern string posts at z %.0f hit something: string skipped", z))
		end
	end
	for i, z in ipairs({ STALL_ZS[1] - 15, STALL_ZS[2] - 15, STALL_ZS[3] - 10 }) do
		placeProp("banner", V(-8, 0, z - 3), V(1.6, 10, 1.6), function(pos)
			Build.nobori(lobby, pos, (i % 2 == 0) and ROSE or CREAM, { trim = WOOD, height = 11 })
		end)
		placeProp("banner", V(7, 0, z - 4), V(1.6, 10, 1.6), function(pos)
			Build.nobori(lobby, pos, (i % 2 == 0) and CREAM or ROSE, { trim = DUSTY_ROSE, height = 10.5 })
		end)
	end
	for _, x in ipairs({ -36, 36 }) do -- a few along the side paths too
		placeProp("banner", V(x, 0, CROSS.Z - 6), V(1.6, 10, 1.6), function(pos)
			Build.nobori(lobby, pos, ROSE, { trim = WOOD, height = 10 })
		end)
	end
	end)

	-----------------------------------------------------------------
	-- The areas
	-----------------------------------------------------------------
	safe("buildShrine", buildShrine, lobby, CFrame.lookAt(SHRINE, SHRINE + V(1, 0, 0)), refs) -- front faces west, toward the street
	safe("buildPond", buildPond, lobby, POND, refs, terrain)
	safe("buildBreakRoom", buildBreakRoom, lobby, CFrame.lookAt(BREAK_ROOM, BREAK_ROOM + V(0, 0, 1)), refs, Config) -- front faces the path (north)

	refs.huts = {}
	for i, hut in ipairs(HUTS) do
		local built = safe("waiting room " .. i, buildHut, lobby, V(HUT_XS[i], 0, HUT_Z), hut[1], hut[2], i, Config)
		if built then
			table.insert(refs.huts, built)
		end
	end
	Build.paperLantern(lobby, V(0, 7, LAWN_Z), LANTERNS[1])
	for _, x in ipairs({ -39, 0, 39 }) do
		placeProp("stone lantern", V(x, 0, LAWN_Z - 7), V(2.6, 5, 2.6), function(pos)
			Build.stoneLantern(lobby, pos)
		end)
	end

	-- Trees: around the edges and between areas, never on a path
	local treeSpots = {
		-- around the spawn
		V(-40, 0, 100), V(40, 0, 104), V(-52, 0, 132), V(50, 0, 134), V(-70, 0, 112), V(72, 0, 110),
		-- behind the market stalls
		V(-40, 0, 70), V(40, 0, 84), V(-42, 0, 46), V(34, 0, 60),
		-- around the pond and the west path
		V(-40, 0, -12), V(-70, 0, 36), V(-145, 0, 44), V(-148, 0, -30), V(-66, 0, -24),
		-- the east side
		V(82, 0, 56), V(104, 0, -22), V(30, 0, -22), V(74, 0, -20),
		-- behind the waiting rooms
		V(-84, 0, -100), V(-40, 0, -100), V(0, 0, -100), V(40, 0, -100), V(84, 0, -100),
		-- between the waiting rooms and the pond / shrine sides
		V(-100, 0, -60), V(100, 0, -58), V(-120, 0, 90), V(120, 0, 92),
	}
	for i, pos in ipairs(treeSpots) do
		placeProp("tree", pos, V(3, 8, 3), function(spot)
			Build.sakuraTree(lobby, spot, 1 + (i % 4) * 0.15, i * 17)
		end)
	end
	Build.fireflies(lobby, V(EDGE.east - EDGE.west, 12, EDGE.south - EDGE.north), V((EDGE.west + EDGE.east) / 2, 6, (EDGE.north + EDGE.south) / 2), 22)

	-- Glowing petals to collect (scattered on the grass, not inside buildings or water)
	local keepOut = {
		{ -30, 30, 24, 102 }, -- market street + stalls
		{ -46, -24, 104, 126 }, { 24, 46, 104, 126 }, -- leaderboard, lantern fund
		{ 32, 72, 22, 52 }, -- Break Room
		{ 84, 108, 18, 38 }, -- fortune teller
		{ 112, 192, -26, 46 }, -- shrine
		{ -70, 70, -98, -76 }, -- waiting rooms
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
		local pos = V(rng:NextNumber(EDGE.west + 8, EDGE.east - 8), 1.6, rng:NextNumber(EDGE.north + 8, EDGE.south - 8))
		if not blocked(pos) then
			count += 1
			local petal = P(petalFolder, "Petal", V(1, 0.2, 1.4), CFrame.new(pos) * CFrame.Angles(math.rad(20), rng:NextNumber(0, 6), 0), Color3.fromRGB(255, 170, 200), M.Neon, { CanCollide = false, CastShadow = false })
			Build.make("ParticleEmitter", { Color = ColorSequence.new(Color3.fromRGB(255, 222, 234)), LightEmission = 1, Size = NumberSequence.new(0.18), Lifetime = NumberRange.new(1, 1.6), Rate = 3, Speed = NumberRange.new(0.6, 1), SpreadAngle = Vector2.new(180, 180) }, petal)
			table.insert(refs.petals, petal)
		end
	end

	-- invisible walls just inside the hedge
	local midX, midZ = (EDGE.west + EDGE.east) / 2, (EDGE.north + EDGE.south) / 2
	local spanX, spanZ = EDGE.east - EDGE.west, EDGE.south - EDGE.north
	Build.boundary(lobby, V(spanX, 60, 1), V(midX, 30, EDGE.south - 1))
	Build.boundary(lobby, V(spanX, 60, 1), V(midX, 30, EDGE.north + 1))
	Build.boundary(lobby, V(1, 60, spanZ), V(EDGE.west + 1, 30, midZ))
	Build.boundary(lobby, V(1, 60, spanZ), V(EDGE.east - 1, 30, midZ))
	safe("map edge", buildEdge, lobby)
	safe("decorations", decorateLobby, lobby, refs, StoryData, Config)

	safe("lobby people", spawnPeople, lobby, refs, StoryData, Config)

	-- every "Sit" spot in the lobby, with where it is and how thick it is
	safe("seat list", function()
		local count = 0
		for _, seat in ipairs(lobby:GetDescendants()) do
			if seat:IsA("Seat") then
				local prompt = seat:FindFirstChildOfClass("ProximityPrompt")
				local isCushion = seat.Name == "CushionSeat" and seat.Parent and seat.Parent.Name == "Cushion"
				count += 1
				print(string.format("[MochiMoon] Sit prompt %d: %s at (%.1f, %.2f, %.1f), seat %.2f thick%s", count, prompt and prompt.ObjectText or seat.Name, seat.Position.X, seat.Position.Y, seat.Position.Z, seat.Size.Y,
					isCushion and (seat.Size.Y >= 0.6 and ", a puffy cushion" or "  TOO THIN") or (prompt and " (bench seat)" or " (chair: walk into it to sit)")))
			end
		end
	end)

	lobby:SetAttribute("CameraFocus", V(0, 10, 60))
	lobby:SetAttribute("SpawnPoint", SPAWN + V(0, 3, 0)) -- the title screen films around this spot
	refs.model = lobby
	refs.spawn = CFrame.lookAt(SPAWN + V(0, 3, 0), SPAWN + V(0, 3, -30))
	return refs
end

-- Koi swim in lazy loops just under the surface. When someone feeds them,
-- they turn toward the food, rise, splash, gulp, then drift away (about 5s).
function Lobby.feedKoi(refs, spot)
	refs.feedSpot = spot
	refs.feedStart = os.clock()
	refs.feedUntil = os.clock() + 5
	-- the pellets land and make little ripples
	local pellets = {}
	for k = 1, 6 do
		local pos = spot + Vector3.new(math.random(-12, 12) / 10, 0, math.random(-12, 12) / 10)
		local pellet = Build.part(refs.model, "KoiPellet", Vector3.one * 0.12, CFrame.new(pos + Vector3.new(0, 0.06, 0)), Color3.fromRGB(168, 112, 70), Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false, CanTouch = false })
		pellet.Shape = Enum.PartType.Ball
		table.insert(pellets, pellet)
		local ring = Build.part(refs.model, "Ripple", Vector3.new(0.05, 0.4, 0.4), CFrame.new(pos + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(235, 245, 250), Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 0.3 })
		ring.Shape = Enum.PartType.Cylinder
		game:GetService("TweenService"):Create(ring, TweenInfo.new(1.4), { Size = Vector3.new(0.05, 3, 3), Transparency = 1 }):Play()
		game:GetService("Debris"):AddItem(ring, 1.5)
	end
	task.delay(2.6, function()
		-- the koi reach the food: a splash and a gulp, the pellets are gone
		local splash = Build.part(refs.model, "Splash", Vector3.one * 0.2, CFrame.new(spot + Vector3.new(0, 0.1, 0)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1 })
		local emitter = Build.make("ParticleEmitter", {
			Color = ColorSequence.new(Color3.fromRGB(230, 244, 250)), Size = NumberSequence.new(0.16, 0.04),
			Transparency = NumberSequence.new(0.2, 1), Lifetime = NumberRange.new(0.4, 0.7), Rate = 0,
			Speed = NumberRange.new(3, 5), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, -18, 0),
		}, splash)
		emitter:Emit(24)
		game:GetService("Debris"):AddItem(splash, 1.5)
		for _, pellet in ipairs(pellets) do
			pellet:Destroy()
		end
	end)
	print("[MochiMoon] Koi feeding: pellets landed, koi on their way")
end

function Lobby.animateKoi(refs)
	task.spawn(function()
		local t = 0
		while refs.model.Parent do
			local dt = task.wait(0.05)
			t += dt
			local feeding = refs.feedUntil and os.clock() < refs.feedUntil
			local feedT = feeding and (os.clock() - refs.feedStart) or 0
			for index, fish in ipairs(refs.koi) do
				local angle = t * fish.speed + fish.phase
				local target
				local depth = -0.55
				if feeding and index <= 4 then
					-- turn and swim to the food, rise to the surface, then sink back
					target = refs.feedSpot + Vector3.new(math.cos(index * 1.7) * 0.9, 0, math.sin(index * 1.7) * 0.9)
					depth = (feedT > 1.8 and feedT < 3.6) and -0.12 or -0.45
				else
					target = refs.pondCenter + Vector3.new(math.cos(angle) * fish.radius, 0, math.sin(angle) * fish.radius * 0.6)
				end
				target = Vector3.new(target.X, refs.waterLevel + depth, target.Z)
				local current = fish.cf.Position
				local nextPos = current:Lerp(target, feeding and 0.05 or 0.06)
				local move = nextPos - current
				local look = fish.cf.LookVector
				if move.Magnitude > 0.005 then
					look = look:Lerp(move.Unit, 0.15)
				end
				fish.cf = CFrame.lookAt(nextPos, nextPos + Vector3.new(look.X, look.Y * 0.3, look.Z))
				local wag = math.sin(t * (feeding and 9 or 4) + fish.phase) * 0.35
				for _, piece in ipairs(fish.parts) do
					piece.part.CFrame = fish.cf * piece.offset
				end
				for _, piece in ipairs(fish.tail) do
					piece.part.CFrame = fish.cf * CFrame.new(0, 0, 0.95) * CFrame.Angles(0, wag, 0) * CFrame.new(0, 0, -0.95) * piece.offset
				end
			end
		end
	end)
end

return Lobby
