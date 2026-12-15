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
local MarketplaceService = game:GetService("MarketplaceService")

local StoryData = (function()
	--[[
		StoryData
		All the words in the game live here: story, chatter, fortunes, posters, shop items.
		Rewrite anything you like without touching the code.

		A dialogue line:   { speaker = "Theo", text = "Hello {name}." }
		Speakers: Theo, Hooded, Milo, You, Note, Phone  (leave it out for narration)
		{name} becomes the player's display name.

		Optional on a line:
			effect = "flicker" | "fadeout"
			choices = { { text = "...", effects = { theo = 1 }, flag = "x", reply = {...} } }

		Hidden stats: theo (trust in Theo), milo (trust in the hooded customer).
		milo >= 3 at the end unlocks the good ending.
	]]

	local StoryData = {}

	StoryData.Menu = {
		-- hands = which hand animation plays when you make it (brew, pour, mix, grab)
		-- color = the colour of the drink/food you see in your hand
		Latte = { label = "Honey Latte", price = 10, station = "Espresso", hands = "brew", color = Color3.fromRGB(214, 170, 120) },
		StrawberryMilk = { label = "Strawberry Milk", price = 12, station = "Fridge", hands = "pour", color = Color3.fromRGB(255, 186, 200) },
		Mochi = { label = "Sakura Mochi", price = 15, station = "MochiTray", needs = "mochi", hands = "grab", color = Color3.fromRGB(255, 205, 220) },
	}

	StoryData.Upgrades = {
		{ id = "mochi", name = "Mochi Tray", cost = 30, desc = "Sell sakura mochi" },
		{ id = "turbo", name = "Brass Espresso", cost = 45, desc = "Brew orders faster" },
		{ id = "decor", name = "Fairy Lights", cost = 70, desc = "Customers tip more" },
	}

	---------------------------------------------------------------------
	-- The five shifts
	---------------------------------------------------------------------

	StoryData.Days = {
		[1] = {
			title = "Day One",
			subtitle = "the new barista",
			mood = "day1",
			customers = 3,
			intro = {
				{ text = "The bell above the door gives a tiny ring. The whole café smells like honey and warm bread." },
				{ speaker = "Theo", text = "Oh! You came. You actually came." },
				{ speaker = "Theo", text = "Sorry, sorry. I'm Theo. I own this place. Well, me and the bank." },
				{ speaker = "Theo", text = "Welcome to Mochi Moon. We open in the evening, when the street lanterns come on. It's prettier that way." },
				{ speaker = "Theo", text = "Here's your apron. I hope it fits." },
				{ speaker = "You", text = "(It fits perfectly. Like it was made for me.)" },
				{ speaker = "Theo", text = "The job is simple. Make the order at a station behind the counter, then bring it to the front counter." },
				{
					speaker = "Theo",
					text = "If we do well, we can make this place even cozier. Together.",
					choices = {
						{ text = "Let's do it.", effects = { theo = 1 }, reply = { speaker = "Theo", text = "I knew I picked the right person." } },
						{ text = "So... is the pay good?", reply = { speaker = "Theo", text = "Ha. Honest. I like that about you." } },
					},
				},
			},
			chatter = {
				"You're a natural.",
				"Careful, the steam wand bites.",
				"Regulars always come back. Always.",
				"I'm so glad it's you.",
			},
			outro = {
				{ speaker = "Theo", text = "That was a wonderful first shift, {name}." },
				{ speaker = "Theo", text = "Take a cookie for the walk home. The lanterns make the street look like a dream at night." },
				{ speaker = "Theo", text = "See you tomorrow. I'll be waiting." },
			},
		},

		[2] = {
			title = "Day Two",
			subtitle = "strawberry",
			mood = "day2",
			customers = 4,
			intro = {
				{ speaker = "Theo", text = "Good evening! I baked something. Close your eyes." },
				{ text = "A little strawberry shortcake, with your name piped on top in pink icing." },
				{ speaker = "Theo", text = "Strawberry is your favorite, right?" },
				{
					speaker = "You",
					text = "(...Did I ever tell him that?)",
					choices = {
						{ text = "Lucky guess?", reply = { speaker = "Theo", text = "I'm just good at noticing people." } },
						{ text = "That's so sweet. Thank you.", effects = { theo = 1 }, reply = { speaker = "Theo", text = "Anything for my favorite barista." } },
					},
				},
			},
			special = {
				at = 2,
				lines = {
					{ text = "A customer in a dark hood stands at the counter. He doesn't look at the menu." },
					{ speaker = "Hooded", text = "..." },
					{
						speaker = "Hooded",
						text = "How long have you worked here?",
						choices = {
							{ text = "Two days. Why?", effects = { milo = 1 }, reply = { speaker = "Hooded", text = "Two days. Okay. There's still time." } },
							{ text = "Sorry, I can't chat. Next!", reply = { speaker = "Hooded", text = "...Right. Sorry." } },
						},
					},
					{ text = "He leaves without ordering. There's a napkin on the counter where his hand was." },
					{ text = "Two words, pressed so hard the pen tore the paper: GET OUT.", effect = "flicker" },
				},
			},
			chatter = {
				"Did you eat the cake? I watched you— I mean, I hoped you would.",
				"That hooded guy is always outside. Always.",
				"You smell like strawberries today.",
				"Don't worry about the napkin. People are strange.",
			},
			outro = {
				{ speaker = "Theo", text = "Was that hooded guy bothering you? He's been standing across the street for weeks." },
				{ speaker = "Theo", text = "If he scares you, tell me. I'll handle it. Nothing is going to happen to you here." },
			},
		},

		[3] = {
			title = "Day Three",
			subtitle = "a note",
			mood = "day3",
			outroMood = "day3late",
			customers = 4,
			intro = {
				{ text = "There's a folded note taped to your locker. The handwriting is very neat." },
				{ speaker = "Note", text = "\"I saw you walking home last night. You always take the dark way past the shrine. It isn't safe.\"" },
				{
					speaker = "You",
					text = "(Who wrote this...?)",
					choices = {
						{
							text = "Show Theo",
							effects = { theo = 1 },
							reply = { speaker = "Theo", text = "That's horrible. It's him, the hooded one, I know it. From now on I'll walk you home. No arguments." },
						},
						{
							text = "Keep it to yourself",
							effects = { milo = 1 },
							flag = "keptNote",
							reply = { speaker = "You", text = "(I'll keep this. Just in case.)" },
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
						text = "The note on your locker.",
						choices = {
							{ text = "Stop following me.", reply = { speaker = "Hooded", text = "I'm not the one following you." } },
							{ text = "...What do you want?", effects = { milo = 1 }, reply = { speaker = "Hooded", text = "Look at the photo wall. Count the baristas. Then ask yourself where they went." } },
						},
					},
				},
			},
			chatter = {
				"I'll walk you home tonight. I already know the way.",
				"The shrine path is so dark. You shouldn't go alone.",
				"I put a new camera in the staff room. For safety.",
				"You're the best one I've ever had.",
			},
			outro = {
				{ speaker = "Theo", text = "You look pale. Here, chamomile. It helps you sleep." },
				{ speaker = "Theo", text = "Oh, and I installed a camera in the staff room. With that man around, you can't be too careful." },
			},
		},

		[4] = {
			title = "Day Four",
			subtitle = "a gift",
			mood = "day4",
			customers = 4,
			intro = {
				{ text = "Rain taps on the windows. Theo is waiting by the door with a small velvet box." },
				{ speaker = "Theo", text = "I got you something." },
				{ text = "A thin silver necklace with a tiny key charm. It's warm, like he's been holding it for a long time." },
				{
					speaker = "Theo",
					text = "So you'll always find your way back here. Will you wear it?",
					choices = {
						{ text = "Put it on", effects = { theo = 1 }, flag = "necklace", reply = { speaker = "Theo", text = "Perfect. Now you're really part of the Mochi Moon family." } },
						{ text = "Maybe later...", reply = { speaker = "Theo", text = "...Of course. Later.", effect = "flicker" } },
					},
				},
			},
			special = {
				at = 2,
				lines = {
					{ speaker = "Hooded", text = "Please. Just listen. My name is Milo. I worked here before you." },
					{ speaker = "Milo", text = "Whatever he gives you to drink, don't—" },
					{ speaker = "Theo", text = "Milo.", effect = "flicker" },
					{ speaker = "Theo", text = "I told you. You're not welcome here anymore." },
					{ text = "Milo backs out into the rain. He doesn't stop looking at you until the door closes." },
					{ speaker = "Theo", text = "I'm sorry you had to see that. I had to let him go. He was... obsessed. With the job. With me." },
					{
						speaker = "You",
						text = "(...)",
						choices = {
							{ text = "Is that true?", effects = { milo = 1 }, reply = { speaker = "Theo", text = "Would I ever lie to you?" } },
							{ text = "Thank you for handling it", effects = { theo = 1 }, reply = { speaker = "Theo", text = "I'll always protect you. Always." } },
						},
					},
				},
			},
			chatter = {
				"The rain is nice. Nobody can hear anything in the rain.",
				"Is the necklace comfortable?",
				"Milo used to stand right where you're standing.",
				"Don't look at the camera. Just act natural.",
			},
			outro = {
				{ text = "You open your locker to get your coat." },
				{ text = "The new camera isn't pointed at the register." },
				{ text = "It's pointed at you.", effect = "flicker" },
				{ speaker = "Theo", text = "Get home safe. I'll be watching— I mean, I'll be waiting. For tomorrow." },
			},
		},

		[5] = {
			title = "Day Five",
			subtitle = "closing time",
			mood = "day5",
			customers = 3,
			intro = {
				{ text = "The rain hasn't stopped. The bench across the street, where the hooded man always waits, is empty." },
				{ speaker = "Theo", text = "Big night. We're closing late. Just you and me." },
				{ speaker = "Theo", text = "I locked the back door so nobody bothers us." },
			},
			chatter = {
				"Just a few more customers.",
				"You'll love the room I made for you— the, um. The staff room.",
				"Don't you ever want to stay? Forever?",
				"Almost closing time.",
			},
			outro = {
				{ speaker = "Theo", text = "We did it. Best team ever." },
				{ speaker = "Theo", text = "I made you my special tea. Honey and lavender. Drink it while it's warm." },
				{
					speaker = "You",
					text = "(...)",
					choices = {
						{ text = "Drink it", reply = { speaker = "You", text = "(It's sweet. Really sweet. Too sweet.)" } },
						{
							text = "I'm not thirsty",
							reply = {
								{ speaker = "Theo", text = "Drink it, {name}." },
								{ speaker = "Theo", text = "...Please. I made it just for you." },
								{ speaker = "You", text = "(You take a small sip. It's sweet. Too sweet.)" },
							},
						},
					},
				},
				{ text = "The lamps look so soft. The floor tilts like a boat.", effect = "fadeout" },
				{ speaker = "Theo", text = "Shh. It's okay. You're home now." },
			},
		},
	}

	---------------------------------------------------------------------
	-- Day six: waking up
	---------------------------------------------------------------------

	StoryData.Escape = {
		title = "Day Six",
		subtitle = "good morning",
		wake = {
			{ text = "You wake up in a soft, warm bed. Sunlight, fairy lights, your bunny plushie." },
			{ speaker = "You", text = "(...My room?)" },
			{ speaker = "You", text = "(The tea. The café. Was all of that just a strange dream?)" },
			{ speaker = "You", text = "(I should get ready for work. Let me check the weather.)" },
		},
		window = {
			{ text = "You open the curtains." },
			{ text = "The sun doesn't move. The clouds don't move." },
			{ text = "They're painted on the wall.", effect = "flicker" },
			{ speaker = "You", text = "(This isn't my room.)" },
			{ speaker = "You", text = "(It's a copy of my room. Every little thing. Even the scratch on the desk.)" },
			{ speaker = "Theo", text = "(from upstairs) Good morning! Breakfast soon. Stay in bed, okay?" },
			{ speaker = "You", text = "(It wasn't a dream. I have to get out. Now.)" },
		},
		plushie = {
			{ text = "Your bunny plushie. The seam on its back has been stitched shut with pink thread." },
			{ text = "Something hard is inside. A name tag: MILO, Employee of the Month." },
			{
				text = "Scratched on the back, in tiny letters: \"the code is the day he hired you\"",
				choices = {
					{ text = "Keep the name tag (proof)", effects = { milo = 1 }, reply = { speaker = "You", text = "(Milo was telling the truth. I'm keeping this.)" } },
					{ text = "Put it back", reply = { speaker = "You", text = "(I can't think about this right now.)" } },
				},
			},
		},
		calendar = {
			{ text = "A calendar. One day is circled in pink, again and again, until the paper tore." },
			{ text = "Underneath it says: \"Day One. They finally came.\"" },
			{ speaker = "You", text = "(The day I started... that could be the code.)" },
		},
		polaroids = {
			{ text = "A corkboard covered in polaroids." },
			{ text = "You walking home. You at the café window. You waiting for the bus." },
			{ text = "You, asleep.", effect = "flicker" },
			{ speaker = "You", text = "(When did he take these?)" },
		},
		drawerLocked = {
			{ text = "The drawer has a small four-digit lock." },
		},
		drawer = {
			{ text = "Click. The drawer slides open." },
			{ text = "A pink notebook and a heart-shaped key." },
			{ speaker = "Note", text = "\"Day Three. Left a note on their locker and blamed it on Milo. Now they'll let me walk them home.\"" },
			{ speaker = "You", text = "(It was him. It was always him.)", effect = "flicker" },
			{ text = "You take the key." },
		},
		doorLocked = {
			{ text = "Locked. The keyhole is shaped like a heart." },
		},
		doorOpen = {
			{ text = "The key fits. The door opens onto narrow stairs." },
			{ text = "Up, and up, and up. Then the smell of honey and bread. The café's back door." },
		},
		theoCalls = {
			"Theo: \"{name}, the pancakes are almost ready!\"",
			"Theo: \"Are you awake? I can hear you walking around.\"",
			"Theo: \"Don't touch anything, okay? I made it all perfect for you.\"",
			"footsteps on the stairs...",
			"Theo: \"Coming down soon.\"",
		},
	}

	StoryData.Endings = {
		caught = {
			title = "Employee of the Month",
			kind = "Bad Ending",
			lines = {
				{ speaker = "Theo", text = "There you are.", effect = "flicker" },
				{ speaker = "Theo", text = "Did you have a bad dream? You were trying so hard to leave." },
				{ speaker = "Theo", text = "Silly. Everything you need is right here." },
				{ speaker = "Theo", text = "Breakfast first. Then we'll start Day One again. Together. Forever." },
			},
		},
		good = {
			title = "Last Call",
			kind = "Good Ending",
			lines = {
				{ speaker = "Milo", text = "{name}! Over here!" },
				{ speaker = "Milo", text = "I've watched this place every night for weeks. I'm sorry I couldn't just say it." },
				{ speaker = "Milo", text = "The note on your locker? That was him. He did the same thing to me." },
				{ speaker = "Milo", text = "But this time there's proof. The police are on their way." },
				{ speaker = "You", text = "(The sky is real. The rain is cold. It's really over.)" },
			},
		},
		tracked = {
			title = "Always Open",
			kind = "Secret Ending",
			lines = {
				{ speaker = "You", text = "(I'm out. I'm actually out.)" },
				{ text = "The tiny key charm on your necklace blinks. Red.", effect = "flicker" },
				{ speaker = "Phone", text = "1 new message from Theo" },
				{ speaker = "Phone", text = "\"You forgot your apron. Don't worry, I'll bring it to you. I know exactly where you are.\"" },
			},
		},
		escaped = {
			title = "Closing Time",
			kind = "Ending",
			lines = {
				{ speaker = "You", text = "(Cold air. Streetlights. I'm free.)" },
				{ text = "Across the street, someone in a hood gives you a small nod, then disappears into the rain." },
				{ speaker = "You", text = "(I should have listened to him.)" },
			},
		},
	}
	StoryData.EndingOrder = { "good", "escaped", "tracked", "caught" }

	StoryData.Inspect = {
		photos = function(day)
			local lines = {
				{ text = "Polaroids of past baristas. Five of them in five years. Every one says Employee of the Month." },
				{ text = "None of them are on the staff list anymore. They must have moved on. Right?" },
			}
			if day >= 3 then
				table.insert(lines, { text = "The newest photo is labeled MILO. His face has been scribbled out in pink marker.", effect = "flicker" })
			end
			return lines
		end,
		locker = function(day)
			if day >= 4 then
				return { { text = "Your locker. Your things are in a slightly different order than you left them." } }
			end
			return { { text = "Your locker. Your apron hangs inside, ironed, with a tiny moon pin on the strap." } }
		end,
		camera = function(day)
			if day >= 4 then
				return { { text = "The little red light turns to follow you.", effect = "flicker" } }
			end
			return { { text = "A security camera. Theo said it's for safety." } }
		end,
	}

	---------------------------------------------------------------------
	-- Lobby: notice board, fortunes, shop
	---------------------------------------------------------------------

	StoryData.Notices = {
		{ title = "NOW HIRING", body = "Mochi Moon Café\nfriendly barista wanted\nevenings only\nask for Theo" },
		{ title = "LANTERN FESTIVAL", body = "every night this week\nfollow the lights\ndown Sakura Street" },
		{ title = "MISSING", body = "Milo Arai, 19\nlast seen leaving work\non Sakura Street\nplease call if seen" },
	}

	StoryData.Fortunes = {
		"Great Blessing. Something sweet is waiting for you.",
		"Blessing. A new job will change your life.",
		"Small Blessing. Wear something pink today.",
		"Blessing. A stranger will tell you the truth.",
		"Small Blessing. Drink your tea slowly.",
		"Uncertain. Someone is thinking about you. Constantly.",
		"Blessing. You will be remembered forever.",
		"Curse. Do not stay late.",
		"Great Blessing. Your favorite flavor is strawberry.",
		"Uncertain. Count the photos on the wall.",
	}

	-- Things to buy at the Sakura Goods stall (with petals you collect)
	StoryData.ShopItems = {
		{ id = "flashlight", name = "Paper Flashlight", price = 150, desc = "A little light for dark places. Click to turn it on and off." },
		{ id = "charm", name = "Lucky Omamori", price = 100, desc = "A good luck charm. Gives you 30 more seconds to escape." },
		{ id = "ears", name = "Bunny Ears", price = 80, desc = "Soft pink bunny ears. Very cute. Very innocent." },
		{ id = "trail", name = "Petal Trail", price = 120, desc = "Sakura petals follow you wherever you walk." },
	}

	-- Robux gamepasses. Make them on the Creator Hub (your game > Monetization > Passes),
	-- then paste each pass ID here. While it's 0 the pass shows as "coming soon".
	StoryData.GamePasses = {
		{ id = 0, grants = "vip", name = "VIP Regular", desc = "Double petals forever, plus a pink name." },
		{ id = 0, grants = "flashlight", name = "Flashlight", desc = "Get the Paper Flashlight without saving up." },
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

	-- Fonts used for everything in the world
	-- One rounded font family for the whole game (the same one as the on-screen text),
	-- just in different weights so signs still feel different from each other.
	local NUNITO = Font.fromEnum(Enum.Font.Nunito).Family
	Build.SERIF = Font.new(NUNITO, Enum.FontWeight.Heavy) -- big signs and titles
	Build.SOFT = Font.new(NUNITO, Enum.FontWeight.Bold) -- labels
	Build.HAND = Font.new(NUNITO, Enum.FontWeight.SemiBold) -- notes and handwriting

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
			FontFace = options.font or Build.SERIF,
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
			FontFace = Build.SOFT,
			TextColor3 = Color3.fromRGB(255, 248, 240),
			TextStrokeTransparency = 0.55,
			TextStrokeColor3 = Color3.fromRGB(60, 30, 40),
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

	---------------------------------------------------------------------
	-- Signs, stalls and festival decorations
	---------------------------------------------------------------------

	-- A chalkboard menu in a wooden frame. `face` is the side people look at.
	function Build.chalkboard(parent, size, cf, title, body, face)
		local board = Build.make("Model", { Name = "Chalkboard" }, parent)
		Build.part(board, "Frame", size + Vector3.new(0.4, 0.4, 0), cf, Color3.fromRGB(120, 85, 62), M.Wood)
		local slate = Build.part(board, "Slate", size, cf * CFrame.new(0, 0, face == Enum.NormalId.Front and -0.06 or 0.06), Color3.fromRGB(42, 52, 48), M.Slate)
		slate.Size = Vector3.new(size.X, size.Y, size.Z + 0.1)
		local gui = Build.make("SurfaceGui", { Face = face or Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50 }, slate)
		local titleLabel = Build.make("TextLabel", {
			Name = "Title", Size = UDim2.fromScale(0.9, 0.3), Position = UDim2.fromScale(0.05, 0.05),
			BackgroundTransparency = 1, Text = title, TextScaled = true, FontFace = Build.HAND,
			TextColor3 = Color3.fromRGB(255, 205, 220),
		}, gui)
		local bodyLabel = Build.make("TextLabel", {
			Name = "Body", Size = UDim2.fromScale(0.9, 0.58), Position = UDim2.fromScale(0.05, 0.37),
			BackgroundTransparency = 1, Text = body, TextScaled = true, FontFace = Build.HAND,
			TextColor3 = Color3.fromRGB(240, 236, 225),
		}, gui)
		return board, titleLabel, bodyLabel
	end

	-- A polaroid with a little silhouette drawn on it. scribbled = face crossed out in pink.
	function Build.polaroid(part, face, tint, scribbled)
		local gui = Build.make("SurfaceGui", { Face = face, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60 }, part)
		local paper = Build.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(252, 250, 244), BorderSizePixel = 0 }, gui)
		local photo = Build.make("Frame", { Size = UDim2.fromScale(0.84, 0.66), Position = UDim2.fromScale(0.08, 0.07), BackgroundColor3 = tint, BorderSizePixel = 0, ClipsDescendants = true }, paper)
		local shade = Color3.fromRGB(70, 52, 60)
		local head = Build.make("Frame", { Size = UDim2.fromScale(0.36, 0.42), Position = UDim2.fromScale(0.32, 0.18), BackgroundColor3 = shade, BorderSizePixel = 0 }, photo)
		Build.make("UICorner", { CornerRadius = UDim.new(1, 0) }, head)
		local shoulders = Build.make("Frame", { Size = UDim2.fromScale(0.8, 0.5), Position = UDim2.fromScale(0.1, 0.66), BackgroundColor3 = shade, BorderSizePixel = 0 }, photo)
		Build.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, shoulders)
		if scribbled then
			for i = 1, 7 do
				Build.make("Frame", {
					Size = UDim2.fromScale(0.55, 0.035), Position = UDim2.fromScale(0.22 + (i % 3) * 0.02, 0.2 + i * 0.045),
					Rotation = (i % 2 == 0) and 28 or -22, BackgroundColor3 = Color3.fromRGB(255, 105, 160), BorderSizePixel = 0,
				}, photo)
			end
		end
		return gui
	end

	-- A market stall facing the direction of `cf`'s LookVector.
	function Build.stall(parent, cf, width, name, clothA, clothB)
		local stall = Build.make("Model", { Name = "Stall_" .. name }, parent)
		local wood = Color3.fromRGB(140, 98, 70)
		local counter = Build.part(stall, "Counter", Vector3.new(width, 3.4, 2.6), cf * CFrame.new(0, 1.7, 0), wood, M.WoodPlanks)
		Build.part(stall, "CounterTop", Vector3.new(width + 0.4, 0.3, 3), cf * CFrame.new(0, 3.55, 0), Color3.fromRGB(225, 200, 170), M.Wood)
		for _, x in ipairs({ -width / 2, width / 2 }) do
			for _, z in ipairs({ -3.4, 1.1 }) do
				Build.part(stall, "Post", Vector3.new(0.5, 9, 0.5), cf * CFrame.new(x, 4.5, z), Color3.fromRGB(95, 65, 50), M.Wood)
			end
		end
		local strips = math.max(4, math.floor(width / 1.6))
		for i = 0, strips - 1 do
			local x = -width / 2 + (i + 0.5) * (width / strips)
			Build.part(stall, "Roof", Vector3.new(width / strips, 0.2, 6), cf * CFrame.new(x, 9.2, -1.2) * CFrame.Angles(math.rad(-14), 0, 0), (i % 2 == 0) and clothA or clothB, M.Fabric)
		end
		local signPart = Build.part(stall, "Sign", Vector3.new(width * 0.7, 1.6, 0.25), cf * CFrame.new(0, 8, 1.4), Color3.fromRGB(70, 48, 40), M.Wood)
		Build.sign(signPart, name, Enum.NormalId.Front, { color = Color3.fromRGB(255, 236, 210) })
		Build.sign(signPart, name, Enum.NormalId.Back, { color = Color3.fromRGB(255, 236, 210) })
		Build.paperLantern(stall, (cf * CFrame.new(width / 2 - 0.6, 6.4, 1.4)).Position, Color3.fromRGB(255, 150, 160))
		return stall, counter
	end

	-- A string of small lanterns hanging between two points
	function Build.lanternString(parent, a, b, count, colors)
		local line = Build.make("Model", { Name = "LanternString" }, parent)
		local points = {}
		for i = 0, count + 1 do
			local t = i / (count + 1)
			local sag = math.sin(t * math.pi) * 2.2
			table.insert(points, a:Lerp(b, t) - Vector3.new(0, sag, 0))
		end
		for i = 1, #points - 1 do
			local p1, p2 = points[i], points[i + 1]
			Build.part(line, "Rope", Vector3.new(0.08, 0.08, (p2 - p1).Magnitude), CFrame.lookAt((p1 + p2) / 2, p2), Color3.fromRGB(50, 40, 40), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
		end
		for i = 2, #points - 1 do
			local color = colors[(i % #colors) + 1]
			local lantern = Build.ball(line, "Lantern", 1.3, points[i] - Vector3.new(0, 0.9, 0), color, M.Neon, { CanCollide = false, CastShadow = false, Transparency = 0.05 })
			if i % 3 == 0 then
				Build.light(lantern, 0.7, 12, color:Lerp(Color3.fromRGB(255, 220, 170), 0.5))
			end
		end
		return line
	end

	-- A tall festival banner (nobori)
	function Build.nobori(parent, ground, text, color)
		local flag = Build.make("Model", { Name = "Nobori" }, parent)
		Build.cylinder(flag, "Pole", 11, 0.25, ground, Color3.fromRGB(60, 45, 40), M.Wood)
		local cloth = Build.part(flag, "Cloth", Vector3.new(1.8, 6.5, 0.08), ground + Vector3.new(1, 7, 0), color, M.Fabric, { CanCollide = false })
		local chars = {}
		for _, code in utf8.codes(text) do
			table.insert(chars, utf8.char(code))
		end
		local vertical = table.concat(chars, "\n")
		Build.sign(cloth, vertical, Enum.NormalId.Front, { color = Color3.new(1, 1, 1) })
		Build.sign(cloth, vertical, Enum.NormalId.Back, { color = Color3.new(1, 1, 1) })
		return flag
	end

	-- Glowing fireflies floating inside an invisible box
	function Build.fireflies(parent, size, position, rate)
		local area = Build.part(parent, "Fireflies", size, position, Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		Build.make("ParticleEmitter", {
			Color = ColorSequence.new(Color3.fromRGB(255, 240, 160)),
			LightEmission = 1,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.8, 0.25), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(4, 7),
			Rate = rate or 6,
			Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 0.2, 0),
		}, area)
		return area
	end

	-- Rain falling inside an invisible box
	function Build.rain(parent, size, position)
		local area = Build.part(parent, "Rain", size, position, Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		local emitter = Build.make("ParticleEmitter", {
			Name = "RainDrops",
			Enabled = false,
			Color = ColorSequence.new(Color3.fromRGB(200, 215, 235)),
			Size = NumberSequence.new(0.08),
			Squash = NumberSequence.new(3),
			Transparency = NumberSequence.new(0.45),
			Lifetime = NumberRange.new(1.2, 1.6),
			Rate = 400,
			Speed = NumberRange.new(55, 65),
			EmissionDirection = Enum.NormalId.Bottom,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
		}, area)
		return area, emitter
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
			station.prompt = Build.prompt(station.part, "Make " .. info.label, "Station", 1.2, 9)
			Build.label(station.part, info.label, station.part.Size.Y / 2 + 2, 200, 34)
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
			Build.sign(board, name, Enum.NormalId.Back, { font = Build.SERIF, color = C.cream })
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
			Build.cylinder(cafe, "Candle", 0.7, 0.45, pos + V(0, 3.6, 0.9), C.cream, M.SmoothPlastic, { CanCollide = false })
			local flame = Build.ball(cafe, "Flame", 0.3, pos + V(0, 4.45, 0.9), Color3.fromRGB(255, 200, 120), M.Neon, { CanCollide = false, CastShadow = false })
			Build.light(flame, 0.8, 9, Color3.fromRGB(255, 180, 110))
			for side = -1, 1, 2 do
				local chairPos = pos + V(3.6 * side, 0, 0)
				Build.chair(cafe, CFrame.lookAt(chairPos, pos), chairColors[(i + side) % #chairColors + 1])
			end
		end

		-- Photo wall (clue)
		local tints = { Color3.fromRGB(255, 214, 200), Color3.fromRGB(210, 225, 255), Color3.fromRGB(220, 240, 210), Color3.fromRGB(255, 236, 190), Color3.fromRGB(240, 210, 235) }
		for i, tint in ipairs(tints) do
			local frame = P(cafe, "Polaroid", V(0.15, 2.8, 2.3), V(-29.92, 9 + ((i % 2 == 0) and 0.25 or -0.2), -8 + (i - 1) * 4), Color3.new(1, 1, 1))
			frame.CFrame = frame.CFrame * CFrame.Angles(math.rad((i % 2 == 0) and 4 or -3), 0, 0)
			Build.polaroid(frame, Enum.NormalId.Right, tint, i == #tints)
			Build.ball(cafe, "Pin", 0.25, frame.Position + V(0.1, 1.25, 0), C.pink, M.SmoothPlastic, { CanCollide = false })
		end
		local photoHeader = P(cafe, "PhotoHeader", V(0.2, 1.2, 12), V(-29.9, 11.4, 0), C.cream)
		Build.sign(photoHeader, "Employee of the Month", Enum.NormalId.Right, { font = Build.SERIF, color = C.text })
		local photoArea = P(cafe, "PhotoArea", V(0.6, 4.5, 21), V(-29.5, 9.5, 0), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false })
		refs.photosPrompt = Build.prompt(photoArea, "Look", "Photo Wall")

		local nameBoard = P(cafe, "NameBoard", V(0.3, 2.4, 16), V(-29.85, 14, 0), C.cream)
		Build.sign(nameBoard, "Mochi Moon Café", Enum.NormalId.Right, { font = Build.SERIF, color = C.text })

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
			local pos = V(29.7, 7.5, z)
			local _, _, body = Build.chalkboard(cafe, V(5, 4.2, 0.2), CFrame.lookAt(pos, pos + V(-1, 0, 0)), upgrade.name, "", Enum.NormalId.Front)
			refs.shop[upgrade.id] = {
				prompt = Build.prompt(rug, "Buy for " .. upgrade.cost .. " coins", upgrade.name),
				label = body,
				baseText = upgrade.desc .. "\n" .. upgrade.cost .. " coins",
				ownedText = upgrade.desc .. "\nowned",
			}
			body.Text = refs.shop[upgrade.id].baseText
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
		local heart = P(decor, "ThankYouSign", V(0.3, 2.2, 7), V(-29.85, 8, 15), C.pink)
		Build.sign(heart, "thank you for visiting", Enum.NormalId.Right, { font = Build.SERIF, color = Color3.new(1, 1, 1) })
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
		Build.sign(board, "Mochi Moon Café", Enum.NormalId.Back, { font = Build.SERIF, color = Color3.fromRGB(200, 90, 130) })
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
		Build.sign(display, "COLD DRINKS\nつめた〜い", Enum.NormalId.Front, { lightInfluence = 0, font = Build.SOFT, color = Color3.fromRGB(40, 70, 120) })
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

		-- Lantern strings over the plaza
		local lanternColors = { Color3.fromRGB(255, 150, 170), Color3.fromRGB(255, 225, 170), Color3.fromRGB(255, 120, 120) }
		for _, z in ipairs({ 32, 52, 72 }) do
			Build.lanternString(ext, V(-24, 13, z), V(24, 13, z), 9, lanternColors)
			for _, x in ipairs({ -24, 24 }) do
				P(ext, "StringPost", V(0.5, 13, 0.5), V(x, 6.5, z), C.darkWood, M.Wood)
			end
		end
		Build.fireflies(ext, V(150, 10, 60), V(0, 6, 65), 8)

		-- Rain (only switched on for the later days). Four boxes so it doesn't rain inside.
		refs.rain = {}
		for _, box in ipairs({ { V(170, 1, 76), V(0, 60, 61) }, { V(170, 1, 26), V(0, 60, -37) }, { V(52, 1, 46), V(-58, 60, 0) }, { V(52, 1, 46), V(58, 60, 0) } }) do
			local _, emitter = Build.rain(ext, box[1], box[2])
			table.insert(refs.rain, emitter)
		end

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
		local skyGui = Build.make("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40 }, sky)
		local paint = Build.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(165, 210, 255), BorderSizePixel = 0 }, skyGui)
		Build.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(140, 195, 250), Color3.fromRGB(215, 235, 255)) }, paint)
		local sun = Build.make("Frame", { Size = UDim2.fromScale(0.16, 0.26), Position = UDim2.fromScale(0.72, 0.15), BackgroundColor3 = Color3.fromRGB(255, 236, 150), BorderSizePixel = 0 }, paint)
		Build.make("UICorner", { CornerRadius = UDim.new(1, 0) }, sun)
		for _, cloud in ipairs({ { 0.1, 0.25, 0.3 }, { 0.35, 0.55, 0.26 }, { 0.6, 0.62, 0.2 } }) do
			local puff = Build.make("Frame", { Size = UDim2.fromScale(cloud[3], 0.16), Position = UDim2.fromScale(cloud[1], cloud[2]), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, paint)
			Build.make("UICorner", { CornerRadius = UDim.new(1, 0) }, puff)
		end
		for _, dx in ipairs({ -4.8, 4.8 }) do
			P(room, "Curtain", V(1.4, 6.2, 0.4), O + V(4 + dx, 7, -14.5), Color3.fromRGB(255, 180, 200), M.Fabric)
		end
		prompts.window = Build.prompt(sky, "Look outside", "Window")

		-- Calendar
		local calendar = P(room, "Calendar", V(0.2, 4, 3), O + V(14.85, 7, -6), Color3.new(1, 1, 1))
		Build.sign(calendar, "DECEMBER\n\nDay One", Enum.NormalId.Left, { bg = Color3.new(1, 1, 1), color = Color3.fromRGB(200, 80, 120) })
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
		local cork = P(room, "Polaroids", V(0.2, 4.5, 8), O + V(-14.85, 7, 6), Color3.fromRGB(205, 165, 125), M.Cardboard)
		for k = 0, 5 do
			local photo = P(room, "Photo", V(0.08, 1.5, 1.25), O + V(-14.72, 6.1 + (k // 3) * 1.9, 3.6 + (k % 3) * 2.4), Color3.new(1, 1, 1))
			photo.CFrame = photo.CFrame * CFrame.Angles(math.rad((k % 2 == 0) and 6 or -5), 0, 0)
			Build.polaroid(photo, Enum.NormalId.Right, ({ Color3.fromRGB(80, 90, 120), Color3.fromRGB(255, 220, 200), Color3.fromRGB(60, 60, 80) })[k % 3 + 1], false)
		end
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
			local gui = Build.make("BillboardGui", { Name = "Bubble", Size = UDim2.fromOffset(190, 46), StudsOffset = V(0, 3.4, 0), MaxDistance = 60, Enabled = false }, head)
			local pill = Build.make("TextLabel", {
				Name = "Text",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(255, 248, 242),
				Text = "",
				TextScaled = true,
				FontFace = Build.SOFT,
				TextColor3 = Color3.fromRGB(120, 70, 90),
			}, gui)
			Build.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
			Build.make("UIStroke", { Color = Color3.fromRGB(240, 160, 190), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
			Build.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, pill)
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
			bubble.Enabled = text ~= nil and text ~= ""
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
		refs.theo = CafeWorld.makeCharacter("Theo", "theo", refs.theoSpot, V(0, 0, 1), model)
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
		"Sakura Street": a little lantern festival at dusk.

			- Spawn plaza with a notice board (read the posters...)
			- Festival street with stalls: Sakura Goods (shop), Premium (gamepasses),
			  free snacks (taiyaki, dango, ramune)
			- A shrine with a bell and fortune papers (omikuji)
			- A koi pond with a bridge. You can feed the koi.
			- Glowing petals to collect everywhere (spend them at Sakura Goods)
			- Four party cafés for 2-5 players
	]]

	local Build = Build -- (already loaded above)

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

local LobbyWorld = Lobby.build(StoryData)
Lobby.animateKoi(LobbyWorld)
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
local ShopRemote = newRemote("Shop") -- C->S: buy things at Sakura Goods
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

local profiles = {} -- player -> { solo, endings, petals, items, passes }

local function loadProfile(player)
	local profile = { solo = nil, endings = {}, petals = 0, items = {}, passes = {} }
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			profile.solo = saved.solo
			profile.endings = saved.endings or {}
			profile.petals = saved.petals or 0
			profile.items = saved.items or {}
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
		store:SetAsync("player_" .. player.UserId, { solo = profile.solo, endings = profile.endings, petals = profile.petals, items = profile.items })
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
-- Petals, items, gamepasses
---------------------------------------------------------------------

local M = Enum.Material

local function whisper(player, text)
	EffectRemote:FireClient(player, "whisper", text)
end

local function lobbyTalk(player, lines)
	-- Lobby dialogue doesn't pause anything, so we don't wait for an answer
	EffectRemote:FireClient(player, "lobbyDialogue", lines)
end

local function updateLeaderstats(player)
	local stats = player:FindFirstChild("leaderstats")
	local profile = profiles[player]
	if stats and profile then
		stats.Petals.Value = profile.petals
	end
end

local function addPetals(player, amount, reason)
	local profile = profiles[player]
	if not profile then
		return
	end
	if profile.passes.vip then
		amount *= 2
	end
	profile.petals += amount
	updateLeaderstats(player)
	EffectRemote:FireClient(player, "popup", "+" .. amount .. " petals" .. (reason and ("  ·  " .. reason) or ""))
	EffectRemote:FireClient(player, "petals", profile.petals)
end

local function weldTo(part, target)
	Build.make("WeldConstraint", { Part0 = part, Part1 = target }, part)
end

local function toolPart(tool, name, size, cf, color, material, shape)
	return Build.part(tool, name, size, cf, color, material or M.SmoothPlastic, { Anchored = false, CanCollide = false, Massless = name ~= "Handle", Shape = shape })
end

local function makeFlashlight()
	local tool = Build.make("Tool", { Name = "Paper Flashlight", CanBeDropped = false, ToolTip = "Click to turn on and off" })
	local handle = toolPart(tool, "Handle", Vector3.new(0.45, 0.45, 1.8), CFrame.new(), Color3.fromRGB(255, 205, 220))
	local head = toolPart(tool, "Head", Vector3.new(0.7, 0.7, 0.5), CFrame.new(0, 0, -1), Color3.fromRGB(255, 240, 245))
	local lens = toolPart(tool, "Lens", Vector3.new(0.55, 0.55, 0.06), CFrame.new(0, 0, -1.27), Color3.fromRGB(255, 240, 210), M.Glass)
	weldTo(head, handle)
	weldTo(lens, handle)
	local light = Build.make("SpotLight", { Face = Enum.NormalId.Front, Range = 48, Angle = 55, Brightness = 4, Color = Color3.fromRGB(255, 236, 210), Shadows = true, Enabled = false }, lens)
	tool.Activated:Connect(function()
		light.Enabled = not light.Enabled
		lens.Material = light.Enabled and M.Neon or M.Glass
	end)
	return tool
end

local SNACK_LOOKS = {
	Taiyaki = function(tool)
		local h = toolPart(tool, "Handle", Vector3.new(0.35, 0.9, 1.6), CFrame.new(), Color3.fromRGB(205, 140, 70))
		weldTo(toolPart(tool, "Tail", Vector3.new(0.2, 0.8, 0.5), CFrame.new(0, 0, 1), Color3.fromRGB(185, 120, 60)), h)
		return h
	end,
	Dango = function(tool)
		local h = toolPart(tool, "Handle", Vector3.new(0.12, 0.12, 2.4), CFrame.new(), Color3.fromRGB(170, 120, 80), M.Wood)
		for i, color in ipairs({ Color3.fromRGB(255, 190, 205), Color3.new(1, 1, 1), Color3.fromRGB(170, 220, 160) }) do
			weldTo(toolPart(tool, "Ball", Vector3.new(0.55, 0.55, 0.55), CFrame.new(0, 0, -1.3 + i * 0.55), color, M.SmoothPlastic, Enum.PartType.Ball), h)
		end
		return h
	end,
	Ramune = function(tool)
		return toolPart(tool, "Handle", Vector3.new(0.5, 1.4, 0.5), CFrame.new(), Color3.fromRGB(150, 210, 240), M.Glass)
	end,
	["Shaved Ice"] = function(tool)
		local h = toolPart(tool, "Handle", Vector3.new(0.7, 0.6, 0.7), CFrame.new(), Color3.new(1, 1, 1))
		weldTo(toolPart(tool, "Ice", Vector3.new(0.85, 0.85, 0.85), CFrame.new(0, 0.55, 0), Color3.fromRGB(255, 170, 200), M.SmoothPlastic, Enum.PartType.Ball), h)
		return h
	end,
}

local function giveSnack(player, item)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	if backpack:FindFirstChild(item) or (player.Character and player.Character:FindFirstChild(item)) then
		whisper(player, "You already have one.")
		return
	end
	local tool = Build.make("Tool", { Name = item, CanBeDropped = false, ToolTip = "Click to eat" })
	SNACK_LOOKS[item](tool)
	local bites = 3
	tool.Activated:Connect(function()
		bites -= 1
		if bites <= 0 then
			whisper(player, "That was delicious.")
			tool:Destroy()
		else
			whisper(player, "*nom*")
		end
	end)
	tool.Parent = backpack
end

local function giveItems(player)
	local profile = profiles[player]
	local character = player.Character
	if not profile or not character then
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if (profile.items.flashlight or profile.passes.flashlight) and backpack
		and not backpack:FindFirstChild("Paper Flashlight") and not character:FindFirstChild("Paper Flashlight") then
		makeFlashlight().Parent = backpack
	end

	local head = character:FindFirstChild("Head")
	if profile.items.ears and head and not character:FindFirstChild("BunnyEars") then
		local ears = Build.make("Model", { Name = "BunnyEars" }, character)
		for _, x in ipairs({ -0.35, 0.35 }) do
			local ear = Build.part(ears, "Ear", Vector3.new(0.35, 1.2, 0.18), head.CFrame * CFrame.new(x, 1.05, 0) * CFrame.Angles(0, 0, math.rad(x < 0 and 10 or -10)), Color3.fromRGB(255, 225, 235), M.SmoothPlastic, { Anchored = false, CanCollide = false, Massless = true })
			local inner = Build.part(ears, "Inner", Vector3.new(0.18, 0.85, 0.05), ear.CFrame * CFrame.new(0, 0, -0.08), Color3.fromRGB(255, 170, 195), M.SmoothPlastic, { Anchored = false, CanCollide = false, Massless = true })
			weldTo(ear, head)
			weldTo(inner, ear)
		end
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	if profile.items.trail and root and not root:FindFirstChild("PetalTrail") then
		local a0 = Build.make("Attachment", { Name = "TrailTop", Position = Vector3.new(0, 0.8, 0) }, root)
		local a1 = Build.make("Attachment", { Name = "TrailBottom", Position = Vector3.new(0, -0.8, 0) }, root)
		Build.make("Trail", {
			Name = "PetalTrail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.7, LightEmission = 0.4,
			Color = ColorSequence.new(Color3.fromRGB(255, 180, 210), Color3.fromRGB(255, 235, 245)),
			Transparency = NumberSequence.new(0.3, 1),
		}, root)
	end

	if profile.passes.vip then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayName = player.DisplayName .. " (VIP)"
		end
	end
end

local function shopState(player)
	local profile = profiles[player]
	local items = {}
	for _, item in ipairs(StoryData.ShopItems) do
		table.insert(items, { id = item.id, name = item.name, price = item.price, desc = item.desc, owned = profile.items[item.id] == true or (item.id == "flashlight" and profile.passes.flashlight == true) })
	end
	return { petals = profile.petals, items = items }
end

ShopRemote.OnServerEvent:Connect(function(player, action, itemId)
	local profile = profiles[player]
	if not profile or action ~= "buy" then
		return
	end
	for _, item in ipairs(StoryData.ShopItems) do
		if item.id == itemId then
			if profile.items[item.id] then
				whisper(player, "You already own that.")
			elseif profile.petals < item.price then
				whisper(player, "You need " .. (item.price - profile.petals) .. " more petals.")
			else
				profile.petals -= item.price
				profile.items[item.id] = true
				updateLeaderstats(player)
				giveItems(player)
				saveProfile(player)
				EffectRemote:FireClient(player, "popup", "You got the " .. item.name .. "!")
			end
			EffectRemote:FireClient(player, "shop", shopState(player))
			return
		end
	end
end)

local function checkPasses(player)
	local profile = profiles[player]
	for _, pass in ipairs(StoryData.GamePasses) do
		if pass.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			if ok and owns then
				profile.passes[pass.grants] = true
			end
		end
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased or not profiles[player] then
		return
	end
	for _, pass in ipairs(StoryData.GamePasses) do
		if pass.id == passId then
			profiles[player].passes[pass.grants] = true
			giveItems(player)
			EffectRemote:FireClient(player, "popup", "Thank you for supporting the café!")
		end
	end
end)

-- Lobby activities
LobbyWorld.shopPrompt.Triggered:Connect(function(player)
	if profiles[player] then
		EffectRemote:FireClient(player, "shop", shopState(player))
	end
end)

LobbyWorld.premiumPrompt.Triggered:Connect(function(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local passes = {}
	for _, pass in ipairs(StoryData.GamePasses) do
		table.insert(passes, { id = pass.id, name = pass.name, desc = pass.desc, price = pass.price, owned = profile.passes[pass.grants] == true })
	end
	EffectRemote:FireClient(player, "premium", passes)
end)

for _, snack in ipairs(LobbyWorld.snacks) do
	snack.prompt.Triggered:Connect(function(player)
		giveSnack(player, snack.item)
	end)
end

local fortuneCooldown = {}
LobbyWorld.fortunePrompt.Triggered:Connect(function(player)
	if fortuneCooldown[player] and os.clock() - fortuneCooldown[player] < 15 then
		whisper(player, "Let the spirits rest a moment.")
		return
	end
	fortuneCooldown[player] = os.clock()
	lobbyTalk(player, {
		{ text = "You shake the old wooden box. A thin stick slides out, and the shrine keeper hands you a folded paper." },
		{ speaker = "Note", text = StoryData.Fortunes[math.random(#StoryData.Fortunes)] },
	})
end)

local bellBusy = false
LobbyWorld.bellPrompt.Triggered:Connect(function(player)
	if bellBusy then
		return
	end
	bellBusy = true
	local bell = LobbyWorld.bell
	local start = bell.CFrame
	for i = 1, 6 do
		bell.CFrame = start * CFrame.Angles(0, 0, math.rad(((i % 2 == 0) and 1 or -1) * (14 - i * 2)))
		task.wait(0.12)
	end
	bell.CFrame = start
	whisper(player, "The bell rings softly. You make a wish.")
	bellBusy = false
end)

LobbyWorld.koiPrompt.Triggered:Connect(function(player)
	LobbyWorld.feedUntil = os.clock() + 12
	whisper(player, "The koi rush over, mouths open.")
end)

LobbyWorld.noticePrompt.Triggered:Connect(function(player)
	local lines = {}
	for _, notice in ipairs(StoryData.Notices) do
		table.insert(lines, { speaker = "Note", text = notice.title .. ": " .. string.gsub(notice.body, "\n", " ") })
	end
	table.insert(lines, { speaker = "You", text = "(The missing poster is new. The tape is still shiny.)" })
	lobbyTalk(player, lines)
end)

-- Collecting petals: each one comes back for you after a minute
local petalTimes = {} -- player -> { [petal] = time collected }
for _, petal in ipairs(LobbyWorld.petals) do
	petal.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or not profiles[player] then
			return
		end
		petalTimes[player] = petalTimes[player] or {}
		local last = petalTimes[player][petal]
		if last and os.clock() - last < 60 then
			return
		end
		petalTimes[player][petal] = os.clock()
		addPetals(player, 1)
		EffectRemote:FireClient(player, "hidePetal", petal)
	end)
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
			order = order and order.label or nil,
			holding = holding and holding.label or nil,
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
		shop.prompt.ActionText = isOwned and "Owned" or ("Buy for " .. upgrade.cost .. " coins")
		shop.label.Text = isOwned and shop.ownedText or shop.baseText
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

	-- Hands are busy while the hand animation plays (the times match ClientUI)
	local HAND_TIME = { brew = 2.3, pour = 1.9, mix = 2.1, grab = 1, serve = 0.8 }
	local busy = {}
	local function useHands(player, action, info)
		busy[player] = true
		EffectRemote:FireClient(player, "hands", { action = action, color = info and info.color })
		task.wait(HAND_TIME[action] or 1)
		busy[player] = nil
		return inSession(session, player)
	end

	for item, station in pairs(world.stations) do
		station.prompt.Triggered:Connect(function(player)
			if not inSession(session, player) or busy[player] then
				return
			end
			if not session.shiftActive then
				whisper(player, "Wait for a customer first!")
				return
			end
			local info = StoryData.Menu[item]
			-- Already holding something? It gets put back and swapped.
			if useHands(player, info.hands or "grab", info) then
				session.holding[player] = item
				sendHUD(session)
			end
		end)
	end

	world.counterPrompt.Triggered:Connect(function(player)
		if not inSession(session, player) or not session.currentOrder then
			return
		end
		local order = StoryData.Menu[session.currentOrder]
		local holding = session.holding[player]
		if busy[player] then
			return
		end
		if holding == session.currentOrder then
			if not useHands(player, "serve", order) or session.served or session.currentOrder == nil or session.holding[player] ~= holding then
				return
			end
			session.holding[player] = nil
			session.servedBy = player
			session.served = true
			sendHUD(session)
		elseif holding then
			whisper(player, "Oops, they ordered " .. order.label .. ".")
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
				effectAll(session, "popup", player.DisplayName .. " bought " .. upgrade.name)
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
	CafeWorld.setBubble(npc, info.label)

	session.currentOrder = order
	session.served = false
	setObjective(session, "Make a " .. info.label .. " and serve it at the counter")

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
	effectAll(session, "popup", "+" .. earned .. " coins" .. ((#session.players > 1 and server) and ("  ·  served by " .. server.DisplayName) or ""))
	setObjective(session, "Waiting for the next customer...")

	CafeWorld.setBubble(npc, "thank you!")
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
	for _, emitter in ipairs(session.world.rain) do
		emitter.Enabled = d.day >= 4
	end
	teleportAll(session, session.world.spawn)
	applyUpgrades(session)
	session.holding = {}
	setObjective(session, nil)
	effectAll(session, "fade", "in")
	effectAll(session, "title", { dayInfo.title, dayInfo.subtitle })
	task.wait(3)

	runDialogue(session, dayInfo.intro)

	session.shiftActive = true
	-- Theo chats while you work
	task.spawn(function()
		local index = 1
		task.wait(12)
		while alive(session) and session.shiftActive and dayInfo.chatter do
			if not session.inDialogue then
				CafeWorld.setBubble(session.world.theo, dayInfo.chatter[index])
				index = index % #dayInfo.chatter + 1
				task.wait(5)
				CafeWorld.setBubble(session.world.theo, nil)
			end
			task.wait(18)
		end
	end)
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

	setObjective(session, "Shift over")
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
	effectAll(session, "ending", { ending.kind, ending.title })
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
	for _, player in ipairs(session.players) do
		local reward = 25 + math.floor(session.data.coins / 5) + ((endingId == "good") and 25 or 0)
		task.delay(6, function()
			if player.Parent then
				addPetals(player, reward, "for finishing the story")
			end
		end)
	end
	task.wait(5)

	local stillReading = #session.players
	for _, player in ipairs(session.players) do
		local found = 0
		for _ in pairs(profiles[player] and profiles[player].endings or {}) do
			found += 1
		end
		task.spawn(function()
			runDialogue(session, {
				{ text = "Thank you for playing Mochi Moon Café." },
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
	effectAll(session, "title", { E.title, E.subtitle })
	effectAll(session, "music", "cafe")
	for _, emitter in ipairs(world.rain) do
		emitter.Enabled = true
	end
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
	for _, player in ipairs(session.players) do
		if profiles[player] and profiles[player].items.charm then
			-- Lucky Omamori
			timeLeft += 30
			whisperAll(session, player.DisplayName .. "'s lucky charm feels warm. (+30 seconds)")
			break
		end
	end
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
		local theo = CafeWorld.makeCharacter("Theo", "theo", world.bedroomDoorSpot, Vector3.new(0, 0, -1), world.npcFolder)
		CafeWorld.anchor(theo, true)
		CafeWorld.setBubble(theo, "found you")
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
			hut.status.Text = count .. " / " .. hut.capacity .. (secondsLeft and ("   ·   leaving in " .. secondsLeft) or "")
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
	-- First person everywhere
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	player.CameraMaxZoomDistance = 0.5

	local stats = Build.make("Folder", { Name = "leaderstats" }, player)
	Build.make("IntValue", { Name = "Petals", Value = profiles[player].petals }, stats)
	checkPasses(player)

	local function onCharacter(character)
		local area = playerArea[player]
		character:WaitForChild("HumanoidRootPart", 5)
		character:WaitForChild("Head", 5)
		if area then
			task.wait(0.1)
			character:PivotTo(area)
		end
		task.wait(0.5) -- let the new Backpack settle first
		giveItems(player)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	sendProfile(player)
	EffectRemote:FireClient(player, "petals", profiles[player].petals)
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
	petalTimes[player] = nil
	fortuneCooldown[player] = nil
end)

game:BindToClose(function()
	for player in pairs(profiles) do
		saveProfile(player)
	end
end)

print("[MochiMoon] Server ready!")
