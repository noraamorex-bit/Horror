--[[
	EndlessService — ENDLESS (v172): how long can you last?

	The logs since 4 Dec: 15% of first-nighters press ANOTHER NIGHT and about 1 player in 100 comes back another day. The
	story is good once or twice; this is the reason to play again. For players who've finished a night, a fourth box in the vote:

	• No chores, no police, no way out: the power's gone, every outside door is nailed shut, and Config.Endless.Grace
	  seconds later he comes.
	• Every Config.Endless.LevelTime seconds he gets worse: his numbers slide from Normal's (level 1) through Hard's to
	  NIGHTMARE's (level TopLevel), all of them a little at a time (Endless.curve, read by Intruder's tune()).
	• Supplies turn up around the house (Layout.CandySpots, a "!" on each): coins and something to use on him. They're the
	  reason to come out of the wardrobe.
	• Caught, you've TiedTime seconds to get loose before he's back for you; caught again, you're out. The run ends when
	  nobody's left. Your time goes on your card, on the ENDLESS side of the lobby's board, and is your record.

	workspace: Endless = true, EndlessStart (server time), EndlessLevel (1..). Player: EndlessTime (this run), StatEndless (record).
]]

local Endless = {}
local ctx
local run: any = nil -- this run: { Start, Level, Folder, Out = { model }, TiedAt = { [Player]: clock }, Took = { [Player]: n } }

local GOLD = Color3.fromRGB(255, 196, 84)

local function cfg()
	return ctx.Config.Endless
end

function Endless.init(c)
	ctx = c
	ctx.Endless = Endless
	run = nil
end

function Endless.reset()
	run = nil
	for _, a in { "Endless", "EndlessStart", "EndlessLevel" } do
		workspace:SetAttribute(a, nil)
	end
	for _, p in game:GetService("Players"):GetPlayers() do
		p:SetAttribute("EndlessTime", nil)
		p:SetAttribute("EndlessBest", nil)
	end
end

function Endless.active(): boolean
	return workspace:GetAttribute("Endless") == true
end

---------------------------------------------------------------------------
-- How bad he is at a level: Normal -> Hard -> NIGHTMARE, number by number
---------------------------------------------------------------------------
local function lerp(a: any, b: any, k: number): any
	if type(a) == "number" and type(b) == "number" then
		return a + (b - a) * k
	elseif type(a) == "table" and type(b) == "table" and type(a[1]) == "number" then
		local out = {}
		for i, v in a do
			out[i] = lerp(v, b[i] or v, k)
		end
		return out
	end
	return if k >= 1 then b else a
end

function Endless.curve(level: number): any
	local D = ctx.Config.Difficulty
	local normal = ctx.Config.Intruder
	local hard = table.clone(normal)
	for k, v in D.Hard.Intruder do
		hard[k] = v
	end
	local nightmare = table.clone(hard)
	for k, v in D.Nightmare.Intruder do
		nightmare[k] = v
	end
	local at = math.clamp((level - 1) / math.max(1, cfg().TopLevel - 1), 0, 1) * 2 -- (0 Normal, 1 Hard, 2 NIGHTMARE)
	local from, to, k = normal, hard, at
	if at > 1 then
		from, to, k = hard, nightmare, at - 1
	end
	local out = {}
	for key, v in from do
		out[key] = lerp(v, if to[key] == nil then v else to[key], k)
	end
	for key, v in to do
		if out[key] == nil then
			out[key] = v
		end
	end
	for key, v in cfg().Intruder do
		out[key] = v
	end
	-- (counts stay whole)
	out.SearchChecks = math.floor((out.SearchChecks or 2) + 0.5)
	return out
end

---------------------------------------------------------------------------
-- The clock
---------------------------------------------------------------------------
function Endless.seconds(): number
	return run and math.max(0, os.clock() - run.Start) or 0
end

function Endless.level(): number
	return run and run.Level or 1
end

-- out for good (or the run is over): that's how long they lasted
function Endless.stamp(player: Player)
	if not run or player:GetAttribute("EndlessTime") then
		return
	end
	local s = math.floor(Endless.seconds())
	player:SetAttribute("EndlessTime", s)
	-- (a revive carries the run on, but the record is how long you lasted without one: it isn't for sale)
	if not run.Revived[player] and ctx.Stats and ctx.Stats.recordEndless and ctx.Stats.recordEndless(player, s) then
		player:SetAttribute("EndlessBest", true)
	end
	if ctx.Journey then
		ctx.Journey.event(player, "Lasted", s)
	end
end

-- a revive: the clock goes on for them
function Endless.unstamp(player: Player)
	if run then
		run.Revived[player] = true
	end
	player:SetAttribute("EndlessTime", nil)
	player:SetAttribute("EndlessBest", nil)
end

---------------------------------------------------------------------------
-- Supplies
---------------------------------------------------------------------------
local function supplyModel(parent: Instance, at: Vector3, yaw: number): BasePart
	local B = ctx.Builder
	local m = Instance.new("Model")
	m.Name = "Supply"
	m.Parent = parent
	local cf = CFrame.new(at + Vector3.new(0, 0.42, 0)) * CFrame.Angles(0, yaw, 0)
	local body = B.part(m, { Name = "SupplyBox", Size = Vector3.new(1.15, 0.8, 0.85), CFrame = cf, Color = Color3.fromRGB(92, 70, 46),
		Material = Enum.Material.Wood, CanCollide = false, CanQuery = true, CastShadow = true })
	for _, y in { -0.26, 0.26 } do
		B.part(m, { Name = "SupplyStrap", Size = Vector3.new(1.19, 0.12, 0.89), CFrame = cf * CFrame.new(0, y, 0), Color = Color3.fromRGB(54, 50, 46),
			Material = Enum.Material.Metal, CanCollide = false, CanQuery = false, CastShadow = false })
	end
	B.part(m, { Name = "SupplyLatch", Size = Vector3.new(0.2, 0.24, 0.06), CFrame = cf * CFrame.new(0, 0.05, -0.46), Color = GOLD,
		Material = Enum.Material.Metal, CanCollide = false, CanQuery = false, CastShadow = false })
	local glow = Instance.new("PointLight")
	glow.Color = GOLD
	glow.Range = 9
	glow.Brightness = 1.1
	glow.Shadows = false
	glow.Parent = body
	m.PrimaryPart = body
	return body
end

local function retarget()
	if not run then
		return
	end
	for i = 1, cfg().MaxOut do
		local body = run.Out[i]
		local name = "Supply" .. i
		if body and body.Parent then
			ctx.Objectives.setTarget(name, body.Position + Vector3.new(0, 1.6, 0))
		else
			ctx.Objectives.clearTarget(name)
		end
	end
	ctx.Objectives.refresh()
end

-- what's inside, by what whoever opened it is short of
function Endless.contents(player: Player): string
	local battery = tonumber(player:GetAttribute("Battery")) or 100
	if battery < 45 and ctx.Inventory.has(player, "Flashlight") then
		return "Battery"
	end
	local pool = {}
	for _, e in cfg().Loot do
		local w = e.Weight
		if ctx.Inventory.has(player, e.Item) then
			w *= 0.35
		end
		table.insert(pool, { e.Item, w })
	end
	return ctx.Util.weighted(pool) or "EnergyDrink"
end

local LOOT_NAMES = {
	Battery = "fresh batteries", EnergyDrink = "an energy drink", PepperSpray = "pepper spray", Firecracker = "a firecracker",
	Taser = "a taser shot", Rocket = "a ROCKET",
}

local function take(player: Player, body: BasePart)
	if not run or not body.Parent then
		return
	end
	local model = body.Parent
	local at = body.Position
	for i, b in run.Out do
		if b == body then
			run.Out[i] = nil
		end
	end
	if model then
		model:Destroy()
	end
	local item = Endless.contents(player)
	if item == "Battery" then
		player:SetAttribute("Battery", 100)
	else
		ctx.Inventory.give(player, item, 1)
	end
	run.Took[player] = (run.Took[player] or 0) + 1
	if ctx.Audio then
		ctx.Audio.playAt("Pickup", at, { Caption = false })
	end
	-- (a box dragged open isn't silent)
	ctx.Noise.emit(at, cfg().OpenNoise, "Supply", player)
	ctx.Remotes.Notify:FireClient(player, string.format("%s  ·  +%d coins", (LOOT_NAMES[item] or item):gsub("^%l", string.upper), cfg().SupplyCoins), "done")
	if ctx.Journey then
		ctx.Journey.event(player, "Supply", item)
	end
	retarget()
end

-- somewhere nobody's standing: far from everyone still in it, the farther the likelier, never beside the last one
local function supplySpot(): Vector3?
	local best, bestScore = nil, -math.huge
	for _, at in ctx.Layout.CandySpots do
		local near = math.huge
		for _, p in ctx.Util.activePlayers() do
			local r = ctx.Util.getRoot(p)
			if r then
				near = math.min(near, (r.Position - at).Magnitude)
			end
		end
		local ok = near > 16 and not (ctx.Winter and ctx.Winter.near(at, 4)) -- (a present sits on it already)
		for _, b in run.Out do
			if b.Parent and (b.Position - at).Magnitude < 24 then
				ok = false
			end
		end
		if run.LastSpot and (run.LastSpot - at).Magnitude < 10 then
			ok = false
		end
		if ok then
			local score = math.min(near, 70) + math.random() * 45
			if score > bestScore then
				best, bestScore = at, score
			end
		end
	end
	return best
end

function Endless.spawnSupply(): BasePart?
	if not run then
		return nil
	end
	local slot = nil
	for i = 1, cfg().MaxOut do
		if not (run.Out[i] and run.Out[i].Parent) then
			slot = i
			break
		end
	end
	local at = slot and supplySpot()
	if not slot or not at then
		return nil
	end
	run.LastSpot = at
	local body = supplyModel(run.Folder, at, math.random() * math.pi * 2)
	run.Out[slot] = body
	ctx.Interaction.prompt(body, { Action = "Open", Object = "Supplies", Hold = 0.8, Distance = 7, Name = "SupplyPrompt" }, function(player)
		take(player, body)
	end)
	retarget()
	return body
end

---------------------------------------------------------------------------
-- The run
---------------------------------------------------------------------------
-- Director: the vote said ENDLESS. The house is built, everyone's in it, the lights go here.
function Endless.begin()
	local folder = Instance.new("Folder")
	folder.Name = "Supplies"
	folder.Parent = ctx.World.folder()
	run = { Start = os.clock(), Level = 1, Folder = folder, Out = {}, TiedAt = {}, Took = {}, Revived = {}, NextSupply = os.clock() + cfg().SupplyFirst, Hunting = false }
	workspace:SetAttribute("Endless", true)
	workspace:SetAttribute("EndlessLevel", 1)
	workspace:SetAttribute("EndlessStart", workspace:GetServerTimeNow())
	for _, door in ctx.Doors.all() do
		if door.Exterior then
			ctx.Doors.close(door)
			ctx.Doors.setLocked(door, true)
		end
	end
	for _, p in ctx.Util.sessionPlayers() do
		p:SetAttribute("EndlessTime", nil)
		p:SetAttribute("EndlessBest", nil)
		if not ctx.Inventory.has(p, "Flashlight") then
			ctx.Inventory.give(p, "Flashlight", 1)
		end
	end
	ctx.Power.setMain(false, "Intruder")
	if ctx.Director.midnight then
		ctx.Director.midnight()
	end
	ctx.Audio.playAt("PowerDown", Vector3.new(0, 8, 0))
	ctx.Escape.cutLine()
	local refs = ctx.World.refs()
	if refs.openGarageHatch then
		refs.openGarageHatch()
	end
end

local function levelUp(level: number)
	run.Level = level
	workspace:SetAttribute("EndlessLevel", level)
	local lines = ctx.Story.Endless.Levels
	ctx.Remotes.Notify:FireAllClients(string.format("LEVEL %d.  %s", level, lines[math.min(level - 1, #lines)]), "danger")
	local at = ctx.Intruder.position()
	if at then
		ctx.Audio.playAt("Roar", at, { Caption = false })
	end
	for _, p in ctx.Util.activePlayers() do
		ctx.Remotes.Shake:FireClient(p, 0.35, 0.5)
	end
end

-- Director's act tick, once a second
function Endless.tick()
	if not run or ctx.Ending.isOver() then
		return
	end
	local s = Endless.seconds()
	if not run.Hunting and s >= cfg().Grace then
		run.Hunting = true
		ctx.Intruder.setMode("Hunt")
	end
	local level = 1 + math.floor(math.max(0, s - cfg().Grace) / cfg().LevelTime)
	if level > run.Level then
		levelUp(level)
	end
	if os.clock() >= run.NextSupply then
		run.NextSupply = os.clock() + cfg().SupplyEvery
		Endless.spawnSupply()
	end
	-- the last one still in it left the game: that's the run
	local anyone = false
	for _, p in ctx.Util.sessionPlayers() do
		if not p:GetAttribute("Dead") and not p:GetAttribute("Escaped") then
			anyone = true
		end
	end
	if not anyone then
		run.EmptyFor = (run.EmptyFor or 0) + 1
		if run.EmptyFor >= 6 and not ctx.Ending.reviveOpen() then
			ctx.Ending.trigger("Endless")
		end
		return
	end
	run.EmptyFor = 0
	-- tied up: he comes back for you (nobody waits the clock out in the boiler room)
	for _, p in ctx.Util.sessionPlayers() do
		if p:GetAttribute("Captured") and not p:GetAttribute("Dead") then
			local since = run.TiedAt[p]
			if not since then
				run.TiedAt[p] = os.clock()
				ctx.Director.think(p, string.format(ctx.Story.Endless.Tied, cfg().TiedTime))
			elseif os.clock() - since >= cfg().TiedTime then
				run.TiedAt[p] = nil
				p:SetAttribute("CaughtHow", "Tied")
				ctx.Capture.finish(p)
			end
		else
			run.TiedAt[p] = nil
		end
	end
end

-- the card: how long, the record, the level it got to
function Endless.result(player: Player): any
	if not run then
		return nil
	end
	local s = tonumber(player:GetAttribute("EndlessTime")) or math.floor(Endless.seconds())
	return {
		Seconds = s,
		Text = ctx.Util.formatSeconds(s),
		Level = 1 + math.floor(math.max(0, s - cfg().Grace) / cfg().LevelTime),
		Best = tonumber(player:GetAttribute("StatEndless")),
		NewBest = player:GetAttribute("EndlessBest") == true,
		Supplies = run.Took[player] or 0,
	}
end

function Endless.supplies(player: Player): number
	return run and run.Took[player] or 0
end

function Endless.start()
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		if run and p:GetAttribute("InGame") and not p:GetAttribute("Dead") then
			Endless.stamp(p)
		end
	end)
end

Endless._run = function() -- (tests)
	return run
end

return Endless
