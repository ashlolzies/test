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
