--[[
	Config — every tunable number in one place.
	Times are in seconds unless the name says otherwise.
]]

local Config = {}

Config.Debug = false -- true: act timings x0.25, verbose logging

-- "Lobby" or "Game" to force a server mode (e.g. to try the lobby in Studio). nil = automatic.
Config.ForceMode = nil :: string?

-- The lobby: queue circles that teleport a group into its own reserved game server.
Config.Lobby = {
	-- nil = the same place hosts both the lobby (public servers) and the game (reserved servers).
	-- If you later add a separate game place to this experience, put its PlaceId here.
	GamePlaceId = nil :: number?,
	LobbyPlaceId = nil :: number?,
	QueueSizes = { 1, 2, 3, 4 },
	-- every circle: a countdown from the moment someone steps in, shorter once it's full; at 0 it goes with
	-- whoever's on it, to a house of its own. (v159, the owner: "Yes 15 secs. If it's full already start counting
	-- down from 5": 10 s / 3 s sent group-shoppers in alone before their friend got there, 645 of 1,107 first-night
	-- act I quits within 15 s of arriving on v157)
	Countdown = 15,
	-- (v150, the owner: "many people saying that the people joining your game randomly or joining others
	-- game randomly is really annoying") strangers are never put into each other's nights any more: no
	-- circle joins a night that started short, no night lists itself for them (MatchService). Who you
	-- went in with, Roblox friends (the lobby's JOIN card) and invites still come in. true = the v78-149
	-- matching back.
	MatchStrangers = false,
	FullCountdown = 5,
	-- game server: a group night that started short takes late arrivals (up to MaxPlayers) through the
	-- first two acts, until bedtime, and never past this many seconds. (v78 logs: 150 s caught 1 of 68
	-- teleports, while 44 of 57 lone departures had someone else leave the lobby within 8 minutes.)
	JoinOpenFor = 420,
	ReadyWait = 12, -- game server: wait this long at most for everyone's client to finish loading (v110)
	ArrivalTimeout = 20, -- game server: start without stragglers after this long (v87: 21 players left a
	-- server whose night never started, within 2-17 s of arriving; latecomers can still join the night)
	ReturnDelay = 35, -- game server: seconds on the ending screen before the next night starts (LOBBY to leave)
}

-- The owner's test panel (AdminService): these UserIds (plus the experience owner, plus Studio).
Config.Admins = { 915496194 }
-- (v163) testers: the owner's friends with the full admin panel and every pass. Added / removed by the owner in the admin
-- panel's TESTERS tab (saved in DataStore Testers_v1); UserIds here are testers too, always
Config.Testers = {}

Config.MinPlayers = 1 -- 2-4 recommended; 1 is allowed so the game can be tested solo
Config.MaxPlayers = 4
Config.LobbyCountdown = 10

-- Act lengths in minutes. An act ends at Max, or earlier once its exit condition is met (never before Min).
Config.TimeScale = 1
Config.Acts = {
	-- (v126, the owner: "The game is too short... I want this to be a fully polished 15-20 minute game where
	-- BPM goes 120+. Make it constantly scary". The owner's later word wins over v117's "10 minutes on
	-- average": a longer build-up with him seen more, and a much longer hunt. Before: v117 ~10 min.)
	Evening = { Min = 2.5, Max = 5 }, -- (v117: 2 / 4)
	SmallThings = { Min = 4.5, Max = 6 }, -- (v117: 3 / 4.5)
	-- (v134, the owner: "Blackout part is too long": with no help called the dark ran 12 minutes before Mrs. Okafor's
	-- part even began. Now 3-4; v126: 10 / 12; v117: 4.5 / 5)
	SomeoneElse = { Min = 2, Max = 2.5 }, -- (v135: 3-4)
}
-- no night ends sooner than this (the police, the car and next door wait for it), except a night
-- that skipped to the blackout. v135 (the owner, a screenshot: "Police: 4:48", "Blackout still too long"): off; the police
-- come PhoneResponse after the call and the exits open ExitsAfter into the hunt, whatever the clock says (v134: 600; v126: 900)
Config.MinNight = 0
-- a night where everyone has played before: the build-up acts could run shorter (this much of
-- their length). Off: the owner found the night too fast; repeat groups can SKIP TO THE BLACKOUT.
Config.VeteranPace = {}
Config.HardCapMinutes = 60

-- The in-game clock starts at 8:47 PM and runs faster than real time.
Config.ClockStartMinutes = 20 * 60 + 47
Config.ClockRate = 1.5
Config.NewYearClock = 23 * 60 + 41 -- (v183, Economy.NewYear) the evening starts here and waits at 11:59 for the countdown

Config.Movement = {
	Walk = 10,
	Crouch = 5,
	Sprint = 17,
	StaminaMax = 100,
	StaminaDrain = 14, -- per second while sprinting
	StaminaRegen = 9,
	RunnerDrainMultiplier = 0.6,
	-- (v104, a player: "most loopable enemy in horror games". Run dry and you're winded: no sprint
	-- until your breath is back to this much. Before, a sprint at 0 stamina flickered back on at 1,
	-- so you could stutter-sprint forever at about his chase speed and circle a table all night.)
	WindedRecover = 35,
	CrouchCameraOffset = -1.6,
}

-- Noise radii (studs). The intruder hears anything inside the radius (x0.55 through a floor).
Config.Noise = {
	Crouch = 4,
	Walk = 16,
	Sprint = 38,
	RunnerSprint = 26,
	Door = 14,
	DoorSlam = 45,
	Microwave = 22,
	Knock = 50,
	Deadbolt = 20,
	GlassBreak = 140,
	PhoneCall = 30, -- (Hard: a 911 call at full voice)
	PhoneWhisper = 16, -- (Normal: whispering into the phone at the window)
	Struggle = 30,
	GarageRelease = 70,
	GarageMotor = 90,
	Breathing = 9,
	Cough = 35,
	FloorDropMultiplier = 0.55,
}

Config.Nerve = {
	Max = 100,
	AloneDarkDrain = 0.3, -- per second, acts 2+ (with your flashlight on: AloneDrain)
	DarkFloor = 50, -- the dark alone drains you down to here; below it, only he does
	AloneDrain = 0.15,
	NearFriendsRegen = 0.9,
	LitRegen = 0.35,
	SeeIntruder = 14, -- one-off hit
	SeeIntruderDrain = 2.5, -- per second while visible
	NearIntruderRadius = 24, -- him this close (same floor), seen or not...
	NearIntruderDrain = 2, -- ...drains up to twice this per second, the closer the more
	FriendCaptured = 20,
	ScareEvent = 6,
	FriendRadius = 28,
	Heavy = 40, -- below this: heavy breathing, tremor
	Panic = 15,
}

Config.Flashlight = {
	BatterySeconds = 480,
	Range = 48,
	Angle = 48,
	Brightness = 3.2,
}

Config.Intruder = {
	--[[
		Brain = "Figure": the hunt works like the Figure in DOORS. He hunts by SOUND. He walks a
		patrol between rooms; a quiet noise (a door, a lock, the microwave) makes him growl and come
		to look; a loud one (anyone walking or running near him, glass, a slam) makes him roar and
		CHARGE at it, re-aiming at every new footstep, then thrash around where it came from,
		grabbing whatever he runs into. Crouch and you're silent. Hide near him and he stops at your
		hiding spot to listen: keep your heartbeat steady (the heartbeat minigame) or he rips the
		door open. His sight is short (a dark house, a mask): close up, or your flashlight.
		"Classic" is the older brain (he always feels roughly where you are).
	]]
	Brain = "Figure",
	-- (his speeds. v102, the owner: "make him faster": chasing or charging he now outpaces your walk
	-- (10) but not your sprint (17): seen, you run (and hide). Before, everything sat under 10.)
	-- (v126, the owner: "Make the monster much scarier and harder... I want him to automatically sprint to my
	-- current location": every speed up a notch, all still under your sprint)
	ChargeSpeed = 13, -- going for a sound he's sure of (you walk at 10, sprint at 17) (v125: 12)
	InvestigateSpeed = 10, -- (v125: 9)
	ChargeSearchTime = 5, -- thrashing about where the noise was, after a charge
	InvestigateSearchTime = 6,
	InspectTime = { 7, 10 }, -- standing at your hiding spot, listening (v91: +1 s for the heartbeat's longer lead-in)
	InspectNearChance = 0.4, -- walking right past an occupied spot (not holding breath): he stops (v125: 0.25)
	WalkSpeed = 8, -- lying low between hunts
	SneakSpeed = 5,
	ProwlSpeed = 11, -- (Classic brain) going to where he feels you are
	ChaseSpeed = 13.5, -- he can see you: faster than you walk, slower than you sprint, and he never stops (v125: 12.5)
	LungeSpeed = 14.5, -- the last few steps (v125: 13.5)
	MaxSpeed = 15, -- a hard cap on all of the above: never as fast as your sprint (v125: 14.5)
	--[[
		(v126) He knows where you are. Every SenseEvery seconds of the hunt (the first SenseFirst in), he
		picks one of you, the one he went for longest ago, and sprints at SenseSpeed to where they are
		RIGHT NOW: out in the open, he charges, re-aiming as they move (SenseHoming s); hiding, he runs
		to their hiding spot and listens at it (the heartbeat). The one he's after is told.
	]]
	-- (v149, the owner: "make the monster always chasing you": 15 / 24-34)
	SenseFirst = 6,
	SenseEvery = { 18, 26 },
	SenseSpeed = 14,
	SenseHoming = 10,
	-- (v148) seen by the one he's about to run at: he stops dead and stares at them this long first (10-70 studs)
	GlareFor = 1.5, -- (v174: long enough for the bow)
	GlareSpot = 20, -- (v172) spotting someone from farther than this, he stares first...
	GlareRun = 16, -- (v182) and in the middle of a run at them, if they turn round and see him this far off or more
	GlareEvery = 45, -- ...at most this often for one player
	-- (v127, the owner: "Make him constantly run after someone") between those, he never just patrols: with
	-- nothing else to do he's running after one of you again within PursueGap s, keeping on the same one for
	-- up to PursueFor s (re-aiming as they move), then the one he went for longest ago. Hiding: he runs to
	-- the spot and listens. (Not while he's carrying someone off, stunned, or listening at a door.)
	PursueGap = 0.4, -- (v149, "make the monster always chasing you": 1.2; v135: 2.5)
	-- (v136, a player's downvote: "how is it scary but fair when the ghost can literally find you when you're standing
	-- completely still") someone who has kept still StillAfter s (and has no flashlight on) isn't run at exactly: his runs
	-- go to a guess StillMiss studs off and don't re-aim at them while they keep still; moving again gives them away
	StillAfter = 1.5,
	StillMiss = 11,
	-- standing still in the dark, he has to be nearer to make you out (crouched and still is better still)
	StillSightMultiplier = 0.75,
	PursueFor = 40, -- (v149: 18: he stays on one of you)
	-- (v128) those quiet runs go at PursueSpeed, under the loud SenseSpeed: still faster than your walk, so
	-- walking away doesn't lose him, but a sprint does (v126-127 logs: first-nighters' captures doubled and
	-- groups of two lost one in three to a second capture)
	PursueSpeed = 12.5, -- (v149: 11.5 barely outpaced a walk; still well under your sprint 17)
	-- (v128) just freed: after FreedGrace, neither run picks you for this much longer, and while anyone else
	-- hasn't been caught yet they come first (v126-127: half the deaths came within 60 s of getting free)
	FreedLeaveAlone = 22, -- (v177: 45)
	-- (v180) on your first night (Normal only) both last this much longer: v177-179 logs, half of everyone who reached the hunt died in it
	-- (v175: 39%) and one in four got out (38%), most of them 36-60 s after getting free. Anyone who's finished a night gets all of him
	RookieFreedGrace = 16,
	RookieFreedLeaveAlone = 18,
	LastLifeLast = true,
	GrabRange = 4.5,
	FOV = 90, -- degrees
	-- (short sight: he hunts by sound. Lit rooms and your beam still give you away)
	SightLit = 28,
	SightDark = 18, -- (v133, the owner: "he's still so dumb sometimes just walks past me"; v126: 13, v125: 10)
	SightFlashlight = 40, -- a flashlight in the dark gives you away
	CrouchSightMultiplier = 0.6,
	PeripheralRange = 10, -- sensed regardless of facing (v133: 7; only crouched and still beats it)
	HearWalk = 15, -- walking (not crouched) this close: he notices you behind him (v133: 12; v125: 10)
	HearSprint = 16, -- running
	HearFlashlight = 12, -- your beam on the walls around him
	SoloChaseSlowdown = 1, -- studs/s slower when playing alone
	RookieChaseSlowdown = 1.5, -- (v129) and this much slower after someone on their first night (Normal only)
	ChaseLoseSightTime = 2.5, -- out of sight this long and he's back to following your trail
	-- what he knows
	SenseDelay = 3, -- he feels where you were this many seconds ago
	HideGrace = 8, -- after leaving a hiding spot, he can't feel you for this long
	-- (v125, a player: "you can literally just hide and wait 2 mins and you've won") a hiding spot goes
	-- stale: stay in the same one this long and he smells you there. A warning first (HideStaleWarn
	-- before), then he comes and listens at it (the heartbeat). Still there HideStaleAgain after he
	-- left, and he rips it open: move between hiding spots, don't camp one.
	HideStale = 30, -- (v125: 40)
	HideStaleWarn = 8,
	HideStaleAgain = 25, -- (v128: 15; v125: 20)
	-- searching hiding spots
	SearchChecks = 2,
	TrueSpotWeight = 1.5, -- the spot you're really in is this much likelier to be opened
	SeeHideCheckChance = 1, -- he saw you get in
	OpenFindChance = 0.85, -- he opens your spot without having seen you (v125: 0.75)
	BreathHoldSave = 0.6, -- holding your breath cuts that by this much
	AmbushChance = 0.4, -- after a search: pretend to leave, wait round the corner
	AmbushTime = 9, -- (+0-5 s)
	-- between hunts: a short breather near the players' floor, then he patrols
	WithdrawMin = 8, -- (v125: 14)
	WithdrawMax = 14, -- (v125: 22)
	WithdrawNotice = 30, -- seen this close while he's lying low, and he comes anyway
	StunTime = 7,
	RetreatAfterStun = 30,
	RetreatAfterCapture = 10, -- after a capture he walks off somewhere far from the boiler room (v125: 14)
	RetreatBlind = 4, -- ...ignoring everyone only this long; then whoever he sees close, he chases
	RetreatBlindStun = 10, -- (pepper-sprayed: a longer head start)
	CaptiveGrace = 45, -- and for this long ignores the basement (struggling, rescues): the rescue window
	FreedGrace = 28, -- (v177, "He isn't even trying to catch me half the time": 60, most of a lone player's hunt; he comes for them again after FreedLeaveAlone) (v128: 40) just got free (yourself or a friend): he can't see, hear or grab you for this long
	-- patrolling (nobody to sense): he sweeps the rooms you were last in, listening
	PatrolSpeed = 9.5, -- (v125: 8.5)
	PatrolPause = { 1.5, 3 },
	PatrolCheckChance = 0.4, -- at each stop: tear open a hiding spot nearby (v125: 0.25)
	DriftAfter = 60, -- nobody has met him this long: his patrols lean toward people out in the open
	DriftWeight = 14,
	PatrolCaptiveCheck = 90, -- with someone tied up: back past the boiler room this often
	RescueNoise = 45, -- cutting a friend free: he hears it this far away
	StuckRelocate = 20, -- no real progress this long (nobody watching): he moves through the walls
	BasementIdle = 40, -- in the basement with nobody (and no captive) there: he comes back up
	CaptiveCheckInterval = 150,
	ForceLockTime = 5,
	TrappedEscapeTime = 90,
	ThinkRate = 0.1,
}

-- Difficulty (voted before the night): Hard overrides these. Intruder keys override Config.Intruder.
Config.Difficulty = {
	VoteTime = 12,
	Hard = {
		Intruder = {
			WalkSpeed = 9.5,
			PatrolSpeed = 10.5,
			ProwlSpeed = 13,
			SenseDelay = 2,
			HideGrace = 6,
			OpenFindChance = 0.92,
			SearchChecks = 3,
			AmbushChance = 0.55,
			WithdrawMin = 5,
			WithdrawMax = 9,
			RetreatAfterCapture = 7,
			CaptiveGrace = 30,
			FreedGrace = 20,
			-- (Hard keeps the sharper senses Normal had before it was eased)
			SightLit = 32,
			SightFlashlight = 45,
			GrabRange = 5,
			HearWalk = 17,
			SightDark = 21,
			PatrolCheckChance = 0.55,
			SoloChaseSlowdown = 0.6,
			RookieChaseSlowdown = 0,
			RookieFreedGrace = 0,
			RookieFreedLeaveAlone = 0,
			ChargeSpeed = 14,
			InvestigateSpeed = 11,
			ChaseSpeed = 14.5, -- (Hard: only a sprint gets away)
			LungeSpeed = 15.5,
			MaxSpeed = 16,
			InspectNearChance = 0.55,
			HideStale = 22,
			HideStaleAgain = 12,
			SenseFirst = 5,
			SenseEvery = { 13, 19 },
			SenseSpeed = 15,
			GlareFor = 1.0,
			PursueGap = 0.3, -- (v135: 1.5; v148: 0.8)
			StillMiss = 8,
			PursueSpeed = 13.5,
			FreedLeaveAlone = 15,
			LastLifeLast = false,
		},
		Heartbeat = { Interval = 0.8, Misses = 2, Window = 0.22, Travel = 0.9, Lead = 1.2, ForgiveWrong = false },
		BatteryMultiplier = 0.7, -- flashlights die faster
		PoliceMultiplier = 1.25, -- help takes longer to arrive
		LastChance = 30,
	},
	-- NIGHTMARE (v103, opt-in, for players who've finished a night): everything Hard has, plus this
	-- laid over it (workspace "Nightmare" = true, "Difficulty" stays "Hard"). Caught once and you're
	-- dead (a revive brings you back); 2x coins; its own title and badge.
	Nightmare = {
		Intruder = {
			WalkSpeed = 9,
			PatrolSpeed = 10,
			ProwlSpeed = 14,
			InvestigateSpeed = 10.5,
			ChargeSpeed = 14.5,
			ChaseSpeed = 15.5, -- (your sprint is 17: you get away only running, and only so long)
			LungeSpeed = 16.5,
			MaxSpeed = 16.8,
			SightLit = 36,
			SightDark = 24, -- (v133: 14, below Hard's by mistake)
			SightFlashlight = 50,
			SenseDelay = 1.5,
			HideGrace = 5,
			OpenFindChance = 0.9,
			SearchChecks = 3,
			AmbushChance = 0.65,
			WithdrawMin = 4,
			WithdrawMax = 7,
			InspectNearChance = 0.6,
			SoloChaseSlowdown = 0.4,
			GrabRange = 5.2,
			HideStale = 18,
			HideStaleAgain = 10,
			SenseFirst = 4,
			SenseEvery = { 9, 14 },
			SenseSpeed = 16,
			GlareFor = 0.8,
			PursueGap = 0.25, -- (v135: 1; v148: 0.6)
			StillMiss = 6,
			PursueSpeed = 15,
			FreedLeaveAlone = 0,
		},
	},
}

-- The heartbeat minigame (DOORS-style): he's listening at your hiding spot. Half-hearts fly in
-- from the left and the right; press that side as each one reaches the heart. Miss too many and
-- he hears you. (Hard: Config.Difficulty.Hard.Heartbeat overrides.)
-- (Normal was failed 14 times out of 22 in the first day of logs, and no pass ever counted: it's
-- meant to be tense, not a wall. Hard keeps the tight version.)
-- (v81: still failed 34 times out of 61 on Normal; wider and slower again. Normal should be passed
-- most of the time by anyone who tries.)
Config.Heartbeat = {
	Interval = 1.25, -- seconds between beats
	Travel = 1.3, -- how long a half-heart takes to fly in (easier to read)
	Window = 0.38, -- seconds either side of arrival that count (forgiving on touch screens) (v126: 0.42)
	Lead = 2.4, -- the heart shows this long before the first beat (time to read it: v88-90 Normal passed 28 of 60)
	Misses = 2, -- this many misses and he hears you (v126, the owner: "much harder": 3 -> 2)
	-- (v87 logs: passed only 15 times out of 50 on Normal, and that failure was most of the upstairs
	-- bathroom captures. The side buttons now show on every device, not just touch (PC players had
	-- only Q / E to go on), and on Normal the first wrong-side press on a beat is forgiven: press
	-- the other side in time and it still counts. Doing nothing still fails. Hard: no forgiveness.)
	ForgiveWrong = true,
	RookieMisses = 1, -- (v166) a first night on Normal: one more miss allowed (first-nighters failed 40%)
}

Config.Hiding = {
	HoldBreathMax = 8,
	HoldBreathRecover = 1.5, -- seconds of recovery per second of breath
	-- v147 PEEK (hold R / the PEEK button): lean out of the spot to see the room. He can catch you
	-- at it: within PeekSeenRange, facing you, nothing in between, for PeekSeenTime seconds
	PeekOut = 1.5, -- studs the eye leans out towards the way out
	PeekSeenRange = 15,
	PeekSeenTime = 0.6,
	PeekAjar = 32, -- degrees a wardrobe's doors open while you peek
}

Config.Capture = {
	RescueHold = 5,
	RescueHoldTool = 2.5,
	StrugglePerPress = 2.2, -- percent (v148: ~45 presses, was 1.6 = 63: a third of hunt quits were players still tied up)
	StruggleNoiseEvery = 12, -- presses
	LastChance = 45, -- seconds everyone-captured players get to struggle free before the bad ending
}

-- (v154) the attic part (Director/AtticRun): the first call from the window drops; plug the booster back in up in the attic
-- (v182) SLAM THE DOOR on him (DoorService): an open door between you and him, just behind you
Config.Slam = {
	Reach = 9, -- studs from the middle of the doorway (and Side to either side of it)
	Side = 6,
	Clear = 1.4, -- you have to be through it
	HimWithin = 45,
	TooLate = 3.6, -- he's in the doorway already
	Hold = 3.4, -- s it holds him, from when he gets to it: three knocks, a silence, two bangs, in
	HoldHard = 2.4,
	HoldNightmare = 1.6,
	Again = 20, -- s before the same door can be slammed again
	Lapse = 14, -- he never came to it: just a shut door again
}

-- (v183) DEAD, NOT GONE (HauntService): out of the night with friends still in it, you can make a noise somewhere far from them; he
-- goes to look, and stands there wondering. v181's logs: 141 of 223 deaths came with friends still in, and a third of those left
Config.Haunt = {
	Enabled = true,
	First = 5, -- s after you're out before the first one
	Every = 25, -- s between two
	Retry = 5, -- he was busy with someone: that one didn't count
	Puzzled = 4, -- s he looks round there before he's after anyone again
	FromFriends = 22, -- studs, at least, from everyone still in the house
	Sounds = { "ChairDrop", "PlateCrash", "CeilingThud", "Knock", "BodyFall" },
}

Config.Attic = {
	Enabled = true,
	PlugHold = 1.2,
	HeHearsAfter = 2.5, -- s after the booster's plugged in: the ladder creaks
	ClimbDelay = 4, -- then he's up through the hatch
	ClimbGap = 3, -- (v177: 10 s of standing at the ladder; his runs pick someone on his own floor first anyway) (v165) no second climb within this long of the last (he kept going up and down after whoever he re-aimed at)
	LadderUp = 3, -- (v158) up the ladder on his own (a chase after someone in the attic): the creak, then he's up 3 s later
	LeaveAfter = 12, -- s with nobody left up there: he climbs back down (v165: 6, and a teleport; his chases bring him down first now)
	-- (v155, the v154 logs: 906 drops, then 1,538 captures; only 158 plugged the booster in and 559 of those nights ended on Mrs.
	-- Okafor's call instead) whoever's at the window when the call drops gets this long before he comes for them, to get to the
	-- hatch; and while the booster's still out, Mrs. Okafor waits this much longer before she calls
	DropGrace = 14, -- (v177: 32; he saw and heard nothing of them the whole time)
	DropLeaveAlone = 14, -- (v177) and this much longer his runs go elsewhere, but he sees them if they walk into him
	DropGraceHard = 8,
	RookieDrop = 8, -- (v182) both this much longer on a first night (Normal)
	OkaforWait = 60,
	OkaforAfterPlug = 50, -- (v180) and this long after the booster's plugged in: he comes up, you hide, he goes, you call
	-- (v155) the attic is no safe room: stay up there this long and he comes up the ladder after you (Hard x0.6)
	CampAfter = 12, -- (v177: 18)
	CampPending = 40, -- (v182: 22: those who plugged it in took 40 s from the hatch, most were caught up there first) (v177: 30) -- (while the booster still needs plugging in: time to find it)
	HideMarkers = 22, -- (v157) s the "!" stays on the attic's hiding spots after he's up the ladder
}

Config.Help = {
	-- (v88-90 logs: once help was called only 7 of 200 players left before the police came, while the
	-- hunt is the game; nights ran ~11 min against the ~13 the owner wants: a longer hold-out)
	PhoneResponse = 75, -- (v135: 90; v134: 150; v126: 100 with MinNight 15 min; v117: 120; v94: 200 was "too long", the owner)
	NeighborResponse = 75, -- (v135: 90; v134: 150)
	CarResponse = 60, -- (v134: 90)
	CellCallDuration = 15, -- (Hard)
	CellCallDurationNormal = 10,
	OkaforCallsAfter = 30, -- (v134: 300; v126: 60) -- seconds into the last act with no help called: Mrs. Okafor sees the van and calls the police
	OkaforResponse = 60, -- (v134: 120)
	-- the call goes through and he hears it (he screams and charges the caller): on Normal the caller
	-- gets this head start to hide (v81 logs: most upstairs-bathroom captures came 3-12 s after the
	-- call ended, the caller still at the window). Hard: none.
	CallerGrace = 10, -- (v87: 6 s ran out just as he arrived; most bathroom captures followed a call)
	CallerGraceHard = 0,
	LandlineCallDuration = 6,
	NeighborWait = 20, -- (was 15)
	-- (v116, a player: "way too short, I escaped in 3 mins": the car and her door worked from the first
	-- second of the hunt; keys grabbed before the blackout meant a drive-off 3 s in) the car won't start
	-- and Mrs. Okafor doesn't wake until the hunt has run this long. Calling 911 is ~130 s anyway.
	ExitsAfter = 60, -- (v135: 90; v134: 240)
	JunctionRepair = 10,
	-- (v125) the police pulling up doesn't end the night by itself: they're at the front, he knows
	-- it's over and comes for whoever is still inside, wherever they are. Get out the front door.
	-- After this long the police come in anyway (whoever's still alive in there is found).
	-- (v157, the owner: "At the end we must escape through the front door": out the front door is the only way out now; anyone free and
	-- still inside when it runs out, he takes. So the time to get there is back: v134-156 30 / 25)
	FinalRun = 45,
	FinalRunHard = 35,
	FinalRunGrace = 3, -- seconds after the door opens before he starts going for you
}

-- ENDLESS (v172, EndlessService): no police, no way out, he gets worse. For players who've finished a night
Config.Endless = {
	Grace = 12, -- seconds of dark before he comes
	LevelTime = 45, -- a level every this many seconds
	TopLevel = 10, -- by this level his numbers are NIGHTMARE's (level 1: Normal's)
	TiedTime = 45, -- tied up this long: he comes back for you
	SupplyFirst = 6,
	SupplyEvery = 28,
	MaxOut = 2, -- supplies waiting in the house at once
	SupplyCoins = 6,
	OpenNoise = 16, -- how far a supply box being opened is heard
	Loot = {
		{ Item = "EnergyDrink", Weight = 30 },
		{ Item = "Firecracker", Weight = 28 },
		{ Item = "PepperSpray", Weight = 24 },
		{ Item = "Taser", Weight = 13 },
		{ Item = "Rocket", Weight = 5 },
	},
	-- over his numbers at every level: a rescue buys seconds here, not a minute and a half
	Intruder = { FreedGrace = 14, FreedLeaveAlone = 0, RookieFreedGrace = 0, RookieFreedLeaveAlone = 0, CaptiveGrace = 14, RetreatAfterCapture = 5, SenseFirst = 2 },
}

-- The Director: tension ceilings per act, seconds between scheduled events, storm cadence
Config.Director = {
	Ceiling = { Evening = 25, SmallThings = 65, SomeoneElse = 85, Guest = 100 },
	Gap = {
		-- (v139, a downvote: "crappy jumpscares": fewer small ones, so each lands; v126: 18-32 / 16-30)
		Evening = { 26, 42 },
		SmallThings = { 22, 38 },
		SomeoneElse = { 32, 55 },
		Guest = { 45, 80 },
	},
	TensionDecay = 0.5, -- per second
	-- (v172: 35; the logs: most who gave up on the blackout did it 20-80 s in, in the dark with nothing happening yet)
	HuntDelay = 15, -- seconds from the blackout to the hunt
	Lightning = { 20, 50 },
	SmallThingsQuiet = 40, -- act II ends (after Min) once tension falls below this
	BeatSpacing = 30, -- (v139: 25) a scripted scare waits this long after the last one (one thing at a time) (v126: 35)
	AfterNews = 22, -- (v117: 28) -- act II ends this long after the news was watched at the soonest...
	BedtimeAfterNews = 4, -- (then "Get ready for bed" comes; brushed, the lights go AfterBedtime later)
	AfterBedtime = 5, -- (v94: 12; the owner wanted less waiting before the blackout)
	BedtimeMinAct = 150, -- (v148: 260 held a median 139 s of nothing after brushing your teeth; v126: 120) -- (but act II still runs at least this long: its scares need room)
	AfterScare = 22, -- (v117: 30) -- ...and this long after the last scare
	-- (v132, the owner: "When a person enters the upstairs room to close the window make the light flicker and let
	-- him show for a sec and then disappear suddenly with a loud sound effect too. These are the types of scares I want
	-- you to add through the game.") Walking into a room: its lights stutter, he's standing there for a second, then
	-- they snap off with a loud hit and he's gone. The first act's open-window rooms always (the first time in);
	-- other rooms by chance, once a night each; in the hunt (power out: your flashlight stutters) less often, and only
	-- when he's really far away.
	-- (v141) FirstAt: the night's first sighting, this many seconds into act I, wherever you are (Director.firstScare);
	-- (v142's SecondAt, a second one in act I, went in v144: one scare in act I, one in act II, nothing else before the blackout)
	-- (v144) the acts before the blackout are quiet: the scheduler only picks these ambient events in them (no knocks, slams,
	-- flickers, figures); their scares are the act I room scare (Apparition.FirstAt) and act II's HallStare (Director BEATS)
	QuietActs = { Evening = true, SmallThings = true },
	Ambient = { Thunderclap = true, DogBark = true },
	Apparition = { Chance = 0.45, Cooldown = 55, Spacing = 10, NotBefore = 25, HuntChance = 0.25, HuntCooldown = 100, HuntFar = 45, FirstAt = 55 }, -- (v148 FirstAt 90 -> 55: act I quits peak 1-3 min in)
	-- (v179) the piano plays in the dark (Director/Piano): from this many s into the hunt, for so long, and the moment you get to look
	Piano = { From = 30, For = 44, Look = 0.7, Calm = 10 },
	CeilingSteps = 20, -- (v113) seconds into the Evening: footsteps cross the ceiling over someone
}

-- Inner monologue: the character thinking out loud about what to do next
Config.Thoughts = {
	Duration = 5, -- seconds each line stays on screen
	IdleHint = 45, -- seconds without progress before they remind themselves of the next task
	-- (v136, a player: "the protag won't shut the hell up every 1 minutes spilling some worthless info") each reminder of
	-- the same step waits twice as long as the last, never more often than IdleHintHunt once he's hunting, and never
	-- within HintQuiet s of any other line
	IdleHintMax = 180,
	IdleHintHunt = 120,
	HintQuiet = 20,
	-- his runs' lines ("Footsteps. Running.", "He's after me.") at most this often per player
	RunLineGap = 90,
	-- (v139, a downvote: "bro too many voicelines, crappy jumpscares"; the owner: "reduce the amount of information
	-- constantly coming and make it more relevant") a scare's reaction line at most this often per player
	-- (Director.react), no first-visit room lines, thoughts are read, not spoken (client Thoughts)
	ReactGap = 45,
	RoomLines = false,
	Spoken = false,
	BanterPerAct = 1, -- the friends' conversations (Story.Banter): one per act
	BanterReacts = 2, -- their reactions after a scare: this many a night
	FirstHint = 3, -- seconds into the night before the first task nudge (it queues behind the opening line)
	QuietGap = 4, -- seconds of quiet after a thought or conversation before a text or banter comes in
}

Config.ChatRange = 50

-- Badges: create them in Creator Hub (Experience > Associated Items > Badges) and paste the
-- IDs here. Each ending awards its badge to everyone there; FirstNight goes to anyone who
-- finishes a night. Leave 0 to skip.
Config.Badges = {
	FirstNight = 409399923712093,
	Sirens = 3788492021707417,
	CaseClosed = 1030736154491153,
	NextDoor = 3075408998090267,
	Taillights = 907725296038042,
	LockedIn = 846738538364517,
	Dawn = 4397989281257179,
	GoneQuiet = 2732889922402301,
	GotAway = 1526454404455151,
	HardSurvivor = 3696145087218819, -- survived a night on Hard
	Nightmare = 3428208981624377, -- survived a NIGHTMARE night (v103)
	Rescuer = 1978303375336712, -- cut a friend free
	NotYourFamily = 892775622827536, -- the secret ending, out from under the house
	ForeverFamily = 2482890253693907, -- the secret ending, nobody left the table
	Halloween2026 = 1401087647562759, -- found 5 candies during Halloween 2026 (EconomyService.addCandy)
}

--[[
	Shop (server/Services/ShopService, client/Controllers/Shop). Game passes and donation products
	are created in the Creator Hub (Monetization); paste their IDs here. Id 0 = not set up yet:
	the item still shows in the shop, marked "Soon". Price is only shown until Roblox reports the
	real one.
]]
-- (v121) invites pay: whoever brings a brand-new friend gets Coins (kept for them if they're offline),
-- the friend gets Welcome coins (StatsService checkReferral; on top of the flashlight colours)
Config.Referral = { Coins = 200, Welcome = 100 }

-- (v175) the owner's Roblox community: Roblox's join window opens as a night starts (CommunityService, client Community). Coins: a small
-- thank-you, once per player. AskEvery: seconds between two asks; AskMax: asks in all, then never again
Config.Community = { Id = 974539287, Name = "AlderLane Games", Coins = 100, AskEvery = 3 * 86400, AskMax = 4 }

-- (v184) the items the passes give (and the flashlight everyone finds) as textured Creator Store meshes in your hand, fitted like the
-- rolled weapons (shared/WeaponFit, ToolService; each checked: only its meshes and textures are kept). Also on the lobby's pass stands.
-- Until one's loaded the old block-built item is used.
Config.ItemModels = {
	Taser = { Id = 8567261803, Axis = "Z", Tip = -1, Len = 1.5, Grip = { 0, -0.45, 0.62 }, Gun = true }, -- "Taser" (a yellow X26)
	Rocket = { Id = 145390525, Axis = "X", Tip = -1, Len = 5.2, Grip = { -0.12, -0.6, 0 }, Gun = true }, -- "A Bazooka/Rocket Launcher" (an RPG-7)
	NightVision = { Id = 139203903570107, Axis = "Z", Tip = -1, Len = 1.3, Grip = { 0, -0.3, 0.2 }, Gun = true }, -- "Tactical Night Vision Goggles"
	Flashlight = { Id = 9997156660, Axis = "Z", Tip = 1, Len = 1.9, Grip = { 0, 0, -0.3 }, Gun = true }, -- "Flashlight" (a black metal torch)
}

Config.Shop = {
	Passes = {
		-- (14 Oct: the owner wants Robux for all-ages access. Every pass does more now, the pepper spray
		-- pass is a taser, and VIP bundles the perks)
		-- v106 (21 Oct, the owner): the admin panel, most of what the owner's has (not coins, passes,
		-- paid items or revives); a night it's used on pays no coins and counts for no board
		{ Key = "AdminPanel", Group = "Friends", Short = "Troll your friends, run the night. (Pays no coins.)", Sign = "Troll your friends", Id = 2044988494, Price = 249, Name = "Admin panel", Desc = "Troll friends: jumpscare, fling, freeze, set him on them. Run the night: skip acts, god mode. (No coins on nights you use it.)" },
		-- (v108, 21 Oct: about 8 of 2,714 players own a pass. More things worth wanting at a price a small
		-- balance covers: the cheap ones down to 15-19, the taser 39, the rocket 79; three new ones)
		{ Key = "NightVision", Group = "Him", Short = "See in the dark for 60 seconds, every night.", Id = 2045276660, Price = 15, Name = "Night Vision", Desc = "Night vision goggles every night: see in the dark for 60 seconds. Spot him before he spots you." },
		{ Key = "DoubleCoins", Group = "Coins", Short = "Twice the coins, every night.", Id = 2045798689, Price = 39, Name = "2x Coins", Desc = "Double the coins from every night you play. Stacks with VIP." },
		{ Key = "Rocket", Group = "Him", Short = "2 rockets every night. A hit blows him off his feet.", Sign = "2 rockets every night", Id = 2039534472, Price = 79, Name = "Rocket Launcher", Desc = "Start every night with a rocket launcher: 2 rockets. A hit blows him off his feet, then he limps away." },
		{ Key = "VIP", Group = "VIP", Short = "7 passes in one, +50% coins and the VIP tag.", Sign = "7 passes in one", Id = 2036510399, Price = 99, Name = "VIP", Desc = "7 passes in one: Night Vision, Silent Steps, Head Start, Marathon, the battery that never dies, every flashlight colour and pick your role. Plus +50% coins every night and the VIP tag." },
		{ Key = "PepperSpray", Group = "Him", Short = "3 shots every night. A hit stuns him.", Sign = "3 shots every night", Id = 2006030307, Price = 39, Name = "Taser", Desc = "Start every night with a taser: 3 shots. A hit stuns him, then slows him right down." },
		{ Key = "Silent", Group = "Him", Short = "Half the footstep noise. Hold your breath longer.", Id = 2044448668, Price = 29, Name = "Silent Steps", Desc = "Your footsteps make half the noise, and you can hold your breath 50% longer while hiding." },
		{ Key = "Supporter", Group = "Coins", Short = "+20% coins, a tag and a gold flashlight.", Id = 2008280313, Price = 10, Name = "Supporter", Desc = "+20% coins every night, a SUPPORTER tag, a gold flashlight and a star on the donation board." },
		{ Key = "Colours", Group = "Coins", Short = "Every flashlight colour, plus the pale Ghost beam.", Id = 2005832310, Price = 15, Name = "Flashlight colours", Desc = "Every flashlight colour, plus the pale Ghost beam." },
		{ Key = "ChooseRole", Group = "Coins", Short = "Choose who you are, and what you start with.", Id = 2006193593, Price = 10, Name = "Pick your role", Desc = "Choose who you play every night, and what you start with: Jamie's flashlight, Riley's toolkit, Morgan's energy drinks or Casey's firecrackers." },
		{ Key = "Marathon", Group = "Him", Short = "Sprint longer. Get your breath back twice as fast.", Id = 2005053525, Price = 15, Name = "Marathon", Desc = "Sprint for longer and get your breath back twice as fast." },
		{ Key = "Battery", Group = "Him", Short = "Your flashlight never runs out.", Id = 2005388315, Price = 15, Name = "Long-life battery", Desc = "Your flashlight never runs out." },
		{ Key = "HeadStart", Group = "Him", Short = "Start with a flashlight and a spray can.", Id = 2006721483, Price = 19, Name = "Head start", Desc = "Start every night with a flashlight in your pocket, plus a spray can to keep him back." },
	},
	-- bought on the spot after you die: back into this night, somewhere away from him
	-- (Price: the default the product is set to on Roblox, shown until the live price loads; the card
	-- shows each player's own price. 25 R$ sold 0 of 35 deaths; DOORS sells its death-screen revive for
	-- 40 R$ with a far bigger brand. 10 R$ = the cheapest pass, an impulse buy for a leftover balance)
	Revive = { Id = 3716706476, Price = 10, Window = 15, Grace = 10 },
	-- co-op only, bought again every night: you become him for the rest of the night (MonsterService)
	BecomeHim = { Id = 3718593338, Price = 25 }, -- (v108: 50 → 25: opened 49 times, bought 0 at 50; v155: 25 → 35 for a day; v157: back to 25, the owner's call)
	-- one rocket for this night only (the hunt): for anyone without the pass, bought on the spot
	RocketNight = { Id = 3718739690, Price = 10 }, -- (v110: 25 -> 15, 0 of 10 bought at 25; v118: 15 -> 10, 0 of 13 at 15)
	-- one time only, for everyone who hasn't had it: coins, a rocket for the next night and a revive
	-- (worth 25 + 25 + 10 R$+ bought apart). Offered at the top of the SHOP and on the result card.
	-- Id 0 = the product isn't made on Roblox yet: hidden everywhere.
	-- (v130: 19 -> 9 R$, 2 sold of 906 windows; WasPrice shows struck through in the shop)
	-- (v145: 14 bought of 1,840 windows with coins + a rocket + a revive. Now it also holds what people do buy, once:
	-- a free Become Him night and a free Jumpscare Everyone)
	Starter = { Id = 3721088307, Price = 9, WasPrice = 19, Coins = 500, Rockets = 1, Revives = 1, Monster = 1, Pranks = 1, Rolls = 1 }, -- (v166: + a Weapon Roll)
	-- (v115, the owner: "add something like this for 10 Robux") jumpscares everyone else in the
	-- server, house or lobby, the moment it's bought (ShopService, client Prank)
	JumpscareAll = { Id = 3722081951, Price = 10 },
	-- (v161, the owner: "roll for a random weapon (10 Robux)... several tiers") a weapon for tonight, rolled by the server at
	-- Config.Weapons' odds, shown before you buy; a spin lands on what you got (WeaponService, client WeaponRoll)
	WeaponRoll = { Id = 3731210089, Price = 10 },
	-- the passes VIP includes (it sets their attributes too)
	-- (v184: Night Vision, Silent Steps and Head Start too: 118 R$ of passes for 99. It used to hold 55 R$ of them)
	VIPIncludes = { "NightVision", "Silent", "HeadStart", "Marathon", "Battery", "Colours", "ChooseRole" },
	-- (v184) the shop's shelves, in order (Passes' Group; VIP has its own banner on top)
	Groups = { { Id = "Him", Name = "SURVIVE HIM" }, { Id = "Coins", Name = "COINS & LOOK" }, { Id = "Friends", Name = "WITH FRIENDS" } },
	Donations = {
		{ Id = 3716700047, Amount = 5 },
		{ Id = 3715928524, Amount = 10 },
		{ Id = 3716700049, Amount = 25 },
		{ Id = 3715928529, Amount = 50 },
		{ Id = 3716700052, Amount = 75 },
		{ Id = 3715928536, Amount = 100 },
		{ Id = 3716700054, Amount = 150 },
		{ Id = 3716700057, Amount = 250 },
		{ Id = 3715928539, Amount = 500 },
		{ Id = 3715928542, Amount = 1000 },
	},
}

--[[
	The secret ending (FinaleService): everyone (2+ players) tied up at once, and he takes you all
	down to the "family" he's made under the house. Times in seconds, distances in studs.
]]
Config.Finale = {
	Enabled = true,
	MinPlayers = 2,
	-- the dinner: struggle while his back is turned, freeze while he watches
	DinnerTime = 330, -- free everyone before bedtime
	-- (v97: 13 of 35 secret endings were Forever Family, many inside 60-80 s, about 9 strikes each:
	-- mashing STRUGGLE runs into his turn. Normal now forgives a reaction and warns once)
	StrikePenalty = 20, -- every time he catches someone moving: this much less time (Hard: HardStrikePenalty)
	HardStrikePenalty = 30,
	StrikeGrace = 0.8, -- after he turns round, this long to stop (Hard: 0.3)
	FreeWarnings = 1, -- Normal: the first strikes of the night only warn (no time lost)
	StrugglePerPress = 1.2, -- % of the zip tie per press (Hard: x0.78): a couple of back-turned spells each
	FakeOut = 0.25, -- sometimes the creak comes, and he doesn't turn round
	BackTurned = { 6, 9 }, -- he faces the stove this long
	Warning = 1.1, -- the creak before he turns round
	Watching = { 3.5, 5.5 }, -- then he watches the table this long
	CutHold = 2.5, -- a free player cutting someone loose
	MoveTolerance = 3.5, -- a free player this far from their chair while he watches: caught
	-- the tunnels
	DessertTime = 75, -- he climbs up to the house "for dessert" this long before he comes back down (Hard: 3/4)
	BurrowTime = 660, -- find the way out before bedtime
	BedtimeHunt = 70, -- the last stretch: he hunts at a run
	PatrolSpeed = 6.5,
	InvestigateSpeed = 8,
	ChaseSpeed = 11, -- (v102: faster than your walk, like upstairs)
	Sight = 22,
	SightFlashlight = 34,
	FOV = 110,
	CatchRange = 4.2,
	HearScale = 0.8, -- a noise's radius, times this, down here
	RescueHold = 3, -- cutting a recaptured friend loose at the table
	-- the way out
	HatchPushes = 4, -- each one a loud scrape
	HatchHold = 1.6,
	ClimbHold = 1.2,
	Bars = 2, -- planks to bar the cellar door with
	BarHolds = 18, -- each bar holds him this long
}

-- "Become him" (MonsterService): a player drives Curtis for the rest of the night. A little under a
-- survivor's walk (10), like him; LUNGE is the burst that makes it a game
Config.Monster = {
	MinPlayers = 2, -- survivors in the night (it's co-op only)
	WalkSpeed = 11.5,
	LungeSpeed = 17,
	LungeTime = 1.4,
	LungeCooldown = 9,
	GrabRange = 4.5,
	GrabCooldown = 6, -- after a catch (so a group isn't wiped in a second)
	SearchRange = 7,
	SearchCooldown = 2,
	ListenTime = 7, -- the heartbeat minigame for whoever's inside
	TaserStun = 6,
}

-- the Night Vision pass (v108): goggles in the hotbar, a green view of the dark for this many seconds
-- a night (on and off as you like; client NightVision)
Config.NightVision = { Seconds = 60 }

-- the taser (the old pepper spray pass): aim and shoot. A hit stuns him, then he limps after you slowly
Config.Taser = {
	Charges = 3,
	Range = 50,
	AimCone = 30, -- degrees either side of where you aim (v94: 9 felt like it didn't work at all)
	AutoRange = 26, -- (v102, the owner: "too hard to aim, just make it autohit when you are close") this
	-- close and in plain sight, every shot hits wherever you point
	Stun = 5,
	Slow = 14, -- seconds he moves at SlowFactor afterwards
	SlowFactor = 0.55,
	Cooldown = 1.2,
}

Config.PepperSpray = {
	Uses = 2,
	Range = 15,
	ConeDegrees = 45,
}

-- the rocket launcher (pass: 2 rockets a night; "Rocket (tonight)": 1). The rocket flies where you
-- aim; anywhere within Blast of him when it goes off knocks him flat, then he limps away slowly.
-- It's loud: a miss brings him to the bang (the explosion never hurts anyone else)
Config.Rocket = {
	Charges = 2,
	Range = 160,
	Speed = 120, -- studs per second
	AimCone = 15, -- degrees: aim assist toward him
	Blast = 12, -- studs
	Stun = 7,
	Slow = 20,
	Cooldown = 2.5,
	Noise = 90,
	MonsterStun = 8, -- a player who's become him
}

-- the role items (Story.Roles): Morgan's energy drinks and Casey's firecrackers
Config.EnergyDrink = {
	Time = 10, -- seconds: sprint without tiring, a little faster
	Sprint = 19,
}
Config.Firecracker = {
	Range = 34, -- how far you can throw one
	Fuse = 1.4,
	Noise = 75, -- the bang: he goes to see (and leaves whoever he was listening for)
}

-- (v161) the Weapon Roll (Config.Shop.WeaponRoll, WeaponService, client WeaponRoll). Odds in percent per weapon (they add up to
-- 100, shown in the game before you buy, as Roblox requires for paid random items); Pity: an Epic or better is certain by the
-- EpicBy-th roll without one, a Legendary by the LegendaryBy-th. Everything lasts the night; a Legendary comes back for
-- LegendaryNights nights in all. Each weapon is tuned so he stays dangerous: a hit buys a few seconds (Stun), sometimes a
-- push back (Knock, studs) or a limp after (Slow, s); Cooldown is per weapon; Ammo nil = as often as the cooldown allows.
-- Retreat: after the stun he backs off (the big hits) instead of coming straight on.
Config.Weapons = {
	Tiers = {
		{ Id = "Normal", Name = "NORMAL", Color = Color3.fromRGB(190, 190, 196) },
		{ Id = "Rare", Name = "RARE", Color = Color3.fromRGB(80, 150, 255) },
		{ Id = "Epic", Name = "EPIC", Color = Color3.fromRGB(176, 90, 255) },
		{ Id = "Legendary", Name = "LEGENDARY", Color = Color3.fromRGB(255, 196, 40) },
	},
	-- (v166) Model: the textured Creator Store mesh in your hand and on the roll's cards (shared/WeaponFit; checked for scripts
	-- and private meshes, previewed with tools/harness/fit_weapon.luau + tools/assets/preview.mjs). The old block model stays as the fallback.
	Order = { "Bat", "Axe", "Dagger", "Katana", "Gun", "Scythe", "SlapGlove", "PlasmaCannon" },
	List = {
		Bat = { Tier = "Normal", Name = "Bat", Emoji = "🏏", Odds = 30, Kind = "Melee", Range = 8, Cone = 60, Stun = 1.6, Knock = 5, Cooldown = 18,
			Tip = "Swing when he's close: knocks him back a step.",
			Model = { Id = 10365570926, Axis = "Z", Tip = -1, Len = 4, Grip = { 0, 0, 0.8 } }, -- "Baseball bat with nails in it"
		},
		Axe = { Tier = "Normal", Name = "Axe", Emoji = "🪓", Odds = 30, Kind = "Melee", Range = 8, Cone = 55, Stun = 2.2, Knock = 4, Cooldown = 22,
			Tip = "Swing when he's close: he staggers.",
			Model = { Id = 13074348727, Axis = "Y", Tip = 1, Len = 3.4, Grip = { 0, -0.8, 0.5 }, Spin = 180, Pre = { -40, 0, 0 } }, -- "Fire Axe"
		},
		Dagger = { Tier = "Rare", Name = "Dagger", Emoji = "🗡️", Odds = 14, Kind = "Melee", Range = 7, Cone = 50, Stun = 1.4, Slow = 6, Cooldown = 10,
			Tip = "Quick stab up close: he limps for a few seconds.",
			Model = { Id = 9644828051, Axis = "Y", Tip = 1, Len = 2.6, Grip = { 0, -0.7, 0 } }, -- "Daedric Dagger"
		},
		Katana = { Tier = "Rare", Name = "Katana", Emoji = "⚔️", Odds = 14, Kind = "Melee", Range = 10, Cone = 70, Stun = 3, Knock = 6, Cooldown = 20,
			Tip = "A long slash: he reels back.",
			Model = { Id = 8286185899, Axis = "Z", Tip = 1, Len = 5.2, Grip = { 0, 0, -0.7 } }, -- "glowing katana"
		},
		Gun = { Tier = "Epic", Name = "Gun", Emoji = "🔫", Odds = 5, Kind = "Shot", Range = 80, Cone = 12, AutoRange = 18, Stun = 2.5, Slow = 8,
			Ammo = 6, Cooldown = 4, Noise = 60, Tip = "Aim at him and click: 6 shots. LOUD.",
			Model = { Id = 8886621180, Axis = "Z", Tip = 1, Len = 2, Grip = { 0, -0.5, -0.5 }, Gun = true }, -- "Purple Laser Blast"
		},
		Scythe = { Tier = "Epic", Name = "Scythe", Emoji = "☠️", Odds = 5, Kind = "Melee", Range = 12, Cone = 100, Stun = 4, Knock = 10, Cooldown = 25,
			Retreat = true, Tip = "A wide sweep: throws him back across the room.",
			Model = { Id = 8186983320, Axis = "Y", Tip = 1, Len = 6.5, Grip = { 0, -0.55, -0.55 } }, -- "Scythe" (red and black)
		},
		SlapGlove = { Tier = "Legendary", Name = "Slap Glove", Emoji = "🖐️", Odds = 1, Kind = "Slap", Range = 9, Cone = 70, Stun = 5, Knock = 28,
			Cooldown = 30, PlayerCooldown = 3, HitBox = Vector3.new(6, 6, 6), HitAhead = 3.5, Retreat = true,
			Tip = "SLAP him across the house. Anyone it touches goes flying.",
			Model = { Id = 15255642371, Axis = "Y", Tip = 1, Len = 2.4, Grip = { 0, -0.85, 0 } }, -- "Slap Battles - Glove"
		},
		PlasmaCannon = { Tier = "Legendary", Name = "Plasma Cannon", Emoji = "☄️", Odds = 1, Kind = "Beam", Range = 140, Cone = 10, AutoRange = 20,
			Charge = 0.8, Stun = 8, Slow = 15, Knock = 12, Ammo = 3, Cooldown = 35, Noise = 80, Retreat = true,
			Tip = "Aim, hold still a moment: a beam that drops him. 3 shots.",
			Model = { Id = 344218444, Axis = "Z", Tip = -1, Len = 3.4, Grip = { 0, -0.4, 0.3 }, Gun = true, Pre = { -32, 0, 0 } }, -- "RainbowBlaster"
		},
	},
	Pity = { EpicBy = 10, LegendaryBy = 60 },
	LegendaryNights = 3,
	DuplicateCoins = 50, -- (a melee weapon you already have tonight: coins instead)
	SpinTime = 5.6, -- the client's spin, seconds
	StunImmune = 6, -- after a weapon stun wears off, weapons only stagger him this long (nobody stun-locks him)
}

if Config.Debug then
	Config.TimeScale = 0.25
end

return Config
