-- newyear_test (v183): New Year's Eve (Economy.NewYear). The evening's clock runs up to 11:59 and waits there; the lights go on the
-- countdown's last second (the cutscene carries Count), the clock says midnight, workspace.Midnight is on (the client's fireworks), he
-- wishes everyone a happy new year from downstairs before anybody thinks a word; his lines for the night; the title. A new night
-- starts the evening again. Outside those days: the old clock, the old cutscene, none of it.
local H = require("./env")
local Enum = H.roblox.Enum
local T = 1000
H.clock = function() return T end
H.schedule = true
function H.flush(sec) for _ = 1, math.ceil(sec / 0.1) do T += 0.1; H.runDue() end end
local function setup()
	local ctx: any = {}
	ctx.Config = H.load("RS/Shared/Config")
	ctx.Rooms = H.load("RS/Shared/Rooms")
	ctx.Sounds = H.load("RS/Shared/Sounds")
	ctx.Story = H.load("RS/Shared/Story")
	ctx.Util = H.load("RS/Shared/Util")
	ctx.Builder = H.load("Server/World/Builder")
	ctx.Layout = H.load("Server/World/Layout")
	local fired = {}
	ctx.Remotes = setmetatable({}, { __index = function(t, k)
		local r = { FireClient = function(_, p, a) table.insert(fired, { k, p, a }) end, FireAllClients = function(_, a) table.insert(fired, { k, nil, a }) end, OnServerEvent = H.signal() }
		rawset(t, k, r)
		return r
	end })
	local ORDER = { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "PlayerState=PlayerStateService", "Hiding=HidingService", "Capture=CaptureService", "Objectives=ObjectiveService", "Dialogue=DialogueService", "Phone=PhoneService", "Escape=EscapeService", "Chat=ChatService", "Ending=EndingService", "Revive=ReviveService", "Admin=AdminService", "Cutscene=CutsceneService" }
	local names = {}
	for _, name in ORDER do
		local key, file = name:match("(%w+)=(%w+)")
		ctx[key] = H.load("Server/Services/" .. file)
		table.insert(names, key)
	end
	ctx.Winter = H.load("Server/Services/WinterService")
	ctx.World = H.load("Server/World/World")
	ctx.Director = H.load("Server/Director/Director")
	ctx.Intruder = H.load("Server/Intruder/Intruder")
	for _, k in { "Winter", "World", "Director", "Intruder" } do table.insert(names, k) end
	for _, k in names do if ctx[k].init then ctx[k].init(ctx) end end
	ctx.World.build()
	ctx.restart = function() end
	for _, k in names do if ctx[k].start then ctx[k].start() end end
	return ctx, fired
end
local function mkPlayer(name, id)
	local roblox = H.roblox
	local p = H.wrap(roblox.Instance.new("Player"))
	p.Name = name
	rawset(p, "UserId", id)
	local char = H.Instance.new("Model")
	local rootPart = H.Instance.new("Part", char)
	rootPart.Name = "HumanoidRootPart"
	local hum = H.Instance.new("Humanoid", char)
	hum.Health = 100
	rawset(p, "Character", char)
	rawset(p, "Parent", H.workspaceRoot)
	p:SetAttribute("InGame", true)
	return p
end
local function kinds(fired, kind)
	local out = {}
	for _, f in fired do if f[1] == kind then table.insert(out, f) end end
	return out
end
local function receipt(ctx, p, n)
	local MS = H.services.MarketplaceService
	return ctx.Revive.onReceipt({ PlayerId = p.UserId, ProductId = ctx.Config.Shop.Revive.Id, PurchaseId = "buy" .. n })
end

local ok, err = pcall(function()
	H.services.RunService.IsStudio = function() return false end
	local Cat = H.load("RS/Shared/Economy")
	assert(Cat.newYearLive(1798761600) and Cat.newYearLive(1798502400) and not Cat.newYearLive(1799020800) and not Cat.newYearLive(1798502399), "29 Dec to 3 Jan, UTC")
	assert(Cat.NewYear.Until <= Cat.Winter.Until, "inside the winter event (his Christmas lines, the snow)")
	Cat.NewYear.From, Cat.NewYear.Until = os.time() - 60, os.time() + 86400
	local ctx, fired = setup()
	local a = mkPlayer("A", 1)
	H.services.Players.GetPlayers = function() return { a } end
	local ws = H.unwrap(H.workspaceRoot)
	local D = ctx.Director
	assert(ctx.Winter.newYear(), "live")
	D.adminStart("Normal")
	assert(D.clockString() == "11:41 PM", "the evening starts at " .. D.clockString())
	D.startAct("SomeoneElse")
	H.flush(5.5)
	local cs = kinds(fired, "Cutscene")
	assert(#cs == 1 and cs[1][3].Name == "LightsOut", "the lights-out cutscene")
	local spec = cs[1][3]
	assert(spec.Count and spec.Count >= 5.5 and spec.Shots[1].Time > spec.Count - 0.7, "with a countdown that fits it")
	H.flush(spec.Count - 0.9)
	assert(ctx.Power.isOn() and not ws:GetAttribute("Midnight"), "the lights are on until nought")
	H.flush(1.2)
	assert(not ctx.Power.isOn(), "and then they aren't")
	assert(ws:GetAttribute("Midnight") == true, "midnight")
	assert(D.clockString() == "12:00 AM", "the clock: " .. D.clockString())
	H.flush(12)
	local said, thought = nil, nil
	for i, f in fired do
		if f[1] == "HisVoice" and not said then said = i end
		if f[1] == "Thought" and not thought and i > (said or math.huge) then thought = i end
	end
	assert(said, "he says it")
	local v = fired[said]
	assert(v[3] == ctx.Story.NewYear.Midnight, "happy new year")
	assert(thought, "and only then what to do")
	-- his lines
	local W = H.load("RS/Shared/Winter")
	Cat.Winter.Until = os.time() + 86400 * 2
	W.apply(ctx.Story)
	assert(table.find(ctx.Story.HisLines.Murmur, "New year. Same family."), "his lines for the night")
	assert(Cat.cosmetic("Title_NewYear").Event == "NewYear", "the title")
	-- again
	D.reset()
	assert(ws:GetAttribute("Midnight") == nil and D.clockString() == "11:41 PM", "a new evening")
	-- no longer than eleven fifty-nine
	local real = ctx.Config.ClockRate
	ctx.Config.ClockRate = 1e6
	D.adminStart("Normal")
	H.flush(0.5)
	assert(D.clockString() == "11:59 PM", "it waits: " .. D.clockString())
	ctx.Config.ClockRate = real
	-- another week
	Cat.NewYear.Until = os.time() - 1
	D.reset()
	assert(D.clockString() == "8:47 PM", "any other night: " .. D.clockString())
	D.adminStart("Normal")
	D.startAct("SomeoneElse")
	H.flush(5.5)
	local all = kinds(fired, "Cutscene")
	assert(all[#all][3].Name == "LightsOut" and all[#all][3].Count == nil, "the usual blackout")
	H.flush(3)
	assert(not ctx.Power.isOn() and not ws:GetAttribute("Midnight"), "dark, no fireworks")
end)
print(ok and "NEWYEAR OK" or ("NEWYEAR FAIL: " .. tostring(err)))
for _, e in H.errors do print(e) end
