--[[
	Effects — how fear feels: nerve vignette, desaturation, camera tremor and heartbeat; screen
	shake and fades; local-only sounds; the figure at the window.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Effects = {}
local ctx
local player = Players.LocalPlayer

local vignette = {}
local fadeFrame: Frame
local grade: ColorCorrectionEffect
local shakeMag, shakeUntil = 0, 0
local heartbeat: Sound?

local function localSound(name: string, parent: Instance?): Sound?
	local def = ctx.Sounds.get(name)
	local id = ctx.Sounds.resolve(name)
	if not def or not id then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = ctx.Sounds.volume(name)
	s.PlaybackSpeed = def.Pitch or 1
	s.Looped = def.Looped or false
	if def.Region then
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(def.Region[1], def.Region[2])
	end
	s.Parent = parent or SoundService
	return s
end
Effects.localSound = localSound

function Effects.playSound(name: string, position: Vector3?, opts)
	opts = opts or {}
	local parent: Instance = SoundService
	local att
	if position then
		att = Instance.new("Attachment")
		att.Position = position
		att.Parent = workspace.Terrain
		parent = att
	end
	local s = localSound(name, parent)
	if s then
		if opts.Volume then
			s.Volume = ctx.Sounds.volume(name, opts.Volume)
		end
		s:Play()
		Debris:AddItem(att or s, 10)
		-- (Length: only the first part of a long file, faded out at the end)
		local def = ctx.Sounds.get(name)
		local len = opts.Length or (def and def.Length)
		if len then
			task.delay(len, function()
				if s.Parent then
					ctx.UI.tween(s, 0.15, { Volume = 0 })
				end
			end)
		end
	elseif att then
		att:Destroy()
	end
	local def = ctx.Sounds.get(name)
	if def and def.Caption and opts.Caption ~= false and ctx.HUD then
		ctx.HUD.caption(def.Caption)
	end
end

-- a taser shot: a jagged blue bolt from the muzzle to where it landed, a flash of light there
function Effects.zap(from: Vector3, to: Vector3, hit: boolean)
	local folder = Instance.new("Folder")
	folder.Name = "Zap"
	local d = to - from
	local n = math.clamp(math.floor(d.Magnitude / 2.5), 3, 18)
	local prev = from
	local side = d.Magnitude > 0.1 and d.Unit:Cross(Vector3.yAxis) or Vector3.xAxis
	if side.Magnitude < 0.1 then
		side = Vector3.xAxis
	end
	side = side.Unit
	for i = 1, n do
		local k = i / n
		local p = from + d * k
		if i < n then
			p += side * (math.random() - 0.5) * 0.9 + Vector3.yAxis * (math.random() - 0.5) * 0.9
		end
		local seg = Instance.new("Part")
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CanTouch = false
		seg.CastShadow = false
		seg.Material = Enum.Material.Neon
		seg.Color = Color3.fromRGB(150, 210, 255)
		local len = (p - prev).Magnitude
		seg.Size = Vector3.new(0.12, 0.12, len)
		seg.CFrame = CFrame.lookAt((prev + p) / 2, p)
		seg.Parent = folder
		prev = p
	end
	local glow = Instance.new("Part")
	glow.Anchored = true
	glow.CanCollide = false
	glow.CanQuery = false
	glow.Transparency = 1
	glow.Size = Vector3.one * 0.2
	glow.Position = to
	glow.Parent = folder
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(150, 210, 255)
	light.Range = hit and 22 or 12
	light.Brightness = hit and 6 or 3
	light.Parent = glow
	folder.Parent = workspace
	for _, c in folder:GetChildren() do
		if c:IsA("BasePart") and c ~= glow then
			ctx.UI.tween(c, 0.22, { Transparency = 1 })
		end
	end
	ctx.UI.tween(light, 0.3, { Brightness = 0 })
	Debris:AddItem(folder, 0.4)
end

local function fxPart(parent: Instance, size: Vector3, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- a rocket in flight: a red-tipped rocket with a smoke trail and a glow, from the tube to where it
-- goes off (the server makes the explosion itself, which everyone sees)
function Effects.rocket(from: Vector3, to: Vector3, seconds: number)
	local folder = Instance.new("Folder")
	folder.Name = "RocketFx"
	local body = fxPart(folder, Vector3.new(0.45, 0.45, 1.6), Color3.fromRGB(215, 215, 220))
	local tip = fxPart(folder, Vector3.new(0.4, 0.4, 0.4), Color3.fromRGB(200, 40, 30))
	local flame = fxPart(folder, Vector3.new(0.35, 0.35, 0.5), Color3.fromRGB(255, 170, 60), Enum.Material.Neon)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.2, 0.8)
	a0.Parent = body
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.2, 0.8)
	a1.Parent = body
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.8
	trail.Color = ColorSequence.new(Color3.fromRGB(230, 225, 215))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.WidthScale = NumberSequence.new(1, 3)
	trail.Parent = body
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 70)
	light.Range = 14
	light.Brightness = 4
	light.Parent = flame
	folder.Parent = workspace
	local dir = (to - from)
	local look = dir.Magnitude > 0.01 and dir.Unit or Vector3.zAxis
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = seconds > 0 and math.clamp((os.clock() - t0) / seconds, 0, 1) or 1
		local p = from + dir * k
		local cf = CFrame.lookAt(p, p + look)
		body.CFrame = cf
		tip.CFrame = cf * CFrame.new(0, 0, -1)
		flame.CFrame = cf * CFrame.new(0, 0, 1.05)
		if k >= 1 then
			conn:Disconnect()
			body.Transparency, tip.Transparency, flame.Transparency = 1, 1, 1
			light.Range = 30
			light.Brightness = 8
			ctx.UI.tween(light, 0.6, { Brightness = 0 })
			Debris:AddItem(folder, 1)
		end
	end)
end

-- a firecracker: a red stick arcs to where it lands, fizzes with sparks, then a burst of light
function Effects.firecracker(from: Vector3, to: Vector3, fuse: number)
	local folder = Instance.new("Folder")
	folder.Name = "FirecrackerFx"
	local stick = fxPart(folder, Vector3.new(0.25, 0.25, 0.9), Color3.fromRGB(200, 30, 30))
	local spark = Instance.new("Sparkles")
	spark.SparkleColor = Color3.fromRGB(255, 210, 120)
	spark.Parent = stick
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 120)
	light.Range = 8
	light.Brightness = 2
	light.Parent = stick
	folder.Parent = workspace
	local flight = math.min(0.7, fuse * 0.6)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		local k = math.clamp(t / flight, 0, 1)
		local p = from:Lerp(to, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)
		stick.CFrame = CFrame.new(p) * CFrame.Angles(t * 9, t * 5, 0)
		light.Brightness = 1.5 + math.random() * 1.5
		if t >= fuse then
			conn:Disconnect()
			spark.Enabled = false
			stick.Transparency = 1
			light.Range = 26
			light.Brightness = 7
			light.Color = Color3.fromRGB(255, 240, 200)
			ctx.UI.tween(light, 0.5, { Brightness = 0 })
			Debris:AddItem(folder, 0.8)
		end
	end)
end

-- pepper spray: a cone of orange-tinted mist puffing out in front of you
function Effects.spray(from: Vector3, dir: Vector3)
	local folder = Instance.new("Folder")
	folder.Name = "SprayFx"
	folder.Parent = workspace
	for k = 1, 9 do
		local puff = fxPart(folder, Vector3.one * 0.6, Color3.fromRGB(245, 200, 150), Enum.Material.SmoothPlastic)
		puff.Shape = Enum.PartType.Ball
		puff.Transparency = 0.45
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local to = from + dir * (6 + k * 1.1) + side * (math.random() - 0.5) * k * 0.6 + Vector3.new(0, (math.random() - 0.5) * 1.2, 0)
		puff.Position = from + dir * 1.2
		local t = 0.35 + k * 0.04
		ctx.UI.tween(puff, t, { Position = to, Size = Vector3.one * (1.6 + k * 0.35) })
		task.delay(t * 0.5, function()
			if puff.Parent then
				ctx.UI.tween(puff, 0.6, { Transparency = 1 })
			end
		end)
	end
	Debris:AddItem(folder, 1.6)
end

function Effects.fade(toBlack: boolean, duration: number)
	ctx.UI.tween(fadeFrame, duration or 0.5, { BackgroundTransparency = toBlack and 0 or 1 })
end

-- he got you. (v139, a downvote: "crappy jumpscares": the old one was a red tint over a dark blob, then the
-- normal camera for a frame before the fade.) Now: a beat of dead silence and a hard cut, his face lit cold
-- from the lens and SLAMMING in (fast, a hard stop an arm's length away), a white hit-frame and a blur punch on
-- contact, the picture shuddering on his screaming face, then a hard cut to black that the capture fade takes
-- over from (never back to the game camera first).
local scaring = false
local SFX_GROUP = "EffectsGroup" -- (Settings)
Effects.ScareTime = 1.3 -- (v167: 1.05 -> 1.7, "comes up to your face and shakes and screams"; v168: 1.3, "faster and scarier")
function Effects.jumpscare(head: BasePart?)
	if scaring or not head or not head.Parent then
		return
	end
	scaring = true
	local cam = workspace.CurrentCamera
	local oldType, oldFov = cam.CameraType, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	-- (the skinned body: the camera on the maw splitting open from his face down his chest)
	local focus = ctx.Creature and ctx.Creature.focusFor(head)
	local function faceCF(): CFrame
		return focus and focus() or head.CFrame
	end
	local far, near = 7, 1.35
	if focus then
		far, near = 6.5, 1.45 -- (v167: 9 / 2.2, his face hardly filled the picture)
	end
	-- the beat before: everything drops out for a moment (the world's sound and the picture)
	pcall(function()
		local sfx = SoundService:FindFirstChild(SFX_GROUP)
		if sfx and sfx:IsA("SoundGroup") then
			local v0 = sfx.Volume
			sfx.Volume = v0 * 0.12
			task.delay(0.1, function()
				sfx.Volume = v0
			end)
		end
	end)
	fadeFrame.BackgroundTransparency = 0
	-- a cold light from the lens, so his face reads in the darkest room
	local lamp = Instance.new("Part")
	lamp.Name = "ScareLight"
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, false, false, false
	lamp.Transparency = 1
	lamp.Size = Vector3.one * 0.2
	local spot = Instance.new("SpotLight")
	spot.Brightness = 2.6 -- (v174: white porcelain; 6 burnt it out)
	spot.Range = 16
	spot.Angle = 70
	spot.Color = Color3.fromRGB(215, 228, 255)
	spot.Shadows = false
	spot.Face = Enum.NormalId.Front
	spot.Parent = lamp
	lamp.Parent = workspace
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation = -0.55
	grade.Contrast = 0.45
	grade.Parent = Lighting
	local blur = Instance.new("BlurEffect")
	blur.Size = 0
	blur.Parent = Lighting
	local function place(reach: number, jerk: CFrame)
		local hcf = faceCF()
		local eye = hcf.Position + hcf.LookVector * reach + Vector3.new(0, 0.08, 0)
		cam.CFrame = CFrame.lookAt(eye, hcf.Position) * jerk
		lamp.CFrame = CFrame.lookAt(eye, hcf.Position)
	end
	cam.FieldOfView = 70
	place(far, CFrame.identity)
	task.wait(0.12)
	-- the slam
	fadeFrame.BackgroundTransparency = 1
	for _, name in { "Screech", "Jumpscare", "HorrorHitLow", "HorrorHit", "Gasp" } do
		local snd = localSound(name)
		if snd then
			snd:Play()
			game:GetService("Debris"):AddItem(snd, 14)
		end
	end
	if ctx.Creature then
		ctx.Creature.scream(1.5) -- (the mouth stretched wide open, the whole time he is in your face)
	end
	local t0 = os.clock()
	local hit = false
	local screamed2 = false
	local jerk = CFrame.identity
	local nextJerk = 0
	local SLAM, TOTAL = 0.1, Effects.ScareTime - 0.12
	while os.clock() - t0 < TOTAL and head.Parent do
		local t = os.clock() - t0
		local reach
		if t < SLAM then
			local k = t / SLAM
			reach = far - (far - near) * (k * k) -- accelerating into you
			cam.FieldOfView = 70 - 26 * k
		else
			if not hit then
				hit = true
				-- contact: a white frame, a blur punch, the shudder
				grade.Brightness = 0.55
				blur.Size = 14
				ctx.UI.tween(grade, 0.3, { Brightness = 0, TintColor = Color3.fromRGB(255, 200, 196) })
				ctx.UI.tween(blur, 0.35, { Size = 2 })
				Effects.shake(1.8, 0.8)
			end
			-- pressed right up against you, lunging at the lens again and again, screaming
			reach = near - 0.3 * math.abs(math.sin((t - SLAM) * 18))
			cam.FieldOfView = 46 + 5 * math.sin((t - SLAM) * 40)
			if not screamed2 and t - SLAM > 0.42 then
				-- (a second scream half way: he isn't done with you)
				screamed2 = true
				for _, name in { "DemonScreech", "Screech" } do
					local snd = localSound(name)
					if snd then
						snd:Play()
						game:GetService("Debris"):AddItem(snd, 10)
					end
				end
				Effects.shake(2.2, 0.7)
			end
		end
		if os.clock() >= nextJerk then
			nextJerk = os.clock() + 0.035 + math.random() * 0.04
			local amt = hit and 0.42 or 0.08
			jerk = CFrame.Angles((math.random() - 0.5) * amt * 0.5, (math.random() - 0.5) * amt * 0.5, (math.random() - 0.5) * amt)
		end
		place(reach, jerk)
		task.wait()
	end
	-- hard cut to black: the capture fade carries on from here
	fadeFrame.BackgroundTransparency = 0
	lamp:Destroy()
	grade:Destroy()
	blur:Destroy()
	cam.FieldOfView = oldFov
	cam.CameraType = oldType
	scaring = false
	-- (a safety net: if no fade follows, give the picture back)
	task.delay(2.5, function()
		if not scaring and fadeFrame.BackgroundTransparency == 0 and not Players.LocalPlayer:GetAttribute("Captured") then
			Effects.fade(false, 0.4)
		end
	end)
end

function Effects.shake(mag: number, duration: number)
	if ctx.Settings and not ctx.Settings.shakeOn() then
		return
	end
	shakeMag = math.max(shakeMag, mag)
	shakeUntil = math.max(shakeUntil, os.clock() + duration)
end

-- a figure only you can see (built locally, gone in a moment). Returns the model (v139: the room scare moves it).
-- (v179: `gait` can be a function of the time that gives the gait and its options)
function Effects.figure(cf: CFrame, duration: number, gait: any): Model?
	-- him: a copy of the real thing, posed (staring, head laid over, by default) and twitching
	-- in stop-motion while it's there (the old block man if he isn't loaded)
	local real = ctx.Util.creature()
	if real and real:IsA("Model") and real:GetAttribute("Creature") then
		local ok, copy = pcall(function()
			return real:Clone()
		end)
		if ok and copy then
			local motors: { [string]: Motor6D } = {}
			for _, d in copy:GetDescendants() do
				if d:IsA("BasePart") then
					-- (only the root is anchored: the joints have to be free to take the pose)
					d.Anchored = d.Name == "HumanoidRootPart"
					d.CanCollide = false
					d.CanQuery = false
				elseif d:IsA("Sound") or d:IsA("Humanoid") then
					d:Destroy()
				elseif d:IsA("Motor6D") then
					motors[d.Name] = d
				end
			end
			copy.Name = "Figure"
			copy:SetAttribute("Creature", nil)
			game:GetService("CollectionService"):RemoveTag(copy, "Creature")
			copy:PivotTo(cf * CFrame.new(0, 2.3, 0))
			local Pose = ctx.CreaturePose
			local seed, t0 = math.random() * 100, os.clock()
			local jaws = Pose and Pose.jawMeshes(copy) or {}
			local function pose()
				local tt = os.clock() - t0 + 0.6
				local g, o = gait or "Stare", nil
				if type(gait) == "function" then
					g, o = gait(tt)
				end
				if ctx.Creature and ctx.Creature.poseCopy(copy, g, tt, seed, o) then
					return
				end
				local P = Pose and Pose.get(g, 0, tt, seed) or {}
				for name, m in motors do
					m.Transform = P[name] or CFrame.identity
				end
				if Pose then
					Pose.setJaw(jaws, Pose.jaw(g, tt, seed))
				end
			end
			pose()
			copy.Parent = workspace
			task.spawn(function()
				while copy.Parent and os.clock() - t0 < duration do
					task.wait()
					pose()
				end
			end)
			task.delay(duration, function()
				copy:Destroy()
			end)
			return copy
		end
	end
	local model = Instance.new("Model")
	model.Name = "Figure"
	local dark = Color3.fromRGB(18, 18, 20)
	local function part(size, offset)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Color = dark
		p.Material = Enum.Material.SmoothPlastic
		p.Size = size
		p.CFrame = cf * offset
		p.Parent = model
		return p
	end
	part(Vector3.new(2.2, 2.4, 1.1), CFrame.new(0, 1.2, 0))
	part(Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 3.1, 0))
	part(Vector3.new(0.9, 2.4, 0.9), CFrame.new(-1.55, 1, 0))
	part(Vector3.new(0.9, 2.4, 0.9), CFrame.new(1.55, 1, 0))
	part(Vector3.new(0.95, 2.6, 1), CFrame.new(-0.55, -1.3, 0))
	part(Vector3.new(0.95, 2.6, 1), CFrame.new(0.55, -1.3, 0))
	model.Parent = workspace
	task.delay(duration, function()
		model:Destroy()
	end)
	return model
end

-- (v132, the owner: "make the light flicker and let him show for a sec and then disappear suddenly with a loud
-- sound effect too") walking into a room: its lights stutter, a blink of dark and he's standing there, the lights
-- come up on him, then a snap of dark with a hit, and he's gone. (v133) While the house has power the server drives
-- the room's lights (Power.flickerRoom, Events.ApparitionLights: switch or no switch, left on at the end); in the dark
-- house it's your own flashlight that stutters. Same timeline either way.
local apparitionBusy = false
-- (no power: your flashlight is the light that goes)
local function flashlightSwitch(): (boolean) -> ()
	local lights = {}
	local beamPart = workspace:FindFirstChild("LocalFlashlight")
	for _, d in beamPart and beamPart:GetChildren() or {} do
		if d:IsA("Light") then
			table.insert(lights, { L = d, B = d.Brightness })
		end
	end
	return function(on: boolean)
		for _, e in lights do
			if e.L.Parent then
				e.L.Brightness = on and e.B or 0
			end
		end
	end
end

-- how both scares end. (v139, "crappy jumpscares": he no longer just stands there) he lunges at you, then a snap of dark, the hit,
-- and he's gone
local function lungeAndSnap(fig: Model?, at: Vector3, reach: number, set: (boolean) -> ())
	local cam = workspace.CurrentCamera
	if fig and fig.Parent and cam then
		local from = fig:GetPivot()
		local to = cam.CFrame.Position
		local flat = Vector3.new(to.X - from.Position.X, 0, to.Z - from.Position.Z)
		local step = flat.Magnitude > 0.1 and flat.Unit * math.min(reach, flat.Magnitude * 0.45) or Vector3.zero
		local t0 = os.clock()
		while os.clock() - t0 < 0.18 and fig.Parent do
			local k = (os.clock() - t0) / 0.18
			fig:PivotTo(from + step * (k * k))
			task.wait()
		end
	end
	set(false)
	if fig and fig.Parent then
		fig:Destroy()
	end
	Effects.playSound("HorrorHit", nil, { Volume = 1, Caption = false })
	Effects.playSound("HorrorHitLow", nil, { Volume = 0.8, Caption = false })
	Effects.playSound("Screech", at, { Volume = 0.8, Caption = false })
	Effects.shake(0.9, 0.4)
	if cam then
		local fov = cam.FieldOfView
		cam.FieldOfView = fov - 10
		ctx.UI.tween(cam, 0.35, { FieldOfView = fov })
	end
	task.wait(0.35)
end

function Effects.apparition(cf: CFrame, roomName: string?, powered: boolean?)
	if apparitionBusy or typeof(cf) ~= "CFrame" then
		return
	end
	apparitionBusy = true
	local set = if powered then function(_: boolean) end else flashlightSwitch()
	task.spawn(function()
		local ok = pcall(function()
			Effects.playSound("BreakerClick", cf.Position + Vector3.new(0, 6, 0), { Volume = 0.35 })
			-- the stutter (0 .. 0.54 s)
			for _, step in { { true, 0.12 }, { false, 0.08 }, { true, 0.1 }, { false, 0.1 }, { true, 0.14 } } do
				set(step[1])
				task.wait(step[2])
			end
			-- a blink of dark: and he's there
			set(false)
			local fig = Effects.figure(cf, 1.15, "Stare")
			task.wait(0.25)
			-- the lights come up on him, standing there looking at you (a sharp string stab)
			set(true)
			Effects.playSound("Stinger", nil, { Volume = 0.55, Caption = false })
			Effects.playSound("BoneCrack1", cf.Position + Vector3.new(0, 6, 0), { Volume = 0.6, Caption = false })
			task.wait(0.5)
			lungeAndSnap(fig, cf.Position + Vector3.new(0, 6, 0), 3.5, set)
		end)
		set(true)
		apparitionBusy = false
		if not ok then
			warn("[Effects] the room scare didn't finish")
		end
	end)
end

--[[
	(v176) The present nobody bought (server WinterService): the lid's up, and he stands up out of it, slowly: the hat, the face, all of
	him; he looks at you; then the lunge and the snap, and the box is empty. `cf`: where he'd stand in the box, facing you.
]]
Effects.UnboxRise = 1.9
Effects.UnboxLook = 0.55
function Effects.unbox(cf: CFrame)
	if apparitionBusy or typeof(cf) ~= "CFrame" then
		return
	end
	apparitionBusy = true
	local set = flashlightSwitch()
	task.spawn(function()
		local ok = pcall(function()
			local rise = Effects.UnboxRise
			local fig = Effects.figure(cf - Vector3.new(0, 9.8, 0), rise + Effects.UnboxLook + 0.6, "Stare")
			local from = fig and fig:GetPivot()
			local t0 = os.clock()
			while fig and from and fig.Parent and os.clock() - t0 < rise do
				-- (in little jerks, like something being wound up)
				local k = math.floor((os.clock() - t0) / rise * 13) / 13
				fig:PivotTo(from + Vector3.new(0, 9.8 * (1 - (1 - k) ^ 1.6), 0))
				task.wait()
			end
			if fig and from and fig.Parent then
				fig:PivotTo(from + Vector3.new(0, 9.8, 0))
			end
			Effects.playSound("Stinger", nil, { Volume = 0.5, Caption = false })
			task.wait(Effects.UnboxLook)
			lungeAndSnap(fig, cf.Position + Vector3.new(0, 6, 0), 5, set)
		end)
		set(true)
		apparitionBusy = false
		if not ok then
			warn("[Effects] the present didn't finish")
		end
	end)
end

--[[
	(v179) Someone at the piano (server Director/Piano). "Play": he's on the stool, his back to the room, playing. "Turn": the music has
	stopped; his head comes round to you, the wrong way and too far; a blink of dark and he's on his feet between you and the piano; the
	lunge, the snap, and the stool's empty. "Gone": he isn't there any more.
]]
Effects.PianoTurn = 0.45
Effects.PianoStare = 0.75
local atPiano: { Fig: Model?, Turn: number?, Yaw: number }? = nil
function Effects.piano(kind: string, cf: CFrame?)
	local me = atPiano
	if kind == "Play" then
		if me and me.Fig then
			me.Fig:Destroy()
		end
		if typeof(cf) ~= "CFrame" then
			return
		end
		local now = { Fig = nil :: Model?, Turn = nil :: number?, Yaw = 0 }
		atPiano = now
		now.Fig = Effects.figure(cf, 70, function(_: number)
			if not now.Turn then
				return "Piano", nil
			end
			-- (in five jerks)
			local k = math.min(1, (os.clock() - now.Turn) / Effects.PianoTurn)
			k = math.ceil(k * 5) / 5
			return "Sit", { Look = { now.Yaw * k / 0.85, 0 } }
		end)
		return
	end
	atPiano = nil
	local fig = me and me.Fig
	if kind ~= "Turn" or typeof(cf) ~= "CFrame" or apparitionBusy or not me then
		if fig then
			fig:Destroy()
		end
		return
	end
	apparitionBusy = true
	local set = flashlightSwitch()
	task.spawn(function()
		local ok = pcall(function()
			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position or cf.Position
			local rel = cf:PointToObjectSpace(eye)
			-- (left is +; never quite all the way round)
			me.Yaw = math.clamp(math.atan2(-rel.X, -rel.Z), -2.5, 2.5)
			me.Turn = os.clock()
			Effects.playSound("BoneCrack2", cf.Position + Vector3.new(0, 4, 0), { Volume = 0.8, Caption = false })
			task.wait(Effects.PianoTurn + Effects.PianoStare)
			set(false)
			if fig then
				fig:Destroy()
			end
			task.wait(0.16)
			-- on his feet, most of the way to you
			eye = cam and cam.CFrame.Position or eye
			local to = Vector3.new(eye.X - cf.Position.X, 0, eye.Z - cf.Position.Z)
			local d = to.Magnitude
			local at = cf.Position + (d > 0.1 and to.Unit * math.max(0, math.min(d * 0.6, d - 5.5)) or Vector3.zero)
			local up = Effects.figure(CFrame.new(at) * CFrame.Angles(0, math.atan2(-to.X, -to.Z), 0), 1.2, "Reach")
			set(true)
			Effects.playSound("Stinger", nil, { Volume = 0.55, Caption = false })
			task.wait(0.3)
			lungeAndSnap(up, at + Vector3.new(0, 6, 0), 4.5, set)
		end)
		set(true)
		apparitionBusy = false
		if not ok then
			warn("[Effects] the piano didn't finish")
		end
	end)
end

local function buildVignette()
	local UI = ctx.UI
	local holder = UI.new("Frame", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = ctx.UI.Edges, ZIndex = 0 })
	local sides = {
		{ UDim2.new(1, 0, 0.35, 0), UDim2.fromScale(0, 0), 90 },
		{ UDim2.new(1, 0, 0.35, 0), UDim2.fromScale(0, 0.65), -90 },
		{ UDim2.new(0.3, 0, 1, 0), UDim2.fromScale(0, 0), 0 },
		{ UDim2.new(0.3, 0, 1, 0), UDim2.fromScale(0.7, 0), 180 },
	}
	for _, s in sides do
		local f = UI.new("Frame", { Size = s[1], Position = s[2], BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, Parent = holder })
		local g = UI.new("UIGradient", {
			Rotation = s[3],
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
			Parent = f,
		})
		table.insert(vignette, { Frame = f, Gradient = g })
	end
end

local function setVignette(strength: number)
	for _, v in vignette do
		v.Frame.BackgroundTransparency = 1 - math.clamp(strength, 0, 0.95)
	end
end

function Effects.init(c)
	ctx = c
	ctx.Effects = Effects
end

function Effects.start()
	buildVignette()
	fadeFrame = ctx.UI.new("Frame", { Name = "Fade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Parent = ctx.UI.Top })
	ctx.UI.bleed(fadeFrame)
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Nerve"
	grade.Parent = Lighting

	heartbeat = localSound("Heartbeat")
	-- (no breathing loop of your own: the only licensed clip was a man grunting and coughing, which
	-- came across as somebody coughing and saying "hello" every few seconds. The heartbeat carries it.)

	ctx.Remotes.Fade.OnClientEvent:Connect(Effects.fade)
	ctx.Remotes.Shake.OnClientEvent:Connect(Effects.shake)
	ctx.Remotes.Jumpscare.OnClientEvent:Connect(function(head)
		task.spawn(Effects.jumpscare, head)
	end)
	ctx.Remotes.Figure.OnClientEvent:Connect(Effects.figure)
	ctx.Remotes.Apparition.OnClientEvent:Connect(Effects.apparition)
	ctx.Remotes.GiftBox.OnClientEvent:Connect(Effects.unbox)
	ctx.Remotes.Piano.OnClientEvent:Connect(Effects.piano)
	ctx.Remotes.PlaySound.OnClientEvent:Connect(Effects.playSound)
	ctx.Remotes.Zap.OnClientEvent:Connect(function(from, to, hit)
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			Effects.zap(from, to, hit == true)
		end
	end)
	ctx.Remotes.Rocket.OnClientEvent:Connect(function(from, to, seconds, hit, shooter)
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			Effects.rocket(from, to, tonumber(seconds) or 0.5)
		elseif hit == true and type(shooter) == "string" and ctx.Offers and ctx.Offers.rocketHit then
			-- someone knocked him flat: everyone hears about it (and can get one)
			ctx.Offers.rocketHit(shooter)
		end
	end)
	ctx.Remotes.SprayFx.OnClientEvent:Connect(function(from, dir)
		if typeof(from) == "Vector3" and typeof(dir) == "Vector3" and dir.Magnitude > 0.1 then
			Effects.spray(from, dir.Unit)
		end
	end)
	ctx.Remotes.Throw.OnClientEvent:Connect(function(from, to, fuse)
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			Effects.firecracker(from, to, tonumber(fuse) or 1.4)
		end
	end)
	-- shoved off your feet: fall, slide back a little, get up
	ctx.Remotes.Knockdown.OnClientEvent:Connect(function(dir: Vector3)
		local char = game:GetService("Players").LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root or typeof(dir) ~= "Vector3" then
			return
		end
		hum:ChangeState(Enum.HumanoidStateType.FallingDown)
		root.AssemblyLinearVelocity = dir * 26 + Vector3.new(0, 10, 0)
		task.delay(1.2, function()
			if hum.Parent and hum:GetState() == Enum.HumanoidStateType.FallingDown then
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end)
	end)

	-- his footsteps through the floor: each step jolts the screen, harder the closer he is (and
	-- harder still when he's running). You can feel where he is before you see him.
	local curtis: Model? = nil
	local stepClock = 0
	local findClock = 0
	RunService.Heartbeat:Connect(function(dt)
		if not player:GetAttribute("InGame") then
			return
		end
		findClock -= dt
		if (not curtis or not curtis.Parent) and findClock <= 0 then
			findClock = 2
			curtis = workspace:FindFirstChild("Curtis", true) :: Model?
		end
		local root = curtis and curtis:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = workspace.CurrentCamera
		if not root or not cam then
			return
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		if speed < 2 then
			stepClock = 0
			return
		end
		local running = speed > 12
		stepClock += dt
		local interval = running and math.max(3.75 / speed, 0.18) or math.max(2.6 / speed, 0.3)
		if stepClock < interval then
			return
		end
		stepClock = 0
		local d = (root.Position - cam.CFrame.Position).Magnitude
		local k = math.clamp(1 - d / 45, 0, 1)
		if k > 0 then
			Effects.shake((running and 0.5 or 0.28) * k * k, 0.14)
		end
	end)

	RunService:BindToRenderStep("HomeAloneEffects", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local nerve = player:GetAttribute("Nerve") or 100
		local fear = 1 - nerve / 100
		local inGame = player:GetAttribute("InGame") == true
		if not inGame then
			fear = 0
		end
		setVignette(0.15 + fear * 0.45) -- (it used to close to 0.85: half a phone screen black at low nerve)
		grade.Saturation = -fear * 0.5
		grade.Contrast = fear * 0.15

		-- heartbeat below Heavy
		local heavy = ctx.Config.Nerve.Heavy
		if heartbeat then
			-- (v104: and whenever he's close, seen or not: Dread)
			local prox = ctx.Dread and ctx.Dread.proximity() or 0
			local want = inGame and (nerve < heavy or prox > 0.2)
			if want then
				heartbeat.Looped = true
				-- 96 bpm at the edge of panic, up to ~150 at the bottom (or with him right there)
				heartbeat.PlaybackSpeed = 1 + math.max(nerve < heavy and (1 - nerve / heavy) or 0, prox) * 0.6
				heartbeat.Volume = math.max(nerve < heavy and 0.25 + fear * 0.5 or 0, 0.15 + prox * 0.65)
				if not heartbeat.IsPlaying then
					heartbeat:Play()
				end
			elseif heartbeat.IsPlaying then
				heartbeat:Stop()
			end
		end

		-- tremor + shake
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local t = os.clock()
		local mag = 0
		-- (v166, a console player: "Mon écran bouge tout seul", my screen moves by itself) the fear tremor drifted the camera
		-- whenever nerve was low; now only near the bottom, and a fifth as much
		if inGame and nerve < heavy * 0.5 then
			mag += (1 - nerve / (heavy * 0.5)) * 0.05
		end
		if t < shakeUntil then
			mag += shakeMag * ((shakeUntil - t) / 0.6)
		else
			shakeMag = 0
		end
		if mag > 0.001 and (not ctx.Settings or ctx.Settings.shakeOn()) then
			local rx = math.noise(t * 7, 0, 0) * mag * 0.05
			local ry = math.noise(0, t * 7, 0) * mag * 0.05
			cam.CFrame = cam.CFrame * CFrame.Angles(rx, ry, 0)
		end
	end)
end

return Effects
