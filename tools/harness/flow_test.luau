--[[
	flow_test (v188, the owner: "the dialogue and its flow is really messy"): a whole night's words, in the order and at the moment a player gets them. Every thought,
	conversation line, text message, note, caption and act card, with the clock, for a night played at a normal pace.
		lune run flow_test.luau [players 1-4] [seed]
	It checks that no two of them land on top of each other, that act II's thread comes in order, and that nothing reads the objective
	box out loud.
	">" marks a line that came within 3 s of the one before it, on the same player's screen.
]]
local H = require("./env")
local args = require("@lune/process").args
local N = tonumber(args[1]) or 1
math.randomseed(tonumber(args[2]) or 4)
local T = 1000
H.clock = function() return T end
H.schedule = true
local ok, err = pcall(function()
	H.services.RunService.IsStudio = function() return false end
	local ctx: any = {}
	for _, k in { "Config", "Rooms", "Sounds", "Story", "Util" } do ctx[k] = H.load("RS/Shared/" .. k) end
	ctx.Builder = H.load("Server/World/Builder")
	ctx.Layout = H.load("Server/World/Layout")
	local players = {}
	local T0 = T
	local lastAt, lastKind = 0, ""
	local crowded, said = {}, {}
	local act = ""
	local function out(kind: string, text: string)
		local now = T - T0
		print(string.format("%s%4d:%02d  %-9s %s", now - lastAt < 3 and "> " or "  ", now // 60, math.floor(now % 60), kind, text))
		-- (lines of one conversation follow each other; a cutscene, a card or a notice covers what's under it)
		local talk = kind == "says" or kind == "HIM" or kind == "PEEK" or kind == "CUT" or kind == "NOTICE" or kind == "CARD"
		if not talk and now - lastAt < 3 and now > 1 and lastKind ~= "HIM" and lastKind ~= "CUT" and lastKind ~= "PEEK" then
			table.insert(crowded, string.format("%.0f s: %s", now, text))
		end
		assert(not text:find("What next", 1, true), "the box is read out loud: " .. text)
		table.insert(said, text)
		if kind ~= "PEEK" then
			lastAt, lastKind = now, kind
		end
	end
	local boxed = nil
	local function take(k, a, b, c)
		if k == "Thought" then out("think", a)
		elseif k == "Notify" then out("note", tostring(a))
		elseif k == "Caption" then
			-- (sound captions are off unless turned on; what people say on a phone line isn't one)
			if not (type(a) == "string" and a:sub(1, 1) == "[") then out("caption", tostring(a)) end
		elseif k == "Chapter" then out("CARD", tostring(a) .. " / " .. tostring(b))
		elseif k == "Dialogue" and a then
			out("says", (a.Speaker or "?") .. ": " .. a.Text .. (a.Choices and ("   {" .. table.concat(a.Choices, " | ") .. "}") or ""))
		elseif k == "HisVoice" then out("HIM", tostring(a))
		elseif k == "Notice" then out("NOTICE", a.Title)
		elseif k == "Cutscene" then out("CUT", tostring(a and a.Name))
		elseif k == "Peeker" then if a then out("PEEK", "(he may look round a corner)") end
		end
	end
	ctx.Remotes = setmetatable({}, { __index = function(t, k)
		local r = { OnServerEvent = H.signal() }
		r.FireClient = function(_, p, a, b, c) if p == players[1] then take(k, a, b, c) end end
		r.FireAllClients = function(_, a, b, c) take(k, a, b, c) end
		rawset(t, k, r)
		return r
	end })
	local ORDER = { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "PlayerState=PlayerStateService", "Hiding=HidingService", "Capture=CaptureService", "Objectives=ObjectiveService", "Dialogue=DialogueService", "Phone=PhoneService", "Escape=EscapeService", "Chat=ChatService", "Ending=EndingService", "Revive=ReviveService", "Admin=AdminService", "Cutscene=CutsceneService", "Heartbeat=HeartbeatService" }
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
	local V, CF = H.roblox.Vector3.new, H.roblox.CFrame
	local roles = { { "Host", "Jamie Whitaker" }, { "Tinkerer", "Riley Chen" }, { "Runner", "Morgan Hale" }, { "Observer", "Casey Brooks" } }
	for i = 1, N do
		local p = H.wrap(H.roblox.Instance.new("Player"))
		p.Name = "P" .. i
		rawset(p, "UserId", i)
		rawset(p, "DisplayName", "P" .. i)
		local char = H.Instance.new("Model")
		for _, n in { "HumanoidRootPart", "Head" } do local q = H.Instance.new("Part", char); q.Name = n end
		local hum = H.Instance.new("Humanoid", char); hum.Health = 100
		rawset(p, "Character", char)
		rawset(p, "Parent", H.workspaceRoot)
		p:SetAttribute("InGame", true)
		players[i] = p
	end
	H.services.Players.GetPlayers = function() return players end
	local function tick(sec) for _ = 1, math.floor(sec * 10 + 0.5) do H.services.RunService.Heartbeat:Fire(0.1); T += 0.1; H.runDue() end end
	local function put(pos, look)
		for i, p in players do
			local r = ctx.Util.getRoot(p)
			local at = pos + V((i - 1) * 1.5, 0, 0)
			r.CFrame = CF.new(at) * CF.Angles(0, math.atan2(-(look.X - at.X), -(look.Z - at.Z)), 0)
			p.Character:FindFirstChild("Head").CFrame = r.CFrame * CF.new(0, 1.5, 0)
		end
	end
	T0 = T
	ctx.Director.adminStart("Normal")
	for i, p in players do p:SetAttribute("Role", roles[i][1]); p:SetAttribute("RoleName", roles[i][2]) end
	local O = ctx.Objectives
	local function did(what) print("            --- " .. what) end
	-- act I: the menu, the call, popcorn, the windows
	put(V(-24, 4, 22), V(-24, 4, 8)); tick(20)
	did("reads the menu"); O.step("OrderPizza", "Menu"); tick(12)
	did("calls Tony's"); H.task.spawn(ctx.Escape.useLandline or function() O.complete("OrderPizza") end, players[1]); tick(20)
	if not O.isDone("OrderPizza") then O.complete("OrderPizza") end
	did("popcorn"); O.step("Popcorn", "Bag"); tick(15); O.step("Popcorn", "Cook"); tick(20)
	put(V(26, 18, -20), V(26, 18, -28)); did("guest window"); tick(6); O.step("Windows", "GuestFront"); tick(12)
	put(V(2, 18, 10), V(2, 18, -20)); tick(8)
	put(V(24, 18, 20), V(24, 18, 28)); did("Lily's window"); O.step("Windows", "LilyBack")
	-- (the doorbell; the answers picked after 3 s)
	for _ = 1, 130 do
		tick(1)
		if O.has("Door") and not O.isDone("Door") then break end
	end
	put(V(2, 4, -20), V(2, 4, -30)); tick(6)
	did("opens the door"); ctx.Doors.open(ctx.Doors.get("FrontDoor"), players[1])
	local upFor = 0
	for _ = 1, 1200 do
		tick(0.1)
		upFor += 0.1
		if upFor > 3 then upFor = 0; ctx.Remotes.DialogueChoice.OnServerEvent:Fire(players[1], 2) end
		if ctx.Director.getAct() ~= "Evening" then break end
	end
	-- act II
	put(V(-24, 4, 22), V(-24, 4, 8)); tick(18)
	for _, id in { "BackDoor", "GarageSide" } do
		did("locks " .. id)
		local d = ctx.Doors.get(id); ctx.Doors.setLocked(d, true); ctx.Director.onDoorLockChanged(d, players[1]); tick(12)
	end
	put(V(-24, 4, -8), V(-24, 4, -20))
	local newsAt, asked = nil, 0
	for i = 1, 400 do
		tick(1)
		if ctx.Director.getAct() ~= "SmallThings" then break end
		if i % 6 == 0 then ctx.Remotes.PhoneReply.OnServerEvent:Fire(players[1], 1) end
		if O.has("Investigate") and not O.isDone("Investigate") and i % 8 == 0 then
			did("goes up to look"); put(V(2, 18, 10), V(2, 18, -20)); tick(10); put(V(-24, 4, -8), V(-24, 4, -20))
		end
		if O.has("News") and not O.isDone("News") then
			newsAt = newsAt or i
			if i == newsAt + 15 then did("the TV, channel 7"); O.step("News", "TV"); O.step("News", "Ch7") end
			if i == newsAt + 45 then did("watched it"); O.step("News", "Watch"); ctx.Director.onNewsWatched(players) end
		end
		if O.has("Bedtime") and not O.isDone("Bedtime") then
			asked += 1
			if asked == 14 then did("brushes teeth"); put(V(18, 18, -8), V(18, 18, -4)); O.step("Bedtime", "Teeth") end
		end
	end
	tick(75)
	local at = 0
	local S = ctx.Story
	local thread = { S.Thoughts.Objectives.LockUp, S.MomNews.Texts[1], S.MomNews.Texts[2], S.MomNews.Thought, S.Okafor.Body,
		N == 1 and S.Okafor.Alone or S.Okafor.Lines[1][2], N == 1 and S.Thoughts.Events.FootstepsUpstairs or S.Banter.React.FootstepsUpstairs.Lines[1][2],
		S.Thoughts.Events.InvestigateDone, S.MomNews.Goodnight, S.Thoughts.Objectives.Bedtime }
	for _, want in thread do
		local found = nil
		for i, t in said do
			if i > at and t:find(want, 1, true) then found = i; break end
		end
		assert(found, "act II, in its place: " .. want)
		at = found
	end
	assert(#crowded == 0, "on top of what came before: " .. table.concat(crowded, " / "))
end)
print(ok and "FLOW OK" or ("FLOW FAIL: " .. tostring(err)))
for i, e in H.errors do if i < 6 then print("ERR", tostring(e):sub(1, 300)) end end
