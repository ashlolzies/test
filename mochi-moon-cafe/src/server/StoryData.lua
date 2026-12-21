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
