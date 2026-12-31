--[[
	Piano (v179): some time into the hunt, while nobody's in the living room, somebody starts to play the piano. Slow, a little flat, on
	and on. Go and look and he's sitting at it with his back to you, in his candlelight, his hands on the keys. Then the music stops,
	and his head comes round, slowly, to look at you; your light fails for a breath, and the stool is empty. (Not the real one, who is
	somewhere else entirely. v188: no lunge, no hit: the owner, "the jumpscares that happen across the run are really bad".)

	Once a night, after the blackout only (acts I-II stay quiet). Nobody has to go in: left alone it breaks off after
	Config.Director.Piano.For seconds. It never plays with the real one near it: there's only one of him.
]]

local Piano = {}
local ctx

local V = Vector3.new
-- the stool in front of the piano (World/Refit), his back to the room
Piano.Stool = V(-15.6, 1, -2.25)
Piano.Seat = CFrame.new(Piano.Stool + V(0, 2.6, 0)) * CFrame.Angles(0, math.pi, 0)
local KEYS = V(-15.6, 3.7, -0.2)

-- the dark acts: from the blackout to the end
local DARK = { SomeoneElse = true, Guest = true }

local token = 0
local playing = false

function Piano.init(c)
	ctx = c
end

function Piano.isPlaying(): boolean
	return playing
end

local function him(): Vector3?
	return ctx.Intruder and ctx.Intruder.position and ctx.Intruder.position() or nil
end

-- who's there to see him: in the room with him, or right by the arch from the kitchen
function Piano.watching(p: Player): boolean
	local r = ctx.Util.getRoot(p)
	if not r or p:GetAttribute("Hiding") or p:GetAttribute("Captured") then
		return false
	end
	local d = r.Position - KEYS
	if math.abs(d.Y) > 7 then
		return false
	end
	local room = ctx.Rooms.find(r.Position)
	local flat = V(d.X, 0, d.Z).Magnitude
	return (room ~= nil and room.Name == "Living" and flat < 21) or flat < 11
end

-- can it start: nobody in the room, somebody in the house to hear it, him well away
function Piano.ready(): boolean
	local ip = him()
	if not ip or (ip - KEYS).Magnitude < 34 then
		return false
	end
	local heard = false
	for _, p in ctx.Util.activePlayers() do
		local r = ctx.Util.getRoot(p)
		local room = r and ctx.Rooms.find(r.Position)
		if room and room.Name == "Living" then
			return false
		end
		if r and not p:GetAttribute("Captured") and (r.Position - KEYS).Magnitude < 75 and Piano.watching(p) == false then
			heard = true
		end
	end
	return heard
end

local function tell(kind: string, cf: CFrame?, only: { Player }?)
	for _, p in only or ctx.Util.activePlayers() do
		ctx.Remotes.Piano:FireClient(p, kind, cf)
	end
end

-- plays until someone comes to look, he comes himself, or nobody does
function Piano.play(mine: number, scared: () -> ())
	local cfg = ctx.Config.Director.Piano
	playing = true
	local music = ctx.Audio.playAt("PianoGhost", KEYS, { Duration = cfg.For + 1 })
	tell("Play", Piano.Seat)
	local t0 = os.clock()
	local seen: { Player } = {}
	while token == mine and DARK[workspace:GetAttribute("Act")] and os.clock() - t0 < cfg.For do
		local ip = him()
		if ip and (ip - KEYS).Magnitude < 24 then
			break
		end
		for _, p in ctx.Util.activePlayers() do
			if Piano.watching(p) then
				table.insert(seen, p)
			end
		end
		if #seen > 0 then
			break
		end
		task.wait(0.15)
	end
	if #seen > 0 then
		-- (a moment to understand what you're looking at)
		task.wait(cfg.Look)
	end
	if music then
		music:Stop()
	end
	playing = false
	if token ~= mine then
		tell("Gone")
		return
	end
	-- (it breaks off in the middle of a bar)
	if #seen == 0 then
		tell("Gone")
		return
	end
	local others = {}
	for _, p in ctx.Util.activePlayers() do
		if Piano.watching(p) then
			ctx.Remotes.Piano:FireClient(p, "Turn", Piano.Seat)
			ctx.PlayerState.addNerve(p, -12)
			if ctx.Journey then
				ctx.Journey.event(p, "Piano", "Saw")
			end
		else
			table.insert(others, p)
		end
	end
	tell("Gone", nil, others)
	scared()
end

-- an act begins (Director). `calm`: is it quiet enough for a scare; `scared`: one has just happened
function Piano.onAct(act: string, calm: () -> boolean, scared: () -> ())
	if act == "Guest" and token > 0 then
		return -- (the same dark: it's already waiting, or it has played)
	end
	token += 1
	local mine = token
	local cfg = ctx.Config.Director.Piano
	if act ~= "SomeoneElse" or not cfg then
		return
	end
	task.spawn(function()
		task.wait(cfg.From * math.max(ctx.Config.TimeScale, 0.25))
		while token == mine and DARK[workspace:GetAttribute("Act")] do
			if workspace:GetAttribute("Power") == false and calm() and Piano.ready() then
				Piano.play(mine, scared)
				return
			end
			task.wait(1)
		end
	end)
end

return Piano
