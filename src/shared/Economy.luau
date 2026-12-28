--[[
	Economy — the catalog for coins, shared by the server (EconomyService) and the lobby UI.

	Coins are earned at the end of every night (EconomyService.nightRewards), from the daily
	reward streak and from daily quests, and can be bought with Robux (Packs). They buy:
	  • Items: one-use gear you carry into your next night (Store tab "Items").
	  • Crates: a random cosmetic (flashlight colours, lobby trails). A duplicate pays back some
	    coins instead. Titles aren't in crates: each one is earned by doing something in the game
	    (Economy.Special, EconomyService.achieve).
	Nothing coins buy is needed to finish the game: they're shortcuts and looks.
]]

local Economy = {}

Economy.StartCoins = 100 -- a welcome present: enough for a first item straight away

-- one-use gear for the next night (given at the start of the night, then gone)
Economy.Items = {
	{ Id = "Flashlight", Name = "Pocket flashlight", Price = 60, Glyph = "🔦", Desc = "Start your next night with a flashlight." },
	{ Id = "PepperSpray", Name = "Pepper spray", Price = 90, Glyph = "🧴", Desc = "One can. Spray him and he staggers back, blind." },
	{ Id = "Multitool", Name = "Multitool", Price = 70, Glyph = "🔧", Desc = "Cut friends free in half the time." },
	{ Id = "Walkie", Name = "Walkie-talkie", Price = 40, Glyph = "📻", Desc = "Talk to your friends from anywhere in the house." },
	{ Id = "Energy", Name = "Energy drink", Price = 50, Glyph = "🥤", Desc = "Sprint for much longer, all night." },
	{ Id = "Lucky", Name = "Lucky charm", Price = 80, Glyph = "🍀", Desc = "Earn 50% more coins from your next night." },
}

Economy.Rarity = {
	Common = { Order = 1, Color = Color3.fromRGB(200, 200, 200), Refund = 20 },
	Rare = { Order = 2, Color = Color3.fromRGB(90, 160, 255), Refund = 50 },
	Epic = { Order = 3, Color = Color3.fromRGB(190, 100, 255), Refund = 120 },
	Legendary = { Order = 4, Color = Color3.fromRGB(255, 196, 60), Refund = 300 },
}

--[[
	Cosmetics (what crates hold). Kind "Beam": a flashlight colour (everyone sees it, in the house
	too). "Trail": a glowing trail behind you in the lobby. Rainbow beams/trails cycle through the
	colours. (Titles, a line over your name in the lobby and in the chat, are earned: Special.)
]]
Economy.Cosmetics = {
	-- flashlight colours
	{ Id = "Beam_Candle", Kind = "Beam", Name = "Candlelight", Rarity = "Common", Color = Color3.fromRGB(255, 196, 120) },
	{ Id = "Beam_Ice", Kind = "Beam", Name = "Ice", Rarity = "Common", Color = Color3.fromRGB(190, 236, 255) },
	{ Id = "Beam_Sakura", Kind = "Beam", Name = "Sakura", Rarity = "Rare", Color = Color3.fromRGB(255, 170, 210) },
	{ Id = "Beam_Toxic", Kind = "Beam", Name = "Toxic", Rarity = "Rare", Color = Color3.fromRGB(160, 255, 70) },
	{ Id = "Beam_Violet", Kind = "Beam", Name = "Violet", Rarity = "Epic", Color = Color3.fromRGB(170, 110, 255) },
	{ Id = "Beam_Sunset", Kind = "Beam", Name = "Sunset", Rarity = "Epic", Color = Color3.fromRGB(255, 110, 90) },
	{ Id = "Beam_Rainbow", Kind = "Beam", Name = "Rainbow", Rarity = "Legendary", Color = Color3.fromRGB(255, 80, 200), Rainbow = true },
	-- lobby trails
	{ Id = "Trail_Dust", Kind = "Trail", Name = "Dust", Rarity = "Common", Color = Color3.fromRGB(210, 200, 180) },
	{ Id = "Trail_Moon", Kind = "Trail", Name = "Moonbeam", Rarity = "Rare", Color = Color3.fromRGB(140, 180, 255) },
	{ Id = "Trail_Ember", Kind = "Trail", Name = "Embers", Rarity = "Rare", Color = Color3.fromRGB(255, 120, 40) },
	{ Id = "Trail_Blood", Kind = "Trail", Name = "Blood Moon", Rarity = "Epic", Color = Color3.fromRGB(220, 30, 40) },
	{ Id = "Trail_Rainbow", Kind = "Trail", Name = "Rainbow", Rarity = "Legendary", Color = Color3.fromRGB(255, 80, 200), Rainbow = true },
}

--[[
	Titles: never in crates, each one earned in the game (How = what the Locker says while it's
	locked). EconomyService.achieve grants them; the ids are the ones crates used to give, so
	anyone who already has one keeps it.
]]
Economy.Special = {
	-- things you do in a night
	{ Id = "Title_Attic", Kind = "Title", Name = "Attic Explorer", Rarity = "Rare", Color = Color3.fromRGB(200, 120, 255), How = "Climb into the attic" },
	{ Id = "Title_Pizza", Kind = "Title", Name = "Pizza Lover", Rarity = "Common", Color = Color3.fromRGB(255, 170, 90), How = "Answer the door to the pizza man" },
	{ Id = "Title_Scaredy", Kind = "Title", Name = "Scaredy Cat", Rarity = "Common", Color = Color3.fromRGB(230, 230, 230), How = "Hide from him 5 times in one night" },
	{ Id = "Title_Survivor", Kind = "Title", Name = "Survivor", Rarity = "Rare", Color = Color3.fromRGB(120, 230, 150), How = "Survive a night" },
	{ Id = "Title_Phrogger", Kind = "Title", Name = "Phrogger", Rarity = "Epic", Color = Color3.fromRGB(110, 255, 120), How = "Find his nest in the attic" },
	{ Id = "Title_Quiet", Kind = "Title", Name = "The Quiet One", Rarity = "Epic", Color = Color3.fromRGB(150, 230, 210), How = "Survive a night without him ever seeing you" },
	{ Id = "Title_NightOwl", Kind = "Title", Name = "Night Owl", Rarity = "Rare", Color = Color3.fromRGB(180, 190, 255), How = "Play 3 nights in a row (night streak)" },
	{ Id = "Title_Legend", Kind = "Title", Name = "Legend of Alder Lane", Rarity = "Legendary", Color = Color3.fromRGB(255, 205, 80), How = "Survive a Hard night without being caught" },
	{ Id = "Title_Nightmare", Kind = "Title", Name = "Nightmare Survivor", Rarity = "Legendary", Color = Color3.fromRGB(200, 20, 30), How = "Survive a NIGHTMARE night" },
	-- the secret ending's own reward
	{ Id = "Title_Family", Kind = "Title", Name = "Not Your Family", Rarity = "Legendary", Color = Color3.fromRGB(255, 70, 70), How = "The secret ending" },
	-- Halloween 2026 (Economy.Halloween): candy found in the house unlocks these, only during the event
	{ Id = "Beam_Pumpkin", Kind = "Beam", Name = "Pumpkin", Rarity = "Rare", Color = Color3.fromRGB(255, 132, 24), Event = "Halloween", Candy = 5, How = "Halloween: find 5 candy" },
	{ Id = "Trail_CandyCorn", Kind = "Trail", Name = "Candy Corn", Rarity = "Epic", Color = Color3.fromRGB(255, 176, 40), Event = "Halloween", Candy = 15, How = "Halloween: find 15 candy" },
	{ Id = "Title_TrickOrTreat", Kind = "Title", Name = "Trick or Treat", Rarity = "Legendary", Color = Color3.fromRGB(255, 140, 30), Event = "Halloween", Candy = 30, How = "Halloween: find 30 candy" },
	-- the winter event (Economy.Winter): presents found in the house, or opened under the lobby's tree, unlock these
	{ Id = "Beam_Aurora", Kind = "Beam", Name = "Northern Lights", Rarity = "Rare", Color = Color3.fromRGB(110, 255, 200), Event = "Winter", Gifts = 3, How = "Winter: find 3 presents" },
	{ Id = "Trail_Snow", Kind = "Trail", Name = "First Snow", Rarity = "Epic", Color = Color3.fromRGB(236, 244, 255), Event = "Winter", Gifts = 10, How = "Winter: find 10 presents" },
	{ Id = "Title_Naughty", Kind = "Title", Name = "Naughty List", Rarity = "Legendary", Color = Color3.fromRGB(235, 50, 60), Event = "Winter", Gifts = 20, How = "Winter: find 20 presents" },
	{ Id = "Title_NewYear", Kind = "Title", Name = "Survived 2026", Rarity = "Legendary", Color = Color3.fromRGB(255, 206, 110), Event = "NewYear", How = "Survive a night at New Year (until 3 Jan)" },
	{ Id = "Title_SnowedIn", Kind = "Title", Name = "Snowed In", Rarity = "Epic", Color = Color3.fromRGB(170, 215, 255), How = "Code SNOW (winter 2026)" },
	-- a code (Economy.Codes): RELEASE, for the all-ages release (2 Nov 2026)
	{ Id = "Title_DayOne", Kind = "Title", Name = "Day One", Rarity = "Epic", Color = Color3.fromRGB(255, 120, 110), How = "Code RELEASE (lobby: CODES)" },
	-- earned by levelling up (Economy.Levels)
	{ Id = "Title_Lv5", Kind = "Title", Name = "Insomniac", Rarity = "Rare", Color = Color3.fromRGB(150, 190, 255), Level = 5 },
	{ Id = "Title_Lv10", Kind = "Title", Name = "Still Breathing", Rarity = "Epic", Color = Color3.fromRGB(120, 230, 150), Level = 10 },
	{ Id = "Title_Lv20", Kind = "Title", Name = "Attic Veteran", Rarity = "Epic", Color = Color3.fromRGB(255, 190, 90), Level = 20 },
	{ Id = "Title_Lv30", Kind = "Title", Name = "He Can't Catch Me", Rarity = "Legendary", Color = Color3.fromRGB(255, 120, 220), Level = 30 },
}

local function specialById(id: string): any
	for _, e in Economy.Special do
		if e.Id == id then
			return e
		end
	end
	return nil
end

--[[
	Halloween 2026 (HalloweenService): until 2 Nov, five wrapped candies are hidden around the house
	every night (Layout.CandySpots) and surviving the night adds two more. Your candy (saved) unlocks
	the Halloween cosmetics above at 5, 15 and 30; after the event they can't be earned any more.
]]
Economy.Halloween = {
	Until = 1793620800, -- 2 Nov 2026, 12:00 UTC
	PerNight = 5,
	Survive = 2,
	Steps = { "Beam_Pumpkin", "Trail_CandyCorn", "Title_TrickOrTreat" },
}
function Economy.halloweenLive(now: number?): boolean
	return (now or os.time()) < Economy.Halloween.Until
end
-- the next Halloween reward for `candy`, or nil once all are unlocked
function Economy.nextCandyReward(candy: number): any
	for _, id in Economy.Halloween.Steps do
		local c = specialById(id)
		if c and candy < c.Candy then
			return c
		end
	end
	return nil
end

--[[
	The winter event (v172, WinterService): snow, a lit tree, five presents hidden in the house every night
	(Layout.CandySpots), two more for surviving, and one a day under the lobby's tree. Presents (saved) unlock the
	winter cosmetics above at 3, 10 and 20. (Halloween's 5 / 15 / 30 were too many: of 239 who took candy, 25 reached 5.)
]]
Economy.Winter = {
	Until = 1799150400, -- 5 Jan 2027, 12:00 UTC
	PerNight = 5,
	Survive = 2,
	Coins = 5, -- in each present found in the house
	Steps = { "Beam_Aurora", "Trail_Snow", "Title_Naughty" },
	Box = { Coins = 40, Gifts = 2 }, -- (v176) the big present that turns up in the dark: for everyone in the room when it's opened
	Daily = { Coins = 75, Gifts = 1 }, -- the present under the lobby's tree, once a day (UTC, like the daily reward)
	-- (days that give more: days since 1970, UTC)
	Special = {
		[20811] = { Coins = 200, Gifts = 2, Name = "Christmas Eve" }, -- 24 Dec 2026
		[20812] = { Coins = 300, Gifts = 3, Name = "Christmas" },
		[20813] = { Coins = 300, Gifts = 3, Name = "Christmas" }, -- (the evening of the 25th in America)
		[20819] = { Coins = 200, Gifts = 2, Name = "New Year" }, -- 1 Jan 2027
	},
}
-- New Year's Eve (v183): the evening runs up to midnight, and the blackout comes on the countdown's last second
Economy.NewYear = {
	From = 1798502400, -- 29 Dec 2026, 00:00 UTC
	Until = 1799020800, -- 4 Jan 2027, 00:00 UTC
}
function Economy.newYearLive(now: number?): boolean
	local t = now or os.time()
	return t >= Economy.NewYear.From and t < Economy.NewYear.Until
end
function Economy.winterLive(now: number?): boolean
	return (now or os.time()) < Economy.Winter.Until
end
function Economy.nextGiftReward(gifts: number): any
	for _, id in Economy.Winter.Steps do
		local c = specialById(id)
		if c and gifts < c.Gifts then
			return c
		end
	end
	return nil
end
-- what's in the present under the lobby's tree on `day`
function Economy.presentOf(day: number): any
	return Economy.Winter.Special[day] or Economy.Winter.Daily
end

--[[
	Levels: XP is every coin you've ever earned by playing (nights, quests, daily rewards; not
	bought coins). Level L takes 50 × L × (L − 1) XP in all: 2 at 100, 3 at 300, 5 at 1,000,
	10 at 4,500. Every level up pays coins; some levels give a crate or a title too.
]]
Economy.LevelCoins = 20 -- per level, times the level (level 6: 120 coins)
Economy.LevelRewards = {
	[3] = { Crate = "Basic" },
	[5] = { Title = "Title_Lv5" },
	[8] = { Crate = "Basic" },
	[10] = { Title = "Title_Lv10", Crate = "Midnight" },
	[15] = { Crate = "Midnight" },
	[20] = { Title = "Title_Lv20", Crate = "Midnight" },
	[25] = { Crate = "Midnight" },
	[30] = { Title = "Title_Lv30", Crate = "Midnight" },
}
function Economy.xpFor(level: number): number
	return 50 * level * (level - 1)
end
-- level, XP into it, XP the level takes
function Economy.levelOf(xp: number): (number, number, number)
	local l = 1
	while Economy.xpFor(l + 1) <= xp do
		l += 1
	end
	return l, xp - Economy.xpFor(l), Economy.xpFor(l + 1) - Economy.xpFor(l)
end

Economy.Crates = {
	{ Id = "Basic", Name = "Attic Crate", Price = 150, Glyph = "📦", Odds = { Common = 62, Rare = 27, Epic = 9, Legendary = 2 }, Desc = "A random flashlight colour or lobby trail." },
	{ Id = "Midnight", Name = "Midnight Crate", Price = 450, Glyph = "🎁", Odds = { Common = 0, Rare = 55, Epic = 33, Legendary = 12 }, Desc = "Rare or better, every time." },
}

-- Robux coin packs (developer products; Id 0 = not set up yet)
Economy.Packs = {
	{ Id = 3717625128, Coins = 250, Robux = 25 },
	{ Id = 3717625136, Coins = 650, Robux = 49, Tag = "+30%" },
	{ Id = 3717625143, Coins = 1500, Robux = 99, Tag = "+50%" },
	{ Id = 3717625149, Coins = 4000, Robux = 199, Tag = "BEST" },
}

-- the daily reward: come back on consecutive days (missing a day starts over at day 1)
Economy.Daily = { 25, 40, 60, 80, 100, 130, 200 }
Economy.DailyCrateDay = 7 -- day 7 also gives a free Attic Crate

--[[
	Daily quests: three a day from this pool (the same three for everyone on a given day).
	Stat = what counts (EconomyService.track), Goal = how many. Coins are paid when it's done.
]]
Economy.Quests = {
	{ Id = "Play2", Text = "Play 2 nights", Stat = "Nights", Goal = 2, Coins = 60 },
	{ Id = "Play3", Text = "Play 3 nights", Stat = "Nights", Goal = 3, Coins = 100 },
	{ Id = "Survive", Text = "Survive a night", Stat = "Survived", Goal = 1, Coins = 80 },
	{ Id = "Rescue", Text = "Cut a friend free", Stat = "Rescues", Goal = 1, Coins = 70 },
	{ Id = "Hide", Text = "Hide from him 5 times", Stat = "Hides", Goal = 5, Coins = 50 },
	{ Id = "Heartbeat", Text = "Keep your heartbeat steady while he listens, twice", Stat = "Heartbeats", Goal = 2, Coins = 70 },
	{ Id = "Puzzle", Text = "Splice the phone line or reset the breakers", Stat = "Puzzles", Goal = 1, Coins = 60 },
	{ Id = "Clues", Text = "Read 5 clues about him", Stat = "Clues", Goal = 5, Coins = 50 },
	{ Id = "Hard", Text = "Play a night on Hard", Stat = "HardNights", Goal = 1, Coins = 80 },
	{ Id = "Friends", Text = "Play a night with 2 or more players", Stat = "GroupNights", Goal = 1, Coins = 70 },
	{ Id = "NewEnding", Text = "Find an ending you haven't seen", Stat = "NewEndings", Goal = 1, Coins = 120 },
	{ Id = "Coins", Text = "Earn 200 coins", Stat = "Earned", Goal = 200, Coins = 60 },
}
Economy.QuestsPerDay = 3

-- what a night pays (EconomyService.nightRewards)
Economy.Night = {
	Played = 20, -- for playing (at least a few minutes)
	PerMinute = 1, -- for every minute you lasted (up to MinuteCap)
	MinuteCap = 25,
	Survived = 40, -- escaped, or still standing at a good ending
	Rescue = 15, -- each friend you cut free
	Haunted = 30, -- (v183) dead, you drew him off them, and a friend made it
	NewEnding = 50, -- an ending you hadn't seen before
	Secret = 150, -- the secret ending (everyone tied up at once... and out)
	HardMultiplier = 1.5,
	NightmareMultiplier = 2, -- (v103: instead of Hard's)
	LuckyMultiplier = 1.5,
	-- ENDLESS (v172): by the minute instead (up to EndlessCap minutes), plus Config.Endless.SupplyCoins a box
	EndlessPerMinute = 10,
	EndlessCap = 30,
	EndlessBest = 25, -- a new personal record (2 minutes at least)
	MinSeconds = 120, -- shorter than this (left early): only the minutes
	-- Night streak: another night soon after the last one pays more (the 2nd +25%, the 3rd on +50%)
	ChainWindow = 15 * 60, -- seconds from the end of one night to the start of the next
	ChainBonus = { 0, 0.25, 0.5 },
}

-- the night-streak bonus (a fraction) for the n-th night in a row
function Economy.chainBonus(n: number): number
	local b = Economy.Night.ChainBonus
	return b[math.clamp(math.floor(n), 1, #b)] or 0
end

--[[
	Codes (v138, the owner: "Like ratio is really low. Create a code section in lobby"): typed into the
	lobby's CODES panel, checked on the server (EconomyService.redeem), each once per player (saved as
	Owned["Code_<CODE>"]). The panel asks for a like and says new codes come at like milestones; it
	can't (and doesn't) check who liked. Until = unix time it stops working (nil: no end).
]]
Economy.Codes = {
	{ Code = "RELEASE", Coins = 300, Title = "Title_DayOne" },
	{ Code = "HIDE", Coins = 400 }, -- (v171) the 200 likes code (201 up on 17 Nov)
	{ Code = "SNOW", Coins = 500, Title = "Title_SnowedIn", Until = 1799150400 }, -- (v172) the winter event
}
Economy.LikeMilestones = { 250, 500, 1000 } -- more likes on the page: the next code (the CODES panel says so)

-- the code to show in the lobby: the newest one still working
function Economy.newestCode(now: number?): any
	for i = #Economy.Codes, 1, -1 do
		local c = Economy.code(Economy.Codes[i].Code, now)
		if c then
			return c
		end
	end
	return nil
end

-- the code `text` names (spaces and case don't matter), or nil
function Economy.code(text: any, now: number?): any
	if type(text) ~= "string" or #text > 40 then
		return nil
	end
	local k = string.upper((string.gsub(text, "%s", "")))
	for _, c in Economy.Codes do
		if c.Code == k and (c.Until == nil or (now or os.time()) < c.Until) then
			return c
		end
	end
	return nil
end

local byId: { [string]: any } = {}
for _, list in { Economy.Items, Economy.Cosmetics, Economy.Special, Economy.Crates, Economy.Quests } do
	for _, e in list do
		byId[e.Id] = e
	end
end

function Economy.get(id: string): any
	return byId[id]
end

function Economy.item(id: string): any
	for _, e in Economy.Items do
		if e.Id == id then
			return e
		end
	end
	return nil
end

function Economy.cosmetic(id: string): any
	for _, list in { Economy.Cosmetics, Economy.Special } do
		for _, e in list do
			if e.Id == id then
				return e
			end
		end
	end
	return nil
end

function Economy.crate(id: string): any
	for _, e in Economy.Crates do
		if e.Id == id then
			return e
		end
	end
	return nil
end

function Economy.pack(productId: number): any
	for _, e in Economy.Packs do
		if e.Id == productId and productId ~= 0 then
			return e
		end
	end
	return nil
end

-- the UTC day number (the daily reward and the quests roll over at midnight UTC)
function Economy.day(t: number?): number
	return math.floor((t or os.time()) / 86400)
end

-- today's quests: the same three for everyone, picked from the pool by the day number
function Economy.questsFor(day: number): { any }
	local pool = table.clone(Economy.Quests)
	local rng = Random.new(day * 7919 + 17)
	local out = {}
	while #out < Economy.QuestsPerDay and #pool > 0 do
		local i = rng:NextInteger(1, #pool)
		local q = table.remove(pool, i)
		-- (never two quests that count the same thing)
		local dup = false
		for _, o in out do
			if o.Stat == q.Stat then
				dup = true
			end
		end
		if not dup then
			table.insert(out, q)
		end
	end
	return out
end

-- rainbow colours cycle with time
function Economy.rainbow(t: number): Color3
	return Color3.fromHSV((t * 0.12) % 1, 0.75, 1)
end

return Economy
