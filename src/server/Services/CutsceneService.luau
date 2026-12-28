--[[
	CutsceneService — short cinematic moments in the middle of the night (like the endings'):
	letterbox bars, slow camera moves, a line of subtitle. The client (Cutscene) flies the camera.

	Cutscene.play({
		Name = "LightsOut",
		Shots = { { From = CFrame, To = CFrame, Time = 3, Track = "Intruder"? }, ... },
		Subtitle = "..."?,
		Players = { Player }?,  -- default: everyone in the night who isn't out of it
		Freeze = true?,         -- hold the players still while it plays (default true)
		HoldIntruder = true?,   -- and him (default true)
		Gait = "Stare"?,        -- how he stands meanwhile
	})
	A shot can also take Fov / FovTo (the lens), Shake (handheld, 0..1+), Sound (a sound name,
	played as the shot starts) and Scream (true or a delay: his maw tears open).

	While a shared cutscene plays nobody can be caught: he's held where he stands.
]]

local Cutscene = {}
local ctx
local busyUntil = 0

function Cutscene.init(c)
	ctx = c
	ctx.Cutscene = Cutscene
end

function Cutscene.reset()
	busyUntil = 0
end

function Cutscene.isPlaying(): boolean
	return os.clock() < busyUntil
end

local function duration(shots): number
	local d = 0
	for _, s in shots do
		d += s.Time or 3
	end
	return d
end

function Cutscene.play(spec): number
	if ctx.Ending.isOver() then
		return 0
	end
	local shots = spec.Shots or {}
	if #shots == 0 then
		return 0
	end
	-- the client fades in (0.7) and the bars close (0.6) around the shots
	local total = duration(shots) + 1.5
	local players = spec.Players
	if not players then
		players = {}
		for _, p in ctx.Util.sessionPlayers() do
			if not p:GetAttribute("Escaped") and not p:GetAttribute("Dead") then
				table.insert(players, p)
			end
		end
	end
	if #players == 0 then
		return 0
	end
	local shared = spec.Players == nil
	if shared then
		busyUntil = math.max(busyUntil, os.clock() + total)
	end
	if spec.HoldIntruder ~= false and shared and ctx.Intruder and ctx.Intruder.hold then
		ctx.Intruder.hold(total, spec.Gait)
	end
	local frozen = {}
	if spec.Freeze ~= false then
		for _, p in players do
			-- (tied up or hiding: they're held already)
			if not p:GetAttribute("Captured") and not p:GetAttribute("Hiding") then
				ctx.PlayerState.setFrozen(p, true)
				table.insert(frozen, p)
			end
		end
	end
	for _, p in players do
		ctx.Remotes.Cutscene:FireClient(p, { Name = spec.Name, Shots = shots, Subtitle = spec.Subtitle, Count = spec.Count })
	end
	task.delay(total, function()
		for _, p in frozen do
			if p.Parent and not p:GetAttribute("Captured") and not p:GetAttribute("Hiding") and not p:GetAttribute("Escaped") then
				ctx.PlayerState.setFrozen(p, false)
			end
		end
	end)
	return total
end

---------------------------------------------------------------------------
-- The night's cutscenes (camera moves built from the map)
---------------------------------------------------------------------------
local V = Vector3.new
local function look(from: Vector3, at: Vector3): CFrame
	return CFrame.lookAt(from, at)
end

-- Act III: the lights go out. From across the street, the whole house goes dark at once.
-- `cut` is called at the moment the power should die (Director does the actual work).
function Cutscene.lightsOut(cut: () -> ())
	local house = V(2, 14, -30)
	-- (v183) New Year's Eve: longer, for the countdown over it; the lights go on its last second
	if ctx.Winter and ctx.Winter.newYear and ctx.Winter.newYear() then
		local s = Cutscene.play({
			Name = "LightsOut",
			Count = 6.2,
			Shots = {
				{ From = look(V(-36, 8, -99), house + V(0, 5, 0)), To = look(V(-24, 8.5, -87), house + V(0, 7, 0)), Time = 8.4 },
			},
		})
		task.delay(s > 0 and 6.2 or 0, cut)
		return
	end
	local t = Cutscene.play({
		Name = "LightsOut",
		Shots = {
			{ From = look(V(-34, 8, -96), house), To = look(V(-24, 8.5, -88), house), Time = 4.2 },
		},
	})
	-- (fade in 0.7 s, then ~1.6 s on the lit house before it goes)
	task.delay(t > 0 and 2.3 or 0, cut)
end

-- The first hunt: in the garage, under the hatch, he's standing there. (v112) Three shots: the
-- garage from the door, him a shape under the hatch; low at his feet, the camera tilting up the
-- length of him; his face, the head turning to you (it follows the camera), and the maw tearing
-- open down his chest.
function Cutscene.heComesDown(at: Vector3)
	-- (`at` is the entry marker, 3 studs over the floor; standing hunched his face is ~8.3 up)
	local fl = at - V(0, 3, 0)
	local face = fl + V(0, 8.3, 0)
	Cutscene.play({
		Name = "HeComesDown",
		Gait = "Stare",
		Shots = {
			{ From = look(fl + V(-6, 6.5, -17), fl + V(0, 6, 0)), To = look(fl + V(-4.5, 6.1, -13), fl + V(0, 6.6, 0)), Time = 2.6, Fov = 50, FovTo = 44 },
			{ From = look(fl + V(1.8, 0.9, -5.2), fl + V(0, 2.2, 0)), To = look(fl + V(1.3, 1.1, -4.6), face), Time = 2.4, Fov = 62, Shake = 0.8 },
			{ From = look(fl + V(0.9, 7.6, -5.4), face), To = look(fl + V(0.5, 7.9, -3.8), face), Time = 2.3, Fov = 46, FovTo = 40, Scream = 1.2, Shake = 0.6 },
		},
		Subtitle = "",
	})
end

-- (a camera spot near `face`, `dist` studs out, that isn't inside a wall: tries the given directions,
-- then the compass round; nil if nothing's clear)
local function clearSpot(face: Vector3, dirs: { Vector3 }, dist: number, ignore: { Instance }): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local tries = table.clone(dirs)
	for k = 0, 7 do
		local a = k * math.pi / 4
		table.insert(tries, V(math.cos(a), 0, math.sin(a)))
	end
	for _, d in tries do
		local flat = V(d.X, 0, d.Z)
		if flat.Magnitude > 0.01 then
			local dir = flat.Unit * dist + V(0, -0.4, 0)
			if not workspace:Raycast(face, dir * 1.15, params) then
				return face + dir
			end
		end
	end
	return nil
end
Cutscene._clearSpot = clearSpot -- (tests)

-- (v126) the first time in a night that he knows where one of you is and starts his run: his face,
-- close, turning to you, the scream. Everyone sees it. Returns how long it holds everything (0: skipped).
function Cutscene.heKnows(face: Vector3, toward: Vector3, model: Instance?): number
	local dir = toward - face
	local cam = clearSpot(face, { dir, -dir }, 5, { model :: Instance })
	if not cam then
		return 0
	end
	local closer = face + (cam - face) * 0.72
	return Cutscene.play({
		Name = "HeKnows",
		Gait = "Stare",
		Shots = {
			{ From = look(cam, face), To = look(closer, face), Time = 2.4, Fov = 52, FovTo = 42, Scream = 0.6, Shake = 0.7 },
		},
		Subtitle = "He knows where you are.",
	})
end

-- (v126) the police are here: from the front walk, red and blue on the house and the front door
-- swinging open; then him, inside, screaming. Then the last run (EscapeService.finalRun).
function Cutscene.policeHere(door: Vector3, face: Vector3?, model: Instance?): number
	local shots = {
		{ From = look(door + V(-9, 5.5, -26), door + V(0, 3.5, 0)), To = look(door + V(-6, 5, -18), door + V(0, 3.5, 0)), Time = 2.8, Fov = 55, FovTo = 48, Sound = "DoorSlam" },
	}
	if face then
		local cam = clearSpot(face, {}, 5.5, { model :: Instance })
		if cam then
			table.insert(shots, { From = look(cam, face), To = look(face + (cam - face) * 0.7, face), Time = 1.8, Fov = 48, FovTo = 40, Scream = 0.2, Shake = 1 })
		end
	end
	return Cutscene.play({
		Name = "PoliceHere",
		Gait = "Stare",
		Shots = shots,
		Subtitle = "The police are here. GET OUT.",
	})
end

-- Tied up for the first time: you, zip-tied to the pipes in the boiler room. Just for you.
function Cutscene.tiedUp(player: Player, slot, line: string?)
	if not slot then
		return
	end
	local pos, faceTo = slot.Pos, slot.Face
	local out = (faceTo - pos)
	out = V(out.X, 0, out.Z).Unit
	local head = pos + V(0, 1.2, 0)
	Cutscene.play({
		Name = "TiedUp",
		Players = { player },
		Freeze = false,
		HoldIntruder = false,
		Shots = {
			{ From = look(head + out * 9 + V(2.5, 3.5, 0), head), To = look(head + out * 6.5 + V(1.5, 2.2, 0), head), Time = 3.4 },
		},
		Subtitle = line or "Zip-tied to the pipes. Struggle free, or wait for your friends.",
	})
end

return Cutscene
