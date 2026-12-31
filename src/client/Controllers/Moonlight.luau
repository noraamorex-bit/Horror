--[[
	Moonlight (v185) — the moon hangs behind torn clouds over the street (the server's sky). Its light comes in through the
	windows nearest you: a pale patch on the floor with the window's bars and curtains cut out of it, the beam it falls
	along, and dust turning in the beam. Lamps wash most of it out; when the power dies it's what's left to see by.
	Lightning comes in the same way, hard and white, for a moment.

	A few lights that move to whichever windows matter (three on a computer, with shadows; two on a phone, inside the
	glass without; one on a slow device), fading out before they move, so no window is seen switching. All on the device.
	The windows are tagged by World/House ("MoonWindow": In, At, W, H, FloorY).
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Moonlight = {}
local ctx

local MOON = Color3.fromRGB(150, 176, 232)
local BOLT = Color3.fromRGB(214, 226, 255)
local GLOW = "rbxassetid://867619398" -- a soft round glow, stretched along the beam: no hard edges
local REACH = 44 -- studs: windows further off are left dark
local STOREY = 9
local BACK = 7 -- how far outside the glass the light stands (so the frame and the curtains are in its way)
local FADE = 0.7

type Window = { At: Vector3, Dir: Vector3, Land: Vector3, W: number, H: number, In: Vector3, Front: number, Model: Instance }
type Rig = { Part: BasePart, Spot: SpotLight, Beam: Beam, A0: Attachment, A1: Attachment, Dust: ParticleEmitter, DustPart: BasePart, Window: Window?, Want: Window?, K: number }

local windows: { Window } = {}
local rigs: { Rig } = {}
local folder: Folder
local touch = false
local bolt = 0 -- lightning, falling away
local boltHold = 0

-- which way the light falls through a window: in and down, leaning a little (the moon's over the street, to the right)
function Moonlight.window(m: Instance): Window?
	local at, inward = m:GetAttribute("At"), m:GetAttribute("In")
	local w, h, y = m:GetAttribute("W"), m:GetAttribute("H"), m:GetAttribute("FloorY")
	if typeof(at) ~= "Vector3" or typeof(inward) ~= "Vector3" or type(w) ~= "number" or type(h) ~= "number" or type(y) ~= "number" then
		return nil
	end
	local lean = math.abs(inward.Z) > 0.5 and Vector3.new(-0.28, 0, 0) or Vector3.new(0, 0, 0.34)
	local dir = (inward + lean + Vector3.new(0, -0.82, 0)).Unit
	local far = (at.Y - y) / -dir.Y
	-- (the front windows face it; the others only get the sky's share)
	return { At = at, Dir = dir, Land = at + dir * far, W = w, H = h, In = inward, Front = inward.Z > 0.5 and 1 or 0.6, Model = m }
end

local function invisible(name: string): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	return p
end

local function build(): Rig
	local part = invisible("Moon")
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Color = MOON
	spot.Brightness = 0
	spot.Enabled = false
	spot.Shadows = not touch
	spot.Parent = part
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Texture = GLOW
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.FaceCamera = true
	beam.Segments = 1
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(MOON)
	beam.Transparency = NumberSequence.new(1)
	beam.Enabled = false
	beam.Parent = part
	local dp = invisible("MoonDust")
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(206, 218, 244))
	dust.LightEmission = 0.8
	dust.LightInfluence = 0
	dust.Size = NumberSequence.new(0.055)
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(0.7, 0.5), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime = NumberRange.new(5, 9)
	dust.Speed = NumberRange.new(0.08, 0.3)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Rate = 0
	dust.Parent = dp
	part.Parent, dp.Parent = folder, folder
	return { Part = part, Spot = spot, Beam = beam, A0 = a0, A1 = a1, Dust = dust, DustPart = dp, Window = nil, Want = nil, K = 0 }
end

local function place(r: Rig, w: Window)
	local far = (w.Land - w.At).Magnitude
	local from = touch and w.At + w.In * 0.5 or w.At - w.Dir * BACK
	r.Part.CFrame = CFrame.lookAt(from, w.Land)
	r.Spot.Angle = touch and 84 or math.clamp(math.deg(2 * math.atan2(math.sqrt(w.W * w.W + w.H * w.H) / 2, BACK)) + 4, 40, 110)
	r.Spot.Range = touch and far + 10 or BACK + far + 14
	r.A0.WorldPosition = w.At + w.In * 0.4
	r.A1.WorldPosition = w.Land
	r.Beam.Width0 = w.W * 1.15
	r.Beam.Width1 = w.W * 1.9
	r.DustPart.Size = Vector3.new(w.W * 0.8, 2.6, far * 0.75)
	r.DustPart.CFrame = CFrame.lookAt(w.At:Lerp(w.Land, 0.5), w.Land)
end

--[[ The `n` windows that matter from here: near, on this floor, sooner the ones you're looking towards; one that already
	has a light is kept unless another is clearly better. ]]
function Moonlight.pick(all: { Window }, pos: Vector3, look: Vector3, n: number, held: { [Window]: boolean }): { Window }
	local scored = {}
	for _, w in all do
		local d = w.Land - pos
		local flat = Vector3.new(d.X, 0, d.Z)
		local dist = flat.Magnitude
		if dist < REACH and math.abs(w.At.Y - pos.Y) < STOREY then
			local ahead = dist > 0.5 and flat.Unit:Dot(look) or 1
			table.insert(scored, { W = w, S = dist - ahead * 12 - w.Front * 4 - (held[w] and 8 or 0) })
		end
	end
	table.sort(scored, function(a, b)
		return a.S < b.S
	end)
	local out = {}
	for i = 1, math.min(n, #scored) do
		out[i] = scored[i].W
	end
	return out
end

-- lightning: the windows throw it across the room
function Moonlight.flash(intensity: number)
	bolt = math.max(bolt, math.clamp(intensity, 0, 1.4))
	boltHold = os.clock() + 0.07
end

function Moonlight.count(): number
	if game:GetService("Players").LocalPlayer:GetAttribute("LowPerf") then
		return 1
	end
	return touch and 2 or 3
end

function Moonlight.init(c)
	ctx = c
	ctx.Moonlight = Moonlight
end

function Moonlight.start()
	touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	folder = Instance.new("Folder")
	folder.Name = "ClientMoon"
	folder.Parent = workspace
	for _ = 1, touch and 2 or 3 do
		table.insert(rigs, build())
	end
	local function add(m: Instance)
		local w = Moonlight.window(m)
		if w then
			table.insert(windows, w)
		end
	end
	for _, m in CollectionService:GetTagged("MoonWindow") do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal("MoonWindow"):Connect(function(m)
		task.defer(add, m)
	end)
	-- (a new night builds a new house)
	CollectionService:GetInstanceRemovedSignal("MoonWindow"):Connect(function(m)
		for i = #windows, 1, -1 do
			if windows[i].Model == m then
				table.remove(windows, i)
			end
		end
	end)

	local nextPick = 0
	local strength = 0
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local now = os.clock()
		local pos = cam.CFrame.Position
		local n = Moonlight.count()
		if now >= nextPick then
			nextPick = now + 0.35
			local inside = ctx.Rooms.isInside(pos)
			local held = {}
			for _, r in rigs do
				if r.Window then
					held[r.Window] = true
				end
			end
			local look = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
			look = look.Magnitude > 0.05 and look.Unit or Vector3.zero
			local want = inside and Moonlight.pick(windows, pos, look, n, held) or {}
			-- whoever has one of them keeps it; the others are handed out
			local free = {}
			for _, w in want do
				free[w] = true
			end
			for _, r in rigs do
				r.Want = r.Window and free[r.Window] and r.Window or nil
				if r.Want then
					free[r.Want] = nil
				end
			end
			for _, w in want do
				if free[w] then
					for i, r in rigs do
						if not r.Want and i <= n then
							r.Want = w
							free[w] = nil
							break
						end
					end
				end
			end
		end
		local goal = workspace:GetAttribute("Power") == false and 1 or 0.42
		strength += (goal - strength) * math.min(1, dt * 1.5)
		if bolt > 0 and now > boltHold then
			bolt = math.max(0, bolt - dt * 5)
		end
		for _, r in rigs do
			local settled = r.Window == r.Want
			local aim = (settled and r.Window) and 1 or 0
			r.K += math.clamp(aim - r.K, -dt / FADE, dt / FADE)
			if not settled and r.K <= 0.001 then
				r.K = 0
				r.Window = r.Want
				if r.Window then
					place(r, r.Window)
				end
			end
			local w = r.Window
			local on = w ~= nil and r.K > 0.001
			r.Spot.Enabled = on
			r.Beam.Enabled = on
			if w and on then
				local s = r.K * strength * w.Front
				r.Spot.Brightness = (touch and 1.5 or 3.4) * s + r.K * bolt * (touch and 5 or 11)
				r.Spot.Color = MOON:Lerp(BOLT, math.min(1, bolt))
				r.Beam.Transparency = NumberSequence.new(1 - math.min(0.5, 0.17 * s + 0.22 * bolt * r.K))
				r.Dust.Rate = n > 1 and (touch and 4 or 9) * s or 0
			else
				r.Dust.Rate = 0
			end
		end
	end)
end

Moonlight._state = function()
	return rigs, windows, bolt
end

return Moonlight
