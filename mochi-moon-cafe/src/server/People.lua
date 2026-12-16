--[[
	People: the lobby characters (and later the café's).

	Each person is a normal R15 Roblox character, dressed from parts so they
	look like a real character: clothes, hair, a face, little accessories.
	If you put catalog IDs into Config.NPC_LOOKS, those are used instead
	(each slot you fill replaces the part-built version of that slot).

	They play Roblox's standard idle/walk animations, and each has an "Action"
	that the player's screen layers on top (see ClientUI, "Lobby people").
]]

local Players = game:GetService("Players")
local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua

local People = {}

local M = Enum.Material
local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

-- Roblox's own default R15 animations (free to use in any game)
People.ANIM = {
	idle = "rbxassetid://507766388",
	walk = "rbxassetid://507777826",
}

local EYE = Color3.fromRGB(58, 40, 50)
local BLUSH = Color3.fromRGB(240, 165, 178)

local function weld(part, target)
	Build.make("WeldConstraint", { Part0 = part, Part1 = target }, part)
end

-- a part stuck to a body part (offset is in that body part's space)
local function attach(model, target, name, size, offset, color, material, shape)
	if not target then
		return nil
	end
	local p = Build.part(model, name, size, target.CFrame * offset, color, material or M.SmoothPlastic, { Anchored = false, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, CastShadow = false, Shape = shape })
	weld(p, target)
	return p
end

-- a soft rounded blob (an ellipsoid) stuck to a body part
local function blob(model, target, name, size, offset, color, material)
	local p = attach(model, target, name, V(1, 1, 1), offset, color, material or M.SmoothPlastic)
	if p then
		p.Size = size
		Build.make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
	end
	return p
end

---------------------------------------------------------------------
-- Hair (all relative to the head size, so it fits any head)
---------------------------------------------------------------------

local function hairCap(model, head, color)
	local h = head.Size
	blob(model, head, "Hair", V(h.X * 1.1, h.Y * 0.72, h.Z * 1.12), CF(0, h.Y * 0.22, h.Z * 0.1), color)
end

local HAIR = {
	lowBun = function(model, head, color, accent)
		local h = head.Size
		hairCap(model, head, color)
		blob(model, head, "Fringe", V(h.X * 0.98, h.Y * 0.26, h.Z * 0.32), CF(0, h.Y * 0.4, -h.Z * 0.34) * A(rad(-12), 0, rad(3)), color)
		blob(model, head, "Bun", V(h.X * 0.5, h.Y * 0.46, h.Z * 0.42), CF(0, -h.Y * 0.12, h.Z * 0.6), color)
		if accent then -- small flower pin by the bun
			for i = 0, 4 do
				local a = i / 5 * math.pi * 2
				attach(model, head, "Petal", V(0.13, 0.13, 0.06), CF(h.X * 0.26 + math.cos(a) * 0.08, h.Y * 0.02 + math.sin(a) * 0.08, h.Z * 0.5) * A(0, rad(30), 0), accent, M.SmoothPlastic, Enum.PartType.Ball)
			end
			attach(model, head, "PinCentre", V(0.08, 0.08, 0.08), CF(h.X * 0.26, h.Y * 0.02, h.Z * 0.48), Color3.fromRGB(255, 225, 150), M.SmoothPlastic, Enum.PartType.Ball)
		end
	end,
	topBun = function(model, head, color)
		local h = head.Size
		hairCap(model, head, color)
		blob(model, head, "Fringe", V(h.X * 0.96, h.Y * 0.22, h.Z * 0.3), CF(0, h.Y * 0.42, -h.Z * 0.34) * A(rad(-14), 0, 0), color)
		blob(model, head, "Bun", V(h.X * 0.5, h.Y * 0.42, h.Z * 0.5), CF(0, h.Y * 0.62, h.Z * 0.1), color)
	end,
	messy = function(model, head, color)
		local h = head.Size
		hairCap(model, head, color)
		for i, t in ipairs({ { -0.28, 0.5, -0.32, 25, 10 }, { 0.05, 0.56, -0.36, -15, -8 }, { 0.3, 0.48, -0.28, 10, -20 }, { -0.1, 0.62, 0.05, 30, 15 }, { 0.22, 0.58, 0.2, -25, 5 } }) do
			blob(model, head, "Tuft" .. i, V(h.X * 0.34, h.Y * 0.24, h.Z * 0.42), CF(h.X * t[1], h.Y * t[2], h.Z * t[3]) * A(rad(t[4]), rad(t[5] * 2), rad(t[5])), color)
		end
	end,
	short = function(model, head, color)
		local h = head.Size
		blob(model, head, "Hair", V(h.X * 1.08, h.Y * 0.6, h.Z * 1.08), CF(0, h.Y * 0.28, h.Z * 0.08), color)
		blob(model, head, "Sides", V(h.X * 1.06, h.Y * 0.36, h.Z * 0.7), CF(0, h.Y * 0.06, h.Z * 0.22), color)
	end,
	ponytail = function(model, head, color)
		local h = head.Size
		hairCap(model, head, color)
		blob(model, head, "Fringe", V(h.X * 0.98, h.Y * 0.24, h.Z * 0.3), CF(h.X * 0.06, h.Y * 0.4, -h.Z * 0.34) * A(rad(-10), 0, rad(-6)), color)
		blob(model, head, "Tie", V(h.X * 0.26, h.Y * 0.24, h.Z * 0.24), CF(0, h.Y * 0.08, h.Z * 0.6), Color3.fromRGB(240, 200, 120))
		blob(model, head, "Tail", V(h.X * 0.36, h.Y * 0.95, h.Z * 0.3), CF(h.X * 0.04, -h.Y * 0.38, h.Z * 0.66) * A(rad(-12), 0, rad(4)), color)
		-- a few loose strands by the face
		blob(model, head, "Strand", V(h.X * 0.1, h.Y * 0.5, h.Z * 0.1), CF(-h.X * 0.47, h.Y * 0.05, -h.Z * 0.15), color)
	end,
}

---------------------------------------------------------------------
-- Faces (small parts on the front of the head)
---------------------------------------------------------------------

local function faceFolder(model, head)
	-- clear Roblox's own face first (decals, a face texture, expression controls) so only ours shows
	for _, child in ipairs(head:GetChildren()) do
		if child:IsA("Decal") or child:IsA("FaceControls") then
			child:Destroy()
		end
	end
	if head:IsA("MeshPart") then
		pcall(function()
			head.TextureID = ""
		end)
	end
	local folder = Build.make("Folder", { Name = "Face" }, model)
	return folder, head.Size
end

-- Face pieces sit just OUTSIDE the front of the head's box (the head's round surface is always
-- inside that box, so nothing pokes through and flickers). "front" lifts a piece one layer up
-- when it overlaps another piece (a shine on an eye, the second half of a smile).
local FACE_DEPTH = 0.02
local function feature(folder, head, name, size, x, y, color, rot, shape, front)
	local h = head.Size
	local layer = 0
	if front and front > 0 then
		layer = front >= 0.015 and 2 or 1
	end
	local z = -h.Z * 0.5 - 0.012 - FACE_DEPTH / 2 - layer * 0.014
	return attach(folder, head, name, V(size.X, size.Y, FACE_DEPTH), CF(x * h.X, y * h.Y, z) * A(0, 0, rad(rot or 0)), color or EYE, M.SmoothPlastic, shape)
end

-- blush is a solid colour (see-through parts on a face flicker)
local function cheek(head)
	return head.Color:Lerp(BLUSH, 0.55)
end

local FACES = {
	-- warm closed-eye smile (Fumiko). Two mouths: the client swaps them.
	gentle = function(model, head)
		local f = faceFolder(model, head)
		for _, side in ipairs({ -1, 1 }) do
			feature(f, head, "EyeArcA", V(0.11, 0.035, 0.05), side * 0.2 - 0.04, 0.06, EYE, 18)
			feature(f, head, "EyeArcB", V(0.11, 0.035, 0.05), side * 0.2 + 0.04, 0.06, EYE, -18, nil, 0.006)
			feature(f, head, "Cheek", V(0.16, 0.08, 0.04), side * 0.3, -0.06, cheek(head))
		end
		local smile = Build.make("Folder", { Name = "MouthSmile" }, f)
		feature(smile, head, "SmileL", V(0.13, 0.035, 0.05), -0.05, -0.17, EYE, -16)
		feature(smile, head, "SmileR", V(0.13, 0.035, 0.05), 0.05, -0.17, EYE, 16, nil, 0.006)
		local flat = Build.make("Folder", { Name = "MouthFlat" }, f)
		feature(flat, head, "Flat", V(0.16, 0.03, 0.05), 0, -0.17, EYE).Transparency = 1
	end,
	bright = function(model, head) -- big round eyes, little open mouth (Pip)
		local f = faceFolder(model, head)
		for _, side in ipairs({ -1, 1 }) do
			feature(f, head, "Eye", V(0.13, 0.17, 0.05), side * 0.19, 0.06, EYE, 0, Enum.PartType.Block)
			feature(f, head, "Shine", V(0.04, 0.04, 0.05), side * 0.19 + 0.03, 0.1, Color3.new(1, 1, 1), 0, nil, 0.02)
			feature(f, head, "Cheek", V(0.15, 0.08, 0.04), side * 0.31, -0.07, cheek(head))
		end
		feature(f, head, "Mouth", V(0.09, 0.07, 0.05), 0, -0.17, Color3.fromRGB(150, 70, 80))
	end,
	tired = function(model, head, skin) -- kind but tired (Mr. Sato)
		local f = faceFolder(model, head)
		local shade = skin and skin:Lerp(Color3.fromRGB(120, 90, 90), 0.35) or Color3.fromRGB(180, 140, 130)
		for _, side in ipairs({ -1, 1 }) do
			feature(f, head, "Eye", V(0.1, 0.07, 0.05), side * 0.19, 0.05, EYE)
			feature(f, head, "Lid", V(0.13, 0.03, 0.05), side * 0.19, 0.095, shade, side * -6, nil, 0.012)
			feature(f, head, "UnderEye", V(0.12, 0.025, 0.04), side * 0.19, -0.005, shade)
			feature(f, head, "Brow", V(0.14, 0.035, 0.05), side * 0.2, 0.17, Color3.fromRGB(170, 170, 170), side * 8)
		end
		feature(f, head, "Mouth", V(0.14, 0.03, 0.05), 0, -0.18, EYE, 2)
	end,
	cozy = function(model, head) -- happy closed eyes, rosy cheeks (Grandma Ume)
		local f = faceFolder(model, head)
		for _, side in ipairs({ -1, 1 }) do
			feature(f, head, "EyeArcA", V(0.1, 0.03, 0.05), side * 0.19 - 0.035, 0.05, EYE, 20)
			feature(f, head, "EyeArcB", V(0.1, 0.03, 0.05), side * 0.19 + 0.035, 0.05, EYE, -20, nil, 0.006)
			feature(f, head, "Cheek", V(0.17, 0.09, 0.04), side * 0.3, -0.07, cheek(head))
		end
		feature(f, head, "MouthL", V(0.08, 0.03, 0.05), -0.03, -0.18, EYE, -14)
		feature(f, head, "MouthR", V(0.08, 0.03, 0.05), 0.03, -0.18, EYE, 14, nil, 0.006)
	end,
	relaxed = function(model, head) -- half-lidded, small smile (Hina)
		local f = faceFolder(model, head)
		for _, side in ipairs({ -1, 1 }) do
			feature(f, head, "Eye", V(0.12, 0.09, 0.05), side * 0.19, 0.04, EYE)
			feature(f, head, "Lash", V(0.15, 0.03, 0.05), side * 0.2, 0.09, EYE, side * -8, nil, 0.012)
		end
		feature(f, head, "Mouth", V(0.11, 0.03, 0.05), 0.02, -0.17, EYE, -6)
	end,
	grin = function(model, head) -- friendly grin (Daichi)
		local f = faceFolder(model, head)
		for _, side in ipairs({ -1, 1 }) do
			feature(f, head, "Eye", V(0.11, 0.15, 0.05), side * 0.19, 0.06, EYE)
			feature(f, head, "Brow", V(0.14, 0.035, 0.05), side * 0.2, 0.18, EYE, side * -10)
		end
		feature(f, head, "Grin", V(0.24, 0.07, 0.05), 0, -0.17, Color3.fromRGB(255, 250, 245))
		feature(f, head, "GrinLine", V(0.26, 0.025, 0.05), 0, -0.135, EYE, 0, nil, 0.012)
	end,
	plain = function(model, head) -- (Kenji)
		local f = faceFolder(model, head)
		for _, side in ipairs({ -1, 1 }) do
			feature(f, head, "Eye", V(0.1, 0.13, 0.05), side * 0.19, 0.05, EYE)
		end
		feature(f, head, "Mouth", V(0.12, 0.03, 0.05), 0, -0.17, EYE)
	end,
}

---------------------------------------------------------------------
-- Clothes
---------------------------------------------------------------------

local function colorPart(model, name, color)
	local p = model:FindFirstChild(name)
	if p and p:IsA("BasePart") then
		p.Color = color
	end
end

-- look = { skin, top, sleeves ("long"/"short"), bottom, legs ("long"/"shorts"/"skirt"), shoes, socks }
local function colorBody(model, look)
	local bodyColors = model:FindFirstChildOfClass("BodyColors")
	if bodyColors then
		bodyColors:Destroy() -- so our colours stick
	end
	local skin = look.skin
	colorPart(model, "Head", skin)
	if look.top then
		colorPart(model, "UpperTorso", look.top)
		for _, side in ipairs({ "Left", "Right" }) do
			colorPart(model, side .. "UpperArm", look.sleeve or look.top)
			colorPart(model, side .. "LowerArm", (look.sleeves == "short") and skin or (look.sleeve or look.top))
			colorPart(model, side .. "Hand", skin)
		end
	end
	if look.bottom then
		colorPart(model, "LowerTorso", look.bottom)
		for _, side in ipairs({ "Left", "Right" }) do
			colorPart(model, side .. "UpperLeg", look.bottom)
			colorPart(model, side .. "LowerLeg", (look.legs == "shorts") and (look.socks or skin) or look.bottom)
			colorPart(model, side .. "Foot", look.shoes or Color3.fromRGB(90, 70, 60))
		end
	end
end

local function part(model, name)
	return model:FindFirstChild(name)
end

-- Outfit pieces. Each takes (model, look) and adds parts.
local PIECES = {}

PIECES.apron = function(model, look)
	local torso, hips = part(model, "UpperTorso"), part(model, "LowerTorso")
	if not torso then
		return
	end
	local s = torso.Size
	attach(model, torso, "ApronBib", V(s.X * 0.62, s.Y * 0.62, 0.08), CF(0, -s.Y * 0.12, -s.Z / 2 - 0.04), look.apron, M.Fabric)
	attach(model, torso, "ApronStrapL", V(0.12, s.Y * 0.5, 0.06), CF(-s.X * 0.26, s.Y * 0.22, -s.Z / 2 - 0.03) * A(0, 0, rad(-8)), look.apron, M.Fabric)
	attach(model, torso, "ApronStrapR", V(0.12, s.Y * 0.5, 0.06), CF(s.X * 0.26, s.Y * 0.22, -s.Z / 2 - 0.03) * A(0, 0, rad(8)), look.apron, M.Fabric)
	if hips then
		attach(model, hips, "ApronSkirt", V(hips.Size.X * 1.02, 1.9, 0.08), CF(0, -0.75, -hips.Size.Z / 2 - 0.06), look.apron, M.Fabric)
		attach(model, hips, "ApronTie", V(hips.Size.X * 1.06, 0.2, hips.Size.Z * 1.12), CF(0, hips.Size.Y * 0.3, 0), look.apron, M.Fabric)
		attach(model, hips, "ApronBow", V(0.5, 0.3, 0.15), CF(0, hips.Size.Y * 0.3, hips.Size.Z / 2 + 0.1), look.apron, M.Fabric)
		attach(model, hips, "ApronPocket", V(0.8, 0.45, 0.04), CF(0.2, -0.4, -hips.Size.Z / 2 - 0.12), Color3.fromRGB(255, 246, 238), M.Fabric)
	end
	-- a collar for the blouse
	attach(model, torso, "Collar", V(s.X * 0.5, 0.18, s.Z * 0.9), CF(0, s.Y * 0.47, -0.05), Color3.fromRGB(255, 250, 244), M.Fabric)
end

PIECES.sweater = function(model, look) -- oversized, a bit long
	local torso, hips = part(model, "UpperTorso"), part(model, "LowerTorso")
	if not torso then
		return
	end
	local s = torso.Size
	attach(model, torso, "SweaterBody", V(s.X * 1.12, s.Y * 1.02, s.Z * 1.18), CF(0, -0.02, 0), look.top, M.Fabric)
	if hips then
		attach(model, hips, "SweaterHem", V(hips.Size.X * 1.16, hips.Size.Y * 0.9, hips.Size.Z * 1.2), CF(0, hips.Size.Y * 0.1, 0), look.top:Lerp(Color3.new(0, 0, 0), 0.08), M.Fabric)
	end
	for _, side in ipairs({ "Left", "Right" }) do
		local arm = part(model, side .. "LowerArm")
		if arm then
			attach(model, arm, "Cuff", V(arm.Size.X * 1.25, 0.3, arm.Size.Z * 1.25), CF(0, -arm.Size.Y * 0.38, 0), look.top:Lerp(Color3.new(0, 0, 0), 0.08), M.Fabric)
		end
	end
	attach(model, torso, "Neckband", V(s.X * 0.55, 0.16, s.Z * 0.95), CF(0, s.Y * 0.5, 0), look.top:Lerp(Color3.new(0, 0, 0), 0.1), M.Fabric)
end

PIECES.jacket = function(model, look) -- plain dark jacket over a pale shirt
	local torso = part(model, "UpperTorso")
	if not torso then
		return
	end
	local s = torso.Size
	attach(model, torso, "ShirtFront", V(s.X * 0.22, s.Y * 0.9, 0.06), CF(0, 0, -s.Z / 2 - 0.02), look.inner, M.Fabric)
	attach(model, torso, "LapelL", V(0.14, s.Y * 0.55, 0.07), CF(-s.X * 0.14, s.Y * 0.18, -s.Z / 2 - 0.04) * A(0, 0, rad(-14)), look.top:Lerp(Color3.new(0, 0, 0), 0.25), M.Fabric)
	attach(model, torso, "LapelR", V(0.14, s.Y * 0.55, 0.07), CF(s.X * 0.14, s.Y * 0.18, -s.Z / 2 - 0.04) * A(0, 0, rad(14)), look.top:Lerp(Color3.new(0, 0, 0), 0.25), M.Fabric)
	attach(model, torso, "Pocket", V(0.4, 0.06, 0.06), CF(-s.X * 0.28, -s.Y * 0.2, -s.Z / 2 - 0.03), look.top:Lerp(Color3.new(0, 0, 0), 0.25), M.Fabric)
end

PIECES.cardigan = function(model, look) -- open cardigan over a pale top, little bell charm
	local torso = part(model, "UpperTorso")
	if not torso then
		return
	end
	local s = torso.Size
	attach(model, torso, "TopFront", V(s.X * 0.3, s.Y * 0.95, 0.06), CF(0, 0, -s.Z / 2 - 0.02), look.inner, M.Fabric)
	for i = 0, 2 do
		attach(model, torso, "Button", V(0.1, 0.1, 0.06), CF(-s.X * 0.2, s.Y * (0.25 - i * 0.25), -s.Z / 2 - 0.03), Color3.fromRGB(235, 220, 200), M.SmoothPlastic, Enum.PartType.Ball)
	end
	attach(model, torso, "BellCord", V(0.04, 0.45, 0.04), CF(s.X * 0.22, s.Y * 0.05, -s.Z / 2 - 0.04), Color3.fromRGB(200, 150, 160), M.Fabric)
	attach(model, torso, "Bell", V(0.18, 0.18, 0.18), CF(s.X * 0.22, -s.Y * 0.18, -s.Z / 2 - 0.08), Color3.fromRGB(220, 185, 110), M.Metal, Enum.PartType.Ball)
end

PIECES.longSkirt = function(model, look)
	local hips = part(model, "LowerTorso")
	local foot = part(model, "LeftFoot")
	if not hips or not foot then
		return
	end
	local top = hips.Position.Y + hips.Size.Y * 0.3
	local bottom = foot.Position.Y + foot.Size.Y * 0.9
	local height = top - bottom
	attach(model, hips, "SkirtTop", V(hips.Size.X * 1.08, height * 0.5, hips.Size.Z * 1.15), CF(0, hips.Size.Y * 0.3 - height * 0.25, 0), look.skirt, M.Fabric)
	attach(model, hips, "SkirtBottom", V(hips.Size.X * 1.22, height * 0.52, hips.Size.Z * 1.35), CF(0, hips.Size.Y * 0.3 - height * 0.74, 0), look.skirt, M.Fabric)
end

PIECES.hoodie = function(model, look)
	local torso, head = part(model, "UpperTorso"), part(model, "Head")
	if not torso then
		return
	end
	local s = torso.Size
	attach(model, torso, "Hood", V(s.X * 0.75, 0.55, 0.5), CF(0, s.Y * 0.42, s.Z / 2 + 0.12) * A(rad(-15), 0, 0), look.top:Lerp(Color3.new(0, 0, 0), 0.06), M.Fabric)
	attach(model, torso, "HoodiePocket", V(s.X * 0.6, s.Y * 0.3, 0.06), CF(0, -s.Y * 0.3, -s.Z / 2 - 0.03), look.top:Lerp(Color3.new(0, 0, 0), 0.08), M.Fabric)
	for _, side in ipairs({ -1, 1 }) do
		attach(model, torso, "String", V(0.05, s.Y * 0.35, 0.05), CF(side * 0.16, s.Y * 0.2, -s.Z / 2 - 0.05), Color3.fromRGB(250, 248, 245), M.Fabric)
	end
	local _ = head
end

PIECES.rolledJeans = function(model, look)
	for _, side in ipairs({ "Left", "Right" }) do
		local leg = part(model, side .. "LowerLeg")
		if leg then
			attach(model, leg, "Cuff", V(leg.Size.X * 1.18, 0.3, leg.Size.Z * 1.18), CF(0, -leg.Size.Y * 0.32, 0), look.bottom:Lerp(Color3.new(1, 1, 1), 0.25), M.Fabric)
		end
	end
end

PIECES.graphicTee = function(model, look) -- a faded print with no words (a moon and a little hill)
	local torso = part(model, "UpperTorso")
	if not torso then
		return
	end
	local s = torso.Size
	attach(model, torso, "PrintBack", V(s.X * 0.5, s.Y * 0.45, 0.04), CF(0, s.Y * 0.02, -s.Z / 2 - 0.02), look.print, M.Fabric)
	attach(model, torso, "PrintMoon", V(0.06, 0.32, 0.32), CF(s.X * 0.1, s.Y * 0.1, -s.Z / 2 - 0.05) * A(0, rad(90), 0), look.print2, M.Fabric, Enum.PartType.Cylinder)
	attach(model, torso, "PrintHill", V(s.X * 0.46, s.Y * 0.12, 0.05), CF(0, -s.Y * 0.12, -s.Z / 2 - 0.045), look.print2:Lerp(look.print, 0.5), M.Fabric)
end

PIECES.cargoShorts = function(model, look)
	for _, side in ipairs({ "Left", "Right" }) do
		local leg = part(model, side .. "UpperLeg")
		if leg then
			local x = (side == "Left") and -1 or 1
			attach(model, leg, "Pocket", V(0.08, leg.Size.Y * 0.35, leg.Size.Z * 0.6), CF(x * leg.Size.X / 2 + x * 0.04, -leg.Size.Y * 0.1, 0), look.bottom:Lerp(Color3.new(0, 0, 0), 0.15), M.Fabric)
		end
	end
end

PIECES.sneakers = function(model, look)
	for _, side in ipairs({ "Left", "Right" }) do
		local foot = part(model, side .. "Foot")
		if foot then
			attach(model, foot, "Sole", V(foot.Size.X * 1.06, 0.1, foot.Size.Z * 1.08), CF(0, -foot.Size.Y / 2 + 0.03, 0), look.sole or Color3.fromRGB(240, 238, 232), M.SmoothPlastic)
		end
	end
end

PIECES.lanternCharm = function(model, look) -- a belt with a little paper lantern hanging off it (Pip)
	local hips = part(model, "LowerTorso")
	if not hips then
		return
	end
	attach(model, hips, "Belt", V(hips.Size.X * 1.2, 0.18, hips.Size.Z * 1.22), CF(0, hips.Size.Y * 0.1, 0), Color3.fromRGB(110, 76, 58), M.Fabric)
	attach(model, hips, "CharmCord", V(0.04, 0.3, 0.04), CF(hips.Size.X * 0.55, -0.1, -0.1), Color3.fromRGB(110, 76, 58), M.Fabric)
	blob(model, hips, "CharmLantern", V(0.26, 0.32, 0.26), CF(hips.Size.X * 0.55, -0.38, -0.1), Color3.fromRGB(255, 226, 190), M.SmoothPlastic)
	attach(model, hips, "CharmCap", V(0.18, 0.05, 0.18), CF(hips.Size.X * 0.55, -0.22, -0.1), Color3.fromRGB(110, 76, 58), M.Wood)
end

PIECES.headband = function(model, look)
	local head = part(model, "Head")
	if head then
		local h = head.Size
		attach(model, head, "Headband", V(h.X * 1.1, h.Y * 0.16, h.Z * 1.12), CF(0, h.Y * 0.3, 0.02), look.headband, M.Fabric)
	end
end

PIECES.fishingCap = function(model, look) -- pushed back on the head
	local head = part(model, "Head")
	if head then
		local h = head.Size
		local tilt = CF(0, h.Y * 0.48, h.Z * 0.12) * A(rad(-20), 0, rad(-4))
		blob(model, head, "CapCrown", V(h.X * 1.08, h.Y * 0.42, h.Z * 1.08), tilt, look.cap, M.Fabric)
		attach(model, head, "CapBrim", V(h.X * 0.82, 0.07, h.Z * 0.5), tilt * CF(0, -h.Y * 0.08, -h.Z * 0.6) * A(rad(-8), 0, 0), look.cap:Lerp(Color3.new(0, 0, 0), 0.12), M.Fabric)
	end
end

PIECES.deliveryCap = function(model, look)
	local head = part(model, "Head")
	if head then
		local h = head.Size
		blob(model, head, "CapCrown", V(h.X * 1.08, h.Y * 0.45, h.Z * 1.08), CF(0, h.Y * 0.45, 0.02), look.cap, M.Fabric)
		attach(model, head, "CapBrim", V(h.X * 0.85, 0.07, h.Z * 0.5), CF(0, h.Y * 0.3, -h.Z * 0.62), look.cap, M.Fabric)
	end
end

---------------------------------------------------------------------
-- Things held in the hands
---------------------------------------------------------------------

local PROPS = {
	broom = function(model, hand)
		attach(model, hand, "BroomHandle", V(0.22, 5, 0.22), CF(0, -1.6, -0.2), Color3.fromRGB(170, 130, 90), M.Wood)
		attach(model, hand, "BroomHead", V(1.1, 0.9, 0.35), CF(0, -4.3, -0.2), Color3.fromRGB(205, 175, 110), M.Fabric)
	end,
	cloth = function(model, hand)
		attach(model, hand, "Cloth", V(0.7, 0.12, 0.6), CF(0, -0.2, -0.1), Color3.fromRGB(190, 210, 225), M.Fabric)
	end,
	jar = function(model, hand)
		attach(model, hand, "Jar", V(0.9, 0.9, 0.9), CF(0, -0.35, -0.5) * A(0, 0, rad(90)), Color3.fromRGB(225, 238, 240), M.Glass, Enum.PartType.Cylinder)
	end,
	foodBag = function(model, hand)
		attach(model, hand, "FoodBag", V(0.6, 0.8, 0.4), CF(0, -0.45, 0), Color3.fromRGB(240, 215, 165), M.Fabric)
	end,
	duster = function(model, hand)
		attach(model, hand, "DusterHandle", V(0.12, 1.2, 0.12), CF(0, -0.4, -0.2), Color3.fromRGB(150, 104, 74), M.Wood)
		blob(model, hand, "DusterTop", V(0.5, 0.6, 0.5), CF(0, -1.1, -0.2), Color3.fromRGB(240, 225, 215), M.Fabric)
	end,
}

---------------------------------------------------------------------
-- Making a person
---------------------------------------------------------------------

--[[
	spec = {
		id, name, ground (Vector3 on the floor), facing (Vector3 to look at),
		look = { skin, top, sleeve, sleeves, bottom, legs, shoes, socks, ... },
		hair = { "lowBun", color, accent }, face = "gentle", pieces = { "apron", ... },
		small = true (kids), prop = "broom", carry = true, action = "sweep", walker = true,
		catalog = Config.NPC_LOOKS[id]  (optional catalog IDs)
	}
]]
function People.spawn(parent, spec)
	local look = spec.look or {}
	local catalog = spec.catalog or {}
	local function has(slot)
		local v = catalog[slot]
		return v ~= nil and v ~= 0 and v ~= "" and not (type(v) == "table" and #v == 0)
	end

	local desc = Instance.new("HumanoidDescription")
	local skin = look.skin or Color3.fromRGB(234, 196, 170)
	for _, prop in ipairs({ "HeadColor", "LeftArmColor", "RightArmColor", "TorsoColor", "LeftLegColor", "RightLegColor" }) do
		desc[prop] = skin
	end
	if spec.small then -- children are a bit shorter
		desc.HeightScale = 0.82
		desc.WidthScale = 0.88
		desc.DepthScale = 0.88
		desc.HeadScale = 1.05
	end
	local plain = desc:Clone()
	if has("shirt") then
		desc.Shirt = catalog.shirt
	end
	if has("pants") then
		desc.Pants = catalog.pants
	end
	if has("face") then
		desc.Face = catalog.face
	end
	if has("hair") then
		desc.HairAccessory = tostring(catalog.hair)
	end
	if has("accessories") then
		local ids = {}
		for _, id in ipairs(catalog.accessories) do
			table.insert(ids, tostring(id))
		end
		desc.HatAccessory = table.concat(ids, ",")
	end

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		-- a catalog ID didn't load: fall back to the part-built look
		warn("[MochiMoon] Couldn't load the catalog items for " .. tostring(spec.name) .. ", using the built look:", model)
		catalog = {}
		ok, model = pcall(function()
			return Players:CreateHumanoidModelFromDescription(plain, Enum.HumanoidRigType.R15)
		end)
		if not ok or not model then
			warn("[MochiMoon] Couldn't make NPC " .. tostring(spec.name) .. ":", model)
			return nil
		end
	end
	model.Name = spec.name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = 7
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")

	-- Stand exactly on the floor: measure where the feet really are, then move the whole body
	model:PivotTo(CFrame.lookAt(spec.ground + V(0, 5, 0), V(spec.facing.X, spec.ground.Y + 5, spec.facing.Z)))
	local lowest = math.huge
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and (p.Name:find("Foot") or p.Name:find("Leg")) then
			lowest = math.min(lowest, p.Position.Y - p.Size.Y / 2)
		end
	end
	if lowest < math.huge then
		model:PivotTo(model:GetPivot() + V(0, spec.ground.Y - lowest, 0))
		-- the Humanoid needs to know its leg length too (for walking people)
		humanoid.HipHeight = (root.Position.Y - root.Size.Y / 2) - spec.ground.Y
	end
	root.Anchored = not spec.walker

	-- Colours + part-built clothes, hair and face (skipped for any slot you gave a catalog ID)
	colorBody(model, {
		skin = skin,
		top = not has("shirt") and look.top or nil,
		sleeve = look.sleeve,
		sleeves = look.sleeves,
		bottom = not has("pants") and look.bottom or nil,
		legs = look.legs,
		shoes = look.shoes,
		socks = look.socks,
	})
	for _, pieceName in ipairs(spec.pieces or {}) do
		local builder = PIECES[pieceName]
		local isTop = pieceName == "apron" or pieceName == "sweater" or pieceName == "jacket" or pieceName == "cardigan" or pieceName == "hoodie" or pieceName == "graphicTee"
		local isBottom = pieceName == "longSkirt" or pieceName == "rolledJeans" or pieceName == "cargoShorts"
		if builder and not (isTop and has("shirt")) and not (isBottom and has("pants")) then
			builder(model, look)
		end
	end
	if head and spec.hair and not has("hair") and HAIR[spec.hair[1]] then
		HAIR[spec.hair[1]](model, head, spec.hair[2], spec.hair[3])
	end
	if head and spec.face and not has("face") and FACES[spec.face] then
		FACES[spec.face](model, head, skin)
	end
	if spec.prop and PROPS[spec.prop] then
		PROPS[spec.prop](model, model:FindFirstChild("RightHand"))
	end
	local torso = model:FindFirstChild("UpperTorso")
	if spec.carry and torso then
		attach(model, torso, "DeliveryBox", V(1.6, 1, 1.1), CF(0, -0.4, -1.05), Color3.fromRGB(205, 165, 120), M.Cardboard)
		attach(model, torso, "BoxRibbon", V(1.62, 0.15, 1.12), CF(0, -0.15, -1.05), Color3.fromRGB(220, 150, 165), M.Fabric)
	end
	model.Parent = parent

	model:SetAttribute("Action", spec.action or "idle")
	model:SetAttribute("Person", spec.id)

	-- Roblox's standard idle animation, so they breathe and shift their weight
	local animator = humanoid:FindFirstChildOfClass("Animator") or Build.make("Animator", {}, humanoid)
	local walkTrack
	pcall(function()
		local idleTrack = animator:LoadAnimation(Build.make("Animation", { AnimationId = People.ANIM.idle }))
		idleTrack.Looped = true
		idleTrack.Priority = Enum.AnimationPriority.Idle
		idleTrack:Play(0.3)
		if spec.walker then
			walkTrack = animator:LoadAnimation(Build.make("Animation", { AnimationId = People.ANIM.walk }))
			walkTrack.Looped = true
			walkTrack.Priority = Enum.AnimationPriority.Movement
		end
	end)

	local prompt = Build.prompt(root, "Talk", spec.name, 0, 10)
	prompt.UIOffset = Vector2.new(0, 60)
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton

	return { model = model, humanoid = humanoid, root = root, prompt = prompt, walkTrack = walkTrack, spec = spec }
end
-- Walk between points at a relaxed pace, pausing at each one.
-- Stops when someone talks to them (person.busy = true).
function People.wander(person, points, pause)
	task.spawn(function()
		local index = 1
		while person.model.Parent do
			if person.busy then
				task.wait(0.5)
			else
				local target = points[index]
				index = index % #points + 1
				if person.walkTrack then
					person.walkTrack:Play(0.25)
					person.walkTrack:AdjustSpeed(person.humanoid.WalkSpeed / 12)
				end
				person.humanoid:MoveTo(target)
				local reached = false
				local conn = person.humanoid.MoveToFinished:Connect(function()
					reached = true
				end)
				local start = os.clock()
				while not reached and os.clock() - start < 20 and not person.busy do
					task.wait(0.2)
				end
				conn:Disconnect()
				if person.busy then
					person.humanoid:MoveTo(person.root.Position)
				end
				if person.walkTrack then
					person.walkTrack:Stop(0.35)
				end
				task.wait(pause or 4)
			end
		end
	end)
end

-- Turn smoothly to look at a player while talking
function People.faceTowards(person, position)
	if not person.root then
		return
	end
	local from = person.root.Position
	local look = Vector3.new(position.X, from.Y, position.Z)
	if (look - from).Magnitude < 0.1 then
		return
	end
	if person.root.Anchored then
		local goal = CFrame.lookAt(from, look)
		task.spawn(function()
			local start = person.root.CFrame
			for i = 1, 12 do
				local a = i / 12
				a = a * a * (3 - 2 * a)
				person.root.CFrame = start:Lerp(goal, a)
				task.wait(1 / 30)
			end
		end)
	else
		person.humanoid:MoveTo(from + (look - from).Unit * 0.1)
	end
end

return People
