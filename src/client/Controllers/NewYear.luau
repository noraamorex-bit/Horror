--[[
	NewYear — midnight on New Year's Eve (v183, Economy.NewYear: 29 Dec to 4 Jan, then nothing).
	In the house the night runs up to midnight (Director.clockMinutes) and the blackout comes on the last second of the
	countdown (CutsceneService.lightsOut sends Count, client Cutscene draws it with NewYear.count). From then on
	(workspace.Midnight) the neighbours' fireworks go off outside: a burst over the street, its colour through every window
	and across the dark rooms for a moment, and whoever's standing in them. The first half minute is thick with them, then
	one every so often: enough to see by, not enough to feel safe. In the lobby they go off over the roofs all evening.
	All on the device: no two players see the same sky, and nothing in the night depends on it.
]]

local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local NewYear = {}
local ctx
local Cat
local flash: ColorCorrectionEffect?
local token = 0

local COLORS = {
	Color3.fromRGB(255, 196, 96), -- gold
	Color3.fromRGB(255, 84, 72), -- red
	Color3.fromRGB(110, 236, 150), -- green
	Color3.fromRGB(120, 190, 255), -- blue
	Color3.fromRGB(255, 240, 220), -- white
}

function NewYear.live(): boolean
	return Cat ~= nil and Cat.newYearLive(workspace:GetServerTimeNow())
end

-- one burst at `at`: a ball of sparks that hangs and falls, and its light
local function burst(at: Vector3, color: Color3, size: number)
	local p = Instance.new("Part")
	p.Name = "Firework"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.new(at)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.15, color),
		ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(0, 0, 0), 0.4)),
	})
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.6 * size), NumberSequenceKeypoint.new(1, 0.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.4, 2.4)
	e.Speed = NumberRange.new(26 * size, 34 * size)
	e.Drag = 1.6
	e.Acceleration = Vector3.new(0, -9, 0)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = p
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 60
	light.Brightness = 6
	light.Shadows = false
	light.Parent = p
	p.Parent = workspace
	local slow = UserInputService.TouchEnabled or game:GetService("Players").LocalPlayer:GetAttribute("LowPerf") == true
	-- (a frame later: an emitter made this instant can miss its first Emit)
	task.delay(0.05, function()
		if e.Parent then
			e:Emit(slow and 45 or 110)
		end
	end)
	ctx.UI.tween(light, 1.2, { Brightness = 0 })
	Debris:AddItem(p, 4)
end

-- its light in the rooms: the picture lifts in its colour and falls back (over the lightning's, never instead of it)
local function glow(color: Color3, k: number)
	local f = flash
	if not f then
		return
	end
	f.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.55 * k)
	f.Brightness = 0.16 * k
	ctx.UI.tween(f, 1.1, { TintColor = Color3.new(1, 1, 1), Brightness = 0 })
end

-- one firework somewhere above the roofs round the camera (`big`: closer, brighter)
function NewYear.launch(big: boolean?)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	-- (half of them where you're looking, or nobody would ever see one)
	local look = cam.CFrame.LookVector
	local ang = math.random() < 0.5 and math.atan2(look.Z, look.X) + (math.random() - 0.5) * 1.1 or math.random() * math.pi * 2
	local r = big and 95 + math.random() * 35 or 120 + math.random() * 50
	local ground = ctx.Mode == "Lobby" and cam.CFrame.Position.Y or 4
	local at = Vector3.new(cam.CFrame.Position.X + math.cos(ang) * r, ground + 55 + math.random() * 35, cam.CFrame.Position.Z + math.sin(ang) * r)
	local color = COLORS[math.random(1, #COLORS)]
	burst(at, color, big and 1.25 or 0.9)
	local lobby = ctx.Mode == "Lobby"
	glow(color, lobby and 0.25 or (big and 1 or 0.75))
	-- (sound's slower than light)
	task.delay(0.25 + math.random() * 0.2, function()
		local s = ctx.Effects.localSound("FireworkBoom")
		if s then
			s.Volume = ctx.Sounds.volume("FireworkBoom", (lobby and 0.16 or (big and 0.45 or 0.3)))
			s.PlaybackSpeed = 0.85 + math.random() * 0.25
			local group = SoundService:FindFirstChild("Weather") -- (muffled indoors with the storm)
			if group and group:IsA("SoundGroup") then
				s.SoundGroup = group
			end
			s:Play()
			Debris:AddItem(s, 6)
		end
	end)
end

-- midnight: the sky over the street goes off, then a burst every now and then until the night's over
function NewYear.midnight()
	token += 1
	local mine = token
	local t0 = os.clock()
	task.spawn(function()
		while mine == token and workspace:GetAttribute("Midnight") and not workspace:GetAttribute("EndingActive") do
			local open = os.clock() - t0 < 14
			NewYear.launch(open)
			task.wait(open and 0.5 + math.random() * 1.1 or 7 + math.random() * 9)
		end
	end)
end

-- the countdown over the cutscene: the big number, a tick each, and at nought the year (`zero` s from now)
function NewYear.count(zero: number, alive: () -> boolean)
	local UI = ctx.UI
	local label = UI.label({
		Name = "Countdown",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.new(0.9, 0, 0, 130),
		Text = "",
		Font = UI.Font.Title,
		TextSize = 110,
		ZIndex = 32,
		Parent = UI.Top,
	})
	task.spawn(function()
		local t0 = os.clock()
		for n = math.min(5, math.floor(zero)), 1, -1 do
			local wait = zero - n - (os.clock() - t0)
			if wait > 0 then
				task.wait(wait)
			end
			if not alive() then
				break
			end
			label.Text = tostring(n)
			label.TextSize = 130
			UI.tween(label, 0.25, { TextSize = 110 })
			local s = ctx.Effects.localSound("ClockTick")
			if s then
				s.Looped = false
				s.Volume = 0.8
				s:Play()
				Debris:AddItem(s, 2)
			end
		end
		task.wait(math.max(0, zero - (os.clock() - t0)))
		if alive() then
			label.Text = "HAPPY NEW YEAR"
			label.TextSize = 54
			UI.tween(label, 1.3, { TextTransparency = 1 })
			task.wait(1.4)
		end
		label:Destroy()
	end)
	return label
end

function NewYear.init(c)
	ctx = c
	ctx.NewYear = NewYear
	Cat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Economy"))
end

function NewYear.start()
	if not NewYear.live() then
		return
	end
	local f = Instance.new("ColorCorrectionEffect")
	f.Name = "Fireworks"
	f.Parent = Lighting
	flash = f
	if ctx.Mode == "Lobby" then
		task.spawn(function()
			task.wait(5)
			while NewYear.live() do
				NewYear.launch(false)
				task.wait(5 + math.random() * 7)
			end
		end)
		return
	end
	workspace:GetAttributeChangedSignal("Midnight"):Connect(function()
		if workspace:GetAttribute("Midnight") then
			NewYear.midnight()
		else
			token += 1
		end
	end)
	if workspace:GetAttribute("Midnight") then
		NewYear.midnight()
	end
end

return NewYear
