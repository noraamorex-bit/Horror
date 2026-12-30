-- slam_test (v182): SLAM THE DOOR. In the real house (navsim), at every inside door: he's running at someone who's just gone through
-- it; SLAM is offered then and only then; slammed, it holds him Config.Slam.Hold seconds from when he gets to it, on his side of it,
-- then it bursts in and he comes on. Not twice in a row, shorter on Hard; and he doesn't wait at it if it's opened, or if there's
-- someone else on his side.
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
ctx.World = H.load("Server/World/World")
-- (the winter event on, whatever today is: its tree, presents and snow are in the way of everything)
H.load("RS/Shared/Economy").Winter.Until = os.time() + 86400
ctx.Winter = H.load("Server/Services/WinterService")
ctx.Winter.init(ctx)
ctx.Director = H.load("Server/Director/Director")
ctx.Intruder = H.load("Server/Intruder/Intruder")
for _, k in { "World", "Director", "Intruder" } do table.insert(names, k) end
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
local PART = require("@lune/process").env.PART or require("@lune/process").args[1] -- (one side of every door: two runs at once)
local DBG = require("@lune/process").env.DBG
local ok, err = pcall(function()
	local C = ctx.Config.Slam
	local a, placeA = mk("Sam", 5)
	local who = { a }
	H.services.Players.GetPlayers = function() return who end
	placeA(V(0, 300, 0))
	ctx.Director.adminStart("Normal")
	ctx.Director.startAct("Guest")
	tick(2)
	I.setMode("Hunt")
	tick(1)
	assert(S.Model and S.InHouse, "he's in the house")
	Sim.addWalker(S.Model, { RootY = 4.9 })
	-- (being caught is another test's business: here it only says so)
	ctx.Capture.capture = function(p) p:SetAttribute("Captured", true) end
	-- (only the runs this test starts)
	local tune = I._tune()
	tune.GlareEvery = 1e9
	local function side(door, k, y)
		local n = door.Axis == "X" and V(0, 0, 1) or V(1, 0, 0)
		return V(door.Position.X, door.Position.Y - 3 + y, door.Position.Z) + n * k
	end
	local function along(door, p)
		return door.Axis == "X" and p.Z - door.Position.Z or p.X - door.Position.X
	end
	-- him `k` studs one side of the door, them just through it, and he's running at them
	local function stage(door, sign, k)
		S.HoldUntil = 0
		S.Spared, S.LeftAlone, S.Leap = {}, {}, nil
		a:SetAttribute("Captured", nil)
		S.Model:PivotTo(R.CFrame.new(side(door, -sign * k, 4.95)))
		S.Root.Anchored = false
		S.Nav:stop()
		placeA(side(door, sign * 4, 3))
		I._charge(side(door, sign * 4, 3), a)
	end
	local bad = 0
	for _, door in D.all() do
		if door.Exterior or (DBG and door.Id ~= DBG) then
			continue
		end
		for _, sign in PART == "1" and { 1 } or PART == "2" and { -1 } or { 1, -1 } do
			-- (somewhere to stand on both sides, 8 studs back)
			local function free(k)
				local at = side(door, k, 0)
				local n = NavGrid.nearest(at, 1.2)
				return n ~= nil and math.abs(n.Y - at.Y) < 1.5
			end
			if not free(-sign * 8) or not free(sign * 4) then
				continue
			end
			door.Locked, door.SlamAt, door.Brace = false, nil, nil
			if not door.IsOpen then
				D.open(door, "Test", true)
			end
			tick(0.5)
			stage(door, sign, 8)
			D._offer()
			assert(a:GetAttribute("SlamDoor") == door.Id, door.Id .. ": offered " .. tostring(a:GetAttribute("SlamDoor")) .. " " .. S.State)
			assert(D.slam(a), door.Id .. ": slams")
			assert(not door.IsOpen and D.braced(door), "shut, and holding")
			D._offer()
			assert(a:GetAttribute("SlamDoor") ~= door.Id, "and not offered any more")
			-- they run on, out of reach (5 more studs), he comes to it
			local t0, held, through, wrong = T, nil, nil, false
			for _ = 1, 160 do
				tick(0.05)
				if door.Brace and door.Brace.Until and not held then
					held = T
				end
				S.HoldUntil = 0 -- (the night's own cutscenes hold him still)
				local s = along(door, S.Root.Position) * -sign
				if not door.IsOpen and s < 0.8 then
					wrong = true
				end
				if door.IsOpen then
					through = T
					break
				end
			end
			-- (and then he comes on: through it, or he's got her)
			local on = false
			for _ = 1, 12 do
				S.HoldUntil = 0
				tick(0.1)
on = on or along(door, S.Root.Position) * -sign < 1.5 or a:GetAttribute("Captured") == true or S.State == "Retreat"
			end
			local waited = through and held and through - held or -1
			local fine = held and through and on and not wrong and waited >= C.Hold - 0.2 and waited < C.Hold + 0.3
			print(("%-12s %2d  at it after %.1f s, held %.1f s%s"):format(door.Id, sign, held and held - t0 or -1, waited, fine and "" or "   <--" .. (wrong and " went through it shut" or " " .. S.State)))
			bad += fine and 0 or 1
			a:SetAttribute("Captured", nil)
		end
	end
	assert(bad == 0, bad .. " doors")
	-- the rules, at the den's door
	local door = D.get("Den")
	local function open()
		door.SlamAt, door.Brace = nil, nil
		if not door.IsOpen then D.open(door, "Test", true) end
		tick(0.4)
	end
	open()
	stage(door, 1, 8)
	placeA(side(door, -4, 3))
	assert(D.slamFor(a, 0) == nil, "not with him on your side of it")
	placeA(side(door, 0.5, 3))
	assert(D.slamFor(a, 0) == nil, "not standing in the doorway")
	placeA(side(door, 4, 3))
	S.Model:PivotTo(R.CFrame.new(side(door, -2, 4.95)))
	assert(D.slamFor(a, 0) == nil, "not once he's in it")
	stage(door, 1, 8)
	assert(D.slamFor(a, 0) == door, "now")
	a:SetAttribute("Captured", true)
	assert(D.slamFor(a, 0) == nil, "not tied up")
	a:SetAttribute("Captured", nil)
	S.State = "Patrol"
	assert(D.slamFor(a, 0) == nil, "not when he isn't after anyone")
	-- a tap a moment late still counts; a much later one doesn't
	stage(door, 1, 8)
	D._offer()
	S.Model:PivotTo(R.CFrame.new(side(door, -3.2, 4.95)))
	T += 0.3
	assert(D.slam(a), "a tap 0.3 s late")
	-- opened by someone: nothing holds it
	D.open(door, "Bo", true, a)
	assert(not D.braced(door) and door.Brace == nil, "opened: it holds nobody")
	-- the same door again straight away: no
	stage(door, 1, 8)
	assert(D.slamFor(a, 0) == nil, "not the same door twice in a row")
	T += C.Again + 1
	assert(D.slamFor(a, 0) == door, "a while later, yes")
	-- shutting it with its own prompt is the same slam
	D.close(door, a)
	assert(D.braced(door), "the door's own prompt slams it too")
	assert(door.Brace.Hold == C.Hold)
	-- Hard, NIGHTMARE: less
	H.workspaceRoot:SetAttribute("Difficulty", "Hard")
	open()
	stage(door, 1, 8)
	assert(D.slam(a) and door.Brace.Hold == C.HoldHard, "Hard")
	H.workspaceRoot:SetAttribute("Nightmare", true)
	open()
	stage(door, 1, 8)
	assert(D.slam(a) and door.Brace.Hold == C.HoldNightmare, "NIGHTMARE")
	H.workspaceRoot:SetAttribute("Nightmare", nil)
	H.workspaceRoot:SetAttribute("Difficulty", "Normal")
	-- a shut door nobody slammed is nothing to him
	open()
	D.close(door)
	assert(not D.braced(door), "just a shut door")
	-- slammed, but there's someone else on his side: he goes for them, he doesn't stand there
	local b, placeB = mk("Bo", 6)
	who = { a, b }
	placeB(V(0, 300, 0))
	open()
	stage(door, 1, 8)
	assert(D.slam(a), "slammed again")
	tick(1.4)
	assert(S.Nav.AtDoor == door, "at the door")
	placeB(side(door, -9, 3))
	I._charge(side(door, -9, 3), b)
	tick(1.5) -- (1 s left him a hair either side of the line, by where he'd stopped at the door)
	assert(not door.IsOpen and along(door, S.Root.Position) < -4.2, ("off after Bo (%.1f)"):format(along(door, S.Root.Position)))
	b:SetAttribute("InGame", nil)
	who = { a }
	-- the bow: 30 studs off down the hall in the dark, running at her. Her back turned, he just comes; she turns round, he stops and bows
	tune.GlareEvery = 45
	S.GlaredAt = {}
	local far
	local Perception = H.load("Server/Intruder/Perception")
	for _, y in { 1, 15 } do
		for x = -34, 34, 4 do
			for z = -28, 28, 4 do
				for _, by in { V(26, 0, 0), V(0, 0, 26) } do
					local from, to = NavGrid.nearest(V(x, y, z), 1), NavGrid.nearest(V(x, y, z) + by, 1)
					if not far and from and to and math.abs(from.Y - y) < 0.6 and math.abs(to.Y - y) < 0.6 and NavGrid.straight(from, to)
						and Perception.clear(from + V(0, 8.6, 0), to + V(0, 5.5, 0), { S.Model, a.Character }, nil) then
						far = { from, to }
					end
				end
			end
		end
	end
	assert(far, "a long straight line in the house")
	print("the bow:", far[1], far[2])
	local function run(facing)
		S.HoldUntil, S.Spared, S.LeftAlone = 0, {}, {}
		a:SetAttribute("Captured", nil)
		S.Model:PivotTo(R.CFrame.new(far[1] + V(0, 4.95, 0)))
		S.Root.Anchored = false
		local at, him = far[2] + V(0, 3, 0), far[1] + V(0, 3, 0)
		placeA(at, facing and him or at + (at - him))
		I._charge(at, a)
		S.Data.Homing, S.Data.HomingUntil = a, T + 10
		tick(0.3)
		return S.State
	end
	local back = run(false)
	assert(back ~= "Glare", "her back's turned: he just runs (" .. back .. ")")
	S.GlaredAt = {}
	local seen = run(true)
	assert(seen == "Glare", "she sees his light: he bows (" .. seen .. ")")
	assert(S.Model:GetAttribute("Gait") == "Bow", "the bow")
	tick((tune.GlareFor or 1.5) + 0.2)
	assert(S.State ~= "Glare", "then he runs")
	assert(run(true) ~= "Glare", "once a while, not every time")
	print("nav:", S.Nav.Stats.Held, "held")
end)
print(ok and "SLAM OK" or ("SLAM FAIL: " .. tostring(err)))
