-- winter_test: the winter event (shared Winter, World/Frost, WinterService, EconomyService presents).
-- The words: every rainy line becomes a snowy one, nothing left over. Presents: saved, added onto another server's, 3 / 10 /
-- 20 unlock the winter rewards, surviving pays 2, the card's line; the lobby's present once a day, more at Christmas.
-- The world: snow outside, nothing changed indoors, autumn gone; the tree and the fifth stocking; five presents; the snowman
-- a little nearer every act, never while someone's out there; dark after the blackout. After the event: nothing.
local H = require("./env")
local R = H.roblox
local V3 = R.Vector3.new
local T = 1000
H.clock = function() return T end
H.schedule = true
function H.run(sec) for _ = 1, math.ceil(sec / 0.1) do T += 0.1; H.runDue() end end

local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in v do t[k] = copy(x) end
	return t
end
local saved = {}
local fakeStore = {
	GetAsync = function(_, key) return copy(saved[key]) end,
	UpdateAsync = function(_, key, fn)
		local new = fn(copy(saved[key]))
		if new ~= nil then saved[key] = copy(new) end
		return copy(saved[key])
	end,
}
H.services.DataStoreService = { GetDataStore = function() return fakeStore end, GetOrderedDataStore = function() return nil end }

local ok, err = pcall(function()
	local fired = {}
	local ctx: any = {}
	ctx.Config = H.load("RS/Shared/Config")
	ctx.Rooms = H.load("RS/Shared/Rooms")
	ctx.Sounds = H.load("RS/Shared/Sounds")
	ctx.Story = H.load("RS/Shared/Story")
	ctx.Util = H.load("RS/Shared/Util")
	ctx.Remotes = setmetatable({}, { __index = function(t, k)
		local r = { FireClient = function(_, p, a) table.insert(fired, { k, p, a }) end, FireAllClients = function() end, OnServerEvent = H.signal() }
		rawset(t, k, r)
		return r
	end })
	ctx.Stats = { addReviveCredit = function() return true end, refresh = function() end, setBeam = function() end }
	ctx.Inventory = { give = function() end }
	local E = H.load("Server/Services/EconomyService")
	E.init(ctx)
	local Cat = E.Catalog
	Cat.Winter.Until = os.time() + 86400 * 3 -- (the event is on, whatever today is)

	local ws = H.unwrap(H.workspaceRoot)
	-- 1. the words
	local W = H.load("RS/Shared/Winter")
	assert(W.live(), "live")
	local before = {}
	local function walk(t, path, fn, seen)
		seen = seen or {}
		if seen[t] then return end
		seen[t] = true
		for k, v in t do
			if type(v) == "string" then fn(path .. "." .. tostring(k), v) elseif type(v) == "table" then walk(v, path .. "." .. tostring(k), fn, seen) end
		end
	end
	walk(ctx.Story, "Story", function(p, s) before[p] = s end)
	assert(W.apply(ctx.Story), "applied")
	local changed, left = 0, {}
	walk(ctx.Story, "Story", function(p, s)
		if before[p] ~= s then changed += 1 end
		local l = " " .. string.lower(s) .. " "
		for _, w in { "rain", "rains", "raining", "flood", "flooded", "flooding", "soaked" } do
			if string.find(l, "%A" .. w .. "%A") then table.insert(left, p .. ": " .. string.sub(s, 1, 90)) end
		end
		assert(not string.find(s, "%%%%"), "no stray escapes: " .. s)
	end)
	assert(changed >= 18, "lines changed: " .. changed)
	assert(#left == 0, "still raining in:\n" .. table.concat(left, "\n"))
	assert(W._swap("CREEK ROAD: FLASH FLOOD WARNING until 6 AM (100%)") == "CREEK ROAD: BLIZZARD WARNING until 6 AM (100%)", "one line")
	print("words ok: " .. changed .. " lines")

	-- 2. presents
	local p = H.wrap(R.Instance.new("Player"))
	rawset(p, "UserId", 41)
	H.services.Players.GetPlayers = function() return { p } end
	H.services.Players.GetPlayerByUserId = function(_, id) return id == 41 and p or nil end
	E._load(p)
	local prev = 0
	for _, id in Cat.Winter.Steps do
		local c = Cat.cosmetic(id)
		assert(c and c.Event == "Winter" and c.Gifts > prev and c.How, id .. ": an earned winter cosmetic")
		prev = c.Gifts
	end
	assert(Cat.nextGiftReward(0).Id == "Beam_Aurora" and Cat.nextGiftReward(20) == nil, "next reward")
	assert(E.addGifts(p, 2) == 2 and p:GetAttribute("Gifts") == 2 and not E.owns(p, "Beam_Aurora"), "2 presents")
	E._save(41)
	saved.u41.Gifts += 4 -- (another server found 4 meanwhile)
	E.addGifts(p, 1)
	E._save(41)
	assert(saved.u41.Gifts == 7 and E.gifts(p) == 7, "added onto what's saved: " .. tostring(saved.u41.Gifts))
	assert(E.owns(p, "Beam_Aurora"), "3: the flashlight colour")
	E.addGifts(p, 3)
	assert(E.owns(p, "Trail_Snow") and not E.owns(p, "Title_Naughty"), "10: the trail")
	E.addGifts(p, 10)
	assert(E.owns(p, "Title_Naughty"), "20: the title")
	E.resetNight()
	local g0 = E.gifts(p)
	local r = E.nightRewards(p, { Seconds = 600, Survived = true })
	assert(E.gifts(p) == g0 + Cat.Winter.Survive and r.Gifts.Tonight == Cat.Winter.Survive and r.Gifts.Total == E.gifts(p), "surviving pays, and the card says so")
	assert(r.Candy == nil, "no Halloween line")
	-- the lobby's present
	local WS = H.load("Server/Services/WinterService")
	local c0, g1 = E.coins(p), E.gifts(p)
	fired = {}
	local got = WS.open(ctx, p)
	assert(got and E.coins(p) == c0 + got.Coins and E.gifts(p) == g1 + got.Gifts, "today's present pays")
	assert(p:GetAttribute("PresentDay") == Cat.day(), "and it's marked for the client")
	assert(WS.open(ctx, p) == nil and E.coins(p) == c0 + got.Coins, "once a day")
	assert(string.find(fired[#fired][3], "tomorrow", 1, true), "and says when the next is")
	E._save(41)
	assert(saved.u41.Present == Cat.day(), "saved")
	assert(Cat.presentOf(math.floor(1798200000 / 86400)).Coins == 300, "Christmas Day (25 Dec 2026) is the big one")
	assert(Cat.presentOf(5).Coins == Cat.Winter.Daily.Coins, "any other day")
	-- the code
	assert(Cat.newestCode(Cat.Codes[#Cat.Codes].Until and 1798200000).Code == "SNOW", "SNOW is on the chip")
	assert(Cat.newestCode(1799150401).Code == "HIDE", "after the event the chip goes back to the one before")
	assert(Cat.code("snow", 1799150401) == nil, "and SNOW stops working")
	print("presents ok")

	-- 3. the house
	ctx.Economy = E
	ctx.Builder = H.load("Server/World/Builder")
	ctx.Layout = H.load("Server/World/Layout")
	for _, name in { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "Hiding=HidingService", "Escape=EscapeService", "Capture=CaptureService", "PlayerState=PlayerStateService", "Phone=PhoneService" } do
		local key, file = name:match("(%w+)=(%w+)")
		ctx[key] = H.load("Server/Services/" .. file)
	end
	ctx.Objectives = H.load("Server/Services/ObjectiveService")
	ctx.Director = { getAct = function() return "Evening" end, logTruth = function() end, onDiscovery = function() end, think = function() end, onItem = function() end, onHide = function() end }
	ctx.World = H.load("Server/World/World")
	for _, k in { "Audio", "Noise", "Interaction", "Inventory", "Power", "Doors", "Hiding", "Escape", "Capture", "PlayerState", "Phone", "World", "Objectives" } do
		ctx[k].init(ctx)
	end
	WS.init(ctx)
	assert(ctx.Winter == WS, "on ctx")
	ctx.World.build()
	local root = H.unwrap(ctx.World.folder())
	local w = root:FindFirstChild("Winter")
	assert(w, "the winter things")
	local snowy, leaves, pumpkins, slabs = 0, 0, 0, 0
	for _, d in root:GetDescendants() do
		if d.Name == "Lawn" then assert(d.Material == R.Enum.Material.Snow, "white lawns") snowy += 1 end
		if d.Name == "Leaf" and d:IsA("BasePart") and d.CFrame.Position.Y < 0.6 then leaves += 1 end
		if d.Name == "Pumpkin" and d:IsA("Model") and d:GetPivot().Position.Z < -30 then pumpkins += 1 end
		if d.Name == "RoofSnow" then
			slabs += 1
			local lo, hi = d.CFrame.Position - d.Size / 2, d.CFrame.Position + d.Size / 2
			assert(d.Size.X > 80 or hi.X < -40 or lo.X > 40.2 or hi.Z < -30.2 or lo.Z > 30.2, "none poking into a room: " .. tostring(lo) .. " " .. tostring(hi))
		end
		if d:IsA("BasePart") and d.Material == R.Enum.Material.Snow then
			local q = d.CFrame.Position
			assert(not (q.X > -40 and q.X < 66 and q.Z > -30 and q.Z < 30 and q.Y > 1.2 and q.Y < 27 and not (q.X > 39 and q.Y > 15)), "no snow indoors: " .. d.Name .. " " .. tostring(q))
		end
		if d.Name == "Roof" and d:IsA("BasePart") and d.ClassName == "Part" and d.Size.X > 80 then
			assert(d.Material ~= R.Enum.Material.Snow, "from the attic the roof is still a roof")
		end
	end
	assert(snowy > 0 and leaves == 0 and pumpkins == 0 and slabs >= 6, string.format("lawns %d, leaves %d, pumpkins %d, roof snow %d", snowy, leaves, pumpkins, slabs))
	local stock = 0
	for _, d in w:GetChildren() do if d.Name == "Stocking" then stock += 1 end end
	assert(stock == 5, "four stockings, and a fifth")
	-- his footprints cross open snow: not through the lawn's tree, not under the bushes (they did, until 22 Dec)
	local steps, solid = {}, {}
	for _, d in root:GetDescendants() do
		if d.Name == "SnowPrint" then
			table.insert(steps, d.CFrame.Position)
		elseif d:IsA("BasePart") and (d.Name == "Trunk" or d.Name == "Root" or (d.Parent and d.Parent.Name == "Shrub") or d.Name == "Shrub") then
			table.insert(solid, { d.CFrame.Position, math.max(d.Size.X, d.Size.Z) / 2, d.CFrame.Position.Y - math.max(d.Size.Y, 0) / 2 })
		end
	end
	assert(#steps > 40 and #solid > 0, "prints: " .. #steps)
	for _, q in steps do
		for _, o in solid do
			local flat = V3(q.X - o[1].X, 0, q.Z - o[1].Z).Magnitude
			assert(o[3] > 3 or flat > o[2], "a footprint inside something at " .. tostring(q))
		end
	end
	local tree = w:FindFirstChild("ChristmasTree")
	assert(tree and tree:GetAttribute("PropKey") == "ChristmasTree", "the tree")
	-- the tree's box is the store model's shape (5.5 x 10.6 x 6.4): the swap fills it instead of shrinking
	local pv = tree.WorldPivot
	local mn, mx = V3(99, 99, 99), V3(-99, -99, -99)
	for _, d in tree:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz in { -1, 1 } do
				local q = pv:PointToObjectSpace(d.CFrame:PointToWorldSpace(V3(sx * d.Size.X / 2, sy * d.Size.Y / 2, sz * d.Size.Z / 2)))
				mn, mx = V3(math.min(mn.X, q.X), math.min(mn.Y, q.Y), math.min(mn.Z, q.Z)), V3(math.max(mx.X, q.X), math.max(mx.Y, q.Y), math.max(mx.Z, q.Z))
			end end end
		end
	end
	local sz = mx - mn
	assert(sz.Y > 8.2 and sz.Y < 9.4 and mn.Y > -0.05 and sz.X / sz.Y > 0.48 and sz.Z / sz.Y > 0.55, "the tree's box: " .. tostring(sz))
	-- not on his patrol nodes
	for _, n in ctx.Layout.Nodes do
		assert((V3(n.Pos.X, 0, n.Pos.Z) - V3(WS.TreeAt.X, 0, WS.TreeAt.Z)).Magnitude > 4 or math.abs(n.Pos.Y - 4) > 5, "off his nodes")
	end
	-- presents: five, on checked spots, apart
	assert(WS.count() == Cat.Winter.PerNight, "five presents")
	local prompts = {}
	for _, d in w:GetDescendants() do if d:IsA("ProximityPrompt") and d.Name == "GiftPrompt" then table.insert(prompts, d) end end
	assert(#prompts == 5, "each with its prompt")
	local body = prompts[1].Parent
	assert(WS.near(H.wrap(body).Position, 2) and not WS.near(V3(0, 500, 0), 2), "near() knows where they are")
	print("house ok")

	-- 4. the snowman: nearer each act, never seen going
	local order = { "Evening", "SmallThings", "SomeoneElse", "Guest" }
	local z = -100
	for _, a in order do
		assert(WS.Man[a].Z > z, "nearer the house in " .. a)
		z = WS.Man[a].Z
	end
	local function manBall()
		for _, d in w:FindFirstChild("Snowman"):GetDescendants() do if d.Name == "SnowBall" then return d.CFrame.Position end end
	end
	local char = H.wrap(R.Instance.new("Model"))
	local hrp = R.Instance.new("Part"); hrp.Name = "HumanoidRootPart"; hrp.CFrame = R.CFrame.new(-20, 4, -10); hrp.Parent = H.unwrap(char)
	rawset(p, "Character", char)
	p:SetAttribute("InGame", true)
	local at0 = manBall()
	ws:SetAttribute("Act", "SmallThings")
	WS.onAct("SmallThings")
	H.run(1)
	local at1 = manBall()
	assert(at1.Z > at0.Z + 5 and math.abs(at1.X - WS.Man.SmallThings.X) < 0.5, "act II: it moved up")
	hrp.CFrame = R.CFrame.new(-10, 4, -50) -- (someone's out in the yard)
	ws:SetAttribute("Act", "SomeoneElse")
	WS.onAct("SomeoneElse")
	H.run(2)
	assert((manBall() - at1).Magnitude < 0.01, "not while someone could see it go")
	hrp.CFrame = R.CFrame.new(-20, 4, -10)
	H.run(4)
	assert(manBall().Z > at1.Z + 5, "as soon as nobody is")
	print("snowman ok")

	-- 5. the blackout: everything lit goes dark, and back
	local function litParts()
		local n = 0
		for _, d in w:GetDescendants() do
			if d:IsA("BasePart") and d.Material == R.Enum.Material.Neon then n += 1 end
			if d:IsA("PointLight") and d:GetAttribute("Lit") and d.Enabled then n += 1 end
		end
		return n
	end
	local Frost = H.load("Server/World/Frost")
	assert(litParts() > 40, "lit: " .. litParts())
	Frost.light(H.wrap(w), false)
	assert(litParts() == 0, "dark: " .. litParts())
	Frost.light(H.wrap(w), true)
	assert(litParts() > 40, "and back")
	-- the hunt: he's in, the power's out, someone's in the living room; the tree lights up once, by itself, and dies
	Frost.light(H.wrap(w), false)
	ws:SetAttribute("Power", false)
	ws:SetAttribute("Act", "Guest")
	ctx.Audio.playAt = function(name) table.insert(fired, { "sound", name }) end
	hrp.CFrame = R.CFrame.new(-26, 4, -10)
	ctx.Util.activePlayers = function() return { p } end
	fired = {}
	H.task.spawn(WS._treeWakes)
	local most = 0
	for _ = 1, 80 do
		H.run(0.1)
		most = math.max(most, litParts())
	end
	local tune = false
	for _, e in fired do if e[1] == "sound" and e[2] == "MusicBox" then tune = true end end
	assert(most > 20 and tune, "the tree woke: " .. most)
	assert(litParts() == 0, "and went dark again")
	print("lights ok")

	-- 5b. (v176) names on the stockings, cookies and Lily's letter, the present nobody bought
	local names = {}
	for _, d in w:GetDescendants() do
		if d:IsA("TextLabel") and d.Parent.Parent.Name == "StockingName" then table.insert(names, d.Text) end
	end
	table.sort(names)
	assert(table.concat(names, " ") == "DAD JAMIE LILY MOM me", "whose stockings: " .. table.concat(names, " "))
	local st = w:FindFirstChild("SantaTable")
	local function cookiesLeft()
		local n = 0
		for _, d in st:GetChildren() do if d.Name == "Cookie" and d.Transparency < 0.5 then n += 1 end end
		return n
	end
	local function read()
		fired = {}
		local pr = st:FindFirstChild("LetterPrompt", true)
		H.wrap(pr).Triggered:Fire(p)
		for _, e in fired do if e[1] == "Document" then return e[3] end end
	end
	ctx.Rooms = H.load("RS/Shared/Rooms")
	hrp.CFrame = R.CFrame.new(-26, 4, -10) -- (in the living room)
	Frost.eaten(H.wrap(st), 5)
	assert(cookiesLeft() == 5 and read() == "SantaNote", "five cookies, Lily's letter")
	ws:SetAttribute("Act", "SmallThings")
	WS.onAct("SmallThings")
	H.run(4)
	assert(cookiesLeft() == 5, "nobody sees them go")
	hrp.CFrame = R.CFrame.new(-20, 4, 15) -- (the kitchen)
	H.run(4)
	assert(cookiesLeft() == 3, "fewer: " .. cookiesLeft())
	assert(ctx.Story.Documents.SantaNote and ctx.Story.Documents.SantaAnswer, "both letters exist")
	assert(WS.box() == nil, "no big present before the dark")
	ws:SetAttribute("Act", "Guest")
	hrp.CFrame = R.CFrame.new(-26, 4, -10)
	WS.onAct("Guest")
	H.run(4)
	assert(WS.box() == nil and cookiesLeft() == 3, "not while someone's in the room")
	hrp.CFrame = R.CFrame.new(-20, 4, 15)
	H.run(4)
	assert(cookiesLeft() == 0 and read() == "SantaAnswer", "all gone, and an answer")
	local big = WS.box()
	assert(big, "the present nobody bought")
	-- it stands on free floor: nothing solid of the house inside it, and not in anyone's way
	local bc, half = WS.BoxAt * R.CFrame.new(0, 2.4, 0), Frost.BoxSize / 2 - V3(0.25, 0.3, 0.25)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and not d:IsDescendantOf(H.unwrap(big)) then
			local q = bc:PointToObjectSpace(d.CFrame.Position)
			local s0 = d.Size / 2
			local reach = math.min(s0.X, s0.Y, s0.Z)
			if s0.Magnitude < 6 and math.abs(q.X) < half.X + reach and math.abs(q.Y) < half.Y + reach and math.abs(q.Z) < half.Z + reach then
				error("the big present stands in " .. d:GetFullName() .. " " .. tostring(q))
			end
		end
	end
	for _, n in ctx.Layout.Nodes do
		assert((V3(n.Pos.X, 0, n.Pos.Z) - V3(WS.BoxAt.X, 0, WS.BoxAt.Z)).Magnitude > 4 or math.abs(n.Pos.Y - 4) > 5, "off his nodes")
	end
	-- near it: it knocks, once. Opened: the lid up, him out of it, a pay for everyone in the room, the box stays open
	fired = {}
	ctx.Intruder = { position = function() return V3(20, 18, 0) end }
	ctx.PlayerState = { addNerve = function(_, n) table.insert(fired, { "nerve", n }) end }
	local noise = 0
	ctx.Noise = { emit = function() noise += 1 end }
	ctx.Director.think = function(_, line) table.insert(fired, { "think", line }) end
	hrp.CFrame = R.CFrame.new(-19, 4, -8)
	H.run(5)
	local knocks = 0
	for _, e in fired do if e[1] == "sound" and e[2] == "Knock" then knocks += 1 end end
	assert(knocks == 3, "three knocks from inside: " .. knocks)
	local lidPart
	for _, d in H.unwrap(big):GetChildren() do if d.Name == "BoxLid" then lidPart = d end end
	local y0, c2, g2 = lidPart.CFrame.Position.Y, E.coins(p), E.gifts(p)
	fired = {}
	rawset(p, "Parent", H.services.Players)
	H.task.spawn(WS.openBox, p)
	H.run(2.4)
	assert(lidPart.CFrame.Position.Y > y0 + 1, "the lid's up")
	local out
	for _, e in fired do if e[1] == "GiftBox" then out = e[3] end end
	assert(out and (out.Position - WS.BoxAt.Position).Magnitude < 4, "he stands up out of it")
	assert(litParts() > 20, "with the tree lit behind him")
	H.run(6)
	assert(litParts() == 0, "then dark")
	assert(E.coins(p) >= c2 + Cat.Winter.Box.Coins and E.gifts(p) == g2 + Cat.Winter.Box.Gifts and noise == 1, string.format("it pays, and it is loud: %d %d noise %d", E.coins(p) - c2, E.gifts(p) - g2, noise))
	WS.openBox(p)
	H.run(6)
	assert(E.gifts(p) == g2 + Cat.Winter.Box.Gifts, "once")
	-- his Christmas lines, and what he wears
	assert(table.find(ctx.Story.HisLines.Murmur, "I hung my stocking, too."), "his lines")
	for _, k in { "Jingle1", "Jingle2", "Jingle3", "SilentNight", "GiftLid" } do assert(ctx.Sounds.get(k), k) end
	local Rig = H.load("Server/Intruder/Rig")
	local him = Rig.build(ctx.Builder)
	local holly, bells = 0, 0
	for _, d in him:GetDescendants() do
		if d.Name == "HollyLeaf" or d.Name == "HollyBerry" then holly += 1 end
		if d.Name == "Bell" then bells += 1 end
	end
	assert(him:GetAttribute("Skinned") ~= true or (holly >= 10 and bells == 4), "holly " .. holly .. ", bells " .. bells)
	print("the present ok (" .. holly .. " holly, " .. bells .. " bells)")

	-- 6. after the event: nothing
	Cat.Winter.Until = os.time() - 1
	ctx.Power.reset()
	ctx.World.build()
	root = H.unwrap(ctx.World.folder())
	assert(root:FindFirstChild("Winter") == nil and WS.count() == 0, "no winter")
	for _, d in root:GetDescendants() do
		if d.Name == "Lawn" then assert(d.Material == R.Enum.Material.Grass, "grass again") end
	end
	assert(WS.open(ctx, p) == nil, "no present")
	local S2 = { A = "Heavy rain continues" }
	assert(not W.apply(S2) and S2.A == "Heavy rain continues" and W.text("flood warning") == "flood warning", "and the rain's back")
	E.resetNight()
	assert(E.nightRewards(p, { Seconds = 600, Survived = true }).Gifts == nil, "no line on the card")
	print("after the event ok")
end)
print(ok and "WINTER OK" or ("WINTER FAIL: " .. tostring(err)))
for _, e in H.errors do print(e) end
