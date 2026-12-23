--[[
	HouseVoice (v179, the owner: "Make it scarier with more sound effects"): the house's own sounds, each with a place of its own, and
	what they tell you about him. After the blackout, only on your device, never music:

	• every quiet place has a sound: water dripping in the cellar and in the bathrooms, wind in the attic and under the front door
	• the old valve radios (kitchen, cellar, attic) hiss to life as he comes near them, louder the closer he is, their dials lit: hear
	  one start up in the next room and you know where he's walking
	• he's on the floor above you: the boards creak over your head where he steps, and dust comes down
	• the grandfather clock stops while he's in the room with it. It starts again when he's gone
	• the hush: he has seen you and he's bowing, and all of it stops (Dread.quiet, for as long as the bow)
	In the evening, before any of it: now and then the house settles, far off and quiet.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local HouseVoice = {}
local ctx
local player = Players.LocalPlayer

local V = Vector3.new

-- what sounds where, and how loud (library volume x)
HouseVoice.Tones = {
	{ "CellarDrips", V(-2, -12, 21), 1 },
	{ "CellarDrips", V(-33, -12, 24), 0.7 },
	{ "TapDrip", V(17.5, 18.6, -4.6), 1 },
	{ "TapDrip", V(-35, 18, 9.3), 1 },
	{ "TapDrip", V(19.3, 4.6, 2.3), 1 },
	{ "AtticWind", V(-10, 35, 0), 1 },
	{ "HallWind", V(2, 2, -29), 1 },
}
HouseVoice.RadioReach = 44 -- studs: how near him a radio starts to hear him
HouseVoice.ClockStops = 24

-- how loud a radio is: him `d` studs away across the floor, `dy` up or down (0..1)
function HouseVoice.radio(d: number, dy: number): number
	local k = math.clamp(1 - d / HouseVoice.RadioReach, 0, 1)
	if math.abs(dy) > 9 then
		k *= 0.35
	end
	return k
end

-- is he walking over your head? (dy: how far above your eyes he is)
function HouseVoice.overhead(flat: number, dy: number, speed: number): boolean
	return dy > 7 and dy < 20 and flat < 20 and speed > 2
end

local SETTLE = { "HouseCreak1", "HouseCreak2", "Floorboard", "PipeGroan2" }

local tones = {}
local radios: { [BasePart]: { S: Sound, L: Light, Vol: number, Begun: boolean? } } = {}
local clock: Sound?
local dustPart: BasePart?
local dust: ParticleEmitter?

local function attachmentAt(p: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Name = "HouseVoice"
	a.Parent = workspace.Terrain
	a.Position = p
	return a
end

local function makeDust()
	local p = Instance.new("Part")
	p.Name = "CeilingDust"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = V(2.4, 0.1, 2.4)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rate = 0
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Lifetime = NumberRange.new(1.2, 2.4)
	e.Speed = NumberRange.new(0.4, 1.4)
	e.Acceleration = V(0, -3.2, 0)
	e.SpreadAngle = Vector2.new(18, 18)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.07), NumberSequenceKeypoint.new(1, 0.22) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Color = ColorSequence.new(Color3.fromRGB(196, 186, 168))
	e.LightInfluence = 1
	e.Parent = p
	p.Parent = workspace
	dustPart, dust = p, e
end

-- a sound with a place and a reach of its own (Sounds Range)
local function placed(name: string, parent: Instance): Sound?
	local s = ctx.Effects.localSound(name, parent)
	if s then
		s.Looped = true
		s.Volume = 0
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 5
		s.RollOffMaxDistance = ctx.Sounds.get(name).Range or 40
	end
	return s
end

local function radioFor(part: BasePart)
	local r = radios[part]
	if r then
		return r
	end
	local s = placed("RadioTuning", part)
	if not s then
		return nil
	end
	s.TimePosition = math.random() * 30
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 186, 104)
	l.Range = 7
	l.Brightness = 0
	l.Shadows = false
	l.Parent = part
	r = { S = s, L = l, Vol = 0 }
	radios[part] = r
	return r
end

function HouseVoice.init(c)
	ctx = c
	ctx.HouseVoice = HouseVoice
end

function HouseVoice.start()
	local nextSettle = os.clock() + 40
	local nextCreak, tick, scan = 0, 0, 0
	local lastHim: Vector3? = nil
	local saidRadio = -1e9
	RunService.Heartbeat:Connect(function(dt)
		tick += dt
		if tick < 0.1 then
			return
		end
		local step = tick
		tick = 0
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local ear = cam.CFrame.Position
		local inGame = player:GetAttribute("InGame") == true and not player:GetAttribute("Escaped") and not workspace:GetAttribute("EndingActive")
		local inside = inGame and ctx.Rooms.isInside(ear)
		local dark = inGame and workspace:GetAttribute("Power") == false
		local D = ctx.Dread
		local hush = D and D.quiet() or 0
		local root = D and D.him() or nil
		local him = root and D.hunting() and root.Position or nil

		-- the rooms
		for i, t in HouseVoice.Tones do
			local e = tones[i]
			local def = ctx.Sounds.get(t[1])
			local near = dark and (t[2] - ear).Magnitude < (def.Range or 40) * 1.15
			if near and not e then
				local s = placed(t[1], attachmentAt(t[2]))
				if s then
					s.TimePosition = (i * 1.7) % 6
					e = { S = s, Vol = 0 }
					tones[i] = e
				end
			end
			if e then
				local want = near and 1 - hush or 0
				e.Vol += math.clamp(want - e.Vol, -step * (hush > 0 and 8 or 0.7), step * 0.6)
				e.S.Volume = ctx.Sounds.volume(t[1], (def.Volume or 0.5) * t[3] * e.Vol)
				if e.Vol > 0.01 and not e.S.Playing then
					e.S:Play()
				elseif e.Vol <= 0.01 and e.S.Playing then
					e.S:Pause()
				end
			end
		end

		-- the radios
		scan -= step
		if scan <= 0 then
			scan = 1
			for part, r in radios do
				if not part:IsDescendantOf(workspace) then
					r.S:Destroy()
					r.L:Destroy()
					radios[part] = nil
				end
			end
			if dark then
				for _, part in CollectionService:GetTagged("HouseRadio") do
					if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
						radioFor(part)
					end
				end
			end
			if dark and (not clock or not clock.Parent) then
				local c = workspace:FindFirstChild("ClockTick", true)
				clock = c and c:IsA("Sound") and c or nil
			end
		end
		for part, r in radios do
			local want = 0
			if dark and him then
				local d = him - part.Position
				want = HouseVoice.radio(V(d.X, 0, d.Z).Magnitude, d.Y)
			end
			r.Vol += (want - r.Vol) * math.min(1, step * 2.2)
			local v = r.Vol < 0.03 and 0 or r.Vol
			r.S.Volume = ctx.Sounds.volume("RadioTuning", 0.75 * v * (1 - hush))
			r.L.Brightness = v > 0 and (0.35 + v * 1.1) * (0.75 + 0.25 * math.noise(os.clock() * 9, part.Position.X)) or 0
			if v > 0 and not r.S.Playing then
				if r.Begun then
					r.S:Resume()
				else
					r.Begun = true
					r.S:Play() -- (Resume does nothing to a sound that has never played)
				end
				if (part.Position - ear).Magnitude < 34 and os.clock() - saidRadio > 40 then
					saidRadio = os.clock()
					ctx.HUD.caption(ctx.Sounds.get("RadioTuning").Caption)
				end
			elseif v == 0 and r.S.Playing then
				r.S:Pause()
			end
		end

		-- the clock holds its breath
		if clock and clock.Parent then
			local at = (clock.Parent :: any)
			local p = at:IsA("BasePart") and at.Position or at:IsA("Attachment") and at.WorldPosition or nil
			local stop = dark and him ~= nil and p ~= nil and (him - p).Magnitude < HouseVoice.ClockStops
			if stop and clock.Playing then
				clock.Playing = false
			elseif not stop and not clock.Playing then
				clock.Playing = true
			end
		end

		-- him, overhead
		if him then
			local speed = lastHim and (him - lastHim).Magnitude / math.max(step, 0.03) or 0
			lastHim = him
			local flat = V(him.X - ear.X, 0, him.Z - ear.Z).Magnitude
			if inside and os.clock() >= nextCreak and HouseVoice.overhead(flat, him.Y - ear.Y, speed) then
				nextCreak = os.clock() + (speed > 9 and 0.55 or 1.0) + math.random() * 0.5
				local up = workspace:Raycast(V(him.X, ear.Y, him.Z), V(0, 14, 0))
				local at = up and up.Position or V(him.X, ear.Y + 7, him.Z)
				ctx.Effects.playSound("OverheadCreak", at, { Caption = false, Volume = 0.55 * (1 - flat / 26) })
				if up then
					if not dust then
						makeDust()
					end
					local dp, de = dustPart :: BasePart, dust :: ParticleEmitter
					dp.CFrame = CFrame.new(at - V(0, 0.15, 0))
					de:Emit(speed > 9 and 14 or 9)
				end
			end
		else
			lastHim = nil
		end

		-- the evening: the house settling
		if inside and not dark and workspace:GetAttribute("Act") ~= "Lobby" then
			if os.clock() >= nextSettle then
				nextSettle = os.clock() + 45 + math.random() * 40
				local name = SETTLE[math.random(1, #SETTLE)]
				local at = D and D.spot(ear, math.random(), 0.6 + math.random() * 0.4, math.random()) or ear + V(0, 12, 20)
				ctx.Effects.playSound(name, at, { Caption = false, Volume = (ctx.Sounds.get(name).Volume or 0.5) * 0.4 })
			end
		else
			nextSettle = math.max(nextSettle, os.clock() + 20)
		end
	end)
end

return HouseVoice
