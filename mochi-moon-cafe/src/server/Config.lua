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

	-- Screens
	dialogueBox = "", -- "Dialogue box"   600 x 200 PNG. It stretches like a 9-slice: keep the
	--                    outer 48 px on every side for the corners and edges, and keep the
	--                    middle plain (that part stretches). Leave room for text inside.
	endingCard = "", -- "Ending picture"  1600 x 900 (16:9), the big picture on the ending card
}

---------------------------------------------------------------------
-- NPC LOOKS: catalog IDs for each lobby person, so you can swap in your own picks.
-- Find an item on the Roblox Marketplace, copy the number from its web address
-- (roblox.com/catalog/12345678/...) and paste it in. 0 = use the built look.
-- Each slot you fill replaces just that part of the built look:
--   shirt / pants  : classic clothing IDs (no Japanese text on clothes, please)
--   hair           : one hair accessory ID
--   face           : a face ID
--   accessories    : a list of accessory IDs, e.g. { 1234, 5678 }
---------------------------------------------------------------------
Config.NPC_LOOKS = {
	fumiko = { shirt = 0, pants = 0, hair = 0, face = 0, accessories = {} }, -- Sakura Goods shopkeeper
	pip = { shirt = 0, pants = 0, hair = 0, face = 0, accessories = {} }, -- lantern fund kid
	sato = { shirt = 0, pants = 0, hair = 0, face = 0, accessories = {} }, -- shrine keeper
	ume = { shirt = 0, pants = 0, hair = 0, face = 0, accessories = {} }, -- grandma at the shrine
	hina = { shirt = 0, pants = 0, hair = 0, face = 0, accessories = {} }, -- koi dock
	daichi = { shirt = 0, pants = 0, hair = 0, face = 0, accessories = {} }, -- Break Room
	kenji = { shirt = 0, pants = 0, hair = 0, face = 0, accessories = {} }, -- delivery walker
}

return Config
