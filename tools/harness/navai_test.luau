-- navai_test: the intruder in the real house (navsim: real walls, furniture, doors, stairs, and
-- a body that collides with them). Run with arg:
--   "sweep"  : walk between random pairs of rooms / hiding spots; every trip must arrive in
--              reasonable time without being wedged or teleported
--   "brain"  : the Figure brain hunting players for a few minutes (noises, hiding, patrols);
--              reports stuck time, slips, climbs, and how much of the time he spends moving
-- The house survey is cached in the scratchpad (navgrid_cache.json): delete it after changing
-- the house.
local H = require("./env")
local Sim = require("./navsim")
local process = require("@lune/process")
local MODE = process.args[1] or "sweep"
local SEED = tonumber(process.args[2] or "7")
math.randomseed(SEED)
-- (the house survey is built fresh unless NAVGRID_CACHE names a file; a kept one goes stale when the house changes)
local CACHE = require("@lune/process").env.NAVGRID_CACHE
local Enum = H.roblox.Enum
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
local fired = {}
ctx.Remotes = setmetatable({}, { __index = function(t, k)
	local r = { FireClient = function(_, p, a) table.insert(fired, { k, p, a }) end, FireAllClients = function() end, OnServerEvent = H.signal() }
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
local t0 = os.clock()
local built = Sim.navGrid(NavGrid, CACHE)
print(built and ("surveyed the house in " .. math.floor(os.clock() - t0) .. "s") or "survey loaded from cache")
-- TweenService: tweens finish at once (doors swing open/shut instantly)
H.services.TweenService.Create = function(_, obj, _, goal)
	return {
		Play = function()
			for k, v in goal do
				obj[k] = v
				local sig = rawget(obj, "__signals")
				if k == "Value" and sig and sig.Changed then sig.Changed:Fire(v) end
			end
		end,
		Cancel = function() end,
		Completed = H.signal(),
	}
end
for _, k in names do if ctx[k].start then ctx[k].start() end end
-- (a night that never ends: these runs measure how he gets about, and the police fallback would
-- otherwise end the night a few minutes in and stand him still for the rest of the run)
ctx.Ending.trigger = function() end
if MODE == "catch" then ctx.Escape.policeArrive = function() end; ctx.Escape.finalRun = function() end end

local function mkPlayer(name, id, at)
	local p = H.wrap(R.Instance.new("Player"))
	p.Name = name
	rawset(p, "UserId", id)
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
	rawset(p, "Character", char)
	rawset(p, "Parent", H.workspaceRoot)
	p:SetAttribute("InGame", true)
	local function place(pos)
		root.CFrame = R.CFrame.new(pos)
		head.CFrame = R.CFrame.new(pos + V(0, 2.5, 0))
	end
	place(at)
	Sim.track(char)
	return p, place
end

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
local okRun, err = pcall(function()
	if MODE == "sweep" then
		local a = mkPlayer("Far", 1, V(200, 4, 200))
		H.services.Players.GetPlayers = function() return { a } end
		ctx.Director.adminStart("Normal")
		ctx.Director.startAct("Guest")
		tick(3)
		I.setMode("Hunt")
		tick(1)
		assert(S.Model and S.InHouse, "he's in the house")
		local walker = Sim.addWalker(S.Model, { RootY = 4.9 })
		I.adminFreeze(true) -- (brain off: just his feet)
		S.AdminFrozen = nil
		S.State = "Stopped"
		-- (the physics is real: walking straight at the living/kitchen wall gets him nowhere)
		S.Model:PivotTo(R.CFrame.new(V(-35, 5.95, -5)))
		tick(0.5)
		S.Humanoid:MoveTo(V(-35, 1, 10))
		tick(3)
		assert(S.Root.Position.Z < 2, "walked through the wall to z " .. S.Root.Position.Z)
		assert(walker.Blocked > 1, "blocked by the wall")
		print(("wall stops him (z %.2f, y %.2f)"):format(S.Root.Position.Z, S.Root.Position.Y))
		walker.Blocked = 0
		walker.Climbs = 0
		local goals = {}
		for _, n in ctx.Layout.Nodes do table.insert(goals, { n.Room, n.Pos }) end
		-- (the attic's spots: reached by his ladder climb, AtticRun, not walked to)
		for _, sp in ctx.Hiding.spotsNear(V(0, 0, 0), 1000) do if sp.Room ~= "Attic" then table.insert(goals, { "exit:" .. sp.Name, sp.Exit.Position }) end end
		local trips, fails, slow, totalT, wedged = 0, 0, 0, 0, 0
		local slips0 = 0
		local cur = goals[1][2]
		S.Model:PivotTo(R.CFrame.new(NavGrid.nearest(cur, 4) + V(0, 4.95, 0)))
		local trace = {}
		for k = 1, tonumber(process.args[3] or "60") do
			local g = goals[math.random(1, #goals)]
			local from = S.Root.Position
			local path = NavGrid.findPath(from, g[2], 6)
			local len = 0
			if path then for i = 2, #path do len += (path[i] - path[i - 1]).Magnitude end end
			local speed = 16
			S.Nav:goTo(g[2], { Speed = speed, Tolerance = 2 })
			local t = 0
			local blocked0 = walker.Blocked
			local lastP, lastMoveT = S.Root.Position, 0
			local maxIdle = 0
			while not S.Nav.Arrived and t < 60 do
				tick(0.1)
				t += 0.1
				local p = S.Root.Position
				-- (a door's wait, or a deliberate hold (a cutscene, a scripted beat): not a stall)
				if (p - lastP).Magnitude > 0.5 or T < (S.Nav.WaitUntil or 0) or T < (S.HoldUntil or 0) then lastP = p; lastMoveT = t end
				maxIdle = math.max(maxIdle, t - lastMoveT)
			end
			trips += 1
			totalT += t
			local expect = len / speed + 1.5 + 2 -- (doors: up to ~2 s)
			local status = "ok"
			if not S.Nav.Arrived or S.Nav.Failed then
				fails += 1
				status = "FAIL"
			elseif t > expect * 1.5 + 3 then
				slow += 1
				status = "SLOW"
			end
			if maxIdle > 2.5 then wedged += 1; status = status .. "+IDLE" .. string.format("%.1f", maxIdle) end
			if status ~= "ok" then
				print(("%s %s -> %s (%s) len %.0f t %.1f expect %.1f blocked %.1fs stuck %d"):format(status, tostring(from), g[1], tostring(g[2]), len, t, expect, walker.Blocked - blocked0, S.Nav.Stuck))
				if walker.Blocked > blocked0 then print("   last block: " .. tostring(walker.LastBlock)) end
			end
		end
		print(("trips %d, failed %d, slow %d, idle>2.5s %d, climbs %d, total blocked %.1fs, avg trip %.1fs"):format(trips, fails, slow, wedged, walker.Climbs, walker.Blocked, totalT / trips))
		assert(fails == 0 and wedged == 0, "navigation problems")
	elseif MODE == "ladder" then
		-- (v158) a route between the house and the attic goes up (and down) the hatch's ladder: the survey alone has no way
		-- between the two floors (FailGrid_UpperHall_Attic, 12 a night on v157)
		local a = mkPlayer("Far", 1, V(200, 4, 200))
		H.services.Players.GetPlayers = function() return { a } end
		ctx.Director.adminStart("Normal")
		ctx.Director.startAct("Guest")
		tick(3)
		I.setMode("Hunt")
		tick(1)
		local walker = Sim.addWalker(S.Model, { RootY = 4.9 })
		I.adminFreeze(true)
		S.AdminFrozen = nil
		S.State = "Stopped"
		S.Model:PivotTo(R.CFrame.new(V(2, 15 + 4.95, -16)))
		tick(0.5)
		local creaks = 0
		local realPlay = ctx.Audio.playAt
		ctx.Audio.playAt = function(id, ...) if id == "HatchCreak" then creaks += 1 end return realPlay(id, ...) end
		local goal = V(-18, 29.4 + 4.9, 2)
		S.Nav:goTo(goal, { Speed = 14 })
		local t = 0
		local midway = false
		while not S.Nav.Arrived and t < 40 do
			tick(0.5); t += 0.5
			-- (v165: he climbs where you can see it, not standing at the foot and then appearing up top)
			local y = S.Root.Position.Y
			if y > 15 + 4.9 + 3 and y < 29.4 + 4.9 - 2 then midway = true end
		end
		assert(midway, "seen part way up the ladder (a climb, not a jump)")
		assert(not S.Root.Anchored and not S.Climbing, "on his feet again at the top")
		local p = S.Root.Position
		assert(ctx.Rooms.floorOf(p) == "Attic", ("up in the attic, not at %.1f %.1f %.1f (failed %s)"):format(p.X, p.Y, p.Z, tostring(S.Nav.Failed)))
		assert((p - goal).Magnitude < 6, ("at the goal up there: %.1f away"):format((p - goal).Magnitude))
		assert(creaks >= 1, "the ladder creaked")
		assert((S.Nav.Stats.Ladder or 0) >= 1, "a ladder route")
		print(("up the ladder: %.1f s"):format(t))
		local down = V(2, 15 + 4.9, -18)
		-- (v165) not straight back down: a chase re-aimed at the other floor sent him up and down the ladder
		S.Nav:goTo(down, { Speed = 14 })
		tick(3)
		assert(ctx.Rooms.floorOf(S.Root.Position) == "Attic", "no second climb right after the first: " .. tostring(S.Root.Position) .. " " .. tostring(S.Climbing) .. " " .. tostring(S.Nav.Climb ~= nil))
		-- (v166) and not a failed route: he waits at the ladder's top for the gap
		assert(not S.Nav.Failed and (S.Nav.Stats.LadderWait or 0) >= 1, "waits at the ladder, not a failed route")
		assert(not S.Nav.Stats.FailGrid_Attic_Attic and not S.Nav.Stats.FailGrid_UpperHall_Attic, "no failure logged")
		tick(ctx.Config.Attic.ClimbGap)
		S.Nav:goTo(down, { Speed = 14 })
		t = 0
		while not S.Nav.Arrived and t < 40 do tick(0.5); t += 0.5 end
		p = S.Root.Position
		assert(ctx.Rooms.floorOf(p) ~= "Attic" and (p - down).Magnitude < 6, ("back down in the hall: %.1f %.1f %.1f"):format(p.X, p.Y, p.Z))
		print(("down the ladder: %.1f s"):format(t))
		print("LADDER OK")
	elseif MODE == "enter" then
		-- (v180) the way he really comes in: the hunt starts, someone upstairs, and he's put in the farthest dark corner. Off he goes, at once?
		local a, place = mkPlayer("Runner", 1, V(tonumber(process.env.PX or "-28"), tonumber(process.env.PY or "17.4"), tonumber(process.env.PZ or "4")))
		H.services.Players.GetPlayers = function() return { a } end
		ctx.Capture.capture = function() return true end
		ctx.Director.adminStart("Normal")
		ctx.Director.startAct("SomeoneElse")
		tick(1)
		I.setMode("Offstage")
		local walker = Sim.addWalker(S.Model, { RootY = 4.9 })
		I.setMode("Hunt")
		local t = 0
		local STEP = tonumber(process.env.STEP or "0.25")
		while t < tonumber(process.env.FOR or "40") do
			tick(STEP)
			t += STEP
			place(V(tonumber(process.env.PX or "-28") + math.sin(t), tonumber(process.env.PY or "17.4"), tonumber(process.env.PZ or "4")))
			local q, n = S.Root.Position, S.Nav
			if S.InHouse then
				print(("%.2f %s at %.1f %.1f %.1f, corner %s/%s, wedged %d, back %d, held %.1f, speed %.1f, anchored %s, blocked by %s; since progress %.2f, computing %s, wait %.1f"):format(t, S.State, q.X, q.Y, q.Z, tostring(n.Index), tostring(n.Waypoints and #n.Waypoints), n.Stats.Wedged, n.Stats.StepBack, math.max(0, (S.HoldUntil or 0) - T), S.Humanoid.WalkSpeed, tostring(S.Root.Anchored), tostring(walker.LastBlock), T - n.LastProgress, tostring(n.Computing), (n.WaitUntil or 0) - T))
			end
		end
	elseif MODE == "probe" then
		-- (a single trip, for looking into a failing route: FROM=x,y,z TO=x,y,z, his root positions)
		local function vec(sv) local t = string.split(sv, ","); return V(tonumber(t[1]), tonumber(t[2]), tonumber(t[3])) end
		local a = mkPlayer("Far", 1, V(200, 4, 200))
		H.services.Players.GetPlayers = function() return { a } end
		ctx.Director.adminStart("Normal")
		ctx.Director.startAct("Guest")
		tick(3)
		I.setMode("Hunt")
		tick(1)
		local walker = Sim.addWalker(S.Model, { RootY = 4.9 })
		I.adminFreeze(true)
		S.AdminFrozen = nil
		S.State = "Stopped"
		S.Model:PivotTo(R.CFrame.new(vec(process.env.FROM)))
		tick(0.5)
		local goal = vec(process.env.TO)
		S.Nav:goTo(goal, { Speed = 14 })
		local t = 0
		while not S.Nav.Arrived and not S.Nav.Failed and t < 60 do
			tick(0.5)
			t += 0.5
			if process.env.TRACE then
				local q, n = S.Root.Position, S.Nav
				print(("%.1f at %.1f %.1f %.1f, corner %s/%s %s, wedged %d, blocked by %s"):format(t, q.X, q.Y, q.Z, tostring(n.Index), tostring(n.Waypoints and #n.Waypoints), tostring(n.Waypoints and n.Waypoints[n.Index]), n.Stats.Wedged, tostring(walker.LastBlock)))
			end
		end
		local p = S.Root.Position
		print(("probe: arrived %s failed %s at %.1f %.1f %.1f after %.1f s; fails %d"):format(tostring(S.Nav.Arrived), tostring(S.Nav.Failed), p.X, p.Y, p.Z, t, S.Nav.Stats.Fail))
		for k, v in S.Nav.Stats do if string.sub(k, 1, 4) == "Fail" and k ~= "Fail" then print("  ", k, v) end end
	elseif MODE == "safe" then
		-- (v177) "perfect" also means nowhere he can't get you: every place a player's body fits, on every floor, and how far the nearest
		-- spot he can stand on is. Further than his arm reaches is a safe spot, and players find those
		local op: any = { FilterType = Enum.RaycastFilterType.Exclude }
		op.RespectCanCollide = true
		op.FilterDescendantsInstances = { S.Model }
		local reach = math.sqrt(ctx.Config.Intruder.GrabRange ^ 2 - 1.95 ^ 2)
		local bad, all = {}, 0
		for _, room in ctx.Rooms.List do
			local y = room.Min.Y
			local floor = NavGrid.nearest(V((room.Min.X + room.Max.X) / 2, y + 3, (room.Min.Z + room.Max.Z) / 2), 8)
			y = floor and floor.Y < y + 2 and floor.Y or y
			for x = math.ceil(room.Min.X), math.floor(room.Max.X) do
				for z = math.ceil(room.Min.Z), math.floor(room.Max.Z) do
					if #H.boundsInBox(R.CFrame.new(x, y + 2.9, z), V(1.6, 4.2, 1.6), op) == 0 then
						all += 1
						local at = NavGrid.floorNear(V(x, y + 4.9, z), 9, nil, function(q) return math.abs(q.Y - y) < 3.5 end)
						local d = at and (V(at.X, 0, at.Z) - V(x, 0, z)).Magnitude or 99
						if d > reach then table.insert(bad, ("%s %d %d: %.1f"):format(room.Name, x, z, d)) end
					end
				end
			end
		end
		print(("standing places %d, out of his reach (%.1f): %d"):format(all, reach, #bad))
		print(table.concat(bad, "\n"))
	elseif MODE == "pockets" then
		-- (v176) ROOM=UpperHall: every spot in a room, at a few heights, that no route from the middle of the hall leads to (a goal),
		-- or that no route leads out of (him). Live nights with hundreds of FailGrid_UpperHall_UpperHall: where?
		local rm
		for _, r in ctx.Rooms.List do if r.Name == (process.env.ROOM or "UpperHall") then rm = r end end
		local hub = V(tonumber(process.env.HX or "2"), rm.Min.Y + 5.4, tonumber(process.env.HZ or "-18"))
		for _, h in { 3.2, 5.4, 8, 10, 11.5, 13 } do
			local rows = {}
			for z = math.ceil(rm.Min.Z), math.floor(rm.Max.Z) do
				local row = {}
				for x = math.ceil(rm.Min.X), math.floor(rm.Max.X) do
					local q = V(x, rm.Min.Y + h, z)
					local to = NavGrid.findPath(hub, q, 6) ~= nil or NavGrid.findPath(hub, V(q.X, rm.Min.Y + 3.4, q.Z), 6) ~= nil
					local from = NavGrid.findPath(q, hub, 6) ~= nil or NavGrid.findPathOff(q, hub, 6) ~= nil
					table.insert(row, to and from and "." or to and "f" or from and "g" or "#")
				end
				table.insert(rows, string.format("%4d %s", z, table.concat(row)))
			end
			print("height above the floor " .. h .. "  (g: a goal he can't reach, f: a spot he can't leave, #: both)")
			print(table.concat(rows, "\n"))
		end
	elseif MODE == "catch" then
		-- (v177, the owner's screenshot: him standing under the hatch looking up, "He isn't even trying to catch me half the time.
		-- After he climbs up doesn't even do anything") someone out in the open, walking to and fro where they are, all over the
		-- house and the attic; him anywhere else: how long until he's on them, and is he ever just standing about?
		-- args: seed, trials, [attic|attic2|house|chase|island|perch]
		local kind = process.args[4] or "house"
		local a, place = mkPlayer("Runner", 1, V(-24, 4, -10))
		H.services.Players.GetPlayers = function() return { a } end
		ctx.Director.adminStart("Normal")
		ctx.Director.startAct("Guest")
		tick(3)
		H.workspaceRoot:SetAttribute("AtticHatchOpen", true)
		I.setMode("Hunt")
		tick(1)
		local walker = Sim.addWalker(S.Model, { RootY = 4.9 })
		local got = nil
		ctx.Capture.capture = function(p) got = T; return true end
		S.SenseCut = true
		local houseSpots, atticSpots = {}, {}
		for _, n in ctx.Layout.Nodes do
			local at = NavGrid.nearest(n.Pos, 4)
			if at and n.Room ~= "Boiler" then table.insert(houseSpots, at) end
		end
		for x = -40, 20, 6 do
			for _, z in { -2, 2, 5 } do
				local at = NavGrid.nearest(V(x, 29.6 + 1, z), 1.5)
				if at and at.Y > 26 then table.insert(atticSpots, at) end
			end
		end
		assert(#atticSpots > 5, "attic spots: " .. #atticSpots)
		local N = tonumber(process.args[3] or "20")
		local late, sum, idleSum, wedged = 0, 0, 0, 0
		local islands = nil
		local PERCHES = { V(64, 1, -28), V(53, 4.4, -17), V(37, 8.6, 0), V(-10, 1, 17.5), V(-15, 4.8, 17), V(-26, 4.8, 14), V(-35, 17.4, -14), V(18, 17.4, -25), V(-4, 18.6, 5) }
		local failed, failN = 0, 0
		local whys: any = {}
		for k = 1, N do
			local pool = (kind == "house" or kind == "chase" or kind == "island" or kind == "perch") and houseSpots or atticSpots
			local at = pool[math.random(1, #pool)]
			local from
			for _ = 1, 50 do
				from = (kind == "attic2" and atticSpots or houseSpots)[math.random(1, kind == "attic2" and #atticSpots or #houseSpots)]
				if (from - at).Magnitude > 16 then break end
			end
			-- "island": up on (or shut in behind) every separate bit of the survey by turns: beds, the car, counters, chests
			if kind == "island" then
				if not islands then
					islands = {}
					local seenComp = {}
					local g = NavGrid._export()
					local ids = {}
					for id in g.Comp do table.insert(ids, id) end
					table.sort(ids)
					for _, id in ids do
						local c = g.Comp[id]
						local q = V(g.NX_[id], g.NY_[id], g.NZ_[id])
						if not seenComp[c] and NavGrid.onIsland(q + V(0, 4.9, 0)) then
							seenComp[c] = true
							table.insert(islands, q)
						end
					end
					print("islands", #islands)
				end
				from = islands[(k - 1 + SEED) % #islands + 1]
			end
			-- "perch": they're up on the furniture, or squeezed in where he can't follow
			if kind == "perch" then
				at = PERCHES[(k - 1) % #PERCHES + 1]
			end
			-- fresh minds
			I.spare(a, 0)
			for key in ({ Spared = 1, LeftAlone = 1, Ignore = 1, SensedAt = 1, GlaredAt = 1, SpotCooldown = 1 }) do S[key] = {} end
			S.ChaseCooldownUntil, S.CaptiveGraceUntil, S.NextSurprise, S.PursueTarget = 0, 0, math.huge, nil
			S.Nav:stop()
			S.Climbing = nil
			S.Leaping = false
			S.Root.Anchored = false
			S.Nav.LastClimb = nil
			S.State, S.Data, S.StateStart = "Patrol", { Route = { from }, Index = 0 }, T
			S.Model:PivotTo(R.CFrame.new(from + V(0, 4.95, 0)))
			place(at + V(0, 3, 0))
			got = nil
			local path = NavGrid.findPath(from + V(0, 4.9, 0), at, 6)
			local len = 0
			if path then for i = 2, #path do len += (path[i] - path[i - 1]).Magnitude end else len = (from - at).Magnitude * 1.5 + 45 end
			for key in ({ Dead = 1, Captured = 1, Escaped = 1, NightCaught = 1 }) do a:SetAttribute(key, nil) end
			local t, idle, last, states, order = 0, 0, S.Root.Position, {}, {}
			-- (the player: to and fro over a couple of studs; "chase": walks away along the nav grid at a walk)
			local wander = nil
			local wi = 1
			local ppos = at
			while not got and t < 60 do
				if kind == "chase" then
					if not wander or wi > #wander then
						local g = pool[math.random(1, #pool)]
						wander = NavGrid.findPath(ppos + V(0, 4.9, 0), g, 4)
						wi = 2
					end
					local left = 1.0 -- (10 studs/s, a walk)
					while wander and wander[wi] and left > 0 do
						local to = wander[wi] - ppos
						if to.Magnitude <= left then left -= to.Magnitude; ppos = wander[wi]; wi += 1 else ppos += to.Unit * left; left = 0 end
					end
					place(ppos + V(0, 3, 0))
				else
					place(at + V(math.sin(t * 1.5) * 1.5, 3, 0))
				end
				tick(0.1)
				t += 0.1
				if not states[S.State] then states[S.State] = 0; table.insert(order, S.State) end
				states[S.State] += 0.1
				local p = S.Root.Position
				if (p - last).Magnitude < 0.05 and not S.Climbing then
					idle += 0.1
					local n = S.Nav
					local why = S.State == "Glare" and "glare" or (T < (n.WaitUntil or 0) and "door") or (n.Computing and "computing") or (n.Arrived and "arrived")
						or (not n.Goal and "nogoal") or (not n.Waypoints and "noway") or (n.Stuck > 0 and "stuck") or (n.Goal and "goal" or "?")
					why = S.State .. ":" .. why
					whys[why] = (whys[why] or 0) + 0.1
				end
				last = p
				if process.env.TRACE == tostring(k) then
					local n = S.Nav
					local wp = n.Waypoints and n.Waypoints[n.Index]
					print(("%.1f %s at %.1f %.1f %.1f wp %s/%s %s goal %s spd %.1f arrived %s dg %s"):format(t, S.State, p.X, p.Y, p.Z, tostring(n.Index), tostring(n.Waypoints and #n.Waypoints), tostring(wp), tostring(n.Goal), S.Humanoid.WalkSpeed, tostring(n.Arrived), tostring(S.Data and S.Data.PathGoal)))
				end
				if S.Nav.Stats.Fail > failed then
					failed = S.Nav.Stats.Fail
					if failN < 6 then
						failN += 1
						print(("   no route (trial %d, %s) from %.1f %.1f %.1f to %s; they're at %s"):format(k, S.State, p.X, p.Y, p.Z, tostring(S.Nav.Goal), tostring(at)))
					end
				end
				-- (a wedge: where, and what holds him)
				local w = S.Nav.Stats.Wedged
				if w > wedged then
					wedged = w
					local n = S.Nav
					local wp = n.Waypoints and n.Waypoints[n.Index]
					print(("   wedged (trial %d, %s) at %.1f %.1f %.1f, corner %s of %s at %s; blocked: %s"):format(k, S.State, p.X, p.Y, p.Z, tostring(n.Index), tostring(n.Waypoints and #n.Waypoints), tostring(wp), tostring(walker.LastBlock)))
				end
			end
			-- (someone walking away at 10 from his 12.5: he gains 2.5 studs a second on them)
			local expect = len / (kind == "chase" and 5 or 12) + 4 + (kind == "attic" and 5 or 0)
			sum += t
			idleSum += idle
			if t > expect * 1.6 + 4 then
				late += 1
				local st = {}
				for _, s in order do table.insert(st, s .. string.format("=%.1f", states[s])) end
				local p = S.Root.Position
				local why = {}
				for key, v in a:GetAttributes() do table.insert(why, key .. "=" .. tostring(v)) end
				print("   mode", S.Mode, "phase", H.workspaceRoot:GetAttribute("Act"), H.workspaceRoot:GetAttribute("Phase"), "leftalone", S.LeftAlone[a], "spared", S.Spared[a], T, table.concat(why, " "))
				print(("LATE %d: him %.0f %.0f %.0f, them %.0f %.0f %.0f, way %.0f: %s in %.1f s (expected %.1f), still %.1f s, ended at %.0f %.0f %.0f [%s]"):format(k, from.X, from.Y, from.Z, at.X, at.Y, at.Z,
					len, got and "caught" or "NEVER", t, expect, idle, p.X, p.Y, p.Z, table.concat(st, " ")))
			end
		end
		local ns = S.Nav.Stats
		print(("catch %s: %d trials, %d late, avg %.1f s, standing still %.1f s a trial; nav failed %d, wedged %d, slips %d, ladders %d"):format(kind, N, late, sum / N, idleSum / N, ns.Fail, ns.Wedged, ns.Slip, ns.Ladder or 0))
		for key, v in whys do print(string.format("    still, %s: %.1f s a trial", key, v / N)) end
		for key, v in ns do if string.sub(key, 1, 5) == "Fail" .. "G" or string.sub(key, 1, 6) == "Wedge_" then print("   ", key, v) end end
		assert(late == 0, late .. " late")
	elseif MODE == "bench" then
		-- routes between random spots: how long A* takes, and how close to walls the routes run
		local goals = {}
		for _, n in ctx.Layout.Nodes do table.insert(goals, n.Pos) end
		for _, sp in ctx.Hiding.spotsNear(V(0, 0, 0), 1000) do table.insert(goals, sp.Exit.Position) end
		local N = tonumber(process.args[3] or "300")
		local total, worst, corners, samples, tight, found = 0, 0, 0, 0, 0, 0
		for _ = 1, N do
			local a = NavGrid.nearest(goals[math.random(1, #goals)], 4)
			local b = goals[math.random(1, #goals)]
			if a then
				local t0 = os.clock()
				local path = NavGrid.findPath(a + V(0, 4.9, 0), b, 6)
				local ms = (os.clock() - t0) * 1000
				total += ms
				worst = math.max(worst, ms)
				if path then
					found += 1
					corners += #path
					for i = 2, #path do
						local p0, p1 = path[i - 1], path[i]
						local n = math.max(1, math.floor((p1 - p0).Magnitude))
						for k = 0, n - 1 do
							local c = NavGrid.clearance and NavGrid.clearance(p0:Lerp(p1, k / n) + V(0, 3, 0))
							if c then
								samples += 1
								if c == 0 then tight += 1 end
							end
						end
					end
				end
			end
		end
		print(("bench: %d routes (%d found), A* %.1f ms avg, %.1f ms worst, %.1f corners, %.1f%% of the way against a wall"):format(
			N, found, total / N, worst, corners / math.max(found, 1), tight / math.max(samples, 1) * 100))
	else
		-- the brain, hunting: three players moving about, making noise, hiding
		local players, placers = {}, {}
		local spawnAt = { V(-24, 4, -10), V(26, 4, 17), V(-24, 18, 21) }
		for i = 1, 3 do
			local p, place = mkPlayer("P" .. i, i, spawnAt[i])
			players[i], placers[i] = p, place
		end
		H.services.Players.GetPlayers = function() return players end
		ctx.Director.adminStart("Normal")
		ctx.Director.startAct("Guest")
		tick(3)
		I.setMode("Hunt")
		tick(1)
		assert(S.Model and S.InHouse, "he's in the house")
		local walker = Sim.addWalker(S.Model, { RootY = 4.9 })
		local spots = ctx.Hiding.spotsNear(V(0, 0, 0), 1000)
		local stats = { moving = 0, should = 0, idleShould = 0, states = {}, caught = 0, slips = 0 }
		local lastPos = S.Root.Position
		local idleRun, worstIdle, worstAt = 0, 0, ""
		local DUR = tonumber(process.args[3] or "240")
		local t = 0
		local nextEvent = 0
		local trace = {}
		while t < DUR do
			-- what the players do: wander to a random node, now and then make noise, or hide
			if t >= nextEvent then
				nextEvent = t + 4 + math.random() * 8
				local i = math.random(1, 3)
				local p = players[i]
				if p:GetAttribute("Captured") then
					ctx.Capture.release(p, nil)
				end
				local roll = math.random()
				if p:GetAttribute("Hiding") then
					ctx.Hiding.exit(p)
				elseif roll < 0.5 then
					local n = ctx.Layout.Nodes[math.random(1, #ctx.Layout.Nodes)]
					local at = NavGrid.nearest(n.Pos, 4)
					if at then
						placers[i](at + V(0, 3, 0))
						ctx.Noise.emit(at + V(0, 1, 0), math.random() < 0.5 and 16 or 30, math.random() < 0.7 and "Footsteps" or "Item", p)
					end
				elseif roll < 0.8 then
					local sp = spots[math.random(1, #spots)]
					if not ctx.Hiding.occupant(sp) then
						placers[i](sp.Exit.Position)
						ctx.Hiding.enter(p, sp)
					end
				else
					ctx.Noise.emit(spawnAt[math.random(1, 3)], 60, "Glass", nil)
				end
			end
			tick(0.1)
			t += 0.1
			local st = S.State
			stats.states[st] = (stats.states[st] or 0) + 0.1
			if S.Nav.Stats.Wedged > (stats.w or 0) then
				stats.w = S.Nav.Stats.Wedged
				local n = S.Nav
				print(("wedged (%s) at %s, corner %s of %s at %s, goal %s; blocked: %s"):format(st, tostring(S.Root.Position), tostring(n.Index), tostring(n.Waypoints and #n.Waypoints), tostring(n.Waypoints and n.Waypoints[n.Index]), tostring(n.Goal), tostring(walker.LastBlock)))
			end
			local p = S.Root.Position
			local v = (p - lastPos).Magnitude / 0.1
			lastPos = p
			local wantsToMove = S.Nav.Goal ~= nil and not S.Nav.Arrived and os.clock() >= 0 and (T >= (S.Nav.WaitUntil or 0))
			if wantsToMove then
				stats.should += 0.1
				if v < 0.5 then
					stats.idleShould += 0.1
					idleRun += 0.1
					if idleRun > worstIdle then worstIdle = idleRun; worstAt = st .. " at " .. tostring(p) end
				else
					idleRun = 0
				end
			else
				idleRun = 0
			end
			if v > 0.5 then stats.moving += 0.1 end
			if v > 40 then stats.slips += 1 end
			if math.floor(t * 10 + 0.5) % 20 == 0 then
				table.insert(trace, ("%.0f %s %s"):format(t, st, tostring(V(math.floor(p.X), math.floor(p.Y), math.floor(p.Z)))))
			end
		end
		for _, p in players do if p:GetAttribute("Captured") then stats.caught += 1 end end
		print(("%ds hunt: moving %.0f%%, wanted to move %.0fs of which stalled %.1fs, worst stall %.1fs (%s), slips %d, climbs %d"):format(
			DUR, stats.moving / DUR * 100, stats.should, stats.idleShould, worstIdle, worstAt, stats.slips, walker.Climbs))
		local list = {}
		for k, v in stats.states do table.insert(list, k .. "=" .. math.floor(v)) end
		print("time in states: " .. table.concat(list, " "))
		do
			local ns = S.Nav.Stats
			print(("nav: plans %d, failed %d, wedged %d, step-backs %d, slips %d"):format(ns.Plans, ns.Fail, ns.Wedged, ns.StepBack, ns.Slip))
		end
		if process.args[4] == "trace" then print(table.concat(trace, "\n")) end
		assert(worstIdle < 3, "stalled")
	end
end)
for _, e in H.errors do print("ERR", e) end
print(okRun and ("NAVAI " .. MODE .. " OK") or ("NAVAI " .. MODE .. " FAIL: " .. tostring(err)))
