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
			{ text = "Something hard is inside. A name tag: MILO, Employee of the Month.", read = { kind = "note", title = "MILO", body = "Employee of the Month. Scratched on the back: the code is the day he hired you" } },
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
			{ text = "Underneath it says: \"Day One. They finally came.\"", read = { kind = "note", title = "Day One", body = "They finally came." } },
			{ speaker = "You", text = "(The day I started... that could be the code.)" },
		},
		polaroids = {
			{ text = "A corkboard covered in polaroids." },
			{ text = "You walking home. You at the café window. You waiting for the bus." },
			{ text = "You, asleep.", effect = "flicker", read = { kind = "photo", body = "you, asleep" } },
			{ speaker = "You", text = "(When did he take these?)" },
		},
		drawerLocked = {
			{ text = "The drawer has a small four-digit lock." },
		},
		drawer = {
			{ text = "Click. The drawer slides open." },
			{ text = "A pink notebook and a heart-shaped key." },
			{ speaker = "Note", text = "\"Day Three. Left a note on their locker and blamed it on Milo. Now they'll let me walk them home.\"", read = { kind = "note", title = "Day Three", body = "Left a note on their locker and blamed it on Milo. Now they'll let me walk them home." } },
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
			line = "Some cafés never close. Neither does this one.", -- the one line on the ending card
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
			line = "You listened. Someone was watching out for you, too.", -- the one line on the ending card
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
			line = "You got out. He still knows the way to your door.", -- the one line on the ending card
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
			line = "Free, for now. The hooded stranger was right.", -- the one line on the ending card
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

	-- The one info board in front of the spawn (four flyers, left to right)
	StoryData.Notices = {
		{ title = "HELP WANTED", body = "Mochi Moon Café\nfriendly barista wanted\nevenings only\nno family nearby preferred\nask for Theo" },
		{ title = "MISSING", body = "Milo Arai, 19\nlast seen leaving work\non Sakura Street\nplease call if seen" },
		{ title = "LOST CAT", body = "ginger, very friendly\nanswers to Biscuit\nreward: free taiyaki" },
		{ title = "LANTERN FESTIVAL", body = "every night this week\nfollow the lights\ndown Sakura Street" },
	}

	-- Madame Lune's fortune slips. Mostly cute. The three marked odd = true are
	-- slightly wrong on purpose (they pay off later in the story).
	StoryData.Fortunes = {
		{ title = "Great Blessing", text = "Something sweet is waiting for you around the corner." },
		{ title = "Blessing", text = "A new job will change your life." },
		{ title = "Small Blessing", text = "Wear something pink today. It suits you." },
		{ title = "Blessing", text = "A stranger will tell you the truth. Listen." },
		{ title = "Small Blessing", text = "Drink your tea slowly. Good things take time." },
		{ title = "Great Blessing", text = "Your favourite flavour is strawberry. (Correct.)" },
		{ title = "Blessing", text = "A cat will choose you as its friend this week." },
		{ title = "Small Blessing", text = "The next lantern you see is for you." },
		{ title = "Blessing", text = "Someone is proud of you. Say thank you." },
		{ title = "Small Blessing", text = "Try the shaved ice. Trust the shaved ice." },
		{ title = "Great Blessing", text = "Lucky colour: cream. Lucky number: 7." },
		{ title = "Blessing", text = "A small kindness today comes back to you tomorrow." },
		{ title = "Small Blessing", text = "You will win at Mochi Catch. Eventually." },
		{ title = "Blessing", text = "Your plants are happy. Water them anyway." },
		{ title = "Small Blessing", text = "Take the long way home. The flowers are nice." },
		{ title = "Blessing", text = "A friend is thinking of a joke to tell you." },
		{ title = "Great Blessing", text = "Petals will find their way into your pockets." },
		{ title = "Small Blessing", text = "Bring an umbrella. Or don't. It's only a little rain." },
		{ title = "Blessing", text = "Something you lost will turn up in a funny place." },
		{ title = "Small Blessing", text = "Say hello to the koi. They remember faces." },
		{ title = "Uncertain", text = "Someone already knows your coffee order. And your shift times.", odd = true },
		{ title = "Curse", text = "Do not stay after closing. Whatever he says.", odd = true },
		{ title = "Uncertain", text = "Count the photos on the café wall. Then count them again.", odd = true },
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
		madame = {
			name = "Madame Lune", -- the fortune teller in the tent by the shrine path
			talk = {
				{ -- DRAFT
					{ speaker = "Madame Lune", text = "Ah. Sit, sit. Well... stand. The stool is mine." },
					{ speaker = "Madame Lune", text = "One fortune a day, from the rack. Take one when your hands feel lucky." },
				},
				{ -- DRAFT
					{ speaker = "Madame Lune", text = "The cards like you. That is rarer than you would think." },
				},
				{ -- DRAFT
					{ speaker = "Madame Lune", text = "Someone keeps asking me about you. I told him the cards are private." },
				},
			},
		},
		walkerA = {
			name = "Aiko", -- out for a walk
			talk = {
				{ -- DRAFT
					{ speaker = "Aiko", text = "Have you seen the flyers on the board? Another one went up this week." },
					{ speaker = "Aiko", text = "I'm sure it's nothing. People move away all the time." },
				},
			},
		},
		walkerB = {
			name = "Taro", -- walking his evening loop
			talk = {
				{ -- DRAFT
					{ speaker = "Taro", text = "Evening! I walk this loop every night. Fountain, koi, shrine, home." },
					{ speaker = "Taro", text = "The café lights stay on very late, don't they?" },
				},
			},
		},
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
	-- World signs, stall names, billboards, banners and floating name tags use ONE font.
	-- GameServer sets this from Config.FONTS.signs before anything is built.
	Build.SIGN_FONT = Font.fromEnum(Enum.Font.PatrickHand)
	Build.SIGN_INK = Color3.fromRGB(88, 58, 44) -- dark warm brown, no outline
	Build.SIGN_INK_LIGHT = Color3.fromRGB(252, 240, 222) -- for the rare dark board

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
			FontFace = Build.SIGN_FONT,
			TextColor3 = options.onDark and Build.SIGN_INK_LIGHT or Build.SIGN_INK,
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
		-- AlwaysOnTop = false: walls and counters in front of it hide it
		local gui = Build.make("BillboardGui", {
			Size = UDim2.fromOffset(width or 220, height or 50),
			StudsOffset = Vector3.new(0, offsetY or 3, 0),
			MaxDistance = 60,
			AlwaysOnTop = false,
			LightInfluence = 0.3,
		}, part)
		local label = Build.make("TextLabel", {
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(250, 242, 228),
			BackgroundTransparency = 0.12,
			Text = text,
			TextScaled = true,
			FontFace = Build.SIGN_FONT,
			TextColor3 = Build.SIGN_INK,
		}, gui)
		Build.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, label)
		Build.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, label)
		return label
	end

	function Build.prompt(part, actionText, objectText, hold, distance, seeThrough)
		-- RequiresLineOfSight: the "E" prompt does not show through walls and counters
		local prompt = Build.make("ProximityPrompt", {
			ActionText = actionText,
			ObjectText = objectText or "",
			HoldDuration = hold or 0,
			MaxActivationDistance = distance or 10,
			RequiresLineOfSight = not seeThrough,
		}, part)
		-- every E press shows up in the Output window, so you can see the server got it
		prompt.Triggered:Connect(function(player)
			print("[MochiMoon] E pressed: " .. prompt.ActionText .. " (" .. prompt.ObjectText .. ") by " .. player.Name)
		end)
		return prompt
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
		Build.light(body, 1, 16, Color3.fromRGB(255, 218, 186)) -- warm white, so the grey paths stay grey at night
		return lantern
	end

	-- Japanese stone lantern (tōrō)
	function Build.stoneLantern(parent, ground)
		-- every piece sits exactly on the one below (no gaps, nothing floating)
		local stone = Color3.fromRGB(165, 160, 155)
		local lantern = Build.make("Model", { Name = "StoneLantern" }, parent)
		local up = function(y)
			return ground + Vector3.new(0, y, 0)
		end
		Build.part(lantern, "Base", Vector3.new(2.6, 0.6, 2.6), up(0.3), stone, M.Slate)
		Build.cylinder(lantern, "Post", 2.4, 1.1, up(0.6), stone, M.Slate)
		Build.part(lantern, "Platform", Vector3.new(2.4, 0.4, 2.4), up(3.2), stone, M.Slate)
		-- the firebox: a warm paper box between four little stone posts
		local paper = Build.part(lantern, "PaperBox", Vector3.new(1.4, 1.4, 1.4), up(4.1), Color3.fromRGB(255, 226, 186), M.SmoothPlastic, { CastShadow = false })
		Build.light(paper, 1, 16, Color3.fromRGB(255, 222, 192))
		for _, x in ipairs({ -0.85, 0.85 }) do
			for _, z in ipairs({ -0.85, 0.85 }) do
				Build.part(lantern, "Corner", Vector3.new(0.35, 1.4, 0.35), up(4.1) + Vector3.new(x, 0, z), stone, M.Slate)
			end
		end
		Build.part(lantern, "Roof", Vector3.new(3.2, 0.5, 3.2), up(5.05), stone, M.Slate)
		Build.part(lantern, "RoofTop", Vector3.new(2.2, 0.4, 2.2), up(5.5), stone, M.Slate)
		Build.ball(lantern, "Top", 0.8, up(6.05), stone, M.Slate)
		return lantern
	end

	function Build.torii(parent, center, width, height, label)
		-- A wooden gate in the game's warm wood colours (no writing unless you give it a label)
		local wood = Color3.fromRGB(150, 104, 74)
		local dark = Color3.fromRGB(96, 66, 52)
		local torii = Build.make("Model", { Name = "Gate" }, parent)
		local half = width / 2
		for _, x in ipairs({ -half, half }) do
			Build.cylinder(torii, "Pillar", height, 1.4, center + Vector3.new(x, 0, 0), wood, M.Wood)
			Build.cylinder(torii, "Foot", 0.8, 1.9, center + Vector3.new(x, 0, 0), Color3.fromRGB(190, 180, 170), M.Slate)
		end
		Build.part(torii, "TopBeam", Vector3.new(width + 5, 1.1, 2), center + Vector3.new(0, height + 1.05, 0), dark, M.Wood)
		Build.part(torii, "UnderBeam", Vector3.new(width + 3.4, 0.8, 1.6), center + Vector3.new(0, height, 0), wood, M.Wood)
		Build.part(torii, "CrossBeam", Vector3.new(width + 1.6, 0.7, 1), center + Vector3.new(0, height - 3.4, 0), wood, M.Wood)
		if label then
			local plaque = Build.part(torii, "Plaque", Vector3.new(math.min(width - 2, 9), 1.8, 0.3), center + Vector3.new(0, height - 1.7, 0), Color3.fromRGB(255, 246, 235), M.Wood)
			Build.sign(plaque, label, Enum.NormalId.Back, { font = Build.SOFT, color = Color3.fromRGB(120, 70, 80) })
			Build.sign(plaque, label, Enum.NormalId.Front, { font = Build.SOFT, color = Color3.fromRGB(120, 70, 80) })
		end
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
			Material = M.SmoothPlastic,
			TopSurface = Enum.SurfaceType.Smooth,
		}, chair)
		Build.part(chair, "Back", Vector3.new(2.2, 2.2, 0.3), cf * CFrame.new(0, 3.2, 1), color, M.SmoothPlastic)
		local gold = Color3.fromRGB(215, 180, 120)
		for _, x in ipairs({ -0.85, 0.85 }) do
			for _, z in ipairs({ -0.85, 0.85 }) do
				Build.part(chair, "Leg", Vector3.new(0.22, 1.7, 0.22), cf * CFrame.new(x, 0.85, z), gold, M.Metal)
			end
		end
		print(string.format("[MochiMoon] Seat check (chair in %s): floor %.2f, seat top %.2f", parent and parent.Name or "?", cf.Position.Y, seat.Position.Y + seat.Size.Y / 2))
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
			Build.part(stall, "Roof", Vector3.new(width / strips, 0.2, 6), cf * CFrame.new(x, 9.2, -1.2) * CFrame.Angles(math.rad(-14), 0, 0), (i % 2 == 0) and clothA or clothB, M.SmoothPlastic)
		end
		local signPart = Build.part(stall, "Sign", Vector3.new(width * 0.7, 1.6, 0.25), cf * CFrame.new(0, 8, 1.4), Color3.fromRGB(232, 210, 178), M.Wood)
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
	function Build.nobori(parent, ground, color, options)
		-- A tall soft cloth banner on a wooden pole (no writing, just colour and a trim)
		options = options or {}
		local flag = Build.make("Model", { Name = "Banner" }, parent)
		local height = options.height or 11
		local wood = Color3.fromRGB(110, 76, 58)
		Build.cylinder(flag, "Pole", height, 0.25, ground, wood, M.Wood)
		local clothHeight = height - 4.5
		Build.part(flag, "Cloth", Vector3.new(1.8, clothHeight, 0.08), ground + Vector3.new(1, height - 0.6 - clothHeight / 2, 0), color, M.SmoothPlastic, { CanCollide = false })
		if options.trim then
			Build.part(flag, "TrimTop", Vector3.new(1.8, 0.45, 0.1), ground + Vector3.new(1, height - 0.82, 0), options.trim, M.SmoothPlastic, { CanCollide = false })
			Build.part(flag, "TrimBottom", Vector3.new(1.8, 0.3, 0.1), ground + Vector3.new(1, height - 0.6 - clothHeight + 0.15, 0), options.trim, M.SmoothPlastic, { CanCollide = false })
		end
		Build.part(flag, "CrossBar", Vector3.new(2, 0.12, 0.12), ground + Vector3.new(1, height - 0.55, 0), wood, M.Wood, { CanCollide = false })
		return flag
	end

	-- A picture on a surface. With an image ID it shows your picture; without one
	-- it shows a grey placeholder box with its name, so you know what goes there.
	function Build.artSurface(part, face, imageId, label, style)
		-- With an image ID it shows your picture. Without one it shows a stand-in
		-- in the game's own style: a warm wood frame, cream (or dark screen) inside,
		-- and soft brown writing. style = { title = "...", sub = "...", dark = true }
		style = style or {}
		local gui = Build.make("SurfaceGui", {
			Name = "Art",
			Face = face,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 50,
			LightInfluence = 1,
		}, part)
		imageId = imageId and tostring(imageId):match("%d+") or nil -- "rbxassetid://123" or "123"
		if imageId and imageId ~= "" then
			Build.make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. imageId, ScaleType = Enum.ScaleType.Crop }, gui)
		else
			local frame = Build.make("Frame", { Name = "Placeholder_" .. label, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(150, 104, 74), BorderSizePixel = 0 }, gui)
			local inner = Build.make("Frame", { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), BorderSizePixel = 0,
				BackgroundColor3 = style.dark and Color3.fromRGB(70, 52, 44) or Color3.fromRGB(248, 238, 222) }, frame)
			Build.make("UICorner", { CornerRadius = UDim.new(0, 6) }, inner)
			local ink = style.dark and Color3.fromRGB(248, 232, 214) or Color3.fromRGB(110, 74, 58)
			-- style.top = true keeps the writing in the top part (room for something underneath)
			local titleH = style.top and 0.32 or (style.sub and 0.5 or 0.7)
			local titleY = style.top and 0.06 or (style.sub and 0.12 or 0.15)
			Build.make("TextLabel", { Size = UDim2.fromScale(0.9, titleH), Position = UDim2.fromScale(0.05, titleY), BackgroundTransparency = 1,
				Text = style.title or label, TextScaled = true, FontFace = Build.SOFT, TextColor3 = ink }, inner)
			if style.sub then
				Build.make("TextLabel", { Size = UDim2.fromScale(0.8, style.top and 0.16 or 0.2), Position = UDim2.fromScale(0.1, style.top and 0.42 or 0.66), BackgroundTransparency = 1,
					Text = style.sub, TextScaled = true, FontFace = Build.SOFT, TextColor3 = Color3.fromRGB(214, 160, 168) }, inner)
			end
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
local People = (function()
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
	local Build = Build -- (already loaded above)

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

		-- spec.ground.Y is the KNOWN height of what they stand on (grass 0.00, path 0.25,
		-- stall deck 0.50, Break Room deck 0.60, dock 0.95, shrine 1.20 / 2.20, ...).
		-- No raycast: it could land on a counter or a tree.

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
			local feet = math.huge
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and p.Name:find("Foot") then
					feet = math.min(feet, p.Position.Y - p.Size.Y / 2)
				end
			end
			print(string.format("[MochiMoon] %s placed: feet bottom %.2f, surface %.2f%s", tostring(spec.name), feet, spec.ground.Y, math.abs(feet - spec.ground.Y) < 0.01 and "" or "  MISMATCH"))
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
	local People = People -- (already loaded above)
	local PathfindingService = game:GetService("PathfindingService")
	local PhysicsService = game:GetService("PhysicsService")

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

		-- Short door curtain (plain cloth, no writing)
		P(cafe, "CurtainRod", V(8.4, 0.25, 0.25), V(0, 9.9, 21.2), C.darkWood, M.Wood)
		for i = 1, 2 do
			P(cafe, "DoorCurtain", V(3.9, 2.8, 0.08), V(-2 + (i - 1) * 4, 8.5, 21.2), C.pink, M.SmoothPlastic, { CanCollide = false })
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
			local board = P(cafe, "ShelfSign", V(7.4, 1.4, 0.3), V(x, 15.2, -19.4), Color3.fromRGB(232, 210, 178), M.Wood)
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
				P(ext, "Awning", V(3.25, 0.2, 4.4), cf, color, M.SmoothPlastic)
			end
		end

		-- Café sign + glowing moon
		local board = P(ext, "CafeSign", V(16, 3.4, 0.5), V(0, 14.2, 21.3), C.cream, M.Wood)
		Build.sign(board, "Mochi Moon Café", Enum.NormalId.Back, { font = Build.SERIF, color = Color3.fromRGB(200, 90, 130) })
		local moon = Build.ball(ext, "Moon", 2.4, V(9.6, 14.6, 21.8), Color3.fromRGB(255, 240, 190), M.Neon)
		Build.light(moon, 1, 16, Color3.fromRGB(255, 230, 180))
		local open = P(ext, "OpenSign", V(3.4, 1.5, 0.2), V(-6.5, 6.5, 21.1), Color3.fromRGB(232, 210, 178), M.Wood)
		Build.sign(open, "OPEN", Enum.NormalId.Back, { color = Color3.fromRGB(255, 240, 225) })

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
		Build.sign(display, "Cold drinks", Enum.NormalId.Front, { lightInfluence = 0, font = Build.SOFT, color = Color3.fromRGB(40, 70, 120) })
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
			P(room, "Curtain", V(1.4, 6.2, 0.4), O + V(4 + dx, 7, -14.5), Color3.fromRGB(255, 180, 200), M.SmoothPlastic)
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

	---------------------------------------------------------------------
	-- Collision groups: customers pass through each other (and through
	-- players) so nobody blocks the doorway, but never through walls.
	---------------------------------------------------------------------

	CafeWorld.CUSTOMER_GROUP = "MochiCustomers"
	CafeWorld.PLAYER_GROUP = "MochiPlayers"
	do
		local ok, err = pcall(function()
			for _, group in ipairs({ CafeWorld.CUSTOMER_GROUP, CafeWorld.PLAYER_GROUP }) do
				if not PhysicsService:IsCollisionGroupRegistered(group) then
					PhysicsService:RegisterCollisionGroup(group)
				end
			end
			PhysicsService:CollisionGroupSetCollidable(CafeWorld.CUSTOMER_GROUP, CafeWorld.CUSTOMER_GROUP, false)
			PhysicsService:CollisionGroupSetCollidable(CafeWorld.CUSTOMER_GROUP, CafeWorld.PLAYER_GROUP, false)
		end)
		if ok then
			print("[MochiMoon] Collision groups ready (customers pass through each other)")
		else
			warn("[MochiMoon] Collision groups FAILED: " .. tostring(err))
		end
	end

	function CafeWorld.setGroup(model, group)
		local function set(part)
			if part:IsA("BasePart") then
				part.CollisionGroup = group
			end
		end
		for _, part in ipairs(model:GetDescendants()) do
			set(part)
		end
		model.DescendantAdded:Connect(set)
	end

	-- kind: "theo", "milo", "hooded", "ichika" or "customer"
	function CafeWorld.makeCharacter(name, kind, ground, facing, parent)
		local look = (kind == "customer") and People.customerSpec(name, ground, ground + (facing or V(0, 0, -1)))
			or People.castSpec(kind, name, ground, ground + (facing or V(0, 0, -1)))
		if kind ~= "theo" then
			look.walker = true
		end
		local person = People.spawn(parent, look)
		local character = person and person.model
		if not character then
			warn("[MochiMoon] Couldn't make " .. tostring(name) .. ", using a plain stand-in")
			character = Build.make("Model", { Name = name }, parent)
			local body = P(character, "HumanoidRootPart", V(2, 5, 1), ground + V(0, 2.5, 0), Color3.fromRGB(236, 226, 214))
			Build.ball(character, "Head", 2, ground + V(0, 6, 0), Color3.fromRGB(234, 196, 170), M.SmoothPlastic, { Anchored = true })
			character.PrimaryPart = body
			Build.make("Humanoid", {}, character)
			return character
		end
		local humanoid = person.humanoid
		humanoid.DisplayName = name
		humanoid.WalkSpeed = 11
		local head = character:FindFirstChild("Head")
		if head then
			local gui = Build.make("BillboardGui", { Name = "Bubble", Size = UDim2.fromOffset(190, 46), StudsOffset = V(0, 3.4, 0), MaxDistance = 60, Enabled = false, AlwaysOnTop = false }, head)
			local pill = Build.make("TextLabel", {
				Name = "Text",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(250, 242, 228),
				Text = "",
				TextScaled = true,
				FontFace = Build.SIGN_FONT,
				TextColor3 = Color3.fromRGB(96, 66, 52),
			}, gui)
			Build.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
			Build.make("UIStroke", { Color = Color3.fromRGB(196, 160, 128), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
			Build.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, pill)
		end
		if kind == "customer" or kind == "ichika" then
			CafeWorld.setGroup(character, CafeWorld.CUSTOMER_GROUP)
		end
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

	local function flat(a, b)
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end

	-- Walks along a real path (PathfindingService) with stuck detection:
	-- no progress for 3 seconds -> find a new path; for 8 seconds -> move them to the spot.
	function CafeWorld.walkTo(character, ground, timeout)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root then
			return
		end
		if root.Anchored then
			character:PivotTo(CFrame.new(ground + V(0, 3.2, 0)))
			return
		end
		local name = character.Name
		-- agent: a body 2 studs wide fits the 8-stud café door with room to spare
		local path = PathfindingService:CreatePath({ AgentRadius = 1.4, AgentHeight = 5.5, AgentCanJump = false, WaypointSpacing = 4 })
		local function compute()
			local ok = pcall(function()
				path:ComputeAsync(root.Position, ground)
			end)
			if ok and path.Status == Enum.PathStatus.Success then
				local list = {}
				for _, wp in ipairs(path:GetWaypoints()) do
					table.insert(list, wp.Position)
				end
				table.remove(list, 1) -- the first point is where they already stand
				if #list > 0 then
					return list
				end
			end
			return { ground } -- no path found: walk straight (stuck detection still watches)
		end
		local points = compute()
		local index = 1
		local started = os.clock()
		local best = flat(root.Position, ground)
		local lastProgress, lastRepath = os.clock(), os.clock()
		while character.Parent and root.Parent do
			if flat(root.Position, ground) < 1.6 then
				break
			end
			local target = points[index] or ground
			humanoid:MoveTo(target)
			task.wait(0.2)
			if flat(root.Position, target) < 2 then
				index += 1
			end
			local d = flat(root.Position, ground)
			if d < best - 0.4 then
				best = d
				lastProgress = os.clock()
			end
			local stuckFor = os.clock() - lastProgress
			if stuckFor > 8 or os.clock() - started > (timeout or 30) + 10 then
				print(string.format("[MochiMoon] %s was stuck for 8s at (%.0f, %.0f): moved them straight to their spot", name, root.Position.X, root.Position.Z))
				-- same floor height inside and outside, so keep their height and slide them over
				local pivot = character:GetPivot()
				character:PivotTo(CFrame.new(ground.X, pivot.Position.Y, ground.Z) * pivot.Rotation)
				break
			elseif stuckFor > 3 and os.clock() - lastRepath > 3 then
				print(string.format("[MochiMoon] %s stuck for 3s at (%.0f, %.0f): finding a new path", name, root.Position.X, root.Position.Z))
				lastRepath = os.clock()
				points = compute()
				index = 1
			end
		end
		if humanoid.Parent and root.Parent then
			humanoid:MoveTo(root.Position)
		end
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

	local Build = Build -- (already loaded above)
	local People = People -- (already loaded above)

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
	Config.ARCADE_WIN_SCORE = 25 -- catch this many mochi in 30 seconds to win
	Config.ARCADE_WIN_PETALS = 3 -- petals for a win

	---------------------------------------------------------------------
	-- ART: your own pictures. Upload an image (Creator Hub > Development Items >
	-- Decals, or the Asset Manager in Studio), copy its ID number, paste it here.
	-- While a slot is "" you see a grey box with the name on it.
	-- (Size = what to draw your picture at.)
	---------------------------------------------------------------------
	Config.ART = {
		-- Your uploaded pictures. Write them as "rbxassetid://NUMBER" (a bare number works too).
		-- Title screen and the "By myself / With friends" choice screen
		logo = "rbxassetid://114357067971807", -- title logo                1200 x 600
		startButton = "rbxassetid://94240330374565", -- pink pill button    600 x 200 (empty: the word "Start" is real text on top)
		signBoard = "rbxassetid://127954087507588", -- empty wood sign      420 x 270 (the words are real text on top)
		mouseIcon = "rbxassetid://106541236673204", -- pink moon cursor     128 x 128 (drawn small, like a normal cursor)

		-- Lobby
		miloPoster = "", -- "Milo poster photo"          400 x 500 (photo on the MISSING poster)
		hutScroll = "", -- "Waiting room scroll"         300 x 900 (hanging scroll in each waiting room)
		arcadeMarquee = "", -- "Arcade sign"              1024 x 256 (top of the arcade machines)
		arcadeScreen = "", -- "Arcade attract screen"    512 x 384 (arcade machine screen)
		mochiPiece = "", -- "Mochi Catch: mochi"          128 x 128, transparent background
		basketPiece = "", -- "Mochi Catch: basket"       256 x 128, transparent background
		arcadeBackdrop = "", -- "Mochi Catch: background" 1024 x 768

		-- Lobby story props
		readPhoto = "", -- "Photo" you pick up and look at (escape room polaroid)  600 x 600

		-- Screens
		dialogueBox = "rbxassetid://101717728193258", -- cream dialogue box  600 x 200, empty. Stretches like a
		--                    9-slice: the outer 48 px on every side stay sharp, the middle stretches.
		nameTab = "rbxassetid://85951168877502", -- pink name tab           240 x 72, empty (the name is real text on top)
		endingCard = "", -- "Ending picture"  1600 x 900 (16:9), the big picture on the ending card
	}

	---------------------------------------------------------------------
	-- NPC faces and outfits now live in ONE place: the FACES and OUTFITS lists at
	-- the top of src/server/People.lua (one entry per person, empty ID slots).
	---------------------------------------------------------------------

	---------------------------------------------------------------------
	-- FONTS: the font for world signs, stall names, billboards, banners and
	-- floating name tags (NOT buttons or dialogue boxes). Change it in one line.
	-- Use the name of any built-in Roblox font, e.g. "PatrickHand", "Kalam",
	-- "Merriweather", "Fondamento". The Studio-only font test sign in the
	-- lobby shows a few side by side.
	---------------------------------------------------------------------
	Config.FONTS = {
		signs = "PatrickHand",
	}

	return Config
end)()

-- the one font for world signs (Config.FONTS.signs)
do
	local ok, font = pcall(function()
		return Font.fromEnum(Enum.Font[Config.FONTS.signs])
	end)
	if ok and font then
		Build.SIGN_FONT = font
		print("[MochiMoon] Sign font: " .. Config.FONTS.signs)
	else
		warn("[MochiMoon] Sign font '" .. tostring(Config.FONTS and Config.FONTS.signs) .. "' is not a Roblox font, using PatrickHand")
	end
end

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

-- The Remotes come FIRST, so every screen can find the server even if a part
-- of the lobby fails to build.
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
print("[MochiMoon] Remotes ready")

local LobbyWorld
do
	local ok, result = pcall(Lobby.build, StoryData, Config)
	if ok and result then
		LobbyWorld = result
		print("[MochiMoon] Lobby built!")
	else
		warn("[MochiMoon] FAILED: the lobby did not finish building: " .. tostring(result))
		LobbyWorld = { snacks = {}, petals = {}, huts = {}, arcade = {}, people = {}, spawn = CFrame.new(0, 5, 115) }
	end
end
do
	local ok, err = pcall(Lobby.animateKoi, LobbyWorld)
	if not ok then
		warn("[MochiMoon] FAILED: koi animation: " .. tostring(err))
	end
end

-- Connects a lobby prompt. If that part of the lobby is missing, it says so
-- and carries on (instead of stopping the whole server).
local function onPrompt(prompt, name, handler)
	if prompt == false then
		return -- nothing to connect, on purpose
	end
	if not prompt then
		warn("[MochiMoon] FAILED: no '" .. name .. "' prompt in the lobby, so it won't do anything")
		return
	end
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(handler, player)
		if not ok then
			warn("[MochiMoon] FAILED: " .. name .. " (pressed by " .. player.Name .. "): " .. tostring(err))
		end
	end)
end


-- Your pictures (Config.ART) are shared with every player's screen from here
do
	local art = Instance.new("Folder")
	art.Name = "MochiArt"
	for key, id in pairs(Config.ART) do
		-- "rbxassetid://123" and "123" both work: only the number is shared
		local number = tostring(id or ""):match("%d+") or ""
		art:SetAttribute(key, number)
	end
	art.Parent = ReplicatedStorage
	-- the handwritten sign font (Config.FONTS.signs), for the two choice signs on the screen
	ReplicatedStorage:SetAttribute("MochiSignFont", Config.FONTS and Config.FONTS.signs or "PatrickHand")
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

local SAVED_FIELDS = { "solo", "endings", "petals", "items", "playtime", "longestRun", "spent", "revives", "daily", "claimed", "chapters", "settings", "arcadeBest", "fortuneDay" }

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
		fortuneDay = 0,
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
	tool:SetAttribute("LobbySnack", true)
	SNACK_LOOKS[item](tool)
	-- each click is one bite (or sip): the screen plays the animation and shows "nom"
	local BITES = 3
	local bites = BITES
	local busyUntil = 0
	local drink = item == "Ramune"
	tool.Activated:Connect(function()
		if os.clock() < busyUntil or bites <= 0 then
			return
		end
		busyUntil = os.clock() + 1.8
		bites -= 1
		EffectRemote:FireClient(player, "eat", { item = item, drink = drink, left = bites, total = BITES })
		if bites <= 0 then
			print("[MochiMoon] " .. player.Name .. " finished their " .. item)
			task.delay(1.8, function()
				tool:Destroy() -- gone from the hotbar once it is finished
				whisper(player, drink and "Empty bottle. The marble rattles." or "That was delicious.")
			end)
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
onPrompt(LobbyWorld.shopPrompt, "shopPrompt", function(player)
	if profiles[player] then
		EffectRemote:FireClient(player, "shop", shopState(player))
	end
end)

onPrompt(LobbyWorld.premiumPrompt, "premiumPrompt", function(player)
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

for _, snack in ipairs(LobbyWorld.snacks or {}) do
	snack.prompt.Triggered:Connect(function(player)
		giveSnack(player, snack.item)
	end)
end

-- One free fortune a day from the slip rack at Madame Lune's tent.
-- Your hands pick the slip up, unfold it and bring it up to read.
onPrompt(LobbyWorld.fortunePrompt, "fortunePrompt", function(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local day = math.floor(os.time() / 86400)
	print("[MochiMoon] Fortune rack: " .. player.Name .. (profile.fortuneDay == day and " already took today's fortune" or " takes a fortune"))
	if profile.fortuneDay == day then
		lobbyTalk(player, {
			{ speaker = "Madame Lune", text = "One fortune a day, dear. The cards need their sleep. Come back tomorrow." },
		})
		return
	end
	profile.fortuneDay = day
	local list = StoryData.Fortunes
	-- the three strange ones only come up now and then
	local pick = list[math.random(#list)]
	if pick.odd and math.random() < 0.5 then
		pick = list[math.random(#list)]
	end
	print("[MochiMoon] Fortune for " .. player.Name .. ": " .. pick.text .. (pick.odd and " (one of the strange ones)" or ""))
	lobbyTalk(player, {
		{ speaker = "Madame Lune", text = "Pick a slip, any slip. No peeking first." },
		{ text = "You take a folded slip from the rack and open it.", read = { kind = "fortune", title = pick.title, body = pick.text } },
		{ speaker = "Madame Lune", text = pick.odd and "...Hm. Keep that one somewhere safe." or "Lovely. Keep it in your pocket." },
	})
	saveProfile(player)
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
onPrompt(LobbyWorld.bellPrompt, "bellPrompt", function(player)
	if not bellBusy then
		task.spawn(swingBell)
		whisper(player, "The bell rings softly. You make a wish.")
	end
end)

-- Feeding the koi: your hands toss a pinch of food, then the koi come up for it
local koiCooldown = {}
onPrompt(LobbyWorld.koiPrompt, "koiPrompt", function(player)
	if koiCooldown[player] and os.clock() - koiCooldown[player] < 8 then
		whisper(player, "The koi are still chewing. Give them a moment.")
		return
	end
	koiCooldown[player] = os.clock()
	EffectRemote:FireClient(player, "koiFeed")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	-- the food lands a few studs in front of you, on the water
	local spot = LobbyWorld.dockSpot
	if root then
		local ahead = root.Position + root.CFrame.LookVector * 6
		spot = Vector3.new(ahead.X, LobbyWorld.waterLevel, ahead.Z)
		if (spot - LobbyWorld.pondCenter).Magnitude > 16 then
			spot = Vector3.new(LobbyWorld.dockSpot.X, LobbyWorld.waterLevel, LobbyWorld.dockSpot.Z)
		end
	end
	task.delay(1.4, function()
		Lobby.feedKoi(LobbyWorld, spot)
	end)
end)

onPrompt(LobbyWorld.noticePrompt, "noticePrompt", function(player)
	local lines = {}
	for _, notice in ipairs(StoryData.Notices) do
		local body = string.gsub(notice.body, "\n", " ")
		table.insert(lines, { speaker = "Note", text = notice.title .. ": " .. body, read = { kind = (notice.title == "MISSING" or notice.title == "LOST CAT") and "flyer" or "note", title = notice.title, body = body } })
	end
	table.insert(lines, { speaker = "You", text = "(The missing poster is new. The tape is still shiny.)" })
	lobbyTalk(player, lines)
end)

-- Collecting petals: each one comes back for you after a minute
local petalTimes = {} -- player -> { [petal] = time collected }
for _, petal in ipairs(LobbyWorld.petals or {}) do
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
	local orders = {}
	for _, entry in ipairs(session.queue or {}) do
		if not entry.served then
			local info = StoryData.Menu[entry.order]
			table.insert(orders, { label = info and info.label or entry.order, name = entry.name })
		end
	end
	for _, player in ipairs(session.players) do
		local holding = session.holding[player] and StoryData.Menu[session.holding[player]]
		HUDRemote:FireClient(player, {
			coins = d.coins,
			day = d.day,
			orders = orders,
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
			-- stand up first, or the seat drags you back
			local weld = humanoid.SeatPart:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
			humanoid.Sit = false
			task.wait()
		end
		character:PivotTo(cframe)
	end
end

-- Lobby snacks stay in the lobby: they are put away when you go to the café
-- and handed back when you come home.
local stashedSnacks = {} -- player -> { tools }
local function stashSnacks(player)
	local list = stashedSnacks[player] or {}
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:UnequipTools()
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, holder in ipairs({ backpack, character }) do
		if holder then
			for _, tool in ipairs(holder:GetChildren()) do
				if tool:IsA("Tool") and tool:GetAttribute("LobbySnack") then
					tool.Parent = nil
					table.insert(list, tool)
				end
			end
		end
	end
	stashedSnacks[player] = list
	if #list > 0 then
		print("[MochiMoon] Put away " .. #list .. " lobby snack(s) for " .. player.Name)
	end
end
local function unstashSnacks(player)
	local list = stashedSnacks[player]
	stashedSnacks[player] = nil
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not list or not backpack then
		return
	end
	for _, tool in ipairs(list) do
		tool.Parent = backpack
	end
	if #list > 0 then
		print("[MochiMoon] Gave back " .. #list .. " lobby snack(s) to " .. player.Name)
	end
end
Players.PlayerRemoving:Connect(function(player)
	stashedSnacks[player] = nil
end)

local function teleportAll(session, cframe)
	local count = #session.players
	print("[MochiMoon] Teleporting " .. count .. " player(s) to café world #" .. tostring(session.slot))
	for i, player in ipairs(session.players) do
		local sideways = (i - (count + 1) / 2) * 3.5
		stashSnacks(player)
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
	local out = { speaker = line.speaker, text = line.text, effect = line.effect, read = line.read }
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
		if not inSession(session, player) or busy[player] then
			return
		end
		local holding = session.holding[player]
		local waiting = {}
		for _, entry in ipairs(session.queue or {}) do
			if not entry.served then
				table.insert(waiting, entry)
			end
		end
		if #waiting == 0 then
			return
		end
		local match
		for _, entry in ipairs(waiting) do
			if entry.order == holding then
				match = entry
				break
			end
		end
		if match then
			if not useHands(player, "serve", StoryData.Menu[match.order]) or match.served or session.holding[player] ~= holding then
				return
			end
			print("[MochiMoon] " .. player.Name .. " served " .. match.order .. " to " .. match.name)
			session.holding[player] = nil
			match.servedBy = player
			match.served = true
			sendHUD(session)
		elseif holding then
			whisper(player, "Nobody ordered that. Check your tickets.")
		else
			whisper(player, "Make an order first at a station behind the counter!")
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

-- Three spots at the counter, then a short line behind them (in the aisle,
-- well inside the café so nobody ever waits in the doorway).
local SPOT_OFFSETS = {
	Vector3.new(0, 0, 0), Vector3.new(-5.5, 0, 0), Vector3.new(5.5, 0, 0), -- at the counter
	Vector3.new(-1.5, 0, 5), Vector3.new(-1.5, 0, 9), -- the line
}
local COUNTER_COUNT = 3

local function spotTaken(session, index)
	for _, entry in ipairs(session.queue) do
		if entry.spot == index then
			return true
		end
	end
	return false
end

local function freeSpot(session)
	for index = 1, #SPOT_OFFSETS do
		if not spotTaken(session, index) then
			return index
		end
	end
	return nil
end

-- when a counter spot opens, the first person in line steps up (and the line moves forward)
local function moveLineUp(session)
	for index = 1, #SPOT_OFFSETS do
		if not spotTaken(session, index) then
			local nextUp
			for _, entry in ipairs(session.queue) do
				if entry.spot > index and not entry.served and (not nextUp or entry.spot < nextUp.spot) then
					nextUp = entry
				end
			end
			if nextUp then
				print("[MochiMoon] " .. nextUp.name .. " moves up the line to spot " .. index)
				nextUp.spot = index
			end
		end
	end
end

local function runCustomer(session, entry)
	local world = session.world
	local info = StoryData.Menu[entry.order]
	local npc = CafeWorld.makeCharacter(entry.name, "customer", world.customerDoor, Vector3.new(0, 0, -1), world.npcFolder)
	entry.npc = npc
	CafeWorld.setBubble(npc, info.label)
	local standingAt = nil
	while alive(session) and not entry.served do
		if standingAt ~= entry.spot then
			standingAt = entry.spot
			CafeWorld.walkTo(npc, world.customerSpot + SPOT_OFFSETS[standingAt], 30)
			CafeWorld.face(npc, Vector3.new(0, 0, -1))
		end
		task.wait(0.2)
	end
	if not alive(session) then
		return
	end

	local tip = math.random(1, 4)
	if session.data.upgrades.decor then
		tip = math.ceil(tip * 1.5)
	end
	local earned = info.price + tip
	session.data.coins += earned
	local server = entry.servedBy
	effectAll(session, "popup", "+" .. earned .. " coins" .. ((#session.players > 1 and server) and ("  ·  served by " .. server.DisplayName) or ""))

	CafeWorld.setBubble(npc, "thank you!")
	task.wait(0.8)
	local index = table.find(session.queue, entry)
	if index then
		table.remove(session.queue, index)
	end
	moveLineUp(session)
	sendHUD(session)
	CafeWorld.setBubble(npc, nil)
	CafeWorld.walkTo(npc, world.customerDoor, 30)
	npc:Destroy()
end

local function addCustomer(session)
	local items = availableItems(session)
	local entry = {
		order = items[math.random(#items)],
		name = CUSTOMER_NAMES[math.random(#CUSTOMER_NAMES)],
		spot = freeSpot(session),
		served = false,
	}
	table.insert(session.queue, entry)
	print("[MochiMoon] Customer " .. entry.name .. " ordered " .. entry.order)
	sendHUD(session)
	task.spawn(function()
		local ok, err = pcall(runCustomer, session, entry)
		if not ok then
			warn("[MochiMoon] Customer FAILED: " .. tostring(err))
			local index = table.find(session.queue, entry)
			if index then
				table.remove(session.queue, index)
			end
		end
	end)
	return entry
end

local function runSpecialCustomer(session, special)
	local world = session.world
	local npc = CafeWorld.makeCharacter("???", "hooded", world.customerDoor, Vector3.new(0, 0, -1), world.npcFolder)
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 7 -- walks in slowly...
	end
	CafeWorld.walkTo(npc, world.customerSpot, 30)
	CafeWorld.face(npc, Vector3.new(0, 0, -1))
	CafeWorld.setBubble(npc, "...")
	runDialogue(session, special.lines)
	CafeWorld.setBubble(npc, "")
	if humanoid then
		humanoid.WalkSpeed = 13
	end
	CafeWorld.walkTo(npc, world.customerDoor, 30)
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
	session.queue = {}
	setObjective(session, nil) -- the order tickets on the side say what to do
	for i = 1, customers do
		if not alive(session) then
			return
		end
		if dayInfo.special and dayInfo.special.at == i then
			-- the strange visitor comes in when the café is quiet
			while alive(session) and #session.queue > 0 do
				task.wait(0.3)
			end
			if not alive(session) then
				return
			end
			runSpecialCustomer(session, dayInfo.special)
		end
		while alive(session) and not freeSpot(session) do
			task.wait(0.3)
		end
		if not alive(session) then
			return
		end
		addCustomer(session)
		-- the next one wanders in a little later (sooner if the counter is empty)
		local gap = math.random(9, 15)
		local waited = 0
		while alive(session) and waited < gap and #session.queue > 0 do
			waited += task.wait(0.3)
		end
		task.wait(1)
	end
	while alive(session) and #session.queue > 0 do
		task.wait(0.3)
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

	-- the full-screen ending card; wait until everyone presses Continue (or 40s)
	dialogueCounter += 1
	local id = dialogueCounter
	local responses = {}
	pendingDialogues[id] = responses
	local card = {
		id = id,
		kind = ending.kind,
		title = ending.title,
		number = table.find(StoryData.EndingOrder, endingId) or 1,
		total = #StoryData.EndingOrder,
		line = ending.line or "",
	}
	print("[MochiMoon] Showing ending card: " .. ending.title .. " (" .. card.number .. " of " .. card.total .. ")")
	effectAll(session, "ending", card)
	local waited = 0
	while waited < 40 do
		local everyone = true
		for _, player in ipairs(session.players) do
			if player.Parent and responses[player] == nil then
				everyone = false
			end
		end
		if everyone then
			break
		end
		waited += task.wait(0.3)
	end
	pendingDialogues[id] = nil
	for _, player in ipairs(session.players) do
		if player.Parent then
			EffectRemote:FireClient(player, "rewardsDot", true)
		end
	end
end

local function runEscape(session)
	local d = session.data
	local world = session.world
	session.escape = {}
	session.queue = {}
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
	unstashSnacks(player)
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

for _, hut in ipairs(LobbyWorld.huts or {}) do
	hut.members = {}
end
local hutOf = {} -- player -> hut they're waiting in

task.spawn(function()
	while true do
		local dt = task.wait(0.5)
		local seen = {}
		for _, hut in ipairs(LobbyWorld.huts or {}) do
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
					print("[MochiMoon] " .. player.Name .. " joined waiting room: Table for " .. hut.capacity .. " (" .. #inside .. " inside, countdown " .. COUNTDOWN .. "s)")
				end
			end
			for player in pairs(hut.members) do
				if not members[player] then
					print("[MochiMoon] " .. player.Name .. " left waiting room: Table for " .. hut.capacity)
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
				print("[MochiMoon] Countdown finished at Table for " .. hut.capacity .. ": starting the café for " .. #inside .. " player(s)")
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
	-- (some people, like Madame Lune, have no Talk prompt of their own)
	onPrompt(person.prompt or false, "talk to " .. id, function(player)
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
onPrompt(LobbyWorld.donatePrompt, "donatePrompt", function(player)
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
		EffectRemote:FireClient(player, "arcade", { best = profiles[player] and profiles[player].arcadeBest or 0, winScore = Config.ARCADE_WIN_SCORE })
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
		for _, cabinet in ipairs(LobbyWorld.arcade or {}) do
			cabinet.best.Text = "best: " .. arcadeRecord.name .. "  " .. score
		end
	end
	-- a win (catching enough mochi) gives 3 petals, to spend at Sakura Goods
	if score >= Config.ARCADE_WIN_SCORE then
		print("[MochiMoon] " .. player.Name .. " won Mochi Catch with " .. score .. ": +" .. Config.ARCADE_WIN_PETALS .. " petals")
		addPetals(player, Config.ARCADE_WIN_PETALS, "Mochi Catch win")
	else
		print("[MochiMoon] " .. player.Name .. " scored " .. score .. " at Mochi Catch (not a win)")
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
		CafeWorld.setGroup(character, CafeWorld.PLAYER_GROUP) -- customers walk through players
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
	koiCooldown[player] = nil
	arcadeTimes[player] = nil
	talkIndex[player] = nil
end)

game:BindToClose(function()
	for player in pairs(profiles) do
		saveProfile(player)
	end
end)

print("[MochiMoon] Server ready!")
print("[MochiMoon] GameServer ready")
