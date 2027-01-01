-- attic_test (v154, Director/AtticRun, the owner's pick "Into the attic"): the first 911 call from the bathroom window
-- gets through and drops; no help, zero bars everywhere, the objective becomes the attic. The booster in his nest
-- plugs back in (only then), full bars up there; the ladder creaks and he comes up through the hatch after whoever is in
-- the attic; a call from the attic brings the police. With nobody left up there, he goes back down. Two hiding spots up there.
local H = require("./env")
local T = 1000
H.clock = function() return T end
H.schedule = true
function H.flush(sec) for _ = 1, math.ceil(sec / 0.1) do T += 0.1; H.runDue() end end
local R = H.roblox
local function setup()
	local ctx: any = {}
	ctx.Config = H.load("RS/Shared/Config")
	ctx.Rooms = H.load("RS/Shared/Rooms")
	ctx.Sounds = H.load("RS/Shared/Sounds")
	ctx.Story = H.load("RS/Shared/Story")
	ctx.Util = H.load("RS/Shared/Util")
	ctx.Builder = H.load("Server/World/Builder")
	ctx.Layout = H.load("Server/World/Layout")
	ctx.Remotes = setmetatable({}, { __index = function(t, k)
		local r = { FireClient = function() end, FireAllClients = function() end, OnServerEvent = H.signal() }
		rawset(t, k, r)
		return r
	end })
	local ORDER = { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "PlayerState=PlayerStateService", "Hiding=HidingService", "Capture=CaptureService", "Objectives=ObjectiveService", "Dialogue=DialogueService", "Phone=PhoneService", "Escape=EscapeService", "Chat=ChatService", "Ending=EndingService" }
	local names = {}
	for _, name in ORDER do
		local key, file = name:match("(%w+)=(%w+)")
		ctx[key] = H.load("Server/Services/" .. file)
		table.insert(names, key)
	end
	ctx.World = H.load("Server/World/World")
	ctx.Director = H.load("Server/Director/Director")
	ctx.Intruder = H.load("Server/Intruder/Intruder")
	for _, k in { "World", "Director", "Intruder" } do table.insert(names, k) end
	for _, k in names do if ctx[k].init then ctx[k].init(ctx) end end
	ctx.World.build()
	ctx.restart = function() end
	for _, k in names do if ctx[k].start then ctx[k].start() end end
	return ctx
end
local function mkPlayer(name)
	local p = H.wrap(R.Instance.new("Player"))
	p.Name = name
	local char = H.Instance.new("Model")
	local rootPart = H.Instance.new("Part", char)
	rootPart.Name = "HumanoidRootPart"
	local hum = H.Instance.new("Humanoid", char)
	hum.Health = 100
	rawset(p, "Character", char)
	rawset(p, "Parent", H.workspaceRoot)
	p:SetAttribute("InGame", true)
	return p, rootPart
end
local function has(list, id)
	for _, o in list do if o.Id == id then return o end end
	return nil
end
local ok, err = pcall(function()
	local ctx = setup()
	local p, root = mkPlayer("Caller")
	H.services.Players.GetPlayers = function() return { p } end
	local sent = nil
	local sentTo = {}
	ctx.Remotes.Objectives.FireAllClients = function(_, list) sent = list end
	ctx.Remotes.Objectives.FireClient = function(_, who, list) sentTo[who] = list; if who == p then sent = list end end
	local thoughts = {}
	ctx.Remotes.Thought.FireClient = function(_, who, text) table.insert(thoughts, text) end
	local spot = ctx.Phone.signalSpot()
	root.CFrame = R.CFrame.new(spot)
	ctx.Director.startAct("SomeoneElse")
	H.flush(10)
	assert(not ctx.Power.isOn(), "the blackout")
	local world = H.unwrap(ctx.World.folder())
	local function prompt(name, parentName)
		for _, d in world:GetDescendants() do
			if d:IsA("ProximityPrompt") and d.Name == name and (not parentName or d.Parent.Name == parentName) then return H.wrap(d) end
		end
		return nil
	end
	-- the window: the call gets through... and drops
	local function workspace_dead() return H.workspaceRoot:GetAttribute("SignalDead") == true end
	local window = nil
	for _, d in world:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Name == "Call911" and d.Parent.Name ~= "SignalBooster" then window = H.wrap(d) end
	end
	assert(window, "the window's Call 911")
	H.flush(0.5)
	p:SetAttribute("Signal", 1)
	local spared = nil
	local realSpare = ctx.Intruder.spare
	ctx.Intruder.spare = function(who, secs, ...) if who == p then spared = secs end; return realSpare(who, secs, ...) end
	local caps = {}
	local realCaption = ctx.Audio.caption
	ctx.Audio.caption = function(text, ...) table.insert(caps, text); return realCaption(text, ...) end
	-- (v189) most calls drop before he's in the house: nothing smashes until he can hear it
	-- (v188) as it drops, a crash at the far end of the house and he goes to look: the way to the hatch is clear
	local lured, crash = nil, nil
	local realLure, realPlay, realHaunt = ctx.Intruder.lure, ctx.Audio.playAt, ctx.Haunt
	ctx.Haunt = { spot = function() return R.Vector3.new(-30, 2, 20) end }
	local tries = 0
	ctx.Intruder.lure = function(at)
		tries += 1
		if tries < 8 then return false end
		lured = at
		return true
	end
	ctx.Audio.playAt = function(name, at, ...) if name == "PlateCrash" then assert(lured, "no crash with nobody to hear it"); crash = at end; return realPlay(name, at, ...) end
	rawget(window, "__signals").Triggered:Fire(p)
	local droppedAt = nil
	for i = 1, ctx.Config.Help.CellCallDurationNormal + 2 do
		if not droppedAt and workspace_dead() then droppedAt = i end
		if not workspace_dead() then p:SetAttribute("Signal", 1) end
		H.flush(1)
	end
	local ws = H.unwrap(H.workspaceRoot)
	assert(not ctx.Escape.helpCalled(), "the first call from the window brings no help")
	assert(ws:GetAttribute("SignalDead") == true, "zero bars now")
	-- (v155) a head start to the hatch for whoever was at the window
	assert(spared and spared >= ctx.Config.Attic.DropGrace, "a head start after the drop: " .. tostring(spared))
	-- (v157, the owner: "you're having a conversation with 911 and then they start again from 911 what's your emergency just to cut
	-- off") the dispatcher's first line, then cut off partway through the second, then the drop: never the whole call first
	local D = ctx.Story.Calls.Dispatch
	local function idx(t) for i, c in caps do if c == t then return i end end return nil end
	assert(idx(D[1]) and idx(ctx.Story.Calls.DropCut) and idx(D[1]) < idx(ctx.Story.Calls.DropCut), "her first line, then the cut: " .. table.concat(caps, " / "))
	assert(not idx(D[2]) and not idx(D[3]), "the rest of the call never plays: " .. table.concat(caps, " / "))
	assert(droppedAt and droppedAt <= ctx.Config.Help.CellCallDurationNormal, "it drops partway, not at the end: " .. tostring(droppedAt))
	for _, c in caps do
		assert(not c:find("emerg%-"), "no second 'what's your emerg-': " .. c)
	end
	ctx.Intruder.spare = realSpare
	assert(ctx.AtticRun.pending(), "the booster's still out: Mrs. Okafor waits longer (Director)")
	assert(ctx.AtticRun.okaforWait() == ctx.Config.Attic.OkaforWait, "her wait while it's out")
	-- (PlayerState's tick isn't driven here: ask its signal function directly)
	local function bars(at) return ctx.PlayerState._signal(at) end
	assert(bars(spot) == 0, "zero bars even at the window: " .. bars(spot))
	H.flush(6)
	local booster = has(sent, "Booster")
	assert(booster and not booster.Optional, "the attic is the goal now")
	assert(not has(sent, "Call911"), "the window's call is gone from the list")
	local said = false
	ctx.Intruder.lure, ctx.Audio.playAt, ctx.Haunt = realLure, realPlay, realHaunt
	assert(lured and crash and (crash - lured).Magnitude < 3, "he's drawn to the crash")
	local now = false
	for _, t in thoughts do
		if t == ctx.Story.Thoughts.BoosterDead then said = true end
		if t == ctx.Story.Thoughts.BoosterNow then assert(said, "why first, then go"); now = true end
	end
	assert(said, "told why: the booster in the attic")
	assert(now, "and that he's gone to look: go")
	-- up the hatch
	local hatch = prompt("Prompt", nil)
	for _, d in world:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.ObjectText == "Attic hatch" then hatch = H.wrap(d) end
	end
	rawget(hatch, "__signals").Triggered:Fire(p)
	H.flush(0.5)
	booster = has(sent, "Booster")
	assert(booster.Current and booster.Current:find("booster"), "next: the booster: " .. tostring(booster.Current))
	-- in the attic: plug it in
	local plug = prompt("PlugBooster")
	assert(plug and plug.Enabled, "the booster can be plugged in now")
	local attic = R.CFrame.new(-25, 32.5, -5)
	root.CFrame = attic
	local climbed = nil
	local realClimb = ctx.Intruder.climbInto
	ctx.Intruder.climbInto = function(at, look, target) climbed = { at, target }; return realClimb(at, look, target) end
	-- (the harness's Model:PivotTo doesn't move parts; in the engine it moves the whole rig)
	H.onPivotTo = function(model, cf)
		local r = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		if r then r.CFrame = cf end
	end
	rawget(plug, "__signals").Triggered:Fire(p)
	assert(ws:GetAttribute("BoosterOn") == true and not ws:GetAttribute("SignalDead"), "plugged in")
	assert(bars(attic.Position) == 3, "full bars up in the attic: " .. bars(attic.Position))
	assert(bars(spot) == 1, "the window's bar is back")
	-- (v180) plugged in, she still holds off: she used to call the police that same second, before you could
	assert(ctx.AtticRun.okaforWait() > 1e6, "Mrs. Okafor lets you make the call yourself")
	local onLadder = ctx.Story.Thoughts.OnTheLadder:match("^(.-)|")
	H.flush(ctx.Config.Attic.HeHearsAfter + 0.5)
	local warned = false
	for _, t in thoughts do if t == onLadder then warned = true end end
	assert(warned, "the ladder creaks: HIDE")
	-- (v157) and the "!" on every hiding spot up here
	local hideObj = has(sent, "AtticHide")
	assert(hideObj and #hideObj.Targets >= 4, "the hide markers on the attic's hiding spots: " .. tostring(hideObj and #hideObj.Targets))
	-- (v160) only for whoever's up there: someone downstairs isn't sent up into him
	local q = mkPlayer("Downstairs")
	rawset(q, "UserId", 99)
	H.services.Players.PlayerAdded:Fire(q)
	H.flush(2.5)
	assert(sentTo[q] and not has(sentTo[q], "AtticHide"), "the HIDE objective isn't sent to a player downstairs")
	local inspected = {}
	local realInspect = ctx.Intruder.inspectSpot
	ctx.Intruder.inspectSpot = function(spot) table.insert(inspected, spot); return realInspect(spot) end
	H.flush(ctx.Config.Attic.ClimbDelay + 0.5)
	assert(climbed and climbed[2] == p and (climbed[1] - ctx.Layout.Attic.HatchTop).Magnitude < 1, "he comes up through the hatch, after me")
	assert(ctx.Rooms.floorOf(ctx.Intruder.position()) == "Attic", "he's in the attic")
	-- four places to hide up there (v157: two old wardrobes too)
	local n = 0
	for _, sp in ctx.Hiding.all() do
		if sp.Room == "Attic" then n += 1 end
	end
	assert(n == 4, "four hiding spots in the attic, got " .. n)
	-- (v157, the owner: "he should come and really check") up there, he goes to the hiding spots and listens (hide in the old wardrobe)
	local ward = nil
	for _, sp in ctx.Hiding.all() do
		if sp.Name == "The old wardrobe" then ward = sp end
	end
	assert(ward, "the old wardrobe")
	ctx.Hiding.enter(p, ward)
	assert(ctx.Hiding.spotOf(p) == ward, "hidden in it")
	H.flush(6)
	assert(#inspected >= 1 and inspected[1] == ward, "he goes to my wardrobe first: " .. #inspected .. " " .. tostring(inspected[1] and inspected[1].Name))
	ctx.Intruder.inspectSpot = realInspect
	if ctx.Hiding.spotOf(p) then
		ctx.Hiding.exit(p, true)
	end
	-- (v157, the owner: "Keep a pepper spray in attic")
	local spray = prompt("TakeSpray")
	assert(spray and spray.Enabled, "a pepper spray up here")
	rawget(spray, "__signals").Triggered:Fire(p)
	assert(ctx.Inventory.has(p, "PepperSpray"), "taken: it's mine tonight")
	assert(not spray.Enabled, "and gone")
	-- the call from the attic brings the police
	local fromAttic = prompt("Call911", "SignalBooster")
	assert(fromAttic and fromAttic.Enabled, "a Call 911 on the booster")
	ctx.Intruder.adminFreeze(true) -- (the call itself; he's tested elsewhere)
	rawget(fromAttic, "__signals").Triggered:Fire(p)
	assert(p:GetAttribute("Calling") == true, "calling from the attic")
	caps = {}
	for _ = 1, ctx.Config.Help.CellCallDurationNormal + 2 do root.CFrame = attic; p:SetAttribute("Signal", 3); H.flush(1) end
	assert(ctx.Escape.helpCalled(), "help is on the way")
	do
		local st = ctx.AtticRun.state()
		st.FixedAt -= ctx.Config.Attic.OkaforAfterPlug
		assert(ctx.AtticRun.okaforWait() == 0, "but not for ever")
	end
	-- (v157) the dispatcher calls back where she lost you; not "what's your emergency" again
	assert(idx(ctx.Story.Calls.Redial[1]) and not idx(D[1]), "the redial lines: " .. table.concat(caps, " / "))
	ctx.Audio.caption = realCaption
	H.flush(1)
	local ids = {}
	for _, o in sent do table.insert(ids, o.Id .. (o.Done and "(done)" or "")) end
	assert(has(sent, "Survive") and not (has(sent, "Booster") and not has(sent, "Booster").Done), "survive until they come: " .. table.concat(ids, ","))
	-- nobody left up there: he goes back down the ladder
	ctx.Intruder.adminFreeze(false)
	root.CFrame = R.CFrame.new(0, 18, -20)
	H.flush(ctx.Config.Attic.LeaveAfter + 2.5)
	assert(ctx.Rooms.floorOf(ctx.Intruder.position()) ~= "Attic", "back down the hatch: " .. tostring(ctx.Intruder.position()))
	-- (v155) the attic is no safe room: stay up there and he comes up after you
	root.CFrame = attic
	local t0 = 0
	while ctx.Rooms.floorOf(ctx.Intruder.position()) ~= "Attic" and t0 < ctx.Config.Attic.CampAfter + ctx.Config.Attic.ClimbDelay + 30 do
		root.CFrame = attic
		H.flush(1)
		t0 += 1
	end
	assert(ctx.Rooms.floorOf(ctx.Intruder.position()) == "Attic", "he came up after me (state " .. tostring(ctx.Intruder.getState()) .. ")")
	assert(t0 >= ctx.Config.Attic.CampAfter, "not before CampAfter: " .. t0)
	print("camping: he came up after " .. t0 .. " s")
	-- (v157, the owner: "At the end we must escape through the front door") the police pull up: still inside when it runs out, he takes you
	ctx.Escape.finalRun()
	local secs = ctx.Config.Help.FinalRun
	for _ = 1, secs + 6 do root.CFrame = attic; H.flush(1) end
	assert(p:GetAttribute("Dead") == true, "still in the attic when the police came in: taken")
	print("attic ok")
end)
print(ok and "ATTIC OK" or ("ATTIC FAIL: " .. tostring(err)))
for _, e in H.errors do print(e) end
