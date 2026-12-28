--[[
	Intruder — Curtis Vane. A state machine with perception (see GDD §4).

	Modes (set by the Director): Offstage (acts I-II), Lurk (glimpses, before the hunt),
	Hunt (from the blackout on).

	The hunt: he always knows roughly where everyone who isn't hiding is (where they were a
	few seconds ago) and comes for the nearest at a run. Once he sees you he's faster than you.
	The only way out is to break his line of sight and hide somewhere he didn't see you go;
	then he searches nearby hiding spots, gives up, and backs off for a while before the next
	hunt. States: Prowl, Chase, Search, CheckSpot, Withdraw, Retreat, Stunned, Trapped, plus
	Lurk/Offstage/Gone/Stopped.
]]

local RunService = game:GetService("RunService")

local Perception = require(script.Parent.Perception)
local Navigator = require(script.Parent.Navigator)
local NavGrid = require(script.Parent.NavGrid)
local Rig = require(script.Parent.Rig)

local Intruder = {}
local ctx

local V = Vector3.new
local OFFSTAGE = CFrame.new(220, -40, 220)
local ANIMS = {
	Idle = "rbxassetid://507766388",
	Walk = "rbxassetid://507777826",
	Run = "rbxassetid://507767714",
}

local S: any = {}
local tune: () -> any
local charge: (Vector3, Player?, boolean?) -> ()
local inspect: (any, number?) -> ()
local grabAnyone: () -> boolean
local patrolRoute: () -> { Vector3 }
local unstick: (string) -> ()
local trySurprise: () -> boolean
local watchPeekers: (number, CFrame) -> ()
local SURPRISE_FIRST = 22 -- (seconds into the hunt before the first surprise)
local chaseSpeed: (Player?, boolean?) -> number
local STATES: { [string]: (number, { Player }) -> () } = {}

local function fresh()
	return {
		Mode = "Offstage",
		State = "Offstage",
		Data = {},
		StateStart = os.clock(),
		Model = nil,
		Humanoid = nil,
		Root = nil,
		Head = nil,
		Face = nil,
		Nav = nil,
		InHouse = false,
		Entering = false,
		Memory = {},
		SawHide = {},
		HeardHide = {}, -- spot -> time he heard someone in it (a door, a gasp, breathing)
		SpotCooldown = {}, -- spot -> don't go back to it before this time
		NearWarned = {}, -- player -> time we last told them he's right outside
		Noises = {},
		Visible = {},
		LastCaptiveCheck = os.clock(),
		ChaseCooldownUntil = 0,
		-- the hunt
		Trails = {},
		WasHidden = {},
		UnhidAt = {},
		Ignore = {},
		Spared = {}, -- player -> until when: just broke free, he can't see, hear or grab them
		StungAt = {},
		LastFelt = {},
		HuntTarget = nil,
		Waves = 0,
		Frenzy = false,
		HideStale = {}, -- (v125) player -> { Spot, Since, Stage, Next, Warned }: how long they've camped one spot
		FinalRun = nil, -- (v125) the police are out front: until when he goes for everyone still inside
		FinalNext = 0,
		NextSense = nil, -- (v126) when he next sprints at someone's current position
		SensedAt = {}, -- player -> when he last went for them that way
		GlaredAt = {}, -- [Player] = when he last stared at them (v172)
		NextPursue = 0, -- (v127) when he next starts running after someone
		PursueTarget = nil,
		PursueUntil = 0,
		PursueTold = {}, -- player -> when they were last told he's after them
		LeftAlone = {}, -- (v128) player -> until when his runs don't pick them (just freed)
		Tracks = {},
		CurrentTrack = nil,
		StepClock = 0,
		CaptionClock = 0,
	}
end

function Intruder.init(c)
	ctx = c
	Perception.init(c)
	S = fresh()
end

-- the DOORS-Figure brain (hunts by sound) or the classic one (always feels where you are)
local function figure(): boolean
	return ctx.Config.Intruder.Brain == "Figure"
end

-- Config.Intruder, with the night's difficulty laid over it (Config.Difficulty.<name>.Intruder)
local tuned, tunedFor = nil, nil
local slowed, slowedFor = nil, nil
tune = function(): any
	local d = workspace:GetAttribute("Difficulty") or "Normal"
	local nightmare = workspace:GetAttribute("Nightmare") == true
	local key = nightmare and d .. "+Nightmare" or d
	-- (v172) ENDLESS: his numbers for the level it's got to (EndlessService.curve)
	local endless = ctx.Endless ~= nil and ctx.Endless.active()
	if endless then
		key = "Endless" .. ctx.Endless.level()
	end
	if endless and (tunedFor ~= key or not tuned) then
		tunedFor = key
		tuned = ctx.Endless.curve(ctx.Endless.level())
	elseif tunedFor ~= key or not tuned then
		tunedFor = key
		tuned = table.clone(ctx.Config.Intruder)
		local diff = ctx.Config.Difficulty and ctx.Config.Difficulty[d]
		for k, v in (diff and diff.Intruder) or {} do
			tuned[k] = v
		end
		-- (NIGHTMARE: Hard, and this on top)
		local nm = nightmare and ctx.Config.Difficulty and ctx.Config.Difficulty.Nightmare
		for k, v in (nm and nm.Intruder) or {} do
			tuned[k] = v
		end
	end
	-- tasered: every speed of his at SlowFactor for a while
	if S.SlowUntil and os.clock() < S.SlowUntil then
		if slowedFor ~= tuned then
			slowedFor = tuned
			slowed = table.clone(tuned)
			for k, v in slowed do
				if type(v) == "number" and string.sub(k, -5) == "Speed" then
					slowed[k] = v * ctx.Config.Taser.SlowFactor
				end
			end
		end
		return slowed
	end
	return tuned
end

---------------------------------------------------------------------------
-- The rig
---------------------------------------------------------------------------
local function blockRig(): Model
	local B = ctx.Builder
	local model = Instance.new("Model")
	local jacket, jeans, skin = Color3.fromRGB(62, 60, 50), Color3.fromRGB(45, 50, 60), Color3.fromRGB(196, 160, 130)
	local root = B.part(model, { Name = "HumanoidRootPart", Size = V(2, 2, 1), Transparency = 1, Anchored = false, CanCollide = false })
	local torso = B.part(model, { Name = "Torso", Size = V(2, 2, 1), Color = jacket, Anchored = false })
	local head = B.part(model, { Name = "Head", Size = V(1.2, 1.2, 1.2), Color = skin, Anchored = false })
	local parts = {
		{ torso, CFrame.new() },
		{ head, CFrame.new(0, 1.6, 0) },
		{ B.part(model, { Name = "Left Arm", Size = V(1, 2, 1), Color = jacket, Anchored = false }), CFrame.new(-1.5, 0, 0) },
		{ B.part(model, { Name = "Right Arm", Size = V(1, 2, 1), Color = jacket, Anchored = false }), CFrame.new(1.5, 0, 0) },
		{ B.part(model, { Name = "Left Leg", Size = V(1, 2, 1), Color = jeans, Anchored = false }), CFrame.new(-0.5, -2, 0) },
		{ B.part(model, { Name = "Right Leg", Size = V(1, 2, 1), Color = jeans, Anchored = false }), CFrame.new(0.5, -2, 0) },
	}
	for _, entry in parts do
		entry[1].CFrame = root.CFrame * entry[2]
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = entry[1]
		w.Parent = entry[1]
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.HipHeight = 0
	hum.Parent = model
	model.PrimaryPart = root
	return model
end

local function buildRig(): Model
	local ok, result = pcall(Rig.build, ctx.Builder)
	local model = (ok and result) or blockRig()
	if not ok then
		warn("[Intruder] rig failed, using the block rig: " .. tostring(result))
	end
	model.Name = "Curtis"
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.NameDisplayDistance = 0
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.MaxHealth = 1e9
	hum.Health = 1e9
	hum.WalkSpeed = tune().WalkSpeed
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
	return model
end

local function loadAnims()
	local hum = S.Humanoid :: Humanoid
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	if hum.RigType ~= Enum.HumanoidRigType.R15 or (S.Model and S.Model:GetAttribute("Creature")) then
		return
	end
	for name, id in ANIMS do
		local ok, track = pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = id
			return (animator :: Animator):LoadAnimation(a)
		end)
		if ok and track then
			track.Looped = true
			S.Tracks[name] = track
		end
	end
end

local function playTrack(name: string, speed: number?)
	local track = S.Tracks[name]
	if not track then
		return
	end
	if S.CurrentTrack ~= track then
		if S.CurrentTrack then
			S.CurrentTrack:Stop(0.25)
		end
		track:Play(0.25)
		S.CurrentTrack = track
	end
	if speed then
		track:AdjustSpeed(speed)
	end
end

local onClimb: (Vector3, boolean, boolean) -> number? -- (v158, set below: the ladder climb)
local pounce: (Vector3, number, number, (() -> ())?) -> () -- (v177, set below: one leap, from where he is to a spot on the floor)

local function ensureModel()
	S.Bells = ctx.Winter ~= nil and ctx.Winter.live() -- (v176: the sleigh bells on his lantern)
	if S.Model and S.Model.Parent then
		return
	end
	local model = buildRig()
	model:PivotTo(OFFSTAGE)
	model.Parent = ctx.World.folder()
	S.Model = model
	S.Humanoid = model:FindFirstChildOfClass("Humanoid")
	S.Root = model:FindFirstChild("HumanoidRootPart")
	-- (S.Head: his eyes for everything the server works out; S.Face: the real head, for the jumpscare)
	S.Head = model:FindFirstChild("Eyes", true) or model:FindFirstChild("Head")
	S.Face = model:FindFirstChild("Head")
	S.Root.Anchored = true
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = d == S.Root and "Intruder" or "IntruderGhost" -- (DoorService: only the root box bumps into things)
		end
	end
	S.Nav = Navigator.new(ctx, S.Humanoid, S.Root)
	-- (v158) the hatch's ladder on a route between the house and the attic: the creak, a beat (whoever's up there is told to
	-- hide, the "!" on the hiding spots), then he's through. Returns how long the climb takes.
	S.Nav.OnClimb = function(to: Vector3, up: boolean, starting: boolean): number?
		return onClimb(to, up, starting)
	end
	-- (v177) off the furniture, or over what he's caught on: a pounce to that spot of the floor, the route goes on from there
	S.Nav.OnHop = function(to: Vector3)
		pounce(to, math.max(S.Root.Position.Y - Rig.RootY, to.Y) + 1.2, 0.4)
	end
	S.Tracks = {}
	S.CurrentTrack = nil
	loadAnims()
	-- heavy, slow breathing that carries a few steps: the sound of him right outside the closet
	if S.Head then
		ctx.Audio.loopOn("IntruderBreath", S.Head, { Caption = false })
	end
end

local function setState(name: string, data: any?)
	-- (walking away from a hiding spot he was listening at: the heartbeat minigame is over)
	if S.State == "Inspect" and S.Data and S.Data.Occupant and ctx.Heartbeat then
		ctx.Heartbeat.stop(S.Data.Occupant)
	end
	S.State = name
	S.Data = data or {}
	S.StateStart = os.clock()
	workspace:SetAttribute("IntruderState", name)
	if ctx.Config.Debug then
		print("[Intruder] -> " .. name)
	end
end


local function park()
	if S.Model then
		S.Nav:stop()
		S.Root.Anchored = true
		S.Model:PivotTo(OFFSTAGE)
	end
	S.InHouse = false
end

-- (v122) unanchored again: his physics stay on the server
local function serverOwn()
	pcall(function()
		if S.Root and not S.Root.Anchored then
			S.Root:SetNetworkOwner(nil)
		end
	end)
end

local function placeAt(pos: Vector3, look: Vector3?)
	ensureModel()
	S.Root.Anchored = false
	-- stand him on the floor under `pos` (markers are a few studs up; his root is higher than
	-- a player's)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { S.Model }
	local hit = workspace:Raycast(pos + V(0, 1, 0), V(0, -10, 0), params)
	local rootY = (S.Humanoid and S.Humanoid.HipHeight or Rig.HipHeight) + S.Root.Size.Y / 2
	if hit then
		pos = V(pos.X, hit.Position.Y + rootY + 0.05, pos.Z)
	end
	local lookAt = look and V(look.X, pos.Y, look.Z) or (pos + V(0, 0, -1))
	if (lookAt - pos).Magnitude < 0.01 then
		lookAt = pos + V(0, 0, -1)
	end
	S.Model:PivotTo(CFrame.lookAt(pos, lookAt))
	pcall(function()
		S.Root:SetNetworkOwner(nil)
	end)
	-- (v180) on his feet at once: 53 of 82 hunts logged him standing where he came in for his first ~2.5 s (his body had only ever been
	-- parked, anchored, till then)
	pcall(function()
		S.Humanoid:ChangeState(Enum.HumanoidStateType.Running)
	end)
	S.InHouse = true
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function now()
	return os.clock()
end

--[[
	What he says (v106; Story.HisLines): a line in his voice for everyone near him (client Voices:
	only heard within earshot, quieter through walls). Only once he's hunting in the house, never
	twice in a row, at least Gap s apart (force: a moment that shouldn't wait, like a grab).
]]
local function speak(kind: string, force: boolean?): boolean
	local L = ctx.Story.HisLines
	local lines = L and L[kind]
	if not lines or #lines == 0 or S.Mode ~= "Hunt" or not S.InHouse or not S.Model then
		return false
	end
	local t = now()
	S.SpokeAt = S.SpokeAt or {}
	if not force and t - (S.LastSpoke or -1e9) < L.Gap then
		return false
	end
	if t - (S.SpokeAt[kind] or -1e9) < (L.Every[kind] or 15) then
		return false
	end
	local i = math.random(1, #lines)
	if lines[i] == S.LastLine and #lines > 1 then
		i = i % #lines + 1
	end
	S.LastLine = lines[i]
	S.LastSpoke = t
	S.SpokeAt[kind] = t
	S.Spoken = (S.Spoken or 0) + 1
	local remote = ctx.Remotes.HisVoice
	if remote then
		remote:FireAllClients(lines[i], kind)
	end
	return true
end
Intruder._speak = speak -- (tests)

local function pos(): Vector3
	return S.Root.Position
end

onClimb = function(to: Vector3, up: boolean, starting: boolean): number?
	local L = ctx.Layout.Attic
	if starting then
		ctx.Audio.playAt("HatchCreak", L.HatchTop, {
			CaptionText = up and "[The ladder creaks. Someone is climbing up]" or "[The ladder creaks. Something going down]",
			CaptionRange = 60,
		})
		if up and ctx.AtticRun and ctx.AtticRun.ladder then
			ctx.AtticRun.ladder()
		end
		local secs = up and ((ctx.Config.Attic and ctx.Config.Attic.LadderUp) or 3) or 1.4
		-- (v165) he climbs where you can see it: from the ladder's foot, up through the hatch, onto the attic floor (or the other
		-- way), in steps, instead of standing still and then being somewhere else
		if S.Model and S.Root then
			local foot = up and L.HatchBelow or L.HatchTop
			local opening = V(L.HatchTop.X, (L.HatchTop.Y + L.HatchBelow.Y) / 2, (L.HatchTop.Z + L.HatchBelow.Z) / 2)
			local route = { pos(), V(opening.X, foot.Y + 2, opening.Z), V(opening.X, (up and L.HatchTop.Y or L.HatchBelow.Y) - 2, opening.Z), to + V(0, 2, 0) }
			if not up then
				route = { pos(), V(opening.X, L.HatchTop.Y + 1, opening.Z), V(opening.X, L.HatchBelow.Y + 4, opening.Z), to + V(0, 2, 0) }
			end
			S.Root.Anchored = true
			S.Climbing = true
			local start = now()
			local steps = math.max(6, math.floor(secs * 12))
			for k = 1, steps do
				task.delay(secs * k / steps, function()
					if not S.Climbing or not S.Model then
						return
					end
					-- (along the three legs, a little jerk to every rung)
					local t = k / steps
					local seg = math.min(3, math.floor(t * 3) + 1)
					local u = math.clamp(t * 3 - (seg - 1), 0, 1)
					local a, b = route[seg], route[seg + 1]
					local p = a:Lerp(b, u)
					local face = up and V(0, 0, -1) or V(0, 0, 1)
					S.Model:PivotTo(CFrame.lookAt(p, p + face))
				end)
			end
			local _ = start
		end
		return secs
	end
	S.Climbing = nil
	if S.Root then
		S.Root.Anchored = false
	end
	local goal = S.Nav.Goal
	placeAt(to + V(0, 0.2, 0), goal)
	S.Progress = { Pos = pos(), T = now() }
	if not up and ctx.AtticRun and ctx.AtticRun.downAgain then
		ctx.AtticRun.downAgain()
	end
	return nil
end

local function rootOf(p: Player): BasePart?
	return ctx.Util.getRoot(p)
end

-- just broke free (Intruder.spare): a head start out of the basement
local function spared(p: Player?): boolean
	return p ~= nil and S.Spared ~= nil and now() < (S.Spared[p] or 0)
end

-- (v177) where the ones he can't see or hear right now are
local function sparedAt(): { Vector3 }
	local list = {}
	for p in S.Spared or {} do
		local r = spared(p) and p.Parent and not p:GetAttribute("Captured") and rootOf(p)
		if r then
			table.insert(list, r.Position)
		end
	end
	return list
end

local function valid(p: Player?): boolean
	return p ~= nil and p.Parent ~= nil and p:GetAttribute("InGame") == true and not p:GetAttribute("Captured")
		and not p:GetAttribute("Escaped") and not p:GetAttribute("AdminGhost") and ctx.Util.isAlive(p)
		and not spared(p)
end

-- (v135, the owner: "scarier sound effects... actually scary") a run is heard: bones cracking as he goes, and
-- once he's close, a shriek right behind the one he's after (at most every 20 s each)
local soundDice = Random.new() -- (its own dice: the night's other rolls stay as they were)

-- (v136, a player: "how is it scary but fair when the ghost can literally find you when you're standing completely
-- still") how long each player has stayed put (sampled every tick of his brain); someone keeping still, flashlight off,
-- isn't run at exactly: his runs go to a guess nearby and don't follow them while they stay still
local function stillFor(p: Player): number
	S.StillAt = S.StillAt or {}
	local r = rootOf(p)
	if not r then
		return 0
	end
	local rec = S.StillAt[p]
	if not rec or (r.Position - rec.Pos).Magnitude > 1.2 then
		S.StillAt[p] = { Pos = r.Position, T = now() }
		return 0
	end
	return now() - rec.T
end
local function keepingStill(p: Player?): boolean
	if not p or p:GetAttribute("FlashlightOn") or p:GetAttribute("Hiding") then
		return false
	end
	return stillFor(p) >= (tune().StillAfter or math.huge)
end
local function runAim(p: Player, at: Vector3): Vector3
	local miss = tune().StillMiss
	if not miss or not keepingStill(p) then
		return at
	end
	local a = soundDice:NextNumber() * math.pi * 2
	return at + V(math.cos(a) * miss, 0, math.sin(a) * miss)
end
-- the run lines ("Footsteps. Running.", "He's after me.") at most every Thoughts.RunLineGap s per player
local function runLine(p: Player, line: string?)
	S.RunToldAt = S.RunToldAt or {}
	if now() - (S.RunToldAt[p] or -1e9) < (ctx.Config.Thoughts.RunLineGap or 0) then
		return
	end
	S.RunToldAt[p] = now()
	ctx.Director.think(p, line)
end
Intruder._keepingStill = keepingStill -- (tests)
-- (v143, the owner: "much better sounds") his breathing in three takes, not the same breath every time
local BREATHS = { "ManWhisper", "Breath2", "Breath3" }
local function breathKey(): string
	return BREATHS[soundDice:NextInteger(1, #BREATHS)]
end
local function runSounds(target: Player?)
	if not (S.Head and target and valid(target)) then
		return
	end
	local hr = rootOf(target)
	local dd = hr and (hr.Position - pos()).Magnitude or math.huge
	-- (v174) the lantern, jolting on its handle under the run, every couple of seconds while you're within earshot
	if dd < 50 and now() >= (S.NextRattle or 0) then
		S.NextRattle = now() + 1.6 + soundDice:NextNumber() * 1.4
		ctx.Audio.playAt("LanternRattle", pos() - V(0, 1.5, 0), { Pitch = 0.95 + soundDice:NextNumber() * 0.2, Caption = false })
	end
	if dd < 45 and now() >= (S.NextCrack or 0) then
		S.NextCrack = now() + 2.2 + soundDice:NextNumber() * 2.5
		ctx.Audio.playAt("BoneCrack" .. soundDice:NextInteger(1, 2), S.Head.Position - V(0, 2, 0), { Caption = false })
	end
	S.CloseSting = S.CloseSting or {}
	if dd < 16 and now() - (S.CloseSting[target] or -1e9) > 20 then
		S.CloseSting[target] = now()
		-- (v143: the pterodactyl screech and a pained, wheezing demon's, by turns)
		S.CloseFlip = not S.CloseFlip
		ctx.Audio.playAt(S.CloseFlip and "DemonScreech" or "Screech", S.Head.Position, { CaptionText = "[A shriek, right behind you]", CaptionRange = 30 })
		ctx.Remotes.Shake:FireClient(target, 0.8, 0.5)
		ctx.PlayerState.addNerve(target, -6)
	end
end

local function faceToward(target: Vector3)
	local p = pos()
	local flat = V(target.X, p.Y, target.Z)
	if (flat - p).Magnitude > 0.1 then
		S.Root.CFrame = CFrame.lookAt(p, flat)
	end
end

local function observers(): { Player }
	local list = {}
	for _, p in ctx.Util.sessionPlayers() do
		if not p:GetAttribute("Escaped") and Perception.playerSees(p, S.Head.Position, S.Model) then
			table.insert(list, p)
		end
	end
	return list
end

-- With the hatch shut nobody can be followed into the attic: aim for the landing under it instead.
-- (v177, the owner's screenshot: him standing under the open hatch looking up, "He isn't even trying to catch me half the time.
-- After he climbs up doesn't even do anything": this sent every chase after someone in the attic to that landing, hatch open or
-- not, and once he was up there with you it sent him to the landing again. The navigator climbs the ladder itself since v158)
local function reachable(p: Vector3): Vector3
	if ctx.Rooms.floorOf(p) == "Attic" and not (NavGrid.ready() and workspace:GetAttribute("AtticHatchOpen") ~= false)
		and not Navigator._inAttic(pos()) then
		local h = ctx.Layout.AtticHatch
		return V((h.x0 + h.x1) / 2 - 3, 18, (h.z0 + h.z1) / 2)
	end
	return p
end

local function nodes(filter: ((any) -> boolean)?)
	local out = {}
	for _, n in ctx.Layout.Nodes do
		if not filter or filter(n) then
			table.insert(out, n)
		end
	end
	return out
end

local function minPlayerDistance(p: Vector3): number
	local best = math.huge
	for _, pl in ctx.Util.activePlayers() do
		local r = rootOf(pl)
		if r then
			best = math.min(best, (r.Position - p).Magnitude)
		end
	end
	return best
end

-- the shadow node that is farthest from everyone (at least minDist away if possible)
local function farNode(): Vector3
	local best, bestD = nil, -1
	for _, n in nodes(function(n)
		return n.Shadow
	end) do
		local d = minPlayerDistance(n.Pos)
		if d > bestD then
			best, bestD = n, d
		end
	end
	return best and best.Pos or ctx.Layout.Attic.GarageHatchBelow
end

local function pickTarget(visible: { Player }): Player?
	local best, bestScore = nil, -math.huge
	for _, p in visible do
		local r = rootOf(p)
		if r then
			local score = -(r.Position - pos()).Magnitude
			if ctx.PlayerState.friendsNear(p) == 0 then
				score += 40
			end
			score += (100 - (p:GetAttribute("Nerve") or 100)) * 0.2
			if score > bestScore then
				best, bestScore = p, score
			end
		end
	end
	return best
end

local function follow(target: Vector3, speed: number)
	local d = S.Data
	local p = pos()
	target = reachable(target)
	-- a straight run he can actually walk (no wall, no furniture, no ledge in the way): straight there
	local direct
	if NavGrid.ready() then
		direct = (target - p).Magnitude < 40 and NavGrid.straight(p, target)
	else
		direct = math.abs(target.Y - p.Y) < 5 and (target - p).Magnitude < 30
			and Perception.clear(S.Head.Position, target + V(0, 1, 0), { S.Model }, nil)
	end
	if direct then
		S.Nav:moveDirect(target, speed)
		d.PathGoal = nil
		return
	end
	if not d.PathGoal or S.Nav.Arrived or now() - (d.LastPath or 0) > 1 or (d.PathGoal - target).Magnitude > 4 then
		d.PathGoal = target
		d.LastPath = now()
		S.Nav:goTo(target, { Speed = speed, Tolerance = 2, Hurry = speed >= 8.5 })
	else
		S.Humanoid.WalkSpeed = speed
	end
end

local function retreat(from: Vector3?, duration: number?, goal: Vector3?, blind: number?)
	-- (blind: only for the first few seconds does he walk past people. 13 Oct, the owner, standing
	-- right in front of him while he walked off: "why isn't he chasing me, I'm so close")
	setState("Retreat", { Goal = goal or farNode(), Duration = duration or 20, From = from, BlindUntil = now() + (blind or tune().RetreatBlind or 4) })
	S.Nav:goTo(S.Data.Goal, { Speed = tune().ChargeSpeed, Tolerance = 3, Hurry = true })
end

-- the boiler room, where captives are held
local function boilerPos(): Vector3?
	local boiler = ctx.Rooms.ByName.Boiler
	return boiler and V(boiler.Center.X, -10, boiler.Center.Z) or nil
end

-- Someone's just been zip-tied (Capture teleports them to the boiler room). He doesn't hang around
-- down there: he heads off somewhere dark on another floor, far from the boiler room, and for
-- CaptiveGrace seconds he ignores the basement altogether (their struggling included), so they and
-- their friends get a real chance to cut them free.
local function afterCapture(who: Player?)
	local I = tune()
	S.CaptiveGraceUntil = now() + (I.CaptiveGrace or 0)
	S.LastCaptiveCheck = now()
	local boiler = boilerPos()
	local best, bestScore = nil, -math.huge
	for _, n in ctx.Layout.Nodes do
		if n.Room ~= "Basement" and n.Room ~= "Boiler" then
			local score = (boiler and (n.Pos - boiler).Magnitude or 0) + (n.Shadow and 15 or 0) + math.random() * 20
			if score > bestScore then
				best, bestScore = n, score
			end
		end
	end
	retreat(nil, I.RetreatAfterCapture, best and best.Pos or nil)
	-- (tell them: this is the moment)
	if who then
		task.delay(6, function()
			if who.Parent and who:GetAttribute("Captured") and now() < (S.CaptiveGraceUntil or 0) then
				ctx.Director.think(who, "His footsteps are going back up the stairs. Struggle. NOW.")
			end
		end)
	end
end

local function inCaptiveGrace(): boolean
	return now() < (S.CaptiveGraceUntil or 0)
end

-- the owner's "can't be caught" switch (admin panel): he still comes for them and grabs, and nothing happens
local function grabFails(target: Player): boolean
	if not target:GetAttribute("AdminGod") then
		return false
	end
	S.GodGrab = S.GodGrab or {}
	if now() - (S.GodGrab[target] or -1e9) > 2.5 then
		S.GodGrab[target] = now()
		ctx.Remotes.Shake:FireClient(target, 0.6, 0.4)
		if S.Head then
			ctx.Audio.playAt("Growl", S.Head.Position, { Caption = false })
		end
		ctx.Audio.caption("[He grabs you. Nothing happens. (Admin: can't be caught)]", nil, nil, { target })
	end
	return true
end

-- is there no floor for him within his ordinary arm's length of them?
local function perched(r: BasePart): boolean
	if not NavGrid.ready() then
		return false
	end
	if r.Position.Y - pos().Y > 2.6 then
		return true
	end
	local feet = r.Position.Y - 3
	return NavGrid.floorNear(r.Position + V(0, Rig.RootY - 3, 0), 3.6, nil, function(q)
		return math.abs(q.Y - feet) < 4 -- (not the cellar's floor, under this one)
	end) == nil
end

local tryGrab: (Player, boolean?) -> boolean

--[[
	(v177) Within his arm's reach: close to him, with nothing solid between (never through a wall or a shut door).
	And nowhere is safe from him: up on a wardrobe or the car, in the middle of a table, in the corner behind the workbench, where he can't
	walk up to you, he stops at the foot of it, looks at you for a moment (`Wait`: get down and run), then goes for you in one leap. He used to
	run round the car after its nearest side for as long as someone shuffled about on its roof.
]]
local REACH = { Flat = 9.5, Up = 9.5, Down = 3, Wait = 0.9 }
local function inReach(target: Player, r: BasePart): boolean
	local here = pos()
	local off = r.Position - here
	local flat = V(off.X, 0, off.Z).Magnitude
	local near = off.Magnitude <= tune().GrabRange
	if not near and (S.Leaping or S.Climbing or flat > REACH.Flat or off.Y > REACH.Up or off.Y < -REACH.Down) then
		return false
	end
	-- (over a chair back or a table is fine: from his chest or his head to their middle or their head)
	local ignore: { Instance } = { S.Model }
	for _, p in ctx.Util.activePlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local open = false
	for _, h in { V(0, 0, 0), V(0, 3.4, 0) } do
		for _, k in { V(0, 0, 0), V(0, 1.6, 0) } do
			open = open or Perception.clear(here + h, r.Position + k, ignore, nil)
		end
	end
	if near or not open then
		return open
	end
	local n = S.Near
	if n and n.Who == target and now() - n.Checked < 0.25 then
		n.Last = now()
	elseif perched(r) then
		if not n or n.Who ~= target or now() - n.Last > 0.6 then
			n = { Who = target, At = now() }
			S.Near = n
		end
		n.Last = now()
		n.Checked = now()
	else
		S.Near = nil
		return false
	end
	if now() - n.At < REACH.Wait then
		return false
	end
	-- (just short of them, at their feet: off again with a hop once he's done: Navigator)
	S.Near = nil
	S.LastLeap = now()
	S.Nav:stop()
	speak("Grab")
	local feet = r.Position.Y - 3
	local dir = V(off.X, 0, off.Z)
	local short = r.Position - (dir.Magnitude > 0.1 and dir.Unit * math.min(1.8, dir.Magnitude) or V())
	pounce(V(short.X, feet, short.Z), math.max(feet, here.Y - Rig.RootY) + 1, 0.4, function()
		local rr = valid(target) and not target:GetAttribute("Hiding") and rootOf(target)
		local d = rr and rr.Position - pos()
		if d and V(d.X, 0, d.Z).Magnitude < 4.5 and math.abs(d.Y) < 5.5 then
			tryGrab(target, true)
		end
	end)
	return false
end

-- (`sure`: he's just landed on them)
tryGrab = function(target: Player, sure: boolean?): boolean
	if spared(target) then
		return false
	end
	local r = rootOf(target)
	if not r or not (sure or inReach(target, r)) then
		return false
	end
	S.Near = nil
	if grabFails(target) then
		return false
	end
	target:SetAttribute("CaughtHow", "Open")
	if ctx.Capture.capture(target) then
		speak("Grab", true)
		S.Memory[target] = nil
		S.HuntTarget = nil
		afterCapture(target)
		return true
	end
	return false
end

---------------------------------------------------------------------------
-- The hunt: what he knows
---------------------------------------------------------------------------
--[[
	He always knows roughly where you are: every half second he "hears" where each player who
	isn't hiding is, and acts on where you were SenseDelay seconds ago (a bloodhound on your
	trail, not a camera on you). Hide and the trail goes cold. Come out and he doesn't feel you
	again for HideGrace seconds, so you can slip away. If he can see you, he knows exactly.
]]
local function recordTrails()
	if now() - (S.TrailClock or 0) < 0.5 then
		return
	end
	S.TrailClock = now()
	for _, p in ctx.Util.activePlayers() do
		local r = rootOf(p)
		if p:GetAttribute("Hiding") or not r then
			S.Trails[p] = {}
			S.WasHidden[p] = true
		else
			-- just out of hiding, just cut free, or the hunt just began: a few seconds' grace
			if S.WasHidden[p] or S.Trails[p] == nil then
				S.WasHidden[p] = nil
				S.UnhidAt[p] = now()
			end
			local tr = S.Trails[p] or {}
			S.Trails[p] = tr
			table.insert(tr, { T = now(), Pos = r.Position })
			if #tr > 24 then
				table.remove(tr, 1)
			end
		end
	end
	for p in S.Trails do
		if not valid(p) then
			S.Trails[p] = nil
		end
	end
end

-- where he thinks this player is right now (nil: he has no idea)
local function sensed(p: Player): Vector3?
	if not valid(p) or p:GetAttribute("Hiding") then
		return nil
	end
	-- (the Figure brain has no sixth sense: only what he hears, and what he sees close up)
	if figure() then
		return nil
	end
	local r = rootOf(p)
	if r and table.find(S.Visible, p) then
		return r.Position
	end
	local I = tune()
	if now() - (S.UnhidAt[p] or -1e9) < I.HideGrace or now() < (S.Ignore[p] or 0) then
		return nil
	end
	local tr = S.Trails[p]
	if not tr or #tr == 0 then
		return nil
	end
	local want = now() - I.SenseDelay
	local best = tr[1]
	for _, e in tr do
		if e.T <= want then
			best = e
		end
	end
	return best.Pos
end

-- the nearest player he can feel (sticks with the current one unless another is much closer)
local function huntTarget(): (Player?, Vector3?)
	local best, bestPos, bestD = nil, nil, math.huge
	local here = pos()
	for _, p in ctx.Util.activePlayers() do
		local at = sensed(p)
		if at then
			local d = (at - here).Magnitude + math.abs(at.Y - here.Y) * 2.5
			if p == S.HuntTarget then
				d *= 0.7
			end
			-- he goes for the one on their own, and the one waving a light around
			local mine = rootOf(p)
			local alone = mine ~= nil
			if mine then
				for _, q in ctx.Util.activePlayers() do
					local qr = q ~= p and rootOf(q)
					if qr and (qr.Position - mine.Position).Magnitude < 20 then
						alone = false
						break
					end
				end
			end
			if alone and #ctx.Util.activePlayers() > 1 then
				d *= 0.8
			end
			if p:GetAttribute("FlashlightOn") then
				d *= 0.85
			end
			if d < bestD then
				best, bestPos, bestD = p, at, d
			end
		end
	end
	return best, bestPos
end

local function startChase(target: Player)
	S.LastContact = now()
	setState("Chase", { Target = target, LastSeen = now() })
	S.HuntTarget = target
	ctx.Director.addTension(20)
	task.delay(0.9, function()
		if S.State == "Chase" and S.Data.Target == target then
			speak("Found")
		end
	end)
	-- the moment he sees you: a sting only you hear, the screen jolts
	if now() - (S.StungAt[target] or -1e9) > 18 then
		S.StungAt[target] = now()
		ctx.Audio.playFor(target, "Stinger")
		ctx.Audio.playFor(target, "GaspDeep")
		ctx.Remotes.Shake:FireClient(target, 0.6, 0.6)
		if ctx.Director.thinkOnce then
			ctx.Director.thinkOnce(target, "HuntSeen", ctx.Story.Hunt.Seen)
		end
	end
	ctx.Audio.caption("[Heavy footsteps - running at you]", pos(), 60)
end

-- (v148, the owner: "Make the whole experience much scarier") if they can see him from a way off, he stops dead,
-- turns his face to them and stares (Config.Intruder.GlareFor), a low growl... then he comes.
-- (v172: the logs had 0.01 stares a player, because only the loud half-minute run could start one and by then he was
-- nearly always already running at somebody: now the moment he first spots someone, or picks them to run after, can
-- too; each player at most every GlareEvery seconds)
local function glare(target: Player, every: number?): boolean
	local I = tune()
	local r = rootOf(target)
	if not (r and S.Head and I.GlareFor) or S.State == "Glare" or now() - (S.GlaredAt[target] or -1e9) < (every or 0) then
		return false
	end
	local dist = (r.Position - pos()).Magnitude
	if dist <= (I.GlareMin or 10) or dist >= (I.GlareMax or 70) or not Perception.playerSees(target, S.Head.Position, S.Model, I.GlareMax or 70) then
		return false
	end
	S.GlaredAt[target] = now()
	setState("Glare", { Target = target, Until = now() + I.GlareFor })
	S.Nav:stop()
	faceToward(r.Position)
	-- (v179: the house goes quiet (client Dread.quiet), and a waterphone)
	ctx.Audio.playAt("Waterphone" .. soundDice:NextInteger(1, 4), S.Head.Position, { Duration = 7, Caption = false })
	ctx.Audio.playAt("BoneRun", S.Head.Position, { Range = 60, Caption = false })
	if ctx.Journey then
		ctx.Journey.count(target, "Glared")
	end
	return true
end

local function engage(visible: { Player }): boolean
	if #visible == 0 or now() < S.ChaseCooldownUntil then
		return false
	end
	local target = pickTarget(visible)
	if not target then
		return false
	end
	local r = rootOf(target)
	if r and S.Mode == "Hunt" and not S.FinalRun and figure() and (r.Position - pos()).Magnitude > (tune().GlareSpot or 20)
		and glare(target, tune().GlareEvery or 45) then
		return true
	end
	startChase(target)
	return true
end

local function checkSpot(spot, returnState: string, returnData: any?)
	setState("CheckSpot", { Spot = spot, Return = returnState, ReturnData = returnData, Phase = "Approach" })
	S.Nav:goTo(spot.Exit.Position, { Speed = tune().ProwlSpeed, Tolerance = 2.5, Hurry = true })
end

-- the next hiding spot to tear open around `at`: one he saw someone use first, then (a little
-- more often) the one they're really in, then any
local function searchSpot(at: Vector3, target: Player?, checked: { [any]: boolean })
	local entries = {}
	for _, s in ctx.Hiding.spotsNear(at, 18) do
		if not checked[s] then
			local w = 1
			if S.SawHide[s] then
				w = 20
			elseif S.HeardHide[s] and now() - S.HeardHide[s] < 40 then
				w = 8
			elseif target and ctx.Hiding.occupant(s) == target then
				w = tune().TrueSpotWeight
			end
			table.insert(entries, { s, w })
		end
	end
	return ctx.Util.weighted(entries)
end

-- a new hunt: a door slams somewhere, and he starts running
local function startHunt()
	if figure() then
		setState("Patrol", { Route = patrolRoute(), Index = 0 })
	else
		setState("Prowl", {})
	end
	S.HuntTarget = nil
	if S.LastHuntAt and now() - S.LastHuntAt < 30 then
		-- (he never really stopped: no door slam, no new wave)
		return
	end
	S.LastHuntAt = now()
	S.LastContact = S.LastContact or now()
	S.NextSurprise = S.NextSurprise or now() + SURPRISE_FIRST
	S.Waves += 1
	local justEntered = S.JustEntered
	S.JustEntered = nil
	ctx.Audio.playAt("DoorSlam", pos(), { CaptionText = "[A door SLAMS somewhere in the house]", CaptionRange = 200 })
	local H = ctx.Story.Hunt
	if S.Waves == 1 then
		-- the first time: the cutscene of him under the garage hatch, just down from the attic
		if ctx.Cutscene and S.InHouse and justEntered and now() - (S.EnteredAt or -1e9) < 5 then
			ctx.Cutscene.heComesDown(justEntered)
		end
		-- (one clear warning, not a thought and a note saying the same thing at once)
		ctx.Remotes.Notify:FireAllClients(H.FirstNotice, "danger")
		-- Figure brain: the first time, he heard the whole house. He goes for the nearest of you
		if figure() then
			local best, bestD = nil, math.huge
			for _, p in ctx.Util.activePlayers() do
				local r = valid(p) and not p:GetAttribute("Hiding") and rootOf(p)
				if r and (r.Position - pos()).Magnitude < bestD then
					best, bestD = p, (r.Position - pos()).Magnitude
				end
			end
			local r = best and rootOf(best)
			if best and r then
				charge(r.Position, best)
			end
		end
	elseif math.random() < 0.5 then
		ctx.Director.think(nil, ctx.Util.choice(H.Wave))
	end
end

-- which floors have players on them (hidden ones too, by where he last felt them)
local function playerFloors(): { [string]: boolean }
	local floors = {}
	for _, p in ctx.Util.activePlayers() do
		local r = rootOf(p)
		if r then
			floors[ctx.Rooms.floorOf(r.Position)] = true
		end
	end
	for p, at in S.LastFelt do
		if valid(p) then
			floors[ctx.Rooms.floorOf(at)] = true
		end
	end
	return floors
end

-- somewhere dark to wait: near the players' floor but not on top of them, and not the basement
-- (the old "farthest dark corner" was always the basement, and he'd sit down there all night)
local function restNode(): Vector3
	local floors = playerFloors()
	local best, bestScore = nil, -math.huge
	for _, n in ctx.Layout.Nodes do
		if n.Shadow then
			local d = minPlayerDistance(n.Pos)
			local score = -math.abs(math.min(d, 200) - 40) + math.random() * 8
			if floors[ctx.Rooms.floorOf(n.Pos)] then
				score += 25
			end
			if n.Room == "Basement" or n.Room == "Boiler" then
				score -= 30
			end
			if d < 18 then
				score -= 100
			end
			if score > bestScore then
				best, bestScore = n, score
			end
		end
	end
	return best and best.Pos or farNode()
end

-- a few rooms to sweep: where players were last felt, where the last noises came from, and
-- the rest of their floor (past the boiler room now and then if someone's tied up down there)
patrolRoute = function(): { Vector3 }
	local I = tune()
	local clues = {}
	for p, at in S.LastFelt do
		if valid(p) then
			table.insert(clues, at)
		end
	end
	for i = #S.Noises, math.max(1, #S.Noises - 4), -1 do
		local ev = S.Noises[i]
		if ev and now() - ev.Time < 60 then
			table.insert(clues, ev.Position)
		end
	end
	local floors = playerFloors()
	local drift = {}
	if now() - (S.LastContact or now()) > (I.DriftAfter or 60) then
		for _, p in ctx.Util.activePlayers() do
			local r = valid(p) and not p:GetAttribute("Hiding") and rootOf(p)
			if r then
				table.insert(drift, r.Position)
			end
		end
	end
	local letBe = sparedAt()
	local grace = inCaptiveGrace()
	local checkCaptives = not grace and ctx.Capture.captiveCount() > 0 and now() - S.LastCaptiveCheck > I.PatrolCaptiveCheck
	local candidates = {}
	for _, n in ctx.Layout.Nodes do
		local w = floors[ctx.Rooms.floorOf(n.Pos)] and 3 or 0.4
		local below = n.Room == "Boiler" or n.Room == "Basement"
		if n.Room == "Boiler" then
			w = checkCaptives and 8 or 0.1
		elseif n.Room == "Basement" then
			w = floors.Basement and 3 or 0.15
		end
		for _, c in clues do
			if (c - n.Pos).Magnitude < 25 and not (grace and below) then
				w += 4
			end
		end
		if grace and below then
			w = 0 -- (he's just left someone down there: he leaves them be for a while)
		end
		if (n.Pos - pos()).Magnitude < 8 then
			w *= 0.2
		end
		-- nobody's run into him for a while: he drifts toward whoever is out and about (v87 logs:
		-- 42 of 48 who quit in the dark never got help called, and 27 of them never saw him)
		for _, at in drift do
			if (at - n.Pos).Magnitude < 22 then
				w += I.DriftWeight or 6
			end
		end
		-- (v177) whoever he's leaving be for now (just freed, the call just dropped): he does his looking somewhere else, instead of
		-- walking up to them and past them as if they weren't there
		for _, at in letBe do
			if math.abs(at.Y - n.Pos.Y) < 8 and (at - n.Pos).Magnitude < 28 then
				w *= 0.05
			end
		end
		table.insert(candidates, { n, w })
	end
	local route = {}
	for _ = 1, 4 do
		local n = ctx.Util.weighted(candidates)
		if not n then
			break
		end
		table.insert(route, n.Pos)
		for i, e in candidates do
			if e[1] == n then
				table.remove(candidates, i)
				break
			end
		end
	end
	return route
end

local function patrol()
	setState("Patrol", { Route = patrolRoute(), Index = 0 })
	S.HuntTarget = nil
end

-- he moves through the walls and the crawlspaces: gone from somewhere nobody's looking, out of
-- a dark corner on the players' floor that nobody's looking at either
local function relocate(): boolean
	if Perception.anyoneSees(pos() + V(0, 3, 0), S.Model) then
		return false
	end
	local floors = playerFloors()
	local best, bestScore = nil, -math.huge
	for _, n in ctx.Layout.Nodes do
		local d = minPlayerDistance(n.Pos)
		if n.Shadow and d > 22 and floors[ctx.Rooms.floorOf(n.Pos)] and not Perception.anyoneSees(n.Pos + V(0, 3, 0), S.Model) then
			local score = -math.abs(math.min(d, 200) - 35) + math.random() * 5
			if score > bestScore then
				best, bestScore = n, score
			end
		end
	end
	if not best then
		return false
	end
	S.Nav:stop()
	placeAt(best.Pos, best.Pos + V(0, 0, -1))
	S.Progress = { Pos = pos(), T = now() }
	if ctx.Director.logTruthRaw and not S.LoggedWalls then
		S.LoggedWalls = true
		ctx.Director.logTruthRaw("He knew the crawlspaces and the gaps behind the walls. That's how he always seemed to be everywhere at once.")
	end
	return true
end

-- he lets the house go quiet: walks off somewhere dark and waits, listening
local function withdraw()
	local I = tune()
	local dur = I.WithdrawMin + math.random() * (I.WithdrawMax - I.WithdrawMin)
	if S.Frenzy then
		dur *= 0.5
	end
	-- alone, you get a little longer to get things done
	if #ctx.Util.sessionPlayers() <= 1 then
		dur *= 1.3
	end
	local goal = restNode()
	local boiler = ctx.Rooms.ByName.Boiler
	if not inCaptiveGrace() and ctx.Capture.captiveCount() > 0 and now() - S.LastCaptiveCheck > I.CaptiveCheckInterval and boiler then
		S.LastCaptiveCheck = now()
		goal = V(boiler.Center.X + 4, -10, boiler.Center.Z)
	end
	setState("Withdraw", { Until = now() + dur })
	S.HuntTarget = nil
	S.Nav:goTo(goal, { Speed = I.WalkSpeed })
end

-- he doesn't really leave: creeps (silently) to somewhere close but out of the way, and waits
-- for whoever's hiding to think it's over
local function ambush(at: Vector3, target: Player?, checked: { [any]: boolean }?)
	local I = tune()
	local best, bestScore = nil, -math.huge
	for _, n in ctx.Layout.Nodes do
		local d = (n.Pos - at).Magnitude
		if d > 8 and d < 20 and math.abs(n.Pos.Y - at.Y) < 6 then
			-- in sight of the spot he searched is better (he wants to see you come out)
			local score = -math.abs(d - 13) + (Perception.clear(n.Pos + V(0, 3, 0), at + V(0, 2, 0), { S.Model }, nil) and 6 or 0)
			if score > bestScore then
				best, bestScore = n, score
			end
		end
	end
	if not best then
		withdraw()
		return
	end
	setState("Ambush", { Pos = at, Target = target, Checked = checked or {}, Until = now() + I.AmbushTime + math.random() * 5 })
	S.Nav:goTo(best.Pos, { Speed = I.SneakSpeed, Tolerance = 2.5 })
end

local function resume()
	if S.Mode == "Lurk" then
		setState("Lurk", { Phase = "Pick" })
	else
		startHunt()
	end
end

---------------------------------------------------------------------------
-- States
---------------------------------------------------------------------------
--[[
	Lurk (before the hunt): he is hiding, not wandering. Most of the time he's out of sight in
	the walls and the attic (parked, not in the house). Now and then he makes an appearance: he
	stands somewhere you can see from where you are, but aren't looking at yet. Turn around and
	he's there, at the end of the hall, staring. Once he's been seen (or after a while) he walks
	out of sight and is gone again. Walk right up to him and he shoves you down and runs.
]]
local function lurkSpot(): (Vector3?, Player?)
	local players = ctx.Util.activePlayers()
	if #players == 0 then
		return nil, nil
	end
	-- the loneliest player is the one he shows himself to
	table.sort(players, function(a, b)
		return ctx.PlayerState.friendsNear(a) < ctx.PlayerState.friendsNear(b)
	end)
	local candidates = {}
	for _, p in players do
		local eye, look = Perception.eyeOf(p)
		local r = rootOf(p)
		if not eye or not look or not r then
			continue
		end
		local spots = {}
		for _, n in ctx.Layout.Nodes do
			table.insert(spots, n.Pos)
		end
		for _, sp in ctx.Layout.PeekSpots do
			table.insert(spots, sp.Pos)
		end
		for _, pos in spots do
			local d = (pos - r.Position).Magnitude
			local to = pos + V(0, 2.5, 0) - eye
			if math.abs(pos.Y - r.Position.Y) < 6 and d > 14 and d < 38 and ctx.Rooms.floorOf(pos) ~= "Attic" then
				-- in plain view from where they stand, but not where they're looking right now
				if look:Dot(to.Unit) < 0.2 and Perception.clear(eye, pos + V(0, 2.5, 0), { p.Character :: Instance }, S.Model)
					and not Perception.anyoneSees(pos + V(0, 2.5, 0), S.Model) then
					table.insert(candidates, { pos, p })
				end
			end
		end
		if #candidates > 0 then
			break
		end
	end
	local pick = ctx.Util.choice(candidates)
	if pick then
		return pick[1], pick[2]
	end
	return nil, nil
end

-- bolting after being seen: fast, to the far side of the house, and clumsy about it
local function bolt(d)
	d.Phase = "Leave"
	d.Bolting = true
	d.FleeStart = now()
	d.UnseenSince = nil
	S.Nav:goTo(farNode(), { Speed = tune().ChargeSpeed + 1, Tolerance = 3, Hurry = true })
	-- in his hurry he knocks a chair over (once a night; the one loud thing he does by accident)
	if not S.KnockedChair and math.random() < 0.6 then
		S.KnockedChair = true
		task.delay(0.6, function()
			if S.Root and S.InHouse then
				ctx.Audio.playAt("ChairDrop", pos(), { Volume = 1 })
				ctx.Director.logTruth("ChairDrop")
			end
		end)
	end
end

-- someone walked right up to him: he shoves past them and runs
local function shove(p: Player)
	local r = rootOf(p)
	if not r then
		return
	end
	faceToward(r.Position)
	ctx.Audio.playAt("Stinger", r.Position, { Volume = 1, Caption = false })
	ctx.Audio.caption("[A man shoves past you in the dark]", r.Position, 30)
	ctx.Remotes.Shake:FireClient(p, 0.9, 0.9)
	ctx.PlayerState.addNerve(p, -25)
	-- knocked flat for a moment: the player's own client owns their physics, so it does the fall
	local away = V(r.Position.X - pos().X, 0, r.Position.Z - pos().Z)
	ctx.Remotes.Knockdown:FireClient(p, away.Magnitude > 0.1 and away.Unit or V(0, 0, 1))
	if not S.LoggedShove then
		S.LoggedShove = true
		ctx.Director.logTruthRaw(tostring(p:GetAttribute("RoleName") or p.Name) .. " walked right into Curtis in the dark. He shoved them down and ran.")
	end
	ctx.Director.onSighting(p)
end

local function hideAway(d)
	park()
	d.Phase = "Hidden"
	d.Bolting = false
	d.Until = now() + 25 + math.random() * 30
end

STATES.Lurk = function(dt, visible)
	local d = S.Data
	local I = tune()
	if d.Phase == nil or d.Phase == "Pick" then
		hideAway(d)
	end
	if d.Phase == "Hidden" then
		-- in the walls: rooms go dark behind you now and then (he moves easier in the dark)
		d.LightClock = (d.LightClock or 20) - dt
		if d.LightClock <= 0 and ctx.Power.isOn() then
			d.LightClock = 30
			local occupied = {}
			for _, p in ctx.Util.activePlayers() do
				local r = rootOf(p)
				local room = r and ctx.Rooms.find(r.Position)
				if room then
					occupied[room.Name] = true
				end
			end
			for _, room in ctx.Rooms.List do
				if not occupied[room.Name] and ctx.Power.isRoomSwitchOn(room.Name) and math.random() < 0.2 then
					ctx.Power.setSwitch(room.Name, false)
					if not S.LoggedLights then
						S.LoggedLights = true
						ctx.Director.logTruthRaw("The lights that kept going off in empty rooms were Curtis. He moves easier in the dark.")
					end
					break
				end
			end
		end
		if now() < d.Until then
			return
		end
		local spot, who = lurkSpot()
		if not spot or not who then
			d.Until = now() + 6
			return
		end
		local r = rootOf(who)
		placeAt(spot, r and V(r.Position.X, spot.Y, r.Position.Z) or nil)
		S.Nav:stop()
		d.Phase = "Watch"
		d.Target = who
		d.Until = now() + 12
		d.SeenAt = nil
		return
	end
	if not S.InHouse then
		return
	end
	local obs = observers()
	-- too close: whether they've seen him or he's seen them, he can't stay hidden
	if not d.Bolting then
		for _, pl in ctx.Util.activePlayers() do
			local r = rootOf(pl)
			if r and math.abs(r.Position.Y - pos().Y) < 6 and (r.Position - pos()).Magnitude < 8
				and (table.find(obs, pl) or table.find(visible, pl)) then
				shove(pl)
				bolt(d)
				return
			end
		end
	end
	if d.Phase == "Watch" then
		local t = d.Target
		local r = t and valid(t) and rootOf(t)
		if r then
			faceToward(r.Position)
		end
		if #obs > 0 and not d.SeenAt then
			d.SeenAt = now()
			if t and table.find(obs, t) then
				ctx.Director.onSighting(t)
			end
		end
		-- seen: a long second of staring back; not seen: he gives up after a while
		if (d.SeenAt and now() - d.SeenAt > 1.2 + math.random() * 0.6) or now() > d.Until then
			d.Phase = "Leave"
			d.UnseenSince = nil
			d.FleeStart = now()
			S.Nav:goTo(farNode(), { Speed = I.WalkSpeed, Tolerance = 3 })
		end
		return
	end
	if d.Phase == "Leave" then
		-- the moment nobody can see him, he's gone
		if #obs == 0 then
			d.UnseenSince = d.UnseenSince or now()
			if now() - d.UnseenSince > 1.2 then
				hideAway(d)
			end
		else
			d.UnseenSince = nil
		end
		if S.Nav.Arrived or S.Nav:isStuck() or now() - (d.FleeStart or 0) > 25 then
			S.Nav:goTo(farNode(), { Speed = d.Bolting and 15 or I.WalkSpeed, Tolerance = 3, Hurry = d.Bolting })
		end
	end
end

--[[
	Prowl: running to wherever he feels the nearest player is. Heavy, fast footsteps through the
	house; you hear him long before you see him. Seeing anyone turns it into a chase.
]]
STATES.Prowl = function(_, visible)
	if engage(visible) then
		return
	end
	local d = S.Data
	local I = tune()
	-- the one he was after just vanished into a hiding spot: search where he last felt them
	local was = S.HuntTarget
	if was and valid(was) and was:GetAttribute("Hiding") and S.LastFelt[was] then
		setState("Search", { Pos = S.LastFelt[was], Target = was, Checked = {} })
		S.HuntTarget = nil
		return
	end
	local target, at = huntTarget()
	if not target or not at then
		-- nobody to feel (all hidden, or just out of hiding): he starts going room to room
		if now() - S.StateStart > 2 then
			patrol()
		end
		return
	end
	S.HuntTarget = target
	S.LastFelt[target] = at
	follow(reachable(at), (at - pos()).Magnitude > 40 and I.ProwlSpeed or I.ProwlSpeed - 1.5)
	-- ran right into them in the dark
	if tryGrab(target) then
		return
	end
	-- they're somewhere he can't follow (up in the attic): he waits under it a while, then
	-- leaves them be
	local tr = rootOf(target)
	if S.Nav.Arrived and tr and (tr.Position - pos()).Magnitude > 10 then
		d.WaitSince = d.WaitSince or now()
		if now() - d.WaitSince > 8 then
			S.Ignore[target] = now() + 15
			d.WaitSince = nil
			S.HuntTarget = nil
			patrol()
			return
		end
	else
		d.WaitSince = nil
	end
	-- somewhere he can't get to (the attic, a roof): leave them be for a while
	if S.Nav:isStuck() then
		d.StuckSince = d.StuckSince or now()
		if now() - d.StuckSince > 6 then
			S.Ignore[target] = now() + 20
			d.StuckSince = nil
			S.HuntTarget = nil
		end
	else
		d.StuckSince = nil
	end
	-- he got to where they were and they're not there (and not hidden): keep following the trail
end

--[[
	Over the furniture (v104, a player: "most loopable enemy in horror games"). He's slower than your
	sprint by design, so circling a table, a bed or the kitchen island used to keep him going round
	after you forever. Now, chasing you with something low between you (a table, a bed, a sofa, a
	counter; nothing above his chest, no wall), when walking round it is a real detour, he goes over
	it: a stop-motion pounce, onto the far side, landing with a thud. Not through walls or anything
	tall; not onto another floor; once every few seconds.
]]
local LEAP = { Cooldown = 3, MinDist = 4, MaxDist = 16, MaxTop = 4.8, Detour = 1.3, Time = 0.55 }

local leapIgnore: { Instance } = {}
local function leapExclude(_): { Instance }
	return leapIgnore
end

local function leapParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { S.Model }
	for _, p in game:GetService("Players"):GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	leapIgnore = ignore
	return params
end

-- something low between him and `target` worth going over: (where he lands, the top of it)
local function leapOver(target: Vector3): (Vector3?, number?)
	local p = pos()
	local params = leapParams()
	local down = workspace:Raycast(p, V(0, -12, 0), params)
	if not down then
		return nil, nil
	end
	local floor = down.Position.Y
	local tDown = workspace:Raycast(target + V(0, 1, 0), V(0, -12, 0), params)
	if not tDown or math.abs(tDown.Position.Y - floor) > 1.5 then
		return nil, nil -- (not on another floor, nor down the stairs)
	end
	local flat = V(target.X - p.X, 0, target.Z - p.Z)
	local d = flat.Magnitude
	if d < LEAP.MinDist or d > LEAP.MaxDist then
		return nil, nil
	end
	local dir = flat.Unit
	-- something in the way below his chest (a ray between a table's legs misses it: try a few heights)...
	local low
	for _, h in { 0.8, 1.6, 2.4, 3.2, 4 } do
		local hit = workspace:Raycast(V(p.X, floor + h, p.Z), dir * d, params)
		if hit and (not low or hit.Distance < low.Distance) then
			low = hit
		end
	end
	if not low then
		return nil, nil
	end
	-- ...but nothing at head height all the way over (no wall, no wardrobe, no doorframe top)
	for _, h in { 5.4, 7.2 } do
		if workspace:Raycast(V(p.X, floor + h, p.Z), dir * d, params) then
			return nil, nil
		end
	end
	-- the top of it, and the floor on the far side
	local top, landing = floor, nil
	local k = low.Distance
	while k <= d do
		local q = V(p.X, 0, p.Z) + dir * k
		local hit = workspace:Raycast(V(q.X, floor + 7, q.Z), V(0, -8, 0), params)
		local y = hit and hit.Position.Y or floor
		if y > floor + 0.6 then
			top = math.max(top, y)
		elseif top > floor + 0.6 then
			-- past it: land a step clear of the edge (never beyond where they are)
			local at = math.min(k + 1.4, d)
			landing = V(p.X, floor, p.Z) + dir * at
			break
		end
		k += 0.6
	end
	if not landing or top - floor > LEAP.MaxTop then
		return nil, nil
	end
	-- (somewhere he can stand, still on the far side: there if there's room, else the nearest spot of the real floor. v177: never on top of
	-- the next thing: over the bed he came down on the chest at its foot, and his routes knew no way off it)
	if NavGrid.ready() and not NavGrid.roomAt(landing, nil, leapExclude(params)) then
		local spot = NavGrid.floorNear(landing + V(0, Rig.RootY, 0), 3.5, p, function(q)
			return math.abs(q.Y - floor) <= 1.5 and (V(q.X, 0, q.Z) - V(p.X, 0, p.Z)):Dot(dir) >= k - 0.2
		end)
		if not spot then
			return nil, nil
		end
		landing = spot
	end
	-- only when going round is a real detour
	if NavGrid.ready() then
		local path = NavGrid.findPath(p, V(target.X, p.Y, target.Z))
		if path then
			local len, last = 0, p
			for _, w in path do
				len += (V(w.X, 0, w.Z) - V(last.X, 0, last.Z)).Magnitude
				last = w
			end
			if len < d * LEAP.Detour then
				return nil, nil
			end
		end
	end
	return landing, top
end

local function leap(landing: Vector3, top: number, who: Player?)
	S.LastLeap = now()
	S.Nav:stop()
	if ctx.Director.logTruthRaw and not S.LoggedLeap then
		S.LoggedLeap = true
		ctx.Director.logTruthRaw("Running round the furniture didn't work: he went over it.")
	end
	if ctx.Journey and who then
		ctx.Journey.count(who, "Leaps")
	end
	pounce(landing, top, LEAP.Time)
end

pounce = function(landing: Vector3, top: number, secs: number, done: (() -> ())?)
	S.Leaping = true
	local from = S.Root.Position
	local rootUp = (S.Humanoid and S.Humanoid.HipHeight or Rig.HipHeight) + S.Root.Size.Y / 2
	local to = V(landing.X, landing.Y + rootUp + 0.05, landing.Z)
	local look = V(to.X - from.X, 0, to.Z - from.Z)
	look = look.Magnitude > 0.1 and look.Unit or S.Root.CFrame.LookVector
	-- (his feet clear the top by a stud; he's folded up in the air)
	local rise = math.max(0, top + 1 + rootUp * 0.55 - math.max(from.Y, to.Y))
	S.Root.Anchored = true
	ctx.Audio.playAt("BoneCrack" .. math.random(1, 2), from, { Caption = false })
	ctx.Audio.playAt("ClawStep", from - V(0, 3, 0), { Pitch = 0.6, Min = 8, Range = 70, Caption = false })
	task.spawn(function()
		local t0 = now()
		while S.Model and S.Root.Parent do
			local k = math.min(1, (now() - t0) / secs)
			-- (in jerks, like the rest of him: 14 poses a second)
			local kk = math.floor(k * 8 + 0.5) / 8
			local p = from:Lerp(to, kk) + V(0, 4 * kk * (1 - kk) * rise, 0)
			S.Root.CFrame = CFrame.lookAt(p, p + look)
			if k >= 1 then
				break
			end
			task.wait(1 / 14)
		end
		if S.Model and S.Root.Parent then
			S.Root.Anchored = false
			pcall(function()
				S.Root:SetNetworkOwner(nil)
			end)
			ctx.Audio.playAt("BodyFall", landing, { Volume = 1, Caption = false })
			ctx.Audio.playAt("ClawStep", landing, { Pitch = 0.55, Min = 8, Range = 70, Caption = false })
		end
		S.Leaping = false
		if done and S.Model and S.Root.Parent then
			done()
		end
	end)
end

--[[
	Chase: he can see you. He's faster than you and doesn't tire; up close he lunges. Get out of
	his sight and he's back to following your trail, a few seconds behind.
]]
STATES.Chase = function(_, visible)
	runSounds(S.Data.Target)
	local d = S.Data
	local t = d.Target
	local I = tune()
	if not valid(t) then
		startHunt()
		return
	end
	if t:GetAttribute("Hiding") then
		-- hid out of his sight (in sight, onPlayerHid already sent him to that spot)
		if figure() then
			charge(d.LastPos or pos(), t)
		else
			setState("Search", { Pos = d.LastPos or pos(), Target = t, Checked = {} })
		end
		return
	end
	local r = rootOf(t) :: BasePart
	-- (screaming at you first: a surprise gives you a beat to run)
	if d.HoldUntil and now() < d.HoldUntil then
		S.Nav:stop()
		faceToward(r.Position)
		return
	end
	local seen = table.find(visible, t) ~= nil
	if seen then
		d.LastSeen = now()
		d.LastPos = r.Position
		local v = r.AssemblyLinearVelocity
		d.LastVel = V(v.X, 0, v.Z)
	elseif now() - d.LastSeen > I.ChaseLoseSightTime then
		-- lost sight: back on the trail (Figure brain: he runs to where you were and listens)
		S.HuntTarget = t
		speak("Lost")
		if figure() then
			charge(d.LastPos or r.Position, t)
		else
			setState("Prowl", {})
		end
		return
	end
	-- out of sight for a moment: he runs to where they were heading
	local goal = r.Position
	if not seen and d.LastPos then
		local ahead = (d.LastVel or V()) * math.min(now() - d.LastSeen + 0.6, 1.8)
		if ahead.Magnitude > 10 then
			ahead = ahead.Unit * 10
		end
		goal = d.LastPos + ahead
	end
	local speed = chaseSpeed(t, seen and (r.Position - pos()).Magnitude < 10)
	-- circling something low between you? he goes over it (v104)
	if seen and now() - (S.LastLeap or -1e9) > LEAP.Cooldown then
		local landing, top = leapOver(r.Position)
		if landing and top then
			leap(landing, top, t)
			return
		end
	end
	if tryGrab(t) or S.Leaping then
		return
	end
	-- (v177) up on the car, a wardrobe, the middle of a table: he's about to go for you (inReach)
	if S.Near and S.Near.Who == t and now() - S.Near.Last < 0.3 then
		S.Nav:stop()
		d.PathGoal = nil
		faceToward(r.Position)
		return
	end
	follow(goal, speed)
end

--[[
	Search: someone hid. He goes to where he last felt them, stands still and listens, then
	tears open hiding spots nearby - one he saw you use first. Two at most, then he leaves.
]]
STATES.Search = function(_, visible)
	if engage(visible) then
		return
	end
	local d = S.Data
	local I = tune()
	d.Checked = d.Checked or {}
	if not d.Started then
		d.Started = true
		d.Checks = d.Checks or 0
		S.Nav:goTo(reachable(d.Pos), { Speed = I.ProwlSpeed - 2, Tolerance = 3 })
	end
	if now() - S.StateStart > 30 then
		withdraw()
		return
	end
	-- someone else is out in the open meanwhile: he can feel them, but finishes here first
	if S.Nav.Arrived or S.Nav:isStuck() then
		if not d.ListenUntil then
			d.ListenUntil = now() + 2 + math.random() * 1.5
			S.Nav:stop()
			ctx.Audio.playAt(breathKey(), S.Head.Position, { CaptionText = "[Slow, heavy breathing. Listening.]", CaptionRange = 22 })
			return
		end
		if now() < d.ListenUntil then
			return
		end
		if d.Checks < I.SearchChecks then
			local spot = searchSpot(d.Pos, d.Target, d.Checked)
			if spot then
				d.Checks += 1
				d.Checked[spot] = true
				d.ListenUntil = nil
				checkSpot(spot, "Search", d)
				return
			end
		end
		if not d.Ambushed and math.random() < I.AmbushChance then
			ambush(d.Pos, d.Target, d.Checked)
		else
			withdraw()
		end
	end
end

--[[
	Ambush: he walked off without a sound and is standing just round the corner, watching.
	Come out too soon and he's right there. Then one more look, and he really leaves.
]]
STATES.Ambush = function(_, visible)
	if engage(visible) then
		return
	end
	local d = S.Data
	local I = tune()
	if S.Nav.Arrived and not d.Waiting then
		d.Waiting = true
		S.Nav:stop()
		faceToward(d.Pos)
	end
	if now() >= d.Until then
		-- one more look, at a spot he hasn't opened yet
		setState("Search", { Pos = d.Pos, Target = d.Target, Checked = d.Checked, Checks = I.SearchChecks - 1, Ambushed = true })
	end
end

--[[
	Withdraw: the house goes quiet. He walks off somewhere dark and waits. This is the time to
	move. Run into him (or into his sight up close) and it's over early.
]]
STATES.Withdraw = function(_, visible)
	local d = S.Data
	local I = tune()
	for _, p in visible do
		local r = rootOf(p)
		if r and (r.Position - pos()).Magnitude < I.WithdrawNotice then
			startChase(p)
			return
		end
	end
	if S.Nav.Arrived and not d.Idle then
		d.Idle = true
		S.Nav:stop()
	end
	if now() >= d.Until then
		-- nobody out in the open: he goes looking, room by room
		if huntTarget() then
			startHunt()
		else
			patrol()
		end
	end
end

--[[
	Patrol: nobody he can feel (everyone hiding, or the house just went quiet). He walks the
	rooms where you were last, stops and listens, and now and then tears open a hiding spot.
	Anyone out in the open and he's back on the hunt.
]]
STATES.Patrol = function(_, visible)
	if engage(visible) then
		return
	end
	local d = S.Data
	local I = tune()
	if figure() then
		-- (he walks into anyone standing in his way)
		if grabAnyone() then
			return
		end
	elseif huntTarget() then
		startHunt()
		return
	end
	if now() >= (S.NextAvoid or 0) then
		S.NextAvoid = now() + 1
		for _, at in sparedAt() do
			if math.abs(at.Y - pos().Y) < 7 and (at - pos()).Magnitude < 20 then
				-- (v177: off somewhere else, briskly)
				S.NextAvoid = now() + 8
				patrol()
				S.Data.Brisk = true
				return
			end
		end
	end
	if not d.Moving then
		d.Index += 1
		local goal = d.Route and d.Route[d.Index]
		if not goal then
			patrol()
			return
		end
		d.Moving = true
		d.PauseUntil = nil
		d.LegStart = now()
		S.Nav:goTo(goal, { Speed = d.Brisk and I.ChargeSpeed or I.PatrolSpeed, Tolerance = 3 })
		return
	end
	if S.Nav.Arrived or S.Nav:isStuck() or now() - (d.LegStart or S.StateStart) > 40 then
		if not d.PauseUntil then
			S.Nav:stop()
			d.PauseUntil = now() + I.PatrolPause[1] + math.random() * (I.PatrolPause[2] - I.PatrolPause[1])
			local room = ctx.Rooms.find(pos())
			if room and room.Name == "Boiler" then
				S.LastCaptiveCheck = now()
			end
			if math.random() < I.PatrolCheckChance * (figure() and 0.6 or 1) then
				local spots = ctx.Hiding.spotsNear(pos(), 14)
				if #spots > 0 then
					d.Moving = false
					d.PauseUntil = nil
					local pick = spots[math.random(1, #spots)]
					if figure() then
						-- stops at one and listens (for nothing, most of the time)
						inspect(pick)
					else
						checkSpot(pick, "Patrol", d)
					end
				end
			end
			return
		end
		if now() >= d.PauseUntil then
			d.Moving = false
			d.PauseUntil = nil
		end
	end
end

STATES.CheckSpot = function(_, visible)
	local d = S.Data
	local spot = d.Spot
	if d.Phase == "Approach" then
		if #visible > 0 and not S.SawHide[spot] then
			if engage(visible) then
				return
			end
		end
		if S.Nav.Arrived or now() - S.StateStart > 12 then
			-- couldn't get there: don't pretend to search a cupboard from across the room
			if (pos() - spot.Exit.Position).Magnitude > 7 then
				S.SawHide[spot] = nil
				resume()
				return
			end
			d.Phase = "Open"
			d.Until = now() + 1.3
			S.Nav:stop()
			faceToward(spot.Position)
			ctx.Audio.playAt("DoorOpen", spot.Position, { CaptionText = "[Something being searched, close by]", CaptionRange = 30 })
		end
		return
	end
	-- someone out in the open right behind him while he's at the door: forget the cupboard
	for _, p in visible do
		local r = rootOf(p)
		if r and (r.Position - pos()).Magnitude < 10 and engage({ p }) then
			S.SawHide[spot] = nil
			return
		end
	end
	if now() < d.Until then
		return
	end
	local occupant = ctx.Hiding.occupant(spot)
	local I = tune()
	local found = false
	if occupant then
		-- he saw you get in: he opens it and you're his. Otherwise he usually still finds you
		-- once he opens the right door, unless you hold your breath and keep still
		local chance = S.SawHide[spot] and I.SeeHideCheckChance or I.OpenFindChance
		if occupant:GetAttribute("HoldingBreath") and not S.SawHide[spot] then
			chance *= 1 - I.BreathHoldSave
		end
		found = math.random() < chance
	end
	S.SawHide[spot] = nil
	if found and occupant and grabFails(occupant) then
		patrol()
		return
	end
	if found and occupant then
		ctx.Audio.playAt("DoorYank", spot.Position, { CaptionText = "[The door is ripped open]", CaptionRange = 50 })
		ctx.Hiding.exit(occupant, true)
		occupant:SetAttribute("CaughtHow", "Hiding")
		if ctx.Capture.capture(occupant) then
			afterCapture(occupant)
		else
			patrol()
		end
		return
	end
	if occupant then
		-- so close. they hear him breathing on the other side
		ctx.Audio.playAt(breathKey(), spot.Position, { Only = { occupant }, Caption = true })
		ctx.PlayerState.addNerve(occupant, -10)
	end
	if d.Return == "Search" and d.ReturnData then
		S.State = "Search"
		S.Data = d.ReturnData
		S.Nav.Arrived = true
	elseif d.Return == "Patrol" and d.ReturnData then
		setState("Patrol", d.ReturnData)
	else
		startHunt()
	end
end

--[[
	The DOORS-Figure brain (Config.Intruder.Brain = "Figure"): he hunts by SOUND.
		Patrol       room to room along a route, stopping to listen
		Investigate  a quiet noise (a door, a lock, the microwave): a growl, he walks over, then
		             paces round where it came from, and goes back to his patrol
		Charge       a loud one (anyone walking near him, running, glass, a slam): a roar and a
		             run straight at it, re-aimed at every new footstep he hears; then he thrashes
		             about where it was. Anyone he runs into, he grabs
		Inspect      someone hid near him (or he walks right past them breathing): he stops at that
		             hiding spot, sways, listens. The one inside plays the heartbeat minigame
		             (HeartbeatService). Fail it, or come out while he's there, and he has you.
	Louder (for him: the noise's reach minus its distance) beats quieter; he ignores everything
	while he's listening at a hiding spot.
]]

-- anyone in the open he walks right into
grabAnyone = function(): boolean
	local here = pos()
	local I = tune()
	for _, p in ctx.Util.activePlayers() do
		if valid(p) and not p:GetAttribute("Hiding") then
			local r = rootOf(p)
			if r and V(r.Position.X - here.X, 0, r.Position.Z - here.Z).Magnitude <= REACH.Flat and math.abs(r.Position.Y - here.Y) < REACH.Up then
				if tryGrab(p) then
					return true
				end
			end
		end
	end
	return false
end

-- pacing about where the noise came from: short dashes to points around it, turning, listening
local function erratic(d, center: Vector3, speed: number)
	if now() < (d.NextPoint or 0) and not S.Nav.Arrived then
		return
	end
	-- (somewhere around it he can walk to: never a point inside a wall or a wardrobe)
	local goal = NavGrid.randomNear(reachable(center), 2.5, 8)
	if not goal then
		local a = math.random() * math.pi * 2
		local r = 2 + math.random() * 6
		goal = reachable(center + V(math.cos(a) * r, 0, math.sin(a) * r))
	end
	S.Nav:goTo(goal :: Vector3, { Speed = speed, Tolerance = 1.5 })
	d.NextPoint = now() + 1 + math.random() * 1.2
end

local function growl()
	if now() - (S.LastGrowl or -1e9) > 4 and S.Head then
		S.LastGrowl = now()
		ctx.Audio.playAt("Growl", S.Head.Position, { Caption = true })
	end
end

charge = function(at: Vector3, who: Player?, quiet: boolean?)
	if S.State == "Charge" then
		-- another footstep: re-aim, and if he'd started thrashing about, he runs again
		S.Data.Pos = at
		S.Data.Source = who or S.Data.Source
		S.Data.Searching = false
		S.Data.Lure = nil -- (v183: somebody real)
		return
	end
	setState("Charge", { Pos = at, Source = who, Quiet = quiet })
	S.LastContact = now()
	S.HuntTarget = who
	if who then
		S.LastFelt[who] = at
	end
	-- (quiet: v127's constant pursuit, a run with no roar; the loud ones stay rare)
	if not quiet and now() - (S.LastRoar or -1e9) > 6 and S.Head then
		S.LastRoar = now()
		ctx.Audio.playAt("Roar", S.Head.Position, { Caption = true })
		if who and valid(who) then
			ctx.Remotes.Shake:FireClient(who, 0.5, 0.5)
			ctx.PlayerState.addNerve(who, -8)
		end
	end
	ctx.Director.addTension(12)
end

STATES.Charge = function(_, visible)
	local d = S.Data
	local I = tune()
	if engage(visible) then
		return
	end
	if grabAnyone() then
		return
	end
	local speed = d.Speed or (I.ChargeSpeed + (S.Frenzy and 0.5 or 0))
	-- (v126) a run at someone's current position: he keeps re-aiming at where they are now
	local homing = d.Homing
	runSounds(homing)
	if homing and now() < (d.HomingUntil or 0) and valid(homing) and not homing:GetAttribute("Hiding") and not spared(homing) then
		local r = rootOf(homing)
		if r and now() >= (d.NextAim or 0) and not keepingStill(homing) then
			d.NextAim = now() + 0.5
			d.Pos = r.Position
			d.Searching = false
		end
	elseif homing and valid(homing) and homing:GetAttribute("Hiding") and not d.Searching then
		-- (they got into a hiding spot on the way: he goes straight to it and listens)
		local spot = ctx.Hiding.spotOf(homing)
		if spot then
			d.Homing = nil
			S.HeardHide[spot] = now()
			S.SpotCooldown[spot] = nil
			inspect(spot, speed)
			return
		end
	end
	-- (v182) running at someone who turns round and sees his light coming: he stops, he bows, then he runs (each of them at most every
	-- GlareEvery s). It's what he's known for and hardly anyone had ever seen it (0.06 a player: it could only start a run, not come in one)
	if homing and not d.Searching and S.Mode == "Hunt" and not S.FinalRun and figure() and valid(homing) and not homing:GetAttribute("Hiding")
		and not S.Nav.AtDoor then
		local r = rootOf(homing)
		if r and (r.Position - pos()).Magnitude > (I.GlareRun or 16) and glare(homing, I.GlareEvery or 45) then
			return
		end
	end
	if not d.Searching then
		follow(d.Pos, speed)
		local off = d.Pos - pos()
		local arrived = V(off.X, 0, off.Z).Magnitude < 3.5 and math.abs(off.Y) < 6
		if arrived or (S.Nav.Arrived and off.Magnitude < 9) or S.Nav:isStuck() or now() - S.StateStart > 25 then
			-- whoever made it is hiding right here: he heard them get in. (Not a caller still in their
			-- head start: they were told "HIDE. NOW." and did, and he went straight to the shower they
			-- picked. v87 logs: 29 of 50 captures came within 25 s of a 911 call, in that bathroom.)
			local src = d.Source
			local spot = src and not spared(src) and ctx.Hiding.spotOf(src)
			if spot and (spot.Position - pos()).Magnitude < 12 then
				inspect(spot)
				return
			end
			d.Searching = true
			d.SearchUntil = now() + I.ChargeSearchTime
			d.NextPoint = 0
			if d.Lure then
				-- (v183) one of the dead made that noise: nobody here. He looks round, and he knows whose it was
				-- (still "Charge": neither his pursuit nor his sense starts from there, so he's off everyone till it's over)
				d.SearchUntil = now() + ctx.Config.Haunt.Puzzled
				speak("Haunted")
			else
				growl()
			end
		end
		return
	end
	if now() >= d.SearchUntil then
		patrol()
		return
	end
	erratic(d, d.Pos, speed * 0.7)
end

STATES.Investigate = function(_, visible)
	if engage(visible) then
		return
	end
	local d = S.Data
	local I = tune()
	if figure() then
		if grabAnyone() then
			return
		end
		if not d.Started then
			d.Started = true
			S.Nav:goTo(reachable(d.Pos), { Speed = I.InvestigateSpeed, Tolerance = 3 })
		end
		if not d.Searching then
			if S.Nav.Arrived or S.Nav:isStuck() or now() - S.StateStart > 18 then
				d.Searching = true
				d.SearchUntil = now() + I.InvestigateSearchTime
				d.NextPoint = now() + 1.2 -- (a moment's stillness first: listening)
				S.Nav:stop()
			end
			return
		end
		if now() >= d.SearchUntil then
			patrol()
			return
		end
		erratic(d, d.Pos, I.PatrolSpeed)
		return
	end
	-- (classic brain)
	if huntTarget() then
		startHunt()
		return
	end
	if not d.Started then
		d.Started = true
		S.Nav:goTo(reachable(d.Pos), { Speed = I.ProwlSpeed - 2, Tolerance = 3 })
	end
	if now() - S.StateStart > 22 then
		patrol()
		return
	end
	if S.Nav.Arrived or S.Nav:isStuck() then
		if not d.LookUntil then
			d.LookUntil = now() + 1.6 + math.random() * 1.4
			d.LookFrom = now()
			S.Nav:stop()
			return
		end
		if now() < d.LookUntil then
			local k = (now() - d.LookFrom) / (d.LookUntil - d.LookFrom)
			local yaw = math.sin(k * math.pi * 2) * 1.2
			faceToward(pos() + (CFrame.Angles(0, yaw, 0) * (d.Pos - pos() + V(0.01, 0, 0.01))).Unit * 5)
			return
		end
		if not d.Checked then
			d.Checked = true
			local spot = searchSpot(d.Pos, d.Source, {})
			if spot and math.random() < 0.6 and now() >= (S.SpotCooldown[spot] or 0) then
				S.SpotCooldown[spot] = now() + 20
				checkSpot(spot, "Patrol", { Route = patrolRoute(), Index = 0 })
				return
			end
		end
		patrol()
	end
end

local function investigate(at: Vector3, source: Player?)
	if S.State == "Investigate" and S.Data.Pos and (S.Data.Pos - at).Magnitude < 8 then
		return -- (already on his way there)
	end
	setState("Investigate", { Pos = at, Source = source })
	S.HuntTarget = nil
	if figure() then
		growl()
	end
end

-- stop at a hiding spot and listen (the heartbeat minigame for whoever's inside)
inspect = function(spot, speed: number?)
	if not spot or S.State == "Inspect" or now() < (S.SpotCooldown[spot] or 0) then
		return
	end
	S.SpotCooldown[spot] = now() + 30
	setState("Inspect", { Spot = spot, Phase = "Approach" })
	S.HuntTarget = nil
	S.Nav:goTo(spot.Exit.Position, { Speed = speed or tune().InvestigateSpeed, Tolerance = 2.5, Hurry = speed ~= nil })
	speak("Inspect")
end

local function ripOut(who: Player, spot)
	if grabFails(who) then
		patrol() -- (the owner can't be caught: they stay hidden, he gives up on the spot)
		return
	end
	ctx.Audio.playAt("DoorYank", spot.Position, { CaptionText = "[The door is ripped open]", CaptionRange = 50 })
	ctx.Hiding.exit(who, true)
	who:SetAttribute("CaughtHow", "Hiding")
	if ctx.Capture.capture(who) then
		S.Memory[who] = nil
		afterCapture(who)
	else
		patrol()
	end
end

--[[
	Surprises (v104, a player: "no surprise factor to scare you"). A minute into the hunt, and then
	every minute and a half or two, he doesn't just patrol:
	• Closet: he slips unseen into an empty closet / wardrobe / shower near someone out in the
	  open and waits. Come within 15 studs and its door creaks (the warning); walk up to it and he
	  bursts out at you. Nobody comes in 40 s: he slips out again. Climb into it and he has you.
	• Behind you: someone alone, out in the open, not looking: he's suddenly standing a few steps
	  behind them, breathing. Turn round and he screams and comes for you; don't, and after a few
	  seconds he's gone again (a whisper, the breathing stops).
]]
-- (v105: the v104 logs had 0.07 surprises per player: the hunt runs ~3 minutes, so a first one at a
-- minute and then every 75-120 s rarely came round. Sooner, and a little more often.)
-- (v142: the v141 logs still had 5 players in 456 surprised: since v134 the hunt is 2-3 minutes, so a first one at 35 s and
-- then every 55-90 s gave a night one try at most, and the brain only tried from Patrol / Search, which the constant
-- pursuit (v127) hardly leaves him in. Now from any state the pursuit can take him from, sooner and more often.)
local SURPRISE = { Gap = { 40, 65 }, Retry = 6, ClosetWait = 40, Warn = 15, Burst = 7.5, StalkWait = 7 }

local function nextSurprise()
	S.NextSurprise = now() + SURPRISE.Gap[1] + math.random() * (SURPRISE.Gap[2] - SURPRISE.Gap[1])
end

local function outInTheOpen(p: Player): BasePart?
	if not valid(p) or p:GetAttribute("Hiding") or p:GetAttribute("Captured") then
		return nil
	end
	return rootOf(p)
end

local function hideInCloset(): boolean
	local best, bestScore = nil, -math.huge
	for _, spot in ctx.Hiding.all() do
		if spot.Exit and not ctx.Hiding.occupant(spot) then
			local exit = spot.Exit.Position
			if not Perception.anyoneSees(exit + V(0, 3, 0), S.Model) then
				for _, p in ctx.Util.activePlayers() do
					local r = outInTheOpen(p)
					if r and math.abs(r.Position.Y - exit.Y) < 8 then
						local d = (r.Position - exit).Magnitude
						if d > 14 and d < 32 then
							local score = -math.abs(d - 20) + math.random() * 4
							if score > bestScore then
								best, bestScore = spot, score
							end
						end
					end
				end
			end
		end
	end
	if not best then
		return false
	end
	S.Nav:stop()
	S.Root.Anchored = true
	S.Model:PivotTo(OFFSTAGE)
	setState("Closet", { Spot = best, Until = now() + SURPRISE.ClosetWait })
	if ctx.Journey and ctx.Journey.event then
		for _, p in ctx.Util.activePlayers() do
			local r = outInTheOpen(p)
			if r and (r.Position - best.Exit.Position).Magnitude < 34 then
				ctx.Journey.event(p, "Surp", "Closet")
			end
		end
	end
	if ctx.Director.logTruthRaw and not S.LoggedCloset then
		S.LoggedCloset = true
		ctx.Director.logTruthRaw("He hid in the closets too. Not to sleep: to wait for someone to walk past.")
	end
	return true
end

-- out of the closet at someone
local function burstOut(spot, p: Player)
	local r = rootOf(p) :: BasePart
	local exit = spot.Exit.Position
	local at = exit
	-- (they're standing right on the way out, thrown out of it: he comes out beside them)
	if (V(r.Position.X, exit.Y, r.Position.Z) - exit).Magnitude < 3 then
		local out = V(exit.X - spot.Position.X, 0, exit.Z - spot.Position.Z)
		local side = out.Magnitude > 0.1 and V(-out.Unit.Z, 0, out.Unit.X) or V(1, 0, 0)
		at = exit + side * 4
		if NavGrid.ready() and not NavGrid.roomAt(V(at.X, exit.Y - 3, at.Z), nil, { S.Model }) then
			at = exit - side * 4
		end
	end
	placeAt(at, r.Position)
	nextSurprise()
	S.StungAt[p] = now()
	ctx.Audio.playAt("DoorYank", spot.Position, { CaptionText = "[Something BURSTS out at you]", CaptionRange = 50 })
	ctx.Audio.playAt("Roar", S.Head.Position, { Caption = false })
	ctx.Audio.playFor(p, "Stinger")
	ctx.Remotes.Shake:FireClient(p, 0.9, 0.7)
	if ctx.Journey then
		ctx.Journey.count(p, "Surprised")
	end
	startChase(p)
	S.Data.HoldUntil = now() + 0.7 -- (the scream: a beat to turn and run)
end

STATES.Closet = function()
	local d = S.Data
	local spot = d.Spot
	local exit = spot.Exit.Position
	-- someone climbed in with him (Hard: that's it; Normal: thrown out, and a beat to run)
	local inside = ctx.Hiding.occupant(spot)
	if inside then
		placeAt(exit, spot.Position)
		nextSurprise()
		if workspace:GetAttribute("Difficulty") == "Hard" then
			ripOut(inside, spot)
		else
			ctx.Hiding.exit(inside, true)
			burstOut(spot, inside)
		end
		return
	end
	for _, p in ctx.Util.activePlayers() do
		local r = outInTheOpen(p)
		if r and math.abs(r.Position.Y - exit.Y) < 8 then
			local dist = (r.Position - exit).Magnitude
			if dist < (SURPRISE.Warn + SURPRISE.Burst) / 2 and d.Warned and not d.Spoke then
				d.Spoke = true
				speak("Closet", true)
			end
			if dist < SURPRISE.Warn and not d.Warned then
				d.Warned = true
				ctx.Audio.playAt(ctx.Hiding.sound(spot, true), spot.Position, { Pitch = 0.7, CaptionText = "[A creak... from a hiding place close by]", CaptionRange = 18 })
			end
			if dist < SURPRISE.Burst then
				burstOut(spot, p)
				return
			end
		end
	end
	if now() >= d.Until and not Perception.anyoneSees(exit + V(0, 3, 0), S.Model) then
		-- nobody came: out again, quietly
		placeAt(exit, exit + V(0, 0, -1))
		nextSurprise()
		patrol()
	end
end

local function standBehind(): boolean
	for _, p in ctx.Util.activePlayers() do
		local r = outInTheOpen(p)
		if r then
			-- (alone: nobody else within 25 studs to see him first)
			local alone = true
			for _, q in ctx.Util.activePlayers() do
				local rq = q ~= p and rootOf(q)
				if rq and (rq.Position - r.Position).Magnitude < 25 then
					alone = false
				end
			end
			local look = r.CFrame.LookVector
			local back = V(-look.X, 0, -look.Z)
			if alone and back.Magnitude > 0.1 then
				back = back.Unit
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { S.Model, p.Character :: Instance }
				local room = ctx.Rooms.find(r.Position)
				for _, dist in { 6.5, 5.5, 8 } do
					local at = r.Position + back * dist
					local down = workspace:Raycast(at + V(0, 2, 0), V(0, -9, 0), params)
					local floor = down and V(at.X, down.Position.Y, at.Z)
					-- room to stand, in the same room, nothing between him and them
					if floor and math.abs(floor.Y - (r.Position.Y - 3)) < 2.5 and ctx.Rooms.find(floor + V(0, 3, 0)) == room
						and (not NavGrid.ready() or NavGrid.roomAt(floor, nil, { S.Model }))
						and not workspace:Raycast(floor + V(0, 5, 0), (r.Position + V(0, 1.5, 0)) - (floor + V(0, 5, 0)), params) then
						S.Nav:stop()
						placeAt(floor + V(0, 1, 0), r.Position)
						S.Root.Anchored = true
						if ctx.Journey and ctx.Journey.event then
							ctx.Journey.event(p, "Surp", "Behind")
						end
						setState("Stalk", { Target = p, Start = now(), Until = now() + SURPRISE.StalkWait })
						-- (a couple of seconds in: "Turn around.")
						local mine = S.Data
						task.delay(2.2, function()
							if S.State == "Stalk" and S.Data == mine then
								speak("Behind", true)
							end
						end)
						-- (his breathing, right there; a joint cracks)
						ctx.Audio.playAt(breathKey(), S.Head.Position, { CaptionRange = 14 })
						if ctx.Director.logTruthRaw and not S.LoggedStalk then
							S.LoggedStalk = true
							ctx.Director.logTruthRaw("Sometimes, when you were alone, he was right behind you. Most of the time you never turned round.")
						end
						return true
					end
				end
			end
		end
	end
	return false
end

STATES.Stalk = function(_, visible)
	local d = S.Data
	local p = d.Target
	local r = valid(p) and not p:GetAttribute("Hiding") and rootOf(p)
	local turned = nil
	if r then
		faceToward(r.Position)
		local to = V(pos().X - r.Position.X, 0, pos().Z - r.Position.Z)
		local look = r.CFrame.LookVector
		if to.Magnitude > 0.1 and V(look.X, 0, look.Z).Unit:Dot(to.Unit) > 0.55 and now() - d.Start > 0.5 then
			turned = p
		end
	end
	-- (or someone else walks in on him)
	for _, q in visible do
		if not turned and q ~= p then
			turned = q
		end
	end
	if turned then
		-- they turned round: he SCREAMS
		S.Root.Anchored = false
		serverOwn()
		nextSurprise()
		S.StungAt[turned] = now()
		ctx.Audio.playAt("Roar", S.Head.Position, { CaptionText = "[A SCREECH, right behind you]", CaptionRange = 30 })
		ctx.Audio.playFor(turned, "Stinger")
		ctx.Audio.playFor(turned, "GaspDeep")
		ctx.Remotes.Shake:FireClient(turned, 1, 0.8)
		if ctx.Journey then
			ctx.Journey.count(turned, "Surprised")
		end
		startChase(turned)
		S.Data.HoldUntil = now() + 0.7 -- (the scream: a beat to turn and run)
		return
	end
	if not r or now() >= d.Until then
		-- they never turned round: (v141: the logs had 0.01 surprises landing per player, nearly everyone just walked on and
		-- never knew) a SCREECH right behind them; they whip round and he's already gone
		if r then
			ctx.Audio.playAt("Screech", S.Head.Position, { Caption = false, Volume = 0.9 })
			ctx.Audio.playFor(p, "Stinger")
			ctx.Remotes.Shake:FireClient(p, 0.8, 0.5)
			if ctx.Journey then
				ctx.Journey.count(p, "Surprised")
			end
		end
		ctx.Audio.playAt("CreatureWhisper", S.Head.Position, { Caption = false })
		S.Root.Anchored = false
		serverOwn()
		nextSurprise()
		if not relocate() then
			withdraw()
		else
			patrol()
		end
	end
end

trySurprise = function(): boolean
	if now() < (S.NextSurprise or math.huge) or S.Frenzy or inCaptiveGrace() then
		return false
	end
	-- (nobody's in a chase or being taken, and the call hasn't just been made)
	S.SurpriseFlip = not S.SurpriseFlip
	local ok = if S.SurpriseFlip then (standBehind() or hideInCloset()) else (hideInCloset() or standBehind())
	if not ok then
		S.NextSurprise = now() + SURPRISE.Retry
	end
	return ok
end
Intruder._surprise = function(kind: string?) -- (tests)
	S.NextSurprise = 0
	if kind == "closet" then
		return hideInCloset()
	elseif kind == "behind" then
		return standBehind()
	end
	return trySurprise()
end

STATES.Inspect = function(_, visible)
	local d = S.Data
	local spot = d.Spot
	local I = tune()
	if d.Phase == "Approach" then
		-- (someone he sees on the way: that comes first. v133: 16 studs, was 9: he ran past people to get to
		-- someone else's closet)
		for _, p in visible do
			local r = rootOf(p)
			if r and (r.Position - pos()).Magnitude < 16 and engage({ p }) then
				return
			end
		end
		if grabAnyone() then
			return
		end
		if S.Nav.Arrived or S.Nav:isStuck() or now() - S.StateStart > 12 then
			if (pos() - spot.Exit.Position).Magnitude > 7 then
				patrol() -- (couldn't get there)
				return
			end
			S.Nav:stop()
			faceToward(spot.Position)
			local dur = I.InspectTime[1] + math.random() * (I.InspectTime[2] - I.InspectTime[1])
			d.Phase = "Listen"
			d.Until = now() + dur
			-- (v179: he's polite: he knocks first)
			ctx.Audio.playAt("PoliteKnock", spot.Position, { CaptionRange = 40 })
			task.delay(1.3, function()
				if S.State == "Inspect" and S.Data == d then
					ctx.Audio.playAt(breathKey(), spot.Position, { CaptionText = "[Something right outside. Listening.]", CaptionRange = 18 })
				end
			end)
			local who = ctx.Hiding.occupant(spot)
			d.Occupant = who
			if who then
				-- (listening at your door, and he says so)
				task.delay(2.2, function()
					if S.State == "Inspect" and S.Data == d then
						speak("Heart", true)
					end
				end)
			end
			if who and ctx.Heartbeat then
				ctx.Heartbeat.begin(who, dur, function()
					if S.State == "Inspect" and S.Data == d then
						d.Heard = true
					end
				end)
			end
		end
		return
	end
	-- listening at the door (he ignores everything else meanwhile)
	local who = d.Occupant
	if who then
		if ctx.Hiding.spotOf(who) ~= spot then
			-- they came out while he's standing right here
			d.Occupant = nil
			if ctx.Heartbeat then
				ctx.Heartbeat.stop(who)
			end
			local r = rootOf(who)
			if valid(who) and r and (r.Position - pos()).Magnitude < 12 and tryGrab(who) then
				return
			end
			patrol()
			return
		end
		if d.Heard then
			d.Occupant = nil
			ripOut(who, spot)
			return
		end
	end
	if now() >= d.Until then
		-- nothing. He turns away and goes somewhere else
		if who and ctx.Heartbeat and ctx.Heartbeat.pass then
			ctx.Heartbeat.pass(who)
			-- (the last beat went unanswered: that was the one he heard)
			if d.Heard then
				d.Occupant = nil
				ripOut(who, spot)
				return
			end
		end
		S.SpotCooldown[spot] = now() + 40
		patrol()
	end
end

-- (a firecracker, or v183 a noise one of the dead makes) no use while he's down, busy with someone he can see, or a player
local DEAF_TO_BANGS = { Retreat = true, Stunned = true, Trapped = true, Gone = true, Stopped = true, Chase = true, Puppet = true }

-- listening at a hiding spot, he leaves it: a friend's way to save you
local function leaveSpot(text: string)
	if S.State ~= "Inspect" or not S.Data then
		return
	end
	local occ = S.Data.Occupant
	if occ and ctx.Heartbeat and ctx.Heartbeat.isActive(occ) then
		ctx.Heartbeat.stop(occ)
		ctx.Remotes.Notify:FireClient(occ, text, "info")
	end
	if S.Data.Spot then
		S.SpotCooldown[S.Data.Spot] = now() + 20
	end
end

--[[
	Someone who's out of the night makes a noise (v183, HauntService): he goes and looks, and stands there puzzled for a moment
	(Config.Haunt.Puzzled) before he's after anyone again. Unlike a firecracker it never breaks off a run he's making at someone he
	can see, a loud run (that's what the slam and the hiding spots are for), or the last run. Returns whether he went.
]]
function Intruder.canLure(): boolean
	return S.Mode == "Hunt" and S.InHouse and S.Root ~= nil and not S.FinalRun and not S.AdminFrozen
end

function Intruder.lure(at: Vector3): boolean
	local st = S.State
	if not Intruder.canLure() or DEAF_TO_BANGS[st] or st == "Glare" or st == "Offstage" or st == "Lurk" then
		return false
	end
	if st == "Charge" and S.Data.Homing and not S.Data.Quiet then
		return false
	end
	leaveSpot("A noise in the house pulled him away. Stay hidden.")
	setState("Patrol", { Route = patrolRoute(), Index = 0 })
	charge(reachable(at), nil, true)
	if S.State ~= "Charge" then
		return false
	end
	S.Data.Lure = true
	S.Data.Speed = tune().PursueSpeed
	S.PursueTarget, S.PursueUntil = nil, 0
	return true
end

-- what he does about a noise he heard, depending on what he's doing
local function onNoise(ev)
	if ev.Kind == "Intruder" or ev.Kind == "Car" then
		return
	end
	local st = S.State
	local who = ev.Source
	if spared(who) then
		return
	end
	-- a firecracker: whatever he was doing (short of chasing someone he can see, or being down), he
	-- goes to the bang. Listening at a hiding spot, he leaves it: a friend's way to save you
	if ev.Kind == "Firecracker" then
		if DEAF_TO_BANGS[st] then
			return
		end
		leaveSpot("The bang pulled him away. Stay hidden.")
		charge(ev.Position, nil)
		return
	end
	if figure() then
		-- busy: listening at a hiding spot, carrying someone off, stunned, trapped, or he can see you
		if st == "Inspect" or st == "Retreat" or st == "Stunned" or st == "Trapped" or st == "Gone" or st == "Stopped" or st == "Chase" or st == "CheckSpot" then
			return
		end
		-- someone tied up in the boiler room: their breathing doesn't carry; struggling does, but it
		-- only brings him down to look now and then (he isn't going to sit down there)
		if who and who:GetAttribute("Captured") then
			if ev.Kind ~= "Struggle" or inCaptiveGrace() or now() - (S.LastCaptiveNoise or -1e9) < 60 then
				return
			end
			S.LastCaptiveNoise = now()
			if st ~= "Charge" then
				investigate(ev.Position, nil)
			end
			return
		end
		-- just after a capture, nothing from the basement brings him back down (the rescue window)
		if inCaptiveGrace() and ctx.Rooms.floorOf(ev.Position) == "Basement" then
			return
		end
		-- a hiding spot giving itself away (its door, a gasp, breathing): he goes and listens there
		local spot = who and ctx.Hiding.spotOf(who)
		if spot and (ev.Kind == "Hide" or ev.Kind == "Gasp" or ev.Kind == "Breathing") then
			S.HeardHide[spot] = now()
			inspect(spot)
			return
		end
		-- how loud it is where he stands; something quieter than what he's after doesn't distract him
		local reach = ev.Radius or 0
		if ctx.Rooms.floorOf(ev.Position) ~= ctx.Rooms.floorOf(pos()) then
			reach *= ctx.Config.Noise.FloorDropMultiplier
		end
		local loud = reach - (ev.Position - pos()).Magnitude
		local cur = S.Heard
		if cur and now() - cur.T < 3 and loud < cur.Loud - 3 and not (who ~= nil and who == cur.Source) then
			return
		end
		S.Heard = { Loud = loud, T = now(), Source = who }
		-- footsteps (walking or running near him) and anything big: he charges. Smaller: he looks
		local aggressive = ev.Kind == "Footsteps" or (ev.Radius or 0) >= 30 or ev.Kind == "Struggle" or ev.Kind == "Rescue" or ev.Kind == "Voice"
		if aggressive then
			charge(ev.Position, who)
		elseif st ~= "Charge" then
			investigate(ev.Position, who)
		end
		return
	end
	-- (classic brain)
	local spot = who and ctx.Hiding.spotOf(who)
	if spot and (ev.Kind == "Hide" or ev.Kind == "Gasp" or ev.Kind == "Breathing") then
		S.HeardHide[spot] = now()
		if (st == "Patrol" or st == "Investigate" or st == "Prowl" or st == "Search")
			and (spot.Position - pos()).Magnitude < 22 and now() >= (S.SpotCooldown[spot] or 0) then
			S.SpotCooldown[spot] = now() + 20
			if st == "Search" then
				checkSpot(spot, "Search", S.Data)
			else
				checkSpot(spot, "Patrol", { Route = patrolRoute(), Index = 0 })
			end
		end
		return
	end
	if st == "Patrol" then
		investigate(ev.Position, who)
	elseif st == "Search" and (ev.Radius or 0) >= 20 and S.Data.Pos and (ev.Position - S.Data.Pos).Magnitude > 14 then
		investigate(ev.Position, who)
	elseif st == "Withdraw" and ev.Kind ~= "Footsteps" and ev.Kind ~= "Breathing" and (ev.Radius or 0) >= 14
		and (ev.Position - pos()).Magnitude < 22 and (S.Data.Until or 0) - now() > 3 then
		investigate(ev.Position, who)
	end
end

--[[
	Walking right past someone's hiding spot: unless they're holding their breath, he may hear
	them (the more scared they are, the likelier). They're warned the moment he's close.
	Figure brain: he stops there and listens (heartbeat minigame). Classic: he opens it.
]]
local function listenForBreath(dt: number): boolean
	local here = pos()
	S.PassChecked = S.PassChecked or {}
	for _, p in ctx.Util.sessionPlayers() do
		local spot = p:GetAttribute("Hiding") and ctx.Hiding.spotOf(p)
		if spot and not p:GetAttribute("AdminGhost") then
			local off = spot.Position - here
			local dist = V(off.X, 0, off.Z).Magnitude
			local sameFloor = math.abs(off.Y) < 6
			if dist < 11 and sameFloor then
				if now() - (S.NearWarned[p] or -1e9) > 25 then
					S.NearWarned[p] = now()
					ctx.Director.think(p, "He's right outside. Hold your breath.|breath")
					ctx.PlayerState.addNerve(p, -6)
				end
			end
			if dist > 10 then
				S.PassChecked[spot] = nil
			end
			if dist < 6 and sameFloor and not p:GetAttribute("HoldingBreath") and now() >= (S.SpotCooldown[spot] or 0) then
				local nerve = math.clamp((tonumber(p:GetAttribute("Nerve")) or 100) / 100, 0, 1)
				if figure() then
					-- once per pass: does he hear them?
					if not S.PassChecked[spot] then
						S.PassChecked[spot] = true
						if math.random() < tune().InspectNearChance * (0.6 + 0.8 * (1 - nerve)) then
							S.HeardHide[spot] = now()
							inspect(spot)
							return true
						end
					end
				elseif math.random() < (0.1 + 0.35 * (1 - nerve)) * dt then
					S.SpotCooldown[spot] = now() + 25
					S.HeardHide[spot] = now()
					if S.State == "Search" then
						checkSpot(spot, "Search", S.Data)
					else
						checkSpot(spot, "Patrol", { Route = patrolRoute(), Index = 0 })
					end
					return true
				end
			end
		end
	end
	return false
end

STATES.Retreat = function(_, visible)
	local d = S.Data
	if now() >= (d.BlindUntil or 0) then
		for _, p in visible do
			local r = rootOf(p)
			-- (measured from his eyes, like the sighting itself)
			if r and (r.Position - (S.Head and S.Head.Position or pos())).Magnitude < tune().WithdrawNotice then
				startChase(p)
				return
			end
		end
	end
	local t = now() - S.StateStart
	if t >= d.Duration and (S.Nav.Arrived or S.Nav:isStuck() or t > d.Duration + 20) then
		resume()
	end
end

STATES.Stunned = function()
	local d = S.Data
	-- (tasered: a shorter stun, then he limps after you slowly instead of backing off)
	if d.Taser then
		if now() - S.StateStart >= ctx.Config.Taser.Stun then
			S.SlowUntil = now() + ctx.Config.Taser.Slow
			S.Humanoid.WalkSpeed = tune().WalkSpeed
			if S.Model then
				S.Model:SetAttribute("Slowed", true)
				task.delay(ctx.Config.Taser.Slow, function()
					if S.Model and now() >= (S.SlowUntil or 0) then
						S.Model:SetAttribute("Slowed", nil)
					end
				end)
			end
			resume()
		end
		return
	end
	-- (a rocket: down for longer, then he limps away slowly)
	if d.Rocket then
		if now() - S.StateStart >= ctx.Config.Rocket.Stun then
			S.SlowUntil = now() + ctx.Config.Rocket.Slow
			S.Humanoid.WalkSpeed = tune().WalkSpeed
			if S.Model then
				S.Model:SetAttribute("Slowed", true)
				task.delay(ctx.Config.Rocket.Slow, function()
					if S.Model and now() >= (S.SlowUntil or 0) then
						S.Model:SetAttribute("Slowed", nil)
					end
				end)
			end
			retreat(d.From, tune().RetreatAfterStun, nil, tune().RetreatBlindStun or 10)
		end
		return
	end
	-- (v161 a rolled weapon: down for the weapon's Stun, slowed if it slows, then back at you or off to lick his wounds;
	-- and for a few seconds after, weapons only stagger him: nobody stun-locks him)
	if d.Weapon then
		local W = d.Weapon
		if now() - S.StateStart >= (W.Stun or 2) then
			S.WeaponImmuneUntil = now() + ((ctx.Config.Weapons and ctx.Config.Weapons.StunImmune) or 6)
			if W.Slow then
				S.SlowUntil = now() + W.Slow
				if S.Model then
					S.Model:SetAttribute("Slowed", true)
					task.delay(W.Slow, function()
						if S.Model and now() >= (S.SlowUntil or 0) then
							S.Model:SetAttribute("Slowed", nil)
						end
					end)
				end
			end
			S.Humanoid.WalkSpeed = tune().WalkSpeed
			if W.Retreat then
				retreat(d.From, tune().RetreatAfterStun, nil, tune().RetreatBlindStun or 10)
			else
				resume()
			end
		end
		return
	end
	if now() - S.StateStart >= tune().StunTime then
		S.Humanoid.WalkSpeed = tune().WalkSpeed
		retreat(d.From, tune().RetreatAfterStun, nil, tune().RetreatBlindStun or 10)
	end
end

STATES.Trapped = function()
	local d = S.Data
	local I = tune()
	local door = ctx.Doors.get("Basement")
	if not door then
		startHunt()
		return
	end
	if not door.Locked or door.IsOpen then
		S.Nav.DoorFilter = nil
		startHunt()
		return
	end
	local t = now() - S.StateStart
	if t > I.TrappedEscapeTime then
		S.Nav.DoorFilter = nil
		ctx.Doors.setLocked(door, false)
		ctx.Doors.open(door, "Intruder", true)
		ctx.Audio.playAt("DoorForce", door.Position, { CaptionText = "[The basement door bursts open]", CaptionRange = 120 })
		ctx.Director.logTruthRaw("Curtis forced the basement door open.")
		ctx.Remotes.Notify:FireAllClients("The basement door just gave way.", "danger")
		startHunt()
		return
	end
	if t > I.TrappedEscapeTime - 25 then
		if now() >= (d.NextBang or 0) then
			d.NextBang = now() + 3 + math.random() * 2
			S.Nav:goTo(V(9, -10, 1), { Speed = tune().ChargeSpeed })
			ctx.Audio.playAt("DoorForce", door.Position, { CaptionText = "[Someone slamming into the basement door]", CaptionRange = 90 })
			ctx.Noise.emit(door.Position, 50, "Intruder")
		end
	elseif S.Nav.Arrived and now() >= (d.NextMove or 0) then
		d.NextMove = now() + 5 + math.random() * 5
		local list = nodes(function(n)
			return n.Room == "Basement" or n.Room == "Boiler"
		end)
		local n = ctx.Util.choice(list)
		if n then
			S.Nav:goTo(n.Pos, { Speed = tune().WalkSpeed })
		end
	end
end

---------------------------------------------------------------------------
-- Think loop
---------------------------------------------------------------------------
-- which gait the clients should animate (client/Controllers/Creature)
-- going for someone (or a sound) flat out: the hunched lope and the running footsteps, whatever the speed
local function hurrying(speed: number): boolean
	local st = S.State
	-- (v133: running to a hiding spot to listen at it, Inspect / CheckSpot on the way, is running too: it used to
	-- show as a walk, him strolling past you to someone else's closet)
	return speed > 4 and (st == "Chase" or st == "Charge" or st == "Prowl" or st == "Retreat" or (st == "Lurk" and speed > 7) or (st == "Puppet" and S.PuppetRun == true)
		or ((st == "Inspect" or st == "CheckSpot" or st == "Investigate") and speed > 7.5))
end

local function gaitFor(speed: number): string
	local st = S.State
	if st == "Puppet" and S.PuppetGait then
		return S.PuppetGait
	end
	if S.HoldGait and now() < (S.HoldUntil or 0) then
		return S.HoldGait
	end
	-- (v182) at a door slammed on him: upright while he knocks, then both hands on it
	local shut = S.Nav and S.Nav.AtDoor
	if shut and shut.Brace and shut.Brace.Until then
		return shut.Brace.Until - now() > shut.Brace.Hold * 0.45 and "Stare" or "Reach"
	end
	if st == "Stunned" then
		return "Stunned"
	elseif st == "CheckSpot" and S.Data.Phase == "Open" then
		return "Reach"
	elseif hurrying(speed) then
		return "Chase"
	elseif st == "Search" or st == "CheckSpot" then
		return "Search"
	elseif st == "Chase" and speed < 2 then
		return "Reach"
	elseif speed > 0.6 then
		return "Walk"
	elseif st == "Patrol" or st == "Investigate" or st == "Inspect" or st == "Charge" then
		-- stopped mid-sweep, or at your hiding spot: head turning, swaying, listening
		return "Search"
	elseif st == "Glare" then
		return "Bow" -- (v174: he bows to you, then he comes)
	elseif st == "Lurk" or st == "Withdraw" or st == "Ambush" then
		return "Stare"
	end
	return "Idle"
end

local function animate(dt: number)
	local v = S.Root.AssemblyLinearVelocity
	local speed = V(v.X, 0, v.Z).Magnitude
	if S.Tracks.Run then
		if hurrying(speed) then
			playTrack("Run", math.max(speed / 12, 0.7))
		elseif speed > 0.6 then
			playTrack("Walk", math.max(speed / 9, 0.5))
		else
			playTrack("Idle", 1)
		end
	end
	if S.Nav and S.Nav.AtDoor and S.Nav.AtDoor.Brace and speed < 2 then
		faceToward(S.Nav.AtDoor.Position)
	end
	local gait = gaitFor(speed)
	if S.Model:GetAttribute("Gait") ~= gait then
		S.Model:SetAttribute("Gait", gait)
	end
	-- his footsteps, in time with his stride: thunder when he runs, slow and heavy otherwise. Loud
	-- enough to hear from across the house, louder and louder the closer he is (full volume
	-- within 10 studs, fading out by 60 walking / 110 running). In the dirt under the house,
	-- heavier, softer-ground steps.
	S.StepClock += dt
	local running = hurrying(speed)
	local interval = running and math.max(3.75 / speed, 0.3) or math.max(2.6 / math.max(speed, 1), 0.3)
	if speed > tune().SneakSpeed + 0.5 and S.StepClock >= interval then
		S.StepClock = 0
		S.CaptionClock -= interval
		local caption = S.CaptionClock <= 0
		if caption then
			S.CaptionClock = running and 2 or 5
		end
		local below = pos().Y < -15
		ctx.Audio.playAt(below and ("FootstepDirt" .. math.random(1, 3)) or "Footstep", pos() - V(0, 2.5, 0), {
			Volume = running and 1.6 or 1.1,
			Pitch = (running and 0.72 or 0.8) * (0.95 + math.random() * 0.1),
			Min = 10,
			Range = running and 110 or 60,
			Caption = caption,
			CaptionText = S.Bells and (running and "[Sleigh bells, running]" or "[Sleigh bells, coming closer]") or running and "[Heavy footsteps, running]" or "[Heavy footsteps]",
			CaptionRange = running and 70 or 28,
		})
		-- (v176, the winter event) and the bells he's wearing: one shake a stride, every other one when he runs. Standing still, not a sound
		if S.Bells then
			S.BellStep = (S.BellStep or 0) + 1
			if not running or S.BellStep % 2 == 0 then
				ctx.Audio.playAt("Jingle" .. soundDice:NextInteger(1, 3), pos(), {
					Volume = running and 0.75 or 0.5,
					Pitch = 0.86 + soundDice:NextNumber() * 0.1,
					Min = 8,
					Range = running and 85 or 55,
					Caption = false,
				})
			end
		end
		-- (v174: the heel after the sole: hard leather on boards)
		if running and not below then
			task.delay(interval * 0.45, function()
				if S.Model and S.InHouse then
					ctx.Audio.playAt("Footstep", pos() - V(0, 3, 0), { Volume = 0.8, Pitch = 1.2 + math.random() * 0.1, Min = 8, Range = 70, Caption = false })
				end
			end)
		end
	end
	-- standing still, close to you, the porcelain ticks and creaks now and then (v99: his joints)
	S.CrackClock = (S.CrackClock or 8) - dt
	if S.CrackClock <= 0 then
		S.CrackClock = 6 + math.random() * 8
		if speed < 1 and S.InHouse and S.Head and S.State ~= "Gone" and S.State ~= "Trapped" then
			local near = false
			for _, p in ctx.Util.activePlayers() do
				local r = ctx.Util.getRoot(p)
				if r and (r.Position - S.Head.Position).Magnitude < 30 then
					near = true
				end
			end
			if near then
				-- (v143: now and then a long run of wet cracks, as if he's unfolding)
				local long = soundDice:NextNumber() < 0.3 -- (its own dice, so the night's other rolls stay as they were)
				ctx.Audio.playAt(long and "BoneRun" or ("BoneCrack" .. math.random(1, 2)), S.Head.Position - V(0, 2, 0), { Caption = math.random() < 0.5 })
			end
		end
	end
end

-- no real progress for a while (wedged, or a path that won't resolve), or idling in the
-- basement with nobody down there: he slips through the walls to the players' floor
unstick = function(state: string)
	local I = tune()
	local moving = state == "Prowl" or state == "Patrol" or state == "Search" or state == "Retreat" or state == "Investigate" or state == "Charge"
	local pr = S.Progress
	if not pr or (pos() - pr.Pos).Magnitude > 6 then
		S.Progress = { Pos = pos(), T = now() }
	elseif moving and now() - pr.T > I.StuckRelocate then
		S.Progress = { Pos = pos(), T = now() }
		if relocate() and state ~= "Prowl" and state ~= "Retreat" then
			patrol()
		end
		return
	end
	local room = ctx.Rooms.find(pos())
	local below = room ~= nil and room.Floor == "Basement"
	if below and state ~= "Trapped" and state ~= "Retreat" and state ~= "Chase" and state ~= "CheckSpot" and state ~= "Stunned" then
		local floors = playerFloors()
		if floors.Basement then
			S.BasementSince = nil
		else
			S.BasementSince = S.BasementSince or now()
			if now() - S.BasementSince > I.BasementIdle then
				S.BasementSince = nil
				if relocate() then
					patrol()
				end
			end
		end
	else
		S.BasementSince = nil
	end
end

--[[
	Stale hiding spots (v125, a player: "you can literally just hide and wait 2 mins and you've won").
	Stay in one hiding spot HideStale seconds and he smells you there: a thought warns you
	HideStaleWarn seconds before, then he comes and listens at it (the heartbeat minigame). Get
	through that and stay put anyway, and HideStaleAgain seconds after he walked off he's back and
	rips it open. Moving to another spot starts the clock again: hiding buys time, it doesn't win.
]]
local STALE_FREE = { Patrol = true, Investigate = true, Search = true, Prowl = true, Withdraw = true }
local function staleHiding(): boolean
	local I = tune()
	for _, p in ctx.Util.activePlayers() do
		local spot = p:GetAttribute("Hiding") and ctx.Hiding.spotOf(p)
		local h = S.HideStale[p]
		if not spot then
			S.HideStale[p] = nil
		else
			if not h or h.Spot ~= spot then
				h = { Spot = spot, Since = now(), Stage = 0 }
				S.HideStale[p] = h
			end
			if h.Stage == 1 and not h.Next and not (S.State == "Inspect" and S.Data and S.Data.Spot == spot) then
				-- he listened at it and walked off: he'll be back
				h.Next = now() + I.HideStaleAgain
				ctx.Director.think(p, ctx.Story.Hunt.StaleAfter)
			elseif h.Stage == 2 and not (S.State == "CheckSpot" and S.Data and S.Data.Spot == spot) then
				-- (still in there after all that: the owner, or he couldn't reach it) the clock starts again
				h.Stage, h.Since, h.Next, h.Warned = 0, now(), nil, nil
			end
			local due = if h.Stage == 0 then h.Since + I.HideStale elseif h.Stage == 1 then h.Next else nil
			if h.Stage == 0 and not h.Warned and now() >= h.Since + I.HideStale - I.HideStaleWarn then
				h.Warned = true
				ctx.Director.think(p, ctx.Story.Hunt.Stale)
			end
			if due and now() >= due and not spared(p) and STALE_FREE[S.State] then
				if ctx.Journey then
					ctx.Journey.event(p, "Stale", h.Stage + 1)
				end
				if h.Stage == 0 and figure() then
					h.Stage = 1
					S.HeardHide[spot] = now()
					S.SpotCooldown[spot] = nil
					inspect(spot)
				else
					-- (the second time, or the Classic brain: he knows. He opens it)
					h.Stage = 2
					S.SawHide[spot] = true
					checkSpot(spot, "Patrol", { Route = patrolRoute(), Index = 0 })
				end
				return true
			end
		end
	end
	return false
end

--[[
	The final run (v125): the police are out front (EscapeService). For these last seconds he knows
	where everyone still inside is, hiding or not, and goes for the nearest: a charge at whoever is
	out in the open, a hiding spot torn open for whoever is hiding. Get out the front door.
]]
local FINAL_BUSY = { Chase = true, CheckSpot = true, Retreat = true, Stunned = true, Trapped = true, Gone = true, Stopped = true, Puppet = true, Closet = true }
local function finalRunTick(): boolean
	if not S.FinalRun or now() > S.FinalRun or now() < (S.FinalNext or 0) or FINAL_BUSY[S.State] then
		return false
	end
	S.FinalNext = now() + 1.5
	local best, bestD = nil, math.huge
	for _, p in ctx.Util.activePlayers() do
		local r = not spared(p) and rootOf(p)
		if r then
			local d = (r.Position - pos()).Magnitude
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	if not best then
		return false
	end
	local spot = best:GetAttribute("Hiding") and ctx.Hiding.spotOf(best)
	if spot then
		S.SawHide[spot] = true
		checkSpot(spot, "Patrol", { Route = patrolRoute(), Index = 0 })
	else
		local r = rootOf(best)
		if r then
			charge(r.Position, best)
		end
	end
	return true
end
Intruder._staleHiding = staleHiding -- (tests)

--[[
	He knows where you are (v126, the owner: "He didn't even check my hiding spot. I want him to
	automatically sprint to my current location... Make the monster much scarier and harder"). Every
	SenseEvery seconds of the hunt he picks one of you, the one he went for longest ago (closest first on
	a tie), and sprints at SenseSpeed to where they are now: a charge that keeps re-aiming at them if
	they're out in the open (SenseHoming s), or straight to their hiding spot to listen at it (the
	heartbeat) if they're hiding. They're told, he says something, the screen shakes.
]]
-- how fast he chases someone: ChaseSpeed (LungeSpeed for the last few steps), a little slower alone, and (v129)
-- RookieChaseSlowdown slower after someone on their first night (v128 logs: captures 0.58 per first-nighter, 47 of
-- 66 in open chases; first-nighters quit mid-night 70%)
chaseSpeed = function(t: Player?, lunge: boolean?): number
	local I = tune()
	local solo = #ctx.Util.sessionPlayers() <= 1
	local speed = (lunge and I.LungeSpeed or I.ChaseSpeed) - (solo and I.SoloChaseSlowdown or 0)
	if t and (tonumber(t:GetAttribute("StatNights")) or 0) < 1 then
		speed -= I.RookieChaseSlowdown or 0
	end
	return speed
end
Intruder._chaseSpeed = chaseSpeed -- (tests)

local SENSE_FREE = { Patrol = true, Investigate = true, Search = true, Prowl = true, Withdraw = true }
-- (v135, the owner's screenshot: him standing at the top of the stairs, "he isn't chasing") the quiet runs also
-- break off a walk to check a hiding spot nobody's in
-- (v149, the owner: "make the monster always chasing you") and an ambush (him standing by a spot he searched, waiting) no longer
-- holds him: someone's free, he goes after them
local PURSUE_FREE = { Patrol = true, Investigate = true, Search = true, Prowl = true, Withdraw = true, CheckSpot = true, Ambush = true }

-- who his runs go for (sense and pursuit): not anyone spared or just freed (LeftAlone); on Normal, anyone
-- not caught yet before anyone on their last life (LastLifeLast); then whoever he went for longest ago,
-- the closest on a tie
local function runTarget(ok: ((Player) -> boolean)?): Player?
	local I = tune()
	local best, bestKey = nil, nil
	for _, p in ctx.Util.activePlayers() do
		local r = not spared(p) and now() >= (S.LeftAlone[p] or 0) and (not ok or ok(p)) and rootOf(p)
		-- (v177: his runs reach the attic now. Whoever's only just gone up there gets a moment to find the booster and a place to
		-- hide, unless he's up there too, or followed them up)
		if r and Navigator._inAttic(r.Position) and not Navigator._inAttic(pos()) and ctx.AtticRun and ctx.AtticRun.settling
			and ctx.AtticRun.settling(p) then
			r = nil
		end
		if r then
			local last = (I.LastLifeLast and (tonumber(p:GetAttribute("NightCaught")) or 0) > 0) and 1 or 0
			-- (v165) for a while after a climb, someone on his own floor first (the attic and the house: he went up and down
			-- after whoever came next)
			local cross = (S.Nav and S.Nav.LastClimb and os.clock() - S.Nav.LastClimb < 25
				and Navigator._inAttic(r.Position) ~= Navigator._inAttic(pos())) and 1 or 0
			local key = { cross, last, S.SensedAt[p] or -1e9, (r.Position - pos()).Magnitude }
			local better = not bestKey
			if bestKey then
				for i = 1, 4 do
					if key[i] ~= bestKey[i] then
						better = key[i] < bestKey[i]
						break
					end
				end
			end
			if better then
				best, bestKey = p, key
			end
		end
	end
	return best
end
Intruder._runTarget = runTarget -- (tests)

local function senseTick(): boolean
	local I = tune()
	if not I.SenseEvery then
		return false
	end
	if not S.NextSense then
		S.NextSense = now() + (I.SenseFirst or 15)
		return false
	end
	if now() < S.NextSense or not SENSE_FREE[S.State] then
		return false
	end
	local best = runTarget()
	S.NextSense = now() + I.SenseEvery[1] + math.random() * (I.SenseEvery[2] - I.SenseEvery[1])
	if not best then
		return false
	end
	S.SensedAt[best] = now()
	local spot = best:GetAttribute("Hiding") and ctx.Hiding.spotOf(best)
	-- (the first run of the night: a cutscene of his face as he turns to you and screams; he's held
	-- still for it, so is everyone, then he goes)
	if not S.SenseCut and ctx.Cutscene and ctx.Cutscene.heKnows and not ctx.Cutscene.isPlaying() and S.Head then
		S.SenseCut = true
		local r = rootOf(best)
		ctx.Cutscene.heKnows(S.Head.Position, r and r.Position or pos(), S.Model)
	end
	if ctx.Journey then
		ctx.Journey.event(best, "Sensed", spot and "Hiding" or "Open")
	end
	speak("Sense") -- (v139: not forced any more: it came with every loud run)
	ctx.Remotes.Shake:FireClient(best, 0.6, 0.8)
	ctx.PlayerState.addNerve(best, -10)
	runLine(best, spot and ctx.Story.Hunt.SensedHiding or ctx.Story.Hunt.Sensed)
	ctx.Director.addTension(15)
	if spot then
		S.HeardHide[spot] = now()
		S.SpotCooldown[spot] = nil
		if S.Head then
			ctx.Audio.playAt("Roar", S.Head.Position, { Caption = true })
		end
		inspect(spot, I.SenseSpeed)
	else
		local r = rootOf(best)
		if not r then
			return false
		end
		if glare(best) then -- (the stare first, if they can see him)
			return true
		end
		charge(runAim(best, r.Position), best)
		if S.State == "Charge" then
			S.Data.Speed = I.SenseSpeed
			S.Data.Homing = best
			S.Data.HomingUntil = now() + (I.SenseHoming or 10)
		end
	end
	return true
end
Intruder._senseTick = senseTick -- (tests)

-- (v148) the stare before a loud run: dead still, his face on them; at the end he charges, homing in. Up close
-- (they walked into him) he grabs; if they hide or vanish, he goes back to what he was doing
STATES.Glare = function(_, visible)
	local d = S.Data
	local I = tune()
	local who = d.Target
	local r = who and valid(who) and not who:GetAttribute("Hiding") and rootOf(who)
	if not r then
		resume()
		return
	end
	faceToward(r.Position)
	if (r.Position - pos()).Magnitude < 7 and engage(visible) then
		return
	end
	if now() >= d.Until then
		charge(runAim(who, r.Position), who)
		if S.State == "Charge" then
			S.Data.Speed = I.SenseSpeed
			S.Data.Homing = who
			S.Data.HomingUntil = now() + (I.SenseHoming or 10)
		end
	end
end

--[[
	Always after someone (v127, the owner: "Make him constantly run after someone"). Whenever he has
	nothing else to do (patrolling, searching, lying low), PursueGap s later he's running after one of
	you: the same one for up to PursueFor s, re-aiming at where they are, then whoever he went for
	longest ago. Out in the open it's a charge at PursueSpeed (v128; was SenseSpeed); hiding, he runs to the spot and listens
	(the heartbeat). The one he's after is told (at most every 25 s), quietly: the loud announcement is
	senseTick's.
]]
local function pursueTick(): boolean
	local I = tune()
	if not I.PursueGap or now() < (S.NextPursue or 0) or not PURSUE_FREE[S.State] then
		return false
	end
	-- (a cupboard he saw someone get into, or one he's already opening: that first)
	if S.State == "CheckSpot" and (S.Data.Phase ~= "Approach" or (S.Data.Spot and S.SawHide[S.Data.Spot])) then
		return false
	end
	S.NextPursue = now() + I.PursueGap
	local function usable(p: Player?): boolean
		return p ~= nil and valid(p) and not spared(p) and not p:GetAttribute("Captured") and rootOf(p) ~= nil
	end
	local target = S.PursueTarget
	if not (usable(target) and now() < (S.PursueUntil or 0) and now() >= (S.LeftAlone[target :: Player] or 0)) then
		target = runTarget(usable)
		if not target then
			return false
		end
		S.PursueTarget = target
		S.PursueUntil = now() + (I.PursueFor or 18)
		S.SensedAt[target] = now()
	end
	local who = target :: Player
	local spot = who:GetAttribute("Hiding") and ctx.Hiding.spotOf(who)
	if now() - (S.PursueTold[who] or -1e9) > 25 then
		S.PursueTold[who] = now()
		runLine(who, ctx.Story.Hunt.Pursued)
	end
	if ctx.Journey then
		ctx.Journey.count(who, "Pursued")
	end
	if spot then
		if now() < (S.SpotCooldown[spot] or 0) then
			-- (he listened at it moments ago: someone else for now)
			S.PursueUntil = 0
			return false
		end
		S.HeardHide[spot] = now()
		inspect(spot, I.PursueSpeed or I.SenseSpeed)
		return S.State == "Inspect"
	end
	local r = rootOf(who)
	if not r then
		return false
	end
	if glare(who, I.GlareEvery or 45) then
		return true
	end
	charge(runAim(who, r.Position), who, true)
	-- (v135) a quiet run, but never a silent one: a growl where he is, if they're close enough to hear it
	if S.Head and (r.Position - pos()).Magnitude < 55 and now() - (S.LastPursueGrowl or -1e9) > 7 then
		S.LastPursueGrowl = now()
		-- (v174: no beast's growl: a long breath drawn in behind the porcelain, or the porcelain itself cracking, by turns)
		S.GrowlTurn = ((S.GrowlTurn or 0) % 3) + 1
		ctx.Audio.playAt(({ "ManWhisper", "BoneRun", "Breath2" })[S.GrowlTurn], S.Head.Position, { Range = 60, Caption = true })
	end
	if S.State == "Charge" then
		S.Data.Speed = I.PursueSpeed or I.SenseSpeed
		S.Data.Homing = who
		S.Data.HomingUntil = math.min(S.PursueUntil, now() + (I.PursueFor or 18))
	end
	return true
end
Intruder._pursueTick = pursueTick -- (tests)

local function think(dt: number)
	for _, p in ctx.Util.activePlayers() do
		stillFor(p)
	end
	if S.State == "Lurk" and S.Model and not S.InHouse then
		STATES.Lurk(dt, {})
		return
	end
	if not S.Model or not S.InHouse then
		return
	end
	local state = S.State
	if state == "Offstage" or state == "Gone" or state == "Stopped" then
		return
	end
	-- (v165) on the ladder: nothing until he's off it
	if S.Climbing then
		return
	end
	-- (in a closet, waiting for someone to walk past: nothing to animate, nothing to see)
	if state == "Closet" then
		STATES.Closet(dt, {})
		return
	end
	animate(dt)
	-- (mid-pounce over the furniture: nothing else until he lands)
	if S.Leaping then
		return
	end
	-- (someone else is driving him: FinaleService)
	if state == "Puppet" then
		return
	end
	if S.Mode == "Hunt" then
		recordTrails()
		unstick(state)
		state = S.State
	end
	if S.Nav then
		S.Nav.MaxSpeed = tune().MaxSpeed -- (v126: the difficulty's cap, not always Normal's)
	end
	local visible = {}
	local head = S.Head.CFrame
	for _, p in ctx.Util.activePlayers() do
		if not spared(p) and Perception.intruderSees(head, p, S.Model) then
			table.insert(visible, p)
			local r = rootOf(p)
			if r then
				S.Memory[p] = { Pos = r.Position, Time = now() }
			end
		end
	end
	S.Visible = visible
	if S.Mode == "Hunt" then
		watchPeekers(dt, head)
	end
	-- he prefers the dark: passing through a lit, empty room nobody can see, he sometimes
	-- reaches for the switch (rooms go dark one by one while you're elsewhere)
	if (state == "Lurk" or state == "Withdraw" or state == "Prowl") and #visible == 0 and ctx.Power.isOn() then
		S.LightsClock = (S.LightsClock or 0) - dt
		if S.LightsClock <= 0 then
			S.LightsClock = 4
			local room = ctx.Rooms.find(pos())
			if room and ctx.Power.isRoomSwitchOn(room.Name) and math.random() < 0.35 then
				local occupied = false
				for _, p in ctx.Util.activePlayers() do
					local r = rootOf(p)
					if r and ctx.Rooms.find(r.Position) == room then
						occupied = true
					end
				end
				if not occupied and not Perception.anyoneSees(pos(), S.Model) then
					ctx.Power.setSwitch(room.Name, false)
					S.LightsClock = 45
					if ctx.Director.logTruthRaw and not S.LoggedLights then
						S.LoggedLights = true
						ctx.Director.logTruthRaw("The lights that kept going off in empty rooms were Curtis. He moves easier in the dark.")
					end
				end
			end
		end
	end
	-- passing right by someone's hiding spot: does he hear them breathing?
	if S.Mode == "Hunt" and (state == "Patrol" or state == "Search" or state == "Investigate" or state == "Prowl" or state == "Charge") then
		if listenForBreath(dt) then
			return
		end
	end
	-- murmuring to himself while he looks for you, when you're close enough to hear (v106)
	if S.Mode == "Hunt" and #visible == 0 and (state == "Patrol" or state == "Search" or state == "Investigate" or state == "CheckSpot" or state == "Prowl") then
		S.MurmurClock = (S.MurmurClock or 3) - dt
		if S.MurmurClock <= 0 then
			S.MurmurClock = 3.5
			if minPlayerDistance(pos()) < 32 and math.random() < 0.4 then
				speak("Murmur")
			end
		end
	end
	-- (v125) the police are out front: he goes for whoever is nearest, hidden or not
	if S.Mode == "Hunt" and S.FinalRun and finalRunTick() then
		return
	end
	-- (v125) someone has camped one hiding spot too long: he smells them there
	if S.Mode == "Hunt" and staleHiding() then
		return
	end
	-- (v126) every half minute or so he knows exactly where one of you is, and runs there
	-- (the Figure brain's: the Classic brain always feels where you are already)
	if S.Mode == "Hunt" and figure() and not S.FinalRun and senseTick() then
		return
	end
	-- now and then, a surprise instead of the plain patrol (v104; never while he's lying low: that's
	-- the breather to move in). (v139: tried before the pursuit below: since v127 the pursuit took every idle
	-- moment and the logs show 0.00 surprises per player from then on: the closet ambush and "behind you"
	-- never happened)
	-- (v142: from any state the pursuit could take him from, not just Patrol / Search: see SURPRISE)
	-- (v172: 0.14 begun a player, still: since v149 he's never idle, always on one of those quiet runs. A due surprise
	-- takes him off one now, if nobody's watching him and he isn't nearly there: he never gets to them... until he does)
	if S.Mode == "Hunt" and #visible == 0 and not S.FinalRun and now() >= (S.NextSurprise or math.huge)
		and (PURSUE_FREE[state] or (state == "Charge" and S.Data.Quiet and not S.Data.Lure and minPlayerDistance(pos()) > 18))
		and not Perception.anyoneSees(pos() + V(0, 4, 0), S.Model) and trySurprise() then
		return
	end
	-- (v127) and in between, he's always running after one of you
	if S.Mode == "Hunt" and figure() and not S.FinalRun and pursueTick() then
		return
	end
	local handler = STATES[state]
	if handler then
		handler(dt, visible)
	end
end

---------------------------------------------------------------------------
-- API
---------------------------------------------------------------------------
local function enterHouse(onReady: (() -> ())?)
	-- the latest caller wins (the Director may switch Lurk -> Hunt while he's still coming down)
	S.OnEntered = onReady
	if S.InHouse then
		S.OnEntered = nil
		if onReady then
			onReady()
		end
		return
	end
	if S.Entering then
		return
	end
	S.Entering = true
	task.spawn(function()
		-- he comes in far from everyone (13 Oct, the owner: "why does he spawn upstairs. Spawn him far
		-- away"): down the garage hatch if nobody's near it, else the shadowy spot farthest from you all
		local spot = ctx.Layout.Attic.GarageHatchBelow
		local far = farNode()
		if minPlayerDistance(spot) < 45 and minPlayerDistance(far) > minPlayerDistance(spot) then
			spot = far
		end
		local t0 = now()
		ensureModel()
		-- wait until nobody is around to see him come down
		while now() - t0 < 25 do
			if minPlayerDistance(spot) > 20 and not Perception.anyoneSees(spot + V(0, 4, 0), S.Model) then
				break
			end
			task.wait(1)
		end
		if S.Mode == "Offstage" or S.State == "Stopped" then
			S.Entering = false
			return
		end
		local hatch = spot == ctx.Layout.Attic.GarageHatchBelow
		S.EntrySpot = spot
		placeAt(spot, spot + V(0, 0, -8))
		if hatch then
			ctx.Audio.playAt("HatchCreak", spot + V(0, 8, -3), { CaptionText = "[Something creaks in the garage ceiling]", CaptionRange = 45 })
		end
		S.Entering = false
		S.JustEntered = hatch and spot or nil -- (the first hunt shows him here: Cutscene.heComesDown)
		S.EnteredAt = now()
		local cb = S.OnEntered
		S.OnEntered = nil
		if cb then
			cb()
		end
	end)
end

function Intruder.setMode(mode: string, cause: Player?)
	-- "Become him": the hunt starting is the moment the buyer takes over; while a player drives him,
	-- the AI's modes wait (the night ending stops him either way)
	if ctx.Monster then
		if mode == "Hunt" and ctx.Monster.pending() and ctx.Monster.takeOver() then
			return
		end
		if ctx.Monster.active() and (mode == "Hunt" or mode == "Lurk") then
			return
		end
	end
	S.Mode = mode
	if mode == "Offstage" then
		ensureModel()
		park()
		setState("Offstage")
	elseif mode == "Lurk" then
		-- hidden in the walls to begin with; he shows himself when he chooses
		ensureModel()
		park()
		setState("Lurk", { Phase = "Hidden", Until = now() + 18 + math.random() * 12 })
	elseif mode == "Hunt" then
		-- (caught mid-glimpse close to someone: he slips away and the hunt starts from far off)
		if S.InHouse and S.State == "Lurk" and minPlayerDistance(pos()) < 45 then
			park()
		end
		enterHouse(function()
			if S.Mode ~= "Hunt" or S.State == "Trapped" or S.State == "Gone" then
				return
			end
			-- already hunting: carry on
			if S.State == "Prowl" or S.State == "Chase" or S.State == "Search" or S.State == "CheckSpot" or S.State == "Withdraw" or S.State == "Ambush" or S.State == "Retreat" or S.State == "Stunned"
				or S.State == "Patrol" or S.State == "Investigate" or S.State == "Charge" or S.State == "Inspect" then
				return
			end
			startHunt()
			if cause and valid(cause) then
				S.HuntTarget = cause
			end
		end)
	end
end

-- (tests, and the Director if it ever wants a scare on cue) make his next appearance now
function Intruder.appearNow()
	if S.State == "Lurk" and S.Data.Phase == "Hidden" then
		S.Data.Until = 0
	end
end

-- something gave him away (a door he was holding shut): he runs for it
function Intruder.spook()
	if S.State == "Lurk" and S.InHouse and not S.Data.Bolting then
		bolt(S.Data)
	end
end

-- his head, for the capture jumpscare (the real one, with the mask on it)
function Intruder.getHead(): BasePart?
	return S.Face or S.Head
end

function Intruder.getModel(): Model?
	return S.Model
end

-- just broke free (or was cut free): for a few seconds he can't see, hear or grab them, and he
-- forgets where they were, so they get out of the basement (second capture = death; logs: 9 of 35
-- deaths came within a minute of getting free)
-- (leaveAlone: true = FreedLeaveAlone more seconds, or a number of them)
function Intruder.spare(player: Player, seconds: number, leaveAlone: any)
	if not S.Spared or seconds <= 0 then
		return
	end
	S.Spared[player] = now() + seconds
	-- (v128) just freed: his runs leave them be a while longer (FreedLeaveAlone) after the grace
	if leaveAlone and S.LeftAlone then
		S.LeftAlone[player] = now() + seconds + (type(leaveAlone) == "number" and leaveAlone or tune().FreedLeaveAlone or 0)
	end
	if S.Trails then
		S.Trails[player] = {}
	end
	if S.Memory then
		S.Memory[player] = nil
	end
	if S.LastFelt then
		S.LastFelt[player] = nil
	end
	if S.HuntTarget == player then
		S.HuntTarget = nil
	end
end

-- (tests) his internal state, to simulate walking where there's no physics
-- a revived player: he can't feel them for a few seconds, and forgets where they were
function Intruder.grace(player: Player, seconds: number)
	if not S.Ignore or not S.Trails then
		return
	end
	S.Ignore[player] = now() + seconds
	S.Trails[player] = {}
	if S.HuntTarget == player then
		S.HuntTarget = nil
	end
end

-- a cutscene is playing: he stays exactly where he is for a while
function Intruder.hold(seconds: number, gait: string?)
	S.HoldUntil = math.max(S.HoldUntil or 0, now() + seconds)
	-- (how he stands while a cutscene holds him: v112, Stare turns his head to the camera)
	S.HoldGait = gait
	if S.Nav then
		S.Nav:stop()
	end
end

-- owner admin panel (AdminService) ------------------------------------------
function Intruder.adminFreeze(on: boolean)
	S.AdminFrozen = on or nil
	if on and S.Nav then
		S.Nav:stop()
	end
end

function Intruder.adminIsFrozen(): boolean
	return S.AdminFrozen == true
end

-- (v154, AtticRun) he comes up through the attic hatch (or goes back down it); then he hunts, after `target` if given.
-- (v165, the owner: "the monster keeps randomly teleporting between upstairs and the attic": this placed him at the top
-- at once) He climbs it now, where you can see it: from the ladder's foot (where he's put first if he's further away; the
-- ones up there can't see the house), up through the hatch, then off after them.
function Intruder.climbInto(at: Vector3, look: Vector3?, target: Player?): boolean
	if not S.Root then
		return false
	end
	if not Intruder.isHunting() then
		Intruder.setMode("Hunt")
	end
	if S.Nav then
		S.Nav:stop()
	end
	if target and valid(target) then
		S.HuntTarget = target
		S.UnhidAt[target] = nil
		S.Ignore[target] = nil
	end
	local L = ctx.Layout.Attic
	if not (L and L.HatchTop and L.HatchBelow) or S.Climbing then
		placeAt(at, look)
		S.Progress = { Pos = pos(), T = now() }
		return true
	end
	local up = Navigator._inAttic(at)
	local foot = up and L.HatchBelow or L.HatchTop
	if (pos() - foot).Magnitude > 6 then
		placeAt(foot, at)
	end
	if S.Nav then
		S.Nav.LastClimb = os.clock()
	end
	local secs = onClimb(at, up, true) or 2
	task.delay(secs, function()
		if not S.Climbing then
			return -- (finished already)
		end
		onClimb(at, up, false)
		S.Progress = { Pos = pos(), T = now() }
		-- (v177: "After he climbs up doesn't even do anything") off the ladder and straight at them
		if target and valid(target) and not target:GetAttribute("Hiding") then
			Intruder.goFor(target)
		end
	end)
	return true
end

-- (v157, AtticRun: "he should come and really check") go to this hiding spot and listen at it (the heartbeat if someone's in it)
function Intruder.inspectSpot(spot): boolean
	if not S.InHouse or not S.Root or S.Mode ~= "Hunt" or not spot then
		return false
	end
	if ctx.Monster and ctx.Monster.active() then
		return false
	end
	local st = S.State
	if st == "Retreat" or st == "Stunned" or st == "Trapped" or st == "Gone" or st == "Stopped" or st == "Inspect" or st == "CheckSpot"
		or st == "Puppet" or st == "Offstage" or st == "Glare" then
		return false
	end
	inspect(spot)
	return true
end

-- put him a few steps behind this player (in the house, hunting)
function Intruder.adminBring(player: Player): boolean
	local root = ctx.Util.getRoot(player)
	if not root or not S.Root then
		return false
	end
	if not S.InHouse then
		Intruder.setMode("Hunt")
		return true
	end
	local behind = root.CFrame * CFrame.new(0, 0, 12)
	if S.Nav then
		S.Nav:stop()
	end
	placeAt(behind.Position, root.Position)
	S.Progress = { Pos = pos(), T = now() }
	return true
end

-- (v177, AtticRun) go for this one, now: a homing run, unless he's already on them (asked every second, adminHunt restarted his chase
-- every second)
function Intruder.goFor(player: Player): boolean
	if S.Mode ~= "Hunt" or not S.InHouse or not valid(player) or spared(player) or S.Climbing then
		return false
	end
	local d = S.Data
	if (S.State == "Chase" and d.Target == player) or (S.State == "Charge" and d.Homing == player and not d.Searching)
		or S.State == "Glare" or not (PURSUE_FREE[S.State] or S.State == "Charge" or S.State == "Lurk") then
		return false
	end
	local r = rootOf(player)
	if not r then
		return false
	end
	charge(r.Position, player, true)
	if S.State == "Charge" then
		S.Data.Speed = tune().PursueSpeed or tune().SenseSpeed
		S.Data.Homing = player
		S.Data.HomingUntil = now() + (tune().PursueFor or 18)
		S.PursueTarget, S.PursueUntil = player, S.Data.HomingUntil
	end
	return true
end

function Intruder.adminHunt(player: Player?)
	Intruder.setMode("Hunt", player)
	if figure() and player and valid(player) and S.InHouse then
		local r = rootOf(player)
		if r then
			charge(r.Position, player)
		end
		return
	end
	if player and valid(player) then
		S.HuntTarget = player
		S.UnhidAt[player] = nil
		S.Ignore[player] = nil
	end
end

function Intruder._tune()
	return tune()
end

Intruder._leapOver = function(target) return leapOver(target) end -- (tests)
Intruder._leap = function(l, t) leap(l, t) end
function Intruder._state()
	return S
end
Intruder._charge = function(at: Vector3, who: Player?) -- (tests)
	charge(at, who)
end
Intruder._patrolRoute = function() -- (tests)
	return patrolRoute()
end

-- out in the house, hunting (as opposed to hiding in the walls)
function Intruder.isHunting(): boolean
	return S.Mode == "Hunt" and S.InHouse == true
end

function Intruder.getState(): string
	return S.State
end

function Intruder.isInHouse(): boolean
	return S.InHouse and S.Root ~= nil and ctx.Rooms.isInside(S.Root.Position)
end

function Intruder.isInBasement(): boolean
	return S.InHouse and S.Root ~= nil and ctx.Rooms.floorOf(S.Root.Position) == "Basement"
end

function Intruder.position(): Vector3?
	return S.InHouse and S.Root and S.Root.Position or nil
end

-- how his navigation went so far tonight (the night log: wedged, step-backs, slips, failed
-- routes, routes planned and the milliseconds spent on them)
function Intruder.navStats(): { [string]: number }?
	return S.Nav and S.Nav.Stats or nil
end

function Intruder.trap(): boolean
	if not Intruder.isInBasement() or S.State == "Trapped" or S.State == "Gone" or (ctx.Endless and ctx.Endless.active()) then
		return false
	end
	setState("Trapped", {})
	S.Nav:stop()
	S.Nav.DoorFilter = function(door)
		return door.Id ~= "Basement"
	end
	ctx.Audio.playAt("DoorRattle", V(9, 4, 22), { CaptionText = "[The basement door handle rattles, hard]", CaptionRange = 60 })
	return true
end

function Intruder.stop()
	S.Mode = "Stopped"
	setState("Stopped")
	if S.Model and S.Nav then
		S.Nav:stop()
		S.Root.Anchored = true
	end
end

--[[
	Puppet: the brain is switched off and someone else drives him (the secret ending,
	FinaleService). He keeps his own walk and run, gait, footsteps and breathing.
	Returns a handle: place(pos, look?), moveTo(pos, speed, run?), stop(), face(pos), gait(name?),
	position(), head(), model(), hide() (off the map until the next place), release().
]]
function Intruder.puppet()
	ensureModel()
	S.Mode = "Puppet"
	setState("Puppet", {})
	S.HoldUntil = 0
	S.AdminFrozen = false
	S.PuppetRun = false
	S.PuppetGait = nil
	local P = {}
	function P.place(at: Vector3, look: Vector3?)
		placeAt(at, look)
		S.Nav:stop()
	end
	function P.moveTo(target: Vector3, speed: number?, run: boolean?)
		S.PuppetRun = run == true
		S.Root.Anchored = false
		serverOwn()
		S.Nav:moveDirect(target, speed or tune().WalkSpeed)
	end
	function P.stop()
		S.PuppetRun = false
		S.Nav:stop()
	end
	function P.face(target: Vector3)
		faceToward(target)
	end
	function P.gait(name: string?)
		S.PuppetGait = name
	end
	function P.hide()
		S.PuppetRun = false
		S.Nav:stop()
		S.Root.Anchored = true
		S.Model:PivotTo(OFFSTAGE)
	end
	function P.position(): Vector3?
		return S.Root and S.Root.Position or nil
	end
	function P.head(): BasePart?
		return S.Head
	end
	function P.model(): Model?
		return S.Model
	end
	function P.release()
		S.PuppetGait = nil
		S.PuppetRun = false
		if S.State == "Puppet" then
			Intruder.stop()
		end
	end
	return P
end

-- build him (offstage) ahead of time, so clients can show a copy of him (the opening shot)
function Intruder.prepare()
	ensureModel()
end

function Intruder.reset()
	S = fresh()
	workspace:SetAttribute("IntruderState", nil)
end

-- help is coming: he knows he's out of time. Shorter breaks between hunts, and he comes
-- straight for whoever made the call.
function Intruder.onHelpCalled(caller: Player?)
	if ctx.Monster and ctx.Monster.active() then
		return -- (a player is him: they heard the call through the noise pings)
	end
	if S.Mode == "Offstage" or S.Mode == "Stopped" or S.State == "Trapped" or S.State == "Gone" then
		return
	end
	S.Frenzy = true
	if S.Mode ~= "Hunt" or not S.InHouse then
		-- still hiding in the walls: not any more
		Intruder.setMode("Hunt", caller)
		return
	end
	ctx.Audio.caption("[A man screaming somewhere in the house]", pos(), 120)
	if figure() then
		-- the phone call / the knocking / the engine: he heard exactly where
		local r = caller and valid(caller) and rootOf(caller)
		if r and S.State ~= "Inspect" and S.State ~= "Retreat" and S.State ~= "Stunned" and S.State ~= "Trapped" then
			charge(r.Position, caller)
		end
		return
	end
	if S.State == "Withdraw" or S.State == "Lurk" or S.State == "Retreat" then
		startHunt()
	end
	if caller and valid(caller) then
		S.HuntTarget = caller
		S.UnhidAt[caller] = nil
	end
end

-- (v125) the police are out front: for `seconds` he goes for everyone still inside (finalRunTick)
function Intruder.finalRun(seconds: number, grace: number?)
	if ctx.Monster and ctx.Monster.active() then
		return
	end
	if S.Mode ~= "Hunt" or not S.InHouse or S.State == "Trapped" or S.State == "Gone" or S.State == "Stopped" then
		return
	end
	S.Frenzy = true
	S.FinalRun = now() + seconds
	S.FinalNext = now() + (grace or 0)
	if S.Head then
		ctx.Audio.playAt("Roar", S.Head.Position, { CaptionText = "[A scream of pure rage, somewhere in the house]", CaptionRange = 200 })
	end
end

function Intruder.isFinalRun(): boolean
	return S.FinalRun ~= nil and now() <= S.FinalRun
end

-- someone is trying the doors and windows: he hears it
function Intruder.onExitAttempt(position: Vector3, player: Player)
	if ctx.Monster and ctx.Monster.active() then
		return
	end
	if S.Mode ~= "Hunt" or not S.InHouse then
		return
	end
	-- (rattling the doors and windows is loud: Figure brain, he charges at it)
	if figure() then
		local st = S.State
		if st ~= "Inspect" and st ~= "Retreat" and st ~= "Stunned" and st ~= "Trapped" and st ~= "Chase" and st ~= "CheckSpot" then
			charge(position, player)
		end
		return
	end
	if S.State == "Withdraw" then
		startHunt()
	end
	if (S.State == "Prowl" or S.State == "Withdraw") and valid(player) and not player:GetAttribute("Hiding") then
		S.HuntTarget = player
		S.UnhidAt[player] = nil
		S.Ignore[player] = nil
		-- the noise gives the place away right now, not a few seconds late
		local tr = S.Trails[player]
		if tr then
			table.insert(tr, { T = now() - tune().SenseDelay, Pos = position })
		end
	end
end

-- someone's cutting a friend free in the boiler room: zip ties, whispering, a struggle. He hears it.
function Intruder.onRescueAttempt(position: Vector3, rescuer: Player)
	if ctx.Monster and ctx.Monster.active() then
		return
	end
	if S.Mode ~= "Hunt" or not S.InHouse or not S.Root then
		return
	end
	local st = S.State
	if st == "Chase" or st == "CheckSpot" or st == "Stunned" or st == "Trapped" or st == "Gone" or st == "Stopped" then
		return
	end
	if inCaptiveGrace() and ctx.Rooms.floorOf(position) == "Basement" then
		return -- (he's only just left them down there)
	end
	local reach = tune().RescueNoise
	if ctx.Rooms.floorOf(position) ~= ctx.Rooms.floorOf(pos()) then
		reach *= ctx.Config.Noise.FloorDropMultiplier
	end
	if (position - pos()).Magnitude > reach then
		return
	end
	if figure() then
		if st ~= "Inspect" and st ~= "Retreat" then
			charge(position, rescuer)
		end
		return
	end
	setState("Search", { Pos = position, Target = rescuer, Checked = {} })
	ctx.Audio.caption("[Heavy footsteps, coming this way]", position, 40)
end

-- v147 PEEK: someone leaning out of a hiding spot where he's looking. "PeekWatched" while his eyes
-- are on them (the client's warning: duck back in now), and after Config.Hiding.PeekSeenTime he's
-- seen them: he comes for that spot as if he'd watched them get in
watchPeekers = function(dt: number, head: CFrame)
	S.PeekSeen = S.PeekSeen or {}
	local H = ctx.Config.Hiding
	for _, p in ctx.Util.activePlayers() do
		local at = p:GetAttribute("Peeking") and ctx.Hiding.peekPoint(p)
		local spot = at and ctx.Hiding.spotOf(p)
		local seen = false
		if at and spot and not spared(p) then
			local holder = spot.Part.Parent
			local spotModel = (holder and holder:IsA("Model") and #holder:GetChildren() < 80) and holder or spot.Part
			seen = Perception.peekSeen(head, p, S.Model, at, spotModel)
		end
		if seen then
			S.PeekSeen[p] = (S.PeekSeen[p] or 0) + dt
			if not p:GetAttribute("PeekWatched") then
				p:SetAttribute("PeekWatched", true)
			end
			if S.PeekSeen[p] >= (H.PeekSeenTime or 0.6) then
				S.PeekSeen[p] = nil
				p:SetAttribute("PeekWatched", nil)
				Intruder.onPeekSeen(p, spot)
			end
		else
			S.PeekSeen[p] = nil
			if p:GetAttribute("PeekWatched") then
				p:SetAttribute("PeekWatched", nil)
			end
		end
	end
end

Intruder._watchPeekers = function(dt: number, head: CFrame) watchPeekers(dt, head) end -- (tests)

function Intruder.onPeekSeen(player: Player, spot)
	if ctx.Monster and ctx.Monster.active() then
		return
	end
	local st = S.State
	if st == "Retreat" or st == "Stunned" or st == "Trapped" or st == "Gone" or st == "Stopped" or st == "Inspect" or st == "CheckSpot" or st == "Puppet" then
		return
	end
	S.SawHide[spot] = true
	if ctx.Journey then
		ctx.Journey.event(player, "PeekSeen", spot.Name)
	end
	ctx.Director.think(player, ctx.Story.Hunt.PeekSeen)
	speak("Found")
	if figure() then
		checkSpot(spot, "Patrol", { Route = patrolRoute(), Index = 0 })
	else
		checkSpot(spot, "Search", { Pos = spot.Position, Target = player, Started = true, Checks = 1, Checked = { [spot] = true } })
	end
end

-- he saw you get in (or heard it right next to him): he's coming to that exact spot
function Intruder.onPlayerHid(player: Player, spot)
	if ctx.Monster and ctx.Monster.active() then
		return
	end
	if not S.InHouse or not S.Root then
		return
	end
	if figure() then
		if S.Mode ~= "Hunt" then
			return
		end
		local st = S.State
		local busy = st == "Retreat" or st == "Stunned" or st == "Trapped" or st == "Gone" or st == "Stopped" or st == "Inspect" or st == "CheckSpot"
		if busy then
			return
		end
		-- he saw you get in: it's over. Close by (he heard the door): he comes and listens
		if table.find(S.Visible, player) then
			S.SawHide[spot] = true
			checkSpot(spot, "Patrol", { Route = patrolRoute(), Index = 0 })
		else
			local off = spot.Position - pos()
			if V(off.X, 0, off.Z).Magnitude < 14 and math.abs(off.Y) < 6 then
				S.HeardHide[spot] = now()
				inspect(spot)
			end
		end
		return
	end
	local heard = (spot.Position - pos()).Magnitude < 9
	if table.find(S.Visible, player) or heard then
		S.SawHide[spot] = true
		if S.Mode == "Hunt" and (S.State == "Prowl" or S.State == "Chase" or S.State == "Search" or S.State == "Withdraw" or S.State == "Ambush") then
			checkSpot(spot, "Search", { Pos = spot.Position, Target = player, Started = true, Checks = 1, Checked = { [spot] = true } })
		end
	end
end

function Intruder.isVisibleTo(player: Player): boolean
	if not S.InHouse or not S.Head then
		return false
	end
	return Perception.playerSees(player, S.Head.Position, S.Model)
end

-- the taser pass: aimed where the player is looking (a little aim assist), up to Range. A hit
-- stuns him for Taser.Stun, then he moves at SlowFactor for Taser.Slow. Everyone sees the bolt.
local lastShot: { [Player]: number } = {}
-- is there anything to use a weapon on? (him, hunting in the house, or a player who's become him)
local function huntable(): boolean
	return (S.Mode == "Hunt" and S.InHouse == true) or (ctx.Monster ~= nil and ctx.Monster.active())
end

-- blue sparks crawling over him and a flickering light, for as long as he's down
local function zapFx(seconds: number)
	local root = S.Root
	if not root then
		return
	end
	local old = root:FindFirstChild("ZapFx")
	if old then
		old:Destroy()
	end
	local holder = Instance.new("Attachment")
	holder.Name = "ZapFx"
	holder.Position = V(0, 1.5, 0)
	holder.Parent = root
	local sparks = Instance.new("Sparkles")
	sparks.SparkleColor = Color3.fromRGB(140, 200, 255)
	sparks.Parent = root
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(140, 200, 255)
	light.Range = 14
	light.Brightness = 3
	light.Parent = holder
	for k = 1, math.floor(seconds / 0.1) do
		task.delay(k * 0.1, function()
			if holder.Parent then
				light.Brightness = 1 + math.random() * 4
			end
		end)
	end
	task.delay(seconds, function()
		sparks:Destroy()
		holder:Destroy()
	end)
end

function Intruder.onTaser(player: Player, aim: Vector3)
	local T = ctx.Config.Taser
	if now() - (lastShot[player] or -1e9) < T.Cooldown then
		return
	end
	local r = rootOf(player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not r or not head or not ctx.Inventory.has(player, "Taser") then
		return
	end
	-- (nothing to shoot yet: no shot wasted, and they know why)
	if not huntable() then
		ctx.Audio.caption("Save your shots for him.", nil, nil, { player })
		return
	end
	ctx.Inventory.take(player, "Taser")
	lastShot[player] = now()
	local from = head.Position + V(0, -0.6, 0) + aim * 1.5
	local left = ctx.Inventory.count(player, "Taser")
	ctx.Audio.playAt("TaserZap", from, { Caption = false })
	ctx.Noise.emit(r.Position, 24, "Taser", player)
	local hit = false
	local to = from + aim * T.Range
	if S.InHouse and S.Head and S.State ~= "Trapped" and S.State ~= "Gone" then
		local toHim = S.Head.Position + V(0, -1.2, 0) - from
		local d = toHim.Magnitude
		if d <= T.Range and aim:Dot(toHim.Unit) >= math.cos(math.rad(T.AimCone))
			and Perception.clear(from, S.Head.Position, { char :: Instance }, S.Model) then
			hit = true
			to = from + toHim
		elseif (S.Head.Position - head.Position).Magnitude <= (T.AutoRange or 0) then
			-- close and in plain sight (from your eyes to his, or to his chest): it hits, wherever
			-- you were pointing
			local chest = S.Root and S.Root.Position + V(0, 1.5, 0) or S.Head.Position
			if Perception.clear(head.Position, S.Head.Position, { char :: Instance }, S.Model)
				or Perception.clear(head.Position, chest, { char :: Instance }, S.Model) then
				hit = true
				local dir = (chest - head.Position).Unit
				from = head.Position + V(0, -0.6, 0) + dir * 1.5
				to = chest
			end
		end
	end
	if not hit then
		-- (a miss still flies to whatever's in the way)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char :: Instance }
		local res = workspace:Raycast(from, aim * T.Range, params)
		if res then
			to = res.Position
		end
	end
	ctx.Remotes.Zap:FireAllClients(from, to, hit)
	if not hit then
		ctx.Audio.caption("Missed! " .. (left > 0 and (left .. " left. Get him in front of you.") or "That was the last one."), nil, nil, { player })
		return
	end
	ctx.Audio.caption(left > 0 and ("Taser: " .. left .. " left") or "Taser: empty.", nil, nil, { player })
	zapFx(ctx.Config.Taser.Stun)
	if ctx.Monster and ctx.Monster.active() then
		ctx.Monster.stun(ctx.Config.Monster.TaserStun)
	elseif S.State ~= "Stunned" then
		S.Nav:stop()
		S.Humanoid.WalkSpeed = 0
		setState("Stunned", { From = r.Position, Taser = true })
	else
		S.StateStart = now() -- (another hit while he's down: the stun starts over)
	end
	ctx.Audio.playAt("Roar", S.Head.Position, { Caption = false })
	ctx.Remotes.Shake:FireClient(player, 0.3, 0.3)
	ctx.Director.logTruthRaw((player:GetAttribute("RoleName") or player.Name) .. " tasered Curtis.")
	ctx.Remotes.Notify:FireClient(player, "Direct hit. He's down. RUN.", "objective")
	if ctx.Journey then
		ctx.Journey.event(player, "Tase", "Hit")
	end
end

--[[
	The rocket launcher: the rocket flies where you aim (a little help toward him), and goes off
	where it hits. He's knocked flat if the blast reaches him, then he limps away; a miss is the
	loudest thing in the house, and he comes to see. The blast never hurts anyone else.
]]
local lastRocket: { [Player]: number } = {}
function Intruder.onRocket(player: Player, aim: Vector3)
	local Rk = ctx.Config.Rocket
	if now() - (lastRocket[player] or -1e9) < Rk.Cooldown then
		return
	end
	local r = rootOf(player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not r or not head or not ctx.Inventory.has(player, "Rocket") then
		return
	end
	if not huntable() then
		ctx.Audio.caption("Save it for him.", nil, nil, { player })
		return
	end
	ctx.Inventory.take(player, "Rocket")
	lastRocket[player] = now()
	local from = head.Position + V(0, -0.3, 0) + aim * 2.5
	local left = ctx.Inventory.count(player, "Rocket")
	ctx.Audio.playAt("RocketLaunch", from, { Caption = false })
	-- where it ends up: him, if he's (about) where you aimed and nothing's in the way; else the first wall
	local to = from + aim * Rk.Range
	-- (only while he's hunting, or someone's become him: not a glimpse before the hunt)
	local hunting = S.Mode == "Hunt" or (ctx.Monster ~= nil and ctx.Monster.active())
	local targetable = hunting and S.InHouse and S.Head and S.State ~= "Trapped" and S.State ~= "Gone"
	local aimedAtHim = false
	if targetable then
		local chest = S.Head.Position + V(0, -1.6, 0)
		local toHim = chest - from
		if toHim.Magnitude <= Rk.Range and aim:Dot(toHim.Unit) >= math.cos(math.rad(Rk.AimCone))
			and Perception.clear(from, chest, { char :: Instance }, S.Model) then
			aimedAtHim = true
			to = chest
		end
	end
	if not aimedAtHim then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char :: Instance }
		local res = workspace:Raycast(from, aim * Rk.Range, params)
		if res then
			to = res.Position + res.Normal * 0.5
		end
	end
	local flight = (to - from).Magnitude / Rk.Speed
	ctx.Remotes.Rocket:FireAllClients(from, to, flight)
	ctx.Audio.caption(left > 0 and ("Rocket launcher: " .. left .. " left") or "Rocket launcher: empty.", nil, nil, { player })
	if ctx.Journey then
		ctx.Journey.event(player, "Rocket")
	end
	task.delay(flight, function()
		Intruder._explode(to, player)
	end)
end

-- the blast (also used by the tests)
function Intruder._explode(at: Vector3, player: Player?)
	local Rk = ctx.Config.Rocket
	local boom = Instance.new("Explosion")
	boom.Position = at
	boom.BlastRadius = Rk.Blast
	boom.BlastPressure = 0 -- (nobody and nothing is thrown about or broken)
	boom.DestroyJointRadiusPercent = 0
	boom.ExplosionType = Enum.ExplosionType.NoCraters
	boom.Parent = workspace
	ctx.Audio.playAt("RocketBoom", at)
	for _, p in ctx.Util.activePlayers() do
		local pr = rootOf(p)
		if pr and (pr.Position - at).Magnitude < 60 then
			ctx.Remotes.Shake:FireClient(p, 0.9, 0.6)
		end
	end
	local name = player and (player:GetAttribute("RoleName") or player.DisplayName) or "Someone"
	local hunting = S.Mode == "Hunt" or (ctx.Monster ~= nil and ctx.Monster.active())
	local hit = hunting and S.InHouse and S.Head and S.State ~= "Trapped" and S.State ~= "Gone"
		and (S.Head.Position + V(0, -1.6, 0) - at).Magnitude <= Rk.Blast
	if not hit then
		-- the loudest thing in the house: he comes to see
		ctx.Noise.emit(at, Rk.Noise, "Explosion", player)
		return false
	end
	if ctx.Monster and ctx.Monster.active() then
		ctx.Monster.stun(Rk.MonsterStun)
	else
		S.Nav:stop()
		S.Humanoid.WalkSpeed = 0
		local from = player and rootOf(player)
		setState("Stunned", { From = from and from.Position or at, Rocket = true })
	end
	ctx.Audio.playAt("Roar", S.Head.Position, { Caption = false })
	ctx.Director.logTruthRaw(name .. " hit Curtis with a rocket.")
	if player then
		ctx.Remotes.Notify:FireClient(player, "BOOM. Direct hit. He's down. RUN.", "objective")
		ctx.Remotes.Rocket:FireAllClients(nil, at, 0, true, player.DisplayName)
		if ctx.Journey then
			ctx.Journey.event(player, "Rocket", "Hit")
		end
	end
	return true
end

--[[
	v161 the rolled weapons (WeaponService decides who may use what, and when). weaponTarget says whether a swing or a shot
	reaches him and where it lands; weaponHit does it: a shove (stopped by walls, never off a floor), the stun, a slow.
	Right after a weapon stun wears off he's immune to weapon stuns for Weapons.StunImmune: a hit then only staggers him.
]]
local function weaponable(): boolean
	return huntable() and S.InHouse == true and S.Head ~= nil and S.Root ~= nil
		and S.State ~= "Trapped" and S.State ~= "Gone" and S.State ~= "Stopped" and S.State ~= "Closet"
end

Intruder.weaponable = weaponable

function Intruder.weaponTarget(player: Player, aim: Vector3?, spec: any): (boolean, Vector3?)
	if not weaponable() then
		return false, nil
	end
	local r = rootOf(player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not r or not head or not char then
		return false, nil
	end
	local chest = S.Root.Position + V(0, 1.5, 0)
	local seen = Perception.clear(head.Position, chest, { char :: Instance }, S.Model)
		or Perception.clear(head.Position, S.Head.Position, { char :: Instance }, S.Model)
	if not seen then
		return false, nil
	end
	local look = aim or r.CFrame.LookVector
	if spec.Kind == "Melee" or spec.Kind == "Slap" then
		-- (up close: his body's ~1.5 studs round, so measure to its edge; within 4 studs any facing hits)
		local flat = V(S.Root.Position.X - r.Position.X, 0, S.Root.Position.Z - r.Position.Z)
		local dist = flat.Magnitude - 1.5
		if math.abs(S.Root.Position.Y - r.Position.Y) > 7 or dist > spec.Range then
			return false, nil
		end
		local lookFlat = V(look.X, 0, look.Z)
		if dist <= 4 or lookFlat.Magnitude < 0.01
			or lookFlat.Unit:Dot(flat.Unit) >= math.cos(math.rad((spec.Cone or 60) / 2)) then
			return true, chest
		end
		return false, nil
	end
	-- shots and beams: aimed (a cone) up to Range, or anywhere in plain sight within AutoRange
	local from = head.Position
	local toHim = chest - from
	if toHim.Magnitude <= spec.Range and look.Magnitude > 0.01
		and look.Unit:Dot(toHim.Unit) >= math.cos(math.rad(spec.Cone or 12)) then
		return true, chest
	end
	if toHim.Magnitude <= (spec.AutoRange or 0) then
		return true, chest
	end
	return false, nil
end

-- shove him d studs along dir (flat), stopped short of walls, never off the floor
local function shove(dir: Vector3, d: number)
	if not S.Model or not S.Root or d <= 0.2 then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { S.Model :: Instance }
	for _, p in ctx.Util.activePlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local start = S.Root.Position + V(0, 1, 0)
	local hit = workspace:Raycast(start, dir * (d + 2), params)
	local go = hit and math.max(0, hit.Distance - 2) or d
	-- (the floor where he'd land: within a step of the floor he stands on now)
	local under = workspace:Raycast(start, V(0, -14, 0), params)
	if not under then
		return
	end
	while go > 0.5 do
		local floor = workspace:Raycast(start + dir * go, V(0, -14, 0), params)
		if floor and math.abs(floor.Position.Y - under.Position.Y) < 2.5 then
			break
		end
		go -= 1.5
	end
	if go > 0.5 then
		S.Model:PivotTo(S.Root.CFrame + dir * go) -- (the root is his PrimaryPart: his pivot)
	end
end

function Intruder.weaponHit(player: Player, spec: any): string
	if not weaponable() then
		return "none"
	end
	local r = rootOf(player)
	local from = r and r.Position or S.Root.Position
	local dir = V(S.Root.Position.X - from.X, 0, S.Root.Position.Z - from.Z)
	dir = dir.Magnitude > 0.01 and dir.Unit or V(0, 0, 1)
	if ctx.Monster and ctx.Monster.active() then
		ctx.Monster.stun(math.min(spec.Stun or 2, ctx.Config.Monster.TaserStun or 6))
		return "stun"
	end
	local immune = S.State ~= "Stunned" and now() < (S.WeaponImmuneUntil or 0)
	S.Nav:stop()
	shove(dir, immune and math.min(3, spec.Knock or 0) or (spec.Knock or 0))
	ctx.Audio.playAt("Roar", S.Head.Position, { Caption = false })
	if spec.Kind == "Beam" then
		zapFx(spec.Stun or 3)
	end
	if immune then
		return "stagger"
	end
	if S.State ~= "Stunned" then
		S.Humanoid.WalkSpeed = 0
		setState("Stunned", { From = from, Weapon = spec })
	elseif S.Data and S.Data.Weapon then
		-- (another weapon hit while he's down from one: the longer stun wins, it doesn't stack)
		local left = (S.Data.Weapon.Stun or 0) - (now() - S.StateStart)
		if (spec.Stun or 0) > left then
			S.Data = { From = from, Weapon = spec }
			S.StateStart = now()
		end
	end
	return "stun"
end

function Intruder.onPepperSpray(player: Player, aim: Vector3?)
	if not ctx.Inventory.take(player, "PepperSpray") then
		return
	end
	local r = rootOf(player)
	if not r then
		return
	end
	ctx.Audio.playAt("Spray", r.Position + r.CFrame.LookVector * 2)
	ctx.Noise.emit(r.Position, 20, "Spray", player)
	-- (a cloud of it, for everyone to see)
	local sd = aim and V(aim.X, 0, aim.Z) or r.CFrame.LookVector
	ctx.Remotes.SprayFx:FireAllClients(r.Position + V(0, 1.2, 0), sd.Magnitude > 0.1 and sd.Unit or r.CFrame.LookVector)
	local left = ctx.Inventory.count(player, "PepperSpray")
	ctx.Audio.caption(left > 0 and ("Pepper spray: " .. left .. " left") or "The can sputters. Empty.", nil, nil, { player })
	if not S.InHouse or not S.Head then
		return
	end
	local P = ctx.Config.PepperSpray
	local to = S.Head.Position - r.Position
	if to.Magnitude > P.Range then
		return
	end
	local flat = V(to.X, 0, to.Z)
	local dir = aim and V(aim.X, 0, aim.Z) or r.CFrame.LookVector
	if dir.Magnitude < 0.1 then
		dir = r.CFrame.LookVector
	end
	if flat.Magnitude > 0.1 and dir.Unit:Dot(flat.Unit) < math.cos(math.rad(P.ConeDegrees)) then
		return
	end
	if not Perception.clear(r.Position + V(0, 1.5, 0), S.Head.Position, { player.Character :: Instance }, S.Model) then
		return
	end
	if S.State == "Stunned" or S.State == "Trapped" or S.State == "Gone" then
		return
	end
	if ctx.Monster and ctx.Monster.active() then
		ctx.Monster.stun(ctx.Config.Monster.TaserStun)
		ctx.Audio.playAt("Cough", S.Head.Position)
		ctx.Remotes.Notify:FireClient(player, "Direct hit. RUN.", "objective")
		return
	end
	S.Nav:stop()
	S.Humanoid.WalkSpeed = 0
	setState("Stunned", { From = r.Position })
	ctx.Audio.playAt("Cough", S.Head.Position)
	ctx.Noise.emit(S.Head.Position, ctx.Config.Noise.Cough, "Intruder")
	ctx.Director.logTruthRaw((player:GetAttribute("RoleName") or player.Name) .. " pepper-sprayed Curtis.")
	ctx.Remotes.Notify:FireClient(player, "Direct hit. RUN.", "objective")
end

-- survey the house for his routes (NavGrid), a little each frame, once the house is built
local function surveyHouse()
	task.spawn(function()
		task.wait(2)
		if NavGrid.ready() then
			return
		end
		local skip = {}
		for _, d in workspace:GetDescendants() do
			if d:IsA("Humanoid") and d.Parent then
				table.insert(skip, d.Parent)
			end
		end
		local t0 = os.clock()
		local ok, err = pcall(NavGrid.build, skip, 0.004)
		if not ok then
			warn("[Intruder] house survey failed, using PathfindingService: " .. tostring(err))
		elseif ctx.Config.Debug then
			print(("[Intruder] house surveyed in %.1fs"):format(os.clock() - t0), NavGrid.stats())
		end
	end)
end

function Intruder.start()
	surveyHouse()
	ctx.Noise.listen(function(ev)
		if not S.InHouse or not S.Root or S.Mode ~= "Hunt" then
			return
		end
		if ev.Kind == "Intruder" then
			return
		end
		-- (right next to him: only a player's own noises count; the rest is him)
		if (ev.Position - pos()).Magnitude < 8 and not (figure() and ev.Source) then
			return
		end
		if not ctx.Noise.heardAt(ev, pos()) then
			return
		end
		table.insert(S.Noises, ev)
		if #S.Noises > 20 then
			table.remove(S.Noises, 1)
		end
		-- something loud while he's lying low: the break is over
		if S.State == "Withdraw" and (ev.Radius or 0) >= 30 and S.Data.Until - now() > 4 then
			startHunt()
		end
		-- whoever made it is felt right away
		local who = ev.Source
		if who and valid(who) and S.Trails[who] and (S.State == "Prowl" or S.State == "Withdraw") then
			S.UnhidAt[who] = nil
			table.insert(S.Trails[who], { T = now() - tune().SenseDelay, Pos = ev.Position })
		end
		-- and what he does about it
		onNoise(ev)
	end)

	local acc = 0
	local ownCheck = 0
	RunService.Heartbeat:Connect(function(dt)
		-- (his feet every frame: he turns corners the moment he reaches them)
		if S.Nav and S.InHouse and not S.AdminFrozen and now() >= (S.HoldUntil or 0) and S.State ~= "Offstage" then
			local ok, err = pcall(S.Nav.update, S.Nav)
			if not ok then
				warn("[Intruder] nav: " .. tostring(err))
			end
		elseif S.Nav then
			S.Nav:idle() -- (held still: the wedge clock waits too)
		end
		-- (v122) his body stays the server's: unanchoring a part hands it back to automatic ownership,
		-- and a nearby player's device then ran his physics (stutters, stalls); counted as Owner in
		-- the night log
		ownCheck += dt
		if ownCheck > 1 and S.Root and S.Root.Parent and not S.Root.Anchored then
			ownCheck = 0
			local okO, owner = pcall(function()
				return S.Root:GetNetworkOwner()
			end)
			if okO and owner ~= nil then
				serverOwn()
				if S.Nav then
					S.Nav.Stats.Owner = (S.Nav.Stats.Owner or 0) + 1
				end
			end
		end
		acc += dt
		if acc < tune().ThinkRate then
			return
		end
		local step = acc
		acc = 0
		if S.AdminFrozen or now() < (S.HoldUntil or 0) then
			return -- (frozen by the owner's admin panel, or held still for a cutscene)
		end
		local ok, err = pcall(think, step)
		if not ok then
			warn("[Intruder] " .. tostring(err))
		end
	end)
end

return Intruder
