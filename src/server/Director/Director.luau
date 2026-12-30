--[[
	Director — the night's pacing.

	• Lobby: ready-up, countdown, roles.
	• Acts: Evening -> SmallThings -> SomeoneElse -> Guest, each with Min/Max lengths.
	• Tension (0-100): rises with events, sightings and chases, decays over time. Events are only
	  scheduled while tension is under the act's ceiling, so quiet stretches happen on purpose.
	• Guaranteed beats have deadlines; the rest come from a weighted pool whose conditions hold.
	• The truth log: every strange thing that actually happened, with the in-game time.
]]

local Players = game:GetService("Players")

local Events = require(script.Parent.Events)
local Delivery = require(script.Parent.Delivery)
local NightPlan = require(script.Parent.NightPlan)
local AtticRun = require(script.Parent.AtticRun)
local Piano = require(script.Parent.Piano)
local lastChores: { string }? = nil -- this server's last night's chores (the next night draws others)
local Perception = require(script.Parent.Parent.Intruder.Perception)

local Director = {}
local ctx
local D: any = Director

Director.Perception = Perception

local ACT_ORDER = { "Evening", "SmallThings", "SomeoneElse", "Guest" }

-- guaranteed beats per act: { event id, deadline as a fraction of the act's Max }
-- (v126, the owner: "I barely saw the monster once throughout the run": every sighting is a beat now,
-- not left to chance: him in the yard in act I; at the window and staring down the hall in act II)
-- (v144, the owner: "Way too many scares there is like one every single room. Also they aren't even scary. Check doors
-- that is your only reference. Make it 1-2 scares the whole run before blackout.") Before the blackout the acts are quiet,
-- Doors-style: the house's own sounds and the story, and exactly two scares: the room scare in act I
-- (Config.Director.Apparition.FirstAt, Director.firstScare) and HallStare late in act II. Act I has no scheduled beat;
-- act II's are the footsteps upstairs (they start "Check upstairs"), the TV's alert (the news) and HallStare.
local BEATS = {
	Evening = {},
	SmallThings = { { "FootstepsUpstairs", 0.25 }, { "TVAlert", 0.5 }, { "HallStare", 0.8 } },
}

local state: any = {}

local function fresh()
	return {
		Act = "Lobby",
		ActStart = os.clock(),
		GameStart = nil,
		Tension = 0,
		Truth = {},
		Logged = {},
		Fired = {},
		LastFired = {},
		InRoom = {}, -- (v132) player -> the room they're in (false: none), for the room scare
		ApparitionRooms = {}, -- room name -> true once it's had its scare tonight
		NextEventAt = 0,
		NextLightning = os.clock() + 15,
		Ready = {},
		Countdown = nil,
		Discovered = false,
		ActEnding = false,
		Participants = {},
		ThinkBusyUntil = 0,
		BanterDone = {},
		Evidence = {},
	}
end

function Director.init(c)
	ctx = c
	Perception.init(c)
	state = fresh()
	AtticRun.init(c)
	Piano.init(c)
end

function Director.reset()
	state = fresh()
	AtticRun.reset()
	workspace:SetAttribute("Act", "Lobby")
	workspace:SetAttribute("Midnight", nil)
	workspace:SetAttribute("ClockMinutes", Director.clockMinutes())
end

---------------------------------------------------------------------------
-- Queries
---------------------------------------------------------------------------
function Director.chores(): { string }
	return state.Chores or NightPlan.Classic
end

function Director.getAct(): string
	return state.Act
end

local function scaled(minutes: number): number
	return minutes * 60 * ctx.Config.TimeScale
end

-- an act's Min/Max minutes: shorter build-up on a night where everyone has played before
local function actLimits(name: string): any
	local cfg = ctx.Config.Acts[name]
	if not cfg then
		return nil
	end
	local k = (state.Veteran and ctx.Config.VeteranPace and ctx.Config.VeteranPace[name]) or 1
	return { Min = cfg.Min * k, Max = cfg.Max * k }
end

local function elapsed(): number
	return state.GameStart and (os.clock() - state.GameStart) or 0
end

-- (v183) New Year's Eve: is tonight one of those nights?
local function newYear(): boolean
	return ctx.Winter ~= nil and ctx.Winter.newYear ~= nil and ctx.Winter.newYear()
end

-- midnight: the lights go on the countdown's last second, and the sky goes off (client NewYear)
function Director.midnight()
	if newYear() and not state.MidnightAt then
		state.MidnightAt = os.clock()
		workspace:SetAttribute("Midnight", true)
		workspace:SetAttribute("ClockMinutes", Director.clockMinutes())
	end
end

function Director.clockMinutes(): number
	if newYear() then
		if state.MidnightAt then
			return (os.clock() - state.MidnightAt) / 60 * ctx.Config.ClockRate / ctx.Config.TimeScale
		end
		return math.min(23 * 60 + 59, ctx.Config.NewYearClock + elapsed() / 60 * ctx.Config.ClockRate / ctx.Config.TimeScale)
	end
	return ctx.Config.ClockStartMinutes + elapsed() / 60 * ctx.Config.ClockRate / ctx.Config.TimeScale
end

function Director.clockString(): string
	return ctx.Util.clockString(Director.clockMinutes())
end

-- (a veterans' night that skips straight to the blackout: no place for a newcomer)
function Director.isSkipping(): boolean
	return state.SkipToBlackout == true
end

-- can someone who arrives now still join this night? The first two acts, until bedtime (the
-- blackout comes soon after): late arrivals from the lobby (MatchService) and friends who follow
function Director.lateJoinOpen(): boolean
	if state.Endless then
		return false
	end
	return state.Act == "Evening" or (state.Act == "SmallThings" and not state.BedtimeGiven and not state.SkipToBlackout)
end

function Director.isEndless(): boolean
	return state.Endless == true
end

function Director.elapsedSeconds(): number
	return elapsed()
end

-- seconds since the blackout act began (0 before it)
function Director.huntSeconds(): number
	return state.HuntStart and (os.clock() - state.HuntStart) or 0
end

function Director.elapsedString(): string
	return ctx.Util.formatSeconds(elapsed())
end

function Director.getTruthLog()
	return state.Truth
end

function Director.tension(): number
	return state.Tension
end

function Director.addTension(n: number)
	state.Tension = math.clamp(state.Tension + n, 0, 100)
end

---------------------------------------------------------------------------
-- Truth log
---------------------------------------------------------------------------
function Director.logTruth(id: string)
	if state.Logged[id] or state.Act == "Lobby" then
		return
	end
	local text = ctx.Story.Truths[id]
	if not text then
		return
	end
	state.Logged[id] = true
	table.insert(state.Truth, { Time = Director.clockString(), Text = text, Id = id })
	if ctx.Config.Debug then
		print("[Truth] " .. id)
	end
end

function Director.logTruthRaw(text: string)
	if state.Act == "Lobby" then
		return
	end
	table.insert(state.Truth, { Time = Director.clockString(), Text = text })
end

---------------------------------------------------------------------------
-- Inner monologue
---------------------------------------------------------------------------
-- players: a list, a single Player, or nil for everyone in the night
-- footsteps crossing the ceiling right above one player (the floor above theirs: the attic, from
-- upstairs), slow and heavy, then nothing; the line comes after
function Director.ceilingSteps(): boolean
	local Y = ctx.Layout.Y
	for _, p in ctx.Util.activePlayers() do
		local root = ctx.Util.getRoot(p)
		local floor = root and ctx.Rooms.floorOf(root.Position)
		local above = (floor == "Ground" and Y.Upstairs) or (floor == "Upstairs" and Y.Attic) or nil
		if root and above then
			local look = root.CFrame.LookVector
			local dir = Vector3.new(look.X, 0, look.Z)
			dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(1, 0, 0)
			-- (from behind you, over your head, on ahead of you)
			local start = Vector3.new(root.Position.X, above + 0.5, root.Position.Z) - dir * 7
			task.spawn(function()
				for i = 0, 6 do
					ctx.Audio.playAt(i == 0 and "FootstepsAbove" or "Footstep", start + dir * (i * 2.4), {
						Caption = i == 0,
						CaptionText = "[Slow footsteps cross the ceiling above you]",
						Pitch = 0.78,
						Range = 60,
						Volume = 0.9,
					})
					task.wait(0.82 + (i == 4 and 0.5 or 0))
				end
				ctx.Audio.playAt("HouseCreak1", start + dir * 16, { Caption = false, Range = 50 })
				Director.logTruth("CeilingSteps")
				task.wait(1.4)
				Director.think(p, ctx.Story.Thoughts.Events.CeilingSteps)
			end)
			return true
		end
	end
	return false
end

function Director.think(players, line: string?, alongside: boolean?)
	if not line then
		return
	end
	local text, hint = line:match("^(.-)|(%w+)$")
	text = text or line
	local list = players
	if list == nil then
		list = ctx.Util.sessionPlayers()
	elseif typeof(list) == "Instance" then
		list = { list }
	end
	local sent = false
	for _, p in list do
		if p:GetAttribute("InGame") and not p:GetAttribute("Escaped") then
			ctx.Remotes.Thought:FireClient(p, text, hint)
			sent = true
		end
	end
	if sent and not alongside then
		-- each line holds the screen for a while; texts and banter wait for it to clear
		-- (alongside: a different line shown to the others at the same moment)
		state.ThinkBusyUntil = math.max(state.ThinkBusyUntil or 0, os.clock()) + ctx.Config.Thoughts.Duration + 0.5
	end
end

-- nothing is being said: no thought line on screen and no conversation for a moment
function Director.isQuiet(): boolean
	local gap = ctx.Config.Thoughts.QuietGap or 2.5
	if os.clock() < (state.ThinkBusyUntil or 0) + gap then
		return false
	end
	return not ctx.Dialogue or ctx.Dialogue.quietFor() >= gap
end

-- once per player per key
--[[
	(v139) A reaction to a scare: "Did a chair just fall over?" after you've just seen it fall said
	nothing new and buried the scare in text. Reactions now come at most once per
	Config.Thoughts.ReactGap seconds per player, and only to those it's new to; the scare itself
	speaks for itself the rest of the time.
]]
function Director.react(players, line: string?)
	if not line then
		return
	end
	local list = players
	if list == nil then
		list = ctx.Util.sessionPlayers()
	elseif typeof(list) == "Instance" then
		list = { list }
	end
	state.ReactAt = state.ReactAt or {}
	local gap = ctx.Config.Thoughts.ReactGap or 45
	local t = os.clock()
	local out = {}
	for _, p in list do
		if t - (state.ReactAt[p] or -1e9) >= gap then
			state.ReactAt[p] = t
			table.insert(out, p)
		end
	end
	if #out > 0 then
		Director.think(out, line)
	end
end

function Director.reactNear(position: Vector3, radius: number, line: string?)
	local list = {}
	for _, p in ctx.Util.activePlayers() do
		local root = ctx.Util.getRoot(p)
		if root and (root.Position - position).Magnitude <= radius then
			table.insert(list, p)
		end
	end
	Director.react(list, line)
end

function Director.thinkOnce(player: Player, key: string, line: string?)
	state.Thought = state.Thought or {}
	local seen = state.Thought[player] or {}
	state.Thought[player] = seen
	if seen[key] then
		return
	end
	seen[key] = true
	Director.think(player, line)
end

-- everyone within `radius` of a point
function Director.thinkNear(position: Vector3, radius: number, line: string?)
	local list = {}
	for _, p in ctx.Util.activePlayers() do
		local root = ctx.Util.getRoot(p)
		if root and (root.Position - position).Magnitude <= radius then
			table.insert(list, p)
		end
	end
	Director.think(list, line)
end

-- items that tick off a step of a task
local ITEM_STEPS = {
	Flashlight = { "Power", "Flashlight" },
	ElectricalTape = { "Phone", "Tape" },
	CarKeys = { "Car", "Keys" },
}

local function checkHeldItems()
	for item, st in ITEM_STEPS do
		if #ctx.Inventory.holders(item) > 0 then
			ctx.Objectives.step(st[1], st[2])
		end
	end
end

function Director.onItem(player: Player, item: string)
	Director.thinkOnce(player, "Item_" .. item, ctx.Story.Thoughts.Items[item])
	local st = ITEM_STEPS[item]
	if st then
		ctx.Objectives.step(st[1], st[2])
	end
end

function Director.onHide(player: Player)
	Director.thinkOnce(player, "Hide", ctx.Story.Thoughts.Hide)
	if ctx.Journey then
		ctx.Journey.count(player, "Hides")
	end
	if ctx.Economy and ctx.Intruder and ctx.Intruder.isHunting() then
		ctx.Economy.track(player, "Hides", 1)
		-- (the title "Scaredy Cat": hide from him 5 times in one night)
		local n = (tonumber(player:GetAttribute("NightHuntHides")) or 0) + 1
		player:SetAttribute("NightHuntHides", n)
		if n >= 5 and ctx.Economy.achieve then
			ctx.Economy.achieve(player, "Title_Scaredy")
		end
	end
end

function Director.onObjectiveDone()
	state.NextHintAt = os.clock() + 8
end

local function hintTick()
	-- (v184: nobody left to free: they died down there, or left the game)
	if ctx.Objectives.has("Rescue") and not ctx.Objectives.isDone("Rescue") and ctx.Capture.captiveCount() == 0 then
		ctx.Objectives.dismiss("Rescue")
	end
	if not state.NextHintAt or os.clock() < state.NextHintAt then
		return
	end
	local T = ctx.Config.Thoughts
	-- (v136, a player: "the protag won't shut the hell up every 1 minutes spilling some worthless info") never right
	-- after another line; each reminder of the same step waits twice as long as the last (IdleHintMax at most), and
	-- once he's hunting, never more often than IdleHintHunt
	if os.clock() < (state.ThinkBusyUntil or 0) + (T.HintQuiet or 0) then
		state.NextHintAt = (state.ThinkBusyUntil or 0) + (T.HintQuiet or 0)
		return
	end
	state.HintCount = state.HintCount or {}
	local hunting = ctx.Intruder and ctx.Intruder.isHunting and ctx.Intruder.isHunting()
	local function nextGap(key: string): number
		local n = state.HintCount[key] or 0
		state.HintCount[key] = n + 1
		local gap = math.min(T.IdleHint * 2 ^ n, T.IdleHintMax or math.huge)
		if hunting then
			gap = math.max(gap, T.IdleHintHunt or 0)
		end
		return gap
	end
	state.NextHintAt = os.clock() + T.IdleHint
	for _, id in ctx.Objectives.pending() do
		local line = ctx.Story.Thoughts.Objectives[id]
		local step = ctx.Objectives.currentText(id)
		if line or step then
			state.NextHintAt = os.clock() + nextGap(id .. ":" .. tostring(step))
			-- the first reminder is in their own words, later ones name the exact next step
			state.Hinted = state.Hinted or {}
			if line and not state.Hinted[id] then
				state.Hinted[id] = true
				Director.think(nil, line)
			elseif step then
				Director.think(nil, "What next... " .. step:sub(1, 1):lower() .. step:sub(2) .. ".")
			end
			return
		end
	end
end

---------------------------------------------------------------------------
-- Storm
---------------------------------------------------------------------------
function Director.lightning(intensity: number?)
	local i = intensity or (0.6 + math.random() * 0.5)
	ctx.Remotes.Lightning:FireAllClients(i, 0.6 + math.random() * 2.5)
	workspace:SetAttribute("LastLightning", workspace:GetServerTimeNow())
end

---------------------------------------------------------------------------
-- Lobby
---------------------------------------------------------------------------
local function lobbyPayload()
	local ready = {}
	local count = 0
	for _, p in Players:GetPlayers() do
		if state.Ready[p] then
			table.insert(ready, p.UserId)
			count += 1
		end
	end
	return {
		Phase = state.Act ~= "Lobby" and "InGame" or (state.Vote and "Vote") or (ctx.Reserved and "Arriving") or (state.Countdown and "Countdown" or "Waiting"),
		Expected = state.Expected,
		Ready = ready,
		ReadyCount = count,
		Players = #Players:GetPlayers(),
		Needed = ctx.Config.MinPlayers,
		Countdown = state.Countdown,
	}
end

local function broadcastLobby()
	ctx.Remotes.Lobby:FireAllClients(lobbyPayload())
end

local function spawnFor(player: Player): CFrame?
	local L = ctx.Layout
	if player:GetAttribute("Escaped") or (state.Act ~= "Lobby" and not player:GetAttribute("InGame")) then
		return CFrame.new(L.Outside.NeighborSafe + Vector3.new(math.random(-4, 4), 0, math.random(-3, 3)))
	end
	local spawns = L.LobbySpawns
	local i = math.random(1, #spawns)
	local look = L.SpawnLook and Vector3.new(L.SpawnLook.X, spawns[i].Y, L.SpawnLook.Z) or (spawns[i] + Vector3.new(-1, 0, 0))
	return CFrame.lookAt(spawns[i], look)
end

function Director.enterLobby()
	state = fresh()
	workspace:SetAttribute("Difficulty", nil)
	workspace:SetAttribute("AdminUsed", nil) -- (an admin panel pass night: AdminService.uncredited)
	workspace:SetAttribute("Nightmare", nil)
	workspace:SetAttribute("EndlessNight", nil)
	workspace:SetAttribute("Act", "Lobby")
	workspace:SetAttribute("Midnight", nil)
	workspace:SetAttribute("ClockMinutes", Director.clockMinutes())
	broadcastLobby()
end

local function startGame(skipToBlackout: boolean?, endless: boolean?)
	state.Countdown = nil
	state.Endless = endless == true
	workspace:SetAttribute("EndlessNight", endless == true or nil)
	state.SkipToBlackout = skipToBlackout == true or endless == true
	local participants = {}
	for _, p in Players:GetPlayers() do
		if #participants < ctx.Config.MaxPlayers and not p:GetAttribute("Leaving") then
			table.insert(participants, p)
		end
	end
	state.Participants = participants
	-- everyone here has seen a night through before: they know the story, so the cozy part is
	-- shorter (one chore fewer, a quicker act II). A first-timer in the group gets the full build-up.
	local veteran = #participants > 0
	for _, p in participants do
		if (tonumber(p:GetAttribute("StatNights")) or 0) < 1 then
			veteran = false
		end
	end
	state.Veteran = veteran
	workspace:SetAttribute("VeteranNight", veteran or nil)
	for _, p in participants do
		ctx.PlayerState.resetPlayer(p)
		p:SetAttribute("InGame", true)
	end
	ctx.PlayerState.assignRoles(participants)
	if ctx.Telemetry then
		ctx.Telemetry.nightStart(participants)
	end
	if ctx.Journey then
		ctx.Journey.nightStart(participants)
	end
	for _, p in Players:GetPlayers() do
		if not p:GetAttribute("InGame") then
			ctx.Remotes.Notify:FireClient(p, "The house is full tonight. You're watching from next door.", "info")
			local char = p.Character
			if char then
				char:PivotTo(spawnFor(p) :: CFrame)
			end
		end
	end
	state.GameStart = os.clock()
	broadcastLobby()
	-- the opening shot (client Intro): the house from the street, a flash of lightning, and for
	-- an instant someone standing in the upstairs window. He's been here all along.
	if ctx.Intruder.prepare then
		ctx.Intruder.prepare()
	end
	for _, p in participants do
		ctx.Remotes.Intro:FireClient(p)
	end
	Director.startAct("Evening")
	if state.Endless then
		-- (v172) ENDLESS: straight into the dark with him, no police, no way out
		state.OkaforCalled = true
		ctx.Endless.begin()
		Director.startAct("Guest")
	elseif state.SkipToBlackout then
		-- they've seen the cozy part: straight to the night going wrong
		Director.logTruthRaw("You skipped ahead to the blackout.")
		Director.startAct("SomeoneElse")
	end
end

---------------------------------------------------------------------------
-- The difficulty vote: NORMAL, HARD or NIGHTMARE (v103: only for players who've finished a night),
-- before the night starts (Config.Difficulty)
---------------------------------------------------------------------------
local function tally(): (number, number, number, number, number)
	local normal, hard, nightmare, endless = 0, 0, 0, 0
	local v = state.Vote
	for p, choice in (v and v.Votes) or {} do
		if p.Parent then
			if choice == "Hard" then
				hard += 1
			elseif choice == "Nightmare" then
				nightmare += 1
			elseif choice == "Endless" then
				endless += 1
			else
				normal += 1
			end
		end
	end
	return normal, hard, #Players:GetPlayers(), nightmare, endless
end

-- the most votes wins; a tie goes to the easier one
local function voteWinner(normal: number, hard: number, nightmare: number, endless: number): string
	if endless > hard and endless > normal and endless > nightmare then
		return "Endless"
	end
	if nightmare > hard and nightmare > normal then
		return "Nightmare"
	end
	return hard > normal and "Hard" or "Normal"
end

-- Hard, or Hard with the NIGHTMARE overlay (Config.Difficulty.Nightmare)
local function setDifficulty(diff: string)
	workspace:SetAttribute("Difficulty", diff == "Normal" and "Normal" or "Hard")
	workspace:SetAttribute("Nightmare", diff == "Nightmare" or nil)
end
Director._setDifficulty = setDifficulty -- (tests)

-- Everyone here has finished a night before: they may vote to skip the build-up and start at
-- the blackout (more than half of them must want it). Repeat players were leaving a minute into
-- the cozy part they'd already seen.
local function everyoneVeteran(): boolean
	local players = Players:GetPlayers()
	if #players == 0 then
		return false
	end
	for _, p in players do
		if (tonumber(p:GetAttribute("StatNights")) or 0) < 1 then
			return false
		end
	end
	return true
end

local function skipCount(): number
	local n = 0
	for p, on in (state.Vote and state.Vote.Skip) or {} do
		if on and p.Parent then
			n += 1
		end
	end
	return n
end

local function skipWins(total: number): boolean
	return state.Vote ~= nil and state.Vote.CanSkip == true and skipCount() * 2 > total
end

local function sendVote(target: Player?)
	local v = state.Vote
	if not v then
		return
	end
	local normal, hard, total, nightmare, endless = tally()
	local left = math.max(0, v.Ends - os.clock())
	for _, p in target and { target } or Players:GetPlayers() do
		ctx.Remotes.Vote:FireClient(p, {
			Ends = workspace:GetServerTimeNow() + left,
			Normal = normal,
			Hard = hard,
			Nightmare = nightmare,
			Endless = endless,
			Total = total,
			Mine = v.Votes[p],
			CanSkip = v.CanSkip or nil,
			Skip = v.CanSkip and skipCount() or nil,
			SkipNeed = v.CanSkip and (math.floor(total / 2) + 1) or nil,
			MySkip = v.CanSkip and v.Skip[p] == true or nil,
		})
	end
end

local function beginVote()
	state.Countdown = nil
	state.Vote = { Ends = os.clock() + ((ctx.Config.Difficulty and ctx.Config.Difficulty.VoteTime) or 12), Votes = {}, Skip = {}, CanSkip = everyoneVeteran() }
	broadcastLobby()
	sendVote()
end

local function voteTick(): boolean
	local v = state.Vote
	if not v then
		return false
	end
	if v.Result then
		-- (the result shows for a moment, then the night starts)
		if os.clock() >= v.StartAt then
			local skip = v.SkipResult == true
			state.Vote = nil
			startGame(skip, v.Result == "Endless")
		end
		return true
	end
	local normal, hard, total, nightmare, endless = tally()
	if total == 0 then
		state.Vote = nil -- everyone left: back to waiting
		return false
	end
	if os.clock() < v.Ends and normal + hard + nightmare + endless < total then
		sendVote()
		return true
	end
	-- the most votes wins (a tie goes to the easier one)
	local diff = voteWinner(normal, hard, nightmare, endless)
	setDifficulty(diff == "Endless" and "Normal" or diff) -- (ENDLESS sets his numbers itself, level by level)
	v.Result = diff
	v.SkipResult = diff ~= "Endless" and skipWins(total)
	v.StartAt = os.clock() + 2
	for _, p in Players:GetPlayers() do
		ctx.Remotes.Vote:FireClient(p, { Result = diff, Normal = normal, Hard = hard, Nightmare = nightmare, Endless = endless, Total = total, Skip = v.SkipResult or nil })
	end
	return true
end
Director._voteTick = voteTick -- (tests)
Director._state = function()
	return state
end
Director._beginVote = beginVote

-- everyone here on their very first night? (nil while someone's saved stats are still loading)
local function firstNightsOnly(): boolean?
	for _, p in Players:GetPlayers() do
		local n = p:GetAttribute("StatNights")
		if n == nil then
			return nil
		end
		if (tonumber(n) or 0) >= 1 then
			return false
		end
	end
	return true
end
Director._firstNightsOnly = firstNightsOnly -- (tests)

-- a group's own server: start as soon as the whole group has arrived (or after a timeout)
-- (v107: a brand-new solo player sat through a 4 s countdown, a 12 s vote with nothing to choose and
-- the result before anything happened; 14 of 25 act I quits were in the night's first 30 s, nearly
-- all of them new players alone. So: 1 s once everyone's here, and no vote on a first night)
local function arrivalTick()
	local players = Players:GetPlayers()
	if #players == 0 then
		return
	end
	state.FirstArrival = state.FirstArrival or os.clock()
	local expected = math.max(state.Expected or 1, 1)
	if not state.Countdown then
		if #players >= expected then
			state.Countdown = 1
		elseif os.clock() - state.FirstArrival >= ctx.Config.Lobby.ArrivalTimeout then
			state.Countdown = 3
		end
	else
		state.Countdown -= 1
	end
	broadcastLobby()
	if state.Countdown and state.Countdown <= 0 then
		-- (v110: not before everyone's client is up, a few seconds at most: v107 started first nights
		-- the moment the last player arrived, while phones were still on the loading screen, and the
		-- opening shot and the first task's thoughts went to nobody; quits in act I's first minute went
		-- from 8% to 22% of players)
		for _, p in players do
			if not p:GetAttribute("ClientReady") and os.clock() - state.FirstArrival < (ctx.Config.Lobby.ReadyWait or 12) then
				return
			end
		end
		local fresh = firstNightsOnly()
		if fresh == nil and os.clock() - state.FirstArrival < 6 then
			return -- (their saved stats are a moment away)
		end
		if fresh ~= false then
			-- (nothing to vote on: NIGHTMARE is locked, and HARD is no first night)
			state.Countdown = nil
			setDifficulty("Normal")
			startGame(false)
		else
			beginVote()
		end
	end
end

Director._arrivalTick = arrivalTick -- (tests)

local function lobbyTick()
	if voteTick() then
		return
	end
	if ctx.Reserved then
		arrivalTick()
		return
	end
	local players = Players:GetPlayers()
	local readyCount = 0
	for _, p in players do
		if state.Ready[p] then
			readyCount += 1
		end
	end
	local allReady = #players > 0 and readyCount >= math.min(#players, ctx.Config.MaxPlayers) and readyCount >= ctx.Config.MinPlayers
	if allReady then
		if not state.Countdown then
			state.Countdown = ctx.Config.Debug and 3 or ctx.Config.LobbyCountdown
		else
			state.Countdown -= 1
		end
		broadcastLobby()
		if state.Countdown <= 0 then
			beginVote()
		end
	elseif state.Countdown then
		state.Countdown = nil
		broadcastLobby()
	end
end

---------------------------------------------------------------------------
-- Acts
---------------------------------------------------------------------------
local function setGap()
	local gap = ctx.Config.Director.Gap[state.Act]
	if gap then
		state.NextEventAt = os.clock() + (gap[1] + math.random() * (gap[2] - gap[1])) * math.max(ctx.Config.TimeScale, 0.35)
	end
end

function Director.startAct(name: string, cause: Player?)
	state.Act = name
	state.ActStart = os.clock()
	state.ActEnding = false
	if name == "SomeoneElse" then
		state.HuntStart = state.ActStart
	end
	if name == "Evening" then
		state.HintCount = {} -- (a new night: reminders start from IdleHint again)
	end
	workspace:SetAttribute("Act", name)
	-- (v179) somebody at the piano, once, in the dark
	Piano.onAct(name, function()
		return Director.isQuiet() and os.clock() - (state.LastScareAt or -1e9) >= (ctx.Config.Director.Piano.Calm or 10) * math.max(ctx.Config.TimeScale, 0.25)
	end, function()
		state.LastScareAt = os.clock()
	end)
	if ctx.Telemetry then
		ctx.Telemetry.act(name)
	end
	if ctx.Journey then
		ctx.Journey.act(name)
	end
	local card = ctx.Story.Chapters[name]
	local skipping = name == "Evening" and state.SkipToBlackout
	if state.Endless and name == "Guest" then
		ctx.Remotes.Chapter:FireAllClients(ctx.Story.Endless.Card.Title, ctx.Story.Endless.Card.Sub)
	elseif card and not skipping and name ~= "Evening" then
		-- (v184: act I has no card: the first thing on screen is what to do, in the objective box)
		ctx.Remotes.Chapter:FireAllClients(card.Title, card.Sub)
	end
	ctx.Escape.refreshLandline()
	setGap()

	state.NextHintAt = os.clock() + 22 -- (later acts: their own lines first)
	local actLines = ctx.Story.Thoughts.Acts[name]
	-- (act III's lines come with the blackout itself: lightsOut below)
	if actLines and not skipping and name ~= "SomeoneElse" then
		-- act II waits for the pizza place's call; the others start right after the chapter card
		task.delay(name == "SmallThings" and 5 or 7, function()
			for _, line in actLines do
				Director.think(nil, line)
			end
		end)
	end

	if name == "Evening" then
		workspace:SetAttribute("Delivery", nil)
		for _, p in ctx.Util.sessionPlayers() do
			for _, a in { "NightHides", "NightSpotted", "NightCaught", "NightRescues", "NightHuntHides" } do
				p:SetAttribute(a, 0)
			end
		end
		if ctx.Economy then
			ctx.Economy.resetNight()
		end
		-- tonight's chores: the tuned set on anyone's first night, two from the pool otherwise
		-- (never the same two as this server's last night)
		local anyNew = false
		for _, p in ctx.Util.sessionPlayers() do
			if (tonumber(p:GetAttribute("StatNights")) or 0) < 1 then
				anyNew = true
			end
		end
		local chores = NightPlan.choose(anyNew, lastChores)
		lastChores = chores
		state.Chores = chores
		local fire = ctx.World.refs().Fire
		if fire and fire.douse and fire.relight then
			if table.find(chores, "Fire") then
				fire.douse()
			else
				fire.relight()
			end
		end
		ctx.Objectives.set(NightPlan.evening(chores))
		if ctx.Journey and ctx.Journey.plan then
			ctx.Journey.plan(NightPlan.key(chores))
		end
		ctx.Intruder.setMode("Offstage")
		-- (v184: the opening line is the first task's own; a reminder only if they're still looking a while later)
		state.NextHintAt = os.clock() + (skipping and ctx.Config.Thoughts.FirstHint or ctx.Config.Thoughts.IdleHint)
		local session = ctx.Util.sessionPlayers()
		local solo = #session == 1
		for _, p in session do
			local lines = solo and ctx.Story.Thoughts.SoloIntro or ctx.Story.Thoughts.Intro[p:GetAttribute("Role") == "Host" and "Host" or "Guest"]
			for _, line in (not skipping) and lines or {} do
				Director.think(p, line)
			end
		end
		-- (v113) the first minute had nothing in it: 21 of 45 act I quits came in the first 30 s,
		-- with him offstage and only chores on screen. ~20 s in, slow footsteps cross the ceiling right
		-- over whoever's on their own floor, and stop: the game's name, in the first minute
		if not skipping then
			local myNight = state
			task.delay(ctx.Config.Director.CeilingSteps or 20, function()
				if state == myNight and state.Act == "Evening" then
					Director.ceilingSteps()
				end
			end)
		end
		-- alone: the friends text that the flooded road turned them back. A lone player from a group
		-- circle may still get company (MatchService), so then the texts wait until nobody else can
		-- come, and never come at all once someone has
		if solo and not skipping then
			local myState = state
			-- (v95: 82% of solo nights are abandoned, 27-30% of nights with two or more: a friend
			-- invited now comes straight into this house: Social.invite / LobbyServer)
			-- (v113: lone first-nighters left within 20 s, half of them to look for players in the
			-- lobby: say straight away that players are being found for this house)
			task.delay(7, function()
				if state == myState and state.Act == "Evening" and #ctx.Util.sessionPlayers() == 1 then
					local open = ctx.Match and ctx.Match.isOpen()
					-- (v122: and if others were left in the lobby, by name: they can follow)
					local behind = tonumber(workspace:GetAttribute("LobbyBehind")) or 0
					local names = workspace:GetAttribute("LobbyBehindNames")
					-- (v139: only when players really can land here; the invite nudge went: too much text)
					if not open then
						return
					end
					local text = ctx.Story.SoloFinding
					if open and behind > 0 then
						local who = (type(names) == "string" and #names > 0) and names or (behind .. " others")
						local plural = behind > 1 or string.find(who, " and ", 1, true) ~= nil
						text = string.format(ctx.Story.SoloBehind, who, plural and "are" or "is")
					end
					for _, p in ctx.Util.sessionPlayers() do
						ctx.Remotes.Notify:FireClient(p, text, "info")
					end
				end
			end)
			task.delay(24, function()
				while ctx.Match and ctx.Match.isOpen() and state == myState and #ctx.Util.sessionPlayers() == 1 do
					task.wait(3)
				end
				if state ~= myState or (state.Act ~= "Evening" and state.Act ~= "SmallThings") or #ctx.Util.sessionPlayers() ~= 1 then
					return
				end
				for _, t in ctx.Story.SoloTexts do
					for _, p in ctx.Util.sessionPlayers() do
						ctx.Phone.deliver(p, t.From, t.Body)
					end
					task.wait(6)
				end
				task.wait(4)
				Director.think(nil, ctx.Story.Thoughts.SoloFriendsStuck)
			end)
		end
	elseif name == "SmallThings" then
		ctx.Objectives.set({ "LockUp" })
		-- (the fire chore left undone: Jamie gets it going. The living room keeps its light for the blackout)
		local fire = ctx.World.refs().Fire
		if fire and fire.relight and not fire.Lit then
			fire.relight()
		end
	elseif name == "SomeoneElse" then
		-- (the new objectives come with the blackout: until then there's nothing to run from)
		ctx.Objectives.set({})
		local myNight = state
		local function lightsOut()
			if state ~= myNight or state.Act ~= "SomeoneElse" then
				return
			end
			-- the breaker: all at once, no flicker
			ctx.Power.setMain(false, "Intruder")
			Director.midnight()
			ctx.Audio.playAt("Breaker", Vector3.new(41, 8, -12.7))
			ctx.Audio.playAt("PowerDown", Vector3.new(0, 8, 0))
			ctx.PlayerState.scareNear(Vector3.new(0, 8, 0), 300, 8)
			-- (and upstairs, wet footprints from under the attic hatch)
			if ctx.World and ctx.World.signs then
				ctx.World.signs()
			end
			Director.logTruth("PowerOut")
			ctx.Escape.cutLine()
			if ctx.Escape.stealKeys() then
				Director.logTruth("KeysTaken")
			end
			-- He's coming. Every way out is open from now on, the quickest first: the one bar of
			-- signal upstairs (or the line outside). Next door, the car and the attic are there too.
			if not ctx.Escape.helpCalled() then
				ctx.Objectives.set({ "Call911", "Neighbor", "Car", "Attic", "Power" }, { Neighbor = true, Car = true, Attic = true, Power = true })
				checkHeldItems()
			end
			-- why call 911 (the owner: "it seems we're just randomly calling the police when the
			-- electricity goes out"): in the dark, a door slams somewhere downstairs, far from all of
			-- them, and heavy footsteps cross the floor. Then the thought puts it together with the
			-- news: someone switched the power off, and he's in the house
			do
				local far, best = nil, -1
				for _, id in { "BackDoor", "FrontDoor", "GarageSide" } do
					local door = ctx.Doors.get(id)
					if door and door.Position then
						local d = math.huge
						for _, p in ctx.Util.sessionPlayers() do
							local root = ctx.Util.getRoot(p)
							if root then
								d = math.min(d, (root.Position - door.Position).Magnitude)
							end
						end
						if d > best then
							far, best = door.Position, d
						end
					end
				end
				if far then
					local at = far :: Vector3
					task.wait(1.2)
					ctx.Audio.playAt("DoorSlam", at, { CaptionText = "[A door slams downstairs]", CaptionRange = 400 })
					local inward = Vector3.new(-at.X, 0, -at.Z)
					inward = inward.Magnitude > 0.1 and inward.Unit or Vector3.zAxis
					for k = 1, 4 do
						task.wait(0.75)
						ctx.Audio.playAt("Footstep", at + inward * (3 * k) + Vector3.new(0, 1, 0),
							{ Volume = 1, CaptionText = k == 1 and "[Heavy footsteps. Someone is walking around downstairs]" or nil, Caption = k == 1, CaptionRange = 400 })
					end
					task.wait(0.4)
					-- (v183) and on New Year's Eve, from down there, politely
					if state.MidnightAt then
						task.wait(0.8)
						local line = ctx.Story.NewYear.Midnight
						ctx.Remotes.HisVoice:FireAllClients(line, { Voice = "Him", From = at + inward * 12, Range = 160, Caption = "[A man's voice, downstairs] \"" .. line .. "\"" })
						task.wait(2.6)
					end
				end
			end
			-- what to do (these used to start before the lights went, under the cutscene; v88-90
			-- logs: 48 of 328 players left between the blackout and the call, the call came a minute
			-- in, and most nights the lights go while they're at the bathroom window brushing their
			-- teeth, one bar of signal right there)
			local lines = ctx.Story.Thoughts.Acts.SomeoneElse
			if ctx.Escape.helpCalled() then
				Director.think(nil, lines[1])
			else
				-- (at the window: one line, straight to the point, before the first-timers' tips card)
				local spot = ctx.Phone and ctx.Phone.signalSpot and ctx.Phone.signalSpot()
				local near, far = {}, {}
				for _, p in ctx.Util.sessionPlayers() do
					local root = ctx.Util.getRoot(p)
					local close = (tonumber(p:GetAttribute("Signal")) or 0) > 0
						or (spot ~= nil and root ~= nil and (root.Position - spot).Magnitude < 16)
					table.insert(close and near or far, p)
				end
				if #near > 0 then
					Director.think(near, ctx.Story.Thoughts.CallHere)
				end
				if #far > 0 then
					Director.think(far, lines[1], #near > 0)
				end
				-- (so the idle reminder names the exact step next time)
				state.Hinted = state.Hinted or {}
				state.Hinted.Call911 = true
			end
			local refs = ctx.World.refs()
			if refs.openGarageHatch then
				refs.openGarageHatch()
			end
			if refs.Footprints then
				refs.Footprints.show()
			end
			task.wait(2)
			ctx.Intruder.setMode("Lurk")
			-- how to survive him: once (and once more whenever the tips change)
			local version = ctx.Story.SurvivalTipsVersion or 1
			for _, p in ctx.Util.sessionPlayers() do
				local seen = tonumber(p:GetAttribute("StatTips")) or 0
				if seen < version and not p:GetAttribute("SawSurvivalTips") then
					p:SetAttribute("SawSurvivalTips", true)
					ctx.Remotes.Notice:FireClient(p, ctx.Story.SurvivalTips)
					if ctx.Stats and ctx.Stats.markTips then
						ctx.Stats.markTips(p, version)
					end
				end
			end
			-- (v139: no "Someone flipped the main breaker" banner: the line above already says it)
			-- a glimpse or two of him in the dark, then the hunt begins
			local myState = state
			task.wait(ctx.Config.Director.HuntDelay or 35)
			if state == myState and state.Act == "SomeoneElse" then
				ctx.Intruder.setMode("Hunt")
				Director.addTension(30)
			end
		end
		-- (from across the street: the house, lit, then all of it gone at once; after the chapter card.
		-- v94: 8 s -> 5, the owner wanted less waiting between act II and the blackout)
		task.delay(5, function()
			if state ~= myNight or state.Act ~= "SomeoneElse" then
				return
			end
			if ctx.Cutscene and ctx.Cutscene.lightsOut then
				ctx.Cutscene.lightsOut(lightsOut)
			else
				lightsOut()
			end
		end)
	elseif name == "Guest" and state.Endless then
		ctx.Objectives.set({ "Endless" })
		ctx.Intruder.setMode("Lurk") -- (Endless.tick sends him out Config.Endless.Grace s in)
	elseif name == "Guest" then
		ctx.Objectives.set({ AtticRun.callObjective(), "Neighbor", "Car", "Trap" }, { Neighbor = true, Car = true, Trap = true })
		checkHeldItems()
		if ctx.Capture.captiveCount() > 0 and #ctx.Util.sessionPlayers() > 1 then
			ctx.Objectives.add("Rescue", true)
		end
		ctx.Intruder.setMode("Hunt", cause)
		Director.addTension(30)
		-- (v139: one line, not four: "too much information constantly coming")
		Director.think(nil, ctx.Story.Thoughts.GuestStart)
	end
end

local function nextAct()
	local i = table.find(ACT_ORDER, state.Act)
	if i and ACT_ORDER[i + 1] then
		Director.startAct(ACT_ORDER[i + 1])
	end
end

-- owner admin panel (AdminService) ------------------------------------------
Director.ActOrder = ACT_ORDER

function Director.adminNextAct()
	nextAct()
end

-- start the night right now (skips waiting and the vote)
function Director.adminStart(difficulty: string?): boolean
	if state.Act ~= "Lobby" then
		return false
	end
	state.Vote = nil
	if difficulty == "Endless" then
		setDifficulty("Normal")
		startGame(false, true)
		return true
	end
	setDifficulty(difficulty == "Nightmare" and "Nightmare" or (difficulty == "Hard" and "Hard" or "Normal"))
	startGame()
	return true
end


-- a clue read by anyone in the group counts toward the secret ending
function Director.onDocument(player: Player, docId: string)
	if not table.find(ctx.Story.Evidence, docId) then
		return
	end
	-- (each clue counts once per reader for the quests, once per night for the evidence)
	if ctx.Economy then
		local key = "Clue_" .. docId
		if not player:GetAttribute(key) then
			player:SetAttribute(key, true)
			ctx.Economy.track(player, "Clues", 1)
		end
	end
	if state.Evidence[docId] then
		return
	end
	state.Evidence[docId] = true
	local n = Director.evidenceCount()
	for _, p in ctx.Util.sessionPlayers() do
		ctx.Remotes.Notify:FireClient(p, string.format("Evidence %d / %d", n, #ctx.Story.Evidence), n >= ctx.Story.EvidenceNeeded and "done" or "info")
	end
end

function Director.evidenceCount(): number
	local n = 0
	for _ in state.Evidence do
		n += 1
	end
	return n
end

function Director.onDiscovery(player: Player, docId: string)
	ctx.Objectives.step("Attic", "Search")
	if ctx.Economy and ctx.Economy.achieve then
		ctx.Economy.achieve(player, "Title_Phrogger") -- (found his nest)
	end
	Director.logTruthRaw((player:GetAttribute("RoleName") or player.Name) .. " found the nest in the attic.")
	if state.Act == "SomeoneElse" and not state.Discovered and not ctx.Escape.helpCalled() then
		state.Discovered = true
		task.delay(4, function()
			if state.Act == "SomeoneElse" then
				Director.startAct("Guest", player)
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Hooks from services
---------------------------------------------------------------------------
function Director.onCapture(player: Player)
	Director.addTension(25)
	-- (v184: from the blackout on; only act IV had it, and he takes people in act III too)
	if (state.Act == "Guest" or state.Act == "SomeoneElse") and #ctx.Util.sessionPlayers() > 1 then
		ctx.Objectives.add("Rescue", true)
	end
	task.delay(4, function()
		Director.think(player, ctx.Story.Thoughts.Captured)
	end)
	Director.logTruthRaw("Curtis took " .. (player:GetAttribute("RoleName") or player.Name) .. " down to the boiler room.")
	task.delay(2, Director.checkAllCaptured)
end

function Director.onRescue(player: Player, by: Player?)
	if by then
		Director.logTruthRaw((by:GetAttribute("RoleName") or by.Name) .. " cut " .. (player:GetAttribute("RoleName") or player.Name) .. " free.")
	else
		Director.logTruthRaw((player:GetAttribute("RoleName") or player.Name) .. " broke free of the zip ties.")
	end
	-- (v184: not while another friend is still tied up down there)
	if ctx.Capture.captiveCount() == 0 then
		ctx.Objectives.complete("Rescue")
	end
end

function Director.onSighting(player: Player)
	Director.addTension(15)
	if ctx.Journey then
		ctx.Journey.count(player, "Seen")
	end
	player:SetAttribute("NightSpotted", (tonumber(player:GetAttribute("NightSpotted")) or 0) + 1)
	if state.Act == "SomeoneElse" then
		Director.logTruth("Glimpse")
		Director.thinkOnce(player, "Glimpse", ctx.Story.Thoughts.Events.Glimpse)
	end
end

function Director.onDoorOpened(door, player: Player)
	if door.Id == "BackDoor" and (state.Act == "Evening" or state.Act == "SmallThings") then
		Director.logTruth("BackDoorUnlocked")
	end
	-- someone was yanking this door a moment ago (Events.DoorRattle). You open it to check:
	-- a sudden loud hit, and nothing there. That's all.
	if door.YankedAt and not door.YankScared and os.clock() - door.YankedAt < 90 then
		door.YankScared = true
		task.delay(0.12, function()
			if not player.Parent then
				return
			end
			ctx.Remotes.PlaySound:FireClient(player, "HorrorHit", nil, { Volume = 1, Caption = false })
			ctx.Remotes.PlaySound:FireClient(player, "Stinger", nil, { Volume = 1, Caption = false })
			ctx.Remotes.Shake:FireClient(player, 0.9, 0.5)
			ctx.PlayerState.addNerve(player, -12)
		end)
		return
	end
	-- he's right on the other side, holding the handle: the door is torn back out of your hand
	-- (rare: once every few minutes at most, and only if he really is there, unseen)
	local ip = ctx.Intruder.position()
	local lurking = ctx.Intruder.getState() == "Lurk" and os.clock() >= (state.NextDoorHeld or 0)
	-- right there and unseen, or hidden somewhere in the house (then only now and then, and only
	-- an inside door: that's where he moves between rooms)
	local behindIt = ip and (ip - door.Position).Magnitude < 14 and not Perception.anyoneSees(ip)
	local hiddenNear = not ip and not door.Exterior and math.random() < 0.18
	if lurking and (behindIt or hiddenNear) then
		state.NextDoorHeld = os.clock() + 240
		task.delay(0.4, function()
			if not door.IsOpen then
				return
			end
			ctx.Doors.slamShut(door)
			ctx.Remotes.PlaySound:FireClient(player, "Stinger", nil, { Volume = 1 })
			ctx.Remotes.Shake:FireClient(player, 0.7, 0.6)
			ctx.PlayerState.addNerve(player, -18)
			ctx.Intruder.spook()
			Director.logTruth("DoorHeld")
		end)
	end
end

-- Act II: Mom texts about the news report, you text back, then go watch channel 7
function Director.startMomNews()
	if state.MomNews or state.Act ~= "SmallThings" then
		return
	end
	state.MomNews = true
	state.MomTexting = true
	local M = ctx.Story.MomNews
	local myState = state
	-- (never on top of a scare: a text waits until the last one is a few seconds back)
	local function afterScare()
		local since = os.clock() - (myState.LastScareAt or -1e9)
		local gap = 4 * math.max(ctx.Config.TimeScale, 0.25)
		if since < gap then
			task.wait(gap - since)
		end
	end
	task.spawn(function()
		for _, line in M.Texts do
			afterScare()
			-- (Mom's texts belong to the quiet act: once the power's cut, nobody's reading them)
			if state ~= myState or state.Act ~= "SmallThings" then
				return
			end
			for _, p in ctx.Util.sessionPlayers() do
				ctx.Phone.deliver(p, "Mom", line)
			end
			myState.LastTextAt = os.clock()
			task.wait(5.5)
		end
		afterScare()
		if state ~= myState or state.Act ~= "SmallThings" then
			return
		end
		ctx.Objectives.add("News")
		-- the TV may already be on (or even on 7): tick off what's already done
		local tv = ctx.World.refs().TV
		if tv and tv.On then
			ctx.Objectives.step("News", "TV")
		end
		for _, p in ctx.Util.sessionPlayers() do
			ctx.Phone.ask(p, "Mom", M.Ask, function(i)
				task.wait(2.5)
				afterScare()
				if state == myState and state.Act == "SmallThings" then
					ctx.Phone.deliver(p, "Mom", M.Answers[i] or M.Answers[1])
					myState.LastTextAt = os.clock()
					task.wait(3)
					afterScare()
					if state == myState and state.Act == "SmallThings" then
						ctx.Phone.deliver(p, "Mom", M.After)
						myState.LastTextAt = os.clock()
					end
				end
			end)
		end
		myState.LastTextAt = os.clock()
		-- (her question stays the only thing happening for a few seconds more)
		task.wait(8)
		myState.MomTexting = nil
	end)
end

-- the report has been on long enough for the people in front of the TV to take it in
function Director.onNewsWatched(watchers: { Player })
	local M = ctx.Story.MomNews
	local myState = state
	for _, line in M.Thoughts do
		Director.think(watchers, line)
	end
	Director.logTruthRaw("You watched the 7 News report about a man living inside Hollis Creek homes.")
	task.delay(14, function()
		if state ~= myState then
			return
		end
		for _, p in ctx.Util.sessionPlayers() do
			ctx.Phone.ask(p, "Mom", M.AskAfter, function(i)
				task.wait(2.5)
				if state == myState then
					ctx.Phone.deliver(p, "Mom", M.AnswersAfter[i] or M.AnswersAfter[1])
				end
			end)
		end
	end)
end

function Director.onDoorLockChanged(door, player: Player)
	if door.Locked and (door.Id == "BackDoor" or door.Id == "GarageSide") then
		ctx.Objectives.step("LockUp", door.Id)
		if ctx.Objectives.isDone("LockUp") and state.Act == "SmallThings" and not state.MomNewsDue then
			-- (her texts come when nothing else is going on: see actTick)
			state.MomNewsDue = os.clock() + 5
		end
	end
	if door.Id == "BackDoor" and door.Locked and (state.Act == "Evening" or state.Act == "SmallThings") then
		Director.logTruth("BackDoorUnlocked")
	end
	if door.Id == "Basement" and door.Locked and not door.IsOpen and ctx.Intruder.isInBasement() then
		if ctx.Intruder.trap() then
			ctx.Objectives.complete("Trap")
			Director.logTruthRaw((player:GetAttribute("RoleName") or player.Name) .. " locked Curtis in the basement.")
			ctx.Remotes.Notify:FireAllClients("He's locked in the basement. It won't hold him forever.", "objective")
		end
	end
end

function Director.checkAllCaptured()
	-- (ENDLESS: no last chance and no secret ending; the tied-up have Config.Endless.TiedTime: Endless.tick)
	if state.Act == "Lobby" or state.Act == "Below" or state.Endless or ctx.Ending.isOver() then
		return
	end
	-- everyone (2+ players) tied up at once: not the end. The secret ending (FinaleService)
	if ctx.Finale and ctx.Finale.tryStart() then
		state.GoneQuietAt = nil
		return
	end
	local session = ctx.Util.sessionPlayers()
	if #session == 0 then
		return
	end
	local anyCaptured, anyEscaped = false, false
	for _, p in session do
		if p:GetAttribute("Captured") then
			anyCaptured = true
		end
		if p:GetAttribute("Escaped") then
			anyEscaped = true
		end
	end
	-- someone got out (the car, next door): their ending is already on its way
	if #ctx.Util.activePlayers() == 0 and anyCaptured and not anyEscaped then
		-- everyone is tied up: one last chance to struggle free before it's over (nobody left who
		-- can struggle: it's over now, police on the way or not)
		local canStruggle = false
		for _, p in session do
			if p:GetAttribute("Captured") and not p:GetAttribute("Dead") then
				canStruggle = true
			end
		end
		if not canStruggle then
			-- (cuts short a last chance already running: the last one who could struggle is gone)
			state.GoneQuietAt = math.min(state.GoneQuietAt or math.huge, os.clock() + 4)
			return
		end
		if not state.GoneQuietAt then
			local hard = ctx.Config.Difficulty and ctx.Config.Difficulty.Hard
			local lastChance = (workspace:GetAttribute("Difficulty") == "Hard" and hard and hard.LastChance) or ctx.Config.Capture.LastChance or 45
			state.GoneQuietAt = os.clock() + lastChance
			local line = ctx.Escape.helpCalled() and "He's getting away. Struggle free before he's gone!"
				or "Nobody's coming. Struggle free before he comes back!"
			for _, p in session do
				if not p:GetAttribute("Dead") then
					ctx.Remotes.Notify:FireClient(p, line, "danger")
				end
			end
		end
	else
		state.GoneQuietAt = nil
	end
end

-- the secret ending takes over the night: act V, under the house (FinaleService runs it)
function Director.enterBelow()
	state.Act = "Below"
	state.ActStart = os.clock()
	state.ActEnding = true
	state.GoneQuietAt = nil
	workspace:SetAttribute("Act", "Below")
	if ctx.Journey then
		ctx.Journey.act("Below")
	end
	local card = ctx.Story.Chapters.Below
	if card then
		ctx.Remotes.Chapter:FireAllClients(card.Title, card.Sub)
	end
	ctx.Objectives.set({})
	Director.logTruthRaw("He didn't leave them in the boiler room. He took everyone down to what he'd dug under the house.")
end

-- everyone taken: with help on the way he slips out before it arrives; without, nobody comes
function Director.lostEnding(): string
	if state.Endless then
		return "Endless"
	end
	return ctx.Escape.helpCalled() and "GotAway" or "GoneQuiet"
end

local function lastChanceTick()
	if state.GoneQuietAt then
		if #ctx.Util.activePlayers() > 0 then
			state.GoneQuietAt = nil
		elseif os.clock() >= state.GoneQuietAt and not ctx.Ending.isOver() and not (ctx.Ending.reviveOpen and ctx.Ending.reviveOpen()) then
			state.GoneQuietAt = nil
			ctx.Ending.trigger(Director.lostEnding())
		end
	end
end
Director._lastChanceTick = lastChanceTick -- (tests)

---------------------------------------------------------------------------
-- Scheduling
---------------------------------------------------------------------------
local function eventById(id: string)
	for _, e in Events.List do
		if e.Id == id then
			return e
		end
	end
	return nil
end

local function canFire(e): boolean
	if not e.Acts[state.Act] then
		return false
	end
	-- once he's out hunting, the house stops playing tricks: he can't be in two places at once
	if not e.DuringHunt and ctx.Intruder.isHunting() then
		return false
	end
	if e.Once and state.Fired[e.Id] then
		return false
	end
	if e.Cooldown and state.LastFired[e.Id] and os.clock() - state.LastFired[e.Id] < e.Cooldown * math.max(ctx.Config.TimeScale, 0.35) then
		return false
	end
	return true
end

local function fire(e, data)
	state.Fired[e.Id] = true
	state.LastFired[e.Id] = os.clock()
	-- (v144: the house's own sounds, thunder and the dog, aren't scares: they don't hold the next one back)
	if not (ctx.Config.Director.Ambient or {})[e.Id] then
		state.LastScareAt = os.clock()
	end
	Director.addTension(e.Tension or 5)
	if ctx.Config.Debug then
		print("[Director] event " .. e.Id)
	end
	task.spawn(function()
		local ok, err = pcall(e.Run, ctx, D, data)
		if not ok then
			warn("[Director] event " .. e.Id .. " failed: " .. tostring(err))
		end
	end)
	-- friends standing together react out loud a moment later (Story.Banter.React)
	if Director.reactBanter then
		task.delay(7, function()
			if Director.isQuiet() then
				Director.reactBanter(e.Id)
			end
		end)
	end
end

-- (v99) someone just closed one of the first act's open windows upstairs, and is still looking
-- out of it: a moment later, lightning, and him standing out in the yard below (YardFigure, once a
-- night). glassPos: the window; out: straight out of the house through it.
function Director.windowGlance(player: Player, glassPos: Vector3, out: Vector3)
	-- (v144: off in the quiet acts before the blackout, where it lived: two scares before the blackout, no more)
	if state.Act ~= "Evening" or (ctx.Config.Director.QuietActs or {})[state.Act] then
		return
	end
	local e = eventById("YardFigure")
	if not e or state.Fired[e.Id] or os.clock() - (state.LastScareAt or -1e9) < 8 then
		return
	end
	local myNight = state
	task.delay(1.0, function()
		if state ~= myNight or state.Act ~= "Evening" or state.Fired[e.Id] or not player.Parent then
			return
		end
		local face = Vector3.new(glassPos.X, 4, glassPos.Z)
		fire(e, { Player = player, Watch = { Stand = face + out * 10, Face = face } })
	end)
end

local function tryEvent(e, force: boolean?): boolean
	local ok, data = pcall(e.Cond, ctx, D)
	if (not ok or data == nil) and force and e.Force then
		ok, data = pcall(e.Force, ctx, D)
	end
	if ok and data ~= nil then
		-- something he does in person: it only happens where he really is, and never in view
		if e.Where and ctx.Intruder.isInHouse() then
			local ip = ctx.Intruder.position()
			local okW, where = pcall(e.Where, ctx, data)
			if not ip or not okW or not where or (where - ip).Magnitude > (e.Reach or 18) or D.Perception.anyoneSees(ip) then
				return false
			end
		end
		fire(e, data)
		return true
	end
	return false
end

---------------------------------------------------------------------------
-- (v132) the room scare (Events "Apparition"): walking into a room, its lights stutter and he's standing
-- there for a second, then a snap of darkness, a loud hit, and he's gone (client Effects.apparition)
---------------------------------------------------------------------------
local APPARITION_ROOMS = {
	Living = true, Kitchen = true, Office = true, Bathroom = true, Den = true, Mudroom = true, Master = true,
	MasterBath = true, Jamie = true, Guest = true, HallBath = true, Lily = true, Basement = true, Boiler = true,
}
Director.ApparitionRooms = APPARITION_ROOMS

-- an open window of the first act in this room: where he stands, just inside it
local function openWindowIn(room): Vector3?
	local refs = ctx.World.refs()
	for _, w in (refs and refs.OpenWindows) or {} do
		local g = w.Glass
		if not w.Closed and g and g.Parent then
			local r = ctx.Rooms.find(g.Position - Vector3.new(0, 2, 0) + Vector3.new(0, 0, -math.sign(g.Position.Z) * 1.5))
			if r and r.Name == room.Name then
				local inward = Vector3.new(0, 0, -math.sign(g.Position.Z))
				return Vector3.new(g.Position.X, room.Min.Y + 0.5, g.Position.Z) + inward * 2.6
			end
		end
	end
	return nil
end

local apparitionParams = RaycastParams.new()
apparitionParams.FilterType = Enum.RaycastFilterType.Exclude
local apparitionOverlap = OverlapParams.new()
apparitionOverlap.FilterType = Enum.RaycastFilterType.Exclude
apparitionOverlap.RespectCanCollide = true

-- where he stands: in the room, in front of you, 5.5-13 studs off, in plain sight, not inside the
-- furniture; facing you. (A yaw, not CFrame.lookAt: the harness flips a view toward +Z.)
function Director.apparitionSpot(player: Player, room, prefer: Vector3?): CFrame?
	local root = ctx.Util.getRoot(player)
	if not root then
		return nil
	end
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	local eye = head and head.Position or root.Position + Vector3.new(0, 1.5, 0)
	local chars = {}
	for _, p in ctx.Util.activePlayers() do
		if p.Character then
			table.insert(chars, p.Character)
		end
	end
	apparitionParams.FilterDescendantsInstances = chars
	apparitionOverlap.FilterDescendantsInstances = chars
	local floorY = room.Min.Y + 0.5
	local function ok(feet: Vector3): boolean
		local r = ctx.Rooms.find(feet + Vector3.new(0, 3, 0))
		if not r or r.Name ~= room.Name then
			return false
		end
		if ((feet - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 5 then
			return false
		end
		for _, h in { 2.5, 6.5 } do
			if workspace:Raycast(eye, feet + Vector3.new(0, h, 0) - eye, apparitionParams) then
				return false
			end
		end
		local okBox, parts = pcall(function()
			return workspace:GetPartBoundsInBox(CFrame.new(feet + Vector3.new(0, 4.6, 0)), Vector3.new(2, 7, 2), apparitionOverlap)
		end)
		return not okBox or #parts == 0
	end
	local function face(feet: Vector3): CFrame
		local to = root.Position - feet
		return CFrame.new(feet + Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, math.atan2(-to.X, -to.Z), 0)
	end
	if prefer and ok(prefer) then
		return face(prefer)
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		return nil
	end
	look = look.Unit
	for _, a in { 0, -20, 20, -35, 35 } do
		local dir = CFrame.Angles(0, math.rad(a), 0):VectorToWorldSpace(look)
		for dist = 13, 5.5, -1.5 do
			local feet = Vector3.new(root.Position.X, floorY, root.Position.Z) + dir * dist
			if ok(feet) then
				return face(feet)
			end
		end
	end
	return nil
end

function Director.roomEntered(player: Player, room)
	local cfg = ctx.Config.Director.Apparition
	local e = eventById("Apparition")
	if not cfg or not e or state.ApparitionRooms[room.Name] then
		return
	end
	if player:GetAttribute("Hiding") or player:GetAttribute("Captured") then
		return
	end
	-- (v144: not room after room before the blackout: the first act's one room scare is Director.firstScare's)
	if (ctx.Config.Director.QuietActs or {})[state.Act] then
		return
	end
	local ts = math.max(ctx.Config.TimeScale, 0.25)
	local now = os.clock()
	if now - (state.LastScareAt or -1e9) < cfg.Spacing * ts or not state.GameStart or now - state.GameStart < cfg.NotBefore * ts then
		return
	end
	-- the first act's open window, the first time anyone walks in to close it: always
	local window = state.Act == "Evening" and openWindowIn(room) or nil
	local hunting = ctx.Intruder.isHunting()
	if not window then
		if now - (state.LastApparition or -1e9) < (hunting and cfg.HuntCooldown or cfg.Cooldown) * ts then
			return
		end
		if math.random() > (hunting and cfg.HuntChance or cfg.Chance) then
			return
		end
		if hunting then
			local ip = ctx.Intruder.position()
			local root = ctx.Util.getRoot(player)
			if not ip or not root or (ip - root.Position).Magnitude < cfg.HuntFar then
				return
			end
		end
	end
	local spot = Director.apparitionSpot(player, room, window)
	if not spot then
		return
	end
	state.ApparitionRooms[room.Name] = true
	state.LastApparition = now
	fire(e, { Player = player, Room = room.Name, Spot = spot, Window = window ~= nil })
end

-- who's in which room: walking into one may bring it on
function Director.apparitionTick()
	if state.Act == "Lobby" or state.Act == "Below" then
		return
	end
	for _, p in ctx.Util.activePlayers() do
		local root = ctx.Util.getRoot(p)
		local room = root and ctx.Rooms.find(root.Position)
		local name = room and room.Name
		local was = state.InRoom[p]
		state.InRoom[p] = name or false
		if room and name ~= was and was ~= nil and APPARITION_ROOMS[name] then
			Director.roomEntered(p, room)
		end
	end
	Director.firstScare()
end

--[[
	(v141) The first sighting. The v137-140 logs: first-nighters who quit left in act I (286 of 501), a median 3.1 min in,
	with him offstage: the first minutes were pizza and popcorn, the first real scare came whenever someone first walked
	into a new room, often minutes later. Now, Config.Director.Apparition.FirstAt s into every night's first act (while
	nobody's talking), whoever is in a room he can stand in gets the room scare right there: the lights stutter, he's
	standing in front of you, then the snap. Once a night; it counts as that room's scare.
]]
function Director.firstScare()
	local cfg = ctx.Config.Director.Apparition
	if not cfg or not cfg.FirstAt or state.Act ~= "Evening" or not state.ActStart then
		return
	end
	-- (v142) and a second one later in the act: the v141 logs had first-nighters who quit in act I leaving at 2.5-4 min
	-- having seen nothing of him since (a median 3.7 min in; the act runs ~4)
	local marks = { cfg.FirstAt, cfg.SecondAt }
	local n = state.FirstScares or 0
	local at = marks[n + 1]
	if not at then
		return
	end
	local ts = math.max(ctx.Config.TimeScale, 0.25)
	local now = os.clock()
	local since = now - state.ActStart
	if since < at * ts then
		return
	end
	-- (quiet if it can be: after 20 s of waiting, a line being thought won't hold it back)
	if not Director.isQuiet() and since < (at + 20) * ts then
		return
	end
	if now - (state.LastScareAt or -1e9) < cfg.Spacing * ts then
		return
	end
	if (ctx.Cutscene and ctx.Cutscene.isPlaying and ctx.Cutscene.isPlaying()) or (ctx.Dialogue and ctx.Dialogue.isActive and ctx.Dialogue.isActive()) then
		return
	end
	local e = eventById("Apparition")
	if not e then
		return
	end
	-- (a room that hasn't had its scare yet if there is one; after 30 s of waiting, any)
	local anyRoom = since > (at + 30) * ts
	for _, p in ctx.Util.activePlayers() do
		local root = ctx.Util.getRoot(p)
		local room = root and ctx.Rooms.find(root.Position)
		if room and APPARITION_ROOMS[room.Name] and not p:GetAttribute("Hiding") and (anyRoom or not state.ApparitionRooms[room.Name]) then
			local spot = Director.apparitionSpot(p, room)
			if spot then
				state.FirstScares = n + 1
				state.FirstScareDone = true
				state.ApparitionRooms[room.Name] = true
				state.LastApparition = now
				fire(e, { Player = p, Room = room.Name, Spot = spot, Window = false, First = true })
				return
			end
		end
	end
	-- (nowhere he fits in view yet: try again next tick, until the act is a minute past the mark)
	if since > (at + 60) * ts then
		state.FirstScares = n + 1
		state.FirstScareDone = true
	end
end

-- (v149, the admin panel's trolls) the room scare, now, for this player wherever they stand (a room he fits in)
function Director.adminApparition(player: Player): boolean
	local e = eventById("Apparition")
	local root = ctx.Util.getRoot(player)
	local room = root and ctx.Rooms.find(root.Position)
	if not e or not room or state.Act == "Lobby" or player:GetAttribute("Hiding") or player:GetAttribute("Captured") then
		return false
	end
	local spot = Director.apparitionSpot(player, room)
	if not spot then
		return false
	end
	fire(e, { Player = player, Room = room.Name, Spot = spot, Window = false })
	return true
end

-- fire a scripted event now (Events.List id), even if its usual conditions aren't met
function Director.adminEvent(id: string): boolean
	local e = eventById(id)
	if not e or state.Act == "Lobby" then
		return false
	end
	if tryEvent(e, true) then
		return true
	end
	-- (no fitting place right now: run it anyway where it can)
	local ok, data = pcall(e.Cond, ctx, D)
	if (not ok or data == nil) and e.Force then
		ok, data = pcall(e.Force, ctx, D)
	end
	if ok and data ~= nil then
		fire(e, data)
		return true
	end
	return false
end

function Director.adminEventIds(): { string }
	local ids = {}
	for _, e in Events.List do
		table.insert(ids, e.Id)
	end
	return ids
end

local function beatsDone(): boolean
	for _, b in BEATS[state.Act] or {} do
		if not state.Fired[b[1]] then
			return false
		end
	end
	return true
end

local function schedule(actTime: number)
	local lim = actLimits(state.Act)
	local maxT = scaled(lim and lim.Max or 15)
	-- overdue guaranteed beats go first (and ignore the ceiling)
	-- (one thing at a time: a beat waits until the last scare is a while back and Mom has finished
	-- texting; the TV's emergency alert waits until nobody's watching the news on it)
	local spaced = os.clock() - (state.LastScareAt or -1e9) >= (ctx.Config.Director.BeatSpacing or 35) * math.max(ctx.Config.TimeScale, 0.25)
	-- (a text just came in: let it be read first)
	local lastText = math.max(state.LastTextAt or -1e9, ctx.Phone.lastTextAt and ctx.Phone.lastTextAt() or -1e9)
	local texted = os.clock() - lastText < 6
	for _, b in BEATS[state.Act] or {} do
		local e = eventById(b[1])
		local busy = state.MomTexting or texted or (e and e.Id == "TVAlert" and ctx.Objectives.has("News") and not ctx.Objectives.isDone("News"))
		if e and not state.Fired[e.Id] and actTime >= b[2] * maxT and canFire(e) then
			if spaced and not busy and tryEvent(e, true) then
				setGap()
				return
			end
			if not busy then
				-- (an overdue beat is waiting for its moment: nothing else jumps the queue)
				return
			end
		end
	end
	if os.clock() < state.NextEventAt or not Director.isQuiet() or state.MomTexting or texted then
		return
	end
	local ceiling = ctx.Config.Director.Ceiling[state.Act] or 50
	if state.Tension >= ceiling then
		return
	end
	local pool = {}
	local quiet = (ctx.Config.Director.QuietActs or {})[state.Act]
	local ambient = ctx.Config.Director.Ambient or {}
	for _, e in Events.List do
		-- (v144: before the blackout, only the house's own sounds: no knocks, slams, flickers or figures)
		if canFire(e) and (not quiet or ambient[e.Id]) then
			table.insert(pool, { e, e.Weight or 1 })
		end
	end
	-- try up to three picks until one's conditions hold
	for _ = 1, 3 do
		local e = ctx.Util.weighted(pool)
		if not e then
			break
		end
		if tryEvent(e) then
			break
		end
		for i, entry in pool do
			if entry[1] == e then
				table.remove(pool, i)
				break
			end
		end
	end
	setGap()
end

-- "Check upstairs": done once somebody walks up to the attic hatch
local function investigateTick()
	if not ctx.Objectives.has("Investigate") or ctx.Objectives.isDone("Investigate") then
		return
	end
	local h = ctx.Layout.AtticHatch
	local spot = Vector3.new((h.x0 + h.x1) / 2, ctx.Layout.Y.Upstairs + 3, (h.z0 + h.z1) / 2)
	for _, p in ctx.Util.activePlayers() do
		local root = ctx.Util.getRoot(p)
		if root and (root.Position - spot).Magnitude < 10 then
			ctx.Objectives.complete("Investigate")
			Director.think(p, ctx.Story.Thoughts.Events.InvestigateDone)
			task.delay(2.5, function()
				ctx.Audio.playAt("HatchCreak", spot + Vector3.new(0, 11, 0), { Volume = 1 })
			end)
			return
		end
	end
end

-- The friends talking among themselves (Story.Banter): cast the scene's slots from players
-- standing together, then play it in the dialogue box for everyone nearby.
local function castBanter(scene)
	local players = ctx.Util.activePlayers()
	if #players < 2 then
		return nil
	end
	for _, anchor in players do
		local aRoot = ctx.Util.getRoot(anchor)
		if not aRoot then
			continue
		end
		local group = {}
		for _, p in players do
			local r = ctx.Util.getRoot(p)
			if r and (r.Position - aRoot.Position).Magnitude <= 45 then
				table.insert(group, p)
			end
		end
		if #group < 2 then
			continue
		end
		local free = table.clone(group)
		local cast = {}
		local function take(pred)
			for i, p in free do
				if pred(p) then
					table.remove(free, i)
					return p
				end
			end
			return nil
		end
		local ok = true
		local lines = {}
		for _, l in scene.Lines do
			local slot = l[1]
			if not cast[slot] then
				if slot == "Host" then
					cast[slot] = take(function(p)
						return p:GetAttribute("Role") == "Host"
					end) or take(function()
						return true
					end)
				else
					-- numbered slots prefer the friends, so Jamie is free for the "Host" lines
					cast[slot] = take(function(p)
						return p:GetAttribute("Role") ~= "Host"
					end) or take(function()
						return true
					end)
				end
			end
			if cast[slot] then
				table.insert(lines, { Speaker = cast[slot], Text = l[2] })
			elseif not l.Optional then
				ok = false
				break
			end
		end
		local speakers = {}
		for _, l in lines do
			speakers[l.Speaker] = true
		end
		local n = 0
		for _ in speakers do
			n += 1
		end
		if ok and n >= 2 then
			local audience = {}
			for _, p in ctx.Util.sessionPlayers() do
				local r = ctx.Util.getRoot(p)
				if r and (r.Position - aRoot.Position).Magnitude <= 70 then
					table.insert(audience, p)
				end
			end
			return lines, audience
		end
	end
	return nil
end

-- a spoken reaction to an event, if people are together to say it (once per event per night)
function Director.reactBanter(id: string)
	local react = ctx.Story.Banter and ctx.Story.Banter.React
	local scene = react and react[id]
	if not scene or state.BanterDone["React" .. id] or (ctx.Dialogue and ctx.Dialogue.isActive()) then
		return
	end
	-- (v139: a couple a night, not one after every scare)
	if (state.BanterReacts or 0) >= (ctx.Config.Thoughts.BanterReacts or 2) then
		return
	end
	local lines, audience = castBanter(scene)
	if lines then
		state.BanterDone["React" .. id] = true
		state.BanterReacts = (state.BanterReacts or 0) + 1
		task.spawn(ctx.Dialogue.say, lines, audience)
	end
end

function Director.banterTick(actTime: number)
	local scenes = ctx.Story.Banter and ctx.Story.Banter[state.Act]
	if not scenes or not Director.isQuiet() then
		return
	end
	-- (v139: one conversation per act: the friends chatting were most of the voice lines)
	state.BanterInAct = state.BanterInAct or {}
	if (state.BanterInAct[state.Act] or 0) >= (ctx.Config.Thoughts.BanterPerAct or 1) then
		return
	end
	for i, scene in scenes do
		local key = state.Act .. i
		if state.BanterDone[key] or actTime < scene.At * ctx.Config.TimeScale then
			continue
		end
		local lines, audience = castBanter(scene)
		if lines then
			state.BanterDone[key] = true
			state.BanterInAct[state.Act] = (state.BanterInAct[state.Act] or 0) + 1
			task.spawn(ctx.Dialogue.say, lines, audience)
		elseif actTime > (scene.At + 120) * ctx.Config.TimeScale then
			state.BanterDone[key] = true -- nobody was together to say it; let it go
		end
		return
	end
end

-- (v181) the pizza man's car sets off while the last step is still being done, once he's been rung: the logs had a median 29 s
-- of nothing between the last chore and the doorbell
function Director.pizzaDue(actTime: number, maxT: number): boolean
	if actTime >= maxT then
		return true
	end
	local O = ctx.Objectives
	local ordered = not O.has("OrderPizza") or O.isDone("OrderPizza")
	return actTime >= 10 and ordered and (O.allRequiredDone() or O.stepsLeft() == 1)
end

local function actTick()
	local actTime = os.clock() - state.ActStart
	local cfg = actLimits(state.Act)
	workspace:SetAttribute("ClockMinutes", Director.clockMinutes())
	if state.Endless then
		-- (no texts, no chatter, no acts, no dawn: the storm, him, and the clock)
		state.Tension = math.max(0, state.Tension - ctx.Config.Director.TensionDecay)
		workspace:SetAttribute("Tension", math.floor(state.Tension))
		if os.clock() >= state.NextLightning then
			local L = ctx.Config.Director.Lightning
			state.NextLightning = os.clock() + L[1] + math.random() * (L[2] - L[1])
			Director.lightning()
		end
		ctx.Endless.tick()
		return
	end
	-- (texts wait for a quiet moment: nothing being said, no scare in the last few seconds, not
	-- while Mom's own conversation is going)
	ctx.Phone.update(state.Act, actTime, Director.isQuiet() and not state.MomTexting and os.clock() - (state.LastScareAt or -1e9) >= 6)
	Director.banterTick(actTime)

	-- tension decays
	state.Tension = math.max(0, state.Tension - ctx.Config.Director.TensionDecay)
	workspace:SetAttribute("Tension", math.floor(state.Tension))

	-- under the house (the secret ending): nothing up there matters now
	if state.Act == "Below" then
		return
	end

	-- storm
	if os.clock() >= state.NextLightning then
		local L = ctx.Config.Director.Lightning
		state.NextLightning = os.clock() + L[1] + math.random() * (L[2] - L[1])
		Director.lightning()
	end

	schedule(actTime)
	hintTick()
	lastChanceTick()
	-- nobody has got help out by now: next door, Mrs. Okafor sees the van and calls the police (a
	-- night with no call used to drag on past 20 minutes until everyone gave up)
	if state.Act == "Guest" and not state.OkaforCalled and not ctx.Escape.helpCalled()
		and actTime >= ((ctx.Config.Help.OkaforCallsAfter or 100) + (ctx.AtticRun and ctx.AtticRun.okaforWait() or 0))
			* math.max(ctx.Config.TimeScale, 0.25) then
		state.OkaforCalled = true
		ctx.Escape.okaforCalls()
	end
	-- first visits to each room in the first act got a line of their own (v139: off, flavour text
	-- nobody needed: a downvote said "too many voicelines", the owner "reduce the information")
	if ctx.Config.Thoughts.RoomLines and state.Act == "Evening" and Director.isQuiet() then
		for _, p in ctx.Util.activePlayers() do
			local root = ctx.Util.getRoot(p)
			local room = root and ctx.Rooms.find(root.Position)
			local set = ctx.Story.RoomThoughts[p:GetAttribute("Role") == "Host" and "Host" or "Guest"]
			local line = room and set and set[room.Name]
			if line then
				local seen = state.Thought and state.Thought[p]
				if not (seen and seen["Room_" .. room.Name]) then
					Director.thinkOnce(p, "Room_" .. room.Name, line)
					break -- one at a time
				end
			end
		end
	end
	investigateTick()
	-- the title "Attic Explorer": anyone who climbs up into the attic
	if ctx.Economy and ctx.Economy.achieve then
		for _, p in ctx.Util.activePlayers() do
			local root = ctx.Util.getRoot(p)
			if root and ctx.Rooms.floorOf(root.Position) == "Attic" then
				ctx.Economy.achieve(p, "Title_Attic") -- (once: nothing happens if they have it)
			end
		end
	end

	-- hard cap
	if elapsed() >= scaled(ctx.Config.HardCapMinutes) and not ctx.Escape.helpCalled() then
		Director.logTruthRaw("Dawn. A neighbor on Birch Street reported the van.")
		ctx.Escape.dawn()
		return
	end

	if state.ActEnding or not cfg then
		return
	end
	local minT, maxT = scaled(cfg.Min), scaled(cfg.Max)
	local done = false
	if state.Act == "Evening" then
		-- once the chores are done (or it's getting late) the pizza arrives; the act ends when
		-- the delivery man has gone
		if not state.Delivery and Director.pizzaDue(actTime, maxT) then
			state.Delivery = true
			state.DeliveryAt = os.clock()
			local myState = state
			task.delay(5, function()
				if state ~= myState then
					return
				end
				local ok, err = pcall(Delivery.run, ctx, D, function()
					myState.DeliveryDone = true
				end)
				if not ok then
					warn("[Director] delivery failed: " .. tostring(err))
					myState.DeliveryDone = true
				end
			end)
		end
		-- (he's gone, and that last chore is done too, unless it's getting late)
		done = (state.DeliveryDone == true and (ctx.Objectives.stepsLeft("Door") == 0 or actTime >= maxT)) or (state.DeliveryAt ~= nil and os.clock() - state.DeliveryAt > 240)
	elseif state.Act == "SmallThings" then
		-- Mom's news texts come once the house is locked (or, if nobody gets round to it, partway
		-- through the act); the act waits for the report to be watched
		-- Mom's texts: once the house is locked, when nothing else is going on (not on top of a scare,
		-- not while someone's still meant to be checking upstairs); partway through the act at the latest
		if not state.MomNews then
			local investigating = ctx.Objectives.has("Investigate") and not ctx.Objectives.isDone("Investigate")
			local calm = Director.isQuiet() and os.clock() - (state.LastScareAt or -1e9) >= 15 * math.max(ctx.Config.TimeScale, 0.25)
			if (state.MomNewsDue and os.clock() >= state.MomNewsDue and calm and not investigating) or actTime >= maxT * 0.55 then
				Director.startMomNews()
			end
		end
		local newsDone = state.MomNews and (not ctx.Objectives.has("News") or ctx.Objectives.isDone("News"))
		if newsDone and not state.NewsDoneAt then
			state.NewsDoneAt = os.clock()
		end
		-- then bed: brush your teeth upstairs (the blackout comes while they're up there)
		local scale = math.max(ctx.Config.TimeScale, 0.25)
		local investigating = ctx.Objectives.has("Investigate") and not ctx.Objectives.isDone("Investigate")
		-- (the News task itself watched: newsDone is already true while Mom is still texting)
		if ctx.Objectives.isDone("News") and not state.NewsWatchedAt then
			state.NewsWatchedAt = os.clock()
		end
		if state.NewsWatchedAt and not state.BedtimeGiven and not investigating and Director.isQuiet()
			and os.clock() - state.NewsWatchedAt >= (ctx.Config.Director.BedtimeAfterNews or 8) * scale then
			state.BedtimeGiven = true
			ctx.Objectives.add("Bedtime")
			Director.think(nil, ctx.Story.Thoughts.Objectives.Bedtime)
		end
		if state.BedtimeGiven and ctx.Objectives.isDone("Bedtime") and not state.BedtimeDoneAt then
			state.BedtimeDoneAt = os.clock()
		end
		local afterBed = state.BedtimeDoneAt ~= nil and os.clock() - state.BedtimeDoneAt >= (ctx.Config.Director.AfterBedtime or 12) * scale
			and os.clock() - (state.LastScareAt or -1e9) >= 15 * scale
			and actTime >= (ctx.Config.Director.BedtimeMinAct or 150) * scale
		-- (and a breather before the lights go: never straight after the news or a scare)
		local breather = newsDone and os.clock() - (state.NewsDoneAt or 0) >= (ctx.Config.Director.AfterNews or 40) * scale
			and os.clock() - (state.LastScareAt or -1e9) >= (ctx.Config.Director.AfterScare or 30) * scale
		done = afterBed or (actTime >= minT and beatsDone() and state.Tension < ctx.Config.Director.SmallThingsQuiet and breather) or (actTime >= maxT and breather) or actTime >= maxT + 120
	elseif state.Act == "SomeoneElse" then
		done = actTime >= maxT and not ctx.Escape.helpCalled()
	end
	if done then
		state.ActEnding = true
		nextAct()
	end
end

---------------------------------------------------------------------------
function Director.start()
	AtticRun.start()
	ctx.PlayerState.setSpawnResolver(spawnFor)
	workspace:SetAttribute("Act", "Lobby")
	workspace:SetAttribute("Midnight", nil)
	workspace:SetAttribute("ClockMinutes", Director.clockMinutes())

	ctx.Remotes.CastVote.OnServerEvent:Connect(function(player, choice)
		local v = state.Vote
		if not v or v.Result then
			return
		end
		if choice == "Skip" or choice == "NoSkip" then
			-- (only offered when everyone here has finished a night before)
			if v.CanSkip then
				v.Skip[player] = choice == "Skip" or nil
				sendVote()
			end
			return
		end
		if choice ~= "Normal" and choice ~= "Hard" and choice ~= "Nightmare" and choice ~= "Endless" then
			return
		end
		-- (NIGHTMARE and ENDLESS are for people who know the house: finished a night first)
		if (choice == "Nightmare" or choice == "Endless") and (tonumber(player:GetAttribute("StatNights")) or 0) < 1 then
			return
		end
		v.Votes[player] = choice
		sendVote()
	end)
	-- the "pick your role" pass: which friend you want to be tonight
	ctx.Remotes.PickRole.OnServerEvent:Connect(function(player, roleId)
		if player:GetAttribute("Pass_ChooseRole") ~= true or type(roleId) ~= "string" then
			return
		end
		for _, r in ctx.Story.Roles do
			if r.Id == roleId then
				player:SetAttribute("WantRole", roleId)
				return
			end
		end
	end)
	ctx.Remotes.Ready.OnServerEvent:Connect(function(player, ready)
		if state.Act ~= "Lobby" then
			return
		end
		state.Ready[player] = ready == true or nil
		broadcastLobby()
	end)

	local function readPartySize(p: Player)
		local ok, data = pcall(function()
			return p:GetJoinData()
		end)
		local td = ok and data and data.TeleportData
		if type(td) == "table" and tonumber(td.PartySize) then
			state.Expected = math.max(state.Expected or 0, math.clamp(tonumber(td.PartySize) :: number, 1, ctx.Config.MaxPlayers))
		end
	end
	for _, p in Players:GetPlayers() do
		readPartySize(p)
	end
	Players.PlayerAdded:Connect(function(p)
		if ctx.Telemetry then
			ctx.Telemetry.onboard(p, 3)
		end
		readPartySize(p)
		task.wait(1.5)
		ctx.Remotes.Lobby:FireClient(p, lobbyPayload())
		if Director.lateJoinOpen() and #ctx.Util.sessionPlayers() < ctx.Config.MaxPlayers then
			-- late arrival before the blackout: join the night
			local others = ctx.Util.sessionPlayers()
			p:SetAttribute("InGame", true)
			ctx.PlayerState.assignRoles({ p })
			local char = p.Character
			if char then
				char:PivotTo(spawnFor(p) :: CFrame)
			end
			ctx.Remotes.Notify:FireClient(p, "You made it just in time. The others are inside.", "info")
			-- (and the ones already here hear about it: nobody is alone tonight after all)
			for _, o in others do
				if o ~= p and o.Parent then
					ctx.Remotes.Notify:FireClient(o, p.DisplayName .. " made it here. You're not alone tonight.", "info")
				end
			end
			if ctx.Journey then
				-- (logged with "invite" when a friend's invite brought them: v95)
				local ok, data = pcall(function()
					return p:GetJoinData()
				end)
				local td = ok and data and data.TeleportData
				ctx.Journey.event(p, "Joined", (type(td) == "table" and td.Invited) and "invite" or nil)
			end
		elseif state.Act ~= "Lobby" then
			ctx.Remotes.Notify:FireClient(p, "A night is already under way. You'll join the next one.", "info")
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		state.Ready[p] = nil
		if state.Act == "Lobby" then
			task.defer(broadcastLobby)
			return
		end
		task.defer(function()
			if #Players:GetPlayers() == 0 or #ctx.Util.sessionPlayers() == 0 then
				ctx.restart()
			else
				Director.checkAllCaptured()
			end
		end)
	end)

	-- (v132) the room scare watches who walks into which room, four times a second
	task.spawn(function()
		while true do
			task.wait(0.25)
			if state.Act ~= "Lobby" and not ctx.Ending.isOver() then
				local ok, err = pcall(Director.apparitionTick)
				if not ok then
					warn("[Director] apparition: " .. tostring(err))
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(function()
				if state.Act == "Lobby" then
					lobbyTick()
				elseif not ctx.Ending.isOver() then
					actTick()
				end
			end)
			if not ok then
				warn("[Director] " .. tostring(err))
			end
		end
	end)
end

return Director
