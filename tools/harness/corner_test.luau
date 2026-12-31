-- corner_test (v188, the owner: "Make it so like we see him rarely peeking at us from a turn and when we look at him he slowly goes
-- away. And we can't see him after that"): in the real house, from every spot players walk through and eight ways of looking,
-- Corners.pick gives a corner often enough to use, and every one it gives is right: he's wholly out of sight behind it, one side step
-- shows his face, he's on your floor, inside the house, and not standing in the furniture. (The rest: client_test, quiet_test.)
local H = require("./env")
local Sim = require("./navsim")
local ok, err = pcall(function()
	H.services.RunService.IsStudio = function() return false end
	local ctx: any = {}
	for _, k in { "Config", "Rooms", "Sounds", "Story", "Util", "Corners" } do ctx[k] = H.load("RS/Shared/" .. k) end
	ctx.Builder = H.load("Server/World/Builder")
	ctx.Layout = H.load("Server/World/Layout")
	ctx.Remotes = setmetatable({}, { __index = function() return { FireClient = function() end, FireAllClients = function() end, OnServerEvent = H.signal() } end })
	local names = {}
	for _, name in { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "PlayerState=PlayerStateService", "Hiding=HidingService", "Capture=CaptureService", "Objectives=ObjectiveService", "Dialogue=DialogueService", "Phone=PhoneService", "Escape=EscapeService", "Chat=ChatService", "Ending=EndingService" } do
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
	Sim.install(H)
	local V = H.roblox.Vector3.new
	H.services.TweenService.Create = function(_, obj, _, goal)
		return { Completed = H.signal(), Cancel = function() end, Play = function()
			for k, v in goal do
				obj[k] = v
				local sig = rawget(obj, "__signals")
				if k == "Value" and sig and sig.Changed then sig.Changed:Fire(v) end
			end
		end }
	end
	-- (half the inside doors open, as they are a few minutes into a night)
	local n = 0
	for _, d in ctx.Doors.all() do
		if not d.Exterior then
			n += 1
			if n % 2 == 0 then ctx.Doors.open(d, "Test") end
		end
	end
	Sim.index()
	local params = { FilterDescendantsInstances = {} } :: any
	local cast = function(a, b) return Sim.raycast(a, b - a, params) end
	local list = ctx.Corners.list(ctx.Layout)
	local spots, found, views, ducks, used, byRoom = 0, 0, 0, 0, {}, {}
	for i, node in ctx.Layout.Nodes do
		local floorY = node.Pos.Y - 3
		local room = ctx.Rooms.find(node.Pos)
		if not room or ctx.Rooms.floorOf(node.Pos) == "Attic" then continue end
		spots += 1
		local hits = 0
		local eye = V(node.Pos.X, floorY + 5.2, node.Pos.Z)
		local near = ctx.Corners.near(list, eye, floorY)
		for k = i % 2, 7, 2 do
			local look = V(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
			views += 1
			local c = ctx.Corners.pick(near, eye, look, floorY, params)
			if c then
				found += 1
				hits += 1
				used[c.Id] = (used[c.Id] or 0) + 1
				local at = string.format("%s from %.0f %.0f %.0f looking %d, %s", room.Name, eye.X, eye.Y, eye.Z, k, c.Id)
				assert(cast(eye, c.Hidden + V(0, 5, 0)) and cast(eye, c.Hidden + V(0, 8, 0)), at .. ": hidden, he's out of sight")
				assert(not cast(eye, c.Out + V(0, 6.2, 0)) or not cast(eye, c.Out + V(0, 7.3, 0)), at .. ": his face shows")
				assert(ctx.Rooms.find(c.Hidden + V(0, 3, 0)), at .. ": inside the house")
				assert((c.Out - c.Hidden).Magnitude < 5.5, at .. ": a step or two")
			end
		end
		byRoom[room.Name] = (byRoom[room.Name] or 0) + hits
	end
	local rooms, ids = {}, {}
	for k, v in byRoom do table.insert(rooms, k .. " " .. v) end
	for k, v in used do table.insert(ids, k .. " " .. v) end
	table.sort(rooms) table.sort(ids)
	print(string.format("%d corners in the house; %d spots, %d views, one to use in %d (%.0f%%)", #list, spots, views, found, 100 * found / views))
	print(table.concat(rooms, ", "))
	print(table.concat(ids, ", "))
	assert(found / views > 0.08, "corners are there to be used")

	-- the peek itself, on a player's device, with his real body: he eases round, watches; looked at, he draws back the way he came; and
	-- then nothing: no hit, no shake, no scream. Every frame he's in the open is one of him moving, never a jump
	local fs = require("@lune/fs")
	local asset = H.roblox.deserializeModel(fs.readFile("../../assets/Creature.rbxm"))[1]
	local cam = H.Instance.new("Camera")
	H.camera = cam
	local plr = H.wrap(H.roblox.Instance.new("Player"))
	plr.Parent = H.workspaceRoot
	H.services.Players.LocalPlayer = plr
	H.services.Players.GetPlayers = function() return { plr } end
	local heard, sent, shook = {}, {}, 0
	local cc: any = { Config = ctx.Config, Corners = ctx.Corners, Util = { creature = function() return nil end },
		SkinPose = H.load("RS/Shared/SkinPose"), CreaturePose = H.load("RS/Shared/CreaturePose"),
		Remotes = { Peeker = { FireServer = function(_, w) table.insert(sent, w) end, OnClientEvent = H.signal() } },
		Effects = { playSound = function(n) table.insert(heard, n) end, shake = function() shook += 1 end } }
	local Prank = H.load("Client/Controllers/Prank")
	cc.Creature = { poseCopy = function(m, g, t, seed, o) cc.Posed = { g, o } return true end }
	cc.Prank = { bodyCopy = function()
		local m = H.Instance.new("Model")
		local body = H.Instance.new("Part")
		body.Name, body.Size, body.Parent = "Body", V(3, 9.8, 2), m
		m.PrimaryPart = body
		local flame = H.Instance.new("Part")
		flame.Name, flame.Parent = "LFlame", m
		cc.Him = m
		return m
	end }
	local Peeker = H.load("Client/Controllers/Peeker")
	Peeker.init(cc)
	-- (angles, not lookAt: lune's flips a view toward +Z)
	local function aim(at, dir)
		cam.CFrame = H.roblox.CFrame.new(at) * H.roblox.CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0) * H.roblox.CFrame.Angles(math.atan2(dir.Y, math.sqrt(dir.X ^ 2 + dir.Z ^ 2)), 0, 0)
	end
	local tested = { Seen = 0, Missed = 0, Quick = 0 }
	for _, node in ctx.Layout.Nodes do
		if tested.Seen >= 2 then break end
		local room = ctx.Rooms.find(node.Pos)
		if not room or (room.Name ~= "Hallway" and room.Name ~= "Kitchen" and room.Name ~= "UpperHall") then continue end
		local floorY = node.Pos.Y - 3
		local eye = V(node.Pos.X, floorY + 5.2, node.Pos.Z)
		for k = 0, 7 do
			local look = V(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
			local c, duck = ctx.Corners.pick(ctx.Corners.near(list, eye, floorY), eye, look, floorY, params)
			if not c then continue end
			for _, how in { "Seen", "Missed", "Quick" } do
				table.clear(heard)
				local t, last, jumps, shown = 0, nil, 0, 0
				local at = eye
				Peeker._clock = function() return t end
				Peeker._frame = function()
					t += 1 / 30
					-- looks at him from 1.8 s on (or never; or walks right at him)
					local to = c.Out + V(0, 8, 0) - at
					if how == "Quick" and t > 1.8 then at += (c.Out - at) * V(1, 0, 1) * 0.06 end
					aim(at, how ~= "Missed" and t > 1.8 and to or -look)
					local b = cc.Him and cc.Him:FindFirstChild("Body")
					if b then
						if last and (b.Position - last).Magnitude > 0.5 then jumps += 1 end
						last = b.Position
						if Sim.raycast(eye, b.Position + V(0, 3.4, 0) - eye, params) == nil then shown += 1 end
					end
					return 1 / 30
				end
				aim(eye, look)
				local got = Peeker.play(c, duck, 0, params)
				assert(got == (how == "Quick" and "Seen" or how), how .. ": " .. got)
				assert(jumps == 0, "he moves, he never jumps: " .. jumps)
				assert(cc.Posed[1] == "Peek" and math.abs(cc.Posed[2].Lean) < 0.05, "stood up straight again, out of sight")
				assert(not cc.Him.Parent and not Peeker.isShowing(), "gone")
				assert(shook == 0, "nothing shakes")
				for _, n in heard do assert(n == "Floorboard" or n == "Footstep", "only a board and his soft steps: " .. n) end
				if how == "Missed" then assert(t > Peeker.GiveUp, "he waits to be found") elseif how == "Seen" then assert(t > 1.8 + 2.5 and t < 9, "slowly: " .. t) end
				tested[how] += 1
			end
			break
		end
	end
	assert(tested.Seen >= 2, "tried")
	print("the peek: seen, missed and walked up to OK", tested.Seen)
	-- the server's side: one an act, to someone who can see him; the real one near: not then; seen: that's it for the act
	local Peeks = H.load("Server/Director/Peeks")
	local asked = {}
	local T = 100
	ctx.Remotes = { Peeker = { FireClient = function(_, p, o) table.insert(asked, { p, o }) end } }
	local thought = {}
	ctx.Director = { think = function(_, l) table.insert(thought, l) end, logTruth = function() end }
	ctx.PlayerState = { addNerve = function() end }
	local hunting, himAt = false, nil
	ctx.Intruder = { isHunting = function() return hunting end, position = function() return himAt end }
	ctx.Util = setmetatable({ activePlayers = function() return { plr } end, isAlive = function() return true end, getRoot = function() return { Position = V(2, 4, -20) } end }, { __index = ctx.Util })
	ctx.Config.TimeScale = 1
	Peeks.init(ctx)
	local cfg = ctx.Config.Director.Peek
	cfg.At = { Evening = 0, SomeoneElse = 0 }
	cfg.Retry = 0
	Peeks.onAct("Evening")
	Peeks.tick(function() return false end)
	assert(#asked == 0, "not while something else is going on")
	Peeks.tick(function() return true end)
	assert(#asked == 1 and #asked[1][2].Corners == #list, "asked, with the house's corners")
	local scared = 0
	Peeks.answer(plr, "None", function() scared += 1 end)
	Peeks.tick(function() return true end)
	assert(#asked == 2 and scared == 0, "no corner fitted: another try")
	Peeks.answer(plr, "Seen", function() scared += 1 end)
	Peeks.tick(function() return true end)
	assert(#asked == 2 and scared == 1, "seen: that's the one for this act")
	hunting, himAt = true, V(2, 4, 0)
	Peeks.onAct("SomeoneElse")
	Peeks.tick(function() return true end)
	assert(#asked == 2, "the real one's too near: there's one of him")
	himAt = V(30, 18, 25)
	Peeks.tick(function() return true end)
	assert(#asked == 3, "far away: he may")
	Peeks.onAct("Guest")
	himAt = V(2, 4, 0)
	Peeks.tick(function() return true end)
	assert(#asked == 4 and asked[4][2] == nil, "he's coming: called off")
	print("when and who OK")
end)
print(ok and "CORNER OK" or ("CORNER FAIL: " .. tostring(err)))
