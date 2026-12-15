--[[
	Lobby
	Builds "Sakura Street": the Japan-themed lobby where you wait for friends.
	There are 4 little party cafés (for 2, 3, 4 and 5 players).
	Walk into one to join it.
]]

local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua

local Lobby = {}

local M = Enum.Material
local P = Build.part
local V = Vector3.new

local PINK = Color3.fromRGB(255, 205, 220)
local CREAM = Color3.fromRGB(255, 246, 235)
local WOOD = Color3.fromRGB(150, 105, 80)
local DARK_WOOD = Color3.fromRGB(100, 70, 55)
local STONE = Color3.fromRGB(215, 205, 195)
local TEXT = Color3.fromRGB(190, 85, 125)

local HUT_SIZES = { 2, 3, 4, 5 }

local function buildTerrain()
	local terrain = workspace.Terrain
	terrain:FillBlock(CFrame.new(0, -6, 0), V(420, 12, 420), M.Grass)
	-- pond
	terrain:FillBlock(CFrame.new(-75, -2, 30), V(44, 4, 34), M.Water)
	terrain:FillBlock(CFrame.new(-75, -4.5, 30), V(44, 1, 34), M.Sand)
	-- mountains in the distance
	for i, x in ipairs({ -170, -40, 90, 200 }) do
		local radius = 95 + (i % 2) * 25
		local center = V(x, -40, -290)
		terrain:FillBall(center, radius, M.Rock)
		terrain:FillBall(center + V(0, radius * 0.72, 0), radius * 0.38, M.Snow)
	end
end

local function buildHut(parent, center, capacity)
	local hut = Build.make("Model", { Name = "PartyCafe_" .. capacity }, parent)
	local c = center

	P(hut, "Floor", V(18, 1, 14), c + V(0, 0.1, 0), Color3.fromRGB(200, 150, 115), M.WoodPlanks)
	P(hut, "BackWall", V(18, 11, 1), c + V(0, 5.6, -6.5), PINK, M.Plaster)
	P(hut, "SideWallL", V(1, 11, 14), c + V(-8.5, 5.6, 0), PINK, M.Plaster)
	P(hut, "SideWallR", V(1, 11, 14), c + V(8.5, 5.6, 0), PINK, M.Plaster)
	P(hut, "PillarL", V(3, 8, 1), c + V(-7.5, 4.6, 6.5), PINK, M.Plaster)
	P(hut, "PillarR", V(3, 8, 1), c + V(7.5, 4.6, 6.5), PINK, M.Plaster)
	local lintel = P(hut, "Lintel", V(18, 3, 1), c + V(0, 10.1, 6.5), CREAM, M.Wood)
	Build.sign(lintel, "🌸 Café for " .. capacity .. " 🌸", Enum.NormalId.Back, { font = Enum.Font.Kalam, color = TEXT })

	-- roof
	P(hut, "Roof", V(21, 1, 17), c + V(0, 12, 0), DARK_WOOD, M.WoodPlanks)
	P(hut, "RoofTop", V(15, 1, 11), c + V(0, 13, 0), DARK_WOOD, M.WoodPlanks)
	P(hut, "Ridge", V(16, 0.6, 1.2), c + V(0, 13.8, 0), Color3.fromRGB(70, 50, 40), M.Wood)

	-- noren curtains
	for i = -1, 1 do
		local panel = P(hut, "Noren", V(3.9, 2.4, 0.08), c + V(i * 4, 7.4, 7.05), Color3.fromRGB(255, 170, 195), M.Fabric, { CanCollide = false })
		Build.sign(panel, ({ "カ", "フ", "ェ" })[i + 2], Enum.NormalId.Back, { color = Color3.new(1, 1, 1) })
	end

	-- inside: a rug, a table and chairs, a lamp
	local rug = P(hut, "Rug", V(13, 0.1, 9), c + V(0, 0.65, 0), Color3.fromRGB(255, 230, 238), M.Fabric)
	Build.sign(rug, "♡ wait here for friends ♡", Enum.NormalId.Top, { color = TEXT })
	Build.roundTable(hut, c + V(0, 0.6, -2))
	for side = -1, 1, 2 do
		local pos = c + V(3.6 * side, 0.6, -2)
		Build.chair(hut, CFrame.lookAt(pos, c + V(0, 0.6, -2)), side < 0 and Color3.fromRGB(255, 225, 140) or Color3.fromRGB(175, 210, 255))
	end
	local lamp = Build.ball(hut, "Lamp", 1.2, c + V(0, 9.5, 0), Color3.fromRGB(255, 235, 205), M.Neon, { CanCollide = false })
	Build.light(lamp, 1, 18, Color3.fromRGB(255, 214, 170), true)
	Build.paperLantern(hut, c + V(-9.6, 8.6, 7.6))
	Build.paperLantern(hut, c + V(9.6, 8.6, 7.6))

	-- invisible zone: standing in here = you joined
	local zone = P(hut, "Zone", V(15, 9, 12), c + V(0, 5, 0.5), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local status = Build.label(lintel, "0/" .. capacity .. " players", 6, 260, 56)

	return { capacity = capacity, zone = zone, status = status, model = hut }
end

function Lobby.build()
	local old = workspace:FindFirstChild("SakuraLobby")
	if old then
		old:Destroy()
	end
	local lobby = Build.make("Model", { Name = "SakuraLobby" }, workspace)
	buildTerrain()

	-- Spawn: a round stone platform
	Build.cylinder(lobby, "SpawnCircle", 0.6, 30, V(0, -0.3, 95), STONE, M.Slate)
	Build.cylinder(lobby, "SpawnInner", 0.62, 22, V(0, -0.3, 95), Color3.fromRGB(235, 222, 210), M.Marble)
	Build.make("SpawnLocation", {
		Name = "LobbySpawn",
		Size = V(10, 1, 10),
		Position = V(0, -0.2, 95),
		Anchored = true,
		Neutral = true,
		Transparency = 1,
		CanCollide = false,
		Duration = 0,
	}, lobby)

	local welcome = P(lobby, "WelcomeSign", V(14, 4, 0.5), V(-17, 5, 82), CREAM, M.Wood)
	Build.sign(welcome, "🌸 Sakura Street 🌸\nwalk into a café to play with friends!", Enum.NormalId.Back, { font = Enum.Font.Kalam, color = TEXT })
	for _, x in ipairs({ -23.6, -10.4 }) do
		P(lobby, "SignPost", V(0.6, 7, 0.6), V(x, 3.5, 82), DARK_WOOD, M.Wood)
	end

	-- Stone path north + a path past the cafés
	local path = Build.make("Model", { Name = "Path" }, lobby)
	for z = 80, -36, -4.5 do
		P(path, "Stone", V(8, 0.4, 3.6), V(((z * 3) % 5 - 2) * 0.15, 0.1, z), Color3.fromRGB(200, 192, 185), M.Slate)
	end
	for x = -64, 64, 4.5 do
		P(path, "Stone", V(3.6, 0.4, 8), V(x, 0.1, -34), Color3.fromRGB(200, 192, 185), M.Slate)
	end

	Build.torii(lobby, V(0, 0, 64), 14, 16)
	Build.torii(lobby, V(0, 0, 18), 12, 13)

	-- Central plaza with a giant sakura tree
	Build.cylinder(lobby, "Plaza", 0.5, 34, V(0, -0.25, -6), STONE, M.Slate)
	Build.sakuraTree(lobby, V(0, 0, -6), 1.9, 7)

	-- Sakura trees everywhere
	local treeSpots = {
		V(-26, 0, 42), V(26, 0, 46), V(-30, 0, 78), V(30, 0, 82), V(-42, 0, 4), V(42, 0, 0),
		V(-95, 0, -10), V(95, 0, -20), V(-100, 0, 70), V(90, 0, 70), V(-40, 0, -80), V(0, 0, -85),
		V(40, 0, -80), V(65, 0, 25), V(-48, 0, 58), V(120, 0, 40), V(-125, 0, 20), V(75, 0, -65), V(-80, 0, -60),
	}
	for i, pos in ipairs(treeSpots) do
		Build.sakuraTree(lobby, pos, 1 + (i % 4) * 0.15, i * 17)
	end

	-- Stone lanterns along the path
	for _, z in ipairs({ 54, 34, 8, -20 }) do
		Build.stoneLantern(lobby, V(-7.5, 0, z))
		Build.stoneLantern(lobby, V(7.5, 0, z))
	end

	-- Red bridge over the pond
	local bridgeColor = Color3.fromRGB(200, 60, 50)
	P(lobby, "BridgeDeck", V(6, 0.6, 42), V(-75, 0.9, 30), Color3.fromRGB(140, 95, 70), M.WoodPlanks)
	for _, dx in ipairs({ -3, 3 }) do
		P(lobby, "BridgeRail", V(0.4, 0.4, 42), V(-75 + dx, 3.2, 30), bridgeColor)
		for z = 10, 50, 5 do
			P(lobby, "BridgePost", V(0.5, 2.6, 0.5), V(-75 + dx, 2.1, z), bridgeColor)
		end
	end

	-- The party cafés
	local huts = {}
	for i, capacity in ipairs(HUT_SIZES) do
		local x = -54 + (i - 1) * 36
		table.insert(huts, buildHut(lobby, V(x, 0, -50), capacity))
	end

	-- Invisible walls around the lobby
	Build.boundary(lobby, V(320, 60, 1), V(0, 30, 140))
	Build.boundary(lobby, V(320, 60, 1), V(0, 30, -140))
	Build.boundary(lobby, V(1, 60, 280), V(-160, 30, 0))
	Build.boundary(lobby, V(1, 60, 280), V(160, 30, 0))

	lobby:SetAttribute("CameraFocus", V(0, 12, 10))

	return {
		model = lobby,
		huts = huts,
		spawn = CFrame.lookAt(V(0, 3, 95), V(0, 3, 60)),
	}
end

return Lobby
