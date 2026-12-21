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
