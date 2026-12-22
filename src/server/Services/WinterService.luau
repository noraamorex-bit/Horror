--[[
	WinterService — the winter event (v172, until Economy.Winter.Until), on the Halloween pattern.
	In the house (WinterService.build, from World.build):
	• snow over everything outside (World/Frost), lights along the porch and the eaves, a wreath by the door, one line
	  of long footprints across the lawn that stops at the wall under the attic;
	• a lit tree in the living room, stockings on the mantel: the family's four, and a fifth;
	• five presents hidden around the house every night (Layout.CandySpots); taking one pays it (Economy.addGifts: saved,
	  3 / 10 / 20 unlock the winter rewards) and a few coins; surviving the night adds two;
	• a snowman out on the front lawn. Every act it stands a little nearer the house. It never makes a sound and nothing
	  ever points at it (acts I-II stay quiet: Config.Director.QuietActs);
	• after the blackout the tree is dark like everything else; the first time someone's in the room with it in the hunt,
	  its lights come up by themselves for a moment.
	In the lobby (WinterService.lobby, from LobbyServer): snow, the lights, a big tree with one present a day to open.
	Outside the event: nothing at all.
]]

local Players = game:GetService("Players")

local Frost = require(script.Parent.Parent.World.Frost)

local Winter = {}
local ctx
local Cat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Economy"))

local V = Vector3.new
local folder: Instance? = nil
local tree: Model? = nil
local man: Model? = nil
local manCF: CFrame

-- the living room, between the bookcase and the arch to the hall, its presents towards the sofa
local TREE_AT = CFrame.lookAt(V(-11.55, 1, -11.7), V(-20, 1, -11.7))
Winter.TreeAt = TREE_AT
-- where the snowman stands in each act (looking at the house); the last one is just outside the living room's windows
local MAN = {
	Evening = V(-27, 0.5, -58),
	SmallThings = V(-25.5, 0.5, -50.5),
	SomeoneElse = V(-24.5, 0.5, -44),
	Guest = V(-24, 0.5, -36.2),
}
Winter.Man = MAN

function Winter.live(): boolean
	return Cat.winterLive()
end

local function manAt(act: string): CFrame
	local at = MAN[act] or MAN.Evening
	return CFrame.lookAt(at, V(at.X * 0.9, at.Y, -20))
end

-- tonight's presents
local function place(f: Instance)
	local rng = Random.new()
	local pool = table.clone(ctx.Layout.CandySpots)
	local chosen = {}
	while #chosen < Cat.Winter.PerNight and #pool > 0 do
		local at = table.remove(pool, rng:NextInteger(1, #pool)) :: Vector3
		local apart = true
		for _, c in chosen do
			if (c - at).Magnitude < 12 then
				apart = false
				break
			end
		end
		if apart then
			table.insert(chosen, at)
		end
	end
	for i, at in chosen do
		local m = Frost.present(f, CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), 1, i)
		m.Name = "Gift" -- (its PropKey says which store model takes its place)
		local body = m.PrimaryPart :: BasePart
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(190, 225, 255)
		glow.Range = 5
		glow.Brightness = 0.5
		glow.Shadows = false
		glow.Parent = body
		ctx.Interaction.prompt(body, { Action = "Take", Object = "Present", Distance = 6, Name = "GiftPrompt" }, function(player, prompt)
			if not body.Parent then
				return
			end
			prompt:Destroy()
			m:Destroy()
			if ctx.Audio then
				ctx.Audio.playAt("Pickup", at, { Caption = false })
			end
			-- (an admin panel pass night: the present's gone, nothing counted)
			if ctx.Admin and ctx.Admin.uncredited(player) then
				ctx.Remotes.Notify:FireClient(player, "🎁 Presents don't count on an admin panel night.", "info")
				return
			end
			local total = ctx.Economy and ctx.Economy.addGifts(player, 1) or 0
			if ctx.Economy then
				ctx.Economy.addCoins(player, Cat.Winter.Coins, true, "Gameplay", "Gift")
			end
			local nxt = Cat.nextGiftReward(total)
			local left = Winter.count()
			ctx.Remotes.Notify:FireClient(player, string.format("🎁 A present! +%d coins · %d in all%s%s", Cat.Winter.Coins, total,
				nxt and string.format(" · %s at %d", nxt.Name, nxt.Gifts) or "",
				left > 0 and string.format(" · %d more in the house", left) or ""), "info")
			if ctx.Journey then
				ctx.Journey.event(player, "Gift", total)
			end
		end)
	end
end

local function kids(): { Instance }
	return folder and folder:GetChildren() or {}
end

function Winter.count(): number
	local n = 0
	for _, d in kids() do
		if d.Name == "Gift" then
			n += 1
		end
	end
	return n
end

-- is there a present within `r` studs of `at` (ENDLESS puts its supplies on the same spots)
function Winter.near(at: Vector3, r: number): boolean
	for _, d in kids() do
		if d.Name == "Gift" and d:IsA("Model") and d.PrimaryPart and (d.PrimaryPart.Position - at).Magnitude < r then
			return true
		end
	end
	return false
end

local function inHouse(p: Vector3): boolean
	return p.X > -40.6 and p.X < 66.6 and p.Z > -30.6 and p.Z < 30.6
end

-- returns the parts it put inside the house (World keeps them with its dressing: dress_test checks they're out of the way)
function Winter.build(root: Instance): { BasePart }
	folder, tree, man = nil, nil, nil
	if not Winter.live() then
		return {}
	end
	Frost.cover(root, inHouse)
	local f = Instance.new("Folder")
	f.Name = "Winter"
	f.Parent = root
	folder = f
	-- outside: the porch and the eaves lit, icicles, the wreath, drifts along the curbs
	local lights = Instance.new("Folder")
	lights.Name = "OutsideLights"
	lights.Parent = f
	Frost.string(lights, V(-6, 12.45, -39.1), V(10, 12.45, -39.1), 0.5)
	Frost.string(lights, V(-41, 27.6, -32.9), V(41, 27.6, -32.9), 0.7, 2.7)
	Frost.icicles(f, V(-5.8, 12.45, -38.98), V(9.8, 12.45, -38.98), 5)
	Frost.wreath(f, CFrame.lookAt(V(6.9, 6.4, -30.85), V(6.9, 6.4, -40)), 2)
	for _, x in { -5, 9 } do
		local p = ctx.Builder.part(lights, { Name = "PorchGlow", Size = V(0.2, 0.2, 0.2), CFrame = CFrame.new(x, 11.6, -39.4), Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
		local l = Instance.new("PointLight")
		l.Range = 14
		l.Brightness = 0.6
		l.Color = x < 0 and Color3.fromRGB(255, 120, 90) or Color3.fromRGB(130, 200, 255)
		l.Shadows = false
		l:SetAttribute("Lit", true)
		l.Parent = p
	end
	for _, b in { { -68.45, -70.6 }, { -96.0, -93.6 } } do
		ctx.Builder.box(f, "SnowBank", V(-260, 0.3, math.min(b[1], b[2])), V(260, 0.78, math.max(b[1], b[2])), Frost.Snow, Enum.Material.Snow, { CanCollide = false, CanQuery = false, CastShadow = false })
	end
	-- someone came across the lawn. Nobody went back
	local prints = Instance.new("Folder")
	prints.Name = "LawnPrints"
	prints.Parent = f
	-- (between the lawn's tree and the walk, up to the gap in the bushes under the office window; it used to go through the tree)
	Frost.prints(prints, V(18, 0.5, -61), V(26, 0.5, -34.4))
	-- inside
	tree = Frost.tree(f, TREE_AT, 8.7)
	ctx.Builder.part(f, { Name = "TreeCollider", Size = V(2.6, 6, 2.6), CFrame = TREE_AT * CFrame.new(0, 3, 0.35), Transparency = 1, CastShadow = false })
	local STOCK = {
		{ -9.3, Color3.fromRGB(150, 30, 34) }, { -10.6, Color3.fromRGB(40, 84, 56) }, { -11.9, Color3.fromRGB(150, 30, 34) }, { -13.2, Color3.fromRGB(40, 84, 56) },
		{ -14.7, Color3.fromRGB(78, 68, 56), true }, -- (the fifth: sacking, longer than the others)
	}
	for _, s in STOCK do
		Frost.stocking(f, CFrame.lookAt(V(s[3] and -36.78 or -36.83, 8.45, s[1]), V(-20, 8.45, s[1])), s[2], s[3] and Color3.fromRGB(60, 52, 44) or Color3.fromRGB(232, 228, 216), s[3] and 2 or 1.5)
	end
	local indoors = {}
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") and inHouse(d.Position) then
			table.insert(indoors, d)
		end
	end
	-- the snowman
	manCF = manAt("Evening")
	man = Frost.snowman(f, manCF)
	place(f)
	-- the house's power runs the lights
	ctx.Power.onChanged(function(on)
		Frost.light(f, on)
	end, f)
	return indoors
end

-- the snowman, moved (part by part: the store model in it comes along)
local function moveMan(to: CFrame)
	local m = man
	if not m or not m.Parent then
		return
	end
	local from = manCF
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = to * from:Inverse() * d.CFrame
		end
	end
	manCF = to
end

function Winter.manAt(): CFrame?
	return man and man.Parent and manCF or nil
end

-- is anyone out front, to see it go?
local function watched(): boolean
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") and p:GetAttribute("InGame") and not ctx.Rooms.isInside(r.Position) then
			return true
		end
	end
	return false
end

function Winter.onAct(act: string)
	if not man or not MAN[act] then
		return
	end
	local m = man
	task.spawn(function()
		for _ = 1, 30 do
			if m ~= man or workspace:GetAttribute("Act") ~= act then
				return
			end
			if not watched() then
				moveMan(manAt(act))
				return
			end
			task.wait(3)
		end
	end)
end

-- the hunt: someone in the living room, and the dead tree lights up for a moment
local function treeWakes()
	local f, t = folder, tree
	while f and f.Parent and t and t.Parent and workspace:GetAttribute("Act") == "Guest" do
		task.wait(1)
		if workspace:GetAttribute("Power") ~= false then
			continue
		end
		for _, p in ctx.Util.activePlayers() do
			local r = ctx.Util.getRoot(p)
			local room = r and ctx.Rooms.find(r.Position)
			if r and room and room.Name == "Living" and (r.Position - TREE_AT.Position).Magnitude > 6 then
				task.wait(1.5)
				for _, step in { { true, 0.12 }, { false, 0.2 }, { true, 0.08 }, { false, 0.35 }, { true, 2.6 }, { false, 0 } } do
					if not t.Parent or (workspace:GetAttribute("Power") ~= false) then
						return
					end
					Frost.light(t, step[1])
					if step[2] == 2.6 and ctx.Audio then
						ctx.Audio.playAt("MusicBox", TREE_AT.Position + V(0, 3, 0), { Caption = false, Volume = 0.35, Duration = 2.6 })
					end
					task.wait(step[2])
				end
				if ctx.Journey then
					ctx.Journey.event(p, "TreeLit", 1)
				end
				return
			end
		end
	end
end
Winter._treeWakes = treeWakes

function Winter.init(c)
	ctx = c
	ctx.Winter = Winter
end

function Winter.start()
	local told = false
	workspace:GetAttributeChangedSignal("Act"):Connect(function()
		local act = workspace:GetAttribute("Act")
		if act == "Lobby" then
			told = false
			return
		end
		if not Winter.live() then
			return
		end
		Winter.onAct(act)
		if act == "Guest" then
			task.delay(20, treeWakes)
		elseif act == "Evening" and not told then
			told = true
			task.delay(40, function()
				if workspace:GetAttribute("Act") ~= "Evening" or Winter.count() == 0 then
					return
				end
				for _, p in Players:GetPlayers() do
					if p:GetAttribute("InGame") then
						ctx.Remotes.Notify:FireClient(p, "🎁 WINTER: 5 presents are hidden in the house tonight. Find them for winter rewards!", "info")
					end
				end
			end)
		end
	end)
end

---------------------------------------------------------------------------
-- The lobby
---------------------------------------------------------------------------
-- `at`: the lobby's origin. Everything's under `root`, which is already built
function Winter.lobby(c, root: Instance, at: Vector3)
	if not Winter.live() then
		return
	end
	Frost.cover(root)
	local f = Instance.new("Folder")
	f.Name = "Winter"
	f.Parent = root
	-- the big tree on the lawn, left of the circles, a present under it for everyone once a day
	local base = CFrame.lookAt(at + V(-25, 0.5, 6.5), at + V(-6, 0.5, 12))
	local big = Frost.tree(f, base, 15)
	Frost.dress(big)
	c.Builder.part(f, { Name = "TreeCollider", Size = V(4.4, 10, 4.4), CFrame = base * CFrame.new(0, 5, 0.6), Transparency = 1, CastShadow = false })
	local gift = Frost.present(f, base * CFrame.new(2.6, 0, -6.2), 2.4, 2)
	gift.Name = "DailyPresent"
	Frost.dress(gift)
	local body = gift.PrimaryPart :: BasePart
	local glow = Instance.new("PointLight")
	glow.Range = 10
	glow.Brightness = 1
	glow.Color = Color3.fromRGB(255, 226, 180)
	glow.Parent = body
	-- (the words over it are each player's own: client Winter)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PresentPrompt"
	prompt.ActionText = "Open"
	prompt.ObjectText = "Today's present"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		Winter.open(c, player)
	end)
	-- lights along the porch and the eave, a wreath, a snowman, one line of prints up to the house
	Frost.string(f, at + V(-10.8, 13.1, -32), at + V(10.8, 13.1, -32), 0.5)
	Frost.string(f, at + V(-27, 25.2, -37.9), at + V(27, 25.2, -37.9), 0.7, 2.7)
	Frost.icicles(f, at + V(-10.6, 13.2, -32.1), at + V(10.6, 13.2, -32.1), 9)
	Frost.dress(Frost.wreath(f, CFrame.lookAt(at + V(0, 7.4, -39.3), at + V(0, 7.4, 0)), 2.2))
	Frost.dress(Frost.snowman(f, CFrame.lookAt(at + V(20, 0.5, -30), at + V(4, 0.5, -10))))
	-- (out of the dark behind the signs, to the corner of the house; clear of the tree, the circles and the hedge)
	Frost.prints(f, at + V(-50, 0.5, -5), at + V(-27.6, 0.5, -38.4))
end

function Winter.open(c, player: Player): any
	local got = c.Economy and c.Economy.openPresent(player)
	if not got then
		c.Remotes.Notify:FireClient(player, "🎁 You've opened today's present. There's a new one tomorrow.", "info")
		return nil
	end
	c.Remotes.Notify:FireClient(player, string.format("🎁 %s +%d coins and %d present%s%s", got.Name and (string.upper(got.Name) .. "!") or "Today's present:", got.Coins, got.Gifts, got.Gifts == 1 and "" or "s",
		got.Next and string.format(" · %d in all, %s at %d", got.Total, got.Next.Name, got.Next.Gifts) or ""), "done")
	if c.Journey and c.Journey.lobbyMark then
		c.Journey.lobbyMark(player, "Present")
	end
	return got
end

return Winter
