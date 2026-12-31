--[[
	piano_test (v179): somebody at the piano. It only starts with nobody in the living room, someone to hear it and him well away; it stops
	when he comes near; it's seen from the room and the arch, not from hiding; whoever looks gets the turn, everyone else "Gone"; and it
	only ever plays in the dark, once. And the house's voice: the radios, the boards overhead, the hush.
]]
local H = require("./env")
local T = 1000
H.clock = function() return T end
H.schedule = true
local function tick(sec) for _ = 1, math.floor(sec * 20 + 0.5) do T += 0.05; H.runDue() end end
local ok, err = pcall(function()
	local V3 = H.roblox.Vector3.new
	local P = H.load("Server/Director/Piano")
	local sent, played, nerve = {}, {}, {}
	local him = V3(30, 5, 20)
	local people = {}
	local function person(name, at, attrs)
		local p = { Name = name, At = at, A = attrs or {} }
		function p:GetAttribute(k) return self.A[k] end
		table.insert(people, p)
		return p
	end
	local rooms = H.load("RS/Shared/Rooms")
	local ctx = {
		Config = H.load("RS/Shared/Config"),
		Intruder = { position = function() return him end },
		Rooms = rooms,
		Util = {
			activePlayers = function() return people end,
			getRoot = function(p) return p.At and { Position = p.At } or nil end,
		},
		Remotes = { Piano = { FireClient = function(_, p, kind) table.insert(sent, p.Name .. ":" .. kind) end } },
		Audio = { playAt = function(n) table.insert(played, n) return { Stop = function() table.insert(played, "stop") end } end },
		PlayerState = { addNerve = function(p, n) nerve[p.Name] = n end },
	}
	if rooms.init then pcall(rooms.init, ctx) end
	P.init(ctx)
	local a = person("A", V3(0, 4, -5))
	assert(P.ready(), "nobody in the room, him across the house: it can start")
	him = V3(-20, 4, -10)
	assert(not P.ready(), "not with him in the room")
	him = V3(30, 4, 20)
	a.At = V3(-24, 4, -10)
	assert(not P.ready(), "not while someone's in the living room")
	assert(P.watching(a), "in the room: he's seen")
	a.A.Hiding = true
	assert(not P.watching(a), "not from hiding")
	a.A.Hiding = nil
	a.At = V3(-20, 4, 5)
	assert(P.watching(a), "through the kitchen arch, close by")
	a.At = V3(-20, 18, -5)
	assert(not P.watching(a), "not from the floor above")
	print("piano: when and who OK")

	-- it plays; A walks in; B, upstairs, doesn't see it
	local b = person("B", V3(0, 18, 0))
	a.At = V3(0, 4, -5)
	local W = H.unwrap(H.workspaceRoot)
	W:SetAttribute("Act", "SomeoneElse")
	W:SetAttribute("Power", false)
	ctx.Config.Director.Piano = { From = 0.1, For = 6, Look = 0.1, Calm = 0 }
	local scares = 0
	P.onAct("SomeoneElse", function() return true end, function() scares += 1 end)
	tick(1.2)
	assert(table.find(played, "PianoGhost") and table.find(sent, "A:Play") and table.find(sent, "B:Play"), "it plays, for everyone")
	P.onAct("Guest", function() return true end, function() scares += 1 end)
	W:SetAttribute("Act", "Guest")
	tick(0.3)
	assert(P.isPlaying(), "and goes on into the last act")
	a.At = V3(-24, 4, -8)
	tick(1)
	assert(table.find(sent, "A:Turn") and not table.find(sent, "B:Turn") and table.find(sent, "B:Gone"), "A gets the turn, B only the silence")
	assert(table.find(played, "stop") and not table.find(played, "PianoSlam"), "the music breaks off, and no crash (v188)")
	assert(scares == 1 and nerve.A == -12 and nerve.B == nil, "one scare, for the one who looked")
	local n = #sent
	tick(1.5)
	assert(#sent == n and not P.isPlaying(), "once a night")
	print("piano: the turn OK")

	-- a new night: he walks up to it himself: it breaks off, nobody's scared
	table.clear(sent)
	a.At, him = V3(0, 4, -5), V3(30, 4, 20)
	W:SetAttribute("Act", "Evening")
	P.onAct("Evening", function() return true end, function() scares += 1 end)
	W:SetAttribute("Act", "SomeoneElse")
	P.onAct("SomeoneElse", function() return true end, function() scares += 1 end)
	tick(1.5)
	assert(table.find(sent, "A:Play"), "it plays again the next night")
	him = V3(-20, 4, -5)
	tick(0.6)
	assert(table.find(sent, "A:Gone") and scares == 1, "there's only one of him")
	print("piano: only one of him OK")

	-- the house's voice
	local plr = H.roblox.Instance.new("Player")
	H.services.Players.LocalPlayer = plr
	local HV = H.load("Client/Controllers/HouseVoice")
	assert(HV.radio(0, 0) == 1 and HV.radio(60, 0) == 0 and HV.radio(20, 0) > HV.radio(30, 0), "a radio's louder the closer he is")
	assert(HV.radio(10, 14) < HV.radio(10, 0) * 0.5, "through a floor, fainter")
	assert(HV.overhead(5, 14, 6) and not HV.overhead(5, 14, 0) and not HV.overhead(5, 0, 6) and not HV.overhead(30, 14, 6), "overhead: above you, near, moving")
	local Sounds = H.load("RS/Shared/Sounds")
	for _, t in HV.Tones do assert(Sounds.get(t[1]) and Sounds.get(t[1]).Looped, "a looped tone: " .. t[1]) end
	local D = H.load("Client/Controllers/Dread")
	assert(D.quiet() == 0, "no hush until he's seen someone")

	-- and it runs: a player in the dark kitchen, a radio beside them, the clock ticking, him walking up
	local R = H.roblox
	local WW = H.workspaceRoot
	plr:SetAttribute("InGame", true)
	W:SetAttribute("Power", false)
	W:SetAttribute("Act", "SomeoneElse")
	local function part(name, at, parent)
		local q = H.Instance.new("Part")
		q.Name, q.Position, q.Anchored = name, at, true
		q.Parent = parent
		return q
	end
	local radio = part("OldRadio", V3(-30, 5, 12), WW)
	H.services.CollectionService:AddTag(radio, "HouseRadio")
	local face = part("ClockFace", V3(-22, 5, 12), WW)
	local ct = H.Instance.new("Sound")
	ct.Name, ct.Parent = "ClockTick", face
	ct.Playing = true
	local model = H.Instance.new("Model")
	model.Name, model.Parent = "Curtis", WW
	local hroot = part("HumanoidRootPart", V3(35, 5, 20), model)
	local made, heard = {}, {}
	local fake = {
		Sounds = Sounds, Rooms = rooms, Config = ctx.Config,
		HUD = { caption = function(t) table.insert(heard, t) end },
		Effects = {
			localSound = function(n, parent)
				local q = { Name = n, Parent = parent, Playing = false, Volume = 0 }
				function q:Play() self.Playing = true end
				q.Resume = q.Play
				function q:Pause() self.Playing = false end
				function q:Destroy() end
				made[n] = made[n] or {}
				table.insert(made[n], q)
				return q
			end,
			playSound = function(n) table.insert(heard, n) end,
		},
	}
	H.camera = { CFrame = R.CFrame.new(-26, 5, 14) }
	W:SetAttribute("IntruderState", "Patrol")
	D.init(fake); HV.init(fake); D.start(); HV.start()
	local function frames(sec) for _ = 1, math.floor(sec * 20) do T += 0.05; H.services.RunService.Heartbeat:Fire(0.05); H.runDue() end end
	frames(4)
	assert(D.him(), "he's found")
	assert(made.RadioTuning and made.RadioTuning[1].Volume < 0.01, "him across the house: the radio's silent")
	assert(ct.Playing, "the clock ticks")
	assert(made.CellarDrips == nil or made.CellarDrips[1].RollOffMaxDistance < 60, "a tone has a reach")
	hroot.Position = V3(-28, 5, 20)
	frames(3)
	assert(made.RadioTuning[1].Volume > 0.2, "him in the kitchen: it hisses, " .. made.RadioTuning[1].Volume)
	assert(table.find(heard, "[An old radio hisses to life]"), "captioned")
	assert(not ct.Playing, "the clock has stopped")
	W:SetAttribute("IntruderState", "Glare")
	frames(0.5)
	assert(D.quiet() == 1 and made.RadioTuning[1].Volume < 0.02, "the hush")
	frames(3)
	assert(D.quiet() == 0 and made.RadioTuning[1].Volume > 0.2, "and back " .. D.quiet() .. " " .. made.RadioTuning[1].Volume)
	-- upstairs, over your head
	W:SetAttribute("IntruderState", "Patrol")
	for i = 1, 60 do hroot.Position = V3(-30 + i * 0.1, 19, 14); frames(0.05) end
	assert(table.find(heard, "OverheadCreak"), "the boards creak overhead")
	hroot.Position = V3(35, 5, 20)
	frames(3)
	assert(ct.Playing and made.RadioTuning[1].Volume < 0.02, "gone: the clock goes on, the radio dies")
end)
print(ok and "PIANO OK" or ("PIANO FAIL: " .. tostring(err)))
