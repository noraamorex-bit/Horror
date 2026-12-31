--[[
	PlayerStateService — authoritative per-player simulation.

	• movement intents (sprint / crouch) -> WalkSpeed, stamina
	• footstep noise from real velocity
	• nerve (composure) model
	• flashlight (server SpotLight on the head so others see it) + battery
	• cell signal
	• roles and starting items

	Replicated attributes on Player:
		InGame, Role, RoleName, Nerve, Stamina, Crouching, Sprinting, FlashlightOn, Battery,
		Signal, Hiding, Captured, Escaped, HoldingBreath, Winded (out of breath: no sprint until it recovers)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerState = {}
local ctx

local intents = {} -- player -> {Sprint, Crouch}
local stepClock = {} -- player -> seconds since last footstep noise
local seenIntruder = {} -- player -> bool (was visible last tick)
local rushUntil = {} -- player -> os.clock() an energy drink wears off
local spawnResolver = nil

function PlayerState.init(c)
	ctx = c
end

function PlayerState.setSpawnResolver(fn)
	spawnResolver = fn
end

-- The house is built big (13-stud ceilings, counters and cupboards at real proportions), so a
-- default-sized avatar feels like a child in it. Every character is scaled up to a grown-up's
-- height; already-tall avatars are left as they are.
local TARGET_HEIGHT = 5.6 -- (v169: 6.1; the owner: "Why is player so tall now")

-- how tall a character stands right now, feet to the top of the head, from its current parts (nil if it can't tell)
local function measure(char: Model, hum: Humanoid): (number?, number?)
	local root = hum.RootPart
	local head = char:FindFirstChild("Head")
	if not root or not head or not head:IsA("BasePart") then
		return nil, nil
	end
	local top = head.Position.Y + head.Size.Y / 2
	local bottom
	local lf, rf = char:FindFirstChild("LeftFoot"), char:FindFirstChild("RightFoot")
	if lf and rf and lf:IsA("BasePart") and rf:IsA("BasePart") then
		bottom = math.min(lf.Position.Y - lf.Size.Y / 2, rf.Position.Y - rf.Size.Y / 2)
	else
		bottom = root.Position.Y - root.Size.Y / 2 - hum.HipHeight
	end
	return top - bottom, root.Position.Y - bottom
end
PlayerState._measure = measure -- (tests)

local function normalizeHeight(player: Player, char: Model, hum: Humanoid)
	-- (v166, players: "wheres my hair and face bro??", "fix avatars items") wait for the whole avatar first: ScaleTo only scales
	-- what's there, so hair, a face or a head that arrived after it (a slow device: this used to give up after 6 s) stayed the
	-- old size, sunk inside the bigger body
	if not player:HasAppearanceLoaded() then
		local t0 = os.clock()
		while not player:HasAppearanceLoaded() and os.clock() - t0 < 30 and char.Parent do
			task.wait(0.2)
		end
		-- (the last accessories are parented a beat after the event)
		task.wait(0.3)
	end
	if player.Character ~= char or not char.Parent or not hum.RootPart then
		return
	end
	-- (v169, the owner: "Why is player so tall now": v166 measured with the Head part found at spawn; waiting for the avatar,
	-- that part could be swapped out or left where the character first stood, the height came out tiny and everyone got the
	-- most it allows, x1.4. Measured from the parts there now, and nothing outside a person's range is trusted.)
	local height, rootToFeet = measure(char, hum)
	if not height or height < 3.5 or height > 9 then
		return
	end
	local factor = math.clamp(TARGET_HEIGHT / height, 1, 1.2)
	if factor > 1.02 then
		pcall(function()
			-- scaling happens about the root, so the feet would sink into the floor: lift the
			-- character by the same amount first
			char:PivotTo(char:GetPivot() + Vector3.new(0, (rootToFeet :: number) * (factor - 1) + 0.05, 0))
			char:ScaleTo(char:GetScale() * factor)
		end)
	end
end
PlayerState._normalizeHeight = normalizeHeight -- (tests)

local function setupCharacter(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	local head = char:WaitForChild("Head") :: BasePart
	task.spawn(pcall, normalizeHeight, player, char, hum)
	hum.BreakJointsOnDeath = false
	hum.WalkSpeed = ctx.Config.Movement.Walk
	hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)

	local light = Instance.new("SpotLight")
	light.Name = "Flashlight"
	light.Range = ctx.Config.Flashlight.Range
	light.Angle = ctx.Config.Flashlight.Angle
	light.Brightness = ctx.Config.Flashlight.Brightness
	-- the colour you've unlocked by bringing friends (StatsService)
	local function tint()
		local c = player:GetAttribute("StatBeamColor")
		light.Color = typeof(c) == "Color3" and c or Color3.fromRGB(255, 244, 222)
	end
	tint()
	player:GetAttributeChangedSignal("StatBeamColor"):Connect(tint)
	-- no shadows: the head (and hats/hair) would block its own beam. The owner also gets a
	-- sharper local light that follows their camera (client Movement controller).
	light.Shadows = false
	light.Face = Enum.NormalId.Front
	light.Enabled = player:GetAttribute("FlashlightOn") == true
	-- the owning client tilts this attachment with the camera pitch
	local mount = Instance.new("Attachment")
	mount.Name = "FlashlightMount"
	mount.Position = Vector3.new(0.4, -0.2, -0.6)
	mount.Parent = head
	light.Parent = mount

	if spawnResolver then
		local cf = spawnResolver(player)
		if cf then
			task.defer(function()
				char:PivotTo(cf)
			end)
		end
	end
end

-- the taser in your right hand while it has shots left (everyone sees it: a yellow-and-black stun gun)

local function onPlayerAdded(player: Player)
	player:SetAttribute("Nerve", ctx.Config.Nerve.Max)
	player:SetAttribute("Stamina", ctx.Config.Movement.StaminaMax)
	player:SetAttribute("Battery", 100)
	player:SetAttribute("Signal", 0)
	intents[player] = { Sprint = false, Crouch = false }
	stepClock[player] = 0
	player.CharacterAdded:Connect(function(char)
		setupCharacter(player, char)
	end)
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
end

function PlayerState.resetPlayer(player: Player)
	rushUntil[player] = nil
	for _, attr in { "Rush", "Role", "RoleName", "Crouching", "Sprinting", "FlashlightOn", "Hiding", "Captured", "Escaped", "HoldingBreath", "Fate", "HideView", "Calling", "CallProgress", "SeesIntruder", "Breath", "StruggleProgress", "Dead", "WinTime", "NewBest", "Revives", "NightCounted", "AdminUsed", "NightVision", "NVLeft" } do
		player:SetAttribute(attr, nil)
	end
	-- (last night's coin boosts, clues read and the secret ending's state)
	for name in player:GetAttributes() do
		local pre = string.sub(name, 1, 6)
		if pre == "Boost_" or pre == "Finale" or string.sub(name, 1, 5) == "Clue_" then
			player:SetAttribute(name, nil)
		end
	end
	player:SetAttribute("Nerve", ctx.Config.Nerve.Max)
	player:SetAttribute("Stamina", ctx.Config.Movement.StaminaMax)
	player:SetAttribute("Battery", 100)
	intents[player] = { Sprint = false, Crouch = false }
	ctx.Inventory.clear(player)
end

function PlayerState.assignRoles(players: { Player })
	local roles = ctx.Story.Roles
	local shuffled = table.clone(players)
	ctx.Util.shuffle(shuffled)
	local chosen: { [Player]: any } = {}
	local taken: { [string]: boolean } = {}
	-- (a late arrival: the roles the others already have are taken)
	for _, other in ctx.Util.sessionPlayers() do
		local held = other:GetAttribute("Role")
		if held and not table.find(players, other) then
			taken[held] = true
		end
	end
	-- the "pick your role" pass: whoever picked one (on the vote screen) gets it, if it's free
	for _, p in shuffled do
		local want = p:GetAttribute("Pass_ChooseRole") and p:GetAttribute("WantRole")
		if want then
			for _, role in roles do
				if role.Id == want and not taken[role.Id] then
					chosen[p] = role
					taken[role.Id] = true
					break
				end
			end
		end
	end
	-- everyone else, in turn, from what's left
	local i = 0
	for _, p in shuffled do
		if not chosen[p] then
			local role
			for _ = 1, #roles do
				i += 1
				local r = roles[((i - 1) % #roles) + 1]
				if not taken[r.Id] then
					role = r
					break
				end
			end
			role = role or roles[((i - 1) % #roles) + 1]
			chosen[p] = role
			taken[role.Id] = true
		end
	end
	for _, p in shuffled do
		local role = chosen[p]
		p:SetAttribute("Role", role.Id)
		p:SetAttribute("RoleName", role.Name)
		for item, n in role.Items do
			ctx.Inventory.give(p, item, n)
		end
		-- who you are and what you start with (it used to be a name and nothing else)
		if role.Start then
			-- (v188: short, and once the first thought has been read: it came 3 s in, two sentences and a manual)
			task.delay(12, function()
				if p.Parent and p:GetAttribute("Role") == role.Id and p:GetAttribute("InGame") then
					ctx.Remotes.Notify:FireClient(p, "You're " .. string.split(role.Name, " ")[1] .. ". You've got " .. role.Start .. ".", "info")
				end
			end)
		end
		-- the rocket launcher pass: 2 rockets a night (and any "Rocket (tonight)" bought when it couldn't be used)
		local rockets = (p:GetAttribute("Pass_Rocket") and ctx.Config.Rocket.Charges or 0)
		if ctx.Stats and ctx.Stats.spendRocketCredits then
			rockets += ctx.Stats.spendRocketCredits(p)
		end
		if rockets > 0 then
			ctx.Inventory.give(p, "Rocket", rockets)
			task.delay(55, function()
				if p.Parent and ctx.Inventory.has(p, "Rocket") and ctx.Director and ctx.Director.thinkOnce then
					ctx.Director.thinkOnce(p, "Item_Rocket", ctx.Story.Thoughts.Items.Rocket)
				end
			end)
		end
		-- (v161) a rolled Legendary's nights, and weapon rolls saved for this night
		if ctx.Weapons then
			ctx.Weapons.nightStart(p)
		end
		-- the taser pass (it was pepper spray: whoever bought that has the taser now): 3 shots a night
		if p:GetAttribute("Pass_PepperSpray") then
			ctx.Inventory.give(p, "Taser", ctx.Config.Taser.Charges)
			-- (a reminder it's there, once the night's first lines are out of the way)
			task.delay(40, function()
				if p.Parent and ctx.Inventory.has(p, "Taser") and ctx.Director and ctx.Director.thinkOnce then
					ctx.Director.thinkOnce(p, "Item_Taser", ctx.Story.Thoughts.Items.Taser)
				end
			end)
		end
		-- the Night Vision pass (v108): the goggles, with the night's charge
		if p:GetAttribute("Pass_NightVision") then
			p:SetAttribute("NVLeft", ctx.Config.NightVision.Seconds)
			p:SetAttribute("NightVision", nil)
			if not ctx.Inventory.has(p, "NightVision") then
				ctx.Inventory.give(p, "NightVision", 1)
			end
		end
		-- the head start pass: a flashlight in your pocket from the first minute, and a can of pepper spray
		if p:GetAttribute("Pass_HeadStart") then
			if not ctx.Inventory.has(p, "Flashlight") then
				ctx.Inventory.give(p, "Flashlight", 1)
			end
			ctx.Inventory.give(p, "PepperSpray", 1)
		end
		-- gear bought with coins in the lobby (one of each, used up)
		if ctx.Economy then
			ctx.Economy.applyLoadout(p)
		end
	end
end

-- the Night Vision pass (v108): on while there's charge left (NVLeft seconds a night, drained in
-- slowTick); the client draws it (NightVision attribute: client Gear)
function PlayerState.setNightVision(player: Player, on: boolean): boolean
	if on then
		if (tonumber(player:GetAttribute("NVLeft")) or 0) <= 0 then
			ctx.Audio.caption("The goggles are out of charge until tomorrow night.", nil, nil, { player })
			return false
		end
		player:SetAttribute("NightVision", true)
	else
		player:SetAttribute("NightVision", nil)
	end
	return true
end

-- how far a footstep carries (the Silent Steps pass, v108: half as far)
function PlayerState.stepRadius(player: Player, crouch: boolean, sprint: boolean, role: string?): number
	local N = ctx.Config.Noise
	local radius = crouch and N.Crouch or (sprint and (role == "Runner" and N.RunnerSprint or N.Sprint) or N.Walk)
	if player:GetAttribute("Pass_Silent") then
		radius *= 0.5
	end
	return radius
end

-- the goggles' charge runs down while they're on, and they die at 0
function PlayerState.drainNightVision(player: Player, dt: number)
	if not player:GetAttribute("NightVision") then
		return
	end
	local left = math.max(0, (tonumber(player:GetAttribute("NVLeft")) or 0) - dt)
	player:SetAttribute("NVLeft", left)
	if left <= 0 then
		player:SetAttribute("NightVision", nil)
		ctx.Audio.caption("The goggles die. Out of charge until tomorrow night.", nil, nil, { player })
	end
end

-- Morgan's energy drink: a few seconds of sprinting that never tires you, a little faster
function PlayerState.drink(player: Player): boolean
	if not ctx.Inventory.take(player, "EnergyDrink") then
		return false
	end
	local E = ctx.Config.EnergyDrink
	if ctx.Interaction and ctx.Interaction.act then
		ctx.Interaction.act(player, "Drink")
	end
	rushUntil[player] = os.clock() + E.Time
	player:SetAttribute("Rush", true)
	player:SetAttribute("Stamina", ctx.Config.Movement.StaminaMax)
	local root = ctx.Util.getRoot(player)
	if root then
		ctx.Audio.playAt("Gulp", root.Position, { Caption = false })
	end
	local left = ctx.Inventory.count(player, "EnergyDrink")
	ctx.Audio.caption("Energy drink! Sprint." .. (left > 0 and (" (" .. left .. " left)") or ""), nil, nil, { player })
	if ctx.Journey then
		ctx.Journey.event(player, "Drink")
	end
	return true
end

-- Casey's firecrackers: thrown where you look; a moment later the bang, and he goes to see
-- (Intruder: a firecracker even pulls him off a hiding spot he's listening at)
function PlayerState.throwFirecracker(player: Player, aim: Vector3): Vector3?
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not head or not ctx.Inventory.take(player, "Firecracker") then
		return nil
	end
	local F = ctx.Config.Firecracker
	local from = head.Position + aim * 1.5
	-- (thrown a little upward; it lands where it hits, or falls to the floor at the end of its flight)
	local dir = (aim + Vector3.new(0, 0.18, 0)).Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char :: Instance }
	local hit = workspace:Raycast(from, dir * F.Range, params)
	local land = hit and (hit.Position + hit.Normal * 0.4) or (from + dir * F.Range)
	local down = workspace:Raycast(land, Vector3.new(0, -40, 0), params)
	if down then
		land = down.Position + Vector3.new(0, 0.25, 0)
	end
	ctx.Remotes.Throw:FireAllClients(from, land, F.Fuse)
	ctx.Audio.playAt("Matches", from, { Caption = false })
	local left = ctx.Inventory.count(player, "Firecracker")
	ctx.Audio.caption("Firecracker thrown." .. (left > 0 and (" (" .. left .. " left)") or ""), nil, nil, { player })
	task.delay(F.Fuse, function()
		ctx.Audio.playAt("Firecracker", land, { CaptionText = "[Firecrackers! A string of loud bangs]", CaptionRange = 120 })
		ctx.Noise.emit(land, F.Noise, "Firecracker", nil)
	end)
	if ctx.Journey then
		ctx.Journey.event(player, "Firecracker")
	end
	return land
end

function PlayerState.addNerve(player: Player, delta: number)
	local n = player:GetAttribute("Nerve") or 100
	player:SetAttribute("Nerve", math.clamp(n + delta, 0, ctx.Config.Nerve.Max))
end

function PlayerState.scareNear(position: Vector3, radius: number, amount: number)
	for _, p in ctx.Util.activePlayers() do
		local root = ctx.Util.getRoot(p)
		if root and (root.Position - position).Magnitude <= radius then
			PlayerState.addNerve(p, -amount)
		end
	end
end

function PlayerState.isLit(player: Player): boolean
	if player:GetAttribute("FlashlightOn") then
		return true
	end
	local root = ctx.Util.getRoot(player)
	return root ~= nil and ctx.Power.isLit(root.Position)
end

function PlayerState.setFlashlight(player: Player, on: boolean)
	player:SetAttribute("FlashlightOn", on or nil)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local light = head and head:FindFirstChild("Flashlight", true)
	if light then
		(light :: SpotLight).Enabled = on
	end
end

-- Freeze / unfreeze movement (hiding, captured, cutscenes)
-- Place a character at a spot authored for a default-height body (root 3 studs above the
-- floor): taller (scaled-up) characters are raised so their feet land on the floor, not in it.
function PlayerState.placeStanding(player: Player, cf: CFrame)
	local char = player.Character
	if not char then
		return
	end
	local hum = ctx.Util.getHumanoid(player)
	local root = ctx.Util.getRoot(player)
	local rootHeight = (root and hum) and (root.Size.Y / 2 + hum.HipHeight) or 3
	char:PivotTo(cf + Vector3.new(0, math.max(0, rootHeight - 3), 0))
end

function PlayerState.setFrozen(player: Player, frozen: boolean)
	local hum = ctx.Util.getHumanoid(player)
	local root = ctx.Util.getRoot(player)
	if hum then
		hum.WalkSpeed = frozen and 0 or ctx.Config.Movement.Walk
		hum.JumpPower = frozen and 0 or 32
	end
	if root then
		root.Anchored = frozen
	end
end

-- neighbours within FriendRadius (active players only)
function PlayerState.friendsNear(player: Player, radius: number?): number
	local root = ctx.Util.getRoot(player)
	if not root then
		return 0
	end
	local r = radius or ctx.Config.Nerve.FriendRadius
	local count = 0
	for _, other in ctx.Util.activePlayers() do
		if other ~= player then
			local oroot = ctx.Util.getRoot(other)
			if oroot and (oroot.Position - root.Position).Magnitude <= r then
				count += 1
			end
		end
	end
	return count
end

local function computeSignal(pos: Vector3): number
	-- The Route 9 tower is down. One flickering bar at the upstairs bathroom window,
	-- two bars far out at the end of the driveway.
	local room = ctx.Rooms.find(pos)
	-- (v154, AtticRun) the booster in the attic was the bathroom window's bar: unplugged, nothing anywhere; plugged
	-- back in, full bars up in the attic
	if workspace:GetAttribute("SignalDead") then
		return 0
	end
	if workspace:GetAttribute("BoosterOn") and ctx.Rooms.floorOf(pos) == "Attic" then
		return 3
	end
	if room and room.Name == "HallBath" and pos.X > 33 then
		return 1
	end
	if not room and pos.Z < -62 then
		return 2
	end
	return 0
end

PlayerState._signal = computeSignal -- (tests)

local accumulator = 0
local slowAccumulator = 0

local function tick(dt: number)
	local M = ctx.Config.Movement
	for _, player in ctx.Util.sessionPlayers() do
		local hum = ctx.Util.getHumanoid(player)
		local root = ctx.Util.getRoot(player)
		if not hum or not root then
			continue
		end
		if player:GetAttribute("Captured") or player:GetAttribute("Hiding") or player:GetAttribute("Escaped") or root.Anchored then
			continue
		end
		local intent = intents[player] or {}
		local stamina = player:GetAttribute("Stamina") or M.StaminaMax
		local moving = root.AssemblyLinearVelocity.Magnitude > 1.5 and hum.MoveDirection.Magnitude > 0.1
		local crouch = intent.Crouch == true
		-- (winded: out of breath until it's back to WindedRecover)
		local winded = player:GetAttribute("Winded") == true
		if winded and stamina >= (M.WindedRecover or 35) then
			winded = false
			player:SetAttribute("Winded", nil)
		end
		local sprint = intent.Sprint == true and not crouch and moving and stamina > 1 and not winded
		local role = player:GetAttribute("Role")
		local nerve = player:GetAttribute("Nerve") or 100

		local rush = (rushUntil[player] or 0) > os.clock()
		if not rush and player:GetAttribute("Rush") then
			player:SetAttribute("Rush", nil)
		end
		if rush then
			-- (an energy drink: no tiring at all for a few seconds)
			stamina = M.StaminaMax
		elseif sprint then
			local drain = M.StaminaDrain * (role == "Runner" and M.RunnerDrainMultiplier or 1)
			-- (the marathon pass: much slower)
			if player:GetAttribute("Pass_Marathon") or player:GetAttribute("Boost_Energy") then
				drain *= 0.6
			end
			if nerve < ctx.Config.Nerve.Panic then
				drain *= 1.4
			end
			stamina = math.max(0, stamina - drain * dt)
			if stamina <= 0 and not (rushUntil[player] and rushUntil[player] > os.clock()) then
				player:SetAttribute("Winded", true)
				ctx.Audio.playFor(player, "GaspDeep")
			end
		else
			-- (the marathon pass: you get your breath back twice as fast too)
			local regen = M.StaminaRegen * (player:GetAttribute("Pass_Marathon") and 2 or 1)
			stamina = math.min(M.StaminaMax, stamina + regen * dt * (moving and 0.6 or 1))
		end
		player:SetAttribute("Stamina", stamina)
		player:SetAttribute("Crouching", crouch or nil)
		player:SetAttribute("Sprinting", sprint or nil)

		hum.WalkSpeed = crouch and M.Crouch or (sprint and (rush and ctx.Config.EnergyDrink.Sprint or M.Sprint) or M.Walk)

		-- footstep noise
		stepClock[player] = (stepClock[player] or 0) + dt
		if moving and stepClock[player] >= 0.4 then
			stepClock[player] = 0
			ctx.Noise.emit(root.Position, PlayerState.stepRadius(player, crouch, sprint, role), "Footsteps", player)
		end
	end
end

local function slowTick(dt: number)
	local N = ctx.Config.Nerve
	local act = ctx.Director and ctx.Director.getAct() or "Lobby"
	local tense = act ~= "Lobby" and act ~= "Evening"
	for _, player in ctx.Util.sessionPlayers() do
		local root = ctx.Util.getRoot(player)
		if not root then
			continue
		end

		PlayerState.drainNightVision(player, dt)

		-- flashlight battery
		if player:GetAttribute("FlashlightOn") then
			-- (the long-life battery pass: it never runs down)
			local life = ctx.Config.Flashlight.BatterySeconds * (player:GetAttribute("Pass_Battery") and math.huge or 1)
			-- (hard nights: the batteries are older)
			if workspace:GetAttribute("Difficulty") == "Hard" then
				life *= ctx.Config.Difficulty.Hard.BatteryMultiplier
			end
			local b = (player:GetAttribute("Battery") or 0) - dt * (100 / life)
			player:SetAttribute("Battery", math.max(0, b))
			if b <= 0 then
				PlayerState.setFlashlight(player, false)
				ctx.Audio.caption("The flashlight dies.", nil, nil, { player })
			end
		end

		player:SetAttribute("Signal", computeSignal(root.Position))

		if player:GetAttribute("Escaped") then
			continue
		end

		-- nerve
		local delta = 0
		local friends = PlayerState.friendsNear(player)
		local lit = PlayerState.isLit(player)
		-- (the dark alone wears you down, but only so far: below DarkFloor it takes seeing him or
		-- having him close. Logs: players alone in the dark hit 0 three minutes into the hunt,
		-- with a black screen, a pounding heart and breathing he could hear, and quit there)
		if tense and friends == 0 and (player:GetAttribute("Nerve") or 100) > (N.DarkFloor or 0) then
			delta -= (lit or player:GetAttribute("FlashlightOn")) and N.AloneDrain or N.AloneDarkDrain
		end
		if friends > 0 then
			delta += N.NearFriendsRegen
		end
		if lit then
			delta += N.LitRegen
		end
		if player:GetAttribute("Captured") then
			delta -= 0.3
		end

		-- seeing the intruder
		local sees = ctx.Intruder and ctx.Intruder.isVisibleTo(player) or false
		if sees then
			if not seenIntruder[player] then
				PlayerState.addNerve(player, -N.SeeIntruder)
				ctx.Remotes.Shake:FireClient(player, 0.25, 0.6)
				if ctx.Director then
					ctx.Director.onSighting(player)
				end
			end
			delta -= N.SeeIntruderDrain
		end
		seenIntruder[player] = sees
		player:SetAttribute("SeesIntruder", sees or nil)
		-- him being close, even unseen (outside your hiding spot, behind the wall): your heart
		-- starts pounding
		local ip = ctx.Intruder and ctx.Intruder.position()
		local myRoot = ctx.Util.getRoot(player)
		if ip and myRoot and math.abs(ip.Y - myRoot.Position.Y) < 8 then
			local d = (ip - myRoot.Position).Magnitude
			if d < N.NearIntruderRadius then
				delta -= N.NearIntruderDrain * (1 - d / N.NearIntruderRadius) * 2
			end
		end

		PlayerState.addNerve(player, delta * dt)

		-- panicked breathing is audible
		local nerve = player:GetAttribute("Nerve") or 100
		if nerve < N.Heavy and not player:GetAttribute("HoldingBreath") then
			ctx.Noise.emit(root.Position, N.Heavy - nerve > 20 and ctx.Config.Noise.Breathing * 1.5 or ctx.Config.Noise.Breathing, "Breathing", player)
		end
	end
end

function PlayerState.start()
	for _, p in Players:GetPlayers() do
		onPlayerAdded(p)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(p)
		intents[p] = nil
		stepClock[p] = nil
		seenIntruder[p] = nil
		rushUntil[p] = nil
	end)

	-- wedged somewhere: back to the nearest open spot on your floor (not while hidden or tied up).
	-- (v160, a player: "I get stuck") the nearest walkable spot on his own survey first (a step or two off whatever
	-- holds you, on your floor); the old patrol nodes only if the survey isn't ready, and never with him close: the
	-- button used to move you to the nearest node, a room away, a free escape from a chase. Logged (Unstuck, the room).
	local lastUnstuck = {}
	local NavGrid = nil
	pcall(function()
		NavGrid = require(script.Parent.Parent.Intruder.NavGrid)
	end)
	ctx.Remotes.Unstuck.OnServerEvent:Connect(function(player)
		if not player:GetAttribute("InGame") or player:GetAttribute("Hiding") or player:GetAttribute("Captured") or player:GetAttribute("Escaped")
			or player:GetAttribute("Dead") then
			return
		end
		if os.clock() - (lastUnstuck[player] or 0) < 15 then
			ctx.Remotes.Notify:FireClient(player, "Give it a moment and try again.", "info")
			return
		end
		local root = ctx.Util.getRoot(player)
		if not root then
			return
		end
		local here = root.Position
		local hisPos = ctx.Intruder and ctx.Intruder.position and ctx.Intruder.position()
		if hisPos and (hisPos - here).Magnitude < 18 and ctx.Intruder.isHunting and ctx.Intruder.isHunting() then
			ctx.Remotes.Notify:FireClient(player, "Not now. He's right there.", "danger")
			return
		end
		lastUnstuck[player] = os.clock()
		local feet = here - Vector3.new(0, 3, 0)
		local target: Vector3? = nil
		if NavGrid and NavGrid.ready() then
			local g = NavGrid.nearest(feet, 10)
			target = g and (g + Vector3.new(0, 2.5, 0)) -- (the survey's points are on the floor; the patrol nodes 3 up)
		end
		if not target then
			local bestD = math.huge
			for _, n in ctx.Layout.Nodes do
				local d = (n.Pos - here).Magnitude + math.abs(n.Pos.Y - here.Y) * 2
				if d > 2 and d < bestD then
					target, bestD = n.Pos, d
				end
			end
		end
		if target then
			ctx.Util.unseat(player)
			PlayerState.placeStanding(player, CFrame.new(target + Vector3.new(0, 0.5, 0)) * (root.CFrame - root.Position))
			if ctx.Journey and ctx.Journey.event then
				local room = ctx.Rooms and ctx.Rooms.find(here)
				ctx.Journey.event(player, "Unstuck", room and room.Name or "?")
			end
		end
	end)

	ctx.Remotes.Movement.OnServerEvent:Connect(function(player, intent)
		if typeof(intent) ~= "table" then
			return
		end
		intents[player] = { Sprint = intent.Sprint == true, Crouch = intent.Crouch == true }
	end)

	ctx.Remotes.Flashlight.OnServerEvent:Connect(function(player)
		if not player:GetAttribute("InGame") or player:GetAttribute("Captured") then
			return
		end
		if not ctx.Inventory.has(player, "Flashlight") then
			ctx.Director.think(player, "I don't have a flashlight. There's one on the mudroom shelf, and one in the den drawer.")
			return
		end
		if (player:GetAttribute("Battery") or 0) <= 0 then
			ctx.Audio.caption("Click. Click. The batteries are dead.", nil, nil, { player })
			return
		end
		PlayerState.setFlashlight(player, not player:GetAttribute("FlashlightOn"))
	end)

	ctx.Remotes.UseItem.OnServerEvent:Connect(function(player, item, aim)
		if typeof(item) ~= "string" or not player:GetAttribute("InGame") then
			return
		end
		if player:GetAttribute("Captured") or player:GetAttribute("Hiding") then
			return
		end
		local aimed = typeof(aim) == "Vector3" and aim.Magnitude > 0.5 and aim.Magnitude < 2
		if item == "Flashlight" and ctx.Inventory.has(player, "Flashlight") then
			-- (in your hand: click switches it off and on)
			if (player:GetAttribute("Battery") or 0) <= 0 then
				ctx.Audio.caption("Click. Click. The batteries are dead.", nil, nil, { player })
			else
				PlayerState.setFlashlight(player, not player:GetAttribute("FlashlightOn"))
			end
		elseif item == "PepperSpray" and ctx.Inventory.has(player, "PepperSpray") then
			ctx.Intruder.onPepperSpray(player, aimed and aim.Unit or nil)
		elseif item == "Taser" and ctx.Inventory.has(player, "Taser") and aimed then
			ctx.Intruder.onTaser(player, aim.Unit)
		elseif item == "Rocket" and ctx.Inventory.has(player, "Rocket") and aimed then
			ctx.Intruder.onRocket(player, aim.Unit)
		elseif item == "EnergyDrink" and ctx.Inventory.has(player, "EnergyDrink") then
			PlayerState.drink(player)
		elseif item == "Firecracker" and ctx.Inventory.has(player, "Firecracker") and aimed then
			PlayerState.throwFirecracker(player, aim.Unit)
		elseif item == "NightVision" and ctx.Inventory.has(player, "NightVision") then
			PlayerState.setNightVision(player, not player:GetAttribute("NightVision"))
		elseif ctx.Weapons and ctx.Weapons.isWeapon(item) and ctx.Inventory.has(player, item) then
			ctx.Weapons.use(player, item, aimed and aim.Unit or nil)
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		slowAccumulator += dt
		if accumulator >= 0.1 then
			tick(accumulator)
			accumulator = 0
		end
		if slowAccumulator >= 0.5 then
			slowTick(slowAccumulator)
			slowAccumulator = 0
		end
	end)
end

return PlayerState
