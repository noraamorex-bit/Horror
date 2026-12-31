--[[
	Atmosphere — the storm, on the client: rain volumes around (never inside) the house,
	rain/wind loops that muffle indoors, and lightning with delayed thunder.
]]

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Atmosphere = {}
local ctx

local rainSound: Sound?
local rainWindow: Sound?
local windSound: Sound?
local muffle: EqualizerSoundEffect
local flash: ColorCorrectionEffect

-- rain volumes: {x0, x1, z0, z1} (the house footprint and Mrs. Okafor's house are left out)
local VOLUMES = {
	{ -150, 180, -150, -32 },
	{ -150, 180, 32, 110 },
	{ -150, -42, -32, 32 },
	{ 68, 93, -32, 32 },
	{ 132, 180, -32, 32 },
	{ 93, 132, 2, 32 },
}

-- the lobby sits at z ~400, far from the house: rain over all of it
local LOBBY_VOLUMES = {
	{ -130, 130, 270, 530 },
}

-- (v172) the winter event: the storm is snow. Flakes fall in a box that follows the camera outdoors, and in a few
-- narrow ones along the house's sides, so there's snow past the windows from indoors (never in a room: the box is off then)
local snow = false
local flurry: ParticleEmitter? = nil
local flurryPart: BasePart? = nil
local BESIDE = {
	{ -52, 80, -62, -41 }, -- the front yard, past the porch
	{ -52, 80, 41, 58 },
	{ -72, -56, -40, 40 }, -- (further off this side: the wind carries it back towards the wall)
	{ 77, 90, -40, 40 },
}

local function flakes(size: Vector3, cf: CFrame, rate: number, fall: number): (BasePart, ParticleEmitter)
	local p = Instance.new("Part")
	p.Name = "Snow"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(236, 241, 250))
	e.LightEmission = 0.25
	e.LightInfluence = 0.55
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.05), NumberSequenceKeypoint.new(0.92, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new(0.3, 0.26)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Speed = NumberRange.new(8.5, 12.5)
	e.Lifetime = NumberRange.new(fall / 12.5, fall / 9)
	e.SpreadAngle = Vector2.new(16, 16)
	e.Acceleration = Vector3.new(0.9, 0, 0.5) -- (a wind across the street)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rate = rate
	e.Parent = p
	return p, e
end

local function buildSnow()
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local density = phone and 0.45 or 1
	local folder = Instance.new("Folder")
	folder.Name = "ClientRain"
	folder.Parent = workspace
	local p, e = flakes(Vector3.new(96, 1, 96), CFrame.new(0, 60, 0), 330 * density, 30)
	p.Parent = folder
	flurryPart, flurry = p, e
	if ctx.Mode ~= "Lobby" then
		for _, v in BESIDE do
			local q = flakes(Vector3.new(v[2] - v[1], 1, v[4] - v[3]), CFrame.new((v[1] + v[2]) / 2, 32, (v[3] + v[4]) / 2), math.clamp((v[2] - v[1]) * (v[4] - v[3]) / 24, 30, 110) * density, 31)
			q.Parent = folder
		end
	end
end
Atmosphere._snow = function()
	return snow, flurryPart, flurry
end

local function buildRain()
	if snow then
		buildSnow()
		return
	end
	-- phones get a lighter storm
	local density = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and 0.45 or 1
	local folder = Instance.new("Folder")
	folder.Name = "ClientRain"
	folder.Parent = workspace
	for _, v in (ctx.Mode == "Lobby" and LOBBY_VOLUMES or VOLUMES) do
		local sizeX, sizeZ = v[2] - v[1], v[4] - v[3]
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(sizeX, 1, sizeZ)
		p.CFrame = CFrame.new((v[1] + v[2]) / 2, 60, (v[3] + v[4]) / 2)
		p.Parent = folder
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(170, 185, 205))
		e.LightEmission = 0.1
		e.LightInfluence = 0.6
		e.Transparency = NumberSequence.new(0.55)
		e.Size = NumberSequence.new(0.18)
		e.Squash = NumberSequence.new(3)
		e.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Speed = NumberRange.new(95, 110)
		e.Lifetime = NumberRange.new(0.6, 0.65)
		e.SpreadAngle = Vector2.new(4, 4)
		e.Rate = math.clamp(sizeX * sizeZ / 18, 150, 900) * density
		e.Parent = p
	end
end

-- the lighting the flash returns to (whatever the server set for this mode)
local base = { Ambient = nil :: Color3?, Brightness = 0.4 }

local THUNDER = { "Thunder", "Thunder2", "Thunder3" }

local function thunder(delay: number, intensity: number)
	task.delay(delay, function()
		-- a close crack, loud; the bigger the flash the louder it is
		local s = ctx.Effects.localSound(THUNDER[math.random(1, #THUNDER)])
		if s then
			local inside = ctx.Rooms.isInside(workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or Vector3.zero)
			s.Volume = math.clamp(0.7 + intensity * 0.6, 0.8, 1.8) * (inside and 0.75 or 1)
			s.PlaybackSpeed = 0.9 + math.random() * 0.2
			s:Play()
			game:GetService("Debris"):AddItem(s, 14)
		end
		if ctx.HUD then
			ctx.HUD.caption("[Thunder]")
		end
	end)
end

-- ground mist: big, faint smoke puffs drifting low around the camera when outdoors
local mist: ParticleEmitter
local mistPart: BasePart
local splashPart: Part
local splash: ParticleEmitter
local splashParams = RaycastParams.new()
splashParams.FilterType = Enum.RaycastFilterType.Exclude

local function buildMist()
	mistPart = Instance.new("Part")
	mistPart.Name = "ClientMist"
	mistPart.Anchored = true
	mistPart.CanCollide = false
	mistPart.CanQuery = false
	mistPart.CanTouch = false
	mistPart.Transparency = 1
	mistPart.Size = Vector3.new(140, 1, 140)
	mistPart.Parent = workspace
	mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(Color3.fromRGB(150, 158, 172))
	mist.LightEmission = 0
	mist.LightInfluence = 0.4
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.82),
		NumberSequenceKeypoint.new(0.7, 0.85),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Size = NumberSequence.new(18, 26)
	mist.Lifetime = NumberRange.new(10, 14)
	mist.Speed = NumberRange.new(0.5, 1.5)
	mist.SpreadAngle = Vector2.new(180, 10)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Rotation = NumberRange.new(0, 360)
	mist.RotSpeed = NumberRange.new(-4, 4)
	mist.Rate = UserInputService.TouchEnabled and 5 or 9
	mist.Parent = mistPart

	-- raindrops splashing on the ground around you (placed on the ground under the camera)
	splashPart = Instance.new("Part")
	splashPart.Name = "ClientSplashes"
	splashPart.Anchored = true
	splashPart.CanCollide = false
	splashPart.CanQuery = false
	splashPart.CanTouch = false
	splashPart.Transparency = 1
	splashPart.Size = Vector3.new(50, 0.2, 50)
	splashPart.Parent = workspace
	splash = Instance.new("ParticleEmitter")
	splash.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	splash.Color = ColorSequence.new(Color3.fromRGB(200, 212, 228))
	splash.LightInfluence = 0.7
	splash.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	splash.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.05) })
	splash.Lifetime = NumberRange.new(0.15, 0.25)
	splash.Speed = NumberRange.new(2, 4)
	splash.SpreadAngle = Vector2.new(60, 60)
	splash.Acceleration = Vector3.new(0, -30, 0)
	splash.EmissionDirection = Enum.NormalId.Top
	splash.Rate = UserInputService.TouchEnabled and 70 or 160
	splash.Parent = splashPart
	if snow then
		splash.Rate = 0 -- (snow doesn't splash)
	end
end

function Atmosphere.lightning(intensity: number, thunderDelay: number)
	if intensity <= 0 then
		return
	end
	task.spawn(function()
		for _ = 1, math.random(1, 3) do
			flash.Brightness = 0.35 * intensity
			if ctx.Moonlight then
				ctx.Moonlight.flash(intensity) -- (v185: it comes in through the windows, with their bars)
			end
			Lighting.OutdoorAmbient = Color3.fromRGB(190, 200, 230)
			Lighting.Brightness = base.Brightness * 4
			task.wait(0.05 + math.random() * 0.06)
			flash.Brightness = 0.05
			Lighting.OutdoorAmbient = base.Ambient :: Color3
			Lighting.Brightness = base.Brightness
			task.wait(0.06 + math.random() * 0.12)
		end
		ctx.UI.tween(flash, 0.8, { Brightness = 0 })
	end)
	thunder(thunderDelay, intensity)
end

function Atmosphere.init(c)
	ctx = c
	ctx.Atmosphere = Atmosphere
end

-- a thinner storm for a slow device (once)
local lightened = false
function Atmosphere.lighten()
	if lightened then
		return
	end
	lightened = true
	local rain = workspace:FindFirstChild("ClientRain")
	for _, e in rain and rain:GetDescendants() or {} do
		if e:IsA("ParticleEmitter") then
			e.Rate *= 0.35
		end
	end
	if mist then
		mist.Rate = math.min(mist.Rate, 3)
	end
	if splash then
		splash.Rate *= 0.3
	end
end

function Atmosphere.start()
	local okW, W = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Winter"))
	end)
	snow = okW and W.live(workspace:GetServerTimeNow()) or false
	buildRain()
	buildMist()
	-- (v107) a slow device (client Movement sets LowPerf): a thinner storm
	local player = game:GetService("Players").LocalPlayer
	player:GetAttributeChangedSignal("LowPerf"):Connect(function()
		if player:GetAttribute("LowPerf") then
			Atmosphere.lighten()
		end
	end)
	flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "Lightning"
	flash.Parent = Lighting
	-- Inside the lit house everything turns warm and golden (the storm outside stays cold and
	-- blue). The warmth drains away in the basement, the attic, and when the power dies.
	local warmth = Instance.new("ColorCorrectionEffect")
	warmth.Name = "Warmth"
	warmth.Parent = Lighting
	local baseAmbient = Lighting.Ambient
	local WARM_AMBIENT = Color3.fromRGB(31, 24, 19) -- (v174: a little less fill, so the lamps make pools)
	-- (v102, the owner: after the blackout "we can't see him": the dark house is moonlit now, a
	-- cold blue you can find your way and see him by; your flashlight still matters)
	local OUTAGE_AMBIENT = Color3.fromRGB(70, 76, 100)
	local warmOn: string? = nil
	-- soft piano while the evening is still just an evening: indoors, first act, lights on
	-- (no chase or tension music: it slammed in whenever he chased anyone nearby, even a friend in
	-- another room. His footsteps, breathing and your heartbeat carry the hunt.)
	-- the house settling: a creak somewhere nearby every so often once things start going wrong
	local nextCreak = os.clock() + 30
	local piano = ctx.Effects.localSound("CozyPiano")
	local pianoVol = 0
	if piano then
		piano.Volume = 0
		piano:Play()
	end
	base.Ambient = Lighting.OutdoorAmbient
	base.Brightness = Lighting.Brightness

	local group = Instance.new("SoundGroup")
	group.Name = "Weather"
	group.Parent = SoundService
	muffle = Instance.new("EqualizerSoundEffect")
	muffle.HighGain = 0
	muffle.MidGain = 0
	muffle.LowGain = 0
	muffle.Parent = group
	rainSound = ctx.Effects.localSound("Rain")
	rainWindow = ctx.Effects.localSound("RainWindow")
	windSound = ctx.Effects.localSound("Wind")
	for _, s in { rainSound, rainWindow, windSound } do
		if s then
			s.Looped = true
			s.SoundGroup = group
			s:Play()
		end
	end

	ctx.Remotes.Lightning.OnClientEvent:Connect(Atmosphere.lightning)
	-- the lobby has no director: the storm runs itself there (with a music box in the rain)
	if ctx.Mode == "Lobby" then
		local music = ctx.Effects.localSound("LobbyMusic")
		if music then
			music:Play()
		end
		task.spawn(function()
			task.wait(6)
			while true do
				Atmosphere.lightning(0.6 + math.random() * 0.6, 0.6 + math.random() * 2.4)
				task.wait(22 + math.random() * 30)
			end
		end)
	end

	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local inside = ctx.Mode ~= "Lobby" and ctx.Rooms.isInside(cam.CFrame.Position)
		-- indoors the storm is muffled, but you still hear it drumming on the windows
		muffle.HighGain = inside and -14 or 0
		muffle.MidGain = inside and -5 or 0
		if rainSound then
			rainSound.Volume = snow and 0 or ctx.Sounds.volume("Rain", inside and 0.45 or 0.85)
		end
		if rainWindow then
			rainWindow.Volume = snow and 0 or ctx.Sounds.volume("RainWindow", inside and 0.55 or 0)
		end
		if windSound then
			windSound.Volume = ctx.Sounds.volume("Wind", snow and (inside and 0.24 or 0.5) or (inside and 0.1 or 0.25))
		end
		-- the snow falls around whoever's looking; indoors it only falls past the windows
		if flurryPart and flurry then
			local at = cam.CFrame.Position + cam.CFrame.LookVector * Vector3.new(26, 0, 26)
			flurryPart.CFrame = CFrame.new(at.X, cam.CFrame.Position.Y + 20, at.Z)
			flurry.Enabled = not inside
		end
		-- warm indoors (ground floor and upstairs) while the lights are on
		local floor = inside and ctx.Rooms.floorOf(cam.CFrame.Position)
		local cozy = inside and workspace:GetAttribute("Power") ~= false and (floor == "Ground" or floor == "Upstairs")
		local outage = inside and workspace:GetAttribute("Power") == false
		local mood = cozy and "warm" or (outage and "outage" or "cold")
		if mood ~= warmOn then
			warmOn = mood
			ctx.UI.tween(warmth, 1.2, cozy and {
				-- (v174: a film grade: amber light, deep shadows, colours held back a little)
				-- (v185: a touch more of it)
				TintColor = Color3.fromRGB(255, 231, 202),
				Saturation = 0.18,
				Contrast = 0.15,
				Brightness = 0.03,
			} or {
				-- (the dark house, and outside: cold and drained, the shadows a little deeper)
				TintColor = Color3.fromRGB(224, 234, 255),
				Saturation = -0.12,
				-- (v186: 0.07 outside pushed the night sky and the street to plain black)
				Contrast = outage and 0.03 or -0.07, -- (v187: outside it undoes the grade's contrast, which crushed the night sky to black)
				Brightness = outage and 0.05 or 0.02,
			})
			ctx.UI.tween(Lighting, 1.2, { Ambient = cozy and WARM_AMBIENT or (outage and OUTAGE_AMBIENT or baseAmbient) })
		end
		local act = workspace:GetAttribute("Act")
		if inside and (act == "SmallThings" or act == "SomeoneElse" or act == "Guest") and os.clock() > nextCreak then
			nextCreak = os.clock() + 20 + math.random() * 30
			local a = math.random() * math.pi * 2
			local r = 12 + math.random() * 16
			local p = cam.CFrame.Position + Vector3.new(math.cos(a) * r, (math.random() < 0.4) and 9 or -2, math.sin(a) * r)
			local pick = math.random()
			local name = pick < 0.4 and "Floorboard" or (pick < 0.55 and "HatchCreak" or (pick < 0.8 and "HouseCreak1" or "HouseCreak2"))
			ctx.Effects.playSound(name, p, { Caption = false, Volume = 0.3 + math.random() * 0.25 })
		end
		if piano then
			local want = (cozy and workspace:GetAttribute("Act") == "Evening" and not workspace:GetAttribute("Delivery")) and 0.22 or 0
			pianoVol += math.clamp(want - pianoVol, -0.03, 0.02)
			piano.Volume = pianoVol
		end
		-- the ground mist follows the camera outdoors only
		mistPart.CFrame = CFrame.new(cam.CFrame.Position.X, (inside and -500 or cam.CFrame.Position.Y - 4), cam.CFrame.Position.Z)
		mist.Enabled = not inside
		-- splashes on whatever ground is under the camera
		if splash then
			local ignore: { Instance } = { splashPart, mistPart }
			local character = game:GetService("Players").LocalPlayer.Character
			if character then
				table.insert(ignore, character)
			end
			splashParams.FilterDescendantsInstances = ignore
			local hit = if inside then nil else workspace:Raycast(cam.CFrame.Position, Vector3.new(0, -120, 0), splashParams)
			splash.Enabled = hit ~= nil
			if hit then
				splashPart.CFrame = CFrame.new(cam.CFrame.Position.X, hit.Position.Y + 0.15, cam.CFrame.Position.Z)
			end
		end
	end)
end

return Atmosphere
