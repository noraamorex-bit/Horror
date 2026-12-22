-- endless_test (v172): ENDLESS. Locked until you've finished a night and it has to win the vote outright; then: the dark, act
-- "Guest" with only "Stay alive" on the list, every outside door nailed shut, no 911, no car, no attic story; he comes Grace s in;
-- a level every LevelTime s, his numbers never dropping and never past NIGHTMARE's; supplies turn up away from you, and give
-- something; caught = tied up, TiedTime later he's back and you're out; the run ends with your time on the card and nothing
-- on the story's books (no ending found, no night survived, no badge); a revive carries on but isn't a record.
local H = require("./env")
local T = 1000
H.clock = function() return T end
H.schedule = true
local calls = { recordNight = 0, recordOut = 0, recordWin = 0, badge = 0 }
local records = {}
local rewards = {}
local function setup()
	local ctx: any = {}
	ctx.Config = H.load("RS/Shared/Config")
	ctx.Rooms = H.load("RS/Shared/Rooms")
	ctx.Sounds = H.load("RS/Shared/Sounds")
	ctx.Story = H.load("RS/Shared/Story")
	ctx.Util = H.load("RS/Shared/Util")
	ctx.Builder = H.load("Server/World/Builder")
	ctx.Layout = H.load("Server/World/Layout")
	local fired = {}
	ctx.Remotes = setmetatable({}, { __index = function(t, k)
		local r = { FireClient = function(_, p, a, b) table.insert(fired, { k, p, a, b }) end, FireAllClients = function(_, a, b) table.insert(fired, { k, "all", a, b }) end, OnServerEvent = H.signal() }
		rawset(t, k, r)
		return r
	end })
	ctx.Stats = setmetatable({
		recordNight = function() calls.recordNight += 1 return {} end,
		recordOut = function() calls.recordOut += 1 end,
		recordWin = function() calls.recordWin += 1 end,
		recordEndless = function(p, s)
			table.insert(records, { p, s })
			local best = p:GetAttribute("StatEndless") or 0
			if s > best then p:SetAttribute("StatEndless", s) return true end
			return false
		end,
	}, { __index = function() return function() return 0 end end })
	ctx.Badges = setmetatable({}, { __index = function() return function() calls.badge += 1 end end })
	ctx.Economy = setmetatable({ nightRewards = function(p, info) rewards[p] = info return { Total = 1, Lines = {}, Balance = 1 } end }, { __index = function() return function() end end })
	local ORDER = { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "PlayerState=PlayerStateService", "Hiding=HidingService", "Capture=CaptureService", "Objectives=ObjectiveService", "Dialogue=DialogueService", "Phone=PhoneService", "Escape=EscapeService", "Chat=ChatService", "Ending=EndingService", "Revive=ReviveService", "Admin=AdminService", "Cutscene=CutsceneService", "Heartbeat=HeartbeatService", "Monster=MonsterService", "Endless=EndlessService" }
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
	ctx.restart = function() ctx.Restarted = true end
	for _, k in names do if ctx[k].start then ctx[k].start() end end
	return ctx, fired
end
local function mkPlayer(name, id)
	local p = H.wrap(H.roblox.Instance.new("Player"))
	p.Name = name
	rawset(p, "UserId", id)
	local char = H.Instance.new("Model")
	local rootPart = H.Instance.new("Part", char)
	rootPart.Name = "HumanoidRootPart"
	local head = H.Instance.new("Part", char)
	head.Name = "Head"
	local hum = H.Instance.new("Humanoid", char)
	hum.Health = 100
	rawset(p, "Character", char)
	rawset(p, "Parent", H.workspaceRoot)
	return p
end
local ws = H.unwrap(H.workspaceRoot)
local ok, err = pcall(function()
	H.services.RunService.IsStudio = function() return false end
	local ctx, fired = setup()
	local E = ctx.Config.Endless
	local V = H.roblox.Vector3.new
	local a, b = mkPlayer("Ava", 11), mkPlayer("Ben", 12)
	H.services.Players.GetPlayers = function() return { a, b } end
	local function tick(sec) for _ = 1, math.floor(sec * 10 + 0.5) do H.services.RunService.Heartbeat:Fire(0.1); T += 0.1; H.runDue() end end
	local function last(kind, p)
		for i = #fired, 1, -1 do
			if fired[i][1] == kind and (p == nil or fired[i][2] == p or fired[i][2] == "all") then return fired[i][3] end
		end
		return nil
	end
	local function put(p, at) ctx.Util.getRoot(p).CFrame = H.roblox.CFrame.new(at); p.Character:FindFirstChild("Head").CFrame = H.roblox.CFrame.new(at + V(0, 1.5, 0)) end

	-- the curve: his numbers only ever get worse, and never past NIGHTMARE's
	local C = ctx.Endless.curve
	local N, HD, NM = ctx.Config.Intruder, ctx.Config.Difficulty.Hard.Intruder, ctx.Config.Difficulty.Nightmare.Intruder
	assert(C(1).ChaseSpeed == N.ChaseSpeed, "level 1: Normal's speed")
	local nmChase = NM.ChaseSpeed or HD.ChaseSpeed
	assert(math.abs(C(E.TopLevel).ChaseSpeed - nmChase) < 1e-6 and math.abs(C(99).ChaseSpeed - nmChase) < 1e-6, "the top level: NIGHTMARE's, and no further")
	for l = 1, 14 do
		assert(C(l + 1).ChaseSpeed >= C(l).ChaseSpeed - 1e-9 and C(l + 1).MaxSpeed >= C(l).MaxSpeed - 1e-9, "never slower " .. l)
		assert(C(l + 1).MaxSpeed < (ctx.Config.Movement.Sprint or ctx.Config.Movement.SprintSpeed or 17), "always under your sprint")
		assert(C(l).SenseEvery[1] >= C(l + 1).SenseEvery[1] - 1e-9, "he senses you more often")
		assert(C(l).FreedGrace == E.Intruder.FreedGrace and C(l).SearchChecks % 1 == 0)
	end
	print("curve", string.format("%.1f %.1f %.1f %.1f", C(1).ChaseSpeed, C(4).ChaseSpeed, C(7).ChaseSpeed, C(10).ChaseSpeed), "cap", C(10).MaxSpeed)

	-- the vote: locked for someone who hasn't finished a night, and it has to win outright
	ctx.Director._beginVote()
	ctx.Remotes.CastVote.OnServerEvent:Fire(a, "Endless")
	assert(last("Vote", a).Endless == 0 and last("Vote", a).Mine == nil, "locked before your first finished night")
	a:SetAttribute("StatNights", 3) b:SetAttribute("StatNights", 1)
	ctx.Remotes.CastVote.OnServerEvent:Fire(a, "Endless")
	assert(last("Vote", a).Endless == 1 and last("Vote", a).Mine == "Endless", "open after one")
	ctx.Remotes.CastVote.OnServerEvent:Fire(b, "Normal")
	ctx.Director._voteTick()
	assert(last("Vote", a).Result == "Normal", "a tie isn't enough: nobody's dragged into it")
	ctx.Director.enterLobby()
	ctx.Director._beginVote()
	ctx.Remotes.CastVote.OnServerEvent:Fire(a, "Endless")
	ctx.Remotes.CastVote.OnServerEvent:Fire(b, "Endless")
	ctx.Director._voteTick()
	assert(last("Vote", a).Result == "Endless")
	T += 3
	ctx.Director._voteTick()
	assert(ws:GetAttribute("Act") == "Guest" and ws:GetAttribute("Endless") == true and ws:GetAttribute("EndlessLevel") == 1, "straight into it")
	assert(a:GetAttribute("InGame") and b:GetAttribute("InGame"))
	assert(ctx.Power.isOn() == false, "in the dark")
	assert(ctx.Director.lateJoinOpen() == false, "nobody joins half way")
	put(a, V(-24, 4, 8)) put(b, V(2, 18, 10))

	-- the list: only this
	local list = last("Objectives", a)
	local items = list.List or list.Items or list
	local titles = {}
	for _, o in items do table.insert(titles, tostring(type(o) == "table" and (o.Title or o.Text or o.Id) or o)) end
	print("objectives:", table.concat(titles, " | "))
	assert(#titles == 1 and titles[1] == "Stay alive", "one thing to do")

	-- no way out
	for _, door in ctx.Doors.all() do
		if door.Exterior then
			ctx.Doors.toggleLock(door, a)
			ctx.Doors.tryOpen(door, a)
			assert(door.Locked and not door.IsOpen, "nailed shut: " .. door.Id)
		end
	end
	assert(ctx.Phone.startCall(a) ~= true, "no 911")
	assert(ctx.Monster.canBuy(a) == false, "no Become Him")
	assert(ctx.Endless.level() == 1)

	-- the grace, then him
	assert(ctx.Intruder.isHunting() == false, "a moment first")
	tick(E.Grace + 1.5)
	assert(ctx.Intruder._state().Mode == "Hunt", "then he comes")

	-- keep him off them: this part is about the clock and the boxes
	local realTick = ctx.Capture.capture
	ctx.Capture.capture = function() return false end
	local run = ctx.Endless._run()
	assert(run.Out[1] and run.Out[1].Parent, "supplies by now")
	for _, p in { a, b } do
		assert((ctx.Util.getRoot(p).Position - run.Out[1].Position).Magnitude > 16, "not at anyone's feet")
	end
	local prompt = run.Out[1]:FindFirstChild("SupplyPrompt", true)
	assert(prompt, "a prompt on it")
	a:SetAttribute("Battery", 20)
	assert(ctx.Endless.contents(a) == "Battery", "a dying flashlight: batteries")
	a:SetAttribute("Battery", 100)
	local before = run.Out[1]
	put(a, before.Position + V(0, 2, 2))
	prompt.Triggered:Fire(a)
	assert(before.Parent == nil and run.Took[a] == 1, "opened, gone")
	local got = false
	for _, l in E.Loot do got = got or ctx.Inventory.has(a, l.Item) end
	assert(got, "and something in your hands")
	put(a, V(-24, 4, 8))
	tick(E.SupplyEvery * 4)
	local n = 0
	for _, o in run.Out do if o.Parent then n += 1 end end
	assert(n == E.MaxOut, "never more than MaxOut waiting, got " .. n)
	assert((run.Out[1].Position - run.Out[2].Position).Magnitude >= 24, "apart from each other")

	-- the levels
	local s = ctx.Endless.seconds()
	assert(ctx.Endless.level() == 1 + math.floor((s - E.Grace) / E.LevelTime), "a level every LevelTime s")
	assert(ws:GetAttribute("EndlessLevel") == ctx.Endless.level() and ctx.Endless.level() >= 3)
	assert(math.abs(ctx.Intruder._tune().ChaseSpeed - C(ctx.Endless.level()).ChaseSpeed) < 1e-9, "and that's what he runs at")
	assert(ws:GetAttribute("PoliceETA") == nil and not ctx.Ending.isOver(), "nobody's coming")
	local texts = 0
	for _, f in fired do if f[1] == "Phone" or f[1] == "PhoneText" then texts += 1 end end
	print("level", ctx.Endless.level(), "at", math.floor(s), "s; texts", texts)
	ctx.Capture.capture = realTick

	-- caught: tied up; TiedTime later he's back and that's that. Not a night on the books
	ctx.Capture.capture(a)
	tick(3)
	assert(a:GetAttribute("Captured") and not a:GetAttribute("Dead"), "tied up first")
	tick(E.TiedTime + 4)
	assert(a:GetAttribute("Dead"), "he came back for them")
	assert(a:GetAttribute("DeathTip") == ctx.Story.DeathTips.Tied, "and the tip says so")
	assert(#records == 1 and records[1][1] == a and records[1][2] == a:GetAttribute("EndlessTime"), "their time is their record")
	local card = last("Result", a)
	assert(card and card.Endless and string.find(card.Title, "YOU LASTED") and card.WinTime == nil, "the card says how long")
	assert(not ctx.Ending.isOver(), "Ben's still in it")
	print("card:", card.Title, "|", card.Line)

	-- a revive: the clock goes on, the record doesn't
	assert(ctx.Revive.revive(a), "revived")
	assert(a:GetAttribute("EndlessTime") == nil)
	tick(20)
	ctx.Capture.kill(a)
	tick(4)
	assert(#records == 1, "a revive doesn't buy a record")
	assert(a:GetAttribute("EndlessTime") > records[1][2], "but the run was longer")

	-- the last one: the run is over
	ctx.Capture.kill(b)
	tick(40)
	assert(ctx.Ending.isOver(), "nobody left: over")
	local e = last("Ending", b)
	assert(e and e.Endless and e.Endless.Seconds == b:GetAttribute("EndlessTime") and string.find(e.Headline, "YOU LASTED"), "Ben's card")
	assert(e.Endless.NewBest == true and string.find(e.Short, "RECORD"), "a record for Ben")
	print("end:", e.Headline, "|", e.Short)
	assert(rewards[b] and rewards[b].Endless and rewards[b].Survived == false, "paid by the minute")
	assert(calls.recordNight == 0 and calls.recordOut == 0 and calls.recordWin == 0, "nothing on the story's books")
	assert(ctx.Story.Endings.Endless == nil, "not one of the endings to find")

	-- the next night is an ordinary one again
	ctx.Endless.reset() ctx.Ending.reset() ctx.Capture.reset() ctx.Escape.reset()
	for _, p in { a, b } do p:SetAttribute("Dead", nil) p:SetAttribute("Captured", nil) end
	ctx.Director.enterLobby()
	assert(not ctx.Endless.active() and ws:GetAttribute("EndlessNight") == nil)
	assert(ctx.Intruder._tune().ChaseSpeed == N.ChaseSpeed, "and so is he")
	ctx.Director.adminStart("Normal")
	assert(ws:GetAttribute("Act") == "Evening")
end)
print(ok and "ENDLESS OK" or ("FAIL " .. tostring(err)))
if not ok then require("@lune/process").exit(1) end
