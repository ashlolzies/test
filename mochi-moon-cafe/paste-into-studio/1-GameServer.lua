-- ============================================================
-- MOCHI MOON CAFE - GameServer (ALL-IN-ONE)
-- Make a *Script* inside ServerScriptService and paste ALL of this in.
-- (Generated from src/ by tools/build.py - edit the src files, not this one.)
-- ============================================================

--[[
	Mochi Moon Café - GameServer  (Script in ServerScriptService)

	How the game flows:
		1. Players join -> they see the title screen (made by ClientUI)
		2. "1 Player"           -> starts a solo game right away (progress is saved)
		   "Play with Friends!" -> walk into a party café in the Sakura Street lobby.
		                           30s countdown, restarts when a friend joins, starts when full.
		3. Every group gets its OWN copy of the café world, far away from the lobby.
		4. Days 1-5: café tycoon + story.  Day 6: the escape.  Then an ending.
		5. Everyone goes back to the lobby and the title screen.

	In multiplayer, everyone works the café together (shared coins), and when
	the story asks a question, everyone votes. The most votes wins.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")

local StoryData = (function()
	--[[
		StoryData
		All the story text lives here, so you can rewrite dialogue without touching code.
		(It gets built into 1-GameServer.lua by tools/build.py.)

		A line looks like:
			{ speaker = "Theo", text = "Hi {name}!" }
		Speakers: Theo, Hooded, Milo, You, Note, Phone (or leave it out for narration).
		{name} becomes the player's display name.

		Optional fields on a line:
			effect = "flicker"            -- lights flicker when the line appears
			effect = "fadeout"            -- screen fades to black
			choices = {                   -- the player picks one
				{ text = "...", effects = { theo = 1 }, flag = "someFlag", reply = { speaker = "Theo", text = "..." } },
			}

		Hidden stats changed by choices:
			theo  = how much you trust Theo (the café owner)
			milo  = how much you trust the hooded customer
		milo >= 3 at the end unlocks the GOOD ending.
	]]

	local StoryData = {}

	-- Things you can sell. "station" is which machine makes it.
	StoryData.Menu = {
		Latte = { label = "Latte", emoji = "☕", price = 10, station = "Espresso" },
		StrawberryMilk = { label = "Strawberry Milk", emoji = "🍓", price = 12, station = "Fridge" },
		Mochi = { label = "Mochi", emoji = "🍡", price = 15, station = "MochiTray", needs = "mochi" },
	}

	-- Tycoon upgrades you can buy in the café.
	StoryData.Upgrades = {
		{ id = "mochi", name = "🍡 Mochi Tray", cost = 30, desc = "Sell mochi!" },
		{ id = "turbo", name = "⚡ Turbo Espresso", cost = 45, desc = "Make orders faster" },
		{ id = "decor", name = "💖 Cute Decor", cost = 70, desc = "+50% tips" },
	}

	StoryData.Days = {
		-- DAY 1: totally normal, totally cute
		[1] = {
			title = "Day 1 — Welcome to Mochi Moon ☕",
			mood = "cute",
			customers = 3,
			intro = {
				{ speaker = "Theo", text = "Oh! You must be the new barista! Welcome to Mochi Moon Café~ ☕🌙" },
				{ speaker = "Theo", text = "I'm Theo, the owner. I bake, I brew, and I make really bad puns. You'll love it here." },
				{ speaker = "Theo", text = "Here's your apron! I hope it fits." },
				{ speaker = "You", text = "(It fits perfectly... how did he know my size?)" },
				{ speaker = "Theo", text = "The job's easy: make the order at a station behind the counter, then serve it at the counter!" },
				{
					speaker = "Theo",
					text = "Earn enough coins and we can make this place even cuter. Together!",
					choices = {
						{ text = "Let's do this! 💪", effects = { theo = 1 }, reply = { speaker = "Theo", text = "That's the spirit! I knew I picked the right person." } },
						{ text = "...Is the pay good?", reply = { speaker = "Theo", text = "Haha! Honest. I like that about you." } },
					},
				},
			},
			outro = {
				{ speaker = "Theo", text = "Amazing first day, {name}! Here, a cookie for the walk home. 🍪" },
				{ speaker = "Theo", text = "See you tomorrow! I'll be waiting~" },
			},
		},

		-- DAY 2: the "creepy guy" shows up (he is NOT the bad guy)
		[2] = {
			title = "Day 2 — Strawberry Cake 🍓",
			mood = "cute",
			customers = 4,
			intro = {
				{ speaker = "Theo", text = "Morning, {name}! I baked a strawberry cake. Just for you." },
				{ speaker = "Theo", text = "Strawberry's your favorite, right?" },
				{
					speaker = "You",
					text = "(...Did I ever tell him that?)",
					choices = {
						{ text = "Lucky guess?", reply = { speaker = "Theo", text = "I'm just really good at reading people! 😊" } },
						{ text = "Aww, thank you!!", effects = { theo = 1 }, reply = { speaker = "Theo", text = "Anything for my favorite barista." } },
					},
				},
			},
			special = {
				at = 2, -- shows up as the 2nd customer
				lines = {
					{ speaker = "Hooded", text = "..." },
					{
						speaker = "Hooded",
						text = "How long have you worked here?",
						choices = {
							{ text = "Two days. Why?", effects = { milo = 1 }, reply = { speaker = "Hooded", text = "...Not long. Good. There's still time." } },
							{ text = "Sorry, I can't chat. Next!", reply = { speaker = "Hooded", text = "...Right. Sorry." } },
						},
					},
					{ text = "(The hooded customer leaves without ordering. There's a napkin on the counter.)" },
					{ text = "(Scribbled on it: GET OUT.)", effect = "flicker" },
				},
			},
			outro = {
				{ speaker = "Theo", text = "Was that hooded guy bothering you? He's been hanging around outside a lot." },
				{ speaker = "Theo", text = "If he makes you uncomfortable, tell me. I'll handle it. I'd never let anything happen to you." },
			},
		},

		-- DAY 3: a "stalker" note. Who wrote it? (Theo did. You find out later.)
		[3] = {
			title = "Day 3 — A Note 📝",
			mood = "cute",
			outroMood = "uneasy",
			customers = 4,
			intro = {
				{ text = "(There's a note taped to your locker.)" },
				{ speaker = "Note", text = "\"I saw you walking home last night. You walk alone a lot. It isn't safe.\"" },
				{
					speaker = "You",
					text = "(Who wrote this...?)",
					choices = {
						{
							text = "Show Theo",
							effects = { theo = 1 },
							reply = { speaker = "Theo", text = "...That's so creepy. It's that hooded guy, I know it. I'll walk you home from now on, okay?" },
						},
						{
							text = "Keep it secret",
							effects = { milo = 1 },
							flag = "keptNote",
							reply = { speaker = "You", text = "(I'll hold onto this. Just in case.)" },
						},
					},
				},
			},
			special = {
				at = 3,
				lines = {
					{ speaker = "Hooded", text = "Did you read it?" },
					{
						speaker = "Hooded",
						text = "The note. On your locker.",
						choices = {
							{ text = "Stop following me!!", reply = { speaker = "Hooded", text = "I'm not the one following you." } },
							{ text = "...What do you want?", effects = { milo = 1 }, reply = { speaker = "Hooded", text = "Look at the photo wall. Count the baristas. Then ask where they went." } },
						},
					},
				},
			},
			outro = {
				{ speaker = "Theo", text = "You look pale today. Here, chamomile tea. It'll help you sleep." },
				{ speaker = "Theo", text = "Oh! I put a new camera in the staff room. For safety! With that weirdo around..." },
			},
		},

		-- DAY 4: gifts get weird. The hooded guy has a name.
		[4] = {
			title = "Day 4 — A Gift 🔑",
			mood = "uneasy",
			customers = 4,
			intro = {
				{ speaker = "Theo", text = "I got you something~" },
				{ text = "(A silver necklace with a tiny key charm.)" },
				{
					speaker = "Theo",
					text = "So you'll always find your way back here. Put it on?",
					choices = {
						{ text = "Put it on 💖", effects = { theo = 1 }, flag = "necklace", reply = { speaker = "Theo", text = "Perfect. Now you're really part of the Mochi Moon family." } },
						{ text = "Maybe later...", reply = { speaker = "Theo", text = "...Of course. Later.", effect = "flicker" } },
					},
				},
			},
			special = {
				at = 2,
				lines = {
					{ speaker = "Hooded", text = "Listen. Please. My name is Milo. I worked here before you." },
					{ speaker = "Milo", text = "Whatever he gives you, don't drink—" },
					{ speaker = "Theo", text = "MILO.", effect = "flicker" },
					{ speaker = "Theo", text = "I told you. You're not welcome here anymore." },
					{ text = "(Milo leaves.)" },
					{ speaker = "Theo", text = "Sorry, {name}. I had to fire him. He's been jealous of you since day one." },
					{
						speaker = "You",
						text = "(...)",
						choices = {
							{ text = "Is that true?", effects = { milo = 1 }, reply = { speaker = "Theo", text = "Would I ever lie to you? 😊" } },
							{ text = "Thanks for handling it", effects = { theo = 1 }, reply = { speaker = "Theo", text = "I'll always protect you. Always." } },
						},
					},
				},
			},
			outro = {
				{ text = "(You notice the new camera in the staff room.)" },
				{ text = "(It isn't pointed at the register.)" },
				{ text = "(It's pointed at your locker.)", effect = "flicker" },
				{ speaker = "Theo", text = "Get home safe! I'll be watching— I mean, waiting! For tomorrow. Haha." },
			},
		},

		-- DAY 5: closing shift, alone with Theo
		[5] = {
			title = "Day 5 — Closing Time 🌙",
			mood = "uneasy",
			customers = 3,
			intro = {
				{ text = "(The hooded customer didn't come in today. The bench outside is empty.)" },
				{ speaker = "Theo", text = "Big night! We're staying late to close. Just you and me~" },
			},
			outro = {
				{ speaker = "Theo", text = "We did it! Best team ever." },
				{ speaker = "Theo", text = "I made you my special tea. Drink up~ ☕" },
				{
					speaker = "You",
					text = "(...)",
					choices = {
						{ text = "Drink it", reply = { speaker = "You", text = "(It tastes really sweet...)" } },
						{
							text = "I'm not thirsty",
							reply = {
								{ speaker = "Theo", text = "Drink it, {name}." },
								{ speaker = "Theo", text = "...Please? I made it just for you." },
								{ speaker = "You", text = "(I take a small sip. It tastes really sweet...)" },
							},
						},
					},
				},
				{ text = "(Your eyes feel so heavy...)", effect = "fadeout" },
				{ speaker = "Theo", text = "Shhh. Sweet dreams. You're home now." },
			},
		},
	}

	-- DAY 6: you wake up "at home". It was all a dream... right?
	StoryData.Escape = {
		title = "Day 6 — Good Morning! ☀️",
		wake = {
			{ text = "(You wake up in a soft, warm bed.)" },
			{ speaker = "You", text = "(...My room?)" },
			{ speaker = "You", text = "(The tea... the café... was that all just a weird dream?)" },
			{ speaker = "You", text = "(I should get ready for work. Let me check the weather outside.)" },
		},
		window = {
			{ text = "(You open the curtains.)" },
			{ text = "(The sun isn't moving. The clouds aren't moving.)" },
			{ text = "(The window is painted on the wall.)", effect = "flicker" },
			{ speaker = "You", text = "(This isn't my room.)" },
			{ speaker = "You", text = "(It's a COPY of my room.)" },
			{ speaker = "Theo", text = "(from upstairs) Good morning~! Breakfast soon! Stay in bed, okay?" },
			{ speaker = "You", text = "(It wasn't a dream. I need to get out of here. NOW.)" },
		},
		plushie = {
			{ text = "(A bunny plushie. Something is sewn inside it.)" },
			{ text = "(A name tag: MILO — Employee of the Month.)" },
			{
				text = "(Scratched on the back in tiny letters: \"the code is the day he hired you.\")",
				choices = {
					{ text = "Take the name tag (proof)", effects = { milo = 1 }, reply = { speaker = "You", text = "(Milo was telling the truth. I'm keeping this.)" } },
					{ text = "Put it back", reply = { speaker = "You", text = "(...I don't want to think about it.)" } },
				},
			},
		},
		calendar = {
			{ text = "(A calendar. One day is circled in pink with a little heart.)" },
			{ text = "(It says: \"Day 1 ♡ they finally came.\")" },
			{ speaker = "You", text = "(The day I got hired... that could be a code.)" },
		},
		drawerLocked = {
			{ text = "(The drawer has a 4-digit lock. I need a code.)" },
		},
		drawer = {
			{ text = "(Click. The drawer opens.)" },
			{ text = "(Inside: a pink notebook and a heart-shaped key.)" },
			{ speaker = "Note", text = "\"Day 3 — Left a note on their locker. Blamed it on Milo. Now they'll let me walk them home ♡\"" },
			{ speaker = "You", text = "(...It was him. It was always him.)", effect = "flicker" },
			{ text = "(You took the heart-shaped key.)" },
		},
		polaroids = {
			{ text = "(A corkboard covered in polaroids.)" },
			{ text = "(You walking home. You at the café. You waiting for the bus.)" },
			{ text = "(You... asleep.)", effect = "flicker" },
			{ speaker = "You", text = "(When did he take these...?)" },
		},
		doorLocked = {
			{ text = "(Locked. There's a heart-shaped keyhole.)" },
		},
		doorOpen = {
			{ text = "(The key fits. The door creaks open...)" },
			{ text = "(Stairs. Up, up, up... and there's the café's back door.)" },
		},
		-- Shown as creepy subtitles while you search
		theoCalls = {
			"Theo: \"{name}~ the pancakes are almost ready!\"",
			"Theo: \"Are you awake? I can hear you moving around...\"",
			"Theo: \"Don't touch anything, okay? I made it all perfect for you.\"",
			"*footsteps on the stairs*",
			"Theo: \"Coming down soon~ ♡\"",
		},
	}

	StoryData.Endings = {
		caught = {
			title = "BAD ENDING — Employee of the Month",
			lines = {
				{ speaker = "Theo", text = "There you are~", effect = "flicker" },
				{ speaker = "Theo", text = "Did you have a bad dream? You were trying so hard to leave." },
				{ speaker = "Theo", text = "Silly. Everything you need is right here." },
				{ speaker = "Theo", text = "Breakfast first. Then we'll start Day 1 again. Together. Forever." },
			},
		},
		good = {
			title = "GOOD ENDING — Last Call",
			lines = {
				{ speaker = "Milo", text = "{name}! Over here!" },
				{ speaker = "Milo", text = "I've been watching the café for weeks. I'm sorry I couldn't say it straight." },
				{ speaker = "Milo", text = "The note on your locker? That was him. He did the same thing to me." },
				{ speaker = "Milo", text = "But this time we have proof. The police are on their way." },
				{ speaker = "You", text = "(The sky is real. The air is cold. It's really over.)" },
			},
		},
		tracked = {
			title = "??? ENDING — Always Open",
			lines = {
				{ speaker = "You", text = "(I'm out. I'm actually out.)" },
				{ text = "(The tiny key charm on your necklace blinks. Red.)", effect = "flicker" },
				{ speaker = "Phone", text = "1 new message from Theo ☕" },
				{ speaker = "Phone", text = "\"You forgot your apron~ Don't worry. I'll bring it to you. I know exactly where you are ♡\"" },
			},
		},
		escaped = {
			title = "ENDING — Closing Time",
			lines = {
				{ speaker = "You", text = "(Cold air. Streetlights. I'm free.)" },
				{ text = "(Across the street, someone in a hood gives you a small nod... then walks away.)" },
				{ speaker = "You", text = "(...I should've listened to him.)" },
			},
		},
	}
	StoryData.EndingOrder = { "good", "escaped", "tracked", "caught" }

	-- Things you can inspect in the café (changes as the days go on)
	StoryData.Inspect = {
		photos = function(day)
			local lines = {
				{ text = "(Photos of past baristas. Five in five years. All \"Employee of the Month\".)" },
				{ text = "(None of them are on the staff list anymore. They must've moved on... right?)" },
			}
			if day >= 3 then
				table.insert(lines, { text = "(The newest photo says MILO. His face is scribbled out in pink marker.)", effect = "flicker" })
			end
			return lines
		end,
		locker = function(day)
			if day >= 4 then
				return { { text = "(Your locker. Your things are in a slightly different order than you left them.)" } }
			end
			return { { text = "(Your locker. Your apron hangs inside. It fits perfectly.)" } }
		end,
		camera = function(day)
			if day >= 4 then
				return { { text = "(The camera's little red light turns to follow you.)", effect = "flicker" } }
			end
			return { { text = "(A security camera. Safety first!)" } }
		end,
	}

	return StoryData
end)()
local Build = (function()
	--[[
		Build  (helper functions for making parts and props)
		Used by CafeWorld and Lobby.
	]]

	local Build = {}

	local M = Enum.Material

	function Build.make(className, props, parent)
		local inst = Instance.new(className)
		if props then
			for key, value in pairs(props) do
				inst[key] = value
			end
		end
		if parent then
			inst.Parent = parent
		end
		return inst
	end

	-- `where` can be a Vector3 (position) or a CFrame (position + rotation)
	function Build.part(parent, name, size, where, color, material, extra)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.Color = color or Color3.new(1, 1, 1)
		part.Material = material or M.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		if extra and extra.Shape then
			part.Shape = extra.Shape
			part.Size = size
		end
		if typeof(where) == "CFrame" then
			part.CFrame = where
		else
			part.Position = where
		end
		if extra then
			for key, value in pairs(extra) do
				if key ~= "Shape" then
					part[key] = value
				end
			end
		end
		part.Parent = parent
		return part
	end

	function Build.ball(parent, name, diameter, position, color, material, extra)
		extra = extra or {}
		extra.Shape = Enum.PartType.Ball
		return Build.part(parent, name, Vector3.new(diameter, diameter, diameter), position, color, material, extra)
	end

	-- A standing cylinder. `bottom` is the point at the bottom center.
	function Build.cylinder(parent, name, height, diameter, bottom, color, material, extra)
		extra = extra or {}
		extra.Shape = Enum.PartType.Cylinder
		local cf = CFrame.new(bottom + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		return Build.part(parent, name, Vector3.new(height, diameter, diameter), cf, color, material, extra)
	end

	function Build.sign(part, text, face, options)
		options = options or {}
		local gui = Build.make("SurfaceGui", {
			Face = face,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 50,
			LightInfluence = options.lightInfluence or 1,
		}, part)
		local label = Build.make("TextLabel", {
			Name = "Text",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = options.bg or Color3.new(1, 1, 1),
			BackgroundTransparency = options.bg and 0 or 1,
			Text = text,
			TextScaled = true,
			Font = options.font or Enum.Font.FredokaOne,
			TextColor3 = options.color or Color3.fromRGB(90, 60, 70),
		}, gui)
		Build.make("UIPadding", {
			PaddingLeft = UDim.new(0.05, 0),
			PaddingRight = UDim.new(0.05, 0),
			PaddingTop = UDim.new(0.08, 0),
			PaddingBottom = UDim.new(0.08, 0),
		}, label)
		return label
	end

	-- Floating text above a part
	function Build.label(part, text, offsetY, width, height)
		local gui = Build.make("BillboardGui", {
			Size = UDim2.fromOffset(width or 220, height or 50),
			StudsOffset = Vector3.new(0, offsetY or 3, 0),
			MaxDistance = 90,
		}, part)
		return Build.make("TextLabel", {
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = text,
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.25,
			TextStrokeColor3 = Color3.fromRGB(200, 90, 130),
		}, gui)
	end

	function Build.prompt(part, actionText, objectText, hold, distance)
		return Build.make("ProximityPrompt", {
			ActionText = actionText,
			ObjectText = objectText or "",
			HoldDuration = hold or 0,
			MaxActivationDistance = distance or 10,
			RequiresLineOfSight = false,
		}, part)
	end

	function Build.light(part, brightness, range, color, shadows)
		return Build.make("PointLight", {
			Brightness = brightness or 1,
			Range = range or 16,
			Color = color or Color3.fromRGB(255, 214, 170),
			Shadows = shadows == true,
		}, part)
	end

	---------------------------------------------------------------------
	-- Props
	---------------------------------------------------------------------

	local SAKURA = {
		Color3.fromRGB(255, 183, 206),
		Color3.fromRGB(255, 204, 222),
		Color3.fromRGB(248, 168, 198),
		Color3.fromRGB(255, 218, 232),
	}

	function Build.sakuraTree(parent, ground, scale, seed)
		scale = scale or 1
		local rng = Random.new(seed or math.floor(ground.X * 7 + ground.Z * 13))
		local tree = Build.make("Model", { Name = "SakuraTree" }, parent)
		local trunkColor = Color3.fromRGB(110, 78, 66)
		local height = 9 * scale
		Build.cylinder(tree, "Trunk", height, 1.6 * scale, ground, trunkColor, M.Wood)
		-- branches
		for i = 1, 3 do
			local angle = (i / 3) * math.pi * 2 + rng:NextNumber(0, 1)
			local dir = Vector3.new(math.cos(angle), 0.9, math.sin(angle)).Unit
			local start = ground + Vector3.new(0, height * 0.75, 0)
			local length = 4.5 * scale
			Build.part(tree, "Branch", Vector3.new(0.7 * scale, 0.7 * scale, length), CFrame.lookAt(start + dir * length / 2, start + dir * length), trunkColor, M.Wood)
		end
		-- fluffy pink canopy
		local top = ground + Vector3.new(0, height + 1.5 * scale, 0)
		local first
		for i = 1, 8 do
			local offset = Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-1.5, 2.5), rng:NextNumber(-5, 5)) * scale
			local ball = Build.ball(tree, "Blossom", rng:NextNumber(5, 8) * scale, top + offset, SAKURA[rng:NextInteger(1, #SAKURA)], M.LeafyGrass, { CanCollide = false, CastShadow = true })
			first = first or ball
		end
		-- falling petals
		Build.make("ParticleEmitter", {
			Color = ColorSequence.new(Color3.fromRGB(255, 190, 214)),
			Size = NumberSequence.new(0.35 * scale),
			Lifetime = NumberRange.new(6, 9),
			Rate = 3,
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0.6, -1.4, 0.3),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-90, 90),
			LightInfluence = 1,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		}, first)
		return tree
	end

	function Build.paperLantern(parent, position, color)
		local lantern = Build.make("Model", { Name = "PaperLantern" }, parent)
		Build.cylinder(lantern, "Cap", 0.3, 1.2, position + Vector3.new(0, 1.1, 0), Color3.fromRGB(40, 30, 30), M.Wood)
		local body = Build.ball(lantern, "Body", 2, position + Vector3.new(0, 0.1, 0), color or Color3.fromRGB(235, 70, 70), M.Neon, { CanCollide = false, Transparency = 0.1 })
		Build.cylinder(lantern, "Bottom", 0.3, 1.2, position + Vector3.new(0, -1.1, 0), Color3.fromRGB(40, 30, 30), M.Wood)
		Build.light(body, 0.9, 14, Color3.fromRGB(255, 170, 130))
		return lantern
	end

	-- Japanese stone lantern (tōrō)
	function Build.stoneLantern(parent, ground)
		local stone = Color3.fromRGB(165, 160, 155)
		local lantern = Build.make("Model", { Name = "StoneLantern" }, parent)
		Build.part(lantern, "Base", Vector3.new(2.4, 0.8, 2.4), ground + Vector3.new(0, 0.4, 0), stone, M.Slate)
		Build.cylinder(lantern, "Post", 2.6, 1, ground + Vector3.new(0, 0.8, 0), stone, M.Slate)
		Build.part(lantern, "Platform", Vector3.new(2.2, 0.5, 2.2), ground + Vector3.new(0, 3.65, 0), stone, M.Slate)
		local light = Build.part(lantern, "Light", Vector3.new(1.4, 1.4, 1.4), ground + Vector3.new(0, 4.6, 0), Color3.fromRGB(255, 210, 150), M.Neon)
		Build.light(light, 1, 14, Color3.fromRGB(255, 190, 130))
		Build.part(lantern, "Roof", Vector3.new(3, 0.6, 3), ground + Vector3.new(0, 5.6, 0), stone, M.Slate)
		Build.ball(lantern, "Top", 0.9, ground + Vector3.new(0, 6.2, 0), stone, M.Slate)
		return lantern
	end

	function Build.torii(parent, center, width, height)
		local red = Color3.fromRGB(205, 45, 40)
		local torii = Build.make("Model", { Name = "Torii" }, parent)
		local half = width / 2
		for _, x in ipairs({ -half, half }) do
			Build.cylinder(torii, "Pillar", height, 1.6, center + Vector3.new(x, 0, 0), red, M.SmoothPlastic)
			Build.cylinder(torii, "Foot", 1, 2, center + Vector3.new(x, 0, 0), Color3.fromRGB(30, 30, 30), M.SmoothPlastic)
		end
		Build.part(torii, "Kasagi", Vector3.new(width + 6, 1.2, 2.2), center + Vector3.new(0, height + 1.1, 0), Color3.fromRGB(35, 30, 30))
		Build.part(torii, "Shimaki", Vector3.new(width + 4, 1, 1.8), center + Vector3.new(0, height, 0), red)
		Build.part(torii, "Nuki", Vector3.new(width + 2, 0.8, 1.1), center + Vector3.new(0, height - 3.5, 0), red)
		local plaque = Build.part(torii, "Plaque", Vector3.new(2.4, 2.4, 0.4), center + Vector3.new(0, height - 1.75, 0), Color3.fromRGB(35, 30, 30))
		Build.sign(plaque, "桜", Enum.NormalId.Back, { color = Color3.fromRGB(240, 200, 120) })
		Build.sign(plaque, "桜", Enum.NormalId.Front, { color = Color3.fromRGB(240, 200, 120) })
		return torii
	end

	-- A chair you can actually sit in. cf faces toward the table.
	function Build.chair(parent, cf, color)
		local chair = Build.make("Model", { Name = "Chair" }, parent)
		local seat = Build.make("Seat", {
			Name = "Seat",
			Anchored = true,
			Size = Vector3.new(2.2, 0.4, 2.2),
			CFrame = cf * CFrame.new(0, 1.9, 0),
			Color = color,
			Material = M.Fabric,
			TopSurface = Enum.SurfaceType.Smooth,
		}, chair)
		Build.part(chair, "Back", Vector3.new(2.2, 2.2, 0.3), cf * CFrame.new(0, 3.2, 1), color, M.SmoothPlastic)
		local gold = Color3.fromRGB(215, 180, 120)
		for _, x in ipairs({ -0.85, 0.85 }) do
			for _, z in ipairs({ -0.85, 0.85 }) do
				Build.part(chair, "Leg", Vector3.new(0.22, 1.7, 0.22), cf * CFrame.new(x, 0.85, z), gold, M.Metal)
			end
		end
		return chair, seat
	end

	function Build.roundTable(parent, ground, topColor)
		local tbl = Build.make("Model", { Name = "Table" }, parent)
		local gold = Color3.fromRGB(215, 180, 120)
		Build.cylinder(tbl, "Base", 0.2, 2.4, ground, gold, M.Metal)
		Build.cylinder(tbl, "Pole", 3.1, 0.5, ground + Vector3.new(0, 0.2, 0), gold, M.Metal)
		Build.cylinder(tbl, "Top", 0.3, 5, ground + Vector3.new(0, 3.3, 0), topColor or Color3.fromRGB(250, 248, 245), M.Marble)
		return tbl
	end

	function Build.cake(parent, bottom, scale, frosting)
		scale = scale or 1
		local cake = Build.make("Model", { Name = "Cake" }, parent)
		Build.cylinder(cake, "Plate", 0.1 * scale, 2.4 * scale, bottom, Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
		Build.cylinder(cake, "Layer1", 0.9 * scale, 2 * scale, bottom + Vector3.new(0, 0.1 * scale, 0), Color3.fromRGB(255, 245, 230), M.SmoothPlastic, { CanCollide = false })
		Build.cylinder(cake, "Layer2", 0.7 * scale, 1.4 * scale, bottom + Vector3.new(0, 1 * scale, 0), frosting or Color3.fromRGB(255, 190, 210), M.SmoothPlastic, { CanCollide = false })
		Build.ball(cake, "Strawberry", 0.45 * scale, bottom + Vector3.new(0, 1.9 * scale, 0), Color3.fromRGB(230, 50, 70), M.SmoothPlastic, { CanCollide = false })
		return cake
	end

	function Build.cup(parent, bottom, color)
		local cup = Build.cylinder(parent, "Cup", 0.6, 0.6, bottom, color or Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
		Build.cylinder(parent, "Saucer", 0.08, 0.95, bottom - Vector3.new(0, 0.05, 0), color or Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
		return cup
	end

	function Build.plant(parent, ground, size)
		size = size or 1
		local plant = Build.make("Model", { Name = "Plant" }, parent)
		Build.cylinder(plant, "Pot", 1.6 * size, 1.8 * size, ground, Color3.fromRGB(240, 235, 228), M.SmoothPlastic)
		Build.ball(plant, "Leaves", 2.8 * size, ground + Vector3.new(0, 2.6 * size, 0), Color3.fromRGB(120, 190, 120), M.LeafyGrass, { CanCollide = false })
		Build.ball(plant, "Leaves2", 2 * size, ground + Vector3.new(0.6 * size, 3.5 * size, 0.3 * size), Color3.fromRGB(140, 205, 130), M.LeafyGrass, { CanCollide = false })
		return plant
	end

	-- Invisible wall so players can't walk off the map
	function Build.boundary(parent, size, position)
		return Build.part(parent, "Boundary", size, position, Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CastShadow = false })
	end

	return Build
end)()
local CafeWorld = (function()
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
	local Build = Build -- (already loaded above)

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

		-- Noren (Japanese door curtain)
		P(cafe, "NorenRod", V(8.4, 0.25, 0.25), V(0, 9.9, 21.2), C.darkWood, M.Wood)
		for i, text in ipairs({ "もち", "月" }) do
			local panel = P(cafe, "Noren", V(3.9, 2.8, 0.08), V(-2 + (i - 1) * 4, 8.5, 21.2), C.pink, M.Fabric, { CanCollide = false })
			Build.sign(panel, text, Enum.NormalId.Back, { color = Color3.new(1, 1, 1) })
			Build.sign(panel, text, Enum.NormalId.Front, { color = Color3.new(1, 1, 1) })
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
			station.prompt = Build.prompt(station.part, "Make " .. info.label, info.emoji, 1.2, 9)
			Build.label(station.part, info.emoji .. " " .. info.label, station.part.Size.Y / 2 + 2, 200, 40)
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
			local board = P(cafe, "ShelfSign", V(7.4, 1.4, 0.3), V(x, 15.2, -19.4), C.darkWood, M.Wood)
			Build.sign(board, name, Enum.NormalId.Back, { font = Enum.Font.Kalam, color = C.cream })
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
			for side = -1, 1, 2 do
				local chairPos = pos + V(3.6 * side, 0, 0)
				Build.chair(cafe, CFrame.lookAt(chairPos, pos), chairColors[(i + side) % #chairColors + 1])
			end
		end

		-- Photo wall (clue)
		local faces = { "🙂", "😊", "🙂", "😄", "🌀" }
		for i, face in ipairs(faces) do
			local frame = P(cafe, "PhotoFrame", V(0.3, 2.6, 2.2), V(-29.85, 9, -8 + (i - 1) * 4), Color3.fromRGB(215, 180, 120), M.Wood)
			Build.sign(frame, face, Enum.NormalId.Right, { bg = Color3.fromRGB(255, 252, 245) })
		end
		local photoHeader = P(cafe, "PhotoHeader", V(0.2, 1.2, 12), V(-29.9, 11.2, 0), C.cream)
		Build.sign(photoHeader, "📸 Employee of the Month 📸", Enum.NormalId.Right, { font = Enum.Font.Kalam, color = C.text })
		local photoArea = P(cafe, "PhotoArea", V(0.6, 4.5, 21), V(-29.5, 9.5, 0), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false })
		refs.photosPrompt = Build.prompt(photoArea, "Look", "Photo Wall")

		local nameBoard = P(cafe, "NameBoard", V(0.3, 2.4, 16), V(-29.85, 14, 0), C.cream)
		Build.sign(nameBoard, "Mochi Moon Café 🌙", Enum.NormalId.Right, { font = Enum.Font.Kalam, color = C.text })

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
			local board = P(cafe, "ShopBoard_" .. upgrade.id, V(0.3, 4.5, 5), V(29.85, 7, z), C.cream, M.Wood)
			local label = Build.sign(board, "", Enum.NormalId.Left, { color = C.text })
			refs.shop[upgrade.id] = {
				prompt = Build.prompt(rug, "Buy (" .. upgrade.cost .. " coins)", upgrade.name),
				label = label,
				baseText = upgrade.name .. "\n" .. upgrade.desc .. "\n🪙 " .. upgrade.cost,
			}
			label.Text = refs.shop[upgrade.id].baseText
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
		local heart = P(decor, "HeartSign", V(0.3, 2.6, 7), V(-29.85, 8, 15), C.pink)
		Build.sign(heart, "💖 thank u for visiting 💖", Enum.NormalId.Right, { font = Enum.Font.Kalam, color = Color3.new(1, 1, 1) })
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
				P(ext, "Awning", V(3.25, 0.2, 4.4), cf, color, M.Fabric)
			end
		end

		-- Café sign + glowing moon
		local board = P(ext, "CafeSign", V(16, 3.4, 0.5), V(0, 14.2, 21.3), C.cream, M.Wood)
		Build.sign(board, "Mochi Moon Café", Enum.NormalId.Back, { font = Enum.Font.Kalam, color = Color3.fromRGB(235, 110, 150) })
		local moon = Build.ball(ext, "Moon", 2.4, V(9.6, 14.6, 21.8), Color3.fromRGB(255, 240, 190), M.Neon)
		Build.light(moon, 1, 16, Color3.fromRGB(255, 230, 180))
		local open = P(ext, "OpenSign", V(3.4, 1.5, 0.2), V(-6.5, 6.5, 21.1), C.pink, M.SmoothPlastic)
		Build.sign(open, "営業中 OPEN", Enum.NormalId.Back, { color = Color3.new(1, 1, 1) })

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
		Build.sign(display, "🥤🧃🍵\n🥤🍓🧋", Enum.NormalId.Front, { lightInfluence = 0 })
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
		Build.sign(sky, "☀️     ☁️\n   ☁️", Enum.NormalId.Back, { bg = Color3.fromRGB(165, 210, 255) })
		for _, dx in ipairs({ -4.8, 4.8 }) do
			P(room, "Curtain", V(1.4, 6.2, 0.4), O + V(4 + dx, 7, -14.5), Color3.fromRGB(255, 180, 200), M.Fabric)
		end
		prompts.window = Build.prompt(sky, "Look outside", "Window")

		-- Calendar
		local calendar = P(room, "Calendar", V(0.2, 4, 3), O + V(14.85, 7, -6), Color3.new(1, 1, 1))
		Build.sign(calendar, "📅\nDAY 1 ♡", Enum.NormalId.Left, { bg = Color3.new(1, 1, 1) })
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
		local cork = P(room, "Polaroids", V(0.2, 4.5, 8), O + V(-14.85, 7, 6), Color3.fromRGB(205, 165, 125))
		Build.sign(cork, "📷 📷 📷\n📷 📷 📷", Enum.NormalId.Right, { bg = Color3.fromRGB(205, 165, 125) })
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

	-- kind: "theo", "milo", or "customer"
	function CafeWorld.makeCharacter(name, kind, ground, facing, parent, color)
		local skin = Color3.fromRGB(255, 220, 190)
		local outfit = color or Color3.fromRGB(170, 210, 255)
		if kind == "theo" then
			outfit = Color3.fromRGB(250, 248, 245)
		elseif kind == "milo" then
			outfit = Color3.fromRGB(40, 40, 50)
		end

		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = skin
		desc.LeftArmColor = (kind == "milo") and outfit or skin
		desc.RightArmColor = (kind == "milo") and outfit or skin
		desc.TorsoColor = outfit
		desc.LeftLegColor = Color3.fromRGB(70, 60, 70)
		desc.RightLegColor = Color3.fromRGB(70, 60, 70)

		local ok, character = pcall(function()
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok or not character then
			warn("[MochiMoon] Couldn't make a character:", character)
			character = Build.make("Model", { Name = name })
			local body = P(character, "HumanoidRootPart", V(2, 5, 1), ground + V(0, 2.5, 0), outfit)
			Build.ball(character, "Head", 2, ground + V(0, 6, 0), skin, M.SmoothPlastic, { Anchored = true })
			character.PrimaryPart = body
			Build.make("Humanoid", {}, character)
		end
		character.Name = name

		local humanoid = character:FindFirstChildOfClass("Humanoid")
		humanoid.DisplayName = name
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		humanoid.NameDisplayDistance = 50
		humanoid.WalkSpeed = 11
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

		local head = character:FindFirstChild("Head")
		local torso = character:FindFirstChild("UpperTorso")
		if kind == "theo" and torso then
			-- pink apron
			local apron = P(character, "Apron", V(2.1, 2.4, 0.15), torso.CFrame * CFrame.new(0, -0.5, -0.55), Color3.fromRGB(255, 170, 195), M.Fabric, { Anchored = false, CanCollide = false, Massless = true })
			weld(apron, torso)
		elseif kind == "milo" and head then
			-- dark hood
			local hood = Build.ball(character, "Hood", 2.1, head.Position + V(0, 0.15, 0.35), Color3.fromRGB(30, 30, 38), M.Fabric, { Anchored = false, CanCollide = false, Massless = true })
			weld(hood, head)
		end

		if head then
			local gui = Build.make("BillboardGui", { Name = "Bubble", Size = UDim2.fromOffset(120, 50), StudsOffset = V(0, 3.2, 0), MaxDistance = 60 }, head)
			Build.make("TextLabel", {
				Name = "Text",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				TextScaled = true,
				Font = Enum.Font.FredokaOne,
				TextColor3 = Color3.new(1, 1, 1),
			}, gui)
		end

		local start = ground + V(0, 3.2, 0)
		character:PivotTo(CFrame.lookAt(start, start + (facing or V(0, 0, -1))))
		character.Parent = parent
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
		end
	end

	function CafeWorld.anchor(character, anchored)
		local root = character:FindFirstChild("HumanoidRootPart")
		if root then
			root.Anchored = anchored
		end
	end

	function CafeWorld.walkTo(character, ground, timeout)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or root.Anchored then
			character:PivotTo(CFrame.new(ground + V(0, 3.2, 0)))
			return
		end
		local done = false
		local conn = humanoid.MoveToFinished:Connect(function()
			done = true
		end)
		humanoid:MoveTo(ground)
		local elapsed = 0
		while not done and elapsed < (timeout or 12) and character.Parent do
			elapsed += task.wait(0.1)
		end
		conn:Disconnect()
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
		refs.theo = CafeWorld.makeCharacter("Theo ☕", "theo", refs.theoSpot, V(0, 0, 1), model)
		CafeWorld.anchor(refs.theo, true)
		return refs
	end

	function CafeWorld.destroy(refs)
		if refs and refs.model then
			refs.model:Destroy()
		end
	end

	return CafeWorld
end)()
local Lobby = (function()
	--[[
		Lobby
		Builds "Sakura Street": the Japan-themed lobby where you wait for friends.
		There are 4 little party cafés (for 2, 3, 4 and 5 players).
		Walk into one to join it.
	]]

	local Build = Build -- (already loaded above)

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
end)()

---------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------

-- The game builds its own world, so remove Studio's default Baseplate + SpawnLocation
for _, name in ipairs({ "Baseplate", "SpawnLocation" }) do
	local default = workspace:FindFirstChild(name)
	if default and default:IsA("BasePart") then
		default:Destroy()
	end
end

-- Nicer lighting (each player's screen adjusts the mood on top of this)
Lighting.GlobalShadows = true
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1
if not Lighting:FindFirstChildOfClass("Atmosphere") then
	Build.make("Atmosphere", { Density = 0.3, Offset = 0.2, Color = Color3.fromRGB(255, 215, 225), Decay = Color3.fromRGB(255, 180, 200), Glare = 0.3, Haze = 1.5 }, Lighting)
end

local LobbyWorld = Lobby.build()
print("[MochiMoon] Lobby built!")

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function newRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end
local DialogueRemote = newRemote("Dialogue") -- S->C: show lines
local DialogueDoneRemote = newRemote("DialogueDone") -- C->S: finished / picked a choice
local HUDRemote = newRemote("HUD") -- S->C: coins, day, order...
local EffectRemote = newRemote("Effect") -- S->C: fades, lighting, music, popups
local LobbyRemote = newRemote("Lobby") -- S->C: party café status
local MenuRemote = newRemote("Menu") -- C->S: title screen choices
local ProfileRemote = newRemote("Profile") -- S->C: save info for the title screen
remotes.Parent = ReplicatedStorage

---------------------------------------------------------------------
-- Saving
---------------------------------------------------------------------

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("MochiMoonCafe_v2")
	end)
	if ok then
		store = result
	end
end

local function newGameData()
	return { coins = 0, day = 1, theo = 0, milo = 0, upgrades = {}, flags = {} }
end

local profiles = {} -- player -> { solo = game data or nil, endings = {} }

local function loadProfile(player)
	local profile = { solo = nil, endings = {} }
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			profile.solo = saved.solo
			profile.endings = saved.endings or {}
		elseif not ok then
			warn("[MochiMoon] Couldn't load save (that's normal in Studio unless API access is on):", saved)
		end
	end
	return profile
end

local function saveProfile(player)
	local profile = profiles[player]
	if not store or not profile then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, { solo = profile.solo, endings = profile.endings })
	end)
	if not ok then
		warn("[MochiMoon] Couldn't save:", err)
	end
end

local function sendProfile(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local found = 0
	for _ in pairs(profile.endings) do
		found += 1
	end
	ProfileRemote:FireClient(player, {
		soloDay = profile.solo and profile.solo.day or nil,
		endings = found,
		totalEndings = #StoryData.EndingOrder,
	})
end

---------------------------------------------------------------------
-- Sessions (one per group of players playing together)
---------------------------------------------------------------------

local sessionOf = {} -- player -> session
local starting = {} -- player -> true while their game is loading
local playerArea = {} -- player -> CFrame to put them back at if they respawn
local freeSlots = {}
local nextSlot = 0

local function alive(session)
	return not session.ended and #session.players > 0
end

local function inSession(session, player)
	return player.Parent ~= nil and sessionOf[player] == session
end

local function effectAll(session, name, arg)
	for _, player in ipairs(session.players) do
		EffectRemote:FireClient(player, name, arg)
	end
end

local function whisper(player, text)
	EffectRemote:FireClient(player, "whisper", text)
end

local function whisperAll(session, text)
	effectAll(session, "whisper", text)
end

local function sendHUD(session)
	local d = session.data
	local order = session.currentOrder and StoryData.Menu[session.currentOrder]
	for _, player in ipairs(session.players) do
		local holding = session.holding[player] and StoryData.Menu[session.holding[player]]
		HUDRemote:FireClient(player, {
			coins = d.coins,
			day = d.day,
			order = order and (order.emoji .. " " .. order.label) or nil,
			holding = holding and (holding.emoji .. " " .. holding.label) or nil,
			objective = session.objective,
			timer = session.timer,
			players = #session.players,
		})
	end
end

local function setObjective(session, text)
	session.objective = text
	sendHUD(session)
end

local function teleportPlayer(player, cframe)
	playerArea[player] = cframe
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.SeatPart then
			humanoid.Sit = false
			task.wait()
		end
		character:PivotTo(cframe)
	end
end

local function teleportAll(session, cframe)
	local count = #session.players
	for i, player in ipairs(session.players) do
		local sideways = (i - (count + 1) / 2) * 3.5
		teleportPlayer(player, cframe * CFrame.new(sideways, 0, 0))
	end
end

---------------------------------------------------------------------
-- Dialogue (with voting in multiplayer)
---------------------------------------------------------------------

local pendingDialogues = {} -- id -> { [player] = answer }
local dialogueCounter = 0

DialogueDoneRemote.OnServerEvent:Connect(function(player, id, pick)
	local responses = pendingDialogues[id]
	if responses and responses[player] == nil then
		responses[player] = (type(pick) == "number") and math.floor(pick) or true
	end
end)

-- Sends lines to `targets` and waits until they're done reading.
local function sendAndWait(session, targets, lines, hasChoice)
	dialogueCounter += 1
	local id = dialogueCounter
	local responses = {}
	pendingDialogues[id] = responses
	for _, player in ipairs(targets) do
		if inSession(session, player) then
			DialogueRemote:FireClient(player, id, lines)
		end
	end

	local firstDoneAt
	local patience = hasChoice and 30 or 20 -- seconds to wait for slow friends
	while true do
		local allDone, anyDone = true, false
		for _, player in ipairs(targets) do
			if inSession(session, player) then
				if responses[player] == nil then
					allDone = false
				else
					anyDone = true
				end
			end
		end
		if allDone then
			break
		end
		if anyDone then
			firstDoneAt = firstDoneAt or os.clock()
			if os.clock() - firstDoneAt > patience then
				break
			end
		end
		task.wait(0.1)
	end
	pendingDialogues[id] = nil
	return responses
end

local function forClient(line)
	local out = { speaker = line.speaker, text = line.text, effect = line.effect }
	if line.choices then
		out.choices = {}
		for i, choice in ipairs(line.choices) do
			out.choices[i] = choice.text
		end
	end
	return out
end

-- Plays story lines. With no `targets`, everyone in the session sees them
-- (and the game waits). Returns nothing; choices are applied to session.data.
local function runDialogue(session, lines, targets)
	if not lines or #lines == 0 or not alive(session) then
		return
	end
	local isStory = targets == nil
	targets = targets or session.players
	if isStory then
		while session.inDialogue and alive(session) do
			task.wait(0.1)
		end
		session.inDialogue = true
	end

	local chunk = {}
	for _, line in ipairs(lines) do
		table.insert(chunk, forClient(line))
		if line.choices then
			local responses = sendAndWait(session, targets, chunk, true)
			chunk = {}

			-- count the votes
			local votes = {}
			for _, pick in pairs(responses) do
				if type(pick) == "number" and line.choices[pick] then
					votes[pick] = (votes[pick] or 0) + 1
				end
			end
			local best, bestVotes = 1, 0
			for i = 1, #line.choices do
				if (votes[i] or 0) > bestVotes then
					best, bestVotes = i, votes[i]
				end
			end
			local choice = line.choices[best]

			if choice.effects then
				for stat, amount in pairs(choice.effects) do
					session.data[stat] = (session.data[stat] or 0) + amount
				end
			end
			if choice.flag then
				session.data.flags[choice.flag] = true
			end

			if #targets > 1 then
				table.insert(chunk, { text = "(The group chose: \"" .. choice.text .. "\")" })
			end
			if choice.reply then
				if choice.reply.text then
					table.insert(chunk, choice.reply)
				else
					for _, reply in ipairs(choice.reply) do
						table.insert(chunk, reply)
					end
				end
			end
		end
	end
	if #chunk > 0 then
		sendAndWait(session, targets, chunk, false)
	end
	if isStory then
		session.inDialogue = false
	end
end

---------------------------------------------------------------------
-- Tycoon
---------------------------------------------------------------------

local function applyUpgrades(session)
	local owned = session.data.upgrades
	local world = session.world
	for item, station in pairs(world.stations) do
		local needs = StoryData.Menu[item].needs
		local unlocked = not needs or owned[needs] == true
		station.prompt.Enabled = unlocked
		station.prompt.HoldDuration = owned.turbo and 0.3 or 1.2
		for _, part in ipairs(station.model:GetDescendants()) do
			if part:IsA("BasePart") then
				local base = part:GetAttribute("BaseTransparency")
				if base == nil then
					base = part.Transparency
					part:SetAttribute("BaseTransparency", base)
				end
				part.Transparency = unlocked and base or math.max(base, 0.7) -- see-through until bought
			end
		end
	end
	for _, inst in ipairs(world.decor:GetDescendants()) do
		if inst:IsA("BasePart") then
			inst.Transparency = owned.decor and 0 or 1
			inst.CanCollide = false
		elseif inst:IsA("SurfaceGui") or inst:IsA("ParticleEmitter") then
			inst.Enabled = owned.decor == true
		end
	end
	for _, upgrade in ipairs(StoryData.Upgrades) do
		local shop = world.shop[upgrade.id]
		local isOwned = owned[upgrade.id] == true
		shop.prompt.ActionText = isOwned and "Owned ✓" or ("Buy (" .. upgrade.cost .. " coins)")
		shop.label.Text = isOwned and (upgrade.name .. "\n✓ OWNED") or shop.baseText
	end
end

local function saveIfSolo(session)
	if session.mode == "solo" then
		local player = session.players[1]
		if player and profiles[player] then
			profiles[player].solo = session.data
			saveProfile(player)
		end
	end
end

local function connectCafe(session)
	local world = session.world

	for item, station in pairs(world.stations) do
		station.prompt.Triggered:Connect(function(player)
			if not inSession(session, player) then
				return
			end
			if not session.shiftActive then
				whisper(player, "Wait for a customer first!")
				return
			end
			session.holding[player] = item
			sendHUD(session)
		end)
	end

	world.counterPrompt.Triggered:Connect(function(player)
		if not inSession(session, player) or not session.currentOrder then
			return
		end
		local order = StoryData.Menu[session.currentOrder]
		local holding = session.holding[player]
		if holding == session.currentOrder then
			session.holding[player] = nil
			session.servedBy = player
			session.served = true
			sendHUD(session)
		elseif holding then
			whisper(player, "Oops! They wanted " .. order.emoji .. " " .. order.label)
		else
			whisper(player, "Make the order first at a station behind the counter!")
		end
	end)

	for _, upgrade in ipairs(StoryData.Upgrades) do
		world.shop[upgrade.id].prompt.Triggered:Connect(function(player)
			if not inSession(session, player) or session.data.day > 5 then
				return
			end
			local d = session.data
			if d.upgrades[upgrade.id] then
				whisper(player, "You already own this!")
			elseif d.coins < upgrade.cost then
				whisper(player, "You need " .. (upgrade.cost - d.coins) .. " more coins!")
			else
				d.coins -= upgrade.cost
				d.upgrades[upgrade.id] = true
				applyUpgrades(session)
				sendHUD(session)
				effectAll(session, "popup", "✨ " .. player.DisplayName .. " bought " .. upgrade.name .. "!")
				saveIfSolo(session)
			end
		end)
	end

	local inspecting = {}
	local function inspect(promptObject, getLines)
		promptObject.Triggered:Connect(function(player)
			if not inSession(session, player) or inspecting[player] or session.data.day > 5 then
				return
			end
			inspecting[player] = true
			runDialogue(session, getLines(session.data.day), { player })
			inspecting[player] = nil
		end)
	end
	inspect(world.photosPrompt, StoryData.Inspect.photos)
	inspect(world.lockerPrompt, StoryData.Inspect.locker)
	inspect(world.cameraPrompt, StoryData.Inspect.camera)
end

---------------------------------------------------------------------
-- Customers
---------------------------------------------------------------------

local CUSTOMER_NAMES = { "Hana", "Ren", "Yuki", "Sora", "Mei", "Kai", "Momo", "Riku", "Aoi", "Nana", "Haru", "Koko" }
local OUTFITS = {
	Color3.fromRGB(170, 210, 255),
	Color3.fromRGB(200, 240, 200),
	Color3.fromRGB(255, 225, 160),
	Color3.fromRGB(220, 195, 255),
	Color3.fromRGB(255, 200, 175),
	Color3.fromRGB(255, 190, 210),
}

local function availableItems(session)
	local list = {}
	for name, info in pairs(StoryData.Menu) do
		if not info.needs or session.data.upgrades[info.needs] then
			table.insert(list, name)
		end
	end
	table.sort(list)
	return list
end

local function serveCustomer(session)
	local world = session.world
	local items = availableItems(session)
	local order = items[math.random(#items)]
	local info = StoryData.Menu[order]

	local npc = CafeWorld.makeCharacter(CUSTOMER_NAMES[math.random(#CUSTOMER_NAMES)], "customer", world.customerDoor, Vector3.new(0, 0, -1), world.npcFolder, OUTFITS[math.random(#OUTFITS)])
	CafeWorld.walkTo(npc, world.customerSpot, 14)
	CafeWorld.face(npc, Vector3.new(0, 0, -1))
	CafeWorld.setBubble(npc, info.emoji)

	session.currentOrder = order
	session.served = false
	setObjective(session, "Make " .. info.emoji .. " " .. info.label .. " and serve it at the counter!")

	while alive(session) and not session.served do
		task.wait(0.2)
	end
	session.currentOrder = nil
	if not alive(session) then
		return
	end

	local tip = math.random(1, 4)
	if session.data.upgrades.decor then
		tip = math.ceil(tip * 1.5)
	end
	local earned = info.price + tip
	session.data.coins += earned
	local server = session.servedBy
	effectAll(session, "popup", "+" .. earned .. " coins! 🪙" .. ((#session.players > 1 and server) and (" (served by " .. server.DisplayName .. ")") or ""))
	setObjective(session, "Nice! Waiting for the next customer...")

	CafeWorld.setBubble(npc, "💖")
	task.wait(0.8)
	CafeWorld.walkTo(npc, world.customerDoor, 14)
	npc:Destroy()
	task.wait(1)
end

local function runSpecialCustomer(session, special)
	local world = session.world
	local npc = CafeWorld.makeCharacter("???", "milo", world.customerDoor, Vector3.new(0, 0, -1), world.npcFolder)
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 7 -- walks in slowly...
	end
	CafeWorld.walkTo(npc, world.customerSpot, 18)
	CafeWorld.face(npc, Vector3.new(0, 0, -1))
	CafeWorld.setBubble(npc, "...")
	setObjective(session, "A customer is waiting...")
	runDialogue(session, special.lines)
	CafeWorld.setBubble(npc, "")
	if humanoid then
		humanoid.WalkSpeed = 13
	end
	CafeWorld.walkTo(npc, world.customerDoor, 14)
	npc:Destroy()
	task.wait(1)
end

---------------------------------------------------------------------
-- Days 1-5
---------------------------------------------------------------------

local function runDay(session)
	local d = session.data
	local dayInfo = StoryData.Days[d.day]

	effectAll(session, "lighting", dayInfo.mood)
	effectAll(session, "music", d.day >= 4 and "uneasy" or "cafe")
	teleportAll(session, session.world.spawn)
	applyUpgrades(session)
	session.holding = {}
	setObjective(session, nil)
	effectAll(session, "fade", "in")
	effectAll(session, "title", dayInfo.title)
	task.wait(3)

	runDialogue(session, dayInfo.intro)

	session.shiftActive = true
	local customers = dayInfo.customers + math.max(0, #session.players - 1)
	for i = 1, customers do
		if not alive(session) then
			return
		end
		if dayInfo.special and dayInfo.special.at == i then
			runSpecialCustomer(session, dayInfo.special)
		end
		serveCustomer(session)
	end
	session.shiftActive = false
	session.holding = {}
	if not alive(session) then
		return
	end

	setObjective(session, "Shift over! 🎉")
	runDialogue(session, dayInfo.outro)
	if dayInfo.outroMood then
		effectAll(session, "lighting", dayInfo.outroMood)
	end

	d.day += 1
	saveIfSolo(session)

	if d.day <= 5 then
		effectAll(session, "fade", "out")
		task.wait(1.5)
	end
end

---------------------------------------------------------------------
-- Day 6: the escape
---------------------------------------------------------------------

local E = StoryData.Escape

local function connectBedroom(session)
	local prompts = session.world.bedroomPrompts
	local function handle(name, handler)
		prompts[name].Triggered:Connect(function(player)
			if inSession(session, player) and session.escape and not session.inDialogue then
				handler(session, player)
			end
		end)
	end

	handle("window", function()
		if session.escape.realized then
			whisperAll(session, "(It's just paint. There is no outside.)")
			return
		end
		runDialogue(session, E.window)
		effectAll(session, "lighting", "dark")
		effectAll(session, "music", "creepy")
		session.escape.realized = true
	end)
	handle("plushie", function(_, player)
		if session.escape.plushie then
			whisper(player, "(Just a bunny now.)")
			return
		end
		session.escape.plushie = true
		runDialogue(session, E.plushie)
	end)
	handle("polaroids", function()
		runDialogue(session, E.polaroids)
	end)
	handle("calendar", function()
		runDialogue(session, E.calendar)
		session.escape.code = true
	end)
	handle("drawer", function(_, player)
		if session.escape.key then
			whisper(player, "(The drawer is empty now.)")
		elseif session.escape.code then
			runDialogue(session, E.drawer)
			session.escape.key = true
			setObjective(session, "You have the key! Get to the door!")
		else
			runDialogue(session, E.drawerLocked)
		end
	end)
	handle("door", function()
		if session.escape.key then
			runDialogue(session, E.doorOpen)
			session.escape.out = true
		else
			runDialogue(session, E.doorLocked)
		end
	end)
end

local function setBedroomPrompts(session, enabled)
	for _, p in pairs(session.world.bedroomPrompts) do
		p.Enabled = enabled
	end
end

local function playEnding(session, endingId)
	local ending = StoryData.Endings[endingId]
	runDialogue(session, ending.lines)
	effectAll(session, "music", "ending")
	effectAll(session, "ending", ending.title)
	for _, player in ipairs(session.players) do
		local profile = profiles[player]
		if profile then
			profile.endings[endingId] = true
			if session.mode == "solo" then
				profile.solo = nil -- story finished, next solo game starts fresh
			end
			saveProfile(player)
		end
	end
	session.finished = true
	task.wait(5)

	local stillReading = #session.players
	for _, player in ipairs(session.players) do
		local found = 0
		for _ in pairs(profiles[player] and profiles[player].endings or {}) do
			found += 1
		end
		task.spawn(function()
			runDialogue(session, {
				{ text = "Thank you for playing Mochi Moon Café 🌙" },
				{ text = "Endings found: " .. found .. "/" .. #StoryData.EndingOrder .. ". Your choices change the ending... try again?" },
			}, { player })
			stillReading -= 1
		end)
	end
	while alive(session) and stillReading > 0 do
		task.wait(0.3)
	end
end

local function runEscape(session)
	local d = session.data
	local world = session.world
	session.escape = {}
	session.currentOrder = nil
	session.holding = {}
	session.timer = nil

	effectAll(session, "fade", "out")
	effectAll(session, "music", "stop")
	task.wait(1)
	teleportAll(session, world.bedroomSpawn)
	effectAll(session, "lighting", "bedroom")
	task.wait(1.5)
	effectAll(session, "fade", "in")
	effectAll(session, "title", E.title)
	effectAll(session, "music", "cafe")
	task.wait(3)

	runDialogue(session, E.wake)
	setObjective(session, "Get ready for work")
	world.bedroomPrompts.window.Enabled = true
	while alive(session) and not session.escape.realized do
		task.wait(0.2)
	end
	if not alive(session) then
		return
	end

	setBedroomPrompts(session, true)
	setObjective(session, "ESCAPE before Theo comes down! Search the room.")
	local timeLeft = (d.flags.necklace and 120 or 180) + (#session.players - 1) * 20
	local nextCall, callIndex = 20, 1
	while alive(session) and not session.escape.out and timeLeft > 0 do
		task.wait(1)
		if not session.inDialogue then
			timeLeft -= 1
			nextCall -= 1
			if nextCall <= 0 then
				whisperAll(session, E.theoCalls[callIndex])
				effectAll(session, "flicker")
				callIndex = callIndex % #E.theoCalls + 1
				nextCall = 25
			end
		end
		session.timer = timeLeft
		sendHUD(session)
	end
	setBedroomPrompts(session, false)
	session.timer = nil
	setObjective(session, nil)
	if not alive(session) then
		return
	end

	local endingId
	if session.escape.out then
		effectAll(session, "fade", "out")
		task.wait(1.2)
		teleportAll(session, world.outsideSpawn)
		effectAll(session, "lighting", "outside")
		effectAll(session, "music", "stop")
		if d.milo >= 3 then
			endingId = "good"
			local milo = CafeWorld.makeCharacter("Milo", "milo", world.miloSpot, Vector3.new(0, 0, 1), world.npcFolder)
			CafeWorld.anchor(milo, true)
		elseif d.flags.necklace then
			endingId = "tracked"
		else
			endingId = "escaped"
		end
		task.wait(1)
		effectAll(session, "fade", "in")
		task.wait(1)
	else
		endingId = "caught"
		effectAll(session, "lighting", "dark")
		effectAll(session, "music", "stop")
		local theo = CafeWorld.makeCharacter("Theo ☕", "theo", world.bedroomDoorSpot, Vector3.new(0, 0, -1), world.npcFolder)
		CafeWorld.anchor(theo, true)
		CafeWorld.setBubble(theo, "♡")
	end

	playEnding(session, endingId)
end

---------------------------------------------------------------------
-- Starting and ending sessions
---------------------------------------------------------------------

local function returnToLobby(player)
	sessionOf[player] = nil
	teleportPlayer(player, LobbyWorld.spawn)
	HUDRemote:FireClient(player, { hidden = true })
	EffectRemote:FireClient(player, "lighting", "lobby")
	sendProfile(player)
end

local function endSession(session)
	if session.ended then
		return
	end
	session.ended = true
	for _, player in ipairs(session.players) do
		if player.Parent and sessionOf[player] == session then
			returnToLobby(player)
			EffectRemote:FireClient(player, "title_screen")
		end
	end
	session.players = {}
	CafeWorld.destroy(session.world)
	table.insert(freeSlots, session.slot)
end

local function runSession(session)
	local ok, err = pcall(function()
		while alive(session) do
			if session.data.day <= 5 then
				runDay(session)
			else
				runEscape(session)
				break
			end
		end
	end)
	if not ok then
		warn("[MochiMoon] Something broke in the game:", err)
	end
	if alive(session) and session.mode == "solo" and not session.finished then
		saveIfSolo(session)
	end
	endSession(session)
end

local function startSession(members, mode)
	local players = {}
	for _, player in ipairs(members) do
		if player.Parent and not sessionOf[player] and not starting[player] then
			table.insert(players, player)
			starting[player] = true
			EffectRemote:FireClient(player, "loading")
			LobbyRemote:FireClient(player, nil)
		end
	end
	if #players == 0 then
		return
	end

	local data
	if mode == "solo" then
		local profile = profiles[players[1]]
		profile.solo = profile.solo or newGameData()
		data = profile.solo
	else
		data = newGameData()
	end

	local slot = table.remove(freeSlots)
	if not slot then
		nextSlot += 1
		slot = nextSlot
	end

	local session = {
		players = players,
		mode = mode,
		data = data,
		slot = slot,
		holding = {},
		inDialogue = false,
	}
	session.world = CafeWorld.create(StoryData, slot)
	connectCafe(session)
	connectBedroom(session)

	-- remove anyone who left while it was loading
	for i = #players, 1, -1 do
		starting[players[i]] = nil
		if players[i].Parent then
			sessionOf[players[i]] = session
		else
			table.remove(players, i)
		end
	end
	print("[MochiMoon] Started a " .. mode .. " game for " .. #players .. " player(s) in world #" .. slot)
	task.spawn(runSession, session)
end

MenuRemote.OnServerEvent:Connect(function(player, action, newGame)
	if sessionOf[player] or starting[player] then
		return
	end
	if action == "solo" then
		local profile = profiles[player]
		if not profile then
			return
		end
		if newGame == true then
			profile.solo = nil
		end
		startSession({ player }, "solo")
	end
end)

---------------------------------------------------------------------
-- Lobby: party cafés with countdowns
---------------------------------------------------------------------

local COUNTDOWN = 30
local FULL_COUNTDOWN = 5

local function isInside(zone, position)
	local localPos = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z
end

for _, hut in ipairs(LobbyWorld.huts) do
	hut.members = {}
end
local hutOf = {} -- player -> hut they're waiting in

task.spawn(function()
	while true do
		local dt = task.wait(0.5)
		local seen = {}
		for _, hut in ipairs(LobbyWorld.huts) do
			local inside, full = {}, {}
			for _, player in ipairs(Players:GetPlayers()) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root and not sessionOf[player] and not starting[player] and isInside(hut.zone, root.Position) then
					if #inside < hut.capacity then
						table.insert(inside, player)
					else
						table.insert(full, player)
					end
				end
			end

			local someoneNew = false
			local members = {}
			for _, player in ipairs(inside) do
				members[player] = true
				if not hut.members[player] then
					someoneNew = true
				end
			end
			hut.members = members

			local count = #inside
			if count == 0 then
				hut.countdown = nil
			else
				if someoneNew or not hut.countdown then
					hut.countdown = COUNTDOWN -- a friend joined: restart the timer
				end
				if count >= hut.capacity then
					hut.countdown = math.min(hut.countdown, FULL_COUNTDOWN)
				end
				hut.countdown -= dt
			end

			local secondsLeft = hut.countdown and math.max(0, math.ceil(hut.countdown)) or nil
			hut.status.Text = count .. "/" .. hut.capacity .. " players" .. (secondsLeft and (" · " .. secondsLeft .. "s") or "")
			for _, player in ipairs(inside) do
				seen[player] = true
				hutOf[player] = hut
				LobbyRemote:FireClient(player, { capacity = hut.capacity, count = count, countdown = secondsLeft })
			end
			for _, player in ipairs(full) do
				seen[player] = true
				hutOf[player] = hut
				LobbyRemote:FireClient(player, { capacity = hut.capacity, count = count, full = true })
			end

			if hut.countdown and hut.countdown <= 0 then
				hut.countdown = nil
				hut.members = {}
				for _, player in ipairs(inside) do
					hutOf[player] = nil
				end
				task.spawn(startSession, inside, "party")
			end
		end
		for player in pairs(hutOf) do
			if not seen[player] then
				hutOf[player] = nil
				if player.Parent then
					LobbyRemote:FireClient(player, nil)
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- Players joining / leaving
---------------------------------------------------------------------

local function onPlayerAdded(player)
	print("[MochiMoon] " .. player.Name .. " joined!")
	profiles[player] = loadProfile(player)
	playerArea[player] = LobbyWorld.spawn

	player.CharacterAdded:Connect(function(character)
		local area = playerArea[player]
		if area then
			character:WaitForChild("HumanoidRootPart", 5)
			task.wait(0.1)
			character:PivotTo(area)
		end
	end)
	sendProfile(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local session = sessionOf[player]
	if session then
		local index = table.find(session.players, player)
		if index then
			table.remove(session.players, index)
		end
		session.holding[player] = nil
		if session.mode == "solo" and not session.finished and profiles[player] then
			profiles[player].solo = session.data -- saved just below
		end
		sessionOf[player] = nil
	end
	saveProfile(player)
	profiles[player] = nil
	playerArea[player] = nil
	hutOf[player] = nil
	starting[player] = nil
end)

game:BindToClose(function()
	for player in pairs(profiles) do
		saveProfile(player)
	end
end)

print("[MochiMoon] Server ready! 🌙")
