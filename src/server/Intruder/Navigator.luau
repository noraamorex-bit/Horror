--[[
	Navigator — walks a Humanoid to a goal.

	Inside the house the routes come from NavGrid (surveyed from the real walls and furniture,
	so a route never runs into either); outside it, or before the survey is done, from
	PathfindingService. Call update() every frame: he turns each corner the moment he reaches
	it, so he never stops between waypoints.

	• Closed doors on the way are opened (DoorService decides how long that takes).
	• A goal nobody can stand on (inside a cupboard, on a bed) ends at the nearest spot he can.
	• Wedged (no progress for a moment): re-route from where he is; still wedged, he steps back
	  off whatever caught him and goes round again; still wedged, and nobody's looking, he slips
	  to the next corner. isStuck() tells the brain to give up on the goal.
	• In and out of the house (v118): PathfindingService can't get through the house's closed doors, so
	  once he'd gone outside (to a knock at Mrs. Okafor's, the car, the junction box) he could never get
	  back in, and nobody outside could be followed: 31 of 205 nights logged hundreds of failed routes
	  each, him stuck retrying one impossible route. A route from inside to outside (or back) now goes
	  through the best exterior door: the survey to the door, PathfindingService beyond it.
	• A route that has just failed isn't worked out again for the same errand a moment later.
	• Stats (wedges, step-backs, slips, failed routes, routes planned and the time spent on
	  them) go into the night log (JourneyService), so we can see how he gets about in real games.
]]

local PathfindingService = game:GetService("PathfindingService")
local NavGrid = require(script.Parent.NavGrid)

local Navigator = {}
Navigator.__index = Navigator

local AGENT = {
	AgentRadius = 1.8,
	AgentHeight = 7.5,
	AgentCanJump = false,
	AgentCanClimb = false,
	WaypointSpacing = 4,
	Costs = { Door = 2 },
}
local ROOT = 4.9 -- (his root above his feet: Rig.RootY)
-- the ways in and out of the house: the exterior doors, and which way is outside
local EXITS = {
	{ Id = "FrontDoor", Out = Vector3.new(0, 0, -1) },
	{ Id = "BackDoor", Out = Vector3.new(0, 0, 1) },
	{ Id = "GarageSide", Out = Vector3.new(1, 0, 0) },
}
local GARAGE_DOOR = Vector3.new(53, 1, -30) -- (the big door, when it's up)

local function flat(v: Vector3): number
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

local function inGrid(p: Vector3): boolean
	local B = NavGrid.Bounds
	-- (v157) the attic's strip under the ridge is surveyed too
	local A = NavGrid.Attic
	if A and p.X >= A.X0 - 1 and p.X <= A.X1 + 1 and p.Z >= A.Z0 - 1 and p.Z <= A.Z1 + 1 and p.Y > A.FloorMin and p.Y < A.FloorMax + 7 then
		return true
	end
	-- (v177) the corner of the yard behind the garage: inside the survey's square, but it's outdoors, and every route from it failed
	if p.X > 40.5 and p.Z > 7.8 then
		return false
	end
	return p.X >= B.X0 and p.X <= B.X1 and p.Z >= B.Z0 and p.Z <= B.Z1 and p.Y > B.Bottom and p.Y < B.Top + 6
end

-- (v158) the attic's strip under the ridge, as opposed to the house below it
local function inAttic(p: Vector3): boolean
	local A = NavGrid.Attic
	return A ~= nil and p.X >= A.X0 - 1 and p.X <= A.X1 + 1 and p.Z >= A.Z0 - 1 and p.Z <= A.Z1 + 1 and p.Y > A.FloorMin
end
Navigator._inAttic = inAttic -- (tests)

function Navigator.new(ctx, humanoid: Humanoid, root: BasePart)
	local self = setmetatable({}, Navigator)
	self.ctx = ctx
	self.Humanoid = humanoid
	self.Root = root
	self.Goal = nil :: Vector3?
	self.End = nil :: Vector3? -- where the route actually ends (floor level)
	self.Waypoints = nil :: { Vector3 }?
	self.Index = 1
	self.Version = 0
	self.Computing = false
	self.Arrived = true
	self.Failed = false
	self.Tolerance = 3
	self.WaitUntil = 0
	self.Resume = false
	self.LastPos = root.Position
	self.LastProgress = os.clock()
	self.LastMoveTo = 0
	self.Stuck = 0
	self.Hurry = false
	self.DoorFilter = nil :: ((any) -> boolean)?
	self.Stats = { Wedged = 0, StepBack = 0, Slip = 0, Fail = 0, Plans = 0, PlanMs = 0 }
	return self
end

-- (v177) Roblox calls a MoveTo reached about a stud short of the point and stops him there; the route only moved on at 0.4 studs, so at
-- every tight corner he couldn't yet see round (the upstairs hall, the mudroom's doors) he stood a stud short of it, "wedged", re-planned
-- the same route and stood again: ~18 times a night in the logs, up to 40 s at a time. So he's always sent a little past the point, along
-- the way he's going: he walks through it, and the route's own checks decide when he's there.
local PAST = 1.6
-- (v182) a door slammed in his face, still holding, between him and where he'd step: the door, or nil. (His body doesn't collide with
-- doors, and a run straight at someone re-aims ten times a second, so it has to be asked at every step)
local BRACE_AT = 3.8 -- how close he gets to it
function Navigator:_bracedAhead(p: Vector3)
	local Doors = self.ctx and self.ctx.Doors
	if not (Doors and Doors.braced) then
		return nil
	end
	local pos = self.Root.Position
	for _, door in Doors.all() do
		if door.Brace and math.abs(door.Position.Y - pos.Y) < 6 and Doors.braced(door) then
			local alongX = door.Axis == "X"
			local a = alongX and pos.Z - door.Position.Z or pos.X - door.Position.X
			local b = alongX and p.Z - door.Position.Z or p.X - door.Position.X
			if a * b < 0 and flat(door.Position - pos) < 7 then
				local k = a / (a - b)
				local cross = alongX and pos.X + (p.X - pos.X) * k - door.Position.X or pos.Z + (p.Z - pos.Z) * k - door.Position.Z
				if math.abs(cross) < 3.4 then
					return door
				end
			end
		end
	end
	return nil
end

function Navigator:_moveTo(p: Vector3, along: Vector3?)
	self.LastMoveTo = os.clock()
	local pos = self.Root.Position
	local shut = self:_bracedAhead(p)
	if shut and flat(shut.Position - pos) < BRACE_AT then
		self.Humanoid:MoveTo(pos)
		return
	end
	local d = Vector3.new(p.X - pos.X, 0, p.Z - pos.Z)
	if d.Magnitude < 0.3 and along then
		d = Vector3.new(along.X, 0, along.Z)
	end
	self.Humanoid:MoveTo(d.Magnitude > 0.01 and p + d.Unit * PAST or p)
end

function Navigator:_step()
	local wps = self.Waypoints
	if wps and wps[self.Index] then
		local i = self.Index
		self:_moveTo(wps[i], i > 1 and wps[i] - wps[i - 1] or nil)
	elseif self.End then
		self:_moveTo(self.End)
	end
end

function Navigator:_fail(kind: string?)
	-- (the same errand failing again from the same spot: no new route, no new count)
	local goal0, pos0 = self.Goal, self.Root.Position
	local last = self.LastFail
	if last and goal0 and os.clock() - last.At < 2.5 and (last.Goal - goal0).Magnitude < 4 and (last.From - pos0).Magnitude < 3 then
		self.Stats.Repeat = (self.Stats.Repeat or 0) + 1
		self.Waypoints = nil
		self.Failed = true
		self.Arrived = true
		self.Humanoid:MoveTo(pos0)
		return
	end
	if goal0 then
		self.LastFail = { At = os.clock(), Goal = goal0, From = pos0 }
	end
	self.Stats.Fail += 1
	-- (where: the night log sums these, so the next stats pass can see which goals can't be reached)
	local goal = self.Goal
	local where = "?"
	if goal then
		local room = self.ctx and self.ctx.Rooms and self.ctx.Rooms.find(goal)
		where = room and room.Name or (inGrid(goal) and "House" or "Outside")
	end
	-- (and from where: v118, to see what's left)
	local from = self.Root.Position
	local fromRoom = self.ctx and self.ctx.Rooms and self.ctx.Rooms.find(from)
	local key = "Fail" .. (kind or "") .. "_" .. where .. "_" .. (fromRoom and fromRoom.Name or (inGrid(from) and "House" or (from.Y > NavGrid.Bounds.Top + 2 and "High" or "Out")))
	self.Stats[key] = (self.Stats[key] or 0) + 1
	self.Waypoints = nil
	self.Failed = true
	self.Arrived = true
	self.Humanoid:MoveTo(self.Root.Position)
end

-- a route on the survey; false when the survey can't answer (not built yet, or outside it)
function Navigator:_planGrid(): boolean
	local goal = self.Goal :: Vector3
	local from = self.Root.Position
	if not NavGrid.ready() or not inGrid(from) or not inGrid(goal) then
		return false
	end
	self.Version += 1
	self.Computing = false
	self.SideUntil = nil
	local t0 = os.clock()
	-- (v177) up on something, or shut in behind it: down onto the floor first, one hop, and the route starts from there. Live he stood on
	-- the chest at the foot of a bed for the rest of the hunt
	if self.OnHop and not self.Root.Anchored and NavGrid.onIsland(from) then
		local down = NavGrid.floorNear(from, 7, goal) or NavGrid.floorNear(from, 16, goal)
		if down then
			self.Stats.Hop = (self.Stats.Hop or 0) + 1
			self:_hop(down)
			from = down + Vector3.new(0, ROOT, 0)
		end
	end
	local path = NavGrid.findPath(from, goal, self.Reach)
		or NavGrid.findPath(from - Vector3.new(0, 1, 0), goal, self.Reach)
	if not path then
		-- (standing somewhere odd: route from the nearest spot he can stand)
		local near = NavGrid.nearest(from, 6)
		path = near and NavGrid.findPath(near + Vector3.new(0, ROOT, 0), goal, self.Reach) or nil
		if path then
			table.insert(path, 1, near)
		end
	end
	if not path and self.OnClimb and inAttic(from) ~= inAttic(goal) then
		-- (v158) the hatch's ladder: the survey has the attic and the house as two floors with nothing between them, so
		-- every chase after someone up there failed (FailGrid_UpperHall_Attic, 12 a night on v157) and he stood under
		-- the hatch. To the ladder's end on this floor, then up (or down) it, then on from there.
		local L = self.ctx and self.ctx.Layout and self.ctx.Layout.Attic
		local open = workspace:GetAttribute("AtticHatchOpen") ~= false
		-- (v165, the owner: "the monster keeps randomly teleporting between upstairs and the attic and doesn't properly hunt": a
		-- chase re-aimed at someone on the other floor sent him straight back up or down. Not again within ClimbGap of the last
		-- climb: he waits at the ladder's foot instead)
		local gap = (self.ctx and self.ctx.Config.Attic and self.ctx.Config.Attic.ClimbGap) or 10
		-- (v166: that wait used to fall through to a failed route, FailGrid_UpperHall_Attic 3.2 a night on v165, and he stood
		-- wherever he was. Now he goes to the ladder's foot and waits there: the next plan after the gap climbs)
		local waiting = self.LastClimb ~= nil and os.clock() - self.LastClimb < gap
		if L and L.HatchTop and L.HatchBelow and open then
			local up = inAttic(goal)
			local foot = up and L.HatchBelow or L.HatchTop
			local other = up and L.HatchTop or L.HatchBelow
			local leg = NavGrid.findPath(from, foot + Vector3.new(0, ROOT - 3.2, 0), 4)
			if leg and waiting then
				self.Stats.Plans += 1
				self.Stats.PlanMs += (os.clock() - t0) * 1000
				self.Stats.LadderWait = (self.Stats.LadderWait or 0) + 1
				self.Climb = nil
				self.Waypoints = leg
				self.End = leg[#leg]
				self.Index = math.min(2, #leg)
				self:_step()
				return true
			elseif leg then
				self.Stats.Plans += 1
				self.Stats.PlanMs += (os.clock() - t0) * 1000
				self.Stats.Ladder = (self.Stats.Ladder or 0) + 1
				self.Climb = { At = leg[#leg], To = other, Up = up }
				self.Waypoints = leg
				self.End = leg[#leg]
				self.Index = math.min(2, #leg)
				self:_step()
				return true
			end
		end
	end
	if not path and (self.Reach or 0) < 6 then
		-- (v105: the goal itself is somewhere he can't stand: on a bed, in a gap between furniture,
		-- up the attic ladder. Go as near as he can get instead of failing: live nights logged ~32
		-- failed routes each, a chase re-planning the same impossible route every second)
		path = NavGrid.findPath(from, goal, 6)
	end
	if not path then
		-- (v176) someone up on the ladder, in the hatch or on top of the furniture: high above any floor, and he gave up and stood
		-- still. To the floor under them
		local room = self.ctx and self.ctx.Rooms and self.ctx.Rooms.find(goal)
		local low = room and Vector3.new(goal.X, room.Min.Y + 3.4, goal.Z) or goal
		if room and goal.Y - low.Y > 1 then
			path = NavGrid.findPath(from, low, 6) or NavGrid.findPath(from, low, 9)
		end
		-- (the middle of a big table, a corner full of boxes: as near as he can get)
		path = path or NavGrid.findPath(from, goal, 9)
		-- (and he's somewhere cut off himself: off it first)
		if not path then
			path = NavGrid.findPathOff(from, low, 6)
			if path then
				self.Stats.Off = (self.Stats.Off or 0) + 1
			end
		end
	end
	self.Stats.Plans += 1
	self.Stats.PlanMs += (os.clock() - t0) * 1000
	if not path then
		self:_fail("Grid")
		return true
	end
	self.Waypoints = path
	self.End = path[#path]
	self.Index = math.min(2, #path)
	-- (no fresh start for the wedge check here: a re-route doesn't move him; goTo sets it for a
	-- new errand)
	self:_step()
	return true
end

-- PathfindingService (outside the house)
-- (v177) out of doors with no route from PathfindingService (~1.5 a night, once 468 in one night: he stood on the lawn): straight there,
-- round the corners of the house if it's in the way
local YARD = { X0 = -45, X1 = 72, Z0 = -43, Z1 = 36 }
local function around(from: Vector3, goal: Vector3): { Vector3 }
	local y = from.Y - ROOT
	local corners = {
		Vector3.new(YARD.X0, y, YARD.Z0), Vector3.new(YARD.X1, y, YARD.Z0), Vector3.new(YARD.X1, y, YARD.Z1), Vector3.new(YARD.X0, y, YARD.Z1),
	}
	-- does a -> b cross the house (its walls, not the porch and the beds round it)?
	local function crosses(a: Vector3, b: Vector3): boolean
		for i = 1, 40 do
			local p = a:Lerp(b, i / 41)
			if p.X > -40 and p.X < 68.5 and p.Z > -32.5 and p.Z < 32.5 and not (p.X > 40.5 and p.Z > 9) then
				return true
			end
		end
		return false
	end
	local to = Vector3.new(goal.X, y, goal.Z)
	local start = Vector3.new(from.X, y, from.Z)
	if not crosses(start, to) then
		return { start, to }
	end
	-- (round one way or the other, whichever is shorter: the corners in order, from the first he can walk to till one sees the goal)
	local best, bestLen = { start, to }, math.huge
	for first = 1, 4 do
		if not crosses(start, corners[first]) then
			for _, dir in { 1, -1 } do
				local list, at = { start, corners[first] }, first
				for _ = 1, 3 do
					if not crosses(corners[at], to) then
						break
					end
					at = (at - 1 + dir) % 4 + 1
					table.insert(list, corners[at])
				end
				if not crosses(corners[at], to) then
					table.insert(list, to)
					local len = 0
					for i = 2, #list do
						len += (list[i] - list[i - 1]).Magnitude
					end
					if len < bestLen then
						best, bestLen = list, len
					end
				end
			end
		end
	end
	return best
end
Navigator._around = around -- (tests)

function Navigator:_compute(subGoal: Vector3?, tail: { Vector3 }?)
	self.Version += 1
	local version = self.Version
	local from, goal = self.Root.Position, subGoal or self.Goal
	if not goal then
		return
	end
	self.Computing = true
	task.spawn(function()
		local path = PathfindingService:CreatePath(AGENT)
		local ok = pcall(function()
			path:ComputeAsync(from, goal)
		end)
		if version ~= self.Version then
			return
		end
		self.Computing = false
		local found = ok and path.Status == Enum.PathStatus.Success
		if found or (not inGrid(from) and not inGrid(goal) and from.Y < 9 and goal.Y < 12) then
			local list = {}
			if found then
				for _, wp in path:GetWaypoints() do
					table.insert(list, wp.Position)
				end
			else
				self.Stats.Around = (self.Stats.Around or 0) + 1
				list = around(from, goal)
			end
			-- (then on through the door and the house: _planCross)
			for _, p in tail or {} do
				table.insert(list, p)
			end
			self.Waypoints = list
			self.End = list[#list]
			self.Index = math.min(2, #list)
			self.LastProgress = os.clock()
			self:_step()
		else
			self:_fail("PF")
		end
	end)
end

-- the doors he can go in and out by right now: { Inside, Outside } floor points
function Navigator:_exits(): { { Inside: Vector3, Outside: Vector3 } }
	local list = {}
	local Doors = self.ctx and self.ctx.Doors
	local function add(at: Vector3, out: Vector3)
		local inside = NavGrid.nearest(at - out * 2.2, 2.5)
		if inside then
			table.insert(list, { Inside = inside, Outside = Vector3.new(at.X, inside.Y, at.Z) + out * 3.5 })
		end
	end
	for _, e in EXITS do
		local d = Doors and Doors.get(e.Id)
		if d and d.Position then
			add(Vector3.new(d.Position.X, 1, d.Position.Z), e.Out)
		end
	end
	local Escape = self.ctx and self.ctx.Escape
	if Escape and Escape.isGarageOpen and Escape.isGarageOpen() then
		add(GARAGE_DOOR, Vector3.new(0, 0, -1))
	end
	return list
end
Navigator._EXITS = EXITS -- (tests)

local function pathLength(from: Vector3, path: { Vector3 }): number
	local len, last = 0, from
	for _, p in path do
		len += flat(p - last)
		last = p
	end
	return len
end

-- in to out, or out to in: through the best exterior door. Returns false if it can't help.
function Navigator:_planCross(): boolean
	local goal = self.Goal :: Vector3
	local from = self.Root.Position
	if not NavGrid.ready() then
		return false
	end
	local fromIn, goalIn = inGrid(from), inGrid(goal)
	if fromIn == goalIn then
		return false
	end
	-- (somewhere neither leg can start from: up in the attic, on a roof)
	if not fromIn and from.Y > NavGrid.Bounds.Top + 2 then
		return false
	end
	local t0 = os.clock()
	local best, bestCost, bestPath = nil, math.huge, nil
	for _, exit in self:_exits() do
		if fromIn then
			local path = NavGrid.findPath(from, exit.Inside + Vector3.new(0, ROOT, 0), 2)
			if path then
				local cost = pathLength(from, path) + flat(exit.Outside - goal)
				if cost < bestCost then
					best, bestCost, bestPath = exit, cost, path
				end
			end
		else
			local path = NavGrid.findPath(exit.Inside + Vector3.new(0, ROOT, 0), goal, self.Reach or 6)
			if path then
				local cost = flat(from - exit.Outside) + pathLength(exit.Inside, path)
				if cost < bestCost then
					best, bestCost, bestPath = exit, cost, path
				end
			end
		end
	end
	self.Stats.Plans += 1
	self.Stats.PlanMs += (os.clock() - t0) * 1000
	if not best then
		return false
	end
	self.Stats.Cross = (self.Stats.Cross or 0) + 1
	self.Version += 1
	self.Computing = false
	self.SideUntil = nil
	if fromIn then
		-- the survey to the door, out, then (out in the open) straight on; a fence on the way and he
		-- re-routes from out there with PathfindingService
		local list = table.clone(bestPath :: { Vector3 })
		table.insert(list, best.Outside)
		table.insert(list, goal)
		self.Waypoints = list
		self.End = goal
		self.Index = math.min(2, #list)
		self:_step()
	else
		-- PathfindingService to the door from outside, then in, then the survey
		local tail = { best.Inside }
		for _, p in bestPath :: { Vector3 } do
			table.insert(tail, p)
		end
		self:_compute(best.Outside, tail)
	end
	return true
end

function Navigator:_plan()
	if not self.ClimbUntil then
		self.Climb = nil
	end
	if not self:_planGrid() and not self:_planCross() then
		self:_compute()
	end
end

-- (never as fast as your sprint, whatever asked: the difficulty's MaxSpeed, which the intruder sets as
-- self.MaxSpeed; v126: it used to read Normal's Config.Intruder.MaxSpeed on every difficulty, so Hard and
-- NIGHTMARE were held to Normal's top speed)
function Navigator:_setSpeed(speed: number)
	local cfg = self.ctx and self.ctx.Config
	local cap = self.MaxSpeed or (cfg and cfg.Intruder and cfg.Intruder.MaxSpeed)
	self.Humanoid.WalkSpeed = cap and math.min(speed, cap) or speed
end

-- opts: Speed, Tolerance, Hurry, Reach (how far from the goal the route may end)
function Navigator:goTo(goal: Vector3, opts)
	opts = opts or {}
	-- (the same errand again, as a chase re-routes every second: keep counting how long he's been
	-- wedged, and let a door he's waiting on or a step back finish; otherwise a wedge never
	-- added up to a step back or a slip, and he stood there re-routing until the chase ended)
	local same = self.Goal ~= nil and not self.Arrived and not self.Failed and (goal - self.Goal).Magnitude < 8
	self.Goal = goal
	self.Tolerance = opts.Tolerance or 3
	self.Hurry = opts.Hurry == true
	self.Reach = opts.Reach
	if opts.Speed then
		self:_setSpeed(opts.Speed)
	end
	self.Arrived = false
	self.Failed = false
	if not same then
		self.Stuck = 0
		self.WaitUntil = 0
		self.Resume = false
		self.LastPos = self.Root.Position
		self.LastProgress = os.clock()
	elseif os.clock() < self.WaitUntil or (self.SideUntil and os.clock() < self.SideUntil) then
		return -- (re-routes from there when it's done)
	end
	self:_plan()
end

-- straight there (the caller has checked he can walk it: NavGrid.straight)
function Navigator:moveDirect(goal: Vector3, speed: number?)
	self.Version += 1
	self.Computing = false
	self.SideUntil = nil
	self.Goal = goal
	self.End = goal
	self.Waypoints = { goal }
	self.Index = 1
	if self.Arrived or self.Failed then
		self.Stuck = 0
		self.LastPos = self.Root.Position
		self.LastProgress = os.clock()
	end
	self.Arrived = false
	self.Failed = false
	if speed then
		self:_setSpeed(speed)
	end
	-- (v182: held at a slammed door, and now after someone on this side of it: off he goes)
	if self.AtDoor and not self:_bracedAhead(goal) then
		self.AtDoor = nil
		self.WaitUntil = 0
	end
	self:_step()
end

function Navigator:stop()
	-- (v165) stopped halfway up the ladder (stunned, a capture, a new state): finish the climb where it was going, never left
	-- hanging in the hatch
	local midClimb = self.ClimbUntil and self.Climb
	self.Climb = nil
	self.ClimbUntil = nil
	if midClimb and self.OnClimb then
		self.LastClimb = os.clock()
		self.OnClimb(midClimb.To, midClimb.Up, false)
	end
	self.Version += 1
	self.Computing = false
	self.SideUntil = nil
	self.Goal = nil
	self.End = nil
	self.Waypoints = nil
	self.Arrived = true
	self.Humanoid:MoveTo(self.Root.Position)
end

-- a closed (or barely open) door on the next stretch of the route
function Navigator:_doorAhead()
	local wps = self.Waypoints
	if not wps then
		return nil
	end
	local pos = self.Root.Position
	for _, door in self.ctx.Doors.all() do
		local dp = door.Position
		if (not door.IsOpen or (door.Target or door.Angle) < door.OpenAngle * 0.75)
			and math.abs(dp.Y - pos.Y) < 6 and flat(dp - pos) < 8 then
			for i = self.Index, math.min(self.Index + 1, #wps) do
				local a = i == self.Index and pos or wps[i - 1]
				local b = wps[i]
				local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local ap = Vector3.new(dp.X - a.X, 0, dp.Z - a.Z)
				local len = ab.Magnitude
				local t = len > 0.01 and math.clamp(ap:Dot(ab) / (len * len), 0, 1) or 0
				local closest = Vector3.new(a.X, 0, a.Z) + ab * t
				-- (only ahead of him, and within reach along the route)
				if (Vector3.new(dp.X, 0, dp.Z) - closest).Magnitude < 2.6 and (i > self.Index or t * len < 6) then
					return door
				end
			end
		end
	end
	return nil
end

-- wedged on a corner or a table leg: a spot a couple of studs off, that he can walk straight to,
-- away from where he was trying to go (or to the side of it). Steps there, then goes round again.
function Navigator:_stepBack(pos: Vector3, toward: Vector3?): boolean
	if not NavGrid.ready() or not inGrid(pos) then
		return false
	end
	local dir = toward and Vector3.new(toward.X - pos.X, 0, toward.Z - pos.Z) or Vector3.zero
	local base = dir.Magnitude > 0.1 and math.atan2(-dir.Z, -dir.X) or math.random() * math.pi * 2
	-- (straight back first, then fanning out to the sides)
	for _, da in { 0, 0.6, -0.6, 1.2, -1.2, 1.7, -1.7 } do
		for _, r in { 3, 2 } do
			local a = base + da
			local probe = pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local floor = NavGrid.nearest(probe, 0.9)
			if floor and NavGrid.straight(pos, floor + Vector3.new(0, ROOT, 0)) and (NavGrid.clearance(floor) or 0) >= 1 then
				self.SideTo = floor
				self.SideUntil = os.clock() + 0.8
				self.Stats.StepBack += 1
				self:_moveTo(floor)
				return true
			end
		end
	end
	return false
end

-- (v177) over whatever holds him, in one pounce (the intruder plays it: his root is anchored till he lands, then `update` goes on)
function Navigator:_hop(to: Vector3)
	self.Hopping = true
	self.OnHop(to)
end

local function unseen(ctx, p: Vector3): boolean
	local perception = ctx.Director and ctx.Director.Perception
	return perception == nil or not perception.anyoneSees(p + Vector3.new(0, 2, 0))
end

-- (v122) the brain is holding him still (a scream, a cutscene, a stun): not a wedge. Live games logged
-- ~40 wedges a night to the sim's ~3: every hold left the progress clock stale, and the first frame
-- after it counted a wedge and threw the route away
function Navigator:idle()
	self.LastProgress = os.clock()
	self.LastPos = self.Root.Position
end

-- call every frame
function Navigator:update()
	local goal = self.Goal
	if not goal or self.Arrived then
		return
	end
	-- (v165) on the ladder he's anchored (the intruder moves him rung by rung): the climb still ends on time
	if self.ClimbUntil and self.Climb then
		local now = os.clock()
		if now < self.ClimbUntil then
			self.LastProgress = now
			return
		end
		local climb = self.Climb
		self.ClimbUntil = nil
		self.Climb = nil
		self.LastClimb = now
		self.OnClimb(climb.To, climb.Up, false)
		self.LastPos = self.Root.Position
		self.LastProgress = now
		self:_plan()
		return
	end
	if self.Root.Anchored or self.Humanoid.WalkSpeed < 0.5 then
		self:idle()
		return
	end
	if self.Hopping then
		-- (he's landed: on along the route)
		self.Hopping = nil
		self:idle()
		self:_step()
	end
	local now = os.clock()
	local pos = self.Root.Position
	local target = self.End or goal
	-- (v158) at the ladder: up or down it (the intruder plays the climb), then the rest of the way
	local climb = self.Climb
	if climb and not self.ClimbUntil and flat(pos - climb.At) <= 3 and math.abs(pos.Y - ROOT - climb.At.Y) < 5 then
		self.Humanoid:MoveTo(pos)
		self.ClimbUntil = now + (self.OnClimb(climb.To, climb.Up, true) or 2)
		return
	end
	if flat(pos - target) <= self.Tolerance and math.abs(pos.Y - target.Y) < 7 then
		self.Arrived = true
		self.Humanoid:MoveTo(pos)
		return
	end
	if now < self.WaitUntil or self.Computing or not self.Waypoints then
		self.LastProgress = now
		return
	end
	-- (stepping back off a corner he caught: then a fresh route from there)
	if self.SideUntil then
		if now < self.SideUntil and flat(pos - (self.SideTo :: Vector3)) > 0.5 then
			self.LastProgress = now
			return
		end
		self.SideUntil = nil
		self.LastPos = pos
		self.LastProgress = now
		self:_plan()
		return
	end

	local door = self:_doorAhead()
	-- (v182: one slammed on him: right up to it first, then he knocks)
	self.AtDoor = nil
	if door and door.Brace and self.ctx.Doors.braced(door) then
		if flat(door.Position - pos) >= BRACE_AT then
			door = nil
		else
			self.AtDoor = door
			self.Stats.Held = (self.Stats.Held or 0) + (door.Brace.Until and 0 or 1)
		end
	end
	if door then
		if self.DoorFilter and not self.DoorFilter(door) then
			-- not allowed through: give up on this goal
			self:stop()
			self.Failed = true
			return
		end
		local wait = self.ctx.Doors.intruderOpen(door, self.Hurry)
		if wait > 0 then
			self.WaitUntil = now + wait
			self.Humanoid:MoveTo(pos)
			self.Resume = true
			return
		end
	end
	if self.Resume then
		self.Resume = false
		self.LastProgress = now
		self.LastPos = pos
		self:_step()
	end

	-- corners: the moment the one after next is in a clear straight line from where he is, he
	-- heads for it (so he rounds corners smoothly, and never clips one)
	local wps = self.Waypoints :: { Vector3 }
	if now - (self.LookAhead or 0) > 0.1 and NavGrid.ready() and inGrid(pos) then
		self.LookAhead = now
		local changed = false
		while self.Index < #wps and NavGrid.straight(pos, wps[self.Index + 1], true) do
			self.Index += 1
			changed = true
		end
		if changed then
			self:_step()
		end
	end
	local wp = wps[self.Index]
	while wp and math.abs(pos.Y - ROOT - wp.Y) < 4 do
		local off = flat(pos - wp)
		if off >= 0.4 then
			-- (or just past it: a fast run can step over the little circle between two frames)
			local before = wps[self.Index - 1]
			if off > 1 or not before or (wp.X - before.X) * (pos.X - wp.X) + (wp.Z - before.Z) * (pos.Z - wp.Z) <= 0 then
				break
			end
		end
		self.Index += 1
		wp = wps[self.Index]
		self:_step()
	end
	-- (Roblox gives up on a MoveTo after 8 s)
	if now - self.LastMoveTo > 2.5 then
		self:_step()
	end

	-- stuck?
	if (pos - self.LastPos).Magnitude > 0.6 then
		self.LastPos = pos
		self.LastProgress = now
		if self.Stuck > 0 and now - (self.StuckAt or 0) > 3 then
			self.Stuck = 0
		end
	elseif now - self.LastProgress > 0.9 then
		self.LastProgress = now
		self.Stuck += 1
		self.StuckAt = now
		self.Stats.Wedged += 1
		-- (where: v118, to find the corners that catch him in real games)
		local room = self.ctx and self.ctx.Rooms and self.ctx.Rooms.find(pos)
		local wkey = "Wedge_" .. (room and room.Name or (inGrid(pos) and "House" or "Out"))
		self.Stats[wkey] = (self.Stats[wkey] or 0) + 1
		-- (v180: and how his body was standing: anything but Running can't walk)
		local okS, st = pcall(function()
			return self.Humanoid:GetState().Name
		end)
		if okS and type(st) == "string" and st ~= "Running" and st ~= "RunningNoPhysics" then
			self.Stats["Wedge_As" .. st] = (self.Stats["Wedge_As" .. st] or 0) + 1
		end
		local nextWp = wps[math.min(self.Index, #wps)]
		local over, last = nil, false -- (where a hop would take him, and is that the corner itself)
		if self.Stuck >= 3 and self.OnHop and nextWp then
			if flat(nextWp - pos) < 9 and math.abs(nextWp.Y + ROOT - pos.Y) < 3 then
				over, last = nextWp, true
			else
				-- (it's far off: a couple of studs that way)
				local dir = Vector3.new(nextWp.X - pos.X, 0, nextWp.Z - pos.Z)
				over = dir.Magnitude > 0.1 and NavGrid.ready() and NavGrid.floorNear(pos + dir.Unit * 3, 3, pos) or nil
			end
		end
		if over then
			-- properly wedged: he goes over it, to the next corner (v177: he used to be put there when nobody was looking, ~8 times a night,
			-- and with someone looking he just stood there)
			self.Stats.Hop = (self.Stats.Hop or 0) + 1
			self.Stuck = 0
			self:_hop(over)
			if last then
				self.Index = math.min(self.Index + 1, #wps)
			end
		elseif self.Stuck >= 3 and nextWp and unseen(self.ctx, pos) and unseen(self.ctx, nextWp + Vector3.new(0, ROOT, 0)) then
			self.Stats.Slip += 1
			-- properly wedged and nobody's looking: slip along to the next corner
			local model = self.Root:FindFirstAncestorWhichIsA("Model")
			local at = nextWp + Vector3.new(0, ROOT + 0.1, 0)
			if model and flat(nextWp - pos) < 12 then
				local look = Vector3.new(nextWp.X - pos.X, 0, nextWp.Z - pos.Z)
				if look.Magnitude < 0.1 then
					look = Vector3.new(0, 0, -1)
				end
				model:PivotTo(CFrame.lookAt(at, at + look.Unit))
			end
			self:_plan()
		elseif self.Stuck >= 2 and self:_stepBack(pos, nextWp) then
			return
		elseif self.Goal then
			self:_plan()
		end
	end
end

function Navigator:isStuck(): boolean
	return self.Failed or self.Stuck >= 5
end

return Navigator
