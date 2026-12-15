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
		{ id = "charm", name = "Lucky Omamori", price = 100, desc = "A good luck charm. Gives you 30 more seconds to escape." },
		{ id = "ears", name = "Bunny Ears", price = 80, desc = "Soft pink bunny ears. Very cute. Very innocent." },
		{ id = "trail", name = "Petal Trail", price = 120, desc = "Sakura petals follow you wherever you walk." },
	}

	-- Robux gamepasses. Make them on the Creator Hub (your game > Monetization > Passes),
	-- then paste each pass ID here. While it's 0 the pass shows as "coming soon".
	StoryData.GamePasses = {
		{ id = 0, grants = "vip", name = "VIP Regular", desc = "Double petals forever, plus a pink name." },
	}

	---------------------------------------------------------------------
	-- Lobby people. Each time you talk to someone you get the next set of lines
	-- (it loops back to the start). EVERYTHING BELOW IS DRAFT DIALOGUE written
	-- by Claude to fill the gap. Rewrite it however you like.
	---------------------------------------------------------------------

	StoryData.LobbyPeople = {
		fumiko = {
			name = "Fumiko", -- runs the Sakura Goods stall
			talk = {
				{ -- DRAFT
					{ speaker = "Fumiko", text = "Oh! A new face. Welcome to Sakura Street, dear." },
					{ speaker = "Fumiko", text = "Everything on this counter is lucky. Probably. Have a look around." },
				},
				{ -- DRAFT
					{ speaker = "Fumiko", text = "You're working at the café? Theo's place?" },
					{ speaker = "Fumiko", text = "Lovely man. Always buys the most expensive charms. Never says who they're for." },
				},
				{ -- DRAFT
					{ speaker = "Fumiko", text = "That poster on the board... Milo used to buy a ramune here every evening." },
					{ speaker = "Fumiko", text = "Lemon. Always lemon. I keep one in the cooler, just in case." },
				},
			},
		},
		pip = {
			name = "Pip", -- the little kid with the donation box
			talk = {
				{ -- DRAFT
					{ speaker = "Pip", text = "Hi! I'm saving up for more lanterns so the street is never dark." },
					{ speaker = "Pip", text = "If you want to help, you can put something in the box. You don't have to!" },
				},
				{ -- DRAFT
					{ speaker = "Pip", text = "My mum says don't walk home alone after the festival." },
					{ speaker = "Pip", text = "I asked why and she just made me another rice ball." },
				},
			},
		},
		sato = {
			name = "Mr. Sato", -- sweeps the shrine
			talk = {
				{ -- DRAFT
					{ speaker = "Mr. Sato", text = "Mm. Petals every day. I sweep, they fall. We have an understanding." },
				},
				{ -- DRAFT
					{ speaker = "Mr. Sato", text = "Pull a fortune if you like. The box is honest. People are less so." },
				},
				{ -- DRAFT
					{ speaker = "Mr. Sato", text = "Some kids came up here asking the gods to find their friend." },
					{ speaker = "Mr. Sato", text = "The gods are patient. I hope the friend is too." },
				},
			},
		},
		ume = {
			name = "Grandma Ume", -- rings the shrine bell
			talk = {
				{ -- DRAFT
					{ speaker = "Grandma Ume", text = "I ring it twice. Once for luck, once so he can hear it, wherever he is." },
				},
				{ -- DRAFT
					{ speaker = "Grandma Ume", text = "My grandson loved this festival. He'd have liked you." },
					{ speaker = "Grandma Ume", text = "He worked at that sweet little café, you know. Before." },
				},
			},
		},
		hina = {
			name = "Hina", -- feeds the koi
			talk = {
				{ -- DRAFT
					{ speaker = "Hina", text = "The orange one is called Biscuit. The white one bites. Don't tell her I said that." },
				},
				{ -- DRAFT
					{ speaker = "Hina", text = "Milo and I used to feed them after his shifts. He'd bring leftover mochi." },
					{ speaker = "Hina", text = "He said his boss always packed extra. Like he wanted him to stay longer." },
				},
			},
		},
		kenji = {
			name = "Kenji", -- delivery guy walking up and down the street
			talk = {
				{ -- DRAFT
					{ speaker = "Kenji", text = "Can't stop, can't stop, these taiyaki get cold in four minutes." },
				},
				{ -- DRAFT
					{ speaker = "Kenji", text = "I deliver to the café sometimes. Theo always tips. Always asks who else is working that night." },
				},
			},
		},
		daichi = {
			name = "Daichi", -- always at the arcade
			talk = {
				{ -- DRAFT
					{ speaker = "Daichi", text = "Mochi Catch. Best game ever made. Beat my score and I'll... be sad, I guess." },
				},
				{ -- DRAFT
					{ speaker = "Daichi", text = "Waiting for your friends? Play a round. They always take forever." },
				},
			},
		},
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
	function Build.nobori(parent, ground, text, color, options)
		options = options or {}
		local flag = Build.make("Model", { Name = "Nobori" }, parent)
		local height = options.height or 11
		Build.cylinder(flag, "Pole", height, 0.25, ground, Color3.fromRGB(60, 45, 40), M.Wood)
		local clothHeight = height - 4.5
		local cloth = Build.part(flag, "Cloth", Vector3.new(1.8, clothHeight, 0.08), ground + Vector3.new(1, height - 0.6 - clothHeight / 2, 0), color, M.Fabric, { CanCollide = false })
		if options.trim then
			-- a coloured strip along the top and down the pole side, different on every banner
			Build.part(flag, "TrimTop", Vector3.new(1.8, 0.45, 0.1), ground + Vector3.new(1, height - 0.82, 0), options.trim, M.Fabric, { CanCollide = false })
			Build.part(flag, "TrimSide", Vector3.new(0.25, clothHeight, 0.1), ground + Vector3.new(0.22, height - 0.6 - clothHeight / 2, 0), options.trim, M.Fabric, { CanCollide = false })
		end
		if options.dots then
			for i = 1, 3 do
				Build.part(flag, "Dot", Vector3.new(0.3, 0.3, 0.1), ground + Vector3.new(1.55, 1.3 + i * 0.5, 0), options.dots, M.Fabric, { CanCollide = false })
			end
		end
		Build.part(flag, "CrossBar", Vector3.new(2, 0.12, 0.12), ground + Vector3.new(1, height - 0.55, 0), Color3.fromRGB(60, 45, 40), M.Wood, { CanCollide = false })
		local chars = {}
		for _, code in utf8.codes(text) do
			table.insert(chars, utf8.char(code))
		end
		local vertical = table.concat(chars, "\n")
		local textColor = options.textColor or Color3.new(1, 1, 1)
		Build.sign(cloth, vertical, Enum.NormalId.Front, { color = textColor })
		Build.sign(cloth, vertical, Enum.NormalId.Back, { color = textColor })
		return flag
	end

	-- A picture on a surface. With an image ID it shows your picture; without one
	-- it shows a grey placeholder box with its name, so you know what goes there.
	function Build.artSurface(part, face, imageId, label)
		local gui = Build.make("SurfaceGui", {
			Name = "Art",
			Face = face,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 50,
			LightInfluence = 1,
		}, part)
		if imageId and imageId ~= "" then
			Build.make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. imageId, ScaleType = Enum.ScaleType.Crop }, gui)
		else
			local frame = Build.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(150, 150, 150), BorderSizePixel = 0 }, gui)
			Build.make("TextLabel", { Size = UDim2.fromScale(0.9, 0.5), Position = UDim2.fromScale(0.05, 0.25), BackgroundTransparency = 1, Text = label .. "\n(placeholder)", TextScaled = true, FontFace = Build.SOFT, TextColor3 = Color3.fromRGB(60, 60, 60) }, frame)
		end
		return gui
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
local People = (function()
	--[[
		People: Roblox-style NPCs for the lobby (and later the café).

		Each person is a normal R15 Roblox character with their own outfit colours,
		a little hat or accessory built from parts, and something in their hands.
		They play Roblox's standard idle/walk animations, and each one has an
		"Action" (sweep, wipe, feed, ring, read, jar, carry, play) that the player's
		screen layers on top as a small looping animation (see ClientUI, "NPC life").
	]]

	local Players = game:GetService("Players")
	local Build = Build -- (already loaded above)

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
end)()
local Lobby = (function()
	--[[
		Lobby: "Sakura Street", a little lantern festival at dusk.

			- Spawn plaza: notice board, leaderboards, Pip's lantern fund
			- Festival street: Sakura Goods (Fumiko's trinket stall), Premium,
			  free snacks, lots of different banners, Kenji doing deliveries
			- Break Room: arcade machines (Mochi Catch), a ball to kick around
			- Shrine: Mr. Sato sweeping, Grandma Ume ringing the bell, fortunes
			- Koi pond: real water, rocky banks, a bridge with a little roof, Hina feeding the koi
			- Waiting rooms (Table for Two...Five) at the end of the street
	]]

	local Build = Build -- (already loaded above)
	local People = People -- (already loaded above)

	local Lobby = {}

	local M = Enum.Material
	local P = Build.part
	local V = Vector3.new

	local CREAM = Color3.fromRGB(255, 246, 235)
	local DARK_WOOD = Color3.fromRGB(100, 70, 55)
	local MID_WOOD = Color3.fromRGB(150, 100, 72)
	local STONE = Color3.fromRGB(205, 196, 188)
	local PATH = Color3.fromRGB(196, 188, 180)
	local RED = Color3.fromRGB(200, 55, 45)
	local LANTERNS = { Color3.fromRGB(255, 150, 170), Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 120, 120), Color3.fromRGB(250, 245, 235) }

	local HUTS = { { 2, "Table for Two" }, { 3, "Table for Three" }, { 4, "Table for Four" }, { 5, "Table for Five" } }

	local function stoneRow(parent, from, to, width)
		local dir = to - from
		local steps = math.floor(dir.Magnitude / 4.5)
		for i = 0, steps do
			local pos = from + dir.Unit * (i * 4.5)
			local jitter = ((i * 37) % 7 - 3) * 0.08
			local turn = ((i * 53) % 5 - 2) * 1.5
			P(parent, "PathStone", V(width, 0.4, 3.6), CFrame.lookAt(pos + V(jitter, 0.1, 0), pos + dir + V(0, 0.1, 0)) * CFrame.Angles(0, math.rad(turn), 0), PATH, M.Slate)
		end
	end

	-- small helpers for clutter
	local function box(parent, name, size, cf, color, material)
		return P(parent, name, size, cf, color, material or M.SmoothPlastic, { CanCollide = false })
	end
	local function jar(parent, bottom, height, diameter, color, lidColor)
		Build.cylinder(parent, "Jar", height, diameter, bottom, color, M.Glass, { CanCollide = false, Transparency = 0.25 })
		Build.cylinder(parent, "JarLid", 0.12, diameter * 1.05, bottom + V(0, height, 0), lidColor or Color3.fromRGB(230, 200, 160), M.Wood, { CanCollide = false })
	end
	local function books(parent, cf, count, seed)
		local x = 0
		for i = 1, count do
			local w = 0.18 + ((i * seed) % 3) * 0.06
			local h = 0.8 + ((i * seed * 7) % 4) * 0.1
			local colors = { Color3.fromRGB(180, 90, 100), Color3.fromRGB(110, 140, 180), Color3.fromRGB(230, 200, 140), Color3.fromRGB(140, 170, 120), Color3.fromRGB(200, 160, 200), Color3.fromRGB(240, 235, 225) }
			local tilt = (i == count and seed % 2 == 0) and 12 or 0
			box(parent, "Book", V(w, h, 0.7), cf * CFrame.new(x + w / 2, h / 2, 0) * CFrame.Angles(0, 0, math.rad(tilt)), colors[(i * seed) % #colors + 1])
			x += w + 0.02
		end
	end

	---------------------------------------------------------------------
	-- Terrain (grass + far mountains). The pond water is dug in buildPond.
	---------------------------------------------------------------------

	local function buildTerrain()
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if not terrain then
			return nil
		end
		terrain:FillBlock(CFrame.new(0, -6, 0), V(420, 12, 420), M.Grass)
		for i, x in ipairs({ -170, -40, 90, 200 }) do
			local radius = 95 + (i % 2) * 25
			local center = V(x, -40, -300)
			terrain:FillBall(center, radius, M.Rock)
			terrain:FillBall(center + V(0, radius * 0.72, 0), radius * 0.38, M.Snow)
		end
		return terrain
	end

	---------------------------------------------------------------------
	-- Waiting rooms (the party cafés)
	---------------------------------------------------------------------

	local HUT_PALETTES = {
		{ wall = Color3.fromRGB(250, 222, 230), accent = Color3.fromRGB(235, 140, 170), cushion = Color3.fromRGB(255, 225, 150) },
		{ wall = Color3.fromRGB(232, 228, 250), accent = Color3.fromRGB(160, 140, 220), cushion = Color3.fromRGB(255, 200, 210) },
		{ wall = Color3.fromRGB(226, 242, 230), accent = Color3.fromRGB(120, 180, 140), cushion = Color3.fromRGB(250, 235, 200) },
		{ wall = Color3.fromRGB(252, 236, 214), accent = Color3.fromRGB(230, 150, 100), cushion = Color3.fromRGB(200, 220, 255) },
	}

	local function buildHut(parent, center, capacity, name, index, Config)
		local hut = Build.make("Model", { Name = "PartyCafe_" .. capacity }, parent)
		local c = center
		local pal = HUT_PALETTES[index]
		local wall = pal.wall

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

		-- curtain strips over the door (plain cloth, slightly uneven)
		for i = -1, 1 do
			P(hut, "Noren", V(3.9, 2.4 + (i == 0 and 0.15 or 0), 0.08), c + V(i * 4, 7.4, 7.05), pal.accent, M.Fabric, { CanCollide = false })
		end

		-- Inside: low table, cushions, tea set
		P(hut, "Rug", V(12, 0.1, 8), c + V(0, 0.65, -0.5), Color3.fromRGB(255, 240, 232), M.Fabric)
		P(hut, "RugBorder", V(12.4, 0.08, 8.4), c + V(0, 0.62, -0.5), pal.accent, M.Fabric)
		P(hut, "LowTable", V(5, 0.4, 3.2), c + V(0, 2, -1), Color3.fromRGB(150, 100, 72), M.Wood)
		for _, x in ipairs({ -2.2, 2.2 }) do
			for _, z in ipairs({ -2.3, 0.3 }) do
				P(hut, "TableLeg", V(0.4, 1.3, 0.4), c + V(x, 1.15, z), DARK_WOOD, M.Wood)
			end
		end
		for k = 1, capacity do
			local angle = (k / capacity) * math.pi * 2 + 0.3
			local pos = c + V(math.cos(angle) * 4.2, 0.85, -1 + math.sin(angle) * 3.2)
			local cushion = P(hut, "Cushion", V(2.2, 0.5, 2.2), CFrame.new(pos) * CFrame.Angles(0, angle + k * 0.2, 0), (k % 2 == 0) and pal.cushion or CREAM, M.Fabric)
			Build.make("Seat", { Name = "CushionSeat", Size = V(2, 0.2, 2), CFrame = cushion.CFrame * CFrame.new(0, 0.2, 0), Anchored = true, Transparency = 1, CanCollide = false }, hut)
		end
		-- teapot + cups + a plate of dango on the table
		local top = c + V(0, 2.2, -1)
		Build.ball(hut, "Teapot", 0.9, top + V(-1, 0.4, 0), Color3.fromRGB(120, 150, 130), M.SmoothPlastic, { CanCollide = false })
		box(hut, "TeapotSpout", V(0.5, 0.15, 0.15), CFrame.new(top + V(-0.4, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(30)), Color3.fromRGB(120, 150, 130))
		box(hut, "TeapotLid", V(0.35, 0.12, 0.35), CFrame.new(top + V(-1, 0.9, 0)), Color3.fromRGB(100, 130, 110))
		for k = 1, math.min(capacity, 4) do
			Build.cylinder(hut, "TeaCup", 0.35, 0.4, top + V(0.4 + (k % 2) * 0.7, 0, -0.8 + math.floor((k - 1) / 2) * 1.4), CREAM, M.SmoothPlastic, { CanCollide = false })
		end
		Build.cylinder(hut, "Plate", 0.08, 1.1, top + V(1.5, 0, 0.6), Color3.new(1, 1, 1), M.SmoothPlastic, { CanCollide = false })
		for k = 0, 2 do
			Build.ball(hut, "Dango", 0.3, top + V(1.2 + k * 0.3, 0.2, 0.6), ({ Color3.fromRGB(255, 190, 205), Color3.fromRGB(255, 250, 240), Color3.fromRGB(170, 210, 150) })[k + 1], M.SmoothPlastic, { CanCollide = false })
		end

		-- Back wall: hanging scroll (your art), shelf with books and jars, clock
		local scroll = P(hut, "Scroll", V(2.2, 5.4, 0.1), c + V(-4.5, 6.4, -5.9), Color3.fromRGB(245, 238, 225), M.Fabric, { CanCollide = false })
		Build.artSurface(scroll, Enum.NormalId.Front, Config.ART.hutScroll, "Waiting room scroll")
		box(hut, "ScrollRod", V(2.6, 0.2, 0.2), CFrame.new(c + V(-4.5, 9.2, -5.85)), DARK_WOOD, M.Wood)
		box(hut, "ScrollWeight", V(2.4, 0.18, 0.18), CFrame.new(c + V(-4.5, 3.6, -5.85)), DARK_WOOD, M.Wood)
		local shelfCF = CFrame.new(c + V(3.2, 6.2, -5.6))
		box(hut, "Shelf", V(6, 0.2, 1), shelfCF, MID_WOOD, M.Wood)
		box(hut, "Shelf2", V(6, 0.2, 1), shelfCF * CFrame.new(0, 1.8, 0), MID_WOOD, M.Wood)
		books(hut, shelfCF * CFrame.new(-2.8, 0.1, 0), 6, index + 2)
		jar(hut, (shelfCF * CFrame.new(0.9, 0.1, 0)).Position, 0.7, 0.55, Color3.fromRGB(255, 220, 230))
		jar(hut, (shelfCF * CFrame.new(1.8, 0.1, 0)).Position, 0.5, 0.45, Color3.fromRGB(220, 240, 255), Color3.fromRGB(200, 120, 140))
		Build.plant(hut, (shelfCF * CFrame.new(-1.8, 1.9, 0)).Position, 0.6)
		books(hut, shelfCF * CFrame.new(0, 1.9, 0), 4, index + 5)
		-- a little cat plush on the top shelf, looking slightly the wrong way
		local cat = Build.ball(hut, "CatPlush", 0.8, (shelfCF * CFrame.new(2.4, 2.35, 0)).Position, Color3.fromRGB(250, 245, 240), M.Fabric, { CanCollide = false })
		for _, dx in ipairs({ -0.22, 0.22 }) do
			box(hut, "CatEar", V(0.2, 0.25, 0.2), cat.CFrame * CFrame.new(dx, 0.4, 0) * CFrame.Angles(0, math.rad(60), 0), Color3.fromRGB(250, 245, 240), M.Fabric)
		end
		box(hut, "Clock", V(1.3, 1.3, 0.15), CFrame.new(c + V(0, 8.5, -5.9)), CREAM, M.Wood)
		box(hut, "ClockHand", V(0.06, 0.5, 0.05), CFrame.new(c + V(0, 8.7, -5.8)) * CFrame.Angles(0, 0, math.rad(-35)), Color3.fromRGB(60, 40, 40))

		-- side walls: window with curtains, coat hooks, a lamp
		box(hut, "Window", V(0.2, 3.2, 4), CFrame.new(c + V(-7.95, 6, -1)), Color3.fromRGB(255, 225, 190), M.Neon)
		box(hut, "WindowFrame", V(0.25, 0.25, 4.4), CFrame.new(c + V(-7.9, 6, -1)), DARK_WOOD, M.Wood)
		for _, z in ipairs({ -3.3, 1.3 }) do
			box(hut, "Curtain", V(0.15, 3.8, 1.2), CFrame.new(c + V(-7.85, 6, z)), pal.accent, M.Fabric)
		end
		for k = 0, 2 do
			box(hut, "Hook", V(0.4, 0.15, 0.15), CFrame.new(c + V(7.85, 7, -3 + k * 1.5)), DARK_WOOD, M.Wood)
		end
		box(hut, "Scarf", V(0.15, 2.2, 0.8), CFrame.new(c + V(7.8, 5.9, -1.5)) * CFrame.Angles(math.rad(6), 0, 0), pal.cushion, M.Fabric)
		Build.cylinder(hut, "LampPole", 4, 0.2, c + V(6.3, 0.6, -4.6), DARK_WOOD, M.Wood, { CanCollide = false })
		local shade = Build.cylinder(hut, "LampShade", 1.1, 1.5, c + V(6.3, 4.4, -4.6), Color3.fromRGB(255, 240, 220), M.Fabric, { CanCollide = false })
		Build.light(shade, 0.9, 14, Color3.fromRGB(255, 205, 160), true)
		Build.plant(hut, c + V(-6.6, 0.6, 4.6), 1)
		-- a stack of board games in the corner
		for k = 0, 2 do
			box(hut, "BoardGame", V(1.8 - k * 0.15, 0.3, 1.2), CFrame.new(c + V(6.2, 0.8 + k * 0.32, 4.4)) * CFrame.Angles(0, math.rad(k * 9 - 6), 0), ({ pal.accent, CREAM, pal.cushion })[k + 1])
		end
		Build.paperLantern(hut, c + V(-9.6, 8.6, 7.6), LANTERNS[1])
		Build.paperLantern(hut, c + V(9.6, 8.6, 7.6), LANTERNS[2])
		local lamp = Build.ball(hut, "CeilingLamp", 1.2, c + V(0, 9.5, -1), Color3.fromRGB(255, 235, 205), M.Neon, { CanCollide = false })
		Build.light(lamp, 1, 18, Color3.fromRGB(255, 214, 170), true)

		local zone = P(hut, "Zone", V(15, 9, 12), c + V(0, 5, 0.5), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
		local status = Build.label(lintel, "0 / " .. capacity, 6, 220, 48)

		return { capacity = capacity, zone = zone, status = status, model = hut }
	end

	---------------------------------------------------------------------
	-- Sakura Goods: Fumiko's trinket stall
	---------------------------------------------------------------------

	local function buildGoods(parent, cf, refs)
		local shop = Build.make("Model", { Name = "SakuraGoods" }, parent)
		local wood = Color3.fromRGB(150, 104, 74)
		local rose = Color3.fromRGB(236, 150, 172)

		P(shop, "Deck", V(13, 0.5, 9), cf * CFrame.new(0, 0.25, -1), Color3.fromRGB(170, 120, 85), M.WoodPlanks)
		P(shop, "BackWall", V(13, 9, 0.6), cf * CFrame.new(0, 4.8, -5.2), Color3.fromRGB(245, 232, 215), M.Plaster)
		for _, x in ipairs({ -6.2, 6.2 }) do
			P(shop, "Post", V(0.6, 10, 0.6), cf * CFrame.new(x, 5, 3.2), DARK_WOOD, M.Wood)
			P(shop, "SideWall", V(0.4, 9, 8), cf * CFrame.new(x, 4.8, -1), Color3.fromRGB(245, 232, 215), M.Plaster)
		end
		-- tiled roof, two slopes and a ridge
		P(shop, "RoofFront", V(15, 0.5, 6.4), cf * CFrame.new(0, 10.6, 1.6) * CFrame.Angles(math.rad(22), 0, 0), Color3.fromRGB(70, 58, 62), M.Slate)
		P(shop, "RoofBack", V(15, 0.5, 6.4), cf * CFrame.new(0, 10.6, -3.6) * CFrame.Angles(math.rad(-22), 0, 0), Color3.fromRGB(70, 58, 62), M.Slate)
		P(shop, "Ridge", V(15.4, 0.6, 0.8), cf * CFrame.new(0, 11.9, -1), Color3.fromRGB(55, 45, 48), M.Slate)

		-- hanging wooden sign on two cords
		local sign = P(shop, "Sign", V(6.5, 1.6, 0.3), cf * CFrame.new(0, 8.3, 3.6) * CFrame.Angles(0, 0, math.rad(-1.5)), Color3.fromRGB(110, 76, 58), M.Wood)
		Build.sign(sign, "Sakura Goods", Enum.NormalId.Front, { color = Color3.fromRGB(255, 236, 214) })
		for _, x in ipairs({ -2.6, 2.6 }) do
			box(shop, "Cord", V(0.08, 1.4, 0.08), cf * CFrame.new(x, 9.7, 3.6), Color3.fromRGB(60, 40, 35))
		end
		-- short noren curtain under the roof edge
		for i = -2, 2 do
			box(shop, "Noren", V(2.4, 1.2, 0.06), cf * CFrame.new(i * 2.5, 9.3, 3.9), (i % 2 == 0) and rose or CREAM, M.Fabric)
		end

		-- the counter, covered in trinkets
		local counter = P(shop, "Counter", V(10, 3.2, 2.4), cf * CFrame.new(0, 2.1, 1.6), wood, M.WoodPlanks)
		P(shop, "CounterTop", V(10.4, 0.25, 2.8), cf * CFrame.new(0, 3.8, 1.6), Color3.fromRGB(230, 205, 175), M.Wood)
		box(shop, "Runner", V(10.5, 0.05, 1.2), cf * CFrame.new(0, 3.95, 1.6), rose, M.Fabric)
		local topCF = cf * CFrame.new(0, 3.93, 1.6)
		-- tray of omamori charms
		box(shop, "CharmTray", V(2.2, 0.15, 1.2), topCF * CFrame.new(-3.6, 0.08, 0), Color3.fromRGB(120, 80, 60), M.Wood)
		for k = 0, 5 do
			box(shop, "Omamori", V(0.28, 0.5, 0.08), topCF * CFrame.new(-4.4 + k * 0.32, 0.4, (k % 2) * 0.2 - 0.1) * CFrame.Angles(math.rad(-20), 0, math.rad((k % 3 - 1) * 6)), ({ RED, rose, Color3.fromRGB(120, 160, 220), Color3.fromRGB(240, 200, 90) })[k % 4 + 1], M.Fabric)
		end
		-- candy jar
		jar(shop, (topCF * CFrame.new(-1.6, 0, 0.1)).Position, 1.1, 0.9, Color3.fromRGB(230, 245, 255), Color3.fromRGB(230, 120, 150))
		for k = 0, 7 do
			Build.ball(shop, "Candy", 0.22, (topCF * CFrame.new(-1.6 + math.cos(k) * 0.22, 0.2 + (k % 3) * 0.2, 0.1 + math.sin(k) * 0.22)).Position, ({ Color3.fromRGB(255, 160, 190), Color3.fromRGB(255, 230, 140), Color3.fromRGB(170, 220, 255) })[k % 3 + 1], M.SmoothPlastic, { CanCollide = false })
		end
		-- daruma doll
		local daruma = Build.ball(shop, "Daruma", 0.9, (topCF * CFrame.new(0, 0.42, -0.2)).Position, RED, M.SmoothPlastic, { CanCollide = false })
		box(shop, "DarumaFace", V(0.5, 0.42, 0.1), daruma.CFrame * CFrame.new(0, 0.05, 0.4), Color3.fromRGB(255, 240, 225))
		-- lucky cat
		local catBody = box(shop, "LuckyCat", V(0.7, 0.8, 0.6), topCF * CFrame.new(1.3, 0.4, -0.1), Color3.new(1, 1, 1))
		box(shop, "LuckyCatHead", V(0.75, 0.6, 0.6), catBody.CFrame * CFrame.new(0, 0.65, 0), Color3.new(1, 1, 1))
		box(shop, "LuckyCatPaw", V(0.2, 0.45, 0.2), catBody.CFrame * CFrame.new(0.4, 0.75, 0.05) * CFrame.Angles(0, 0, math.rad(-15)), Color3.new(1, 1, 1))
		box(shop, "LuckyCatBib", V(0.5, 0.2, 0.62), catBody.CFrame * CFrame.new(0, 0.35, 0), RED, M.Fabric)
		-- postcard stand
		box(shop, "CardStand", V(1.2, 0.9, 0.5), topCF * CFrame.new(2.8, 0.45, -0.2) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(120, 80, 60), M.Wood)
		for k = 0, 2 do
			box(shop, "Postcard", V(0.35, 0.5, 0.04), topCF * CFrame.new(2.45 + k * 0.38, 0.75, 0) * CFrame.Angles(math.rad(-15), 0, math.rad((k - 1) * 4)), ({ Color3.fromRGB(255, 210, 220), Color3.fromRGB(200, 230, 250), Color3.fromRGB(250, 240, 200) })[k + 1])
		end
		-- tiny shop bell and a cash box
		Build.ball(shop, "CounterBell", 0.35, (topCF * CFrame.new(4.3, 0.18, 0.5)).Position, Color3.fromRGB(220, 180, 90), M.Metal, { CanCollide = false })
		box(shop, "CashBox", V(0.9, 0.5, 0.6), topCF * CFrame.new(4.2, 0.25, -0.4), Color3.fromRGB(150, 160, 170), M.Metal)

		-- back shelves full of little things
		for level = 0, 2 do
			local shelfCF = cf * CFrame.new(0, 2.6 + level * 2, -4.5)
			box(shop, "Shelf", V(11, 0.2, 1.2), shelfCF, MID_WOOD, M.Wood)
			for k = 0, 9 do
				local x = -5 + k * 1.1 + ((k * level) % 3) * 0.08
				local kind = (k + level) % 4
				local color = ({ rose, CREAM, Color3.fromRGB(170, 210, 240), Color3.fromRGB(250, 220, 140), Color3.fromRGB(190, 220, 170) })[(k * 3 + level) % 5 + 1]
				if kind == 0 then
					jar(shop, (shelfCF * CFrame.new(x, 0.1, 0)).Position, 0.6, 0.5, color)
				elseif kind == 1 then
					Build.ball(shop, "Plush", 0.6, (shelfCF * CFrame.new(x, 0.4, 0)).Position, color, M.Fabric, { CanCollide = false })
				elseif kind == 2 then
					box(shop, "GiftBox", V(0.6, 0.5, 0.6), shelfCF * CFrame.new(x, 0.35, 0) * CFrame.Angles(0, math.rad(k * 13), 0), color)
				else
					Build.ball(shop, "MiniDaruma", 0.5, (shelfCF * CFrame.new(x, 0.35, 0)).Position, RED, M.SmoothPlastic, { CanCollide = false })
				end
			end
		end

		-- wind chimes along the front
		for k = 0, 3 do
			local pos = cf * CFrame.new(-4.5 + k * 3, 8.6, 3.2)
			box(shop, "ChimeString", V(0.04, 1, 0.04), pos * CFrame.new(0, -0.5, 0), Color3.fromRGB(240, 240, 240))
			Build.ball(shop, "Chime", 0.45, (pos * CFrame.new(0, -1.2, 0)).Position, ({ Color3.fromRGB(200, 230, 255), rose, Color3.fromRGB(255, 240, 200), Color3.fromRGB(200, 240, 210) })[k + 1], M.Glass, { CanCollide = false, Transparency = 0.2 })
		end
		-- crates, a potted plant and lanterns outside
		for k = 0, 2 do
			box(shop, "Crate", V(1.6, 1.2, 1.6), cf * CFrame.new(7.4, 0.6 + (k == 2 and 1.2 or 0), 1 + (k == 1 and 1.7 or 0)) * CFrame.Angles(0, math.rad(k * 11), 0), Color3.fromRGB(190, 150, 105), M.WoodPlanks)
		end
		Build.plant(shop, (cf * CFrame.new(-7.4, 0, 2.2)).Position, 1.2)
		Build.paperLantern(shop, (cf * CFrame.new(-6.2, 7.6, 3.6)).Position, LANTERNS[2])
		Build.paperLantern(shop, (cf * CFrame.new(6.2, 7.6, 3.6)).Position, LANTERNS[1])

		refs.shopPrompt = Build.prompt(counter, "Browse", "Sakura Goods", 0, 10)
		refs.shopkeeperSpot = { ground = (cf * CFrame.new(0, 0.5, -1.2)).Position, facing = (cf * CFrame.new(0, 0.5, 6)).Position }
		return shop
	end

	---------------------------------------------------------------------
	-- Break Room: arcade machines, a ball, snacks, places to sit
	---------------------------------------------------------------------

	local function buildArcade(parent, center, refs, Config)
		local room = Build.make("Model", { Name = "BreakRoom" }, parent)
		local c = center
		P(room, "Deck", V(26, 0.6, 18), c + V(0, 0.3, 0), Color3.fromRGB(176, 128, 92), M.WoodPlanks)
		for _, x in ipairs({ -12.5, 0, 12.5 }) do
			for _, z in ipairs({ -8.5, 8.5 }) do
				P(room, "Post", V(0.7, 10, 0.7), c + V(x, 5.3, z), DARK_WOOD, M.Wood)
			end
		end
		P(room, "RoofL", V(28, 0.5, 10.5), CFrame.new(c + V(0, 11.4, -4.6)) * CFrame.Angles(math.rad(-16), 0, 0), Color3.fromRGB(80, 62, 66), M.Slate)
		P(room, "RoofR", V(28, 0.5, 10.5), CFrame.new(c + V(0, 11.4, 4.6)) * CFrame.Angles(math.rad(16), 0, 0), Color3.fromRGB(80, 62, 66), M.Slate)
		P(room, "Ridge", V(28.4, 0.6, 0.9), c + V(0, 12.9, 0), Color3.fromRGB(60, 46, 50), M.Slate)
		P(room, "BackWall", V(26, 8, 0.4), c + V(0, 4.6, -8.8), Color3.fromRGB(245, 230, 215), M.Plaster)
		Build.lanternString(room, c + V(-12.5, 9.6, -8.5), c + V(12.5, 9.6, -8.5), 9, LANTERNS)
		Build.lanternString(room, c + V(-12.5, 9.6, 8.5), c + V(12.5, 9.6, 8.5), 9, LANTERNS)
		local sign = P(room, "Sign", V(6, 1.4, 0.3), c + V(0, 9, 8.9), Color3.fromRGB(110, 76, 58), M.Wood)
		Build.sign(sign, "Break Room", Enum.NormalId.Back, { color = Color3.fromRGB(255, 236, 214) })
		Build.sign(sign, "Break Room", Enum.NormalId.Front, { color = Color3.fromRGB(255, 236, 214) })

		-- two arcade machines against the back wall
		refs.arcade = {}
		for i, x in ipairs({ -8, -3.5 }) do
			local base = c + V(x, 0.6, -7)
			local body = (i == 1) and Color3.fromRGB(236, 150, 172) or Color3.fromRGB(150, 140, 220)
			P(room, "Cabinet", V(3.4, 6.4, 2.6), base + V(0, 3.2, 0), body, M.SmoothPlastic)
			local screen = P(room, "Screen", V(2.6, 2, 0.1), CFrame.new(base + V(0, 4.3, 1.2)) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(20, 16, 24), M.SmoothPlastic, { CanCollide = false })
			local screenGui = Build.artSurface(screen, Enum.NormalId.Back, Config.ART.arcadeScreen, "Arcade attract screen")
			local best = Build.make("TextLabel", { Name = "Best", Size = UDim2.fromScale(1, 0.22), Position = UDim2.fromScale(0, 0.78), BackgroundTransparency = 0.3, BackgroundColor3 = Color3.fromRGB(30, 20, 34), BorderSizePixel = 0, Text = "best: nobody yet", TextScaled = true, FontFace = Build.SOFT, TextColor3 = Color3.fromRGB(255, 230, 240) }, screenGui)
			local marquee = P(room, "Marquee", V(3.4, 0.9, 0.2), base + V(0, 6.1, 1.3), Color3.fromRGB(255, 240, 230), M.SmoothPlastic, { CanCollide = false })
			Build.artSurface(marquee, Enum.NormalId.Back, Config.ART.arcadeMarquee, "Arcade sign")
			local panel = P(room, "Controls", V(3.2, 0.3, 1.2), CFrame.new(base + V(0, 3.1, 1.8)) * CFrame.Angles(math.rad(15), 0, 0), Color3.fromRGB(40, 32, 46), M.SmoothPlastic)
			for b = 0, 2 do
				Build.cylinder(room, "Button", 0.15, 0.35, (panel.CFrame * CFrame.new(0.2 + b * 0.5, 0.12, 0)).Position, ({ RED, Color3.fromRGB(255, 220, 90), Color3.fromRGB(110, 180, 240) })[b + 1], M.SmoothPlastic, { CanCollide = false })
			end
			box(room, "Joystick", V(0.12, 0.5, 0.12), panel.CFrame * CFrame.new(-0.8, 0.3, 0), Color3.fromRGB(30, 30, 30))
			Build.ball(room, "JoystickTop", 0.3, (panel.CFrame * CFrame.new(-0.8, 0.6, 0)).Position, RED, M.SmoothPlastic, { CanCollide = false })
			Build.light(screen, 0.6, 8, Color3.fromRGB(255, 180, 220))
			table.insert(refs.arcade, { prompt = Build.prompt(panel, "Play Mochi Catch", "Arcade", 0, 8), best = best })
		end
		refs.arcadeSpot = { ground = c + V(-8, 0.6, -4.2), facing = c + V(-8, 0.6, -8) }

		-- capsule toy machine
		Build.cylinder(room, "GachaBase", 2.2, 1.8, c + V(1, 0.6, -7.4), RED, M.SmoothPlastic)
		Build.ball(room, "GachaGlobe", 1.9, c + V(1, 3.7, -7.4), Color3.fromRGB(230, 245, 255), M.Glass, { Transparency = 0.3, CanCollide = false })
		for k = 0, 5 do
			Build.ball(room, "Capsule", 0.45, c + V(1 + math.cos(k) * 0.45, 3.2 + (k % 2) * 0.4, -7.4 + math.sin(k) * 0.45), LANTERNS[k % 4 + 1], M.SmoothPlastic, { CanCollide = false })
		end

		-- vending machine (glowing front, rows of drinks)
		local vend = P(room, "VendingMachine", V(3.6, 6.6, 2.6), c + V(5.6, 3.9, -7.2), Color3.fromRGB(220, 230, 240), M.SmoothPlastic)
		box(room, "VendGlass", V(3, 4, 0.1), CFrame.new(c + V(5.6, 4.8, -5.85)), Color3.fromRGB(255, 250, 240), M.Neon).Transparency = 0.3
		for row = 0, 2 do
			for col = 0, 3 do
				Build.cylinder(room, "Can", 0.6, 0.4, c + V(4.5 + col * 0.72, 3.3 + row * 1.25, -5.95), ({ RED, Color3.fromRGB(120, 180, 240), Color3.fromRGB(255, 200, 90), Color3.fromRGB(150, 210, 150) })[(row + col) % 4 + 1], M.SmoothPlastic, { CanCollide = false })
			end
		end
		Build.light(vend, 0.7, 10, Color3.fromRGB(230, 240, 255))

		-- seating: low table with a board game, cushions, a bench
		P(room, "LowTable", V(4, 0.4, 3), c + V(6, 1.8, 2), MID_WOOD, M.Wood)
		P(room, "TableBase", V(3, 1, 2), c + V(6, 1.1, 2), DARK_WOOD, M.Wood)
		for gx = 0, 3 do
			for gz = 0, 3 do
				box(room, "BoardSquare", V(0.6, 0.05, 0.6), CFrame.new(c + V(5.1 + gx * 0.6, 2.03, 1.1 + gz * 0.6)), ((gx + gz) % 2 == 0) and CREAM or Color3.fromRGB(90, 70, 70))
			end
		end
		for k, off in ipairs({ V(3.3, 0, 2), V(8.7, 0, 2), V(6, 0, 4.6) }) do
			local cushion = P(room, "Cushion", V(2, 0.5, 2), c + off + V(0, 0.85, 0), ({ Color3.fromRGB(255, 205, 215), Color3.fromRGB(200, 220, 255), Color3.fromRGB(255, 235, 180) })[k], M.Fabric)
			Build.make("Seat", { Name = "CushionSeat", Size = V(1.8, 0.2, 1.8), CFrame = cushion.CFrame * CFrame.new(0, 0.2, 0), Anchored = true, Transparency = 1, CanCollide = false }, room)
		end
		Build.chair(room, CFrame.lookAt(c + V(-10, 0.6, 5), c + V(-6, 0.6, 2)), Color3.fromRGB(255, 220, 160))
		Build.chair(room, CFrame.lookAt(c + V(-7.5, 0.6, 6.4), c + V(-6, 0.6, 2)), Color3.fromRGB(200, 230, 210))
		Build.plant(room, c + V(11.5, 0.6, -7.5), 1.2)
		Build.plant(room, c + V(-11.5, 0.6, 7.5), 1)
		Build.cylinder(room, "Bin", 1.4, 1, c + V(10.8, 0.6, 7.4), Color3.fromRGB(150, 160, 150), M.Metal)

		-- a temari ball to kick around together (real physics)
		local ball = Build.ball(room, "TemariBall", 2.2, c + V(-4, 2.5, 3), Color3.fromRGB(255, 120, 150), M.Fabric, { Anchored = false })
		ball.CustomPhysicalProperties = PhysicalProperties.new(0.2, 0.4, 0.6)
		refs.ball = { part = ball, home = ball.Position }
		return room
	end

	---------------------------------------------------------------------
	-- Leaderboard board + donation box near the spawn
	---------------------------------------------------------------------

	local function buildLeaderboard(parent, ground, facing)
		local model = Build.make("Model", { Name = "Leaderboards" }, parent)
		local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z))
		for _, x in ipairs({ -7.6, 7.6 }) do
			P(model, "Post", V(0.8, 13, 0.8), cf * CFrame.new(x, 6.5, 0), DARK_WOOD, M.Wood)
		end
		P(model, "Roof", V(18, 0.6, 3), cf * CFrame.new(0, 13.2, 0.3), Color3.fromRGB(70, 58, 62), M.Slate)
		P(model, "Backing", V(15, 10, 0.5), cf * CFrame.new(0, 7.4, 0), Color3.fromRGB(120, 84, 62), M.Wood)
		local screen = P(model, "LeaderboardScreen", V(14, 9, 0.2), cf * CFrame.new(0, 7.4, -0.35), Color3.fromRGB(46, 32, 48), M.SmoothPlastic)
		screen:SetAttribute("Leaderboard", true)
		Build.light(screen, 0.4, 12, Color3.fromRGB(255, 210, 220))
		Build.paperLantern(model, (cf * CFrame.new(-8.6, 11, -0.8)).Position, LANTERNS[1])
		Build.paperLantern(model, (cf * CFrame.new(8.6, 11, -0.8)).Position, LANTERNS[2])
		return screen
	end

	local function buildDonationBox(parent, ground, refs)
		local model = Build.make("Model", { Name = "LanternFund" }, parent)
		local boxPart = P(model, "DonationBox", V(2.6, 2.4, 2), ground + V(0, 1.2, 0), Color3.fromRGB(150, 100, 72), M.WoodPlanks)
		box(model, "Slot", V(1.4, 0.05, 0.2), CFrame.new(ground + V(0, 2.42, 0)), Color3.fromRGB(30, 20, 20))
		local sign = P(model, "FundSign", V(3.2, 1.2, 0.2), ground + V(0, 3.5, -0.2), CREAM, M.Wood, { CanCollide = false })
		Build.sign(sign, "lantern fund", Enum.NormalId.Front, { color = Color3.fromRGB(150, 70, 100), font = Build.HAND })
		Build.sign(sign, "lantern fund", Enum.NormalId.Back, { color = Color3.fromRGB(150, 70, 100), font = Build.HAND })
		for k = 0, 2 do
			Build.paperLantern(model, ground + V(-2 + k * 2, 0.8, 1.8), LANTERNS[k + 1])
		end
		refs.donatePrompt = Build.prompt(boxPart, "Donate", "Lantern Fund", 0, 9)
	end

	---------------------------------------------------------------------
	-- Shrine
	---------------------------------------------------------------------

	local function foxStatue(parent, ground, facing)
		local cf = CFrame.lookAt(ground, V(facing.X, ground.Y, facing.Z))
		P(parent, "Pedestal", V(2.2, 2.4, 2.2), cf * CFrame.new(0, 1.2, 0), STONE, M.Slate)
		local stone = Color3.fromRGB(225, 220, 212)
		box(parent, "FoxBody", V(1, 1.6, 1.4), cf * CFrame.new(0, 3.2, 0.1), stone, M.Slate)
		local head = box(parent, "FoxHead", V(0.9, 0.8, 0.9), cf * CFrame.new(0, 4.3, -0.3) * CFrame.Angles(0, math.rad(8), 0), stone, M.Slate)
		box(parent, "FoxSnout", V(0.4, 0.35, 0.5), head.CFrame * CFrame.new(0, -0.1, -0.6), stone, M.Slate)
		for _, x in ipairs({ -0.28, 0.28 }) do
			box(parent, "FoxEar", V(0.25, 0.5, 0.15), head.CFrame * CFrame.new(x, 0.55, 0), stone, M.Slate)
		end
		box(parent, "FoxBib", V(1.05, 0.5, 0.2), cf * CFrame.new(0, 3.7, -0.62), RED, M.Fabric)
		box(parent, "FoxTail", V(0.5, 1.4, 0.5), cf * CFrame.new(0.35, 3.4, 0.95) * CFrame.Angles(math.rad(-25), 0, math.rad(-15)), stone, M.Slate)
	end

	local function buildShrine(parent, center, refs)
		local shrine = Build.make("Model", { Name = "Shrine" }, parent)
		local c = center

		P(shrine, "Platform", V(30, 1.2, 26), c + V(0, 0.6, 0), STONE, M.Slate)
		for i = 0, 2 do
			P(shrine, "Step", V(10, 0.4, 1.6), c + V(-16 - i * 1.6, 1.0 - i * 0.4, 0), STONE, M.Slate)
		end

		-- the shrine building (faces west, toward the festival)
		local base = c + V(6, 1.2, 0)
		P(shrine, "Floor", V(12, 1, 14), base + V(0, 0.5, 0), Color3.fromRGB(140, 100, 75), M.WoodPlanks)
		for _, x in ipairs({ -5.5, 5.5 }) do
			for _, z in ipairs({ -6.5, 6.5 }) do
				Build.cylinder(shrine, "Pillar", 9, 0.9, base + V(x, 1, z), RED, M.SmoothPlastic)
			end
		end
		P(shrine, "BackWall", V(0.6, 8, 13), base + V(5.5, 5, 0), Color3.fromRGB(240, 230, 215), M.Plaster)
		P(shrine, "Roof", V(16, 1.2, 18), base + V(0, 10.6, 0), Color3.fromRGB(55, 45, 45), M.Slate)
		P(shrine, "Roof2", V(12, 1, 14), base + V(0, 11.6, 0), Color3.fromRGB(55, 45, 45), M.Slate)
		P(shrine, "Beam", V(0.8, 0.8, 14), base + V(-5.5, 9.4, 0), RED)
		-- thick rope across the front with paper streamers
		P(shrine, "Shimenawa", V(13, 0.7, 0.7), CFrame.new(base + V(-5.9, 8.6, 0)) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(215, 190, 140), M.Fabric, { Shape = Enum.PartType.Cylinder, CanCollide = false })
		for k = 0, 4 do
			local z = -4.8 + k * 2.4
			for seg = 0, 2 do
				box(shrine, "Shide", V(0.05, 0.5, 0.35), CFrame.new(base + V(-5.95, 8 - seg * 0.45, z + ((seg % 2) * 0.2 - 0.1))), Color3.new(1, 1, 1))
			end
		end

		-- bell + rope + offering box
		local bell = Build.ball(shrine, "Bell", 1.6, base + V(-5.2, 8.2, 0), Color3.fromRGB(215, 175, 90), M.Metal)
		P(shrine, "BellRope", V(0.35, 5.5, 0.35), base + V(-5.6, 4.6, 0), Color3.fromRGB(230, 70, 60), M.Fabric, { CanCollide = false })
		local offering = P(shrine, "OfferingBox", V(2.4, 2, 4), base + V(-4, 2, 0), Color3.fromRGB(120, 80, 55), M.Wood)
		for k = 0, 4 do
			box(shrine, "Slat", V(2.42, 0.1, 0.2), CFrame.new(base + V(-4, 3.02, -1.6 + k * 0.8)), DARK_WOOD, M.Wood)
		end
		refs.bell = bell
		refs.bellPrompt = Build.prompt(offering, "Ring the bell", "Shrine", 0, 10)
		-- fruit offering on a little stand inside
		P(shrine, "OfferingStand", V(1.6, 1.4, 1.6), base + V(3.5, 1.7, 0), Color3.fromRGB(230, 220, 200), M.Wood)
		for k = 0, 3 do
			Build.ball(shrine, "Orange", 0.55, base + V(3.5 + (k % 2) * 0.4 - 0.2, 2.7 + math.floor(k / 3) * 0.4, (k % 3) * 0.4 - 0.4), Color3.fromRGB(255, 160, 60), M.SmoothPlastic, { CanCollide = false })
		end
		-- sake barrels stacked by the wall
		for k = 0, 2 do
			local pos = base + V(4, (k == 2 and 1.6 or 0), 8.6 + (k == 1 and 1.7 or 0) - (k == 2 and 0.85 or 0))
			Build.cylinder(shrine, "Barrel", 1.6, 1.6, pos, Color3.fromRGB(250, 248, 240), M.SmoothPlastic)
			Build.cylinder(shrine, "BarrelBand", 0.3, 1.65, pos + V(0, 0.6, 0), RED, M.Fabric)
		end

		-- omikuji (the lucky box) + fortune rack
		local omikuji = P(shrine, "OmikujiBox", V(2, 3, 2), c + V(-6, 2.7, 9), RED, M.Wood)
		local sign = P(shrine, "OmikujiSign", V(2.6, 1, 0.2), c + V(-6, 4.8, 9), CREAM, M.Wood)
		sign.CFrame = CFrame.lookAt(sign.Position, sign.Position + V(-1, 0, 0))
		Build.sign(sign, "おみくじ", Enum.NormalId.Front, { color = RED })
		refs.fortunePrompt = Build.prompt(omikuji, "Draw a fortune", "Omikuji", 0.5, 10)
		P(shrine, "RackTop", V(0.3, 0.3, 8), c + V(-8, 5, -9), DARK_WOOD, M.Wood)
		P(shrine, "RackPost", V(0.4, 4.5, 0.4), c + V(-8, 3.5, -12.8), DARK_WOOD, M.Wood)
		P(shrine, "RackPost", V(0.4, 4.5, 0.4), c + V(-8, 3.5, -5.2), DARK_WOOD, M.Wood)
		for k = 0, 13 do
			box(shrine, "Paper", V(0.1, 0.9, 0.3), CFrame.new(c + V(-8, 4.4, -12.4 + k * 0.55)) * CFrame.Angles(math.rad((k % 3 - 1) * 8), 0, 0), Color3.new(1, 1, 1))
		end

		-- ema: wooden wish plaques hanging on a frame
		P(shrine, "EmaFrame", V(0.4, 0.4, 6.6), c + V(-3, 5.4, -9.5), DARK_WOOD, M.Wood)
		for _, z in ipairs({ -12.6, -6.4 }) do
			P(shrine, "EmaPost", V(0.4, 4.2, 0.4), c + V(-3, 3.3, z), DARK_WOOD, M.Wood)
		end
		P(shrine, "EmaRoof", V(1.6, 0.25, 7.2), c + V(-3, 5.8, -9.5), Color3.fromRGB(70, 58, 62), M.Slate)
		for k = 0, 9 do
			local row = k % 2
			box(shrine, "Ema", V(0.08, 0.7, 0.9), CFrame.new(c + V(-3 + row * 0.12, 4.7 - row * 0.8, -12 + math.floor(k / 2) * 1.2 + row * 0.5)) * CFrame.Angles(math.rad((k % 3 - 1) * 7), 0, 0), Color3.fromRGB(225, 190, 140), M.Wood)
		end

		-- water basin with ladles
		P(shrine, "BasinStone", V(4, 2, 2.4), c + V(-9, 2.2, 3.6), STONE, M.Slate)
		box(shrine, "BasinWater", V(3.4, 0.1, 1.8), CFrame.new(c + V(-9, 3.2, 3.6)), Color3.fromRGB(120, 170, 200), M.Glass).Transparency = 0.3
		for k = 0, 1 do
			box(shrine, "LadleHandle", V(0.08, 0.08, 1.8), CFrame.new(c + V(-9.6 + k * 1.1, 3.35, 3.6)) * CFrame.Angles(math.rad(-10), math.rad(20 - k * 30), 0), Color3.fromRGB(200, 170, 120), M.Wood)
		end

		-- incense burner with smoke
		Build.cylinder(shrine, "IncenseBurner", 1.4, 1.6, c + V(-11, 1.2, -3), Color3.fromRGB(120, 95, 60), M.Metal)
		local smoke = box(shrine, "IncenseTop", V(1.2, 0.1, 1.2), CFrame.new(c + V(-11, 2.65, -3)), Color3.fromRGB(80, 70, 60))
		Build.make("ParticleEmitter", { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(230, 225, 235)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) }), Size = NumberSequence.new(0.4, 2), Lifetime = NumberRange.new(3, 5), Rate = 4, Speed = NumberRange.new(1, 1.6), SpreadAngle = Vector2.new(10, 10), Acceleration = V(0.3, 0.2, 0) }, smoke)

		foxStatue(shrine, c + V(-14, 1.2, -5), c + V(-30, 1.2, -5))
		foxStatue(shrine, c + V(-14, 1.2, 5), c + V(-30, 1.2, 5))
		Build.stoneLantern(shrine, c + V(-12, 1.2, -8))
		Build.stoneLantern(shrine, c + V(-12, 1.2, 8))
		Build.sakuraTree(shrine, c + V(4, 1.2, -16), 1.3, 99)
		Build.sakuraTree(shrine, c + V(4, 1.2, 16), 1.2, 98)
		-- a broom leaning on a pillar and a bucket
		box(shrine, "LeaningBroom", V(0.2, 4.5, 0.2), CFrame.new(base + V(-4.9, 2.2, 7.2)) * CFrame.Angles(math.rad(14), 0, 0), Color3.fromRGB(170, 130, 90), M.Wood)
		Build.cylinder(shrine, "Bucket", 1, 1, base + V(-3.5, 0, 7.8), Color3.fromRGB(150, 110, 75), M.Wood)

		local torii = Build.torii(shrine, c + V(-22, 0, 0), 10, 13)
		torii.WorldPivot = CFrame.new(c + V(-22, 0, 0))
		torii:PivotTo(CFrame.new(c + V(-22, 0, 0)) * CFrame.Angles(0, math.rad(90), 0))

		refs.keeperSpot = { ground = c + V(-19, 0, -4), facing = c + V(-19, 0, 4) }
		refs.bellSpot = { ground = c + V(-2.6, 1.2, 0), facing = base + V(-4, 1.2, 0) }
	end

	---------------------------------------------------------------------
	-- Koi pond: real water, rocky banks, a bridge with a little roof
	---------------------------------------------------------------------

	local POND_BLOBS = { { V(-10, 0, 0), 13 }, { V(6, 0, -2), 12 }, { V(15, 0, 3), 9 } }

	local function inPond(c, pos, margin)
		for _, blob in ipairs(POND_BLOBS) do
			local d = (V(pos.X, 0, pos.Z) - V(c.X + blob[1].X, 0, c.Z + blob[1].Z)).Magnitude
			if d < blob[2] - (margin or 0) then
				return true
			end
		end
		return false
	end

	local function buildPond(parent, center, refs, terrain)
		local pond = Build.make("Model", { Name = "Pond" }, parent)
		local c = center
		local rockColors = { Color3.fromRGB(150, 145, 140), Color3.fromRGB(125, 122, 118), Color3.fromRGB(170, 162, 150) }

		if terrain then
			for _, blob in ipairs(POND_BLOBS) do
				terrain:FillCylinder(CFrame.new(c + blob[1] + V(0, -2, 0)), 4, blob[2], M.Water)
				terrain:FillCylinder(CFrame.new(c + blob[1] + V(0, -4.6, 0)), 1.2, blob[2], M.Mud)
			end
			-- rocky bank: terrain rock all around the edge
			for _, blob in ipairs(POND_BLOBS) do
				for k = 0, 27 do
					local angle = k / 28 * math.pi * 2
					local pos = c + blob[1] + V(math.cos(angle) * blob[2], -0.6, math.sin(angle) * blob[2])
					if not inPond(c, pos, 1.5) then
						terrain:FillBall(pos, 1.3 + (k % 3) * 0.5, M.Rock)
					end
				end
			end
		else
			P(pond, "Water", V(46, 0.3, 26), c + V(2, 0.1, 0), Color3.fromRGB(110, 160, 190), M.Glass, { Transparency = 0.3, CanCollide = false })
		end

		-- big rocks along the bank, half sunk, all different
		for _, blob in ipairs(POND_BLOBS) do
			for k = 0, 9 do
				local angle = k / 10 * math.pi * 2 + blob[2]
				local pos = c + blob[1] + V(math.cos(angle) * (blob[2] + 0.5), 0.1, math.sin(angle) * (blob[2] + 0.5))
				if not inPond(c, pos, 0.5) and math.abs(pos.X - c.X) > 4 then
					local size = 1.6 + ((k * 7) % 5) * 0.4
					P(pond, "BankRock", V(size * 1.3, size * 0.8, size), CFrame.new(pos) * CFrame.Angles(math.rad((k * 31) % 20 - 10), math.rad(k * 47), math.rad((k * 13) % 16 - 8)), rockColors[k % 3 + 1], M.Rock)
				end
			end
		end

		-- arched bridge across the middle (runs north-south)
		local bridgeWood = Color3.fromRGB(150, 100, 72)
		local railRed = Color3.fromRGB(200, 60, 50)
		local function bridgeY(i)
			return 1.6 + math.cos(i / 5 * math.pi / 2) * 2.2
		end
		for i = -5, 5 do
			local z = i * 3.6
			P(pond, "BridgeDeck", V(6, 0.5, 3.8), c + V(0, bridgeY(i), z), bridgeWood, M.WoodPlanks)
			for _, dx in ipairs({ -3, 3 }) do
				P(pond, "BridgePost", V(0.4, 2.4, 0.4), c + V(dx, bridgeY(i) + 1.2, z), railRed)
			end
		end
		for _, dx in ipairs({ -3, 3 }) do
			for i = -5, 4 do
				local a, b = c + V(dx, bridgeY(i) + 2.3, i * 3.6), c + V(dx, bridgeY(i + 1) + 2.3, (i + 1) * 3.6)
				P(pond, "BridgeRail", V(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), railRed)
			end
		end
		-- the little canopy over the top of the bridge
		local topY = bridgeY(0)
		for _, dx in ipairs({ -3, 3 }) do
			for _, z in ipairs({ -3.6, 3.6 }) do
				P(pond, "CanopyPost", V(0.45, 6, 0.45), c + V(dx, topY + 3.2, z), railRed)
			end
		end
		P(pond, "CanopyL", V(4.4, 0.35, 10), CFrame.new(c + V(-1.9, topY + 6.8, 0)) * CFrame.Angles(0, 0, math.rad(24)), Color3.fromRGB(70, 58, 62), M.Slate)
		P(pond, "CanopyR", V(4.4, 0.35, 10), CFrame.new(c + V(1.9, topY + 6.8, 0)) * CFrame.Angles(0, 0, math.rad(-24)), Color3.fromRGB(70, 58, 62), M.Slate)
		P(pond, "CanopyRidge", V(0.6, 0.5, 10.4), c + V(0, topY + 7.7, 0), Color3.fromRGB(55, 45, 48), M.Slate)
		Build.paperLantern(pond, c + V(0, topY + 5.2, -3.6), LANTERNS[2])
		Build.paperLantern(pond, c + V(0, topY + 5.2, 3.6), LANTERNS[1])

		-- lily pads, lotus, reeds
		for k = 1, 16 do
			local pos = c + V(((k * 53) % 44) - 22, 0.05, ((k * 29) % 22) - 11)
			if inPond(c, pos, 2) and math.abs(pos.X - c.X) > 4 then
				Build.cylinder(pond, "LilyPad", 0.08, 2 + (k % 3) * 0.5, pos, Color3.fromRGB(110, 170, 100), M.SmoothPlastic, { CanCollide = false })
				if k % 3 == 0 then
					Build.ball(pond, "Lotus", 0.8, pos + V(0, 0.35, 0), Color3.fromRGB(255, 190, 210), M.SmoothPlastic, { CanCollide = false })
				end
			end
		end
		for _, blob in ipairs(POND_BLOBS) do
			for k = 0, 3 do
				local angle = k * 1.7 + blob[2]
				local pos = c + blob[1] + V(math.cos(angle) * (blob[2] - 1), -1, math.sin(angle) * (blob[2] - 1))
				if math.abs(pos.X - c.X) > 4 then
					for r = 0, 4 do
						box(pond, "Reed", V(0.12, 3 + (r % 3) * 0.6, 0.12), CFrame.new(pos + V((r % 3) * 0.3 - 0.3, 1.5, math.floor(r / 3) * 0.3)) * CFrame.Angles(math.rad((r - 2) * 5), 0, math.rad((r % 2) * 6 - 3)), Color3.fromRGB(110, 150, 80), M.Grass)
					end
				end
			end
		end

		-- the dock where Hina feeds the koi
		local dockCenter = c + V(22, 0.7, 3)
		local dock = P(pond, "Dock", V(7, 0.5, 4), dockCenter, MID_WOOD, M.WoodPlanks)
		for _, dx in ipairs({ -3, 3 }) do
			for _, dz in ipairs({ -1.7, 1.7 }) do
				P(pond, "DockPost", V(0.5, 3, 0.5), dockCenter + V(dx, -1.2, dz), DARK_WOOD, M.Wood)
			end
		end
		refs.koiPrompt = Build.prompt(dock, "Feed the koi", "Koi Pond", 0.5, 10)
		refs.feederSpot = { ground = dockCenter + V(-1.5, 0.25, -1), facing = dockCenter + V(-8, 0.25, -1) }
		refs.dockSpot = c + V(16, -0.6, 3)

		-- stepping stones from the path
		for k = 0, 4 do
			Build.cylinder(pond, "SteppingStone", 0.4, 2.2 - (k % 2) * 0.3, c + V(30 - k * 2.6, -0.1, 0 + math.sin(k) * 1.5), STONE, M.Slate)
		end

		-- koi fish
		refs.koi = {}
		local colors = { Color3.fromRGB(255, 130, 50), Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 70), Color3.fromRGB(240, 70, 50), Color3.fromRGB(255, 240, 220), Color3.fromRGB(255, 120, 40), Color3.fromRGB(255, 200, 120) }
		for i, color in ipairs(colors) do
			local fish = P(pond, "Koi", V(0.7, 0.35, 2), c + V(0, -0.6, 0), color, M.SmoothPlastic, { CanCollide = false, CanQuery = false, CanTouch = false })
			table.insert(refs.koi, { part = fish, radius = 4 + i * 1.1, speed = 0.22 + (i % 3) * 0.07, phase = i * 1.1 })
		end
		refs.pondCenter = c + V(2, 0, 0)

		Build.stoneLantern(pond, c + V(-8, 0, 15))
		Build.stoneLantern(pond, c + V(12, 0, -13))
		Build.fireflies(pond, V(60, 8, 40), c + V(0, 5, 0), 10)
		for _, z in ipairs({ -18, 18 }) do
			P(pond, "BenchSeat", V(6, 0.5, 2), c + V(30, 1.7, z), MID_WOOD, M.Wood)
			P(pond, "BenchLegs", V(5, 1.5, 1.6), c + V(30, 0.75, z), Color3.fromRGB(90, 65, 50), M.Wood)
		end
	end

	---------------------------------------------------------------------
	-- Banners: every one different
	---------------------------------------------------------------------

	local BANNERS = {
		{ "甘味処", Color3.fromRGB(250, 240, 225), Color3.fromRGB(120, 60, 80), Color3.fromRGB(236, 150, 172) },
		{ "だんご", Color3.fromRGB(240, 150, 175), Color3.new(1, 1, 1), Color3.fromRGB(150, 200, 140) },
		{ "かき氷", Color3.fromRGB(170, 215, 245), Color3.fromRGB(200, 50, 60), Color3.new(1, 1, 1) },
		{ "お茶", Color3.fromRGB(120, 160, 110), Color3.fromRGB(255, 248, 235), Color3.fromRGB(220, 200, 150) },
		{ "祭", Color3.fromRGB(200, 55, 50), Color3.new(1, 1, 1), Color3.fromRGB(250, 210, 90) },
		{ "たい焼き", Color3.fromRGB(70, 70, 120), Color3.fromRGB(255, 236, 200), Color3.fromRGB(230, 150, 90) },
		{ "縁日", Color3.fromRGB(240, 150, 80), Color3.new(1, 1, 1), Color3.fromRGB(120, 60, 50) },
		{ "ラムネ", Color3.fromRGB(200, 235, 245), Color3.fromRGB(40, 80, 140), Color3.fromRGB(110, 180, 220) },
		{ "福", Color3.fromRGB(255, 252, 245), Color3.fromRGB(200, 40, 50), Color3.fromRGB(200, 40, 50) },
		{ "花見", Color3.fromRGB(200, 180, 235), Color3.new(1, 1, 1), Color3.fromRGB(255, 200, 220) },
	}

	---------------------------------------------------------------------
	-- The whole lobby
	---------------------------------------------------------------------

	local function spawnPeople(lobby, refs, StoryData)
		local people = {}
		local function add(id, spec)
			spec.id = id
			spec.name = StoryData.LobbyPeople[id] and StoryData.LobbyPeople[id].name or id
			local person = People.spawn(lobby, spec)
			if person then
				people[id] = person
			end
			return person
		end
		add("fumiko", {
			ground = refs.shopkeeperSpot.ground, facing = refs.shopkeeperSpot.facing,
			skin = Color3.fromRGB(240, 205, 180), shirt = Color3.fromRGB(90, 100, 150), pants = Color3.fromRGB(70, 60, 70),
			apron = Color3.fromRGB(236, 150, 172), hat = { "bun", Color3.fromRGB(190, 185, 185) }, prop = "cloth", action = "wipe",
		})
		add("pip", {
			ground = V(26.5, 0, 101.5), facing = V(0, 0, 95), small = true,
			skin = Color3.fromRGB(200, 150, 120), shirt = Color3.fromRGB(255, 215, 100), pants = Color3.fromRGB(90, 130, 200),
			hat = { "cap", Color3.fromRGB(220, 80, 90) }, prop = "jar", action = "jar",
		})
		add("sato", {
			ground = refs.keeperSpot.ground, facing = refs.keeperSpot.facing,
			skin = Color3.fromRGB(225, 185, 150), shirt = Color3.fromRGB(250, 248, 242), pants = Color3.fromRGB(110, 80, 130),
			hat = { "strawHat", Color3.fromRGB(225, 200, 140) }, prop = "broom", action = "sweep",
		})
		add("ume", {
			ground = refs.bellSpot.ground, facing = refs.bellSpot.facing,
			skin = Color3.fromRGB(235, 200, 175), shirt = Color3.fromRGB(150, 100, 140), pants = Color3.fromRGB(80, 60, 80),
			scarf = Color3.fromRGB(200, 180, 230), hat = { "bun", Color3.fromRGB(240, 240, 240) }, action = "ring",
		})
		add("hina", {
			ground = refs.feederSpot.ground, facing = refs.feederSpot.facing,
			skin = Color3.fromRGB(245, 215, 195), shirt = Color3.fromRGB(170, 225, 200), pants = Color3.fromRGB(60, 70, 110),
			hat = { "headband", Color3.fromRGB(255, 170, 190) }, prop = "foodBag", action = "feed",
		})
		add("daichi", {
			ground = refs.arcadeSpot.ground, facing = refs.arcadeSpot.facing,
			skin = Color3.fromRGB(215, 170, 140), shirt = Color3.fromRGB(210, 80, 80), pants = Color3.fromRGB(60, 60, 70),
			hat = { "beanie", Color3.fromRGB(110, 170, 120) }, action = "play",
		})
		local kenji = add("kenji", {
			ground = V(2.5, 0, 70), facing = V(2.5, 0, 0), walker = true,
			skin = Color3.fromRGB(230, 190, 160), shirt = Color3.fromRGB(240, 150, 80), pants = Color3.fromRGB(70, 70, 90),
			hat = { "cap", Color3.fromRGB(60, 70, 120) }, carry = true, action = "carry",
		})
		if kenji then
			People.wander(kenji, { V(2.5, 0, 20), V(-2.5, 0, -20), V(-2.5, 0, 40), V(2.5, 0, 70) }, 3)
		end
		refs.people = people
	end

	function Lobby.build(StoryData, Config)
		local old = workspace:FindFirstChild("SakuraLobby")
		if old then
			old:Destroy()
		end
		local lobby = Build.make("Model", { Name = "SakuraLobby" }, workspace)
		local refs = { snacks = {}, petals = {} }

		local terrain = buildTerrain()
		if not terrain then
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
		-- flower planters around the plaza edge
		for k = 0, 7 do
			local angle = k / 8 * math.pi * 2 + 0.4
			local pos = V(math.cos(angle) * 21, 0, 95 + math.sin(angle) * 21)
			if not (pos.Z < 90 and math.abs(pos.X) < 12) then
				P(lobby, "Planter", V(3, 1.2, 1.6), CFrame.lookAt(pos + V(0, 0.6, 0), V(0, 0.6, 95)), MID_WOOD, M.WoodPlanks)
				for f = 0, 3 do
					Build.ball(lobby, "Flower", 0.6, pos + V(math.cos(angle + f) * 0.6, 1.5, math.sin(angle + f) * 0.4), LANTERNS[(k + f) % 4 + 1], M.SmoothPlastic, { CanCollide = false })
				end
			end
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
			local missing = notice.title == "MISSING"
			local gui = Build.make("SurfaceGui", { Face = Enum.NormalId.Right, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60 }, paper)
			Build.make("TextLabel", { Size = UDim2.fromScale(0.9, 0.2), Position = UDim2.fromScale(0.05, 0.04), BackgroundTransparency = 1, Text = notice.title, TextScaled = true, FontFace = Build.SERIF, TextColor3 = missing and Color3.fromRGB(170, 30, 40) or Color3.fromRGB(150, 70, 100) }, gui)
			Build.make("TextLabel", { Size = UDim2.fromScale(0.9, missing and 0.34 or 0.66), Position = UDim2.fromScale(0.05, missing and 0.62 or 0.28), BackgroundTransparency = 1, Text = notice.body, TextScaled = true, FontFace = Build.HAND, TextColor3 = Color3.fromRGB(70, 60, 60) }, gui)
			if missing then
				local photo = P(lobby, "MissingPhoto", V(0.05, 1.1, 1.1), paper.CFrame * CFrame.new(0.06, 0.25, 0), Color3.fromRGB(150, 150, 150), M.SmoothPlastic, { CanCollide = false })
				Build.artSurface(photo, Enum.NormalId.Right, Config.ART.miloPoster, "Milo poster photo")
			end
			Build.ball(lobby, "Pin", 0.3, paper.Position + V(0.15, 1.5, 0), LANTERNS[i], M.SmoothPlastic, { CanCollide = false })
		end

		-- Welcome sign
		local welcome = P(lobby, "WelcomeSign", V(0.5, 3.4, 12), V(13, 5, 84), Color3.fromRGB(80, 56, 46), M.Wood)
		Build.sign(welcome, "Sakura Street\nlantern festival", Enum.NormalId.Left, { color = Color3.fromRGB(255, 232, 214) })
		for _, z in ipairs({ 78.6, 89.4 }) do
			P(lobby, "SignPost", V(0.6, 7, 0.6), V(13, 3.5, z), DARK_WOOD, M.Wood)
		end

		refs.leaderboard = buildLeaderboard(lobby, V(-24, 0, 101), V(0, 0, 95))
		buildDonationBox(lobby, V(24, 0, 98), refs)

		-- Main festival street
		local paths = Build.make("Model", { Name = "Paths" }, lobby)
		stoneRow(paths, V(0, 0, 80), V(0, 0, -36), 8)
		stoneRow(paths, V(-66, 0, -34), V(66, 0, -34), 8)
		stoneRow(paths, V(4, 0, 30), V(52, 0, 30), 5) -- to the shrine
		stoneRow(paths, V(-4, 0, 30), V(-46, 0, 30), 5) -- to the pond
		stoneRow(paths, V(9, 0, -8), V(26, 0, -8), 4) -- to the break room
		stoneRow(paths, V(-6, 0, 98), V(-17, 0, 100), 4) -- to the leaderboards

		Build.torii(lobby, V(0, 0, 76), 14, 16)
		Build.torii(lobby, V(0, 0, -24), 12, 13)

		-- Sakura Goods (left side) and the other stalls
		buildGoods(lobby, CFrame.lookAt(V(-14, 0, 58), V(-15, 0, 58)), refs)
		local function stall(side, z, name, clothA, clothB)
			local pos = V(13 * side, 0, z)
			return Build.stall(lobby, CFrame.lookAt(pos, pos + V(side, 0, 0)), 10, name, clothA, clothB)
		end
		local pink, white, red, blue = Color3.fromRGB(255, 170, 195), Color3.fromRGB(255, 250, 245), Color3.fromRGB(220, 70, 70), Color3.fromRGB(150, 185, 235)
		local premium, premiumCounter = stall(1, 58, "Premium", Color3.fromRGB(200, 170, 255), white)
		refs.premiumPrompt = Build.prompt(premiumCounter, "Browse", "Premium Passes", 0, 10)
		Build.ball(premium, "Orb", 1.2, (premiumCounter.CFrame * CFrame.new(0, 2.4, 0)).Position, Color3.fromRGB(230, 210, 255), M.Neon)

		for _, snack in ipairs({
			{ -1, 38, "Taiyaki", red, white, "Taiyaki" },
			{ 1, 38, "Dango", pink, Color3.fromRGB(200, 235, 200), "Dango" },
			{ -1, 16, "Ramune", blue, white, "Ramune" },
			{ 1, 16, "Kakigori", Color3.fromRGB(170, 215, 255), white, "Shaved Ice" },
		}) do
			local s, counter = stall(snack[1], snack[2], snack[3], snack[4], snack[5])
			table.insert(refs.snacks, { prompt = Build.prompt(counter, "Take one", snack[6], 0, 10), item = snack[6] })
			-- a few things on each counter so none look empty
			for k = 0, 2 do
				Build.cylinder(s, "Dish", 0.15, 1, (counter.CFrame * CFrame.new(-3 + k * 3, 1.85, 0.3)).Position, CREAM, M.SmoothPlastic, { CanCollide = false })
			end
		end

		-- Lantern strings, streamers and banners over the street
		for i, z in ipairs({ 68, 48, 27, 6 }) do
			for _, x in ipairs({ -9, 9 }) do
				P(lobby, "StringPost", V(0.5, 13, 0.5), V(x, 6.5, z), DARK_WOOD, M.Wood)
			end
			Build.lanternString(lobby, V(-9, 13, z), V(9, 13, z), 7, LANTERNS)
			if i % 2 == 0 then
				for k = 0, 4 do
					box(lobby, "Streamer", V(0.4, 3.5 - (k % 2) * 0.8, 0.05), CFrame.new(V(9.4, 10.6 + (k % 2) * 0.4, z - 1 + k * 0.5)), LANTERNS[k % 4 + 1], M.Fabric)
				end
			end
		end
		for i, z in ipairs({ 72, 52, 35, 10, -12 }) do
			local a, b = BANNERS[i * 2 - 1], BANNERS[i * 2]
			Build.nobori(lobby, V(-6.5, 0, z), a[1], a[2], { textColor = a[3], trim = a[4], dots = (i % 2 == 0) and a[4] or nil, height = 11 + (i % 3) * 0.5 })
			Build.nobori(lobby, V(5.3, 0, z + 2), b[1], b[2], { textColor = b[3], trim = b[4], height = 10.5 + (i % 2) })
		end

		-- Big sakura in the middle
		Build.cylinder(lobby, "TreePlaza", 0.5, 30, V(0, -0.25, -6), STONE, M.Slate)
		Build.sakuraTree(lobby, V(0, 0, -6), 1.9, 7)

		buildShrine(lobby, V(72, 0, 30), refs)
		buildPond(lobby, V(-78, 0, 30), refs, terrain)
		buildArcade(lobby, V(40, 0, -6), refs, Config)

		-- Trees all around
		local treeSpots = {
			V(-26, 0, 70), V(26, 0, 74), V(-34, 0, 96), V(34, 0, 108), V(-36, 0, 4),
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

		-- Waiting rooms
		refs.huts = {}
		for i, hut in ipairs(HUTS) do
			local x = -54 + (i - 1) * 36
			table.insert(refs.huts, buildHut(lobby, V(x, 0, -52), hut[1], hut[2], i, Config))
		end

		-- Glowing petals to collect
		local petalFolder = Build.make("Folder", { Name = "Petals" }, lobby)
		local rng = Random.new(2024)
		local count = 0
		while count < 34 do
			local pos = V(rng:NextNumber(-120, 120), 1.6, rng:NextNumber(-80, 110))
			local wet = inPond(V(-78, 0, 30), pos, -3)
			local onStreet = math.abs(pos.X) < 18 and pos.Z > 0 and pos.Z < 75
			local inBreakRoom = math.abs(pos.X - 40) < 15 and math.abs(pos.Z + 6) < 11
			if not wet and not onStreet and not inBreakRoom then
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

		spawnPeople(lobby, refs, StoryData)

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
						target = refs.pondCenter + Vector3.new(math.cos(angle) * fish.radius, -0.6, math.sin(angle) * fish.radius * 0.6)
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
local Config = (function()
	--[[
		Config: numbers you'll want to change, all in one place.
		(Story text lives in StoryData.lua. This file is rewards, money and IDs.)
	]]

	local Config = {}

	---------------------------------------------------------------------
	-- Your Roblox group. Find the number in your group's web address:
	-- roblox.com/communities/12345678/...  ->  GROUP_ID = 12345678
	-- While it's 0 the group reward says "coming soon".
	---------------------------------------------------------------------
	Config.GROUP_ID = 0
	Config.GROUP_REVIVES = 3 -- free revives for joining the group

	---------------------------------------------------------------------
	-- Daily reward: petals for day 1, 2, 3... of logging in in a row.
	-- After day 7 it starts again from day 1 (but keeps counting your streak).
	---------------------------------------------------------------------
	Config.DAILY = { 10, 15, 20, 25, 30, 40, 75 }

	---------------------------------------------------------------------
	-- Rewards for total time played
	---------------------------------------------------------------------
	Config.PLAYTIME_REWARDS = {
		{ id = "play30", minutes = 30, petals = 50, label = "Play for 30 minutes" },
		{ id = "play120", minutes = 120, petals = 150, label = "Play for 2 hours" },
		{ id = "play300", minutes = 300, revives = 1, label = "Play for 5 hours" },
	}

	---------------------------------------------------------------------
	-- Rewards for endings. Use `endings = N` for "find N endings",
	-- or `ending = "good"` for one specific ending (names are in StoryData.Endings).
	---------------------------------------------------------------------
	Config.ENDING_REWARDS = {
		{ id = "end1", endings = 1, petals = 100, label = "Find your first ending" },
		{ id = "endGood", ending = "good", petals = 150, label = "Reach the ending \"Last Call\"" },
		{ id = "endAll", endings = 4, revives = 3, label = "Find every ending" },
	}

	---------------------------------------------------------------------
	-- Donations: make Developer Products on the Creator Hub
	-- (your game > Monetization > Developer Products), one per amount,
	-- and paste each product ID here. While an ID is 0 it says "coming soon".
	---------------------------------------------------------------------
	Config.DONATIONS = {
		{ id = 0, robux = 10 },
		{ id = 0, robux = 50 },
		{ id = 0, robux = 100 },
		{ id = 0, robux = 500 },
	}

	---------------------------------------------------------------------
	-- Lobby leaderboards. While there's no real data yet (or in Studio),
	-- the board shows sample rows marked "(sample)".
	---------------------------------------------------------------------
	Config.SHOW_SAMPLE_LEADERBOARD = true

	---------------------------------------------------------------------
	-- Arcade (Mochi Catch): petals per point, and the most petals per game
	---------------------------------------------------------------------
	Config.ARCADE_PETALS_PER_POINT = 0.2
	Config.ARCADE_MAX_PETALS = 15

	---------------------------------------------------------------------
	-- ART: your own pictures. Upload an image (Creator Hub > Development Items >
	-- Decals, or the Asset Manager in Studio), copy its ID number, paste it here.
	-- While a slot is "" you see a grey box with the name on it.
	-- (Size = what to draw your picture at.)
	---------------------------------------------------------------------
	Config.ART = {
		-- Title screen
		logo = "", -- "Mochi Moon logo"          1200 x 600, transparent background
		startButton = "", -- "Start button"      600 x 200, transparent background
		soloCard = "", -- "Play Alone card"      480 x 600
		friendsCard = "", -- "With Friends card" 480 x 600

		-- Lobby
		miloPoster = "", -- "Milo poster photo"          400 x 500 (photo on the MISSING poster)
		hutScroll = "", -- "Waiting room scroll"         300 x 900 (hanging scroll in each waiting room)
		arcadeMarquee = "", -- "Arcade sign"              1024 x 256 (top of the arcade machines)
		arcadeScreen = "", -- "Arcade attract screen"    512 x 384 (arcade machine screen)
		mochiPiece = "", -- "Mochi Catch: mochi"          128 x 128, transparent background
		basketPiece = "", -- "Mochi Catch: basket"       256 x 128, transparent background
		arcadeBackdrop = "", -- "Mochi Catch: background" 1024 x 768
	}

	return Config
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

local LobbyWorld = Lobby.build(StoryData, Config)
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

-- Your pictures (Config.ART) are shared with every player's screen from here
do
	local art = Instance.new("Folder")
	art.Name = "MochiArt"
	for key, id in pairs(Config.ART) do
		art:SetAttribute(key, id)
	end
	art.Parent = ReplicatedStorage
end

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

local profiles = {} -- player -> everything we remember about them
local checkGroup, rewardsReady -- (written further down)
local arcadeTimes, talkIndex = {}, {}

local SAVED_FIELDS = { "solo", "endings", "petals", "items", "playtime", "longestRun", "spent", "revives", "daily", "claimed", "chapters", "settings", "arcadeBest" }

local function newProfile()
	return {
		solo = nil,
		endings = {},
		petals = 0,
		items = {},
		passes = {},
		playtime = 0, -- seconds
		longestRun = 0, -- seconds, the longest single game
		spent = 0, -- Robux spent on passes + donations
		revives = 0,
		daily = { day = 0, streak = 0 },
		claimed = {}, -- reward id -> true
		chapters = 0, -- chapters finished
		settings = { music = 0.6, sfx = 0.8, bob = true, textSpeed = "normal" },
		arcadeBest = 0,
	}
end

local function loadProfile(player)
	local profile = newProfile()
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			for _, key in ipairs(SAVED_FIELDS) do
				if saved[key] ~= nil then
					if type(profile[key]) == "table" and type(saved[key]) == "table" and key == "settings" then
						for k, v in pairs(saved[key]) do
							profile.settings[k] = v
						end
					else
						profile[key] = saved[key]
					end
				end
			end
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
	local data = {}
	for _, key in ipairs(SAVED_FIELDS) do
		data[key] = profile[key]
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, data)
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
		settings = profile.settings,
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

-- (There's no leaderboard list in the corner any more: petals show in the menus.)
local function updateLeaderstats(_player) end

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
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(passId, Enum.InfoType.GamePass)
			end)
			if ok and info and info.PriceInRobux then
				profiles[player].spent += info.PriceInRobux
				saveProfile(player)
			end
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
local function swingBell()
	if bellBusy then
		return false
	end
	bellBusy = true
	local bell = LobbyWorld.bell
	local start = bell.CFrame
	for i = 1, 6 do
		bell.CFrame = start * CFrame.Angles(0, 0, math.rad(((i % 2 == 0) and 1 or -1) * (14 - i * 2)))
		task.wait(0.12)
	end
	bell.CFrame = start
	bellBusy = false
	return true
end
LobbyWorld.bellPrompt.Triggered:Connect(function(player)
	if not bellBusy then
		task.spawn(swingBell)
		whisper(player, "The bell rings softly. You make a wish.")
	end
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
			profile.chapters = math.max(profile.chapters, 1)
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
				{ speaker = "Mochi Moon Café", text = "Thank you for playing Mochi Moon Café." },
				{ speaker = "Mochi Moon Café", text = "Endings found: " .. found .. "/" .. #StoryData.EndingOrder .. "\nYour choices change the ending. Try again?" },
			}, { player })
			stillReading -= 1
			if player.Parent then
				EffectRemote:FireClient(player, "rewardsDot", true)
			end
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

local function recordRun(player, session)
	local profile = profiles[player]
	if profile and session and session.startedAt then
		profile.longestRun = math.max(profile.longestRun, math.floor(os.clock() - session.startedAt))
	end
end

local function returnToLobby(player)
	recordRun(player, sessionOf[player])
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
	session.startedAt = os.clock()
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

local MenuActions = {} -- filled in below (rewards, profile, settings...)
MenuRemote.OnServerEvent:Connect(function(player, action, arg)
	local handler = MenuActions[action]
	if handler and profiles[player] then
		handler(player, arg)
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
-- Lobby people, rewards, profile, settings, leaderboards, donations, arcade
---------------------------------------------------------------------

-- Talking to lobby people: each talk gives the next set of lines
for id, person in pairs(LobbyWorld.people or {}) do
	local info = StoryData.LobbyPeople[id]
	local homeFacing = person.spec.facing
	person.prompt.Triggered:Connect(function(player)
		if not info or not profiles[player] then
			return
		end
		talkIndex[player] = talkIndex[player] or {}
		local index = talkIndex[player][id] or 1
		talkIndex[player][id] = (index % #info.talk) + 1
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		person.busy = true
		if root then
			People.faceTowards(person, root.Position)
		end
		lobbyTalk(player, info.talk[index])
		task.delay(7, function()
			person.busy = false
			if person.root.Anchored then
				People.faceTowards(person, homeFacing)
			end
		end)
	end)
end

-- Grandma Ume rings the shrine bell every so often (the client animates her arm)
task.spawn(function()
	local ume = LobbyWorld.people and LobbyWorld.people.ume
	while ume and ume.model.Parent do
		task.wait(16 + math.random() * 6)
		if not ume.busy and not bellBusy then
			ume.model:SetAttribute("RingAt", workspace:GetServerTimeNow())
			task.wait(0.55)
			swingBell()
		end
	end
end)

-- The temari ball comes home if it gets kicked too far
task.spawn(function()
	local ball = LobbyWorld.ball
	while ball and ball.part.Parent do
		task.wait(8)
		if (ball.part.Position - ball.home).Magnitude > 70 or ball.part.Position.Y < -20 then
			ball.part.AssemblyLinearVelocity = Vector3.zero
			ball.part.AssemblyAngularVelocity = Vector3.zero
			ball.part.CFrame = CFrame.new(ball.home)
		end
	end
end)

-- Group ----------------------------------------------------------------
checkGroup = function(player)
	local profile = profiles[player]
	if not profile or Config.GROUP_ID == 0 then
		return false
	end
	local ok, inGroup = pcall(function()
		return player:IsInGroup(Config.GROUP_ID)
	end)
	profile.inGroup = ok and inGroup or false
	return profile.inGroup
end

-- Daily ----------------------------------------------------------------
local function today()
	return math.floor(os.time() / 86400)
end

local function dailyInfo(profile)
	local day = today()
	local ready = profile.daily.day ~= day
	local streak = profile.daily.streak
	if ready then
		streak = (profile.daily.day == day - 1) and streak + 1 or 1
	end
	local index = ((math.max(streak, 1) - 1) % #Config.DAILY) + 1
	return { ready = ready, streak = math.max(streak, 1), index = index, amounts = Config.DAILY }
end

-- Reward list ------------------------------------------------------------
local function countEndings(profile)
	local found = 0
	for _ in pairs(profile.endings) do
		found += 1
	end
	return found
end

local function rewardList(profile)
	local list = {}
	-- group
	table.insert(list, {
		id = "group",
		title = "Join the group",
		prize = Config.GROUP_REVIVES .. " revives",
		progress = (Config.GROUP_ID == 0) and "coming soon" or (profile.inGroup and "joined" or "not joined yet"),
		ready = Config.GROUP_ID ~= 0 and profile.inGroup == true,
		claimed = profile.claimed.group == true,
		revives = Config.GROUP_REVIVES,
	})
	local minutes = math.floor(profile.playtime / 60)
	for _, reward in ipairs(Config.PLAYTIME_REWARDS) do
		table.insert(list, {
			id = reward.id,
			title = reward.label,
			prize = reward.petals and (reward.petals .. " petals") or (reward.revives .. " revive" .. (reward.revives == 1 and "" or "s")),
			progress = math.min(minutes, reward.minutes) .. " / " .. reward.minutes .. " min",
			ready = minutes >= reward.minutes,
			claimed = profile.claimed[reward.id] == true,
			petals = reward.petals,
			revives = reward.revives,
		})
	end
	local found = countEndings(profile)
	for _, reward in ipairs(Config.ENDING_REWARDS) do
		local done, progress
		if reward.ending then
			done = profile.endings[reward.ending] == true
			progress = done and "found" or "not found yet"
		else
			done = found >= reward.endings
			progress = math.min(found, reward.endings) .. " / " .. reward.endings
		end
		table.insert(list, {
			id = reward.id,
			title = reward.label,
			prize = reward.petals and (reward.petals .. " petals") or (reward.revives .. " revive" .. (reward.revives == 1 and "" or "s")),
			progress = progress,
			ready = done,
			claimed = profile.claimed[reward.id] == true,
			petals = reward.petals,
			revives = reward.revives,
		})
	end
	return list
end

rewardsReady = function(player)
	local profile = profiles[player]
	if not profile then
		return false
	end
	if dailyInfo(profile).ready then
		return true
	end
	for _, reward in ipairs(rewardList(profile)) do
		if reward.ready and not reward.claimed then
			return true
		end
	end
	return false
end

local function sendRewards(player)
	local profile = profiles[player]
	local list = rewardList(profile)
	for _, reward in ipairs(list) do
		reward.petals, reward.revives = nil, nil -- the screen only needs the text
	end
	EffectRemote:FireClient(player, "rewards", {
		petals = profile.petals,
		revives = profile.revives,
		daily = dailyInfo(profile),
		list = list,
	})
	EffectRemote:FireClient(player, "rewardsDot", rewardsReady(player))
end

MenuActions.rewards = function(player)
	checkGroup(player)
	sendRewards(player)
end

MenuActions.claim = function(player, id)
	local profile = profiles[player]
	if id == "daily" then
		local info = dailyInfo(profile)
		if info.ready then
			profile.daily = { day = today(), streak = info.streak }
			addPetals(player, Config.DAILY[info.index], "daily reward, day " .. info.streak)
			saveProfile(player)
		end
	elseif type(id) == "string" then
		if id == "group" then
			checkGroup(player)
		end
		for _, reward in ipairs(rewardList(profile)) do
			if reward.id == id and reward.ready and not reward.claimed then
				profile.claimed[id] = true
				if reward.petals then
					addPetals(player, reward.petals, reward.title)
				end
				if reward.revives then
					profile.revives += reward.revives
					EffectRemote:FireClient(player, "popup", "+" .. reward.revives .. " revive" .. (reward.revives == 1 and "" or "s"))
				end
				saveProfile(player)
			end
		end
	end
	sendRewards(player)
end

-- Profile + endings ------------------------------------------------------
local function sendProfileData(player)
	local profile = profiles[player]
	local endings = {}
	for _, id in ipairs(StoryData.EndingOrder) do
		local ending = StoryData.Endings[id]
		local found = profile.endings[id] == true
		table.insert(endings, { found = found, title = found and ending.title or "???", kind = found and ending.kind or "Not found yet" })
	end
	EffectRemote:FireClient(player, "profileData", {
		name = player.DisplayName,
		playtime = profile.playtime,
		chapters = profile.chapters,
		totalChapters = 1,
		endingsFound = countEndings(profile),
		totalEndings = #StoryData.EndingOrder,
		endings = endings,
		longestRun = profile.longestRun,
		petals = profile.petals,
		revives = profile.revives,
		arcadeBest = profile.arcadeBest,
	})
end
MenuActions.profile = sendProfileData

-- Settings ---------------------------------------------------------------
local TEXT_SPEEDS = { slow = true, normal = true, fast = true }
MenuActions.settings = function(player, new)
	local profile = profiles[player]
	if type(new) ~= "table" then
		return
	end
	local settings = profile.settings
	if type(new.music) == "number" then
		settings.music = math.clamp(new.music, 0, 1)
	end
	if type(new.sfx) == "number" then
		settings.sfx = math.clamp(new.sfx, 0, 1)
	end
	if type(new.bob) == "boolean" then
		settings.bob = new.bob
	end
	if TEXT_SPEEDS[new.textSpeed] then
		settings.textSpeed = new.textSpeed
	end
	profile.settingsDirty = true -- saved with the next autosave
end

-- Donations ----------------------------------------------------------------
LobbyWorld.donatePrompt.Triggered:Connect(function(player)
	local options = {}
	for i, donation in ipairs(Config.DONATIONS) do
		table.insert(options, { index = i, robux = donation.robux, ready = donation.id ~= 0 })
	end
	EffectRemote:FireClient(player, "donate", options)
end)

MenuActions.donate = function(player, index)
	local donation = type(index) == "number" and Config.DONATIONS[index]
	if not donation then
		return
	end
	if donation.id == 0 then
		whisper(player, "Donations are coming soon. Thank you for wanting to help!")
		return
	end
	MarketplaceService:PromptProductPurchase(player, donation.id)
end

MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not profiles[player] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, donation in ipairs(Config.DONATIONS) do
		if donation.id ~= 0 and donation.id == receipt.ProductId then
			profiles[player].spent += receipt.CurrencySpent or donation.robux
			saveProfile(player)
			EffectRemote:FireClient(player, "popup", "Thank you! Pip lights a new lantern for you.")
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Arcade: Mochi Catch ------------------------------------------------------
local arcadeRecord = { name = nil, score = 0 }
for _, cabinet in ipairs(LobbyWorld.arcade or {}) do
	cabinet.prompt.Triggered:Connect(function(player)
		local last = arcadeTimes[player]
		if last and os.clock() - last < 25 then
			return
		end
		arcadeTimes[player] = os.clock()
		EffectRemote:FireClient(player, "arcade", { best = profiles[player] and profiles[player].arcadeBest or 0 })
	end)
end

MenuActions.arcade = function(player, score)
	local started = arcadeTimes[player]
	if type(score) ~= "number" or score ~= score or not started then
		return
	end
	local elapsed = os.clock() - started
	arcadeTimes[player] = os.clock() - 5 -- a short wait before the next game
	if elapsed < 25 or elapsed > 180 then
		return -- a game lasts 30 seconds, so anything else isn't a real score
	end
	score = math.clamp(math.floor(score), 0, 120)
	local profile = profiles[player]
	if score > profile.arcadeBest then
		profile.arcadeBest = score
	end
	if score > arcadeRecord.score then
		arcadeRecord = { name = player.DisplayName, score = score }
		for _, cabinet in ipairs(LobbyWorld.arcade) do
			cabinet.best.Text = "best: " .. arcadeRecord.name .. "  " .. score
		end
	end
	local petals = math.min(math.floor(score * Config.ARCADE_PETALS_PER_POINT), Config.ARCADE_MAX_PETALS)
	if petals > 0 then
		addPetals(player, petals, "Mochi Catch")
	end
end

-- Leaderboards -------------------------------------------------------------
local BOARDS = {
	{ key = "LB_LongestRun", title = "Longest Run", field = "longestRun" },
	{ key = "LB_Playtime", title = "Most Time Played", field = "playtime" },
	{ key = "LB_Spent", title = "Most Spent", field = "spent" },
}
local SAMPLE_NAMES = { "mochi_fan", "sakuraLatte", "nightbarista", "ramune_kid", "koi_keeper", "lanternlight", "strawberrymilk", "petalpusher" }
local boardStores = {}
for _, board in ipairs(BOARDS) do
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(board.key)
	end)
	boardStores[board.key] = ok and result or nil
end
local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	nameCache[userId] = ok and name or ("player " .. userId)
	return nameCache[userId]
end

local leaderboardData = {}
local function refreshLeaderboards()
	local data = {}
	for b, board in ipairs(BOARDS) do
		local rows = {}
		local store = boardStores[board.key]
		if store then
			local ok, page = pcall(function()
				return store:GetSortedAsync(false, 10):GetCurrentPage()
			end)
			if ok then
				for _, entry in ipairs(page) do
					local userId = tonumber(entry.key)
					if userId then
						table.insert(rows, { name = nameOf(userId), value = entry.value })
					end
				end
			end
		end
		local sample = false
		if #rows == 0 and Config.SHOW_SAMPLE_LEADERBOARD then
			sample = true
			for i = 1, 8 do
				local value = (b == 3) and (900 - i * 100) or ((b == 1) and (2400 - i * 230) or (500 - i * 55))
				table.insert(rows, { name = SAMPLE_NAMES[i], value = value })
			end
		end
		table.insert(data, { title = board.title, kind = board.field, rows = rows, sample = sample })
	end
	leaderboardData = data
	EffectRemote:FireAllClients("leaderboard", leaderboardData)
end

local function pushToLeaderboards(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	for _, board in ipairs(BOARDS) do
		local store = boardStores[board.key]
		local value = profile[board.field]
		if board.field == "playtime" then
			value = math.floor(value / 60) -- minutes
		end
		if store and value and value > 0 then
			pcall(function()
				store:SetAsync(tostring(player.UserId), math.floor(value))
			end)
		end
	end
end

MenuActions.leaderboard = function(player)
	EffectRemote:FireClient(player, "leaderboard", leaderboardData)
end

-- Playtime clock, autosave and leaderboard refresh -------------------------
task.spawn(function()
	local sinceSave, sinceBoards = 0, 999
	while true do
		local now = os.clock()
		for _, profile in pairs(profiles) do
			if profile.lastTick then
				profile.playtime += now - profile.lastTick
			end
			profile.lastTick = now
		end
		if sinceSave >= 120 then
			sinceSave = 0
			for player in pairs(profiles) do
				saveProfile(player)
				pushToLeaderboards(player)
			end
		end
		if sinceBoards >= 90 then
			sinceBoards = 0
			refreshLeaderboards()
		end
		task.wait(15)
		sinceSave += 15
		sinceBoards += 15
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
	profiles[player].lastTick = os.clock()
	EffectRemote:FireClient(player, "leaderboard", leaderboardData)
	task.delay(4, function()
		if player.Parent and profiles[player] then
			checkGroup(player)
			EffectRemote:FireClient(player, "rewardsDot", rewardsReady(player))
		end
	end)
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
		recordRun(player, session)
		if session.mode == "solo" and not session.finished and profiles[player] then
			profiles[player].solo = session.data -- saved just below
		end
		sessionOf[player] = nil
	end
	saveProfile(player)
	pushToLeaderboards(player)
	profiles[player] = nil
	playerArea[player] = nil
	hutOf[player] = nil
	starting[player] = nil
	petalTimes[player] = nil
	fortuneCooldown[player] = nil
	arcadeTimes[player] = nil
	talkIndex[player] = nil
end)

game:BindToClose(function()
	for player in pairs(profiles) do
		saveProfile(player)
	end
end)

print("[MochiMoon] Server ready!")
