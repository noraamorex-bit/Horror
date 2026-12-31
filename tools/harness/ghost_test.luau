-- ghost_test (v183): DEAD, NOT GONE. In the real house (navsim), two players: one is out of the night, the other's still in it. The
-- dead one can make a noise far from the living one; he goes there, stands about for Config.Haunt.Puzzled seconds and only then is
-- after someone again. Not while he can see someone, not twice within Every, not alive, not in ENDLESS, not once the police are here
-- (the last run). Listening at a hiding spot, he leaves it.
local H = require("./env")
local Sim = require("./navsim")
-- (the house survey is built fresh unless NAVGRID_CACHE names a file; a kept one goes stale when the house changes)
local CACHE = require("@lune/process").env.NAVGRID_CACHE
local R = H.roblox
local V = R.Vector3.new
local T = 1000
H.clock = function() return T end
H.schedule = true

local ctx: any = {}
ctx.Config = H.load("RS/Shared/Config")
ctx.Rooms = H.load("RS/Shared/Rooms")
ctx.Sounds = H.load("RS/Shared/Sounds")
ctx.Story = H.load("RS/Shared/Story")
ctx.Util = H.load("RS/Shared/Util")
ctx.Builder = H.load("Server/World/Builder")
ctx.Layout = H.load("Server/World/Layout")
ctx.Remotes = setmetatable({}, { __index = function(t, k)
	local r = { FireClient = function() end, FireAllClients = function() end, OnServerEvent = H.signal() }
	rawset(t, k, r)
	return r
end })
local ORDER = { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "PlayerState=PlayerStateService", "Hiding=HidingService", "Capture=CaptureService", "Objectives=ObjectiveService", "Dialogue=DialogueService", "Phone=PhoneService", "Escape=EscapeService", "Chat=ChatService", "Ending=EndingService", "Revive=ReviveService", "Admin=AdminService", "Cutscene=CutsceneService", "Heartbeat=HeartbeatService" }
local names = {}
for _, name in ORDER do
	local key, file = name:match("(%w+)=(%w+)")
	ctx[key] = H.load("Server/Services/" .. file)
	table.insert(names, key)
end
ctx.Haunt = H.load("Server/Services/HauntService")
ctx.Endless = { active = function() return ctx._endless == true end }
ctx.World = H.load("Server/World/World")
-- (the winter event on, whatever today is: its tree, presents and snow are in the way of everything)
H.load("RS/Shared/Economy").Winter.Until = os.time() + 86400
ctx.Winter = H.load("Server/Services/WinterService")
ctx.Winter.init(ctx)
ctx.Director = H.load("Server/Director/Director")
ctx.Intruder = H.load("Server/Intruder/Intruder")
for _, k in { "Haunt", "World", "Director", "Intruder" } do table.insert(names, k) end
for _, k in names do if ctx[k].init then ctx[k].init(ctx) end end
ctx.World.build()
ctx.restart = function() end
Sim.install(H)
local NavGrid = H.load("Server/Intruder/NavGrid")
Sim.navGrid(NavGrid, CACHE)
for _, k in names do if ctx[k].start then ctx[k].start() end end
ctx.Ending.trigger = function() end

local DT = 1 / 30
local function tick(sec)
	for _ = 1, math.max(1, math.floor(sec / DT + 0.5)) do
		Sim.step(DT)
		H.services.RunService.Heartbeat:Fire(DT)
		T += DT
		H.runDue()
	end
end

local I = ctx.Intruder
local S = I._state()
local D = ctx.Doors
local function mk(name, id)
	local pl = H.wrap(R.Instance.new("Player"))
	pl.Name = name
	rawset(pl, "UserId", id)
	local char = H.Instance.new("Model")
	char.Name = name
	local root = H.Instance.new("Part", char)
	root.Name = "HumanoidRootPart"
	root.Size = V(2, 2, 1)
	root.CanCollide = false
	local head = H.Instance.new("Part", char)
	head.Name = "Head"
	head.Size = V(1, 1, 1)
	head.CanCollide = false
	local hum = H.Instance.new("Humanoid", char)
	hum.Health = 100
	char.Parent = H.workspaceRoot
	rawset(pl, "Character", char)
	rawset(pl, "Parent", H.workspaceRoot)
	pl:SetAttribute("InGame", true)
	pl:SetAttribute("StatNights", 3)
	Sim.track(char)
	return pl, function(pos, look)
		root.CFrame = look and H.CFrame.lookAt(pos, look) or R.CFrame.new(pos)
		head.CFrame = R.CFrame.new(pos + V(0, 2.5, 0))
	end
end
local ok, err = pcall(function()
	local C = ctx.Config.Haunt
	local ghost = mk("Bo", 6)
	local a, placeA = mk("Sam", 5)
	local who = { a, ghost }
	rawset(ghost, "DisplayName", "Bo")
	H.services.Players.GetPlayers = function() return who end
	local said = {}
	ctx.Remotes.Notify = { FireClient = function(_, p, text) table.insert(said, { p, text }) end, FireAllClients = function() end }
	placeA(V(0, 300, 0))
	ctx.Director.adminStart("Normal")
	ctx.Director.startAct("Guest")
	tick(2)
	I.setMode("Hunt")
	tick(1)
	Sim.addWalker(S.Model, { RootY = 4.9 })
	ctx.Capture.capture = function(p) p:SetAttribute("Captured", true) end
	local tune = I._tune()
	tune.GlareEvery = 1e9
	local U = ctx.Haunt

	assert(not U.able(ghost), "not while you're alive")
	ghost:SetAttribute("Dead", true)
	ghost:SetAttribute("Captured", true)
	placeA(V(-24, 4, 24))
	assert(U.able(ghost), "dead, a friend still in, him hunting: yes")
	assert(not U.able(a), "and never the living")
	ctx._endless = true
	assert(not U.able(ghost), "not in ENDLESS")
	ctx._endless = false
	U._tick()
	local first = ghost:GetAttribute("HauntAt")
	assert(first and math.abs(first - os.clock() - C.First) < 1, "the first a moment after the death card")
	assert(not U.use(ghost), "not before it's ready")

	-- rounds: them in one room, him somewhere else, out of sight
	local rooms = { { V(-24, 4, 24), V(20, 18, 20) }, { V(24, 18, -20), V(-30, 1, 8) }, { V(-24, 18, 20), V(2, 1, -20) }, { V(28, 4, 16), V(-24, 15, -16) },
		{ V(-24, 4, -20), V(4, 15, 20) }, { V(2, 18, 0), V(28, 1, -20) } }
	local late, slowest, short, seen = 0, 0, 0, 0
	for i, r in rooms do
		S.HoldUntil = 0
		S.Spared, S.LeftAlone, S.Leap = {}, {}, nil
		S.State, S.Data = "Patrol", {} -- (whatever the last round left him doing)
		S.NextSense, S.NextSurprise = T + 1e6, math.huge
		a:SetAttribute("Captured", nil)
		placeA(r[1])
		S.Model:PivotTo(R.CFrame.new(V(r[2].X, r[2].Y + 4.95, r[2].Z)))
		S.Root.Anchored = false
		S.Nav:stop()
		tick(1.2)
		ghost:SetAttribute("HauntAt", 0)
		local n0 = ghost:GetAttribute("Haunts") or 0
		said = {}
		assert(U.use(ghost), "round " .. i .. ": he falls for it (" .. S.State .. ")")
		assert(S.State == "Charge" and S.Data.Lure, "and goes")
		local at = S.Data.Pos
		assert(ghost:GetAttribute("Haunts") == n0 + 1, "counted")
		assert(math.abs(ghost:GetAttribute("HauntAt") - os.clock() - C.Every) < 1, "the next in Every s")
		assert(not U.use(ghost), "not twice in a row")
		assert((at - r[1]).Magnitude > C.FromFriends - 8, "far from the friend")
		local told = false
		for _, m in said do told = told or (m[1] == a and m[2]:find("Bo made a noise") ~= nil) end
		assert(told, "the friend's told, by name")
		-- he walks there, and stands about
		local t0, arrived, left = T, nil, nil
		while T - t0 < 40 do
			tick(0.1)
			S.HoldUntil = 0
			S.NextSense, S.NextSurprise = T + 1e6, math.huge
			if S.State == "Charge" and S.Data.Lure and S.Data.Searching and not arrived then
				arrived = T
			elseif arrived and not (S.State == "Charge" and S.Data.Lure) then
				left = T
				break
			elseif S.State ~= "Charge" then
				break
			end
		end
		print(("round %d: there after %s s, wondering for %s s, %.0f studs off, then %s"):format(i, arrived and ("%.1f"):format(arrived - t0) or "never",
			left and ("%.1f"):format(left - arrived) or "?", arrived and (S.Root.Position - at).Magnitude or -1, S.State))
		if not arrived and (S.State == "Chase" or S.State == "Glare") then
			seen += 1 -- (he saw them on his way: nothing holds him back from that)
		elseif not arrived then
			late += 1
		else
			slowest = math.max(slowest, arrived - t0)
			if not left or left - arrived < C.Puzzled - 0.5 then short += 1 end
		end
		-- and then he's after someone again
		local again = false
		for _ = 1, 40 do
			tick(0.1)
			S.HoldUntil = 0
			again = again or S.PursueTarget == a or S.State == "Chase"
		end
		assert(again, "round " .. i .. ": back on the hunt after it (" .. S.State .. ")")
	end
	assert(seen <= 1, seen .. " times he ran into them on the way")
	assert(late == 0, late .. " never got there")
	assert(short == 0, short .. " didn't stand about")
	print(("LURES OK, the slowest walk %.1f s"):format(slowest))

	-- he can see someone: no
	S.HoldUntil = 0
	a:SetAttribute("Captured", nil)
	placeA(V(-24, 4, 24))
	I._charge(V(-24, 4, 24), a)
	S.State = "Chase"
	ghost:SetAttribute("HauntAt", 0)
	assert(not U.use(ghost), "not when he can see someone")
	assert(ghost:GetAttribute("HauntAt") - os.clock() < C.Retry + 0.5, "that one didn't count: soon again")
	S.State = "Patrol"
	-- listening at a hiding spot: he leaves it, and the one inside is let off
	local spot = nil
	for _, s in ctx.Hiding.all and ctx.Hiding.all() or {} do spot = spot or s end
	local stopped = false
	ctx.Heartbeat.isActive = function() return true end
	ctx.Heartbeat.stop = function() stopped = true end
	S.InHouse, S.Mode = true, "Hunt" -- (in some runs he caught them at the end of the rounds above, and was away)
	S.State, S.Data = "Inspect", { Occupant = a, Spot = spot }
	assert(I.lure(V(2, 15, 5)), "he leaves the spot for it (" .. tostring(S.State) .. ")")
	assert(stopped, "and the heartbeat's over")
	-- the last run: no
	S.FinalRun = T + 30
	assert(not U.able(ghost), "not in the last run")
	U._tick()
	assert(ghost:GetAttribute("HauntAt") == nil, "the button goes")
	S.FinalRun = nil
	-- a new night
	U._tick()
	U.reset()
	assert(ghost:GetAttribute("Haunts") == nil and ghost:GetAttribute("HauntAt") == nil, "a clean slate")
end)
print(ok and "GHOST OK" or ("GHOST FAIL: " .. tostring(err)))
