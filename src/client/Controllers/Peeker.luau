--[[
	Peeker (v188) — he looks at you round a corner (the owner: "Make it so like we see him rarely peeking at us from a turn and when we
	look at him he slowly goes away. And we can't see him after that"). It takes the place of the pop-up scares.

	The server (Director/Peeks) says when, a couple of times a night, and to whom; only that player sees him. This device finds the
	place, because it knows where you're looking: for up to `For` seconds it waits for a quiet moment and a corner in front of you, a
	little to the side (shared Corners). Then:

		out     he eases round the edge, his hat, half the white face, his candle's light on the wall
		look    he watches you. Not a sound but the floorboard he's standing on
		away    you've looked at him: a moment, and he draws back the way he came, slowly, his light with him. Two soft steps
		gone    he isn't there. Go and look: nobody

	If you never look he goes by himself, and the server may try again later. No hit, no shake, no scream.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Peeker = {}
local ctx
local player = Players.LocalPlayer

Peeker.OutTime = 1.5
Peeker.HoldTime = 0.7 -- how long he meets your eyes
Peeker.AwayTime = 2.3
Peeker.QuickTime = 0.8 -- (you're coming at him)
Peeker.QuickAt = 9 -- studs
Peeker.GiveUp = 9 -- nobody looked: he goes by himself
Peeker.LookAngle = 24 -- degrees off the middle of the picture that counts as looking at him
Peeker.LookFor = 0.35 -- for this long
Peeker.Lean = 1.45 -- studs his head leans out past his feet (SkinPose "Peek")
Peeker.Light = 1.5

local list: { any }? = nil
local token = 0
local showing: Model? = nil

local V = Vector3.new
-- (tests step the frames by hand)
Peeker._clock = os.clock
Peeker._frame = function(): number
	return RunService.RenderStepped:Wait()
end

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

local function eyeOf(): (Vector3?, Vector3?)
	local cam = workspace.CurrentCamera
	if not cam then
		return nil, nil
	end
	return cam.CFrame.Position, cam.CFrame.LookVector
end

-- what the rays go through: everyone's bodies, and him
local function rayParams(): RaycastParams
	local skip: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local real = ctx.Util.creature()
	if real then
		table.insert(skip, real)
	end
	local lamp = workspace:FindFirstChild("LocalFlashlight")
	if lamp then
		table.insert(skip, lamp)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	return params
end

-- a moment for it: nothing on the screen, nobody talking, you're standing free
local function calm(): boolean
	if player:GetAttribute("Hiding") or player:GetAttribute("Captured") or player:GetAttribute("Escaped") then
		return false
	end
	-- (v189: ctx.Pace; it asked Thoughts for it, which hasn't got one, so every peek of v188 died right here)
	if ctx.Pace.blocked() or ctx.Thoughts.isShowing() then
		return false
	end
	return not player:GetAttribute("PhoneOut")
end

local function floorUnder(params: RaycastParams): number?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local hit = workspace:Raycast(root.Position, V(0, -8, 0), params)
	return hit and hit.Position.Y or nil
end

-- nobody else is standing where he'd be (they wouldn't see him)
local function free(c: any): boolean
	for _, p in Players:GetPlayers() do
		local r = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and (r.Position - c.Hidden).Magnitude < 9 then
			return false
		end
	end
	return true
end

local function report(what: string)
	ctx.Remotes.Peeker:FireServer(what)
end

--[[
	The peek itself. `c`: the corner (Corners.pick), `duck`: how far he stoops. Returns "Seen" (you looked) or "Missed".
]]
function Peeker.play(c: any, duck: number, mine: number, params: RaycastParams): string
	local model = ctx.Prank and ctx.Prank.bodyCopy() or nil
	if not model then
		return "None"
	end
	local body = model:FindFirstChild("Body") :: BasePart
	local half = body.Size.Y / 2
	model.Name = "Peeker"
	local light: PointLight? = nil
	local flame = model:FindFirstChild("LFlame")
	if flame then
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 176, 96)
		l.Range = 15
		l.Brightness = 0
		l.Shadows = true
		l.Parent = flame
		light = l
	end
	-- (as the server's: a faint cold light on his face, or in the dark house there'd be nobody to see)
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("Prop") == "Head" then
			local at = Instance.new("Attachment")
			at.Position = V(0, 0, -2)
			at.Parent = d
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(226, 224, 232)
			l.Brightness, l.Range = 0.7, 6
			l.Parent = at
		end
	end
	local eye = eyeOf() :: Vector3
	local to = (c.Out - eye) * V(1, 0, 1)
	local right = V(-to.Z, 0, to.X).Unit
	local step = (c.Out - c.Hidden) * V(1, 0, 1)
	local side = right:Dot(step) >= 0 and 1 or -1 -- (as you see it: 1, he comes out to your right, which is his left)
	-- (his feet stay back by as much as he leans)
	local stand = c.Out - step.Unit * math.min(Peeker.Lean, step.Magnitude * 0.8)
	local seed = math.random() * 50
	local function pose(k: number, t: number)
		local at = eyeOf() or eye
		local lean = smooth((k - 0.25) / 0.75)
		local feet = c.Hidden:Lerp(stand, smooth(k / 0.8))
		local face = (at - feet) * V(1, 0, 1)
		model:PivotTo(CFrame.new(feet + V(0, half, 0)) * CFrame.Angles(0, math.atan2(-face.X, -face.Z), 0))
		ctx.Creature.poseCopy(model, "Peek", t, seed, { Lean = lean * side, Duck = duck })
		if light then
			light.Brightness = Peeker.Light * smooth(k * 1.4) * (1 + 0.12 * math.noise(t * 6.1, seed))
		end
	end
	local headUp = V(0, 8.3 - duck, 0)
	local function seen(cone: number): boolean
		local at, look = eyeOf()
		if not at or not look then
			return false
		end
		local face = c.Out + headUp
		local d = face - at
		return d.Unit:Dot(look) > math.cos(math.rad(cone)) and workspace:Raycast(at, d * 0.96, params) == nil
	end
	pose(0, 0)
	model.Parent = workspace
	showing = model
	ctx.Effects.playSound("Floorboard", c.Hidden + V(0, 1, 0), { Volume = 0.3, Caption = false })
	local t0, last = Peeker._clock(), Peeker._clock()
	local k, looked, state, since, result, span = 0, 0, "Out", t0, "Missed", Peeker.AwayTime
	while token == mine and model.Parent do
		Peeker._frame()
		local now = Peeker._clock()
		local dt = math.min(now - last, 0.1)
		last = now
		local at = eyeOf() or eye
		local near = ((c.Out - at) * V(1, 0, 1)).Magnitude
		looked = seen(Peeker.LookAngle) and looked + dt or 0
		if state == "Out" then
			k = math.min(1, k + dt / Peeker.OutTime)
			if k >= 1 then
				state, since = "Look", now
			end
		end
		if state ~= "Away" then
			local caught = looked >= Peeker.LookFor
			if near < Peeker.QuickAt then
				state, span = "Away", Peeker.QuickTime
				result = (caught or looked > 0) and "Seen" or result
			elseif caught and (state == "Look" or k > 0.75) then
				-- (you've found him: he looks back a moment)
				if result ~= "Seen" then
					result, since, state = "Seen", now, "Look"
				end
			end
			if state == "Look" and now - since > (result == "Seen" and Peeker.HoldTime or Peeker.GiveUp) then
				state = "Away"
			end
			if state == "Away" then
				since = now
				for i = 0, 1 do
					task.delay(span * (0.45 + 0.4 * i), function()
						ctx.Effects.playSound("Footstep", c.Hidden + V(0, 1, 0), { Volume = 0.3 - 0.1 * i, Pitch = 0.9, Caption = false })
					end)
				end
			end
		else
			if near < Peeker.QuickAt then
				span = math.min(span, Peeker.QuickTime)
			end
			k = k - dt / span
			if k <= 0 then
				break
			end
		end
		pose(math.max(k, 0), now - t0)
	end
	-- on along the wall, out of sight; and if you've come far enough round to see him even so, he goes with his light
	local walked = 0
	while token == mine and model.Parent and walked < 1 do
		local dt = Peeker._frame()
		walked += math.clamp(dt or 0.03, 0.005, 0.1) / 1.1
		local feet = c.Hidden:Lerp(c.Away, math.min(walked, 1))
		local go = (c.Away - c.Hidden) * V(1, 0, 1)
		local cf = CFrame.new(feet + V(0, half, 0))
		model:PivotTo(go.Magnitude > 0.2 and cf * CFrame.Angles(0, math.atan2(-go.X, -go.Z), 0) or cf * (model:GetPivot() - model:GetPivot().Position))
		if light then
			light.Brightness = 0
		end
		local at = eyeOf() or eye
		if workspace:Raycast(at, feet + V(0, 6, 0) - at, params) == nil then
			break
		end
	end
	model:Destroy()
	if showing == model then
		showing = nil
	end
	return result
end

local function watch(opts: any)
	token += 1
	local mine = token
	local till = os.clock() + (opts.For or 40)
	local Corners = ctx.Corners
	local still = 0
	while token == mine and os.clock() < till do
		task.wait(0.35)
		if token ~= mine then
			return
		end
		still = calm() and still + 1 or 0
		if still < 3 then
			continue
		end
		local params = rayParams()
		local eye, look = eyeOf()
		local floorY = floorUnder(params)
		if eye and look and floorY and list then
			local near = Corners.near(list, eye, floorY)
			local c, duck = Corners.pick(near, eye, look, floorY, params, { Ok = free })
			if c then
				-- (whatever goes wrong, he's never left standing there)
				local ok, got = pcall(Peeker.play, c, duck, mine, params)
				if not ok and showing then
					showing:Destroy()
					showing = nil
				end
				report(ok and got or "None")
				if not ok then
					error(got) -- (into the night log)
				end
				return
			end
		end
	end
	if token == mine then
		report("None")
	end
end

function Peeker.stop()
	token += 1
	if showing then
		showing:Destroy()
		showing = nil
	end
end

function Peeker.isShowing(): boolean
	return showing ~= nil
end

function Peeker.init(c)
	ctx = c
	ctx.Peeker = Peeker
end

function Peeker.start()
	-- (opts: { Corners = the house's (Corners.list), For = seconds }; nil: stop)
	ctx.Remotes.Peeker.OnClientEvent:Connect(function(opts)
		if type(opts) ~= "table" then
			Peeker.stop()
			return
		end
		if type(opts.Corners) == "table" then
			list = opts.Corners
		end
		watch(opts)
	end)
end

return Peeker
