-- ============================================================
-- MOCHI MOON CAFE - GameServer (ALL-IN-ONE)
-- Make a *Script* inside ServerScriptService and paste ALL of this in.
-- (Generated from src/ by tools/build.py - edit the src files, not this one.)
-- ============================================================

--[[
	GameServer  (Script)
	Put in: ServerScriptService > GameServer

	Runs the whole game:
		Days 1-5  : café tycoon (serve customers, earn coins, buy upgrades) + story
		Day 6     : wake up in the "bedroom", find the way out before Theo comes
		Endings   : 4 endings, then the game restarts (found endings are remembered)

	This is made as a SINGLE-PLAYER story game.
	In Studio: Game Settings > Places (or the place's settings on the website) > Max Players = 1.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local StoryData = (function()
	--[[
		StoryData  (ModuleScript)
		Put in: ReplicatedStorage > StoryData

		All the story text lives here, so you can rewrite dialogue without touching code.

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
local WorldBuilder = (function()
	--[[
		WorldBuilder  (ModuleScript)
		Put in: ServerScriptService > WorldBuilder

		Builds a simple placeholder world when the game starts:
			- the café        (around 0, 0, 0)
			- the "bedroom"   (around 300, 0, 0)  <- the fake room under the café
			- the street      (around 600, 0, 0)  <- where you end up if you escape
		Everything goes in Workspace > MochiMoon. It's all plain blocks so you can
		test right away. Later you can replace pieces with your own builds.
	]]

	local WorldBuilder = {}

	local PINK = Color3.fromRGB(255, 214, 224)
	local CREAM = Color3.fromRGB(255, 244, 230)
	local BROWN = Color3.fromRGB(170, 120, 95)
	local MINT = Color3.fromRGB(190, 240, 220)
	local LAVENDER = Color3.fromRGB(225, 210, 250)
	local TEXT = Color3.fromRGB(90, 60, 70)

	local function make(className, props, parent)
		local inst = Instance.new(className)
		for key, value in pairs(props) do
			inst[key] = value
		end
		if parent then
			inst.Parent = parent
		end
		return inst
	end

	local function block(parent, name, size, position, color, extra)
		local part = make("Part", {
			Name = name,
			Size = size,
			Position = position,
			Color = color,
			Anchored = true,
			Material = Enum.Material.SmoothPlastic,
			TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth,
		})
		if extra then
			for key, value in pairs(extra) do
				part[key] = value
			end
		end
		part.Parent = parent
		return part
	end

	-- Text painted on one face of a part
	local function sign(part, text, face, background)
		local gui = make("SurfaceGui", {
			Face = face,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 40,
		}, part)
		make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = background or Color3.new(1, 1, 1),
			BackgroundTransparency = background and 0 or 1,
			Text = text,
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			TextColor3 = TEXT,
		}, gui)
		return gui
	end

	-- Text floating above a part
	local function floatingLabel(part, text, offsetY)
		local gui = make("BillboardGui", {
			Size = UDim2.fromOffset(200, 50),
			StudsOffset = Vector3.new(0, offsetY or 3, 0),
			AlwaysOnTop = false,
			MaxDistance = 60,
		}, part)
		return make("TextLabel", {
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = text,
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.3,
		}, gui)
	end

	local function prompt(part, actionText, objectText, holdDuration)
		return make("ProximityPrompt", {
			ActionText = actionText,
			ObjectText = objectText or "",
			HoldDuration = holdDuration or 0,
			MaxActivationDistance = 10,
			RequiresLineOfSight = false,
		}, part)
	end

	---------------------------------------------------------------------
	-- NPCs (simple blocky characters, no Humanoid needed)
	---------------------------------------------------------------------

	-- position = spot on the ground. facing = direction the NPC looks.
	function WorldBuilder.makeNPC(name, bodyColor, headColor, position, facing, parent)
		local model = make("Model", { Name = name })
		local look = CFrame.lookAt(Vector3.zero, facing or Vector3.new(0, 0, -1))

		local torso = block(model, "Torso", Vector3.new(3, 3, 1.5), Vector3.zero, bodyColor, { CanCollide = false })
		torso.CFrame = CFrame.new(position + Vector3.new(0, 3.5, 0)) * look
		local legs = block(model, "Legs", Vector3.new(2.6, 2, 1.4), Vector3.zero, bodyColor:Lerp(Color3.new(0, 0, 0), 0.35), { CanCollide = false })
		legs.CFrame = torso.CFrame * CFrame.new(0, -2.5, 0)
		local head = block(model, "Head", Vector3.new(2.4, 2.4, 2.4), Vector3.zero, headColor, { Shape = Enum.PartType.Ball, CanCollide = false })
		head.CFrame = torso.CFrame * CFrame.new(0, 2.7, 0)
		make("Decal", { Texture = "rbxasset://textures/face.png", Face = Enum.NormalId.Front }, head)

		model.PrimaryPart = torso

		local gui = make("BillboardGui", {
			Name = "Info",
			Size = UDim2.fromOffset(180, 70),
			StudsOffset = Vector3.new(0, 3, 0),
			MaxDistance = 80,
		}, head)
		make("TextLabel", {
			Name = "Bubble",
			Size = UDim2.fromScale(1, 0.6),
			BackgroundTransparency = 1,
			Text = "",
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			TextColor3 = Color3.new(1, 1, 1),
		}, gui)
		make("TextLabel", {
			Name = "NameTag",
			Size = UDim2.fromScale(1, 0.4),
			Position = UDim2.fromScale(0, 0.6),
			BackgroundTransparency = 1,
			Text = name,
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.4,
		}, gui)

		model.Parent = parent
		return model
	end

	function WorldBuilder.setBubble(npc, text)
		local head = npc:FindFirstChild("Head")
		local info = head and head:FindFirstChild("Info")
		if info then
			info.Bubble.Text = text or ""
		end
	end

	-- Slide an NPC to a ground position over `duration` seconds.
	function WorldBuilder.walk(npc, groundPosition, duration)
		local start = npc:GetPivot()
		local target = groundPosition + Vector3.new(0, 3.5, 0)
		local direction = target - start.Position
		local goal
		if direction.Magnitude > 0.1 then
			goal = CFrame.lookAt(target, target + Vector3.new(direction.X, 0, direction.Z))
		else
			goal = start
		end
		local elapsed = 0
		while elapsed < duration and npc.Parent do
			elapsed += task.wait()
			npc:PivotTo(start:Lerp(goal, math.min(elapsed / duration, 1)))
		end
		if npc.Parent then
			npc:PivotTo(goal)
		end
	end

	-- Turn an NPC to face a direction without moving it.
	function WorldBuilder.face(npc, direction)
		local pos = npc:GetPivot().Position
		npc:PivotTo(CFrame.lookAt(pos, pos + direction))
	end

	---------------------------------------------------------------------
	-- The café
	---------------------------------------------------------------------

	local function buildCafe(root, StoryData)
		local cafe = make("Folder", { Name = "Cafe" }, root)
		local refs = { stations = {}, shop = {} }

		block(cafe, "Floor", Vector3.new(60, 1, 40), Vector3.new(0, -0.4, 0), PINK)
		block(cafe, "BackWall", Vector3.new(60, 14, 1), Vector3.new(0, 7, -20.5), CREAM)
		block(cafe, "LeftWall", Vector3.new(1, 14, 40), Vector3.new(-30.5, 7, 0), CREAM)
		block(cafe, "RightWall", Vector3.new(1, 14, 40), Vector3.new(30.5, 7, 0), CREAM)
		block(cafe, "FrontWallL", Vector3.new(26, 14, 1), Vector3.new(-17, 7, 20.5), CREAM)
		block(cafe, "FrontWallR", Vector3.new(26, 14, 1), Vector3.new(17, 7, 20.5), CREAM)
		block(cafe, "DoorFrame", Vector3.new(8, 4, 1), Vector3.new(0, 12, 20.5), CREAM)

		local nameSign = block(cafe, "CafeSign", Vector3.new(24, 4, 0.5), Vector3.new(0, 11, -19.75), CREAM)
		sign(nameSign, "🌙 Mochi Moon Café ☕", Enum.NormalId.Back)

		-- Counter
		local counter = block(cafe, "Counter", Vector3.new(20, 4, 3), Vector3.new(0, 2, -8), BROWN)
		block(cafe, "CounterTop", Vector3.new(20.4, 0.4, 3.4), Vector3.new(0, 4.2, -8), CREAM)
		refs.counterPrompt = prompt(counter, "Serve order", "Counter")
		refs.customerSpot = Vector3.new(0, 0, -4)
		refs.customerDoor = Vector3.new(0, 0, 19)

		-- Stations behind the counter
		local stationLayout = {
			{ item = "Latte", name = "Espresso", pos = Vector3.new(-8, 2, -17.5), size = Vector3.new(4, 4, 3), color = Color3.fromRGB(90, 80, 85), label = "☕ Espresso" },
			{ item = "StrawberryMilk", name = "Fridge", pos = Vector3.new(0, 3, -17.5), size = Vector3.new(4, 6, 3), color = Color3.fromRGB(255, 235, 240), label = "🍓 Fridge" },
			{ item = "Mochi", name = "MochiTray", pos = Vector3.new(8, 2, -17.5), size = Vector3.new(4, 4, 3), color = MINT, label = "🍡 Mochi" },
		}
		for _, s in ipairs(stationLayout) do
			local part = block(cafe, s.name, s.size, s.pos, s.color)
			floatingLabel(part, s.label, s.size.Y / 2 + 1)
			local info = StoryData.Menu[s.item]
			refs.stations[s.item] = { part = part, prompt = prompt(part, "Make " .. info.label, s.label, 1.2) }
		end

		-- Theo stands behind the counter
		refs.theo = WorldBuilder.makeNPC("Theo ☕", Color3.fromRGB(255, 160, 185), Color3.fromRGB(255, 220, 190), Vector3.new(14, 0, -13), Vector3.new(0, 0, 1), cafe)

		-- Shop pads along the right wall
		for i, upgrade in ipairs(StoryData.Upgrades) do
			local pad = block(cafe, "Shop_" .. upgrade.id, Vector3.new(6, 0.4, 6), Vector3.new(25, 0.2, -10 + (i - 1) * 9), Color3.fromRGB(255, 190, 210), { Material = Enum.Material.Neon })
			local label = floatingLabel(pad, upgrade.name .. "\n" .. upgrade.cost .. " coins — " .. upgrade.desc, 3)
			label.Parent.Size = UDim2.fromOffset(240, 70)
			refs.shop[upgrade.id] = { pad = pad, prompt = prompt(pad, "Buy (" .. upgrade.cost .. " coins)", upgrade.name), label = label }
		end

		-- Photo wall (clue)
		local photos = block(cafe, "PhotoWall", Vector3.new(0.4, 6, 12), Vector3.new(-29.8, 7, 0), CREAM)
		sign(photos, "📸 Employee of the Month 📸\n🙂 🙂 🙂 🙂 🙂", Enum.NormalId.Right, Color3.fromRGB(255, 250, 240))
		refs.photosPrompt = prompt(photos, "Look", "Photo Wall")

		-- Locker + camera (clues)
		local locker = block(cafe, "Locker", Vector3.new(4, 8, 3), Vector3.new(-24, 4, -18.5), Color3.fromRGB(170, 190, 230))
		floatingLabel(locker, "Your Locker", 5)
		refs.lockerPrompt = prompt(locker, "Open", "Locker")

		local camera = block(cafe, "Camera", Vector3.new(1.2, 1.2, 2), Vector3.new(-16, 12, -19.5), Color3.fromRGB(30, 30, 30))
		camera.CFrame = CFrame.lookAt(camera.Position, locker.Position)
		block(cafe, "CameraLight", Vector3.new(0.3, 0.3, 0.3), camera.Position + Vector3.new(0, 0.8, 0), Color3.fromRGB(255, 0, 0), { Material = Enum.Material.Neon, CanCollide = false })
		refs.cameraPrompt = prompt(camera, "Look", "Camera")
		refs.cameraPrompt.MaxActivationDistance = 16

		-- Tables
		for _, pos in ipairs({ Vector3.new(-16, 0, 8), Vector3.new(-6, 0, 12), Vector3.new(12, 0, 10) }) do
			local top = block(cafe, "TableTop", Vector3.new(0.4, 5, 5), Vector3.zero, CREAM, { Shape = Enum.PartType.Cylinder })
			top.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90))
			block(cafe, "TableLeg", Vector3.new(0.6, 3, 0.6), pos + Vector3.new(0, 1.5, 0), BROWN)
		end

		-- Decor (hidden until you buy Cute Decor)
		local decor = make("Folder", { Name = "Decor" }, cafe)
		for x = -26, 26, 4 do
			block(decor, "FairyLight", Vector3.new(0.8, 0.8, 0.8), Vector3.new(x, 13, -19.6), Color3.fromRGB(255, 150, 200), { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, CanCollide = false })
		end
		for _, x in ipairs({ -6, 6 }) do
			block(decor, "Pot", Vector3.new(2, 2, 2), Vector3.new(x, 1, 18), BROWN)
			block(decor, "Plant", Vector3.new(3, 3, 3), Vector3.new(x, 3.5, 18), Color3.fromRGB(140, 210, 150), { Shape = Enum.PartType.Ball })
		end
		local heart = block(decor, "HeartSign", Vector3.new(8, 4, 0.4), Vector3.new(-18, 8, -19.8), PINK)
		sign(heart, "💖 thank u for visiting 💖", Enum.NormalId.Back)
		refs.decor = decor

		make("SpawnLocation", {
			Name = "CafeSpawn",
			Size = Vector3.new(6, 1, 6),
			Position = Vector3.new(0, 0.5, 10),
			Anchored = true,
			Neutral = true,
			Color = PINK,
			Material = Enum.Material.SmoothPlastic,
			Duration = 0,
		}, cafe)
		refs.spawn = CFrame.new(-4, 4, 0) -- facing the counter

		return refs
	end

	---------------------------------------------------------------------
	-- The fake bedroom (secretly under the café)
	---------------------------------------------------------------------

	local function buildBedroom(root)
		local O = Vector3.new(300, 0, 0)
		local room = make("Folder", { Name = "Bedroom" }, root)
		local refs = { prompts = {} }

		block(room, "Floor", Vector3.new(30, 1, 30), O + Vector3.new(0, -0.4, 0), Color3.fromRGB(230, 200, 180), { Material = Enum.Material.WoodPlanks })
		block(room, "Ceiling", Vector3.new(32, 1, 32), O + Vector3.new(0, 12.5, 0), LAVENDER)
		block(room, "BackWall", Vector3.new(30, 12, 1), O + Vector3.new(0, 6, -15.5), LAVENDER)
		block(room, "FrontWall", Vector3.new(30, 12, 1), O + Vector3.new(0, 6, 15.5), LAVENDER)
		block(room, "LeftWall", Vector3.new(1, 12, 30), O + Vector3.new(-15.5, 6, 0), LAVENDER)
		block(room, "RightWall", Vector3.new(1, 12, 30), O + Vector3.new(15.5, 6, 0), LAVENDER)

		local lamp = block(room, "Lamp", Vector3.new(2, 0.5, 2), O + Vector3.new(0, 11.8, 0), Color3.fromRGB(255, 240, 200), { Material = Enum.Material.Neon })
		make("PointLight", { Brightness = 1.5, Range = 30, Color = Color3.fromRGB(255, 220, 200) }, lamp)

		-- Bed + plushie
		block(room, "Bed", Vector3.new(8, 2, 12), O + Vector3.new(-9, 1, -8), PINK)
		block(room, "Pillow", Vector3.new(6, 1, 2.5), O + Vector3.new(-9, 2.5, -12.5), Color3.new(1, 1, 1))
		local plushie = block(room, "Plushie", Vector3.new(1.8, 1.8, 1.8), O + Vector3.new(-7, 3, -10), Color3.new(1, 1, 1), { Shape = Enum.PartType.Ball })
		refs.prompts.plushie = prompt(plushie, "Hug", "Bunny Plushie")

		-- The "window" (it's painted on)
		local window = block(room, "Window", Vector3.new(8, 5, 0.2), O + Vector3.new(3, 7, -14.9), Color3.fromRGB(170, 215, 255))
		sign(window, "☀️     ☁️\n   ☁️", Enum.NormalId.Back, Color3.fromRGB(170, 215, 255))
		block(room, "CurtainL", Vector3.new(1.2, 6, 0.4), O + Vector3.new(-1.4, 7, -14.6), Color3.fromRGB(255, 180, 200))
		block(room, "CurtainR", Vector3.new(1.2, 6, 0.4), O + Vector3.new(7.4, 7, -14.6), Color3.fromRGB(255, 180, 200))
		refs.prompts.window = prompt(window, "Look outside", "Window")

		-- Calendar
		local calendar = block(room, "Calendar", Vector3.new(3, 4, 0.2), O + Vector3.new(14.9, 7, -6), Color3.new(1, 1, 1))
		calendar.CFrame = CFrame.new(calendar.Position) * CFrame.Angles(0, math.rad(90), 0)
		sign(calendar, "📅\nDAY 1 ♡", Enum.NormalId.Front, Color3.new(1, 1, 1))
		refs.prompts.calendar = prompt(calendar, "Read", "Calendar")

		-- Desk with locked drawer
		local desk = block(room, "Desk", Vector3.new(6, 3, 3), O + Vector3.new(10, 1.5, 8), BROWN)
		refs.prompts.drawer = prompt(desk, "Open drawer", "Desk")

		-- Door out
		local door = block(room, "Door", Vector3.new(5, 9, 0.4), O + Vector3.new(0, 4.5, 15.1), Color3.fromRGB(200, 150, 170))
		sign(door, "🚪", Enum.NormalId.Front)
		refs.prompts.door = prompt(door, "Open", "Door")

		for _, p in pairs(refs.prompts) do
			p.Enabled = false
		end

		refs.spawn = CFrame.new(O + Vector3.new(-4, 3, -6))
		refs.doorSpot = O + Vector3.new(0, 0, 12)
		return refs
	end

	---------------------------------------------------------------------
	-- The street outside
	---------------------------------------------------------------------

	local function buildOutside(root)
		local O = Vector3.new(600, 0, 0)
		local street = make("Folder", { Name = "Outside" }, root)
		block(street, "Road", Vector3.new(60, 1, 40), O + Vector3.new(0, -0.4, 0), Color3.fromRGB(60, 60, 70), { Material = Enum.Material.Asphalt })
		block(street, "Sidewalk", Vector3.new(60, 1.2, 8), O + Vector3.new(0, -0.3, -16), Color3.fromRGB(150, 150, 160), { Material = Enum.Material.Concrete })
		block(street, "CafeBack", Vector3.new(30, 14, 1), O + Vector3.new(0, 7, -20.5), CREAM)
		for _, x in ipairs({ -15, 15 }) do
			block(street, "LampPost", Vector3.new(0.6, 12, 0.6), O + Vector3.new(x, 6, -12), Color3.fromRGB(40, 40, 50))
			local bulb = block(street, "Bulb", Vector3.new(1.4, 1.4, 1.4), O + Vector3.new(x, 12.5, -12), Color3.fromRGB(255, 230, 170), { Material = Enum.Material.Neon, Shape = Enum.PartType.Ball })
			make("PointLight", { Brightness = 2, Range = 24, Color = Color3.fromRGB(255, 220, 160) }, bulb)
		end
		return {
			spawn = CFrame.new(O + Vector3.new(0, 3, -12)) * CFrame.Angles(0, math.rad(180), 0),
			miloSpot = O + Vector3.new(6, 0, 4),
		}
	end

	---------------------------------------------------------------------

	function WorldBuilder.build(StoryData)
		local old = workspace:FindFirstChild("MochiMoon")
		if old then
			old:Destroy()
		end
		local root = make("Folder", { Name = "MochiMoon" }, workspace)
		local npcs = make("Folder", { Name = "NPCs" }, root)
		return {
			cafe = buildCafe(root, StoryData),
			bedroom = buildBedroom(root),
			outside = buildOutside(root),
			npcFolder = npcs,
		}
	end

	return WorldBuilder
end)()
local World = WorldBuilder.build(StoryData)
print("[MochiMoon] World built! Waiting for a player...")

---------------------------------------------------------------------
-- Remotes (server <-> player's screen)
---------------------------------------------------------------------

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function newRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local DialogueRemote = newRemote("Dialogue") -- server -> client: show lines
local DialogueDoneRemote = newRemote("DialogueDone") -- client -> server: which choices were picked
local HUDRemote = newRemote("HUD") -- server -> client: coins, day, order...
local EffectRemote = newRemote("Effect") -- server -> client: fades, lighting, popups

---------------------------------------------------------------------
-- Saving
---------------------------------------------------------------------

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("MochiMoonCafe_v1")
	end)
	if ok then
		store = result
	end
end

local function newData(foundEndings)
	return { coins = 0, day = 1, theo = 0, milo = 0, upgrades = {}, flags = {}, endings = foundEndings or {} }
end

local function loadData(player)
	local data = newData()
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			for key, value in pairs(saved) do
				data[key] = value
			end
		elseif not ok then
			warn("[MochiMoon] Couldn't load save (turn on API access in Studio to test saving):", saved)
		end
	end
	return data
end

local function saveData(player, data)
	if not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, data)
	end)
	if not ok then
		warn("[MochiMoon] Couldn't save:", err)
	end
end

---------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------

local sessions = {}

local function effect(session, name, arg)
	EffectRemote:FireClient(session.player, name, arg)
end

local function whisper(session, text)
	effect(session, "whisper", text)
end

local function sendHUD(session)
	local d = session.data
	local order = session.currentOrder and StoryData.Menu[session.currentOrder]
	local holding = session.holding and StoryData.Menu[session.holding]
	HUDRemote:FireClient(session.player, {
		coins = d.coins,
		day = d.day,
		order = order and (order.emoji .. " " .. order.label) or nil,
		holding = holding and (holding.emoji .. " " .. holding.label) or nil,
		objective = session.objective,
		timer = session.timer,
	})
end

local function setObjective(session, text)
	session.objective = text
	sendHUD(session)
end

local function alive(session)
	return session.player.Parent ~= nil
end

local function teleport(session, cframe)
	session.area = cframe
	local player = session.player
	local character = player.Character or player.CharacterAdded:Wait()
	if character:WaitForChild("HumanoidRootPart", 5) then
		character:PivotTo(cframe)
	end
end

local function clearNPCs()
	World.npcFolder:ClearAllChildren()
end

-- Shows lines on the player's screen and waits until they finish.
-- Returns which choice was picked for each line (keys are line numbers as strings).
local function runDialogue(session, lines)
	if not lines or #lines == 0 then
		return {}
	end
	while session.inDialogue and alive(session) do
		task.wait(0.1)
	end
	session.dialogueId += 1
	local id = session.dialogueId
	session.inDialogue = true
	session.dialogueResult = nil
	DialogueRemote:FireClient(session.player, id, lines)

	while alive(session) and session.dialogueResult == nil do
		task.wait(0.1)
	end
	local picks = session.dialogueResult or {}
	session.dialogueResult = nil
	session.inDialogue = false

	-- Apply what the choices do (done on the server so it can't be faked)
	local result = {}
	for i, line in ipairs(lines) do
		if line.choices then
			local index = tonumber(picks[tostring(i)])
			if not index or not line.choices[index] then
				index = 1
			end
			local choice = line.choices[index]
			result[tostring(i)] = index
			if choice.effects then
				for stat, amount in pairs(choice.effects) do
					session.data[stat] = (session.data[stat] or 0) + amount
				end
			end
			if choice.flag then
				session.data.flags[choice.flag] = true
			end
		end
	end
	return result
end

DialogueDoneRemote.OnServerEvent:Connect(function(player, id, picks)
	local session = sessions[player]
	if session and session.inDialogue and id == session.dialogueId then
		session.dialogueResult = type(picks) == "table" and picks or {}
	end
end)

---------------------------------------------------------------------
-- Tycoon: upgrades, stations, serving
---------------------------------------------------------------------

local function applyUpgrades(session)
	local owned = session.data.upgrades
	for item, station in pairs(World.cafe.stations) do
		local needs = StoryData.Menu[item].needs
		local unlocked = not needs or owned[needs] == true
		station.prompt.Enabled = unlocked
		station.part.Transparency = unlocked and 0 or 0.6
		station.prompt.HoldDuration = owned.turbo and 0.3 or 1.2
	end
	for _, part in ipairs(World.cafe.decor:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Transparency = owned.decor and 0 or 1
			part.CanCollide = owned.decor == true and part.Name == "Pot"
		elseif part:IsA("SurfaceGui") then
			part.Enabled = owned.decor == true
		end
	end
	for _, upgrade in ipairs(StoryData.Upgrades) do
		local shop = World.cafe.shop[upgrade.id]
		shop.prompt.ActionText = owned[upgrade.id] and "Owned ✓" or ("Buy (" .. upgrade.cost .. " coins)")
	end
end

for item, station in pairs(World.cafe.stations) do
	station.prompt.Triggered:Connect(function(player)
		local session = sessions[player]
		if not session then
			return
		end
		if not session.shiftActive then
			whisper(session, "Wait for a customer first!")
			return
		end
		session.holding = item
		sendHUD(session)
	end)
end

World.cafe.counterPrompt.Triggered:Connect(function(player)
	local session = sessions[player]
	if not session or not session.currentOrder then
		return
	end
	if session.holding == session.currentOrder then
		session.holding = nil
		session.served = true
		sendHUD(session)
	elseif session.holding then
		whisper(session, "Oops! They wanted " .. StoryData.Menu[session.currentOrder].emoji .. " " .. StoryData.Menu[session.currentOrder].label)
	else
		whisper(session, "Make the order first at a station behind the counter!")
	end
end)

for _, upgrade in ipairs(StoryData.Upgrades) do
	World.cafe.shop[upgrade.id].prompt.Triggered:Connect(function(player)
		local session = sessions[player]
		if not session or session.data.day > 5 then
			return
		end
		local d = session.data
		if d.upgrades[upgrade.id] then
			whisper(session, "You already own this!")
		elseif d.coins < upgrade.cost then
			whisper(session, "You need " .. (upgrade.cost - d.coins) .. " more coins!")
		else
			d.coins -= upgrade.cost
			d.upgrades[upgrade.id] = true
			applyUpgrades(session)
			sendHUD(session)
			effect(session, "popup", "✨ Bought " .. upgrade.name .. "!")
			saveData(player, d)
		end
	end)
end

-- Things you can look at in the café
local function inspectHandler(promptObject, getLines)
	promptObject.Triggered:Connect(function(player)
		local session = sessions[player]
		if session and not session.inDialogue and session.data.day <= 5 then
			runDialogue(session, getLines(session.data.day))
		end
	end)
end
inspectHandler(World.cafe.photosPrompt, StoryData.Inspect.photos)
inspectHandler(World.cafe.lockerPrompt, StoryData.Inspect.locker)
inspectHandler(World.cafe.cameraPrompt, StoryData.Inspect.camera)

---------------------------------------------------------------------
-- Customers
---------------------------------------------------------------------

local CUSTOMER_NAMES = { "Bun", "Pip", "Sprinkle", "Momo", "Taro", "Biscuit", "Peach", "Yuzu", "Boba", "Cocoa" }
local PASTELS = {
	Color3.fromRGB(170, 210, 255),
	Color3.fromRGB(200, 255, 200),
	Color3.fromRGB(255, 230, 170),
	Color3.fromRGB(220, 190, 255),
	Color3.fromRGB(255, 200, 170),
}
local SKIN = Color3.fromRGB(255, 220, 190)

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
	local cafe = World.cafe
	local items = availableItems(session)
	local order = items[math.random(#items)]
	local info = StoryData.Menu[order]

	local npc = WorldBuilder.makeNPC(CUSTOMER_NAMES[math.random(#CUSTOMER_NAMES)], PASTELS[math.random(#PASTELS)], SKIN, cafe.customerDoor, Vector3.new(0, 0, -1), World.npcFolder)
	WorldBuilder.walk(npc, cafe.customerSpot, 2.5)
	WorldBuilder.setBubble(npc, info.emoji)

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
	effect(session, "popup", "+" .. earned .. " coins! 🪙")
	setObjective(session, "Nice! Waiting for the next customer...")

	WorldBuilder.setBubble(npc, "💖")
	task.wait(0.8)
	WorldBuilder.walk(npc, cafe.customerDoor, 2.5)
	npc:Destroy()
	task.wait(1)
end

-- The hooded customer (Milo). He talks instead of ordering.
local function runSpecialCustomer(session, special)
	local cafe = World.cafe
	local npc = WorldBuilder.makeNPC("???", Color3.fromRGB(35, 35, 45), Color3.fromRGB(35, 35, 45), cafe.customerDoor, Vector3.new(0, 0, -1), World.npcFolder)
	WorldBuilder.walk(npc, cafe.customerSpot, 4) -- walks in slowly
	WorldBuilder.setBubble(npc, "...")
	setObjective(session, "A customer is waiting...")
	runDialogue(session, special.lines)
	WorldBuilder.setBubble(npc, "")
	WorldBuilder.walk(npc, cafe.customerDoor, 2.5)
	npc:Destroy()
	task.wait(1)
end

---------------------------------------------------------------------
-- Days 1-5
---------------------------------------------------------------------

local function runDay(session)
	local d = session.data
	local dayInfo = StoryData.Days[d.day]

	effect(session, "lighting", dayInfo.mood)
	teleport(session, World.cafe.spawn)
	applyUpgrades(session)
	session.holding = nil
	setObjective(session, nil)
	effect(session, "fade", "in")
	effect(session, "title", dayInfo.title)
	task.wait(3)

	runDialogue(session, dayInfo.intro)

	session.shiftActive = true
	for i = 1, dayInfo.customers do
		if not alive(session) then
			return
		end
		if dayInfo.special and dayInfo.special.at == i then
			runSpecialCustomer(session, dayInfo.special)
		end
		serveCustomer(session)
	end
	session.shiftActive = false
	session.holding = nil
	if not alive(session) then
		return
	end

	setObjective(session, "Shift over! 🎉")
	runDialogue(session, dayInfo.outro)
	if dayInfo.outroMood then
		effect(session, "lighting", dayInfo.outroMood)
	end

	d.day += 1
	saveData(session.player, d)

	if d.day <= 5 then
		effect(session, "fade", "out")
		task.wait(1.5)
	end
end

---------------------------------------------------------------------
-- Day 6: the escape
---------------------------------------------------------------------

local function bedroomHandler(name, handler)
	World.bedroom.prompts[name].Triggered:Connect(function(player)
		local session = sessions[player]
		if session and session.escape and not session.inDialogue then
			handler(session)
		end
	end)
end

local E = StoryData.Escape

bedroomHandler("window", function(session)
	if session.escape.realized then
		whisper(session, "(It's just paint. There is no outside.)")
		return
	end
	runDialogue(session, E.window)
	effect(session, "lighting", "dark")
	session.escape.realized = true
end)

bedroomHandler("plushie", function(session)
	if session.escape.plushie then
		whisper(session, "(Just a bunny now.)")
		return
	end
	session.escape.plushie = true
	runDialogue(session, E.plushie)
end)

bedroomHandler("calendar", function(session)
	runDialogue(session, E.calendar)
	session.escape.code = true
end)

bedroomHandler("drawer", function(session)
	if session.escape.key then
		whisper(session, "(The drawer is empty now.)")
	elseif session.escape.code then
		runDialogue(session, E.drawer)
		session.escape.key = true
		setObjective(session, "You have the key! Get to the door!")
	else
		runDialogue(session, E.drawerLocked)
	end
end)

bedroomHandler("door", function(session)
	if session.escape.key then
		runDialogue(session, E.doorOpen)
		session.escape.out = true
	else
		runDialogue(session, E.doorLocked)
	end
end)

local function setBedroomPrompts(enabled)
	for _, p in pairs(World.bedroom.prompts) do
		p.Enabled = enabled
	end
end

local function playEnding(session, endingId)
	local ending = StoryData.Endings[endingId]
	runDialogue(session, ending.lines)
	session.data.endings[endingId] = true
	effect(session, "ending", ending.title)
	task.wait(5)

	local found = 0
	for _, id in ipairs(StoryData.EndingOrder) do
		if session.data.endings[id] then
			found += 1
		end
	end
	runDialogue(session, {
		{ text = "Thank you for playing Mochi Moon Café 🌙" },
		{ text = "Endings found: " .. found .. "/" .. #StoryData.EndingOrder .. ". Your choices change the ending... try again?" },
	})
end

local function runEscape(session)
	local d = session.data
	local bedroom = World.bedroom
	session.escape = {}
	session.currentOrder = nil
	session.holding = nil
	session.timer = nil

	effect(session, "fade", "out")
	task.wait(1)
	teleport(session, bedroom.spawn)
	effect(session, "lighting", "bedroom")
	task.wait(1.5)
	effect(session, "fade", "in")
	effect(session, "title", E.title)
	task.wait(3)

	runDialogue(session, E.wake)
	setObjective(session, "Get ready for work")
	bedroom.prompts.window.Enabled = true
	while alive(session) and not session.escape.realized do
		task.wait(0.2)
	end
	if not alive(session) then
		return
	end

	-- The real game starts: find the way out before Theo comes down
	setBedroomPrompts(true)
	setObjective(session, "ESCAPE before Theo comes down! Search the room.")
	local timeLeft = d.flags.necklace and 120 or 180 -- the necklace lets him track you...
	local nextCall = 20
	local callIndex = 1
	while alive(session) and not session.escape.out and timeLeft > 0 do
		task.wait(1)
		if not session.inDialogue then
			timeLeft -= 1
			nextCall -= 1
			if nextCall <= 0 then
				whisper(session, E.theoCalls[callIndex])
				effect(session, "flicker")
				callIndex = callIndex % #E.theoCalls + 1
				nextCall = 25
			end
		end
		session.timer = timeLeft
		sendHUD(session)
	end
	setBedroomPrompts(false)
	session.timer = nil
	setObjective(session, nil)
	if not alive(session) then
		return
	end

	local endingId
	if session.escape.out then
		effect(session, "fade", "out")
		task.wait(1.2)
		teleport(session, World.outside.spawn)
		effect(session, "lighting", "outside")
		if d.milo >= 3 then
			endingId = "good"
			WorldBuilder.makeNPC("Milo", Color3.fromRGB(35, 35, 45), SKIN, World.outside.miloSpot, Vector3.new(0, 0, -1), World.npcFolder)
		elseif d.flags.necklace then
			endingId = "tracked"
		else
			endingId = "escaped"
		end
		task.wait(1)
		effect(session, "fade", "in")
		task.wait(1)
	else
		endingId = "caught"
		effect(session, "lighting", "dark")
		local theo = WorldBuilder.makeNPC("Theo ☕", Color3.fromRGB(255, 160, 185), Color3.fromRGB(255, 220, 190), bedroom.doorSpot, Vector3.new(0, 0, -1), World.npcFolder)
		WorldBuilder.setBubble(theo, "♡")
	end

	playEnding(session, endingId)

	-- Start over, but remember which endings were found
	clearNPCs()
	session.escape = nil
	session.data = newData(d.endings)
	saveData(session.player, session.data)
end

---------------------------------------------------------------------
-- Players
---------------------------------------------------------------------

local function onPlayerAdded(player)
	print("[MochiMoon] " .. player.Name .. " joined. Starting the story!")
	local session = {
		player = player,
		data = loadData(player),
		dialogueId = 0,
		inDialogue = false,
	}
	sessions[player] = session

	-- If they respawn (fell off, reset), put them back where the story is
	player.CharacterAdded:Connect(function(character)
		if session.area then
			character:WaitForChild("HumanoidRootPart", 5)
			task.wait(0.1)
			character:PivotTo(session.area)
		end
	end)

	if not player.Character then
		player.CharacterAdded:Wait()
	end
	task.wait(2) -- give their screen a moment to load

	while alive(session) do
		if session.data.day <= 5 then
			runDay(session)
		else
			runEscape(session)
		end
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
-- In Studio, you can join before this script is ready, so also start for anyone already here
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if session then
		saveData(player, session.data)
		sessions[player] = nil
		clearNPCs()
	end
end)

game:BindToClose(function()
	for player, session in pairs(sessions) do
		saveData(player, session.data)
	end
end)
