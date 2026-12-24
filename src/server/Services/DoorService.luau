--[[
	DoorService — hinged doors with locks.

	Doors swing around their hinge (animated), carry a PathfindingModifier so the
	intruder can path through them, and emit noise when used.

	Lock types:
		Privacy  : thumb-turn, anyone can lock/unlock (bathrooms, bedrooms)
		Key      : needs the key item (office, basement) — HouseKeys opens everything
		Deadbolt : exterior thumb-turn, loud
]]

local TweenService = game:GetService("TweenService")
local PhysicsService = game:GetService("PhysicsService")

-- door leaves never physically block Curtis (he shoulders through a half-open door instead of
-- getting pinned behind it); players still bump into them as normal
pcall(function()
	PhysicsService:RegisterCollisionGroup("Doors")
	PhysicsService:RegisterCollisionGroup("Intruder")
	PhysicsService:CollisionGroupSetCollidable("Doors", "Intruder", false)
end)
-- (v172) everything of his but the root box: collides with nothing at all. Roblox's Humanoid turns CanCollide
-- back on for a Head, UpperTorso and LowerTorso every frame, whatever the rig says, and his head (8.5 to 9.8
-- studs up) ran into every 9.5-stud door frame and arch: ~16 wedges and 8 hidden "slips" a night in the logs,
-- none in the harness until navsim did the same
pcall(function()
	PhysicsService:RegisterCollisionGroup("IntruderGhost")
	for _, g in PhysicsService:GetRegisteredCollisionGroups() do
		PhysicsService:CollisionGroupSetCollidable("IntruderGhost", g.name, false)
	end
end)

local Doors = {}
local ctx

local byId = {}
local list = {}

local OPEN_ANGLE = math.rad(100)

function Doors.init(c)
	ctx = c
end

local function slamCfg()
	return ctx.Config.Slam or {}
end

function Doors.reset()
	byId = {}
	list = {}
end

-- (v182) who could slam a door on him right now: "SlamDoor" (the client's SLAM button)
function Doors.start()
	ctx.Remotes.SlamDoor.OnServerEvent:Connect(function(player)
		Doors.slam(player)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		Doors._forget(p)
	end)
	task.spawn(function()
		while true do
			task.wait(0.12)
			Doors._offer()
		end
	end)
end

local function doorCFrame(door, angle: number): CFrame
	return CFrame.new(door.Hinge) * CFrame.Angles(0, angle * door.Sign, 0) * CFrame.new(door.Offset)
end

local function applyAngle(door, angle: number)
	door.Angle = angle
	door.Model:PivotTo(doorCFrame(door, angle))
end

local function updatePrompts(door)
	if door.OpenPrompt then
		door.OpenPrompt.ActionText = door.IsOpen and "Close" or "Open"
	end
	if door.LockPrompt then
		door.LockPrompt.ActionText = door.Locked and "Unlock" or "Lock"
		door.LockPrompt.Enabled = not door.IsOpen
	end
end

local function tweenTo(door, target: number, time: number)
	door.Target = target
	if door.Tween then
		door.Tween:Cancel()
	end
	local value = Instance.new("NumberValue")
	value.Value = door.Angle
	local conn = value.Changed:Connect(function(v)
		applyAngle(door, v)
	end)
	local tw = TweenService:Create(value, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = target })
	door.Tween = tw
	tw.Completed:Connect(function()
		conn:Disconnect()
		value:Destroy()
		if door.Tween == tw then
			door.Tween = nil
		end
	end)
	tw:Play()
end

local function hasKey(player: Player, door): boolean
	if not door.Key then
		return true
	end
	return ctx.Inventory.has(player, door.Key) or ctx.Inventory.has(player, "HouseKeys")
end

--[[
	Create a door in a wall opening (from Builder.wall). spec is the Layout opening.
]]
function Doors.create(parent: Instance, op)
	local alongX = op.Axis == "X"
	local w, h = op.w - 0.15, op.h - 0.1
	local t = 0.35
	local wallDir = alongX and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
	local hingeEnd = op.hinge == "max" and 1 or -1
	local hinge = op.Center + wallDir * hingeEnd * (op.w / 2 - 0.05)
	local centerClosed = op.Center + Vector3.new(0, h / 2 + 0.02, 0)
	local offset = centerClosed - hinge

	-- rotation sign so the door swings to the requested side
	local sign
	if alongX then
		if hingeEnd == -1 then
			sign = op.into == "-" and 1 or -1
		else
			sign = op.into == "+" and 1 or -1
		end
	else
		if hingeEnd == -1 then
			sign = op.into == "+" and 1 or -1
		else
			sign = op.into == "-" and 1 or -1
		end
	end

	local model = Instance.new("Model")
	model.Name = "Door_" .. op.id
	model.Parent = parent

	local exterior = op.exterior == true
	-- (v145: interior doors in dark walnut, like Doors' hotel; the front and back doors stay painted)
	local color = exterior and Color3.fromRGB(70, 40, 35) or Color3.fromRGB(88, 58, 40)
	local panel = ctx.Builder.part(model, {
		Name = "Panel",
		Size = alongX and Vector3.new(w, h, t) or Vector3.new(t, h, w),
		CFrame = CFrame.new(centerClosed),
		Color = color,
		Material = Enum.Material.Wood,
	})
	model.PrimaryPart = panel
	panel.CollisionGroup = "Doors"
	-- inset panels for detail
	for i = -1, 1, 2 do
		local inset = alongX and Vector3.new(w * 0.7, h * 0.35, t + 0.08) or Vector3.new(t + 0.08, h * 0.35, w * 0.7)
		ctx.Builder.part(model, {
			Name = "Inset",
			Size = inset,
			CFrame = CFrame.new(centerClosed + Vector3.new(0, i * h * 0.22, 0)),
			Color = color:Lerp(Color3.new(0, 0, 0), 0.08),
			Material = Enum.Material.Wood,
			CanCollide = false,
			CanQuery = false,
		})
	end
	-- knob on the far side from the hinge
	local knobPos = centerClosed - wallDir * hingeEnd * (w / 2 - 0.5) + Vector3.new(0, -0.8, 0)
	for side = -1, 1, 2 do
		local off = alongX and Vector3.new(0, 0, side * (t / 2 + 0.15)) or Vector3.new(side * (t / 2 + 0.15), 0, 0)
		ctx.Builder.part(model, {
			Name = "Knob",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.45, 0.45, 0.45),
			CFrame = CFrame.new(knobPos + off),
			Color = Color3.fromRGB(190, 170, 110),
			Material = Enum.Material.Metal,
			CanCollide = false,
			CanQuery = false,
		})
	end

	local modifier = Instance.new("PathfindingModifier")
	modifier.Label = "Door"
	modifier.PassThrough = true
	modifier.Parent = panel

	local door = {
		Id = op.id,
		Name = op.name or op.id,
		Model = model,
		Panel = panel,
		Hinge = hinge,
		Offset = offset,
		Sign = sign,
		Angle = 0,
		-- how far it swings (a door that opens against a side wall stops short of it)
		OpenAngle = op.openDeg and math.rad(op.openDeg) or OPEN_ANGLE,
		IsOpen = false,
		Locked = op.locked == true,
		LockType = op.lock,
		Key = op.key,
		Exterior = exterior,
		Position = op.Center + Vector3.new(0, 3, 0),
		Axis = op.Axis,
	}
	byId[door.Id] = door
	table.insert(list, door)

	door.OpenPrompt = ctx.Interaction.prompt(panel, {
		Name = "DoorOpen",
		Action = "Open",
		Object = door.Name,
		Distance = 7,
	}, function(player)
		if door.IsOpen then
			Doors.close(door, player)
		else
			Doors.tryOpen(door, player)
		end
	end)

	if door.LockType then
		door.LockPrompt = ctx.Interaction.prompt(panel, {
			Name = "DoorLock",
			Action = door.Locked and "Unlock" or "Lock",
			Object = door.Name,
			Key = Enum.KeyCode.R,
			Hold = door.LockType == "Deadbolt" and 0.6 or 0.3,
			Distance = 6,
		}, function(player)
			Doors.toggleLock(door, player)
		end)
	end
	updatePrompts(door)
	return door
end

function Doors.get(id: string)
	return byId[id]
end

function Doors.all()
	return list
end

-- (v180) by: whoever opened it, when it was a player. Only a player's door is a noise he goes to: until v179 he heard his own too, and the
-- slam of every shut door he ran through on his way to you (45 studs) re-aimed the run at the door itself. He dropped you, paced round it
-- for a few seconds and went off somewhere else
function Doors.open(door, byWho: string?, fast: boolean?, by: Player?)
	if door.IsOpen then
		return
	end
	door.IsOpen = true
	door.Brace = nil
	tweenTo(door, door.OpenAngle, fast and 0.35 or 0.9)
	updatePrompts(door)
	local kind = byWho == "Player" and "Door" or "Intruder"
	if fast then
		ctx.Audio.playAt("DoorSlam", door.Position)
		ctx.Noise.emit(door.Position, ctx.Config.Noise.DoorSlam, kind)
	else
		-- he eases doors open; you only hear it if you're close
		local sneaky = byWho == "Intruder"
		ctx.Audio.playAt("DoorOpen", door.Position, { Caption = false, Volume = sneaky and 0.3 or nil, Range = sneaky and 30 or nil })
		ctx.Noise.emit(door.Position, ctx.Config.Noise.Door, kind, by)
	end
end

function Doors.close(door, player: Player?)
	if not door.IsOpen then
		return
	end
	-- (v182) shutting it on him with its prompt is a slam too
	if player and Doors.slamFor(player, 0) == door then
		Doors.slam(player)
		return
	end
	door.IsOpen = false
	tweenTo(door, 0, 0.8)
	updatePrompts(door)
	ctx.Audio.playAt("DoorClose", door.Position, { Caption = false })
	ctx.Noise.emit(door.Position, ctx.Config.Noise.Door, "Door", player)
end

-- yanked shut from the other side
function Doors.slamShut(door)
	door.IsOpen = false
	tweenTo(door, 0, 0.18)
	updatePrompts(door)
	ctx.Audio.playAt("DoorSlam", door.Position, { Volume = 1, CaptionText = "[The door is YANKED shut]" })
	ctx.Noise.emit(door.Position, ctx.Config.Noise.DoorSlam, "Intruder")
end

--[[
	SLAM THE DOOR (v182; v180-181 logs: 545 of 600 players who reached the dark were caught, nearly all of them out in the open, half died:
	there was no answer to being chased but a longer sprint, and a shut door held him 0.12 s).

	He's after someone, you've just run through an open doorway and he's still on the other side of it: the client offers SLAM (player
	attribute "SlamDoor"). It bangs shut in his face and holds him Config.Slam.Hold seconds from the moment he gets to it. He's a gentleman:
	he knocks, three times. A silence. Then the door jumps in its frame, twice, and bursts in. That's your time to hide or get away.
	The same door can't be slammed again for `Again` seconds (its latch is gone). A shut door nobody slammed is still nothing to him.
]]
local offered = {} -- player -> { Door, At }: what they were last offered (a tap a moment late still counts)

local function hold(): number
	local C = slamCfg()
	if workspace:GetAttribute("Nightmare") then
		return C.HoldNightmare or 1.6
	elseif workspace:GetAttribute("Difficulty") == "Hard" then
		return C.HoldHard or 2.4
	end
	return C.Hold or 3.4
end

-- how far through the doorway someone is: along the door's normal, and sideways from its middle
local function through(door, at: Vector3): (number, number)
	local off = at - door.Position
	if door.Axis == "X" then
		return off.Z, math.abs(off.X)
	end
	return off.X, math.abs(off.Z)
end

-- the open door this player could slam on him right now (slack: studs of forgiveness for a late tap)
function Doors.slamFor(player: Player, slack: number?)
	local C = slamCfg()
	local I = ctx.Intruder
	if C.Enabled == false or not (I and I.isHunting and I.isHunting()) then
		return nil
	end
	local st = I.getState()
	local him = (st == "Chase" or st == "Charge" or st == "Glare") and I.position() or nil
	local root = ctx.Util.getRoot(player)
	if not him or not root or player:GetAttribute("InGame") ~= true or player:GetAttribute("Captured") or player:GetAttribute("Dead")
		or player:GetAttribute("Hiding") or player:GetAttribute("Escaped") or player:GetAttribute("Monster") then
		return nil
	end
	local more = slack or 0
	local best, bestD = nil, (C.Reach or 9) + more
	for _, door in list do
		if door.IsOpen and not door.Exterior and (door.Target or door.Angle) > door.OpenAngle * 0.5
			and os.clock() - (door.SlamAt or -1e9) > (C.Again or 20) then
			local mine, side = through(door, root.Position)
			local his = through(door, him)
			local d = (root.Position - door.Position).Magnitude
			if d < bestD and side < (C.Side or 6) + more and math.abs(mine) >= (C.Clear or 1.4) - more * 0.3
				and mine * his < 0 and math.abs(root.Position.Y - door.Position.Y) < 5
				and math.abs(him.Y - door.Position.Y) < 9 and (him - door.Position).Magnitude < (C.HimWithin or 45)
				and Vector3.new(him.X - door.Position.X, 0, him.Z - door.Position.Z).Magnitude > (C.TooLate or 3.6) - more * 0.6 then
				best, bestD = door, d
			end
		end
	end
	return best
end

local function shakeNear(at: Vector3, amount: number, time: number)
	for _, p in ctx.Util.activePlayers() do
		local r = ctx.Util.getRoot(p)
		if r and (r.Position - at).Magnitude < 16 then
			ctx.Remotes.Shake:FireClient(p, amount, time)
		end
	end
end

function Doors.slam(player: Player): boolean
	local door = Doors.slamFor(player, 0)
	local was = offered[player]
	if not door and was and os.clock() - was.At < 0.6 then
		door = Doors.slamFor(player, 1.5)
	end
	if not door then
		return false
	end
	offered[player] = nil
	player:SetAttribute("SlamDoor", nil)
	door.IsOpen = false
	door.SlamAt = os.clock()
	door.Brace = { Hold = hold(), By = player, Until = nil }
	tweenTo(door, 0, 0.16)
	updatePrompts(door)
	ctx.Audio.playAt("DoorSlam", door.Position, { Volume = 1 })
	-- (he heard where it was: he's on his way there already. Anyone else's business it isn't)
	ctx.Noise.emit(door.Position, ctx.Config.Noise.DoorSlam, "Intruder")
	shakeNear(door.Position, 0.5, 0.25)
	if ctx.Interaction.act then
		ctx.Interaction.act(player, "Push")
	end
	if ctx.Journey and ctx.Journey.event then
		ctx.Journey.event(player, "Slam", door.Id)
	end
	return true
end

-- slammed and still holding (it hasn't been opened, and he's not been kept waiting out his time yet)
function Doors.braced(door): boolean
	local b = door.Brace
	return b ~= nil and not door.IsOpen and (b.Until == nil or os.clock() < b.Until) and os.clock() - (door.SlamAt or -1e9) < (slamCfg().Lapse or 14)
end

-- he's reached it: knock, knock, knock... then it comes in
local function batter(door)
	local b = door.Brace
	local t = b.Hold
	b.Until = os.clock() + t
	local function at(k: number, fn: () -> ())
		task.delay(t * k, function()
			if door.Brace == b and not door.IsOpen then
				fn()
			end
		end)
	end
	if t >= 2 then
		at(0.05, function()
			ctx.Audio.playAt("PoliteKnock", door.Position, { Volume = 1, CaptionText = "[He knocks. Three times]", CaptionRange = 40 })
		end)
	end
	for i, k in { 0.62, 0.8 } do
		at(k, function()
			ctx.Audio.playAt("DoorForce", door.Position, { Volume = 0.8 + i * 0.2, Pitch = 0.95 - i * 0.05, Caption = i == 1, CaptionText = "[BANG]" })
			shakeNear(door.Position, 0.35 + i * 0.15, 0.25)
			-- (it jumps in its frame)
			tweenTo(door, door.OpenAngle * (0.02 + 0.02 * i), 0.05)
			task.delay(0.07, function()
				if door.Brace == b and not door.IsOpen then
					tweenTo(door, 0, 0.12)
				end
			end)
		end)
	end
	at(1, function()
		door.Brace = nil
		Doors.open(door, "Intruder", true)
		ctx.Audio.playAt("DoorForce", door.Position, { Volume = 1, Pitch = 0.8, CaptionText = "[The door bursts in]", CaptionRange = 70 })
		shakeNear(door.Position, 0.9, 0.4)
	end)
end

-- (v172) ENDLESS: every way out of the house is nailed shut
local function nailed(door, player: Player): boolean
	if door.Exterior and ctx.Endless and ctx.Endless.active() then
		ctx.Audio.playAt("DoorRattle", door.Position, { Caption = false })
		ctx.Noise.emit(door.Position, ctx.Config.Noise.Door, "Rattle", player)
		ctx.Audio.caption(ctx.Story.Endless.Nailed, nil, nil, { player })
		return true
	end
	return false
end

function Doors.tryOpen(door, player: Player)
	if nailed(door, player) then
		return
	end
	if door.Locked then
		-- thumb-turn locks open from either side for players except keyed locks
		ctx.Audio.playAt("DoorRattle", door.Position, { Caption = false })
		ctx.Noise.emit(door.Position, ctx.Config.Noise.Door, "Rattle", player)
		if door.LockType == "Key" and not hasKey(player, door) then
			ctx.Audio.caption("It's locked. You need a key.", nil, nil, { player })
		else
			ctx.Audio.caption("It's locked. (Press R to unlock)", nil, nil, { player })
		end
		return
	end
	Doors.open(door, "Player", nil, player)
	if ctx.Director then
		ctx.Director.onDoorOpened(door, player)
	end
end

function Doors.toggleLock(door, player: Player)
	if door.IsOpen or nailed(door, player) then
		return
	end
	if door.LockType == "Key" and not hasKey(player, door) then
		ctx.Audio.caption("You need the key for this lock.", nil, nil, { player })
		return
	end
	door.Locked = not door.Locked
	updatePrompts(door)
	local loud = door.LockType == "Deadbolt"
	ctx.Audio.playAt("Deadbolt", door.Position, { Caption = false })
	ctx.Noise.emit(door.Position, loud and ctx.Config.Noise.Deadbolt or 6, "Lock", player)
	ctx.Audio.caption(door.Locked and ("Locked: " .. door.Name) or ("Unlocked: " .. door.Name), nil, nil, { player })
	if ctx.Director then
		ctx.Director.onDoorLockChanged(door, player)
	end
end

function Doors.setLocked(door, locked: boolean)
	door.Locked = locked
	updatePrompts(door)
end

-- Silent partial open (used by the Director when nobody is looking)
function Doors.setAjar(door, degrees: number)
	door.IsOpen = true
	tweenTo(door, math.rad(degrees), 2.5)
	updatePrompts(door)
end

--[[
	Intruder use: returns the seconds he must wait before walking through.
	Locked doors get forced (loud) unless it's a thumb-turn on his side.
]]
function Doors.intruderOpen(door, hurry: boolean?): number
	if door.IsOpen then
		-- ajar (or swinging shut): he pushes it the rest of the way
		if (door.Target or door.Angle) < door.OpenAngle * 0.75 then
			tweenTo(door, door.OpenAngle, hurry and 0.3 or 0.7)
			ctx.Audio.playAt("DoorOpen", door.Position, { Volume = 0.5, Caption = false })
		end
		return 0
	end
	-- (v182) slammed in his face: it holds him
	if Doors.braced(door) then
		if not door.Brace.Until then
			batter(door)
		end
		return math.max(0.05, door.Brace.Until - os.clock()) + 0.12
	end
	door.Brace = nil
	-- (v177: running after you he goes through a door, he doesn't stop at it)
	local wait = hurry and 0.12 or 0.4
	if door.Locked then
		if door.LockType == "Deadbolt" or door.LockType == "Privacy" then
			-- he picks privacy locks with a coin / knows the deadbolts; a short pause
			wait = door.LockType == "Privacy" and 2.5 or 1.2
			ctx.Audio.playAt("DoorRattle", door.Position)
			ctx.Noise.emit(door.Position, ctx.Config.Noise.Door, "Intruder")
		else
			wait = ctx.Config.Intruder.ForceLockTime
			ctx.Audio.playAt("DoorForce", door.Position)
			ctx.Noise.emit(door.Position, 60, "Intruder")
		end
		door.Locked = false
	end
	task.delay(wait, function()
		if not door.IsOpen then
			Doors.open(door, "Intruder", hurry)
		end
	end)
	return wait + (hurry and 0.16 or 0.3)
end

function Doors._offer()
	for _, p in game:GetService("Players"):GetPlayers() do
		local door = Doors.slamFor(p, 0)
		if door then
			offered[p] = { Door = door, At = os.clock() }
		end
		local id = door and door.Id or nil
		if p:GetAttribute("SlamDoor") ~= id then
			p:SetAttribute("SlamDoor", id)
			if id and ctx.Journey and ctx.Journey.count then
				ctx.Journey.count(p, "SlamAsk")
			end
		end
	end
end

function Doors._forget(p: Player)
	offered[p] = nil
end

-- closed, or only ajar: anything that stands in his way through the doorway
function Doors.nearestClosed(pos: Vector3, radius: number)
	local best, bestD = nil, radius
	for _, door in list do
		if not door.IsOpen or (door.Target or door.Angle) < door.OpenAngle * 0.75 then
			local d = (door.Position - pos).Magnitude
			if d < bestD then
				best, bestD = door, d
			end
		end
	end
	return best
end

return Doors
