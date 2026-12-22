-- community_test (v175): the owner's Roblox community (CommunityService + EconomyService's saved part). Members are never asked
-- and get the coins once, ever; others are asked at most every AskEvery, AskMax times in all; "I joined" from the client pays
-- nothing unless Roblox says so; Roblox not answering: nothing shown; the asks survive a save and another server's save.
local H = require("./env")
local R = H.roblox
local T = 1000
H.clock = function() return T end

local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in v do t[k] = copy(x) end
	return t
end
local saved = {}
local fakeStore = {
	GetAsync = function(_, key) return copy(saved[key]) end,
	UpdateAsync = function(_, key, fn)
		local new = fn(copy(saved[key]))
		if new ~= nil then saved[key] = copy(new) end
		return copy(saved[key])
	end,
}
H.services.DataStoreService = { GetDataStore = function() return fakeStore end, GetOrderedDataStore = function() return nil end }

local ok, err = pcall(function()
	local inIt: { [number]: boolean } = {}
	local ctx: any = { Config = H.load("RS/Shared/Config"), Story = H.load("RS/Shared/Story") }
	local id = ctx.Config.Community.Id
	assert(id > 0, "a community to join")
	H.services.GroupService = { GetGroupsAsync = function(_, userId) return inIt[userId] and { { Id = 5 }, { Id = id } } or { { Id = 5 } } end }
	local sent = {}
	ctx.Remotes = setmetatable({}, { __index = function(t, k)
		local r = { FireClient = function(_, p, a) table.insert(sent, { k, p, a }) end, FireAllClients = function() end, OnServerEvent = H.signal() }
		rawset(t, k, r)
		return r
	end })
	ctx.Stats = { addReviveCredit = function() return true end, refresh = function() end, setBeam = function() end }
	local E = H.load("Server/Services/EconomyService")
	E.init(ctx)
	local C = H.load("Server/Services/CommunityService")
	C.init(ctx)
	local down = false
	local function join(userId: number)
		local p = H.wrap(R.Instance.new("Player"))
		rawset(p, "UserId", userId)
		rawset(p, "Parent", H.workspaceRoot)
		rawset(p, "IsInGroupAsync", function(_, g) if down then error("503") end return g == id and inIt[userId] == true end)
		H.services.Players.GetPlayerByUserId = function() return p end
		E._load(p)
		return p
	end
	C.start()
	local fire = function(p, what) ctx.Remotes.Community.OnServerEvent:Fire(p, what) end
	local START, COINS = E.Catalog.StartCoins, ctx.Config.Community.Coins

	-- a member (joined on the website): the coins once, never asked
	inIt[1] = true
	local a = join(1)
	C.check(a)
	assert(a:GetAttribute("InCommunity") == true and a:GetAttribute("CommunityAsk") == nil, "a member isn't asked")
	assert(E.coins(a) == START + COINS, "the thank-you, got " .. E.coins(a))
	E._save(1)
	a = join(1)
	C.check(a)
	assert(E.coins(a) == START + COINS, "once, ever")
	print("member ok")

	-- not in it: asked; not again until AskEvery has passed; the client's word alone pays nothing
	local b = join(2)
	C.check(b)
	assert(b:GetAttribute("InCommunity") == false and b:GetAttribute("CommunityAsk") == true, "due an ask")
	fire(b, "Asked")
	fire(b, "Asked")
	assert(b:GetAttribute("CommunityAsk") == nil, "asked")
	fire(b, "Joined")
	assert(b:GetAttribute("InCommunity") == false and E.coins(b) == START, "says so, but isn't: nothing")
	E._save(2)
	assert(saved.u2.Comm.N == 1 and saved.u2.Comm.At > 0, "the ask is saved, once")
	b = join(2)
	C.check(b)
	assert(b:GetAttribute("InCommunity") == false and b:GetAttribute("CommunityAsk") == nil, "not again so soon")
	-- (a save from another server with an older copy doesn't lose it)
	saved.u2.Comm = { At = 0, N = 0 }
	E._save(2)
	assert(saved.u2.Comm.N == 1, "kept through another server's save")
	saved.u2.Comm = { At = os.time() - ctx.Config.Community.AskEvery - 5, N = 3 }
	b = join(2)
	C.check(b)
	assert(b:GetAttribute("CommunityAsk") == true, "days later: again")
	saved.u2.Comm.N = ctx.Config.Community.AskMax
	b = join(2)
	C.check(b)
	assert(b:GetAttribute("CommunityAsk") == nil, "and after AskMax, never")
	print("asks ok")

	-- joins in the window: checked, thanked, told; leaving and joining again pays nothing
	inIt[2] = true
	T += 60
	fire(b, "Joined")
	assert(b:GetAttribute("InCommunity") == true and E.coins(b) == START + COINS, "joined: thanked")
	assert(sent[#sent][1] == "Community" and sent[#sent][3] == COINS, "and told")
	E._save(2)
	inIt[2] = false
	b = join(2)
	C.check(b)
	inIt[2] = true
	T += 60
	fire(b, "Joined")
	assert(E.coins(b) == START + COINS, "left and came back: no second thank-you")
	print("joined ok")

	-- Roblox doesn't answer: nothing is shown
	down = true
	local c = join(3)
	C.check(c)
	assert(c:GetAttribute("InCommunity") == nil and c:GetAttribute("CommunityAsk") == nil, "no answer: nothing shown")
	print("community_test PASSED")
end)
if not ok then print("community_test FAIL: " .. tostring(err)) end
