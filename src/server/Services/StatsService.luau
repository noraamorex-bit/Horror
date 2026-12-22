--[[
	StatsService — what each player has done across nights, saved in a DataStore:
	nights played, nights escaped (walked out alive), and which endings they have seen.

	Loaded when a player joins (both the lobby and a game server) and mirrored into player
	attributes the UI reads: StatNights, StatEscapes, StatEndings, StatEndingTotal.
	Everything is best-effort: without DataStore access (Studio without API access) the numbers
	simply start at zero and nothing is saved.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local Stats = {}
local ctx
local store = nil
local board = nil -- OrderedDataStore: nights survived, for the lobby leaderboard
local fastBoard = nil -- OrderedDataStore: fastest win in seconds (lowest first; personal bests only since v126)
-- (v126, the owner: "Why is the leaderboard only till 6:00 there's so many people with that": no night can end before the
-- minimum night length, so every winner tied at the floor. The second sign ranks levels instead: XP = coins earned playing)
local endlessBoard = nil -- OrderedDataStore: longest ENDLESS run, seconds, highest first (v172)
local levelBoard = nil -- OrderedDataStore: coins earned playing (XP), highest first
local levelWritten: { [number]: { V: number, T: number } } = {}

-- (v117, the owner: no time floor on the board; only skip-to-the-blackout nights never count)
local function validBest(x: number?): number
	x = tonumber(x) or 0
	return if x > 0 then math.floor(x) else 0
end
local cache = {} -- userId -> { Nights, Escapes, Endings = { [kind] = true } }

local function fresh()
	return { Nights = 0, Escapes = 0, Endings = {}, Referrals = 0, Referred = false, Beam = "Classic", Best = 0, ReviveCredits = 0, MonsterCredits = 0, RocketCredits = 0, PrankCredits = 0, Tips = 0,
		WeaponPity = { E = 0, L = 0 }, Legend = nil, RollCredits = 0, Settings = { Music = 1, Sfx = 1, Shake = true, Voice = 1, Captions = false } }
end

--[[
	Invite rewards: bring friends, get flashlight colours, and (v121) coins: Config.Referral.Coins for
	you, kept in RefCoins until your next visit if you're away, and Welcome coins for them. A friend
	counts once, the first time they ever play: they joined from your invite (Roblox's
	ReferredByPlayerId, or LaunchData "ref:<userId>") or turned up in the same server as you (a
	Roblox friend) on their first visit. They get the first colour too.
]]
Stats.Beams = {
	{ Id = "Classic", Name = "Classic", Need = 0, Color = Color3.fromRGB(255, 244, 222) },
	{ Id = "Ember", Name = "Ember", Need = 1, Color = Color3.fromRGB(255, 140, 50) },
	{ Id = "Moonlight", Name = "Moonlight", Need = 3, Color = Color3.fromRGB(130, 175, 255) },
	{ Id = "Blood", Name = "Blood moon", Need = 5, Color = Color3.fromRGB(255, 45, 40) },
	-- game passes (ShopService): Supporter's gold, and Ghost with the colours pass
	{ Id = "Gold", Name = "Gold", Pass = "Supporter", Color = Color3.fromRGB(255, 196, 60) },
	{ Id = "Ghost", Name = "Ghost", Pass = "Colours", Color = Color3.fromRGB(120, 255, 185) },
}
-- and the colours that come out of crates (EconomyService: you own them)
do
	local Cat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Economy"))
	-- (and the earned ones, like Halloween's Pumpkin: also yours once owned)
	for _, list in { Cat.Cosmetics, Cat.Special } do
		for _, c in list do
			if c.Kind == "Beam" then
				table.insert(Stats.Beams, { Id = c.Id, Name = c.Name, Crate = true, Rainbow = c.Rainbow, Color = c.Color })
			end
		end
	end
end

local function beamUnlocked(d, id: string, player: Player?): boolean
	local colours = player ~= nil and player:GetAttribute("Pass_Colours") == true
	for _, b in Stats.Beams do
		if b.Id == id then
			if b.Crate then
				return player ~= nil and ctx.Economy ~= nil and ctx.Economy.owns(player, id)
			end
			if b.Pass then
				-- (each pass colour is its own: Gold is the supporters')
				return player ~= nil and (player:GetAttribute("Pass_" .. b.Pass) == true or player:GetAttribute("Pass_VIP") == true)
			end
			return colours or d.Referrals >= b.Need or (b.Need == 1 and d.Referred)
		end
	end
	return false
end

local function endingTotal(): number
	local n = 0
	for _ in ctx.Story.Endings do
		n += 1
	end
	return n
end

local function mirror(player: Player)
	local d = cache[player.UserId]
	if not d then
		return
	end
	local found = 0
	for _ in d.Endings do
		found += 1
	end
	player:SetAttribute("StatNights", d.Nights)
	player:SetAttribute("StatEscapes", d.Escapes)
	player:SetAttribute("StatEndings", found)
	player:SetAttribute("StatEndingTotal", endingTotal())
	local list = {}
	for k in d.Endings do
		table.insert(list, k)
	end
	table.sort(list)
	player:SetAttribute("StatEndingList", table.concat(list, ","))
	player:SetAttribute("StatReferrals", d.Referrals)
	player:SetAttribute("StatReferred", d.Referred)
	-- (the saved pick is kept even while it's locked: passes are checked a moment after joining,
	-- and a pass colour must not be wiped just because that check hasn't finished yet)
	local beam = beamUnlocked(d, d.Beam, player) and d.Beam or "Classic"
	player:SetAttribute("StatBeam", beam)
	player:SetAttribute("StatBest", d.Best > 0 and d.Best or nil)
	player:SetAttribute("StatTips", d.Tips)
	player:SetAttribute("StatEndless", (d.Endless or 0) > 0 and d.Endless or nil)
	player:SetAttribute("ReviveCredits", d.ReviveCredits > 0 and d.ReviveCredits or nil)
	player:SetAttribute("MonsterCredits", (d.MonsterCredits or 0) > 0 and d.MonsterCredits or nil)
	player:SetAttribute("RocketCredits", (d.RocketCredits or 0) > 0 and d.RocketCredits or nil)
	player:SetAttribute("PrankCredits", (d.PrankCredits or 0) > 0 and d.PrankCredits or nil)
	-- (v161) the Weapon Roll's guarantees, for its panel ("Epic or better in 3 · Legendary in 41")
	local wp = d.WeaponPity or { E = 0, L = 0 }
	player:SetAttribute("RollsSinceEpic", wp.E)
	player:SetAttribute("RollsSinceLegendary", wp.L)
	player:SetAttribute("RollCredits", (d.RollCredits or 0) > 0 and d.RollCredits or nil)
	player:SetAttribute("SetMusic", d.Settings.Music)
	player:SetAttribute("SetSfx", d.Settings.Sfx)
	player:SetAttribute("SetShake", d.Settings.Shake)
	player:SetAttribute("SetVoice", d.Settings.Voice or 1)
	player:SetAttribute("SetCaptions", d.Settings.Captions == true)
	for _, b in Stats.Beams do
		if b.Id == beam then
			player:SetAttribute("StatBeamColor", b.Color)
			player:SetAttribute("StatBeamRainbow", b.Rainbow or nil)
		end
	end
end

local checkReferral: (Player) -> () -- below: needs save()
local claimRefCoins: (Player) -> () -- below

local function load(player: Player)
	cache[player.UserId] = fresh()
	if store then
		local ok, data = pcall(function()
			return store:GetAsync("u" .. player.UserId)
		end)
		if ok and type(data) == "table" then
			local d = fresh()
			d.Nights = tonumber(data.Nights) or 0
			d.Escapes = tonumber(data.Escapes) or 0
			d.Referrals = tonumber(data.Referrals) or 0
			d.Referred = data.Referred == true
			d.Beam = type(data.Beam) == "string" and data.Beam or "Classic"
			d.Best = validBest(data.Best)
			d.Endless = math.max(0, math.floor(tonumber(data.Endless) or 0))
			d.ReviveCredits = math.max(0, math.floor(tonumber(data.ReviveCredits) or 0))
			d.MonsterCredits = math.max(0, math.floor(tonumber(data.MonsterCredits) or 0))
			d.RocketCredits = math.max(0, math.floor(tonumber(data.RocketCredits) or 0))
			d.PrankCredits = math.max(0, math.floor(tonumber(data.PrankCredits) or 0))
			local wp = type(data.WeaponPity) == "table" and data.WeaponPity or {}
			d.WeaponPity = { E = math.max(0, math.floor(tonumber(wp.E) or 0)), L = math.max(0, math.floor(tonumber(wp.L) or 0)) }
			if type(data.Legend) == "table" and type(data.Legend.Kind) == "string" and (tonumber(data.Legend.Left) or 0) > 0 then
				d.Legend = { Kind = data.Legend.Kind, Left = math.floor(tonumber(data.Legend.Left) or 0) }
			end
			d.RollCredits = math.max(0, math.floor(tonumber(data.RollCredits) or 0))
			d.Tips = math.max(0, math.floor(tonumber(data.Tips) or 0))
			local set = type(data.Settings) == "table" and data.Settings or {}
			d.Settings = {
				Music = math.clamp(tonumber(set.Music) or 1, 0, 1),
				Sfx = math.clamp(tonumber(set.Sfx) or 1, 0, 1),
				Shake = set.Shake ~= false,
				Voice = math.clamp(tonumber(set.Voice) or 1, 0, 1), -- (v106: text-to-speech voices)
				Captions = set.Captions == true, -- (v139: sound captions, off unless turned on)
			}
			for k, v in (type(data.Endings) == "table" and data.Endings or {}) do
				if v then
					d.Endings[k] = true
				end
			end
			cache[player.UserId] = d
			if (tonumber(data.RefCoins) or 0) > 0 then
				task.spawn(claimRefCoins, player)
			end
		end
	end
	mirror(player)
	task.spawn(checkReferral, player)
end

local function save(userId: number)
	local d = cache[userId]
	if not store or not d then
		return
	end
	task.spawn(function()
		pcall(function()
			store:UpdateAsync("u" .. userId, function(old)
				-- merge with whatever is saved (another server may have written meanwhile)
				old = type(old) == "table" and old or {}
				local endings = type(old.Endings) == "table" and old.Endings or {}
				for k in d.Endings do
					endings[k] = true
				end
				-- (invites and the chosen beam ride along: a save must never wipe them)
				return {
					Nights = math.max(tonumber(old.Nights) or 0, d.Nights),
					Escapes = math.max(tonumber(old.Escapes) or 0, d.Escapes),
					Endings = endings,
					Referrals = math.max(tonumber(old.Referrals) or 0, d.Referrals),
					Referred = old.Referred == true or d.Referred,
					Beam = d.Beam,
					Best = (function()
						local a, b = validBest(old.Best), validBest(d.Best)
						if a > 0 and b > 0 then
							return math.min(a, b)
						end
						return math.max(a, b)
					end)(),
					Endless = math.max(tonumber(old.Endless) or 0, d.Endless or 0),
					Settings = d.Settings,
					ReviveCredits = d.ReviveCredits,
					MonsterCredits = d.MonsterCredits,
					RocketCredits = d.RocketCredits,
					PrankCredits = d.PrankCredits, -- (v161: the Starter Pack's free scare was never saved: lost on leaving)
					WeaponPity = d.WeaponPity,
					Legend = d.Legend,
					RollCredits = d.RollCredits,
					Tips = math.max(tonumber(old.Tips) or 0, d.Tips),
					RefCoins = tonumber(old.RefCoins), -- (v121: kept for whoever invited, claimed on their next visit)
				}
			end)
		end)
	end)
end

-- (v121) coins for an invite, once their coins are loaded (EconomyService)
local function payCoins(player: Player, n: number, sku: string): boolean
	local t0 = os.clock()
	while Players:GetPlayerByUserId(player.UserId) and os.clock() - t0 < 30 do
		if ctx.Economy and ctx.Economy.ready(player) then
			return ctx.Economy.addCoins(player, n, false, "Onboarding", sku)
		end
		task.wait(0.5)
	end
	return false
end

-- friends you brought while you were away: their coins are kept in RefCoins until you're back
claimRefCoins = function(player: Player)
	if not store then
		return
	end
	local t0 = os.clock()
	while not (ctx.Economy and ctx.Economy.ready(player)) do
		if os.clock() - t0 > 30 or not Players:GetPlayerByUserId(player.UserId) then
			return
		end
		task.wait(0.5)
	end
	local owed = 0
	local ok = pcall(function()
		store:UpdateAsync("u" .. player.UserId, function(old)
			if type(old) ~= "table" then
				return nil
			end
			owed = math.max(0, math.floor(tonumber(old.RefCoins) or 0))
			old.RefCoins = nil
			return old
		end)
	end)
	if ok and owed > 0 and ctx.Economy.addCoins(player, owed, false, "Onboarding", "Referral") then
		ctx.Remotes.Notify:FireClient(player, "Friends you invited came while you were away: +" .. owed .. " coins", "done")
	end
end

-- credit whoever brought this brand-new player
local function creditReferrer(referrerId: number, newcomer: Player)
	local coins = (ctx.Config and ctx.Config.Referral and ctx.Config.Referral.Coins) or 0
	local online = Players:GetPlayerByUserId(referrerId)
	if online and cache[referrerId] then
		local d = cache[referrerId]
		local before = d.Referrals
		d.Referrals += 1
		mirror(online)
		save(referrerId)
		local paid = coins > 0 and payCoins(online, coins, "Referral")
		local text = newcomer.DisplayName .. " joined you" .. (paid and (": +" .. coins .. " coins") or "") .. "."
		for _, b in Stats.Beams do
			if b.Need and before < b.Need and d.Referrals >= b.Need then
				ctx.Remotes.Notify:FireClient(online, text .. " Flashlight colour unlocked: " .. b.Name, "done")
				return
			end
		end
		ctx.Remotes.Notify:FireClient(online, text .. " Friends brought: " .. d.Referrals, paid and "done" or "info")
	elseif store then
		task.spawn(pcall, function()
			store:UpdateAsync("u" .. referrerId, function(old)
				old = type(old) == "table" and old or {}
				old.Referrals = (tonumber(old.Referrals) or 0) + 1
				old.RefCoins = (tonumber(old.RefCoins) or 0) + coins
				return old
			end)
		end)
	end
end

checkReferral = function(player: Player)
	-- only on arrival in the lobby (where invites and friends land), so moving on to a game
	-- server can never count the same friend twice
	local t0 = os.clock()
	while workspace:GetAttribute("Mode") == nil and os.clock() - t0 < 5 do
		task.wait(0.2)
	end
	if workspace:GetAttribute("Mode") ~= "Lobby" then
		return
	end
	local d = cache[player.UserId]
	if not d or d.Referred or d.Nights > 0 then
		return
	end
	local referrer: number? = nil
	local okJoin, join = pcall(function()
		return player:GetJoinData()
	end)
	local launch = okJoin and type(join) == "table" and join.LaunchData
	if type(launch) == "string" then
		local id = tonumber(string.match(launch, "^ref:(%d+)$"))
		if id and id ~= player.UserId then
			referrer = id
		end
	end
	-- (v121) Roblox's own: they came from someone's invite (lobby invites carry no LaunchData, and a
	-- night invite's is the house's code)
	local by = okJoin and type(join) == "table" and tonumber(join.ReferredByPlayerId)
	if not referrer and by and by > 0 and by ~= player.UserId then
		referrer = by
	end
	if not referrer then
		for _, other in Players:GetPlayers() do
			if other ~= player then
				local okF, isFriend = pcall(function()
					return player:IsFriendsWith(other.UserId)
				end)
				if okF and isFriend then
					referrer = other.UserId
					break
				end
			end
		end
	end
	if not referrer then
		return
	end
	d.Referred = true
	mirror(player)
	save(player.UserId)
	local welcome = (ctx.Config and ctx.Config.Referral and ctx.Config.Referral.Welcome) or 0
	creditReferrer(referrer, player)
	local paid = welcome > 0 and payCoins(player, welcome, "Referred")
	ctx.Remotes.Notify:FireClient(player, "A friend brought you here" .. (paid and (": +" .. welcome .. " coins") or "") .. ". Flashlight colour unlocked: Ember", "done")
end

-- pick a flashlight colour you've unlocked
function Stats.setBeam(player: Player, id: string)
	local d = cache[player.UserId]
	if not d or type(id) ~= "string" or not beamUnlocked(d, id, player) then
		return
	end
	d.Beam = id
	mirror(player)
	save(player.UserId)
end

-- the settings panel: music and sound volume (0-1), camera shake. Saved a few seconds after the
-- last change, so dragging through the options doesn't spam the DataStore.
local settingsSave: { [number]: boolean } = {}
function Stats.setSettings(player: Player, music: any, sfx: any, shake: any, voice: any, captions: any)
	local d = cache[player.UserId]
	if not d or type(music) ~= "number" or type(sfx) ~= "number" or type(shake) ~= "boolean" then
		return
	end
	if music ~= music or sfx ~= sfx then -- NaN
		return
	end
	local v = (type(voice) == "number" and voice == voice) and math.clamp(voice, 0, 1) or (d.Settings.Voice or 1)
	local cap = if type(captions) == "boolean" then captions else (d.Settings.Captions == true)
	d.Settings = { Music = math.clamp(music, 0, 1), Sfx = math.clamp(sfx, 0, 1), Shake = shake, Voice = v, Captions = cap }
	mirror(player)
	local userId = player.UserId
	if not settingsSave[userId] then
		settingsSave[userId] = true
		task.delay(4, function()
			settingsSave[userId] = nil
			save(userId)
		end)
	end
end

-- passes changed (ShopService): re-check what's unlocked and update the attributes
function Stats.refresh(player: Player)
	mirror(player)
end

function Stats.beamColor(player: Player): Color3
	local id = player:GetAttribute("StatBeam")
	for _, b in Stats.Beams do
		if b.Id == id then
			return b.Color
		end
	end
	return Stats.Beams[1].Color
end

-- A win (escaped, or still standing at a good ending) took this many seconds. Keeps the
-- player's best and puts it on the fastest-wins board. Returns true for a new personal best.
-- the owner (Config.Admins, and the experience's creator) never appears on the public boards
local function offBoards(userId: number): boolean
	if ctx and ctx.Config and table.find(ctx.Config.Admins or {}, userId) then
		return true
	end
	-- (v163) the owner's testers too: their nights use god mode and free coins
	if ctx and ctx.Testers and ctx.Testers.isId(userId) then
		return true
	end
	return game.CreatorType == Enum.CreatorType.User and game.CreatorId ~= 0 and userId == game.CreatorId
end
Stats.offBoards = offBoards

function Stats.recordWin(player: Player, seconds: number): boolean
	local d = cache[player.UserId]
	seconds = math.floor(seconds)
	if not d or seconds <= 0 or (ctx.Config and ctx.Config.Debug) or (ctx.Admin and ctx.Admin.uncredited(player)) then
		return false
	end
	-- (a night that started at the blackout isn't a night: no time on the board, no personal best)
	if ctx.Director and ctx.Director.isSkipping and ctx.Director.isSkipping() then
		return false
	end
	if d.Best > 0 and seconds >= d.Best then
		return false
	end
	d.Best = seconds
	mirror(player)
	save(player.UserId)
	if fastBoard and not offBoards(player.UserId) then
		local userId = player.UserId
		task.spawn(function()
			pcall(function()
				fastBoard:UpdateAsync("u" .. userId, function(old)
					old = tonumber(old)
					if old and old > 0 and old <= seconds then
						return nil -- (keep the faster time already there)
					end
					return seconds
				end)
			end)
		end)
	end
	return true
end

-- (v172) ENDLESS: how long they lasted. Their record, and the lobby's board. True for a new record
function Stats.recordEndless(player: Player, seconds: number): boolean
	local d = cache[player.UserId]
	seconds = math.floor(tonumber(seconds) or 0)
	if not d or seconds <= 0 or (ctx.Config and ctx.Config.Debug) or (ctx.Admin and ctx.Admin.uncredited(player)) then
		return false
	end
	if seconds <= (d.Endless or 0) then
		return false
	end
	d.Endless = seconds
	mirror(player)
	save(player.UserId)
	if endlessBoard and not offBoards(player.UserId) then
		local userId = player.UserId
		task.spawn(function()
			pcall(function()
				endlessBoard:UpdateAsync("u" .. userId, function(old)
					old = tonumber(old)
					if old and old >= seconds then
						return nil
					end
					return seconds
				end)
			end)
		end)
	end
	return true
end

-- (v126) the TOP LEVELS sign: a player's lifetime XP (coins earned playing). Written at most every 30 s
-- per player, and only when it grew; never for the owner or a night the admin panel was used on
function Stats.recordEarned(player: Player, earned: number)
	earned = math.floor(tonumber(earned) or 0)
	if not levelBoard or earned <= 0 or offBoards(player.UserId) or (ctx.Config and ctx.Config.Debug) then
		return
	end
	if ctx.Admin and ctx.Admin.uncredited and ctx.Admin.uncredited(player) then
		return
	end
	local last = levelWritten[player.UserId]
	if last and (earned <= last.V or os.clock() - last.T < 30) then
		return
	end
	levelWritten[player.UserId] = { V = earned, T = os.clock() }
	local userId = player.UserId
	task.spawn(function()
		pcall(function()
			levelBoard:UpdateAsync("u" .. userId, function(old)
				old = tonumber(old)
				if old and old >= earned then
					return nil
				end
				return earned
			end)
		end)
	end)
end

-- the "how he hunts" tips: shown again whenever they change (Story.SurvivalTipsVersion)
function Stats.markTips(player: Player, version: number)
	local d = cache[player.UserId]
	if not d or d.Tips >= version then
		return
	end
	d.Tips = version
	mirror(player)
	save(player.UserId)
end

-- Revives bought when they couldn't be used (the night was already over, or you were in the
-- lobby): kept, and offered the next time you die.
function Stats.addReviveCredit(player: Player): boolean
	local d = cache[player.UserId]
	if not d then
		return false
	end
	d.ReviveCredits += 1
	mirror(player)
	save(player.UserId)
	return true
end

-- "Become him" bought when it couldn't be used (someone else already was): kept for a later night
function Stats.addMonsterCredit(player: Player): boolean
	local d = cache[player.UserId]
	if not d then
		return false
	end
	d.MonsterCredits = (d.MonsterCredits or 0) + 1
	mirror(player)
	save(player.UserId)
	return true
end

function Stats.spendMonsterCredit(player: Player): boolean
	local d = cache[player.UserId]
	if not d or (d.MonsterCredits or 0) <= 0 then
		return false
	end
	d.MonsterCredits -= 1
	mirror(player)
	save(player.UserId)
	return true
end

-- (v145) a free "Jumpscare Everyone" (the Starter Pack's): used from the same 😱 button, no purchase window
function Stats.addPrankCredit(player: Player): boolean
	local d = cache[player.UserId]
	if not d then
		return false
	end
	d.PrankCredits = (d.PrankCredits or 0) + 1
	mirror(player)
	save(player.UserId)
	return true
end

function Stats.spendPrankCredit(player: Player): boolean
	local d = cache[player.UserId]
	if not d or (d.PrankCredits or 0) <= 0 then
		return false
	end
	d.PrankCredits -= 1
	mirror(player)
	save(player.UserId)
	return true
end

-- (v161) the Weapon Roll's state: rolls since an Epic-or-better / a Legendary (the guarantees), the Legendary that comes back
-- for more nights, and rolls bought when they couldn't be used (rolled at the start of the next night)
function Stats.weaponPity(player: Player): { E: number, L: number }?
	local d = cache[player.UserId]
	return d and (d.WeaponPity or { E = 0, L = 0 }) or nil
end

function Stats.setWeaponPity(player: Player, e: number, l: number)
	local d = cache[player.UserId]
	if not d then
		return
	end
	d.WeaponPity = { E = e, L = l }
	mirror(player)
	save(player.UserId)
end

function Stats.setLegend(player: Player, kind: string?, left: number?)
	local d = cache[player.UserId]
	if not d then
		return
	end
	d.Legend = (kind and (left or 0) > 0) and { Kind = kind, Left = left } or nil
	save(player.UserId)
end

-- the Legendary's next night, if one's left: its kind (and one fewer left)
function Stats.takeLegendNight(player: Player): string?
	local d = cache[player.UserId]
	local L = d and d.Legend
	if not L or (L.Left or 0) <= 0 then
		return nil
	end
	L.Left -= 1
	local kind = L.Kind
	if L.Left <= 0 then
		d.Legend = nil
	end
	save(player.UserId)
	return kind
end

function Stats.addRollCredit(player: Player): boolean
	local d = cache[player.UserId]
	if not d then
		return false
	end
	d.RollCredits = (d.RollCredits or 0) + 1
	player:SetAttribute("RollCredits", d.RollCredits)
	save(player.UserId)
	return true
end

function Stats.spendRollCredits(player: Player): number
	local d = cache[player.UserId]
	local n = d and (d.RollCredits or 0) or 0
	if n > 0 then
		d.RollCredits = 0
		player:SetAttribute("RollCredits", 0)
		save(player.UserId)
	end
	return n
end

-- "Rocket (tonight)" bought when it couldn't be used (the night was over): it comes with your next night
function Stats.addRocketCredit(player: Player): boolean
	local d = cache[player.UserId]
	if not d then
		return false
	end
	d.RocketCredits = (d.RocketCredits or 0) + 1
	mirror(player)
	save(player.UserId)
	return true
end

-- all of them at once, as rockets for tonight (PlayerState.assignRoles)
function Stats.spendRocketCredits(player: Player): number
	local d = cache[player.UserId]
	local n = d and (d.RocketCredits or 0) or 0
	if n <= 0 then
		return 0
	end
	d.RocketCredits = 0
	mirror(player)
	save(player.UserId)
	return n
end

function Stats.spendReviveCredit(player: Player): boolean
	local d = cache[player.UserId]
	if not d or d.ReviveCredits <= 0 then
		return false
	end
	d.ReviveCredits -= 1
	mirror(player)
	save(player.UserId)
	return true
end

-- A night ended for these players. Returns { [userId] = true } for everyone who saw this ending
-- for the first time.
-- Out of the night early (escaped in the car or next door, or caught a second time) while friends
-- are still inside: the night counts for them now, so it still counts if they leave before the
-- others finish (NightCounted: the ending below won't count it twice).
function Stats.recordOut(player: Player, escaped: boolean)
	local d = cache[player.UserId]
	if not d or player:GetAttribute("NightCounted") or (ctx.Admin and ctx.Admin.uncredited(player)) then
		return
	end
	player:SetAttribute("NightCounted", true)
	d.Nights += 1
	if escaped then
		d.Escapes += 1
	end
	mirror(player)
	save(player.UserId)
	if escaped and board and not offBoards(player.UserId) then
		local userId, value = player.UserId, d.Escapes
		task.spawn(function()
			pcall(function()
				board:SetAsync("u" .. userId, value)
			end)
		end)
	end
end

function Stats.recordNight(players: { Player }, kind: string)
	local firsts = {}
	for _, p in players do
		local d = cache[p.UserId]
		if d then
			if not p:GetAttribute("NightCounted") then
				d.Nights += 1
				if p:GetAttribute("Escaped") or (not p:GetAttribute("Captured") and not (ctx.Story.Endings[kind] and ctx.Story.Endings[kind].Bad)) then
					d.Escapes += 1
				end
			end
			p:SetAttribute("NightCounted", nil)
			if not d.Endings[kind] then
				d.Endings[kind] = true
				firsts[p.UserId] = true
			end
			mirror(p)
			save(p.UserId)
			-- the lobby's "secret ending found by N players" (each player counted once, the owner never)
			if firsts[p.UserId] and kind == "NotYourFamily" and not offBoards(p.UserId) then
				Stats.bumpGlobal("SecretFound")
			end
			if board and not offBoards(p.UserId) then
				local userId, value = p.UserId, d.Escapes
				task.spawn(function()
					pcall(function()
						board:SetAsync("u" .. userId, value)
					end)
				end)
			end
		end
	end
	return firsts
end

-- game-wide counters (DataStore Global_v1): bump one, or read it (cached for a minute)
local globalStore: any = nil
local globalCache: { [string]: { V: number, T: number } } = {}
function Stats.bumpGlobal(key: string, n: number?)
	if not globalStore then
		return
	end
	task.spawn(function()
		pcall(function()
			globalStore:IncrementAsync(key, n or 1)
		end)
	end)
end
function Stats.global(key: string): number?
	local c = globalCache[key]
	if c and os.clock() - c.T < 60 then
		return c.V
	end
	if not globalStore then
		return nil
	end
	local ok, v = pcall(function()
		return globalStore:GetAsync(key)
	end)
	if ok then
		globalCache[key] = { V = tonumber(v) or 0, T = os.clock() }
		return tonumber(v) or 0
	end
	return c and c.V or nil
end

function Stats.init(c)
	ctx = c
	ctx.Stats = Stats
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("PlayerStats_v1")
	end)
	store = ok and ds or nil
	local ok2, ods = pcall(function()
		return DataStoreService:GetOrderedDataStore("NightsSurvived_v1")
	end)
	board = ok2 and ods or nil
	local ok3, fds = pcall(function()
		return DataStoreService:GetOrderedDataStore("FastestWin_v1")
	end)
	fastBoard = ok3 and fds or nil
	local ok5, lds = pcall(function()
		return DataStoreService:GetOrderedDataStore("TopEarned_v1")
	end)
	levelBoard = ok5 and lds or nil
	local ok6, eds = pcall(function()
		return DataStoreService:GetOrderedDataStore("Endless_v1")
	end)
	endlessBoard = ok6 and eds or nil
	local ok4, gds = pcall(function()
		return DataStoreService:GetDataStore("Global_v1")
	end)
	globalStore = ok4 and gds or nil
	-- (take the owner off the boards if an earlier version put them there)
	task.spawn(function()
		local ids = table.clone(ctx.Config and ctx.Config.Admins or {})
		if game.CreatorType == Enum.CreatorType.User and game.CreatorId ~= 0 then
			table.insert(ids, game.CreatorId)
		end
		for _, id in ids do
			for _, b in { board, fastBoard } do
				if b then
					pcall(function()
						b:RemoveAsync("u" .. id)
					end)
				end
			end
		end
	end)
end

-- the top survivors (or, with "Level", the most XP; "Fastest", the fastest wins), for the lobby signs: { { Name, Value } }
local names: { [number]: string } = {}
function Stats.top(n: number, which: string?)
	local out = {}
	local fastest = which == "Fastest"
	local store_ = if fastest then fastBoard elseif which == "Level" then levelBoard elseif which == "Endless" then endlessBoard else board
	if not store_ then
		return out
	end
	local ok, pages = pcall(function()
		return store_:GetSortedAsync(fastest, n + 4, if fastest then 1 else nil)
	end)
	if not ok or not pages then
		return out
	end
	for _, entry in pages:GetCurrentPage() do
		local userId = tonumber(string.sub(entry.key, 2))
		if #out >= n or (userId and offBoards(userId)) then
			continue
		end
		local name = userId and names[userId] or "?"
		if userId and not names[userId] then
			local okName, n2 = pcall(function()
				return Players:GetNameFromUserIdAsync(userId)
			end)
			if okName and n2 then
				name = n2
				names[userId] = n2
			end
		end
		table.insert(out, { Name = name, Value = entry.value })
	end
	return out
end

-- The server's player list (Roblox's own, top right in the lobby): each player's level and nights
-- survived. (The owner is left off every board: no stats for them.)
local function leaderstats(p: Player)
	if offBoards(p.UserId) or p:FindFirstChild("leaderstats") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local lv = Instance.new("IntValue")
	lv.Name = "Level"
	lv.Parent = folder
	local survived = Instance.new("IntValue")
	survived.Name = "Survived"
	survived.Parent = folder
	local function sync()
		lv.Value = tonumber(p:GetAttribute("Level")) or 1
		survived.Value = tonumber(p:GetAttribute("StatEscapes")) or 0
	end
	sync()
	p:GetAttributeChangedSignal("Level"):Connect(sync)
	p:GetAttributeChangedSignal("StatEscapes"):Connect(sync)
	folder.Parent = p
end
Stats._leaderstats = leaderstats -- (tests)

function Stats.start()
	if ctx.Remotes then
		ctx.Remotes.SetBeam.OnServerEvent:Connect(function(player, id)
			Stats.setBeam(player, id)
		end)
		ctx.Remotes.SaveSettings.OnServerEvent:Connect(function(player, music, sfx, shake, voice, captions)
			Stats.setSettings(player, music, sfx, shake, voice, captions)
		end)
	end
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
		leaderstats(p)
	end
	Players.PlayerAdded:Connect(load)
	Players.PlayerAdded:Connect(leaderstats)
	-- the rainbow beam cycles through the colours
	task.spawn(function()
		local Cat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Economy"))
		while true do
			task.wait(0.25)
			for _, p in Players:GetPlayers() do
				if p:GetAttribute("StatBeamRainbow") then
					p:SetAttribute("StatBeamColor", Cat.rainbow(os.clock()))
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		if settingsSave[p.UserId] then
			settingsSave[p.UserId] = nil
			save(p.UserId) -- (a settings change still waiting to be saved)
		end
		cache[p.UserId] = nil
	end)
end

return Stats
