--[[
	EscapeService — every way out of the night, plus the police response.

	Routes: landline (after splicing the cut line), cell call (PhoneService), the neighbor,
	the car (keys + garage door), breaking a window. Help called -> police timer -> ending.
]]

local TweenService = game:GetService("TweenService")

local Items = require(script.Parent.Parent.World.Items)

local Escape = {}
local ctx

local state = {}

local function freshState()
	return {
		HelpCalled = false,
		HelpMethod = nil,
		HelpCaller = nil,
		PoliceETA = nil,
		LineCut = false,
		LineRepaired = false,
		Landline = nil, -- {Part, Prompt, Ringing, RingSound, Call}
		GarageOpen = false,
		GarageDoor = nil,
		Car = nil,
		Nest = nil,
		KeyHook = nil,
		Knocking = false,
		PoliceArrived = false,
		FinalRun = false,
	}
end

function Escape.init(c)
	ctx = c
	state = freshState()
end

function Escape.reset()
	state = freshState()
	workspace:SetAttribute("PoliceETA", nil)
	workspace:SetAttribute("HelpMethod", nil)
	workspace:SetAttribute("FinalRunEnd", nil)
end

function Escape.helpCalled(): boolean
	return state.HelpCalled
end

function Escape.helpMethod(): string?
	return state.HelpMethod
end

function Escape.helpCaller(): Player?
	return state.HelpCaller
end

local function say(lines, position: Vector3?, range: number?, only, gap: number?)
	for _, line in lines do
		ctx.Audio.caption(line, position, range or 25, only)
		task.wait(gap or 2.6)
	end
end

---------------------------------------------------------------------------
-- Help / police
---------------------------------------------------------------------------
function Escape.callForHelp(method: string, player: Player?)
	if state.HelpCalled then
		return
	end
	state.HelpCalled = true
	state.HelpMethod = method
	state.HelpCaller = player
	if ctx.Journey then
		ctx.Journey.team("Help:" .. method)
	end
	local H = ctx.Config.Help
	local eta = (method == "Car" and H.CarResponse) or (method == "Neighbor" and H.NeighborResponse)
		or (method == "Okafor" and (H.OkaforResponse or H.PhoneResponse)) or H.PhoneResponse
	local hard = ctx.Config.Difficulty and ctx.Config.Difficulty.Hard
	if workspace:GetAttribute("Difficulty") == "Hard" and hard and hard.PoliceMultiplier then
		eta = math.floor(eta * hard.PoliceMultiplier + 0.5)
	end
	-- (and never before the night's minimum length: Config.MinNight, unless it skipped to the blackout)
	eta = math.max(eta, Escape.untilMinNight())
	state.PoliceETA = os.clock() + eta
	workspace:SetAttribute("PoliceETA", workspace:GetServerTimeNow() + eta)
	workspace:SetAttribute("HelpMethod", method)

	-- the way out that worked is done; the other routes (and the search) simply stop mattering
	local used = { Landline = { "Call911", "Phone" }, Cell = { "Call911", "Phone", "Booster" }, Neighbor = { "Neighbor" }, Car = { "Car" }, Okafor = {} }
	for _, id in used[method] or { "Call911" } do
		ctx.Objectives.complete(id)
	end
	for _, id in { "Call911", "Phone", "Neighbor", "Car", "Attic", "Investigate", "Booster" } do
		ctx.Objectives.dismiss(id)
	end
	-- (the objective change and the police countdown on screen say it; no third message)
	ctx.Objectives.add("Survive")
	ctx.Director.logTruthRaw("Help was called (" .. method .. ").")
	if ctx.Intruder then
		ctx.Intruder.onHelpCalled(player)
	end
	-- he heard the call: the caller is told to hide, and (Normal) gets a moment to do it
	if player and (method == "Cell" or method == "Landline") then
		-- (for the death card's tip, if he gets them in the next half minute)
		player:SetAttribute("JustCalled", true)
		task.delay(30, function()
			player:SetAttribute("JustCalled", nil)
		end)
		local grace = if workspace:GetAttribute("Difficulty") == "Hard" then (H.CallerGraceHard or 0) else (H.CallerGrace or 0)
		-- (everyone at the window with the caller, not just the caller: v104 logs, 23 of 45 captures
		-- were in that bathroom 5-35 s after the call, mostly friends caught in the open)
		local here = ctx.Util.getRoot(player)
		for _, p in ctx.Util.activePlayers() do
			local r = ctx.Util.getRoot(p)
			if p == player or (here and r and (r.Position - here.Position).Magnitude < 14) then
				if grace > 0 and ctx.Intruder and ctx.Intruder.spare then
					ctx.Intruder.spare(p, grace)
				end
				-- (v157: not from up in the attic, where he's on the ladder or already up: AtticRun says it)
				local r2 = ctx.Util.getRoot(p)
				local upHere = r2 and ctx.Rooms.floorOf(r2.Position) == "Attic"
				if ctx.Director and ctx.Director.think and not upHere then
					ctx.Director.think(p, "He heard that. He's coming. HIDE. NOW. The shower, the cupboard, anywhere.|hide")
				end
			end
		end
	end

	local night = state
	task.delay(eta, function()
		-- a new night may have started since (the timer belongs to this one)
		if state == night then
			Escape.policeArrive()
		end
	end)
end

-- owner admin panel: the police are nearly here
function Escape.adminPoliceSoon(seconds: number)
	if not state.HelpCalled then
		return false
	end
	state.PoliceETA = os.clock() + seconds
	workspace:SetAttribute("PoliceETA", workspace:GetServerTimeNow() + seconds)
	local night = state
	task.delay(seconds, function()
		if state == night then
			Escape.policeArrive()
		end
	end)
	return true
end

function Escape.policeArrive()
	if state.PoliceArrived or ctx.Ending.isOver() or (state :: any).Suspended then
		return
	end
	state.PoliceArrived = true
	local world = ctx.World.folder()
	-- (v178: a real cruiser, World/Props PoliceCar; it was four boxes. Our own sedan in black if that can't load.) It drives in along +x
	local Kit = require(script.Parent.Parent.World.Kit)
	local Drive = require(script.Parent.Parent.World.Drive)
	local CF, V = CFrame.new, Vector3.new
	local model, body = Kit.sedan(world, CFrame.lookAt(V(-220, 0.45, Drive.Lane), V(-219, 0.45, Drive.Lane)), Color3.fromRGB(22, 22, 26), "PoliceCar")
	model.Name = "PoliceCar"
	local lights = {}
	for i, col in { Color3.fromRGB(255, 30, 30), Color3.fromRGB(40, 80, 255) } do
		local lamp = Kit.box(model, i == 1 and "RedLamp" or "BlueLamp", CF(), V(1.62, 0.46, 0.66), col, Kit.M.Neon)
		lamp:SetAttribute("PropKeep", true)
		local glow = Instance.new("PointLight")
		glow.Color = col
		glow.Range = 45
		glow.Brightness = 6
		glow.Parent = lamp
		lights[i] = { Lamp = lamp, Glow = glow, X = i == 1 and -0.82 or 0.82, Color = col }
	end
	-- the blue one sweeps the front of the house, too (the house is on its right)
	local blue = Instance.new("SpotLight")
	blue.Color = Color3.fromRGB(40, 80, 255)
	blue.Range = 55
	blue.Brightness = 8
	blue.Angle = 120
	blue.Face = Enum.NormalId.Right
	blue.Parent = body
	-- (the lamps sit on the roof of whichever car it is)
	local function seat()
		local at = model:GetAttribute("PropSwapped") and CF(0, 2.45, 1.16) or CF(0, 3.1, 0.6)
		for _, l in lights do
			l.Lamp.CFrame = model:GetPivot() * at * CF(l.X, 0, 0)
		end
	end
	seat()
	model:GetAttributeChangedSignal("PropSwapped"):Connect(seat)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Headlight" then
			local beam = Instance.new("SpotLight")
			beam.Face = Enum.NormalId.Front
			beam.Range = 50
			beam.Angle = 50
			beam.Brightness = 3
			beam.Color = Color3.fromRGB(255, 244, 224)
			beam.Parent = d
		end
	end
	local siren = ctx.Audio.loopOn("Siren", body)
	ctx.Audio.playAt("SirenApproach", ctx.Layout.Outside.PoliceStop + Vector3.new(-60, 6, 0), { Duration = 60 })
	task.spawn(function()
		local on = 1
		while model.Parent do
			on = 3 - on
			for i, l in lights do
				l.Glow.Enabled = i == on
				l.Lamp.Color = i == on and l.Color or l.Color:Lerp(Color3.new(0, 0, 0), 0.8)
				l.Lamp.Material = i == on and Enum.Material.Neon or Enum.Material.SmoothPlastic
			end
			blue.Enabled = on == 2
			task.wait(0.35)
		end
	end)
	ctx.Remotes.Notify:FireAllClients(require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Winter")).text("Red and blue light, through the rain."), "objective")
	local stop = ctx.Layout.Outside.PoliceStop
	local target = V(stop.X, 2.5, stop.Z)
	Drive.go(model, -220, stop.X, stop, 7, Enum.EasingDirection.Out)
	if siren then
		siren.RollOffMaxDistance = 600
	end
	task.wait(7)
	-- doors, a radio, flashlights up the driveway
	ctx.Audio.playAt("CarDoor", target)
	task.delay(0.4, function()
		ctx.Audio.playAt("CarDoor", target, { Caption = false, Pitch = 0.95 })
	end)
	ctx.Audio.playAt("PoliceRadio", target)
	task.wait(1)

	local kind
	local anyFree = false
	for _, p in ctx.Util.sessionPlayers() do
		-- (still alive, even zip-tied: the police find them)
		if p:GetAttribute("Escaped") or not p:GetAttribute("Dead") then
			anyFree = true
		end
	end
	if ctx.Intruder and ctx.Intruder.getState() == "Trapped" then
		kind = "LockedIn"
	elseif not anyFree then
		-- they got here too late: nobody left alive in the house
		kind = "GotAway"
	elseif state.HelpMethod == "Car" then
		kind = "Taillights"
	elseif state.HelpMethod == "Neighbor" then
		kind = "NextDoor"
	elseif state.HelpMethod == "Dawn" then
		kind = "Dawn"
	else
		kind = "Sirens"
	end
	-- (v125) the police at the front don't end it for whoever's still inside: get out the door
	if kind == "Sirens" and #ctx.Util.activePlayers() > 0 and ctx.Intruder and ctx.Intruder.isHunting() then
		Escape.finalRun()
		return
	end
	ctx.Ending.trigger(kind)
end

-- (v125, a player: "you can literally just hide and wait 2 mins and you've won") the police are out
-- front. The front door opens, everyone still inside has Config.Help.FinalRun seconds to get out of
-- it while he goes for the nearest of them, hiding or not (Intruder.finalRun). Out on the porch is
-- out. Then the police come in: whoever's still alive in there (even zip-tied) is found.
local function outFront(door, p: Vector3): boolean
	local rel = p - door.Position
	-- (the front door is in the z = -30 wall and opens onto the porch, toward -z)
	return rel.Z < -1.5 and rel.Z > -26 and math.abs(rel.X) < 12 and rel.Y < 6 and rel.Y > -6
end

function Escape.finalRun()
	if state.FinalRun then
		return
	end
	state.FinalRun = true
	local night = state
	local H = ctx.Config.Help
	local secs = if workspace:GetAttribute("Difficulty") == "Hard" then (H.FinalRunHard or 35) else (H.FinalRun or 45)
	workspace:SetAttribute("PoliceETA", nil)
	-- (v126) the cutscene first: the house in red and blue, the door swinging open, him screaming inside
	local frontDoor = ctx.Doors.get("FrontDoor")
	if frontDoor and ctx.Cutscene and ctx.Cutscene.policeHere and not ctx.Cutscene.isPlaying() then
		local head = ctx.Intruder and ctx.Intruder.getHead and ctx.Intruder.getHead()
		local model = ctx.Intruder and ctx.Intruder.getModel and ctx.Intruder.getModel()
		local t = ctx.Cutscene.policeHere(frontDoor.Position, head and head.Position or nil, model)
		if t > 0 then
			task.delay(0.9, function()
				ctx.Doors.setLocked(frontDoor, false)
				ctx.Doors.open(frontDoor, "Police", true)
			end)
			task.wait(t)
			if state ~= night or ctx.Ending.isOver() or (state :: any).Suspended then
				return
			end
		end
	end
	workspace:SetAttribute("FinalRunEnd", workspace:GetServerTimeNow() + secs)
	local door = ctx.Doors.get("FrontDoor")
	if door then
		ctx.Doors.setLocked(door, false)
		ctx.Doors.open(door, "Police", true)
	end
	ctx.Objectives.complete("Survive")
	ctx.Objectives.add("GetOut")
	-- (v157: one message, not the banner and a thought saying the same thing)
	ctx.Remotes.Notify:FireAllClients(ctx.Story.Hunt.FinalNotice, "danger")
	ctx.Director.logTruthRaw("The police pulled up. He went for whoever was still inside.")
	if ctx.Journey then
		ctx.Journey.team("FinalRun")
	end
	ctx.Intruder.finalRun(secs, H.FinalRunGrace or 3)
	task.spawn(function()
		local endAt = os.clock() + secs
		while state == night and not ctx.Ending.isOver() and not (state :: any).Suspended do
			local inside = 0
			for _, p in ctx.Util.activePlayers() do
				local r = ctx.Util.getRoot(p)
				if door and r and not p:GetAttribute("Hiding") and outFront(door, r.Position) then
					if ctx.Journey then
						ctx.Journey.event(p, "OutFront")
					end
					ctx.Director.think(p, ctx.Story.Hunt.FinalOut)
					Escape.markEscaped(p, "FrontDoor")
				else
					inside += 1
				end
			end
			if inside == 0 or os.clock() >= endAt then
				break
			end
			task.wait(0.2)
		end
		if state ~= night or ctx.Ending.isOver() or (state :: any).Suspended then
			return
		end
		workspace:SetAttribute("FinalRunEnd", nil)
		-- (v157, the owner: "At the end we must escape through the front door") anyone free and still inside when it runs out, he
		-- takes (the tied-up are still found alive by the police)
		local taken = false
		for _, p in ctx.Util.activePlayers() do
			if not p:GetAttribute("Escaped") and not p:GetAttribute("Captured") and not p:GetAttribute("Dead") then
				p:SetAttribute("CaughtHow", "FinalRun")
				if ctx.Capture and ctx.Capture.kill(p) then
					taken = true
				end
			end
		end
		if taken then
			task.wait(2.6) -- (the jumpscare and the cut to black first)
			if state ~= night or ctx.Ending.isOver() then
				return
			end
		end
		local anyOut = false
		for _, p in ctx.Util.sessionPlayers() do
			if p:GetAttribute("Escaped") or (p:GetAttribute("Captured") and not p:GetAttribute("Dead")) then
				anyOut = true
			end
		end
		ctx.Ending.trigger(anyOut and "Sirens" or "GotAway")
	end)
end

function Escape.isFinalRun(): boolean
	return state.FinalRun == true
end

-- The hard-cap ending
-- the secret ending holds the police and the dawn (FinaleService decides how it ends)
function Escape.suspend(on: boolean)
	(state :: any).Suspended = on or nil
end

-- nobody got help out in time: the neighbour saw the van and called the police herself
function Escape.okaforCalls()
	if state.HelpCalled or (state :: any).Suspended or ctx.Ending.isOver() then
		return
	end
	ctx.Remotes.Notify:FireAllClients("Mrs. Okafor saw a van behind the house. She called the police. Hold on.", "info")
	Escape.callForHelp("Okafor", nil)
end

function Escape.dawn()
	if state.HelpCalled or (state :: any).Suspended then
		return
	end
	state.HelpCalled = true
	state.HelpMethod = "Dawn"
	task.spawn(Escape.policeArrive)
end

---------------------------------------------------------------------------
-- Escaping players are moved to a safe spot, held there, and watch the others (client Spectate)
---------------------------------------------------------------------------
function Escape.markEscaped(player: Player, where: string)
	if player:GetAttribute("Escaped") then
		return
	end
	if ctx.Hiding.spotOf(player) then
		ctx.Hiding.exit(player, true)
	end
	player:SetAttribute("Escaped", where)
	-- a win: how long it took goes on the fastest-wins board
	if ctx.Director and ctx.Director.elapsedSeconds then
		local t = math.floor(ctx.Director.elapsedSeconds())
		player:SetAttribute("WinTime", t)
		if ctx.Stats and ctx.Stats.recordWin(player, t) then
			player:SetAttribute("NewBest", true)
		end
	end
	ctx.PlayerState.setFlashlight(player, false)
	ctx.Remotes.Fade:FireClient(player, true, 0.8)
	task.delay(1, function()
		local char = player.Character
		if char then
			-- (somewhere out of the way, held still: the camera is with the friends still inside)
			ctx.PlayerState.setFrozen(player, false)
			ctx.PlayerState.placeStanding(player, CFrame.new(ctx.Layout.Outside.NeighborSafe + Vector3.new(math.random(-3, 3), 0, math.random(-2, 2))))
			task.wait()
			ctx.PlayerState.setFrozen(player, true)
		end
		ctx.Remotes.Fade:FireClient(player, false, 1.5)
		ctx.Audio.caption("You're out. You're safe. The others aren't.", nil, nil, { player })
	end)
	if ctx.Director then
		ctx.Director.checkAllCaptured()
	end
	if ctx.Ending.playerDone then
		ctx.Ending.playerDone(player, "Escaped", where)
	end
end

-- the family car (the Taillights cutscene follows it down the street)
function Escape.carModel(): Model?
	local car = (state :: any).Car
	return car and car.Model or nil
end

---------------------------------------------------------------------------
-- Landline + junction box
---------------------------------------------------------------------------
function Escape.setupLandline(part: BasePart)
	local line = { Part = part, Ringing = nil }
	state.Landline = line
	line.Prompt = ctx.Interaction.prompt(part, {
		Action = "Pick up",
		Object = "Kitchen phone",
		Distance = 6,
	}, function(player)
		Escape.useLandline(player)
	end)
	Escape.refreshLandline()
end

function Escape.refreshLandline()
	local line = state.Landline
	if not line then
		return
	end
	local act = ctx.Director and ctx.Director.getAct() or "Lobby"
	if line.Ringing then
		line.Prompt.ActionText = "Answer"
		line.Prompt.HoldDuration = 0
	elseif act == "Evening" and not ctx.Objectives.isDone("OrderPizza") then
		line.Prompt.ActionText = "Order pizza"
		line.Prompt.HoldDuration = 0.5
	elseif (act == "SomeoneElse" or act == "Guest") and state.LineRepaired and not state.HelpCalled then
		line.Prompt.ActionText = "Call 911"
		line.Prompt.HoldDuration = ctx.Config.Help.LandlineCallDuration
	else
		line.Prompt.ActionText = "Pick up"
		line.Prompt.HoldDuration = 0
	end
end

function Escape.ringLandline(callId: string, onAnswered)
	local line = state.Landline
	if not line or line.Ringing then
		return
	end
	line.Ringing = callId
	line.OnAnswered = onAnswered
	line.RingSound = ctx.Audio.loopOn("PhoneRing", line.Part)
	ctx.Noise.emit(line.Part.Position, 60, "Phone")
	Escape.refreshLandline()
	-- stop ringing after a while
	task.delay(25, function()
		if line.Ringing == callId then
			line.Ringing = nil
			if line.RingSound then
				line.RingSound:Destroy()
			end
			Escape.refreshLandline()
		end
	end)
end

function Escape.useLandline(player: Player)
	local line = state.Landline
	local pos = line.Part.Position
	if line.Ringing then
		local callId = line.Ringing
		line.Ringing = nil
		if line.RingSound then
			line.RingSound:Destroy()
		end
		Escape.refreshLandline()
		if line.OnAnswered then
			task.spawn(line.OnAnswered, player)
		end
		say(ctx.Story.Calls[callId] or {}, pos, 20)
		return
	end
	local act = ctx.Director.getAct()
	if act == "Evening" and not ctx.Objectives.isDone("OrderPizza") then
		if not ctx.Objectives.isStepDone("OrderPizza", "Menu") then
			ctx.Director.think(player, "I don't know Tony's number by heart. Mom keeps the menu on the fridge.")
			return
		end
		ctx.Audio.playAt("DialTone", pos, { Caption = false })
		ctx.Objectives.complete("OrderPizza")
		Escape.refreshLandline()
		say(ctx.Story.Calls.OrderPizza, pos, 20)
		return
	end
	if state.LineCut and not state.LineRepaired then
		say(ctx.Story.Calls.Dead, pos, 12, { player })
		if act ~= "Evening" and act ~= "SmallThings" then
			ctx.Director.logTruth("LineCut")
		end
		return
	end
	if (act == "SomeoneElse" or act == "Guest") and not state.HelpCalled then
		ctx.Noise.emit(pos, ctx.Config.Noise.PhoneCall, "Voice", player)
		task.spawn(say, ctx.Story.Calls.Dispatch, pos, 20, nil, 2.2)
		Escape.callForHelp("Landline", player)
		Escape.refreshLandline()
		return
	end
	ctx.Audio.playAt("DialTone", pos, { Caption = false })
	ctx.Audio.caption("(Dial tone. Nobody to call.)", nil, nil, { player })
end

function Escape.cutLine()
	state.LineCut = true
	state.LineRepaired = false
	Escape.refreshLandline()
	local box = state.Junction
	if box then
		box.Door.CFrame = box.OpenCF
		box.Wire.Transparency = 1
		box.CutWire.Transparency = 0
	end
end

function Escape.isLineWorking(): boolean
	return not state.LineCut or state.LineRepaired
end

function Escape.setupJunctionBox(model: Model, door: BasePart, openCF: CFrame, wire: BasePart, cutWire: BasePart)
	state.Junction = { Model = model, Door = door, OpenCF = openCF, Wire = wire, CutWire = cutWire }
	ctx.Interaction.document(door, "JunctionBox", { Action = "Inspect", Object = "Phone junction box" }, function(player, first)
		if state.LineCut then
			ctx.Director.logTruth("LineCut")
			ctx.Objectives.step("Phone", "Box")
		end
	end)
	ctx.Interaction.prompt(door, {
		Name = "Splice",
		Action = "Splice the wires",
		Object = "Needs electrical tape",
		Key = Enum.KeyCode.R,
		Hold = 0.4,
		Distance = 6,
	}, function(player)
		if not state.LineCut or state.LineRepaired then
			ctx.Audio.caption("The line looks fine.", nil, nil, { player })
			return
		end
		if not ctx.Inventory.has(player, "ElectricalTape") then
			ctx.Audio.caption("You need something to join the wires. Electrical tape?", nil, nil, { player })
			return
		end
		local function spliced()
			if state.LineRepaired then
				return
			end
			state.LineRepaired = true
			ctx.Audio.playAt("TapeRip", door.Position, { Caption = false })
			wire.Transparency = 0
			cutWire.Transparency = 1
			Escape.refreshLandline()
			ctx.Objectives.step("Phone", "Splice")
			ctx.Audio.caption("You twist the copper together and wrap it tight. The landline should work now.", nil, nil, { player })
			ctx.Remotes.Notify:FireAllClients("The phone line is spliced. Use the kitchen phone!", "objective")
		end
		-- join each cut wire to its colour (the Tinkerer only has three to do)
		if ctx.Puzzle then
			ctx.Puzzle.open(player, "Wires", door, ctx.Puzzle.wires(player:GetAttribute("Role") == "Tinkerer" and 3 or 4), spliced)
		else
			spliced()
		end
	end)
end

---------------------------------------------------------------------------
-- Breaker panel
---------------------------------------------------------------------------
function Escape.setupBreaker(panel: BasePart, lever: BasePart, onCF: CFrame, offCF: CFrame)
	state.Breaker = { Lever = lever, OnCF = onCF, OffCF = offCF }
	ctx.Interaction.document(panel, "Breaker", { Action = "Inspect", Object = "Breaker panel", Offset = Vector3.new(0, -1, 0) }, function(player, first)
		if not ctx.Power.isOn() then
			ctx.Director.logTruth("PowerOut")
		end
	end)
	ctx.Interaction.prompt(lever, {
		Name = "Main",
		Action = "Flip MAIN breaker",
		Object = "Breaker panel",
		Key = Enum.KeyCode.R,
		Hold = 0.8,
		Distance = 6,
	}, function(player)
		local function throw(on: boolean)
			if ctx.Power.isOn() == on then
				return
			end
			ctx.Power.setMain(on, "Player")
			ctx.Audio.playAt("Breaker", lever.Position)
			ctx.Audio.playAt("BreakerClick", lever.Position, { Caption = false })
			ctx.Noise.emit(lever.Position, 30, "Breaker", player)
			if on then
				ctx.Objectives.complete("Power")
				ctx.Audio.playAt("PowerUp", lever.Position)
			end
		end
		if ctx.Power.isOn() then
			throw(false)
		elseif ctx.Puzzle then
			-- the power's out: reset the tripped circuits, then the MAIN
			ctx.Puzzle.open(player, "Breakers", lever, ctx.Puzzle.breakers(), function()
				throw(true)
			end)
		else
			throw(true)
		end
	end)
	ctx.Power.onChanged(function(on)
		lever.CFrame = on and onCF or offCF
	end, lever)
end

---------------------------------------------------------------------------
-- Garage door
---------------------------------------------------------------------------
function Escape.setupGarageDoor(door: BasePart, button: BasePart, cord: BasePart)
	local closedCF = door.CFrame
	local openCF = closedCF * CFrame.new(0, 9.2, 0)
	state.GarageDoor = { Part = door, Closed = closedCF, Open = openCF }
	-- the door and its panel seams move together
	local pieces = { door }
	for _, d in door:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(pieces, d)
		end
	end
	local closedOf = {}
	for _, p in pieces do
		closedOf[p] = p.CFrame
	end
	local function setOpen(open: boolean, time: number)
		state.GarageOpen = open
		if open then
			ctx.Objectives.step("Car", "Garage")
		end
		for _, p in pieces do
			local target = open and (closedOf[p] + Vector3.new(0, 9.2, 0)) or closedOf[p]
			TweenService:Create(p, TweenInfo.new(time, Enum.EasingStyle.Linear), { CFrame = target }):Play()
		end
	end
	ctx.Interaction.prompt(button, {
		Action = "Press",
		Object = "Garage door opener",
		Distance = 6,
	}, function(player)
		if not ctx.Power.isOn() then
			ctx.Audio.caption("Nothing. The opener has no power. (There's a manual release cord on the rail.)", nil, nil, { player })
			return
		end
		if ctx.Endless and ctx.Endless.active() then
			ctx.Audio.caption(ctx.Story.Endless.Nailed, nil, nil, { player })
			return
		end
		setOpen(not state.GarageOpen, 6)
		ctx.Audio.playAt("GarageMotor", door.Position)
		ctx.Noise.emit(door.Position, ctx.Config.Noise.GarageMotor, "Garage", player)
	end)
	ctx.Interaction.prompt(cord, {
		Action = "Pull release & heave",
		Object = "Manual release cord",
		Hold = 4,
		Distance = 9,
	}, function(player)
		if state.GarageOpen then
			return
		end
		if ctx.Endless and ctx.Endless.active() then
			ctx.Audio.caption(ctx.Story.Endless.Nailed, nil, nil, { player })
			return
		end
		setOpen(true, 2.5)
		ctx.Audio.playAt("GarageManual", door.Position)
		ctx.Noise.emit(door.Position, ctx.Config.Noise.GarageRelease, "Garage", player)
	end)
end

function Escape.isGarageOpen(): boolean
	return state.GarageOpen
end

---------------------------------------------------------------------------
-- Car keys: the hook, the nest, the spare
---------------------------------------------------------------------------
function Escape.setupKeyHook(keysPart: BasePart, hookBoard: BasePart)
	state.KeyHook = keysPart
	ctx.Interaction.pickup(keysPart, "CarKeys", { Object = "Car keys (Honda)" })
	-- the board only reads as "empty" once the Honda keys are gone
	state.HookDoc = ctx.Interaction.document(hookBoard, "EmptyHook", { Action = "Look", Object = "Key hooks", Distance = 5 }, function()
		ctx.Director.logTruth("KeysTaken")
	end)
	state.HookDoc.Enabled = false
end

function Escape.setNest(nestFolder: Instance, keysPos: Vector3)
	state.Nest = { Folder = nestFolder, KeysPos = keysPos }
end

-- Curtis takes the car keys (Act III). If a player already holds them, he can't.
function Escape.stealKeys(): boolean
	if state.KeyHook and state.KeyHook.Parent then
		state.KeyHook:Destroy()
		state.KeyHook = nil
		if state.HookDoc then
			state.HookDoc.Enabled = true
		end
		Escape.returnCarKeysToNest()
		return true
	end
	return false
end

function Escape.returnCarKeysToNest()
	if not state.Nest then
		return
	end
	local p = ctx.Builder.block(state.Nest.Folder, "NestCarKeys", state.Nest.KeysPos, Vector3.new(0.8, 0.2, 0.5), Color3.fromRGB(190, 190, 195), Enum.Material.Metal)
	Items.dress(p, "CarKeysFlat")
	ctx.Interaction.pickup(p, "CarKeys", { Object = "Car keys (Honda)" })
end

-- seconds until the night has run Config.MinNight (0 on a night that skipped to the blackout)
function Escape.untilMinNight(): number
	local D = ctx.Director
	if not D or not D.elapsedSeconds or (D.isSkipping and D.isSkipping()) then
		return 0
	end
	return math.max(0, (ctx.Config.MinNight or 0) * math.max(ctx.Config.TimeScale, 0.25) - D.elapsedSeconds())
end

-- the car and next door only work once the hunt has run a while (Config.Help.ExitsAfter) and the
-- night will have run Config.MinNight by the time you're out (lead: how long getting out takes)
function Escape.exitsOpen(lead: number?): boolean
	local after = (ctx.Config.Help.ExitsAfter or 0) * math.max(ctx.Config.TimeScale, 0.25)
	if ctx.Director.huntSeconds and ctx.Director.huntSeconds() < after then
		return false
	end
	return Escape.untilMinNight() <= (lead or 0)
end

---------------------------------------------------------------------------
-- The car
---------------------------------------------------------------------------
function Escape.setupCar(carModel: Model, driverDoor: BasePart, seats: { Seat })
	state.Car = { Model = carModel, Seats = seats }
	ctx.Interaction.prompt(driverDoor, {
		Action = "Drive",
		Object = "Mom's Honda",
		Hold = 1.5,
		Distance = 7,
	}, function(player)
		if not ctx.Inventory.has(player, "CarKeys") then
			ctx.Audio.caption("Locked, and the keys aren't in it. Mom's keys hang on the hook by the back door.", nil, nil, { player })
			return
		end
		local act = ctx.Director.getAct()
		if act ~= "SomeoneElse" and act ~= "Guest" then
			ctx.Audio.caption(require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Winter")).text("You have your learner's permit and a flood warning. Not tonight. Not unless you have to."), nil, nil, { player })
			return
		end
		if not Escape.exitsOpen() then
			-- too soon: it cranks, coughs and dies, and the whole street heard it
			local at = carModel:GetPivot().Position
			ctx.Audio.playAt("CarEngine", at, { Duration = 1.6, Caption = false })
			ctx.Noise.emit(at, ctx.Config.Noise.Knock, "Car", player)
			if ctx.Intruder then
				ctx.Intruder.onExitAttempt(at, player)
			end
			ctx.Audio.caption("The engine coughs and dies. Flooded. Give it a minute, then try again.", nil, nil, { player })
			return
		end
		if not state.GarageOpen then
			ctx.Audio.caption("The garage door is shut. Open it first - the opener needs power, or pull the release cord.", nil, nil, { player })
			return
		end
		Escape.driveAway(player)
	end)
end

function Escape.driveAway(driver: Player)
	local car = state.Car
	if not car or car.Gone then
		return
	end
	car.Gone = true
	local carAt = car.Model:GetPivot().Position
	ctx.Audio.playAt("CarDoor", carAt)
	task.delay(0.35, function()
		ctx.Audio.playAt("CarDoor", carAt, { Caption = false, Pitch = 1.08 })
	end)
	task.delay(0.6, function()
		ctx.Audio.playAt("CarEngine", carAt)
	end)
	ctx.Noise.emit(car.Model:GetPivot().Position, 120, "Car", driver)

	-- everyone in a seat, plus the driver, plus anyone standing right by the car
	local riders = { driver }
	for _, seat in car.Seats do
		local occ = seat.Occupant
		if occ then
			local p = game:GetService("Players"):GetPlayerFromCharacter(occ.Parent)
			if p and not table.find(riders, p) then
				table.insert(riders, p)
			end
		end
	end
	local carPos = car.Model:GetPivot().Position
	for _, p in ctx.Util.activePlayers() do
		local root = ctx.Util.getRoot(p)
		if root and (root.Position - carPos).Magnitude < 9 and not table.find(riders, p) then
			table.insert(riders, p)
		end
	end
	for _, p in riders do
		local hum = ctx.Util.getHumanoid(p)
		if hum then
			hum.Sit = false
		end
		Escape.markEscaped(p, "Car")
	end

	-- drive out: back down the driveway, then away down the street
	task.wait(1.2)
	local value = Instance.new("CFrameValue")
	local startCF = car.Model:GetPivot()
	value.Value = startCF
	value.Changed:Connect(function(cf)
		car.Model:PivotTo(cf)
	end)
	local mid = startCF * CFrame.new(0, 0, 50)
	local tw = TweenService:Create(value, TweenInfo.new(4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = mid })
	tw:Play()
	ctx.Audio.playAt("CarDriveAway", startCF.Position, { Duration = 12 })
	tw.Completed:Wait()
	local far = CFrame.new(mid.Position + Vector3.new(260, 0, 0)) * CFrame.Angles(0, math.rad(90), 0)
	TweenService:Create(value, TweenInfo.new(5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = far }):Play()

	Escape.callForHelp("Car", driver)
end

---------------------------------------------------------------------------
-- Mrs. Okafor's door
---------------------------------------------------------------------------
function Escape.setupNeighbor(doorPart: BasePart)
	ctx.Interaction.prompt(doorPart, {
		Action = "Knock",
		Object = "Mrs. Okafor's door",
		Hold = 1,
		Distance = 8,
	}, function(player)
		local act = ctx.Director.getAct()
		if act ~= "SomeoneElse" and act ~= "Guest" then
			ctx.Audio.caption("It's late and she's eighty-one. You'd need a real reason to wake her up.", nil, nil, { player })
			return
		end
		if state.Knocking then
			return
		end
		state.Knocking = true
		local pos = doorPart.Position
		ctx.Audio.playAt("Knock", pos)
		ctx.Noise.emit(pos, ctx.Config.Noise.Knock, "Knock", player)
		ctx.Audio.playAt("DogBark", pos + Vector3.new(0, 0, 10))
		if ctx.Intruder then
			ctx.Intruder.onExitAttempt(pos, player)
		end
		if not Escape.exitsOpen(ctx.Config.Help.NeighborWait) then
			-- too soon: she's asleep and the storm drowns it out (and he heard the knocking)
			ctx.Audio.caption("Biscuit goes wild inside. No lights.", pos, 30)
			task.wait(4)
			state.Knocking = false
			ctx.Audio.caption("Nobody comes. She's asleep. Knock again in a minute.", nil, nil, { player })
			return
		end
		local wait = ctx.Config.Help.NeighborWait
		local lines = {
			{ 0.25, "Biscuit goes wild inside. No lights yet." },
			{ 0.55, "A light comes on upstairs." },
			{ 0.85, "Slippers on the stairs. The chain rattles." },
		}
		local t0 = os.clock()
		local nextLine = 1
		local ok = true
		while os.clock() - t0 < wait do
			task.wait(0.25)
			local root = ctx.Util.getRoot(player)
			if not root or player:GetAttribute("Captured") or (root.Position - ctx.Layout.Outside.NeighborPorch).Magnitude > 16 then
				ok = false
				break
			end
			local frac = (os.clock() - t0) / wait
			if lines[nextLine] and frac >= lines[nextLine][1] then
				ctx.Audio.caption(lines[nextLine][2], pos, 30)
				nextLine += 1
			end
		end
		state.Knocking = false
		if not ok then
			ctx.Audio.caption("The porch light clicks off again. She never saw you.", nil, nil, { player })
			return
		end
		ctx.Audio.caption("The door opens. Mrs. Okafor pulls you inside.", pos, 30)
		Escape.markEscaped(player, "Neighbor")
		Escape.callForHelp("Neighbor", player)
	end)
end

---------------------------------------------------------------------------
-- Breakable windows (fire poker)
---------------------------------------------------------------------------
function Escape.setupBreakableWindow(glass: BasePart, op)
	local broken = false
	local inward = op.Axis == "X" and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0)
	local prompt
	prompt = ctx.Interaction.prompt(glass, {
		Name = "Break",
		Action = "Smash window",
		Object = "Needs something heavy",
		Key = Enum.KeyCode.R,
		Hold = 1.5,
		Distance = 6,
	}, function(player)
		if broken then
			-- climb through to the other side
			local root = ctx.Util.getRoot(player)
			if not root then
				return
			end
			local side = (root.Position - glass.Position):Dot(inward) > 0 and -1 or 1
			local target = glass.Position + inward * side * 3.5
			ctx.PlayerState.placeStanding(player, CFrame.new(Vector3.new(target.X, op.Center.Y - op.bottom + 3, target.Z)))
			ctx.Noise.emit(glass.Position, 20, "Glass", player)
			return
		end
		if not ctx.Inventory.has(player, "Poker") then
			ctx.Audio.caption("You'd need something heavy. The fire poker?", nil, nil, { player })
			return
		end
		broken = true
		glass.Transparency = 1
		glass.CanCollide = false
		prompt.ActionText = "Climb through"
		prompt.ObjectText = "Broken window"
		prompt.HoldDuration = 1.2
		ctx.Audio.playAt("GlassBreak", glass.Position)
		ctx.Noise.emit(glass.Position, ctx.Config.Noise.GlassBreak, "Glass", player)
		ctx.PlayerState.scareNear(glass.Position, 60, 4)
	end)
end

return Escape
