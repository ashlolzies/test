--[[
	People: Roblox-style NPCs for the lobby (and later the café).

	Each person is a normal R15 Roblox character with their own outfit colours,
	a little hat or accessory built from parts, and something in their hands.
	They play Roblox's standard idle/walk animations, and each one has an
	"Action" (sweep, wipe, feed, ring, read, jar, carry, play) that the player's
	screen layers on top as a small looping animation (see ClientUI, "NPC life").
]]

local Players = game:GetService("Players")
local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua

local People = {}

local M = Enum.Material
local V = Vector3.new

-- Roblox's own default R15 animations (free to use in any game)
People.ANIM = {
	idle = "rbxassetid://507766388",
	walk = "rbxassetid://507777826",
}

local function weld(part, target)
	Build.make("WeldConstraint", { Part0 = part, Part1 = target }, part)
end

local function attach(model, target, name, size, offset, color, material, shape)
	if not target then
		return nil
	end
	local p = Build.part(model, name, size, target.CFrame * offset, color, material or M.SmoothPlastic, { Anchored = false, CanCollide = false, CanQuery = false, Massless = true, Shape = shape })
	weld(p, target)
	return p
end

-- Little hats and accessories made from parts
local HATS = {
	bandana = function(model, head, color)
		attach(model, head, "Bandana", V(1.25, 0.35, 1.25), CFrame.new(0, 0.35, 0), color, M.Fabric)
		attach(model, head, "BandanaKnot", V(0.35, 0.3, 0.3), CFrame.new(0, 0.25, 0.65), color, M.Fabric)
	end,
	strawHat = function(model, head, color)
		attach(model, head, "HatBrim", V(0.12, 2.6, 2.6), CFrame.new(0, 0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), color, M.Fabric, Enum.PartType.Cylinder)
		attach(model, head, "HatTop", V(0.6, 1.3, 1.3), CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.rad(90)), color, M.Fabric, Enum.PartType.Cylinder)
		attach(model, head, "HatBand", V(0.18, 1.34, 1.34), CFrame.new(0, 0.72, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 70, 80), M.Fabric, Enum.PartType.Cylinder)
	end,
	beanie = function(model, head, color)
		attach(model, head, "Beanie", V(1.3, 0.7, 1.3), CFrame.new(0, 0.5, 0.02), color, M.Fabric)
		attach(model, head, "Pompom", V(0.45, 0.45, 0.45), CFrame.new(0, 0.95, 0), Color3.fromRGB(255, 250, 245), M.Fabric, Enum.PartType.Ball)
	end,
	bun = function(model, head, color)
		attach(model, head, "HairBun", V(0.7, 0.7, 0.7), CFrame.new(0, 0.55, 0.4), color, M.SmoothPlastic, Enum.PartType.Ball)
		attach(model, head, "Hairpin", V(0.08, 0.08, 0.9), CFrame.new(0.15, 0.65, 0.4) * CFrame.Angles(0, math.rad(40), math.rad(20)), Color3.fromRGB(230, 120, 150), M.SmoothPlastic)
	end,
	cap = function(model, head, color)
		attach(model, head, "Cap", V(1.25, 0.4, 1.25), CFrame.new(0, 0.5, 0), color, M.Fabric)
		attach(model, head, "CapBrim", V(1.1, 0.1, 0.7), CFrame.new(0, 0.35, -0.85), color, M.Fabric)
	end,
	headband = function(model, head, color)
		attach(model, head, "Headband", V(1.24, 0.22, 1.24), CFrame.new(0, 0.38, 0), color, M.Fabric)
	end,
}

-- Things held in the hands
local PROPS = {
	broom = function(model, hand)
		attach(model, hand, "BroomHandle", V(0.22, 5, 0.22), CFrame.new(0, -1.6, -0.2), Color3.fromRGB(170, 130, 90), M.Wood)
		attach(model, hand, "BroomHead", V(1.1, 0.9, 0.35), CFrame.new(0, -4.3, -0.2), Color3.fromRGB(205, 175, 110), M.Fabric)
	end,
	cloth = function(model, hand)
		attach(model, hand, "Cloth", V(0.7, 0.12, 0.6), CFrame.new(0, -0.2, -0.1), Color3.fromRGB(170, 205, 230), M.Fabric)
	end,
	book = function(model, hand)
		attach(model, hand, "Book", V(0.9, 1.2, 0.25), CFrame.new(0, -0.3, -0.5) * CFrame.Angles(math.rad(70), 0, 0), Color3.fromRGB(150, 80, 90), M.SmoothPlastic)
	end,
	jar = function(model, hand)
		attach(model, hand, "Jar", V(0.9, 0.9, 0.9), CFrame.new(0, -0.35, -0.5) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(210, 235, 240), M.Glass, Enum.PartType.Cylinder)
	end,
	foodBag = function(model, hand)
		attach(model, hand, "FoodBag", V(0.6, 0.8, 0.4), CFrame.new(0, -0.45, 0), Color3.fromRGB(240, 210, 150), M.Fabric)
	end,
}

--[[
	spec = {
		id, name, ground (Vector3 on the floor), facing (Vector3 to look at),
		skin, shirt, pants (Color3), hat = { kind, color }, prop = "broom", apron = Color3,
		action = "sweep", walker = true/false,
	}
]]
function People.spawn(parent, spec)
	local desc = Instance.new("HumanoidDescription")
	local skin = spec.skin or Color3.fromRGB(234, 196, 170)
	desc.HeadColor = skin
	desc.LeftArmColor = spec.sleeves or skin
	desc.RightArmColor = spec.sleeves or skin
	desc.TorsoColor = spec.shirt or Color3.fromRGB(240, 230, 220)
	desc.LeftLegColor = spec.pants or Color3.fromRGB(80, 70, 80)
	desc.RightLegColor = spec.pants or Color3.fromRGB(80, 70, 80)
	if spec.small then -- children are a bit shorter
		desc.HeightScale = 0.8
		desc.WidthScale = 0.85
		desc.DepthScale = 0.85
	end

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[MochiMoon] Couldn't make NPC " .. tostring(spec.name) .. ":", model)
		return nil
	end
	model.Name = spec.name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = 7
	local root = model:FindFirstChild("HumanoidRootPart")

	-- stand exactly on the floor, whatever their height
	local lift = humanoid.HipHeight + root.Size.Y / 2
	model:PivotTo(CFrame.lookAt(spec.ground + V(0, lift, 0), V(spec.facing.X, spec.ground.Y + lift, spec.facing.Z)))
	root.Anchored = not spec.walker
	model.Parent = parent

	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso")
	if spec.hat and HATS[spec.hat[1]] and head then
		HATS[spec.hat[1]](model, head, spec.hat[2])
	end
	if spec.apron and torso then
		attach(model, torso, "Apron", V(1.7, 1.9, 0.12), CFrame.new(0, -0.45, -0.52), spec.apron, M.Fabric)
		attach(model, torso, "ApronPocket", V(0.8, 0.45, 0.06), CFrame.new(0, -0.75, -0.6), Color3.fromRGB(255, 250, 245), M.Fabric)
	end
	if spec.scarf and torso then
		attach(model, torso, "Scarf", V(1.6, 0.35, 1.15), CFrame.new(0, 0.75, 0), spec.scarf, M.Fabric)
	end
	if spec.prop and PROPS[spec.prop] then
		PROPS[spec.prop](model, model:FindFirstChild("RightHand"))
	end
	if spec.carry and torso then
		attach(model, torso, "DeliveryBox", V(1.6, 1, 1.1), CFrame.new(0, -0.4, -1.05), Color3.fromRGB(200, 150, 100), M.Cardboard)
		attach(model, torso, "BoxRibbon", V(1.62, 0.15, 1.12), CFrame.new(0, -0.15, -1.05), Color3.fromRGB(230, 90, 110), M.Fabric)
	end

	model:SetAttribute("Action", spec.action or "idle")
	model:SetAttribute("Person", spec.id)

	-- Roblox's standard idle animation, so they breathe and shift their weight
	local animator = humanoid:FindFirstChildOfClass("Animator") or Build.make("Animator", {}, humanoid)
	local idleTrack, walkTrack
	pcall(function()
		idleTrack = animator:LoadAnimation(Build.make("Animation", { AnimationId = People.ANIM.idle }))
		idleTrack.Looped = true
		idleTrack.Priority = Enum.AnimationPriority.Idle
		idleTrack:Play(0.3)
		if spec.walker then
			walkTrack = animator:LoadAnimation(Build.make("Animation", { AnimationId = People.ANIM.walk }))
			walkTrack.Looped = true
			walkTrack.Priority = Enum.AnimationPriority.Movement
		end
	end)

	local prompt = Build.prompt(root, "Talk", spec.name, 0, 9)
	prompt.UIOffset = Vector2.new(0, 40)

	local person = { model = model, humanoid = humanoid, root = root, prompt = prompt, walkTrack = walkTrack, spec = spec }
	return person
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
