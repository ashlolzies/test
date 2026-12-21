--[[
	People: every character in the game (lobby people, Theo, Milo, customers).

	Each person is a normal R15 Roblox character with a classic Roblox face
	(from the FACES list below) and clothes built from parts. Paste catalog
	IDs into FACES and OUTFITS to use real Roblox items instead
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

-- The size of the head you SEE. Every NPC has a classic Roblox head: its part is
-- 2 wide but the round head mesh is only about 1.25 x the part's height each way.
-- (Using the part size made hair and hats twice too wide: flat discs and spikes.)
local function headSize(head)
	if head:GetAttribute("ClassicHead") then
		local k = head.Size.Y * 1.2
		return V(k, k, k)
	end
	return head.Size
end

local function hairCap(model, head, color)
	local h = headSize(head)
	blob(model, head, "Hair", V(h.X * 1.1, h.Y * 0.72, h.Z * 1.12), CF(0, h.Y * 0.22, h.Z * 0.1), color)
end

local HAIR = {
	lowBun = function(model, head, color, accent)
		local h = headSize(head)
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
		local h = headSize(head)
		hairCap(model, head, color)
		blob(model, head, "Fringe", V(h.X * 0.96, h.Y * 0.22, h.Z * 0.3), CF(0, h.Y * 0.42, -h.Z * 0.34) * A(rad(-14), 0, 0), color)
		blob(model, head, "Bun", V(h.X * 0.5, h.Y * 0.42, h.Z * 0.5), CF(0, h.Y * 0.62, h.Z * 0.1), color)
	end,
	messy = function(model, head, color)
		local h = headSize(head)
		hairCap(model, head, color)
		for i, t in ipairs({ { -0.28, 0.5, -0.32, 25, 10 }, { 0.05, 0.56, -0.36, -15, -8 }, { 0.3, 0.48, -0.28, 10, -20 }, { -0.1, 0.62, 0.05, 30, 15 }, { 0.22, 0.58, 0.2, -25, 5 } }) do
			blob(model, head, "Tuft" .. i, V(h.X * 0.34, h.Y * 0.24, h.Z * 0.42), CF(h.X * t[1], h.Y * t[2], h.Z * t[3]) * A(rad(t[4]), rad(t[5] * 2), rad(t[5])), color)
		end
	end,
	short = function(model, head, color)
		local h = headSize(head)
		blob(model, head, "Hair", V(h.X * 1.08, h.Y * 0.6, h.Z * 1.08), CF(0, h.Y * 0.28, h.Z * 0.08), color)
		blob(model, head, "Sides", V(h.X * 1.06, h.Y * 0.36, h.Z * 0.7), CF(0, h.Y * 0.06, h.Z * 0.22), color)
	end,
	ponytail = function(model, head, color)
		local h = headSize(head)
		hairCap(model, head, color)
		blob(model, head, "Fringe", V(h.X * 0.98, h.Y * 0.24, h.Z * 0.3), CF(h.X * 0.06, h.Y * 0.4, -h.Z * 0.34) * A(rad(-10), 0, rad(-6)), color)
		blob(model, head, "Tie", V(h.X * 0.26, h.Y * 0.24, h.Z * 0.24), CF(0, h.Y * 0.08, h.Z * 0.6), Color3.fromRGB(240, 200, 120))
		blob(model, head, "Tail", V(h.X * 0.36, h.Y * 0.95, h.Z * 0.3), CF(h.X * 0.04, -h.Y * 0.38, h.Z * 0.66) * A(rad(-12), 0, rad(4)), color)
		-- a few loose strands by the face
		blob(model, head, "Strand", V(h.X * 0.1, h.Y * 0.5, h.Z * 0.1), CF(-h.X * 0.47, h.Y * 0.05, -h.Z * 0.15), color)
	end,
}

---------------------------------------------------------------------
-- FACES: one classic Roblox face per person (no face parts are built in code).
-- Paste a catalog face ID (the number in roblox.com/catalog/<ID>/...) into "face".
-- "talk" is optional: a second face to swap to while they speak.
-- Empty = Roblox's default face. "mood" says which kind of face to pick.
---------------------------------------------------------------------

People.FACES = {
	theo = { face = "", talk = "", mood = "warm, polite smile, slightly too still" },
	fumiko = { face = "", talk = "", mood = "cheerful open smile" },
	pip = { face = "", talk = "", mood = "sleepy or cheeky grin" },
	sato = { face = "", talk = "", mood = "stern, thin mouth, neutral" },
	ume = { face = "", talk = "", mood = "gentle closed-eye smile" },
	hina = { face = "", talk = "", mood = "shy small smile" },
	daichi = { face = "", talk = "", mood = "confident smirk" },
	kenji = { face = "", talk = "", mood = "plain, friendly, a bit bored" },
	milo = { face = "", talk = "", mood = "tired and worried" },
	hooded = { face = "", talk = "", mood = "blank neutral" },
	redHerring = { face = "", talk = "", mood = "wide-eyed, unsettling neutral" },
	madame = { face = "", talk = "", mood = "knowing half-smile (the fortune teller)" },
	-- wandering lobby people
	walkerA = { face = "", talk = "", mood = "content, humming" },
	walkerB = { face = "", talk = "", mood = "busy, looking at a list" },
	-- café customers (by name)
	Hana = { face = "", talk = "", mood = "sweet smile" },
	Ren = { face = "", talk = "", mood = "sleepy" },
	Yuki = { face = "", talk = "", mood = "polite smile" },
	Sora = { face = "", talk = "", mood = "big grin" },
	Mei = { face = "", talk = "", mood = "shy" },
	Kai = { face = "", talk = "", mood = "cool, smirk" },
	Momo = { face = "", talk = "", mood = "excited" },
	Riku = { face = "", talk = "", mood = "tired student" },
	Aoi = { face = "", talk = "", mood = "calm" },
	Nana = { face = "", talk = "", mood = "chatty smile" },
	Haru = { face = "", talk = "", mood = "grumpy" },
	Koko = { face = "", talk = "", mood = "dreamy" },
	Ichika = { face = "", talk = "", mood = "nervous, keeps glancing at the door (story customer)" },
}

---------------------------------------------------------------------
-- OUTFITS: catalog IDs for each person (leave "" to use the built look).
-- shirt / pants = classic clothing IDs, hair = a hair accessory ID,
-- accessories = a list of hat/accessory IDs.
---------------------------------------------------------------------

People.OUTFITS = {
	theo = { shirt = "", pants = "", hair = "", accessories = {} },
	fumiko = { shirt = "", pants = "", hair = "", accessories = {} },
	pip = { shirt = "", pants = "", hair = "", accessories = {} },
	sato = { shirt = "", pants = "", hair = "", accessories = {} },
	ume = { shirt = "", pants = "", hair = "", accessories = {} },
	hina = { shirt = "", pants = "", hair = "", accessories = {} },
	daichi = { shirt = "", pants = "", hair = "", accessories = {} },
	kenji = { shirt = "", pants = "", hair = "", accessories = {} },
	milo = { shirt = "", pants = "", hair = "", accessories = {} },
	madame = { shirt = "", pants = "", hair = "", accessories = {} },
	walkerA = { shirt = "", pants = "", hair = "", accessories = {} },
	walkerB = { shirt = "", pants = "", hair = "", accessories = {} },
	customer = { shirt = "", pants = "", hair = "", accessories = {} }, -- used for every customer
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
	attach(model, torso, "ApronBib", V(s.X * 0.62, s.Y * 0.62, 0.08), CF(0, -s.Y * 0.12, -s.Z / 2 - 0.04), look.apron, M.SmoothPlastic)
	attach(model, torso, "ApronStrapL", V(0.12, s.Y * 0.5, 0.06), CF(-s.X * 0.26, s.Y * 0.22, -s.Z / 2 - 0.03) * A(0, 0, rad(-8)), look.apron, M.SmoothPlastic)
	attach(model, torso, "ApronStrapR", V(0.12, s.Y * 0.5, 0.06), CF(s.X * 0.26, s.Y * 0.22, -s.Z / 2 - 0.03) * A(0, 0, rad(8)), look.apron, M.SmoothPlastic)
	if hips then
		attach(model, hips, "ApronSkirt", V(hips.Size.X * 1.02, 1.9, 0.08), CF(0, -0.75, -hips.Size.Z / 2 - 0.06), look.apron, M.SmoothPlastic)
		attach(model, hips, "ApronTie", V(hips.Size.X * 1.06, 0.2, hips.Size.Z * 1.12), CF(0, hips.Size.Y * 0.3, 0), look.apron, M.SmoothPlastic)
		attach(model, hips, "ApronBow", V(0.5, 0.3, 0.15), CF(0, hips.Size.Y * 0.3, hips.Size.Z / 2 + 0.1), look.apron, M.SmoothPlastic)
		attach(model, hips, "ApronPocket", V(0.8, 0.45, 0.04), CF(0.2, -0.4, -hips.Size.Z / 2 - 0.12), Color3.fromRGB(255, 246, 238), M.SmoothPlastic)
	end
	-- a collar for the blouse
	attach(model, torso, "Collar", V(s.X * 0.5, 0.18, s.Z * 0.9), CF(0, s.Y * 0.47, -0.05), Color3.fromRGB(255, 250, 244), M.SmoothPlastic)
end

PIECES.sweater = function(model, look) -- oversized, a bit long
	local torso, hips = part(model, "UpperTorso"), part(model, "LowerTorso")
	if not torso then
		return
	end
	local s = torso.Size
	attach(model, torso, "SweaterBody", V(s.X * 1.12, s.Y * 1.02, s.Z * 1.18), CF(0, -0.02, 0), look.top, M.SmoothPlastic)
	if hips then
		attach(model, hips, "SweaterHem", V(hips.Size.X * 1.16, hips.Size.Y * 0.9, hips.Size.Z * 1.2), CF(0, hips.Size.Y * 0.1, 0), look.top:Lerp(Color3.new(0, 0, 0), 0.08), M.SmoothPlastic)
	end
	for _, side in ipairs({ "Left", "Right" }) do
		local arm = part(model, side .. "LowerArm")
		if arm then
			attach(model, arm, "Cuff", V(arm.Size.X * 1.25, 0.3, arm.Size.Z * 1.25), CF(0, -arm.Size.Y * 0.38, 0), look.top:Lerp(Color3.new(0, 0, 0), 0.08), M.SmoothPlastic)
		end
	end
	attach(model, torso, "Neckband", V(s.X * 0.55, 0.16, s.Z * 0.95), CF(0, s.Y * 0.5, 0), look.top:Lerp(Color3.new(0, 0, 0), 0.1), M.SmoothPlastic)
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
	attach(model, torso, "Hood", V(s.X * 0.75, 0.55, 0.5), CF(0, s.Y * 0.42, s.Z / 2 + 0.12) * A(rad(-15), 0, 0), look.top:Lerp(Color3.new(0, 0, 0), 0.06), M.SmoothPlastic)
	attach(model, torso, "HoodiePocket", V(s.X * 0.6, s.Y * 0.3, 0.06), CF(0, -s.Y * 0.3, -s.Z / 2 - 0.03), look.top:Lerp(Color3.new(0, 0, 0), 0.08), M.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		attach(model, torso, "String", V(0.05, s.Y * 0.35, 0.05), CF(side * 0.16, s.Y * 0.2, -s.Z / 2 - 0.05), Color3.fromRGB(250, 248, 245), M.SmoothPlastic)
	end
	local _ = head
end

PIECES.rolledJeans = function(model, look)
	for _, side in ipairs({ "Left", "Right" }) do
		local leg = part(model, side .. "LowerLeg")
		if leg then
			attach(model, leg, "Cuff", V(leg.Size.X * 1.18, 0.3, leg.Size.Z * 1.18), CF(0, -leg.Size.Y * 0.32, 0), look.bottom:Lerp(Color3.new(1, 1, 1), 0.25), M.SmoothPlastic)
		end
	end
end

PIECES.graphicTee = function(model, look) -- a faded print with no words (a moon and a little hill)
	local torso = part(model, "UpperTorso")
	if not torso then
		return
	end
	local s = torso.Size
	attach(model, torso, "PrintBack", V(s.X * 0.5, s.Y * 0.45, 0.04), CF(0, s.Y * 0.02, -s.Z / 2 - 0.02), look.print, M.SmoothPlastic)
	attach(model, torso, "PrintMoon", V(0.06, 0.32, 0.32), CF(s.X * 0.1, s.Y * 0.1, -s.Z / 2 - 0.05) * A(0, rad(90), 0), look.print2, M.SmoothPlastic, Enum.PartType.Cylinder)
	attach(model, torso, "PrintHill", V(s.X * 0.46, s.Y * 0.12, 0.05), CF(0, -s.Y * 0.12, -s.Z / 2 - 0.045), look.print2:Lerp(look.print, 0.5), M.SmoothPlastic)
end

PIECES.cargoShorts = function(model, look)
	for _, side in ipairs({ "Left", "Right" }) do
		local leg = part(model, side .. "UpperLeg")
		if leg then
			local x = (side == "Left") and -1 or 1
			attach(model, leg, "Pocket", V(0.08, leg.Size.Y * 0.35, leg.Size.Z * 0.6), CF(x * leg.Size.X / 2 + x * 0.04, -leg.Size.Y * 0.1, 0), look.bottom:Lerp(Color3.new(0, 0, 0), 0.15), M.SmoothPlastic)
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
	attach(model, hips, "Belt", V(hips.Size.X * 1.2, 0.18, hips.Size.Z * 1.22), CF(0, hips.Size.Y * 0.1, 0), Color3.fromRGB(110, 76, 58), M.SmoothPlastic)
	attach(model, hips, "CharmCord", V(0.04, 0.3, 0.04), CF(hips.Size.X * 0.55, -0.1, -0.1), Color3.fromRGB(110, 76, 58), M.SmoothPlastic)
	blob(model, hips, "CharmLantern", V(0.26, 0.32, 0.26), CF(hips.Size.X * 0.55, -0.38, -0.1), Color3.fromRGB(255, 226, 190), M.SmoothPlastic)
	attach(model, hips, "CharmCap", V(0.18, 0.05, 0.18), CF(hips.Size.X * 0.55, -0.22, -0.1), Color3.fromRGB(110, 76, 58), M.Wood)
end

PIECES.headband = function(model, look)
	local head = part(model, "Head")
	if head then
		local h = headSize(head)
		attach(model, head, "Headband", V(h.X * 1.1, h.Y * 0.16, h.Z * 1.12), CF(0, h.Y * 0.3, 0.02), look.headband, M.SmoothPlastic)
	end
end

PIECES.fishingCap = function(model, look) -- pushed back on the head
	local head = part(model, "Head")
	if head then
		local h = headSize(head)
		local tilt = CF(0, h.Y * 0.48, h.Z * 0.12) * A(rad(-20), 0, rad(-4))
		blob(model, head, "CapCrown", V(h.X * 1.08, h.Y * 0.42, h.Z * 1.08), tilt, look.cap, M.SmoothPlastic)
		attach(model, head, "CapBrim", V(h.X * 0.82, 0.07, h.Z * 0.5), tilt * CF(0, -h.Y * 0.08, -h.Z * 0.6) * A(rad(-8), 0, 0), look.cap:Lerp(Color3.new(0, 0, 0), 0.12), M.SmoothPlastic)
	end
end

PIECES.deliveryCap = function(model, look)
	local head = part(model, "Head")
	if head then
		local h = headSize(head)
		blob(model, head, "CapCrown", V(h.X * 1.08, h.Y * 0.45, h.Z * 1.08), CF(0, h.Y * 0.45, 0.02), look.cap, M.SmoothPlastic)
		attach(model, head, "CapBrim", V(h.X * 0.85, 0.07, h.Z * 0.5), CF(0, h.Y * 0.3, -h.Z * 0.62), look.cap, M.SmoothPlastic)
	end
end

---------------------------------------------------------------------
-- Things held in the hands
---------------------------------------------------------------------

local PROPS = {
	broom = function(model, hand)
		attach(model, hand, "BroomHandle", V(0.22, 5, 0.22), CF(0, -1.6, -0.2), Color3.fromRGB(170, 130, 90), M.Wood)
		attach(model, hand, "BroomHead", V(1.1, 0.9, 0.35), CF(0, -4.3, -0.2), Color3.fromRGB(205, 175, 110), M.SmoothPlastic)
	end,
	cloth = function(model, hand)
		attach(model, hand, "Cloth", V(0.7, 0.12, 0.6), CF(0, -0.2, -0.1), Color3.fromRGB(190, 210, 225), M.SmoothPlastic)
	end,
	jar = function(model, hand)
		attach(model, hand, "Jar", V(0.9, 0.9, 0.9), CF(0, -0.35, -0.5) * A(0, 0, rad(90)), Color3.fromRGB(225, 238, 240), M.Glass, Enum.PartType.Cylinder)
	end,
	foodBag = function(model, hand)
		attach(model, hand, "FoodBag", V(0.42, 0.55, 0.28), CF(0, -0.38, 0), Color3.fromRGB(240, 215, 165), M.SmoothPlastic) -- a small paper bag
	end,
	duster = function(model, hand)
		attach(model, hand, "DusterHandle", V(0.12, 1.2, 0.12), CF(0, -0.4, -0.2), Color3.fromRGB(150, 104, 74), M.Wood)
		blob(model, hand, "DusterTop", V(0.5, 0.6, 0.5), CF(0, -1.1, -0.2), Color3.fromRGB(240, 225, 215), M.SmoothPlastic)
	end,
}

---------------------------------------------------------------------
-- Making a person
---------------------------------------------------------------------

--[[
	spec = {
		id, name, ground (Vector3 on the floor), facing (Vector3 to look at),
		look = { skin, top, sleeve, sleeves, bottom, legs, shoes, socks, ... },
		hair = { "lowBun", color, accent }, pieces = { "apron", ... },
		small = true (kids), prop = "broom", carry = true, action = "sweep", walker = true,
		noPrompt = true (no Talk prompt), faceId / outfitId (which FACES / OUTFITS entry)
	}
]]
-- One clean classic Roblox head for every NPC: a plain rounded head with ONE face decal.
-- (Roblox's newer default heads draw their own brows and mouth, which showed as
-- black lines under our face. This swaps that head for the classic one.)
local function classicHead(model, skin)
	local old = model:FindFirstChild("Head")
	if not old or not old:IsA("BasePart") then
		return old
	end
	local ok, result = pcall(function()
		local face = old:FindFirstChild("face")
		local faceTexture = face and face:IsA("Decal") and face.Texture or ""
		local k = old.Size.Y / 1.25
		local newHead = Instance.new("Part")
		newHead.Name = "Head"
		newHead.Size = Vector3.new(2, 1, 1) * k
		newHead.CFrame = old.CFrame
		newHead.Color = skin
		newHead.Material = Enum.Material.SmoothPlastic
		newHead.TopSurface = Enum.SurfaceType.Smooth
		newHead.BottomSurface = Enum.SurfaceType.Smooth
		newHead.CanCollide = false
		newHead.Anchored = old.Anchored
		Instance.new("SpecialMesh", newHead).MeshType = Enum.MeshType.Head
		newHead:FindFirstChildOfClass("SpecialMesh").Scale = Vector3.new(1.25, 1.25, 1.25)
		-- keep the joints and attachment points (neck, hair, hats) on the new head
		for _, child in ipairs(old:GetChildren()) do
			if child:IsA("Attachment") or child:IsA("JointInstance") or child:IsA("Constraint") then
				child.Parent = newHead
			end
		end
		-- point every joint at the new head: the ones in the body AND the neck,
		-- which now lives inside the new head
		local joints = model:GetDescendants()
		for _, d in ipairs(newHead:GetDescendants()) do
			table.insert(joints, d)
		end
		for _, d in ipairs(joints) do
			if d:IsA("JointInstance") then
				if d.Part0 == old then
					d.Part0 = newHead
				end
				if d.Part1 == old then
					d.Part1 = newHead
				end
			elseif d:IsA("WeldConstraint") then
				if d.Part0 == old then
					d.Part0 = newHead
				end
				if d.Part1 == old then
					d.Part1 = newHead
				end
			end
		end
		if faceTexture ~= "" then
			Instance.new("Decal", newHead).Texture = faceTexture
			newHead:FindFirstChildOfClass("Decal").Name = "face"
		end
		newHead:SetAttribute("ClassicHead", true)
		newHead.Parent = model
		old:Destroy()
		-- if no joint holds the head now, weld it on so it can never fall off
		local held = false
		for _, d in ipairs(model:GetDescendants()) do
			if (d:IsA("JointInstance") or d:IsA("WeldConstraint")) and (d.Part0 == newHead or d.Part1 == newHead) and (d.Part0 and d.Part1) then
				held = true
			end
		end
		local torso = model:FindFirstChild("UpperTorso")
		if not held and torso then
			Instance.new("WeldConstraint", newHead).Part0 = newHead
			newHead:FindFirstChildOfClass("WeldConstraint").Part1 = torso
			warn("[MochiMoon] " .. model.Name .. "'s neck joint was missing: head welded on instead")
		end
		return newHead
	end)
	if ok and result then
		return result
	end
	warn("[MochiMoon] FAILED to give " .. model.Name .. " a classic head: " .. tostring(result))
	return model:FindFirstChild("Head")
end

local function filled(v)
	return v ~= nil and v ~= 0 and v ~= "" and not (type(v) == "table" and #v == 0)
end

function People.spawn(parent, spec)
	local look = spec.look or {}
	local catalog = {}
	for k, v in pairs(People.OUTFITS[spec.outfitId or spec.id] or {}) do
		catalog[k] = v
	end
	local faceInfo = People.FACES[spec.faceId or spec.id] or {}
	if filled(faceInfo.face) then
		catalog.face = faceInfo.face
	end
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
	-- never fall apart: no "died" state, joints never break
	pcall(function()
		humanoid.RequiresNeck = false
		humanoid.BreakJointsOnDeath = false
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end)
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = classicHead(model, skin)

	-- Find the real floor under their spot (a raycast straight down), so the feet
	-- stand ON it: not sunk into it, not floating.
	local ground = spec.ground
	pcall(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { model }
		params.RespectCanCollide = true
		local hit = workspace:Raycast(spec.ground + V(0, 3, 0), V(0, -20, 0), params)
		if hit then
			ground = V(spec.ground.X, hit.Position.Y, spec.ground.Z)
		end
	end)
	spec.ground = ground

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
		print(string.format("[MochiMoon] %s placed: feet on the floor at %.2f", tostring(spec.name), spec.ground.Y))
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
	-- the face: Roblox's classic face decal (default, or the FACES id). Nothing built in code.
	if head and not head:FindFirstChildOfClass("Decal") then
		Build.make("Decal", { Name = "face", Face = Enum.NormalId.Front, Texture = "rbxasset://textures/face.png" }, head)
	end
	if spec.prop and PROPS[spec.prop] then
		PROPS[spec.prop](model, model:FindFirstChild("RightHand"))
	end
	local torso = model:FindFirstChild("UpperTorso")
	if spec.carry and torso then
		attach(model, torso, "DeliveryBox", V(1.6, 1, 1.1), CF(0, -0.4, -1.05), Color3.fromRGB(205, 165, 120), M.Cardboard)
		attach(model, torso, "BoxRibbon", V(1.62, 0.15, 1.12), CF(0, -0.15, -1.05), Color3.fromRGB(220, 150, 165), M.SmoothPlastic)
	end
	model.Parent = parent

	model:SetAttribute("Action", spec.action or "idle")
	model:SetAttribute("Person", spec.id)
	model:SetAttribute("SpeakerName", spec.name) -- the screen bobs their head while they talk
	game:GetService("CollectionService"):AddTag(model, "MochiNPC")
	-- an optional talking face: load its picture once so the screen can swap to it
	if head and filled(faceInfo.talk) then
		task.spawn(function()
			local ok, asset = pcall(function()
				return game:GetService("InsertService"):LoadAsset(tonumber(faceInfo.talk))
			end)
			local decal = ok and asset and asset:FindFirstChildWhichIsA("Decal", true)
			local current = head:FindFirstChildOfClass("Decal")
			if decal and current then
				model:SetAttribute("FaceTexture", current.Texture)
				model:SetAttribute("TalkTexture", decal.Texture)
				print("[MochiMoon] Talking face loaded for " .. tostring(spec.name))
			else
				warn("[MochiMoon] Could not load the talking face for " .. tostring(spec.name) .. " (it will just bob)")
			end
			if asset then
				asset:Destroy()
			end
		end)
	end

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

	-- walkers play the walk animation whenever they move
	if walkTrack then
		humanoid.Running:Connect(function(speed)
			if speed > 0.5 and not walkTrack.IsPlaying then
				walkTrack:Play(0.2)
				walkTrack:AdjustSpeed(math.clamp(speed / 12, 0.5, 1.4))
			elseif speed <= 0.5 and walkTrack.IsPlaying then
				walkTrack:Stop(0.3)
			end
		end)
	end

	local prompt
	if not spec.noPrompt then
		prompt = Build.prompt(root, "Talk", spec.name, 0, 10, true) -- (inside the body, so no line-of-sight check)
		prompt.UIOffset = Vector2.new(0, 60)
		prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	end

	return { model = model, humanoid = humanoid, root = root, prompt = prompt, walkTrack = walkTrack, spec = spec }
end
---------------------------------------------------------------------
-- Café cast + customers (built the same way as the lobby people)
---------------------------------------------------------------------

local SKINS = { Color3.fromRGB(246, 220, 200), Color3.fromRGB(234, 196, 170), Color3.fromRGB(214, 168, 136), Color3.fromRGB(176, 128, 96), Color3.fromRGB(140, 98, 72), Color3.fromRGB(250, 228, 214) }
local TOPS = { Color3.fromRGB(196, 214, 232), Color3.fromRGB(214, 228, 200), Color3.fromRGB(246, 226, 178), Color3.fromRGB(222, 206, 238), Color3.fromRGB(244, 204, 186), Color3.fromRGB(240, 200, 212), Color3.fromRGB(150, 160, 176), Color3.fromRGB(196, 168, 140), Color3.fromRGB(236, 232, 224), Color3.fromRGB(120, 140, 120) }
local BOTTOMS = { Color3.fromRGB(80, 90, 116), Color3.fromRGB(110, 96, 82), Color3.fromRGB(70, 66, 76), Color3.fromRGB(150, 140, 120), Color3.fromRGB(96, 118, 150), Color3.fromRGB(150, 120, 120) }
local HAIRS = { { "short", Color3.fromRGB(50, 38, 34) }, { "ponytail", Color3.fromRGB(88, 60, 48) }, { "messy", Color3.fromRGB(60, 42, 36) }, { "lowBun", Color3.fromRGB(70, 50, 46) }, { "short", Color3.fromRGB(140, 100, 70) }, { "ponytail", Color3.fromRGB(30, 26, 26) }, { "messy", Color3.fromRGB(180, 140, 100) } }
local TOP_PIECES = { {}, { "sweater" }, { "hoodie" }, { "graphicTee" }, {} }

-- A customer: a steady look from their name, so Sora always looks like Sora.
function People.customerSpec(name, ground, facing)
	local seed = 0
	for i = 1, #name do
		seed = (seed * 31 + string.byte(name, i)) % 100000
	end
	local rng = Random.new(seed)
	local function pick(list)
		return list[rng:NextInteger(1, #list)]
	end
	local top = pick(TOPS)
	local hair = pick(HAIRS)
	local pieces = {}
	for _, piece in ipairs(pick(TOP_PIECES)) do
		table.insert(pieces, piece)
	end
	local short = rng:NextNumber() < 0.35
	if rng:NextNumber() < 0.5 then
		table.insert(pieces, "sneakers")
	end
	return {
		id = name, faceId = name, outfitId = "customer", name = name, ground = ground, facing = facing,
		walker = true, noPrompt = true,
		look = { skin = pick(SKINS), top = top, print = Color3.fromRGB(250, 244, 232), print2 = pick(TOPS), sleeves = short and "short" or "long", bottom = pick(BOTTOMS), legs = (rng:NextNumber() < 0.25) and "shorts" or "long", socks = Color3.fromRGB(246, 240, 230), shoes = Color3.fromRGB(80, 66, 60), sole = Color3.fromRGB(240, 236, 230) },
		hair = hair, pieces = pieces,
	}
end

-- The story cast in the café
function People.castSpec(kind, name, ground, facing)
	if kind == "theo" then
		return { id = "theo", name = name or "Theo", ground = ground, facing = facing, noPrompt = true,
			look = { skin = Color3.fromRGB(238, 206, 182), top = Color3.fromRGB(248, 244, 236), bottom = Color3.fromRGB(96, 80, 72), shoes = Color3.fromRGB(70, 52, 46), apron = Color3.fromRGB(236, 178, 192) },
			hair = { "short", Color3.fromRGB(120, 84, 58) }, pieces = { "apron" } }
	elseif kind == "milo" or kind == "hooded" then
		return { id = "milo", faceId = (kind == "hooded") and "hooded" or "milo", name = name or "Milo", ground = ground, facing = facing, noPrompt = true, walker = true,
			look = { skin = Color3.fromRGB(226, 190, 160), top = Color3.fromRGB(78, 82, 92), bottom = Color3.fromRGB(58, 62, 76), shoes = Color3.fromRGB(40, 36, 36), sole = Color3.fromRGB(200, 196, 190) },
			hair = { "messy", Color3.fromRGB(46, 36, 32) }, pieces = { "hoodie", "sneakers" } }
	elseif kind == "ichika" then
		return { id = "Ichika", faceId = "Ichika", outfitId = "customer", name = name or "Ichika", ground = ground, facing = facing, noPrompt = true, walker = true,
			look = { skin = Color3.fromRGB(240, 212, 192), top = Color3.fromRGB(214, 200, 182), bottom = Color3.fromRGB(110, 100, 104), shoes = Color3.fromRGB(90, 70, 64) },
			hair = { "lowBun", Color3.fromRGB(40, 32, 30), Color3.fromRGB(200, 170, 120) }, pieces = { "sweater" } }
	end
	return People.customerSpec(name or "Guest", ground, facing)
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
