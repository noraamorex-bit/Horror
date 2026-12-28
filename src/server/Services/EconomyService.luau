--[[
	EconomyService — coins, one-use gear, crates and cosmetics, the daily reward and daily quests
	(catalog: Shared/Economy). Runs in the lobby and in the house.

	Saved in its own DataStore ("Economy_v1", key "u<userId>"). Coins and gear counts are kept as
	pending deltas and added onto whatever is saved (UpdateAsync), so the lobby and a game server
	can never overwrite each other's coins while a player moves between them. Owned cosmetics are
	a union; the daily streak and quest progress keep the newest/furthest copy.

	Mirrored for the UI as player attributes: "Coins" (number) and "Eco" (JSON: gear, owned,
	equipped, daily, quests). Equipped cosmetics also become attributes the world reads:
	"TitleText"/"TitleColor" (lobby title tag), "TrailId" (lobby trail) and, for crate flashlight
	colours, StatsService's StatBeamColor.

	Robux coin packs (Economy.Packs) are granted in ShopService's ProcessReceipt through
	Economy.onReceipt: the purchase id is stored in the same saved document as the coins, so a
	repeated receipt is never paid twice.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Economy = {}
local ctx
local Cat -- Shared/Economy
local store = nil
local docs: { [number]: any } = {} -- userId -> merged view
local pending: { [number]: any } = {} -- userId -> { Coins, Items = {}, Earned, Crates }
local loaded: { [number]: boolean } = {}
local saveQueued: { [number]: boolean } = {}
local lastAction: { [Player]: number } = {}
local granted: { [Player]: boolean } = {} -- this night's coins already paid
local chainPaid: { [Player]: boolean } = {} -- this night's streak already counted
local achievedNight: { [Player]: boolean } = {} -- this night's titles already checked
local candyNight: { [Player]: number } = {} -- Halloween candy found this night
local giftNight: { [Player]: number } = {} -- winter presents found this night
Economy.MaxStack = 5

local function fresh()
	return {
		Coins = 0,
		Items = {},
		Owned = {},
		Equip = {},
		Daily = { Day = 0, Streak = 0 },
		Quests = { Day = 0, P = {}, Done = {} },
		Receipts = {},
		Earned = 0,
		Crates = 0,
		Welcomed = false,
		LevelPaid = -1, -- the highest level whose rewards were given (-1: never counted yet)
		Chain = { At = 0, N = 0 }, -- the night streak: when the last night ended (unix), how many in a row
		Candy = 0, -- Halloween 2026 candy found (Cat.Halloween)
		Gifts = 0, -- winter 2026 presents (Cat.Winter)
		Comm = { At = 0, N = 0 }, -- (v175) asked to join the community: when last (unix), how many times
		Present = 0, -- the last day (Cat.day) you opened the present under the lobby's tree
	}
end

local function freshPending()
	return { Coins = 0, Items = {}, Earned = 0, Crates = 0, Candy = 0, Gifts = 0 }
end

-- a saved document, cleaned up (anything odd in it is dropped)
local function clean(data): any
	local d = fresh()
	if type(data) ~= "table" then
		return d
	end
	d.Coins = math.max(0, math.floor(tonumber(data.Coins) or 0))
	for k, v in (type(data.Items) == "table" and data.Items or {}) do
		local n = math.floor(tonumber(v) or 0)
		if type(k) == "string" and n > 0 then
			d.Items[k] = n
		end
	end
	for k, v in (type(data.Owned) == "table" and data.Owned or {}) do
		if type(k) == "string" and v then
			d.Owned[k] = true
		end
	end
	for k, v in (type(data.Equip) == "table" and data.Equip or {}) do
		if type(k) == "string" and type(v) == "string" then
			d.Equip[k] = v
		end
	end
	if type(data.Daily) == "table" then
		d.Daily = { Day = math.floor(tonumber(data.Daily.Day) or 0), Streak = math.floor(tonumber(data.Daily.Streak) or 0) }
	end
	if type(data.Quests) == "table" then
		local q = { Day = math.floor(tonumber(data.Quests.Day) or 0), P = {}, Done = {} }
		for k, v in (type(data.Quests.P) == "table" and data.Quests.P or {}) do
			if type(k) == "string" then
				q.P[k] = math.max(0, math.floor(tonumber(v) or 0))
			end
		end
		for k, v in (type(data.Quests.Done) == "table" and data.Quests.Done or {}) do
			if type(k) == "string" and v then
				q.Done[k] = true
			end
		end
		d.Quests = q
	end
	if type(data.Receipts) == "table" then
		for _, r in data.Receipts do
			if type(r) == "string" then
				table.insert(d.Receipts, r)
			end
		end
	end
	d.Earned = math.max(0, math.floor(tonumber(data.Earned) or 0))
	d.Crates = math.max(0, math.floor(tonumber(data.Crates) or 0))
	d.Welcomed = data.Welcomed == true
	d.LevelPaid = math.floor(tonumber(data.LevelPaid) or -1)
	if type(data.Chain) == "table" then
		d.Chain = { At = math.max(0, math.floor(tonumber(data.Chain.At) or 0)), N = math.max(0, math.floor(tonumber(data.Chain.N) or 0)) }
	end
	d.Candy = math.max(0, math.floor(tonumber(data.Candy) or 0))
	d.Gifts = math.max(0, math.floor(tonumber(data.Gifts) or 0))
	d.Present = math.max(0, math.floor(tonumber(data.Present) or 0))
	if type(data.Comm) == "table" then
		d.Comm = { At = math.max(0, math.floor(tonumber(data.Comm.At) or 0)), N = math.max(0, math.floor(tonumber(data.Comm.N) or 0)) }
	end
	return d
end

---------------------------------------------------------------------------
-- What the UI sees
---------------------------------------------------------------------------
local function questView(d)
	local today = Cat.day()
	local out = {}
	for _, q in Cat.questsFor(today) do
		local p = d.Quests.Day == today and (d.Quests.P[q.Id] or 0) or 0
		local done = d.Quests.Day == today and d.Quests.Done[q.Id] == true
		table.insert(out, { Id = q.Id, Text = q.Text, Goal = q.Goal, Progress = math.min(p, q.Goal), Done = done, Coins = q.Coins })
	end
	return out
end

local function dailyView(d)
	local today = Cat.day()
	local canClaim = d.Daily.Day ~= today
	local nextStreak = 1
	if d.Daily.Day == today - 1 then
		nextStreak = (d.Daily.Streak % #Cat.Daily) + 1
	elseif d.Daily.Day == today then
		nextStreak = d.Daily.Streak
	end
	return { CanClaim = canClaim, Streak = d.Daily.Day >= today - 1 and d.Daily.Streak or 0, Next = nextStreak, SecondsLeft = (today + 1) * 86400 - os.time() }
end

local function mirror(player: Player)
	local d = docs[player.UserId]
	if not d then
		return
	end
	player:SetAttribute("Coins", d.Coins)
	-- the night streak, while it's still alive: when it runs out (unix), and the next night's bonus (%)
	local chainLive = d.Chain and d.Chain.At > 0 and os.time() - d.Chain.At < Cat.Night.ChainWindow
	player:SetAttribute("ChainUntil", chainLive and d.Chain.At + Cat.Night.ChainWindow or nil)
	player:SetAttribute("ChainNext", chainLive and math.floor(Cat.chainBonus(d.Chain.N + 1) * 100) or nil)
	player:SetAttribute("ChainN", chainLive and d.Chain.N or nil)
	local level, into, need = Cat.levelOf(d.Earned)
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", into)
	player:SetAttribute("XPNext", need)
	local owned = {}
	for k in d.Owned do
		table.insert(owned, k)
	end
	table.sort(owned)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, {
		Items = d.Items,
		Owned = owned,
		Equip = d.Equip,
		Daily = dailyView(d),
		Quests = questView(d),
		Crates = d.Crates,
	})
	if ok then
		player:SetAttribute("Eco", json)
	end
	-- what the world shows: your title and trail (lobby), and the crate flashlight colours
	local title = d.Equip.Title and Cat.cosmetic(d.Equip.Title)
	player:SetAttribute("TitleText", title and title.Name or nil)
	player:SetAttribute("TitleColor", title and title.Color or nil)
	player:SetAttribute("TrailId", d.Equip.Trail)
	player:SetAttribute("Candy", d.Candy)
	player:SetAttribute("Gifts", d.Gifts)
	player:SetAttribute("PresentDay", d.Present)
	-- the Starter Pack is on offer until it's bought (and once the product exists)
	local st = ctx and ctx.Config and ctx.Config.Shop.Starter
	player:SetAttribute("StarterOffer", (st and st.Id > 0 and not d.Owned.StarterPack) or nil)
end

---------------------------------------------------------------------------
-- Saving
---------------------------------------------------------------------------
local function merge(old, d, pend)
	old = clean(old)
	local new = fresh()
	new.Coins = math.max(0, old.Coins + pend.Coins)
	for k, v in old.Items do
		new.Items[k] = v
	end
	for k, v in pend.Items do
		local n = math.max(0, (new.Items[k] or 0) + v)
		new.Items[k] = n > 0 and n or nil
	end
	for k in old.Owned do
		new.Owned[k] = true
	end
	for k in d.Owned do
		new.Owned[k] = true
	end
	new.Equip = d.EquipDirty and table.clone(d.Equip) or old.Equip
	-- the daily streak: whichever copy claimed most recently
	if d.Daily.Day > old.Daily.Day or (d.Daily.Day == old.Daily.Day and d.Daily.Streak >= old.Daily.Streak) then
		new.Daily = table.clone(d.Daily)
	else
		new.Daily = old.Daily
	end
	-- quests: today's copy, the further progress of each
	if d.Quests.Day > old.Quests.Day then
		new.Quests = { Day = d.Quests.Day, P = table.clone(d.Quests.P), Done = table.clone(d.Quests.Done) }
	elseif d.Quests.Day == old.Quests.Day then
		local q = { Day = d.Quests.Day, P = table.clone(old.Quests.P), Done = table.clone(old.Quests.Done) }
		for k, v in d.Quests.P do
			q.P[k] = math.max(q.P[k] or 0, v)
		end
		for k in d.Quests.Done do
			q.Done[k] = true
		end
		new.Quests = q
	else
		new.Quests = old.Quests
	end
	new.Receipts = old.Receipts
	new.Earned = old.Earned + pend.Earned
	new.Crates = old.Crates + pend.Crates
	new.Welcomed = old.Welcomed or d.Welcomed
	new.LevelPaid = math.max(old.LevelPaid, d.LevelPaid)
	-- the night streak: whichever copy ended a night most recently
	new.Chain = (d.Chain.At >= old.Chain.At) and table.clone(d.Chain) or old.Chain
	-- candy only ever goes up: what was saved plus what this server found
	new.Candy = old.Candy + (pend.Candy or 0)
	new.Gifts = old.Gifts + (pend.Gifts or 0)
	new.Present = math.max(old.Present, d.Present)
	new.Comm = { At = math.max(old.Comm.At, d.Comm.At), N = math.max(old.Comm.N, d.Comm.N) }
	return new
end

local function save(userId: number)
	local d, pend = docs[userId], pending[userId]
	if not d or not pend or not loaded[userId] then
		return
	end
	if not store then
		return -- (no DataStore: Studio without API access; everything stays in memory)
	end
	local snap = { Coins = pend.Coins, Items = table.clone(pend.Items), Earned = pend.Earned, Crates = pend.Crates, Candy = pend.Candy, Gifts = pend.Gifts }
	local result
	local ok, err = pcall(function()
		result = store:UpdateAsync("u" .. userId, function(old)
			return merge(old, d, snap)
		end)
	end)
	if not ok then
		warn("[Economy] save failed: " .. tostring(err))
		return
	end
	d.EquipDirty = nil
	-- what was saved is no longer pending; the view becomes the saved copy plus what's still pending
	pend.Coins -= snap.Coins
	pend.Earned -= snap.Earned
	pend.Crates -= snap.Crates
	pend.Candy -= snap.Candy
	pend.Gifts -= snap.Gifts
	for k, v in snap.Items do
		pend.Items[k] = (pend.Items[k] or 0) - v
		if pend.Items[k] == 0 then
			pend.Items[k] = nil
		end
	end
	if type(result) == "table" then
		local r = clean(result)
		d.Coins = math.max(0, r.Coins + pend.Coins)
		d.Items = {}
		for k, v in r.Items do
			d.Items[k] = v
		end
		for k, v in pend.Items do
			local n = math.max(0, (d.Items[k] or 0) + v)
			d.Items[k] = n > 0 and n or nil
		end
		for k in r.Owned do
			d.Owned[k] = true
		end
		d.Receipts = r.Receipts
		d.Candy = r.Candy + pend.Candy
		d.Gifts = r.Gifts + pend.Gifts
		d.Present = math.max(d.Present, r.Present)
		d.Comm = { At = math.max(d.Comm.At, r.Comm.At), N = math.max(d.Comm.N, r.Comm.N) }
		if r.Chain.At > d.Chain.At then
			d.Chain = r.Chain
		end
		local p = Players:GetPlayerByUserId(userId)
		if p then
			mirror(p)
		end
	end
end

-- saved a moment after the last change (a burst of changes is one write)
local function queueSave(userId: number)
	if saveQueued[userId] then
		return
	end
	saveQueued[userId] = true
	task.delay(3, function()
		saveQueued[userId] = nil
		save(userId)
	end)
end

---------------------------------------------------------------------------
-- Coins and gear
---------------------------------------------------------------------------
-- (their coins are loaded: addCoins will work)
function Economy.ready(player: Player): boolean
	return docs[player.UserId] ~= nil and pending[player.UserId] ~= nil
end

function Economy.coins(player: Player): number
	local d = docs[player.UserId]
	return d and d.Coins or 0
end

-- add (or, negative, take) coins. Taking more than you have fails. reason/sku: for Creator Hub's
-- economy analytics ("Gameplay" | "TimedReward" | "IAP" | "Shop" | "Onboarding"; "Admin" isn't logged)
function Economy.addCoins(player: Player, n: number, earned: boolean?, reason: string?, sku: string?): boolean
	local d, pend = docs[player.UserId], pending[player.UserId]
	n = math.floor(n)
	if not d or not pend or n == 0 then
		return n == 0
	end
	if n < 0 and d.Coins + n < 0 then
		return false
	end
	d.Coins += n
	pend.Coins += n
	if earned and n > 0 then
		pend.Earned += n
		d.Earned += n
		if ctx.Stats and ctx.Stats.recordEarned then
			ctx.Stats.recordEarned(player, d.Earned) -- (v126: the TOP LEVELS sign)
		end
	end
	mirror(player)
	queueSave(player.UserId)
	if ctx.Telemetry and reason ~= "Admin" then
		ctx.Telemetry.coins(player, n, d.Coins, reason, sku)
	end
	if earned and n > 0 then
		Economy.track(player, "Earned", n)
		Economy.checkLevel(player)
	end
	return true
end

-- levelled up? Pay each new level's rewards once (coins, and a crate or a title on some levels).
-- The first time a player is counted, the levels they already have only bring their titles.
function Economy.checkLevel(player: Player)
	local d = docs[player.UserId]
	if not d or not loaded[player.UserId] then
		return
	end
	local level = Cat.levelOf(d.Earned)
	if d.LevelPaid < 0 then
		for l = 2, level do
			local r = Cat.LevelRewards[l]
			if r and r.Title then
				Economy.grantCosmetic(player, r.Title)
			end
		end
		d.LevelPaid = level
		queueSave(player.UserId)
		return
	end
	while d.LevelPaid < level do
		d.LevelPaid += 1
		local l = d.LevelPaid
		if l >= 2 then
			local coins = l * Cat.LevelCoins
			Economy.addCoins(player, coins, false, "Gameplay", "LevelUp")
			local r = Cat.LevelRewards[l] or {}
			local extra = {}
			if r.Title and Economy.grantCosmetic(player, r.Title) then
				local t = Cat.cosmetic(r.Title)
				table.insert(extra, "title \"" .. (t and t.Name or r.Title) .. "\"")
			end
			ctx.Remotes.EconomyResult:FireClient(player, { Kind = "LevelUp", Level = l, Coins = coins })
			ctx.Remotes.Notify:FireClient(player, "LEVEL " .. l .. "! +" .. coins .. " coins" .. (#extra > 0 and (", " .. table.concat(extra, ", ")) or ""), "done")
			if r.Crate then
				local crate = r.Crate
				task.delay(2, function()
					if player.Parent then
						local got = Economy.openCrate(player, crate, true)
						if got and got.Name and workspace:GetAttribute("Mode") ~= "Lobby" then
							ctx.Remotes.Notify:FireClient(player, "Level " .. l .. " crate: " .. got.Name .. (got.Dup and " (a duplicate: coins back)" or ""), "done")
						end
					end
				end)
			end
			if ctx.Telemetry then
				ctx.Telemetry.custom(player, "LevelUp", l)
			end
		end
	end
	mirror(player)
	queueSave(player.UserId)
end

function Economy.itemCount(player: Player, id: string): number
	local d = docs[player.UserId]
	return d and d.Items[id] or 0
end

local function addItem(player: Player, id: string, n: number)
	local d, pend = docs[player.UserId], pending[player.UserId]
	if not d or not pend then
		return
	end
	local c = math.max(0, (d.Items[id] or 0) + n)
	d.Items[id] = c > 0 and c or nil
	pend.Items[id] = (pend.Items[id] or 0) + n
	mirror(player)
	queueSave(player.UserId)
end

function Economy.owns(player: Player, cosmeticId: string): boolean
	local d = docs[player.UserId]
	return d ~= nil and d.Owned[cosmeticId] == true
end

-- Halloween candy (HalloweenService): found in the house, kept for good; reaching 5 / 15 / 30 unlocks
-- that Halloween reward (only while the event runs). Returns the new total.
function Economy.addCandy(player: Player, n: number): number
	local d, pend = docs[player.UserId], pending[player.UserId]
	n = math.floor(n)
	if not d or not pend or n <= 0 then
		return d and d.Candy or 0
	end
	d.Candy += n
	pend.Candy += n
	candyNight[player] = (candyNight[player] or 0) + n
	if Cat.halloweenLive() then
		for _, id in Cat.Halloween.Steps do
			local c = Cat.cosmetic(id)
			if c and d.Candy >= c.Candy and not d.Owned[id] then
				Economy.grantCosmetic(player, id)
				ctx.Remotes.Notify:FireClient(player, "🎃 " .. c.Name .. " unlocked! (" .. string.lower(c.Kind == "Beam" and "flashlight colour" or c.Kind) .. ", from 🔦 in the lobby)", "done")
				if ctx.Telemetry then
					ctx.Telemetry.custom(player, "TitleEarned", 1, id)
				end
				if id == Cat.Halloween.Steps[1] and ctx.Badges then
					ctx.Badges.award(player, "Halloween2026")
				end
			end
		end
	end
	mirror(player)
	queueSave(player.UserId)
	return d.Candy
end

local function candyView(total: number, tonight: number): any
	local nxt = Cat.nextCandyReward(total)
	return { Tonight = tonight, Total = total, Next = nxt and nxt.Name or nil, NextAt = nxt and nxt.Candy or nil, NextKind = nxt and nxt.Kind or nil }
end

function Economy.candy(player: Player): number
	local d = docs[player.UserId]
	return d and d.Candy or 0
end

-- winter presents (WinterService), kept like the candy: 3 / 10 / 20 unlock the winter rewards while the event runs
function Economy.addGifts(player: Player, n: number): number
	local d, pend = docs[player.UserId], pending[player.UserId]
	n = math.floor(n)
	if not d or not pend or n <= 0 then
		return d and d.Gifts or 0
	end
	d.Gifts += n
	pend.Gifts += n
	giftNight[player] = (giftNight[player] or 0) + n
	if Cat.winterLive() then
		for _, id in Cat.Winter.Steps do
			local c = Cat.cosmetic(id)
			if c and d.Gifts >= c.Gifts and not d.Owned[id] then
				Economy.grantCosmetic(player, id)
				ctx.Remotes.Notify:FireClient(player, "❄️ " .. c.Name .. " unlocked! (" .. string.lower(c.Kind == "Beam" and "flashlight colour" or c.Kind) .. ", from 🔦 in the lobby)", "done")
				if ctx.Telemetry then
					ctx.Telemetry.custom(player, "TitleEarned", 1, id)
				end
			end
		end
	end
	mirror(player)
	queueSave(player.UserId)
	return d.Gifts
end

local function giftView(total: number, tonight: number): any
	local nxt = Cat.nextGiftReward(total)
	return { Tonight = tonight, Total = total, Next = nxt and nxt.Name or nil, NextAt = nxt and nxt.Gifts or nil }
end

function Economy.gifts(player: Player): number
	local d = docs[player.UserId]
	return d and d.Gifts or 0
end

-- the present under the lobby's tree: once a day. Returns what was in it, or nil (not loaded, opened already, over)
function Economy.openPresent(player: Player): any
	local d = docs[player.UserId]
	local today = Cat.day()
	if not d or not loaded[player.UserId] or not Cat.winterLive() or d.Present >= today then
		return nil
	end
	d.Present = today
	local p = Cat.presentOf(today)
	Economy.addCoins(player, p.Coins, false, "TimedReward", "Present")
	local total = Economy.addGifts(player, p.Gifts)
	return { Coins = p.Coins, Gifts = p.Gifts, Name = p.Name, Total = total, Next = Cat.nextGiftReward(total) }
end

-- (v175) the community (CommunityService): the asks and the one thank-you, saved with the coins
function Economy.communityReady(player: Player): boolean
	return loaded[player.UserId] == true
end

function Economy.communityDue(player: Player, conf): boolean
	local d = docs[player.UserId]
	return d ~= nil and loaded[player.UserId] == true and d.Comm.N < conf.AskMax and os.time() - d.Comm.At >= conf.AskEvery
end

function Economy.communityAsked(player: Player)
	local d = docs[player.UserId]
	if d and loaded[player.UserId] then
		d.Comm = { At = os.time(), N = d.Comm.N + 1 }
		queueSave(player.UserId)
	end
end

function Economy.communityJoined(player: Player, coins: number): boolean
	local d = docs[player.UserId]
	if not d or not loaded[player.UserId] or d.Owned.Community then
		return false
	end
	d.Owned.Community = true
	Economy.addCoins(player, coins, false, "Onboarding", "Community")
	ctx.Remotes.Community:FireClient(player, coins)
	return true
end

local function result(player: Player, payload)
	ctx.Remotes.EconomyResult:FireClient(player, payload)
end

function Economy.buy(player: Player, itemId: string): boolean
	local item = type(itemId) == "string" and Cat.item(itemId)
	local d = docs[player.UserId]
	if not item or not d or not loaded[player.UserId] then
		return false
	end
	if (d.Items[item.Id] or 0) >= Economy.MaxStack then
		result(player, { Kind = "Error", Text = "You're carrying as many as you can (" .. Economy.MaxStack .. ")." })
		return false
	end
	if not Economy.addCoins(player, -item.Price, nil, "Shop", item.Id) then
		result(player, { Kind = "Error", Text = "Not enough coins." })
		return false
	end
	addItem(player, item.Id, 1)
	result(player, { Kind = "Buy", Id = item.Id, Name = item.Name })
	return true
end

-- a crate: a random cosmetic of a random rarity (by the crate's odds). A duplicate pays back.
local function roll(crate, rng: Random): any
	local total = 0
	for _, w in crate.Odds do
		total += w
	end
	local r = rng:NextNumber(0, total)
	local rarity = "Common"
	for _, name in { "Legendary", "Epic", "Rare", "Common" } do
		local w = crate.Odds[name] or 0
		if r < w then
			rarity = name
			break
		end
		r -= w
	end
	local pool = {}
	for _, c in Cat.Cosmetics do
		if c.Rarity == rarity then
			table.insert(pool, c)
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end
Economy._roll = roll

local rng = Random.new()
function Economy.openCrate(player: Player, crateId: string, free: boolean?): any
	local crate = type(crateId) == "string" and Cat.crate(crateId)
	local d, pend = docs[player.UserId], pending[player.UserId]
	if not crate or not d or not pend or not loaded[player.UserId] then
		return nil
	end
	if not free and not Economy.addCoins(player, -crate.Price, nil, "Shop", crate.Id) then
		result(player, { Kind = "Error", Text = "Not enough coins." })
		return nil
	end
	local got = roll(crate, rng)
	local dup = d.Owned[got.Id] == true
	local refund = 0
	if dup then
		refund = Cat.Rarity[got.Rarity].Refund
		Economy.addCoins(player, refund, nil, "Gameplay", "Refund")
	else
		d.Owned[got.Id] = true
	end
	d.Crates += 1
	pend.Crates += 1
	mirror(player)
	queueSave(player.UserId)
	local out = { Kind = "Crate", Crate = crate.Id, Id = got.Id, Name = got.Name, Rarity = got.Rarity, CosmeticKind = got.Kind, Dup = dup, Refund = refund }
	result(player, out)
	return out
end

-- give a cosmetic outright (the secret ending's title)
function Economy.grantCosmetic(player: Player, id: string): boolean
	local d = docs[player.UserId]
	if not d or not Cat.cosmetic(id) or d.Owned[id] then
		return false
	end
	d.Owned[id] = true
	mirror(player)
	queueSave(player.UserId)
	return true
end

-- a title earned by doing something in the game (Cat.Special, How): granted once, with a note
function Economy.achieve(player: Player, id: string): boolean
	local c = Cat.cosmetic(id)
	-- (titles are earned: not on an admin panel pass night)
	if ctx.Admin and ctx.Admin.uncredited(player) then
		return false
	end
	if not c or not Economy.grantCosmetic(player, id) then
		return false
	end
	ctx.Remotes.Notify:FireClient(player, "Title unlocked: " .. c.Name .. " (wear it from 🔦 in the lobby)", "done")
	if ctx.Telemetry and ctx.Telemetry.custom then
		ctx.Telemetry.custom(player, "TitleEarned", 1, id)
	end
	return true
end

-- (v138) a code from the lobby's CODES panel (Cat.Codes): coins and a title, once per player
function Economy.redeem(player: Player, text: any): any
	local d = docs[player.UserId]
	local out
	local c = Cat.code(text)
	if not d or not loaded[player.UserId] then
		out = { Kind = "Code", Ok = false, Text = "Still loading your coins. Try again in a moment." }
	elseif not c then
		out = { Kind = "Code", Ok = false, Text = "That code doesn't work." }
	elseif d.Owned["Code_" .. c.Code] then
		out = { Kind = "Code", Ok = false, Code = c.Code, Text = "You've already used " .. c.Code .. "." }
	else
		d.Owned["Code_" .. c.Code] = true
		local title = c.Title and Cat.cosmetic(c.Title)
		if title then
			d.Owned[c.Title] = true
			-- (worn straight away if you had no title on: it shows over your head in the lobby)
			if not d.Equip.Title then
				d.Equip.Title = c.Title
				d.EquipDirty = true
			end
		end
		mirror(player)
		queueSave(player.UserId)
		if (c.Coins or 0) > 0 then
			Economy.addCoins(player, c.Coins, false, "Onboarding", "Code_" .. c.Code)
		end
		out = { Kind = "Code", Ok = true, Code = c.Code, Coins = c.Coins or 0, Title = title and title.Name or nil, TitleId = c.Title }
		if ctx.Telemetry and ctx.Telemetry.custom then
			ctx.Telemetry.custom(player, "CodeRedeemed", 1, c.Code)
		end
	end
	result(player, out)
	return out
end

function Economy.equip(player: Player, id: string): boolean
	local d = docs[player.UserId]
	local c = type(id) == "string" and Cat.cosmetic(id)
	if not d or not c or not d.Owned[id] then
		return false
	end
	if c.Kind == "Beam" then
		if ctx.Stats then
			ctx.Stats.setBeam(player, id)
		end
		return true
	end
	d.Equip[c.Kind] = id
	d.EquipDirty = true
	mirror(player)
	queueSave(player.UserId)
	return true
end

function Economy.unequip(player: Player, kind: string): boolean
	local d = docs[player.UserId]
	if not d or (kind ~= "Title" and kind ~= "Trail") then
		return false
	end
	d.Equip[kind] = nil
	d.EquipDirty = true
	mirror(player)
	queueSave(player.UserId)
	return true
end

---------------------------------------------------------------------------
-- The daily reward and daily quests
---------------------------------------------------------------------------
function Economy.claimDaily(player: Player): number?
	local d = docs[player.UserId]
	if not d or not loaded[player.UserId] then
		return nil
	end
	local view = dailyView(d)
	if not view.CanClaim then
		return nil
	end
	local streak = view.Next
	d.Daily = { Day = Cat.day(), Streak = streak }
	local coins = Cat.Daily[streak] or Cat.Daily[1]
	Economy.addCoins(player, coins, true, "TimedReward", "Daily")
	result(player, { Kind = "Daily", Streak = streak, Coins = coins })
	if streak == Cat.DailyCrateDay then
		task.delay(1.5, function()
			if player.Parent then
				Economy.openCrate(player, "Basic", true)
			end
		end)
	end
	mirror(player)
	queueSave(player.UserId)
	return coins
end

-- something a quest counts happened (stat names: Economy.Quests[].Stat)
function Economy.track(player: Player, stat: string, n: number?)
	local d = docs[player.UserId]
	-- (no quest progress on an admin panel pass night)
	if not d or (ctx.Admin and ctx.Admin.uncredited(player)) then
		return
	end
	n = n or 1
	local today = Cat.day()
	if d.Quests.Day ~= today then
		d.Quests = { Day = today, P = {}, Done = {} }
	end
	local changed = false
	for _, q in Cat.questsFor(today) do
		if q.Stat == stat and not d.Quests.Done[q.Id] then
			d.Quests.P[q.Id] = (d.Quests.P[q.Id] or 0) + n
			changed = true
			if d.Quests.P[q.Id] >= q.Goal then
				d.Quests.Done[q.Id] = true
				-- (paid right away; "Earned" quests don't count their own reward)
				Economy.addCoins(player, q.Coins, q.Stat ~= "Earned", "Gameplay", "Quest")
				result(player, { Kind = "Quest", Id = q.Id, Text = q.Text, Coins = q.Coins })
				ctx.Remotes.Notify:FireClient(player, "Quest complete: " .. q.Text .. "  +" .. q.Coins .. " coins", "done")
			end
		end
	end
	if changed then
		mirror(player)
		queueSave(player.UserId)
	end
end

---------------------------------------------------------------------------
-- The night: gear in, coins out
---------------------------------------------------------------------------
-- the night is starting: the gear you bought goes into your pockets (one of each), once
function Economy.applyLoadout(player: Player): { string }
	local d = docs[player.UserId]
	local given = {}
	if not d then
		return given
	end
	for _, item in Cat.Items do
		if (d.Items[item.Id] or 0) > 0 then
			addItem(player, item.Id, -1)
			if item.Id == "Lucky" then
				player:SetAttribute("Boost_Lucky", true)
			elseif item.Id == "Energy" then
				player:SetAttribute("Boost_Energy", true)
			elseif ctx.Inventory then
				ctx.Inventory.give(player, item.Id, 1)
			end
			table.insert(given, item.Name)
		end
	end
	if #given > 0 then
		ctx.Remotes.Notify:FireClient(player, "From the lobby: " .. table.concat(given, ", "), "info")
	end
	return given
end

--[[
	A player's night is over (escaped, died, or the ending). Works out their coins, pays them and
	returns { Total, Lines = { {Text, Amount} }, Balance } for their result card. Paid once a night;
	`newEnding` adds the bonus for an ending they hadn't seen (it can come after the rest).
]]
function Economy.nightRewards(player: Player, info): any
	-- (an admin panel pass night pays nothing)
	if ctx.Admin and ctx.Admin.uncredited(player) then
		return nil
	end
	local N = Cat.Night
	info = info or {}
	local lines = {}
	local function add(text: string, n: number)
		if n > 0 then
			table.insert(lines, { Text = text, Amount = math.floor(n) })
		end
	end
	if granted[player] then
		-- (already paid: only the new-ending bonus can still come)
		if info.NewEnding then
			add("New ending found", N.NewEnding)
		end
		if info.Haunted then
			add("Your haunting got them out", N.Haunted)
		end
	else
		granted[player] = true
		local seconds = math.max(0, info.Seconds or 0)
		if info.Endless then
			-- (v172, ENDLESS: paid by the minute, and for every supply box)
			local E = info.Endless
			seconds = E.Seconds
			info.Seconds = seconds
			add("Lasted " .. (E.Text or ""), math.min(N.EndlessCap, seconds / 60) * N.EndlessPerMinute)
			add("Supplies ×" .. E.Supplies, E.Supplies * ((ctx.Config.Endless and ctx.Config.Endless.SupplyCoins) or 0))
			if E.NewBest and seconds >= N.MinSeconds then
				add("New record", N.EndlessBest)
			end
		elseif seconds >= N.MinSeconds then
			add("Played a night", N.Played)
		end
		if not info.Endless then
			add("Lasted " .. math.floor(seconds / 60) .. " min", math.min(N.MinuteCap, math.floor(seconds / 60)) * N.PerMinute)
		end
		if info.Survived then
			add("Survived", N.Survived)
		end
		local rescues = tonumber(player:GetAttribute("NightRescues")) or 0
		add("Friends cut free ×" .. rescues, rescues * N.Rescue)
		if info.NewEnding then
			add("New ending found", N.NewEnding)
		end
		if info.Secret then
			add("The secret ending", N.Secret)
		end
		-- Halloween: surviving the night is worth candy too
		if info.Survived and Cat.halloweenLive() and docs[player.UserId] then
			Economy.addCandy(player, Cat.Halloween.Survive)
		end
		if info.Survived and Cat.winterLive() and docs[player.UserId] then
			Economy.addGifts(player, Cat.Winter.Survive)
		end
	end
	local total = 0
	for _, l in lines do
		total += l.Amount
	end
	-- titles a night can earn (once per night, with the pay)
	if not achievedNight[player] then
		achievedNight[player] = true
		if info.Survived then
			Economy.achieve(player, "Title_Survivor")
			if Cat.newYearLive() then
				Economy.achieve(player, "Title_NewYear")
			end
			if (tonumber(player:GetAttribute("NightSpotted")) or 0) == 0 then
				Economy.achieve(player, "Title_Quiet")
			end
			if workspace:GetAttribute("Difficulty") == "Hard" and (tonumber(player:GetAttribute("NightCaught")) or 0) == 0 then
				Economy.achieve(player, "Title_Legend")
			end
			if workspace:GetAttribute("Nightmare") == true then
				Economy.achieve(player, "Title_Nightmare")
			end
		end
	end
	-- the night streak (once per night): a night started within 15 minutes of the last one ending pays more
	local d0 = docs[player.UserId]
	local chain = d0 and d0.Chain and d0.Chain.N or 0
	if d0 and not chainPaid[player] and (info.Seconds or 0) >= N.MinSeconds then
		chainPaid[player] = true
		local now = os.time()
		local c = d0.Chain or { At = 0, N = 0 }
		local startedAt = now - math.floor(info.Seconds or 0)
		chain = (c.At > 0 and startedAt - c.At <= N.ChainWindow) and c.N + 1 or 1
		d0.Chain = { At = now, N = chain }
		mirror(player)
		if chain >= 3 then
			Economy.achieve(player, "Title_NightOwl")
		end
		local bonus = math.floor(total * Cat.chainBonus(chain))
		if bonus > 0 then
			table.insert(lines, { Text = string.format("Night streak ×%d", chain), Amount = bonus })
			total += bonus
		end
		queueSave(player.UserId)
	end
	local mult = 1
	local nightmare = workspace:GetAttribute("Nightmare") == true
	if nightmare then
		mult *= N.NightmareMultiplier
	elseif workspace:GetAttribute("Difficulty") == "Hard" then
		mult *= N.HardMultiplier
	end
	if player:GetAttribute("Boost_Lucky") then
		mult *= N.LuckyMultiplier
	end
	if mult > 1 and total > 0 then
		local bonus = math.floor(total * mult) - total
		table.insert(lines, { Text = (player:GetAttribute("Boost_Lucky") and "Lucky charm" or (nightmare and "Nightmare ×2" or "Hard mode")) .. " bonus", Amount = bonus })
		total += bonus
	end
	-- pass perks: VIP +50% (or Supporter +20%) on the night's pay
	local passBonus = player:GetAttribute("Pass_VIP") and 0.5 or (player:GetAttribute("Pass_Supporter") and 0.2 or 0)
	if passBonus > 0 and total > 0 then
		local bonus = math.floor(total * passBonus + 0.5)
		table.insert(lines, { Text = (player:GetAttribute("Pass_VIP") and "VIP" or "Supporter") .. " bonus", Amount = bonus })
		total += bonus
	end
	-- the 2x Coins pass (v108): the whole night's pay again, on top of everything
	if player:GetAttribute("Pass_DoubleCoins") and total > 0 then
		table.insert(lines, { Text = "2x Coins", Amount = total })
		total *= 2
	end
	local d = docs[player.UserId]
	local before = d and Cat.levelOf(d.Earned) or 1
	if total > 0 then
		Economy.addCoins(player, total, true, "Gameplay", "Night")
	end
	-- today's daily reward comes with the night (so everyone who plays a night has a streak to keep).
	-- (day 7 is a crate: that one is opened in the lobby, where the reel is)
	if d and (info.Seconds or 0) >= N.MinSeconds then
		local view = dailyView(d)
		if view.CanClaim and view.Next ~= Cat.DailyCrateDay then
			local got = Economy.claimDaily(player)
			if got then
				table.insert(lines, { Text = "Daily reward, day " .. view.Next, Amount = got })
				total += got
			end
		end
	end
	local level, into, need = Cat.levelOf(d and d.Earned or 0)
	return {
		Total = total, Lines = lines, Balance = Economy.coins(player), LevelBefore = before, Level = level, XP = into, XPNext = need,
		-- (the card: "another night now: +25% coins")
		Chain = chain, NextBonus = math.floor(Cat.chainBonus(chain + 1) * 100), ChainMinutes = math.floor(N.ChainWindow / 60),
		-- (the card's Halloween line: candy tonight, in all, and the next reward)
		Candy = Cat.halloweenLive() and d and candyView(d.Candy, candyNight[player] or 0) or nil,
		Gifts = Cat.winterLive() and d and giftView(d.Gifts, giftNight[player] or 0) or nil,
	}
end

-- the night's quest counters, for everyone who played it (EndingService)
function Economy.nightEnded(players: { Player }, kind: string, firsts: { [number]: boolean })
	local story = ctx.Story and ctx.Story.Endings[kind]
	local bad = story and story.Bad == true
	-- (ENDLESS: a run of a few minutes counts as a night played, nothing else)
	local endless = kind == "Endless"
	for _, p in players do
		if endless and (tonumber(p:GetAttribute("EndlessTime")) or 0) < 180 then
			continue
		end
		Economy.track(p, "Nights", 1)
		if workspace:GetAttribute("Difficulty") == "Hard" then
			Economy.track(p, "HardNights", 1)
		end
		if #players >= 2 then
			Economy.track(p, "GroupNights", 1)
		end
		if not endless and (p:GetAttribute("Escaped") or (not bad and not p:GetAttribute("Dead") and not p:GetAttribute("Captured"))) then
			Economy.track(p, "Survived", 1)
		end
		if firsts[p.UserId] then
			Economy.track(p, "NewEndings", 1)
		end
	end
end

function Economy.resetNight()
	granted = {}
	chainPaid = {}
	achievedNight = {}
	candyNight = {}
	giftNight = {}
end

---------------------------------------------------------------------------
-- Robux coin packs (ShopService routes the receipts here)
---------------------------------------------------------------------------
-- the Starter Pack (Config.Shop.Starter): coins like a pack, plus a rocket and a revive for later;
-- one per player (Owned.StarterPack, saved with the coins in the same write)
local function starter(productId: number): any
	local s = ctx and ctx.Config and ctx.Config.Shop.Starter
	if s and s.Id > 0 and productId == s.Id then
		return { Coins = s.Coins, Starter = s }
	end
	return nil
end

function Economy.isPack(productId: number): boolean
	return Cat.pack(productId) ~= nil or starter(productId) ~= nil
end

function Economy.hasStarter(player: Player): boolean
	local d = docs[player.UserId]
	return d ~= nil and d.Owned.StarterPack == true
end

function Economy.onReceipt(info): Enum.ProductPurchaseDecision
	local pack = Cat.pack(info.ProductId) or starter(info.ProductId)
	if not pack then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local userId = info.PlayerId
	local key = tostring(info.PurchaseId)
	local already = false
	-- (the starter's rocket and revive are credits on the player's stats: they must be here for it)
	if pack.Starter and not (Players:GetPlayerByUserId(userId) and docs[userId]) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if store then
		local ok = pcall(function()
			store:UpdateAsync("u" .. userId, function(old)
				local d = clean(old)
				if table.find(d.Receipts, key) then
					already = true
					return nil
				end
				d.Coins += pack.Coins
				if pack.Starter then
					d.Owned.StarterPack = true
				end
				table.insert(d.Receipts, key)
				while #d.Receipts > 40 do
					table.remove(d.Receipts, 1)
				end
				return d
			end)
		end)
		if not ok then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	local player = Players:GetPlayerByUserId(userId)
	if not already then
		local d = docs[userId]
		if d then
			d.Coins += pack.Coins
			if not store then
				pending[userId].Coins += pack.Coins
			end
			table.insert(d.Receipts, key)
			if pack.Starter then
				d.Owned.StarterPack = true
			end
			if player then
				mirror(player)
			end
		end
		if player and pack.Starter then
			for _ = 1, pack.Starter.Rockets or 0 do
				if ctx.Stats and ctx.Stats.addRocketCredit then
					ctx.Stats.addRocketCredit(player)
				end
			end
			for _ = 1, pack.Starter.Revives or 0 do
				if ctx.Stats and ctx.Stats.addReviveCredit then
					ctx.Stats.addReviveCredit(player)
				end
			end
			-- (v145) a free Become Him night and a free Jumpscare Everyone
			for _ = 1, pack.Starter.Monster or 0 do
				if ctx.Stats and ctx.Stats.addMonsterCredit then
					ctx.Stats.addMonsterCredit(player)
				end
			end
			for _ = 1, pack.Starter.Pranks or 0 do
				if ctx.Stats and ctx.Stats.addPrankCredit then
					ctx.Stats.addPrankCredit(player)
				end
			end
			-- (v166) a free Weapon Roll, spun when your next night starts (WeaponService.nightStart); never where paid random
			-- items aren't allowed
			if not player:GetAttribute("RollRestricted") then
				for _ = 1, pack.Starter.Rolls or 0 do
					if ctx.Stats and ctx.Stats.addRollCredit then
						ctx.Stats.addRollCredit(player)
					end
				end
			end
		end
		if player then
			result(player, { Kind = "Pack", Coins = pack.Coins })
			if ctx.Telemetry and docs[userId] then
				ctx.Telemetry.coins(player, pack.Coins, docs[userId].Coins, "IAP", pack.Starter and "Starter" or ("Pack" .. pack.Coins))
			end
			ctx.Remotes.Notify:FireClient(player, pack.Starter and ("Starter Pack: +" .. pack.Coins .. " coins, a rocket, a revive, a free Become Him night, a free Jumpscare Everyone"
				.. ((pack.Starter.Rolls and not player:GetAttribute("RollRestricted")) and " and a free Weapon Roll (next night)" or "") .. ". Thank you!")
				or ("+" .. pack.Coins .. " coins. Thank you!"), "done")
		end
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

---------------------------------------------------------------------------
-- The lobby: titles over heads, trails behind feet
---------------------------------------------------------------------------
local function dressLobby(player: Player)
	if workspace:GetAttribute("Mode") ~= "Lobby" then
		return
	end
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not head or not root then
		return
	end
	-- the level, and the title
	local tag = head:FindFirstChild("TitleTag")
	local text = player:GetAttribute("TitleText")
	local level = tonumber(player:GetAttribute("Level"))
	if text or level then
		if not tag then
			tag = Instance.new("BillboardGui")
			tag.Name = "TitleTag"
			tag.Size = UDim2.fromOffset(200, 22)
			tag.StudsOffset = Vector3.new(0, head:FindFirstChild("SupporterTag") and 3.3 or 2.4, 0)
			tag.MaxDistance = 70
			tag.LightInfluence = 0
			local l = Instance.new("TextLabel")
			l.Name = "Text"
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundTransparency = 1
			l.Font = Enum.Font.GothamBold
			l.TextScaled = true
			l.TextStrokeTransparency = 0.35
			l.RichText = true
			l.Parent = tag
			tag.Parent = head
		end
		local l = tag:FindFirstChild("Text") :: TextLabel
		local lv = level and ("<font color=\"#ffdc8c\">LV " .. level .. "</font>") or ""
		l.Text = text and (lv .. (lv ~= "" and "  " or "") .. "« " .. text .. " »") or lv
		local c = player:GetAttribute("TitleColor")
		l.TextColor3 = typeof(c) == "Color3" and c or Color3.new(1, 1, 1)
	elseif tag then
		tag:Destroy()
	end
	-- the trail
	local trailId = player:GetAttribute("TrailId")
	local trail = root:FindFirstChild("CosmeticTrail")
	if trail then
		trail:Destroy()
		for _, n in { "TrailA", "TrailB" } do
			local a = root:FindFirstChild(n)
			if a then
				a:Destroy()
			end
		end
	end
	local def = trailId and Cat.cosmetic(trailId)
	if def then
		local a0 = Instance.new("Attachment")
		a0.Name = "TrailA"
		a0.Position = Vector3.new(0, 0.6, 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Name = "TrailB"
		a1.Position = Vector3.new(0, -1.6, 0)
		a1.Parent = root
		local t = Instance.new("Trail")
		t.Name = "CosmeticTrail"
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = 0.7
		t.LightEmission = 0.8
		t.FaceCamera = true
		t.Transparency = NumberSequence.new(0.2, 1)
		t.Color = ColorSequence.new(def.Color)
		if def.Rainbow then
			t.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 60)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 80, 255)),
			})
		end
		t.Parent = root
	end
end

---------------------------------------------------------------------------
local function load(player: Player)
	local userId = player.UserId
	docs[userId] = fresh()
	pending[userId] = freshPending()
	local fresh_ = false
	if store then
		local ok, data
		for attempt = 1, 3 do
			ok, data = pcall(function()
				return store:GetAsync("u" .. userId)
			end)
			if ok then
				break
			end
			task.wait(attempt)
		end
		if not ok then
			warn("[Economy] couldn't load " .. userId .. "; coins won't be saved this visit")
			mirror(player)
			return
		end
		docs[userId] = clean(data)
		fresh_ = data == nil
	else
		fresh_ = true
	end
	loaded[userId] = true
	local d = docs[userId]
	if fresh_ or not d.Welcomed then
		-- a welcome present for a brand-new player
		player:SetAttribute("FirstVisit", true) -- (JourneyService: a brand-new player)
		d.Welcomed = true
		Economy.addCoins(player, Cat.StartCoins, nil, "Onboarding", "Welcome")
	end
	Economy.checkLevel(player) -- (catch up: a level reached on another server, or levels new to the game)
	mirror(player)
	if ctx.Stats and ctx.Stats.recordEarned then
		ctx.Stats.recordEarned(player, d.Earned) -- (v126: onto the TOP LEVELS sign, earned before it existed)
	end
	-- (a crate flashlight colour can only be shown once we know it's yours)
	if ctx.Stats and ctx.Stats.refresh then
		ctx.Stats.refresh(player)
	end
end

function Economy.init(c)
	ctx = c
	ctx.Economy = Economy
	Cat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Economy"))
	Economy.Catalog = Cat
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("Economy_v1")
	end)
	store = ok and ds or nil
end

function Economy.start()
	-- (v166) paid random items' policy in every server (the lobby sells the Starter Pack, which holds a Weapon Roll)
	local function policy(p: Player)
		task.spawn(function()
			local ok, info = pcall(function()
				return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(p)
			end)
			if ok and type(info) == "table" and info.ArePaidRandomItemsRestricted then
				p:SetAttribute("RollRestricted", true)
			end
		end)
	end
	for _, p in Players:GetPlayers() do
		policy(p)
	end
	Players.PlayerAdded:Connect(policy)
	ctx.Remotes.Economy.OnServerEvent:Connect(function(player, action, arg)
		local now = os.clock()
		if lastAction[player] and now - lastAction[player] < 0.35 then
			return
		end
		lastAction[player] = now
		if action == "Buy" then
			Economy.buy(player, arg)
		elseif action == "Crate" then
			Economy.openCrate(player, arg)
		elseif action == "Equip" then
			Economy.equip(player, arg)
		elseif action == "Unequip" then
			Economy.unequip(player, arg)
		elseif action == "Daily" then
			Economy.claimDaily(player)
		elseif action == "Code" then
			Economy.redeem(player, arg)
		end
	end)
	local function added(player: Player)
		task.spawn(load, player)
		if workspace:GetAttribute("Mode") == "Lobby" then
			player.CharacterAdded:Connect(function()
				task.wait(0.6)
				dressLobby(player)
			end)
			for _, a in { "TitleText", "TitleColor", "TrailId", "Level" } do
				player:GetAttributeChangedSignal(a):Connect(function()
					dressLobby(player)
				end)
			end
		end
	end
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerAdded:Connect(added)
	Players.PlayerRemoving:Connect(function(p)
		local userId = p.UserId
		lastAction[p] = nil
		granted[p] = nil
		task.spawn(function()
			save(userId)
			docs[userId] = nil
			pending[userId] = nil
			loaded[userId] = nil
		end)
	end)
	game:BindToClose(function()
		if RunService:IsStudio() and not store then
			return
		end
		for _, p in Players:GetPlayers() do
			task.spawn(save, p.UserId)
		end
		task.wait(3)
	end)
	-- the day rolls over: the daily reward and the quests change for everyone online
	task.spawn(function()
		local day = Cat.day()
		while true do
			task.wait(30)
			if Cat.day() ~= day then
				day = Cat.day()
				for _, p in Players:GetPlayers() do
					mirror(p)
				end
			end
		end
	end)
end

Economy._docs = docs -- (tests)
Economy._pending = pending
Economy._save = save
Economy._merge = merge
Economy._clean = clean
Economy._load = load

return Economy
