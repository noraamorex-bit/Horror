--[[
	Sounds — the audio library.

	Id       : a Creator Store asset ("rbxassetid://123"). The ones set here are Roblox-licensed
	           ProSoundEffects sounds that any experience may use. "" = not chosen yet.
	Fallback : a built-in engine sound used when Id is empty (may be nil).
	Caption  : shown to players who hear it. Captions always show, so the game is fully
	           playable (and accessible) before any audio is imported.

	Gain     : a correction for how loud the file itself is (v104, tools/audio_audit.py measured every
	           one: they all play, but many were mastered very quiet: his footsteps peaked at -18 dB,
	           the dirt ones at -43, the house creaks at -21). Every volume this sound is played at,
	           the library's or a caller's, is multiplied by it (Sounds.volume), up to Roblox's 10.

	Suggested searches for the Creator Store are in the Note fields.
]]

local Sounds = {}

local ENGINE_STEP = "rbxasset://sounds/action_footsteps_plastic.mp3"
local ENGINE_THUD = "rbxasset://sounds/action_jump_land.mp3"
local ENGINE_WIND = "rbxasset://sounds/action_falling.mp3"
local ENGINE_BEEP = "rbxasset://sounds/electronicpingshort.wav"
local ENGINE_SPLASH = "rbxasset://sounds/impact_water.mp3"

Sounds.Library = {
	-- Ambience (client, looped)
	Rain = { Id = "rbxassetid://9112853287", Volume = 0.8, Looped = true, Gain = 1.4 },
	RainWindow = { Id = "rbxassetid://9112856881", Volume = 0.6, Looped = true, Gain = 1.6 },
	-- APM "Eerie Music Box": the lobby, standing on Alder Lane in the rain
	LobbyMusic = { Id = "rbxassetid://139053896078359", Volume = 0.06, Looped = true },
	-- APM "Music Box Lullaby (30s)": Lily's music box, playing by itself
	MusicBox = { Id = "rbxassetid://9047796475", Volume = 0.9, Range = 70, Caption = "[A music box is playing upstairs]" },
	-- Roblox "BathRunning": the upstairs shower turning on
	ShowerRun = { Id = "rbxassetid://365551014", Volume = 0.9, Looped = true, Range = 70, Caption = "[The shower is running upstairs]" },
	-- APM (licensed for Roblox): "Solo Piano - Gentle Rain - Remastered", the cozy first act indoors
	CozyPiano = { Id = "rbxassetid://9046644321", Volume = 0.22, Looped = true },
	Wind = { Id = "rbxassetid://9120697823", Fallback = ENGINE_WIND, Volume = 0.12, Looped = true, Gain = 1.6 },
	Thunder = { Id = "rbxassetid://9120016037", Fallback = ENGINE_THUD, Volume = 1, Caption = "[Thunder]" },
	Thunder2 = { Id = "rbxassetid://9120016241", Fallback = ENGINE_THUD, Volume = 1, Caption = "[Thunder]" },
	Thunder3 = { Id = "rbxassetid://9120016256", Fallback = ENGINE_THUD, Volume = 1, Caption = "[Thunder]" },
	-- (v183) New Year's Eve, client NewYear: a distant one, public in the Creator Store
	FireworkBoom = { Id = "rbxassetid://138080762", Fallback = ENGINE_THUD, Volume = 0.6 },
	ThunderRumble = { Id = "rbxassetid://9120018695", Fallback = ENGINE_THUD, Volume = 0.6, Gain = 3.5 },
	-- Creator Store (public): "Clock Tick (1 Second Long, Loopable)"
	ClockTick = { Id = "rbxassetid://344101086", Volume = 0.25, Looped = true, Range = 30 },
	ClockChime = { Id = "rbxassetid://9113816347", Fallback = ENGINE_BEEP, Volume = 0.5, Range = 120, Caption = "[The grandfather clock chimes]" },
	FridgeHum = { Id = "rbxassetid://9112889082", Volume = 0.06, Looped = true, Range = 20, Gain = 2 },
	FireCrackle = { Id = "rbxassetid://9112780193", Volume = 0.55, Looped = true, Range = 30, Gain = 1.5 },

	-- House
	Footstep = { Id = "rbxassetid://9120880067", Fallback = ENGINE_STEP, Volume = 0.9, Range = 70, Caption = "[Footsteps]", Gain = 3.5 },
	-- ProSoundEffects "Dragon Footsteps": a heavy two-legged thing walking on soft ground (his steps
	-- in the dirt tunnels under the house; three takes, picked at random)
	FootstepDirt1 = { Id = "rbxassetid://9114165561", Fallback = ENGINE_STEP, Volume = 1, Range = 70, Gain = 12 },
	FootstepDirt2 = { Id = "rbxassetid://9114166137", Fallback = ENGINE_STEP, Volume = 1, Range = 70, Gain = 12 },
	FootstepDirt3 = { Id = "rbxassetid://9114166413", Fallback = ENGINE_STEP, Volume = 1, Range = 70, Gain = 12 },
	FootstepsAbove = { Id = "rbxassetid://9114493393", Fallback = ENGINE_STEP, Volume = 1, Range = 90, Caption = "[Footsteps... above you]", Gain = 8 },
	DoorOpen = { Id = "rbxassetid://9120839010", Volume = 0.6, Range = 45, Caption = "[A door creaks]", Gain = 1.8 },
	DoorClose = { Id = "rbxassetid://9120839581", Fallback = ENGINE_THUD, Volume = 0.6, Range = 45, Caption = "[A door closes]", Gain = 1.8 },
	DoorSlam = { Id = "rbxassetid://9114153270", Fallback = ENGINE_THUD, Volume = 1, Range = 110, Caption = "[A door SLAMS]" },
	DoorRattle = { Id = "rbxassetid://9114138011", Fallback = ENGINE_THUD, Volume = 0.7, Range = 50, Caption = "[A door handle rattles]", Gain = 1.6 },
	Deadbolt = { Id = "rbxassetid://9114144264", Fallback = ENGINE_THUD, Volume = 0.6, Range = 30, Caption = "[Click of a deadbolt]", Gain = 1.5 },
	DoorForce = { Id = "rbxassetid://9114129501", Fallback = ENGINE_THUD, Volume = 1, Range = 80, Caption = "[Someone is forcing a door]" },
	Knock = { Id = "rbxassetid://9120918417", Fallback = ENGINE_THUD, Volume = 1, Range = 60, Caption = "[Knocking]" },
	LightSwitch = { Id = "rbxassetid://9116284750", Fallback = ENGINE_THUD, Volume = 0.5, Range = 16, Gain = 4 },
	Breaker = { Id = "rbxassetid://9119633359", Fallback = ENGINE_THUD, Pitch = 0.8, Volume = 1, Range = 70, Caption = "[A heavy clunk from the garage]" },
	PowerDown = { Id = "rbxassetid://9117871125", Volume = 0.8, Range = 200, Caption = "[Everything goes silent]" },
	PowerUp = { Id = "rbxassetid://9117882503", Volume = 0.6, Range = 200, Caption = "[The fridge hums back to life]" },
	MicrowaveHum = { Id = "rbxassetid://9114258913", Volume = 0.4, Looped = true, Range = 30, Caption = "[Microwave humming]" },
	MicrowaveBeep = { Id = "rbxassetid://9118777437", Fallback = ENGINE_BEEP, Volume = 0.6, Range = 50, Caption = "[Beep beep beep]", Gain = 6 },
	-- ProSoundEffects "Popping Corn 4"
	Popcorn = { Id = "rbxassetid://9117845085", Volume = 0.6, Range = 35, Caption = "[Popcorn popping]" },
	Faucet = { Id = "rbxassetid://9119153987", Fallback = ENGINE_SPLASH, Volume = 0.3, Range = 20, Caption = "[Running water]" },
	Toilet = { Id = "rbxassetid://9120106655", Fallback = ENGINE_SPLASH, Volume = 0.6, Range = 40, Caption = "[A toilet flushes]" },
	PhoneRing = { Id = "rbxassetid://9117305259", Fallback = ENGINE_BEEP, Volume = 1, Looped = true, Range = 120, Caption = "[The landline is ringing]" },
	DialTone = { Id = "rbxassetid://9125716553", Fallback = ENGINE_BEEP, Volume = 0.5, Range = 10, Gain = 1.6 },
	TVStatic = { Id = "rbxassetid://9113115842", Volume = 0.3, Looped = true, Range = 40, Caption = "[TV static]" },
	TVShow = { Id = "rbxassetid://9114012077", Volume = 0.3, Looped = true, Range = 40, Caption = "[TV murmuring]" },
	TVAlert = { Id = "rbxassetid://9113089565", Fallback = ENGINE_BEEP, Volume = 0.7, Looped = true, Range = 60, Caption = "[EMERGENCY ALERT TONE]" },
	GarageMotor = { Id = "rbxassetid://9125699768", Volume = 0.8, Range = 120, Caption = "[Garage door motor grinding]" },
	GarageManual = { Id = "rbxassetid://9113560502", Fallback = ENGINE_THUD, Volume = 1, Range = 100, Caption = "[Metal screeching - the garage door]" },
	GlassBreak = { Id = "rbxassetid://9114590297", Fallback = ENGINE_THUD, Volume = 1, Range = 160, Caption = "[GLASS SHATTERS]" },
	CarEngine = { Id = "rbxassetid://9112952489", Volume = 0.8, Range = 150, Caption = "[A car engine starts]" },
	Siren = { Id = "rbxassetid://9117810961", Fallback = ENGINE_WIND, Volume = 1, Looped = true, Range = 400, Caption = "[Sirens]" },
	DogBark = { Id = "rbxassetid://8678449977", Volume = 0.8, Range = 180, Caption = "[A dog barking next door]", Gain = 4 },
	Floorboard = { Id = "rbxassetid://9114496277", Fallback = ENGINE_STEP, Volume = 0.8, Range = 60, Caption = "[A floorboard creaks]", Gain = 2.5 },
	HatchCreak = { Id = "rbxassetid://9126263691", Fallback = ENGINE_THUD, Volume = 0.7, Range = 60, Caption = "[Something creaks in the ceiling]", Gain = 2.2 },
	Doorbell = { Id = "rbxassetid://91808856778507", Fallback = ENGINE_BEEP, Volume = 1, Range = 120, Caption = "[The doorbell rings]" },
	Sting = { Id = "rbxassetid://9120769331", Volume = 0.8, Range = 40 },
	-- APM "Eyes Scream Horror Hit": the moment he grabs you
	Jumpscare = { Id = "rbxassetid://9041752524", Volume = 1 },
	-- APM "FEAR HIT 12": the rare, sudden, loud sting (played only to whoever it scares)
	Stinger = { Id = "rbxassetid://9043338954", Volume = 1 },
	-- APM "BIG IMPACT HIT 11": a thunderclap right on top of the house
	BigHit = { Id = "rbxassetid://9043338036", Fallback = ENGINE_THUD, Volume = 1, Range = 300, Caption = "[CRACK - thunder right overhead]" },
	-- jump scares: loud, sudden, close
	PlateCrash = { Id = "rbxassetid://9114592102", Fallback = ENGINE_THUD, Volume = 1, Range = 140, Caption = "[CRASH - something shatters in the kitchen]" },
	CeilingThud = { Id = "rbxassetid://9113437538", Fallback = ENGINE_THUD, Volume = 1, Range = 90, Caption = "[A heavy THUD in the ceiling]" },
	WindowBang = { Id = "rbxassetid://9120752961", Fallback = ENGINE_THUD, Volume = 1, Range = 90, Caption = "[BANG BANG - someone slams on the window]", Gain = 2.6 },
	DoorYank = { Id = "rbxassetid://9114129501", Fallback = ENGINE_THUD, Volume = 1, Range = 110, Caption = "[Someone is yanking at the door handle]" },
	ChairDrop = { Id = "rbxassetid://9113768971", Fallback = ENGINE_THUD, Volume = 1, Range = 100, Caption = "[Something heavy falls over]" },
	WindowClose = { Id = "rbxassetid://9119205658", Fallback = ENGINE_THUD, Volume = 0.6, Range = 30 },

	-- People
	-- APM "HEARTBEAT 01 96BPM": looped, sped up and louder as your nerve goes
	Heartbeat = { Id = "rbxassetid://9043365727", Volume = 0.6, Looped = true },
	-- him, hunting by sound (ProSoundEffects creature vocals, pitched down)
	Growl = { Id = "rbxassetid://9125476001", Volume = 0.9, Pitch = 0.62, Range = 60, Caption = "[A low growl]", Gain = 2.6 },
	-- v99: when he charges, a shrill inhuman screech (ProSoundEffects "Creature Vocal Spider
	-- Screech Low To Midrange (attack)"), not a lion's roar
	Roar = { Id = "rbxassetid://9125478014", Volume = 1, Pitch = 0.85, Range = 140, Caption = "[A SCREECH, and running]" },
	-- the same screech up close, for the jumpscare (client)
	Screech = { Id = "rbxassetid://9125474518", Volume = 1, Pitch = 0.95 },
	-- (v174) his porcelain, ticking and creaking under strain (ProSoundEffects "Glass Stress 2 / 5"; v99-173: knuckles and joints)
	BoneCrack1 = { Id = "rbxassetid://9114617437", Volume = 0.8, Pitch = 0.9, Range = 34, Caption = "[Porcelain, cracking]", Gain = 0.7 },
	BoneCrack2 = { Id = "rbxassetid://9114617650", Volume = 0.7, Pitch = 0.9, Range = 34, Length = 2, Caption = "[Porcelain creaking]", Gain = 0.8 },
	-- the lantern jolting on its handle ("Metal Handling 1")
	LanternRattle = { Id = "rbxassetid://9116641879", Volume = 0.7, Range = 55, Length = 1.4, Caption = "[A lantern rattling, fast]", Gain = 7 },
	-- his long hands slapping down on the boards when he runs on all fours ("Creature Footsteps Clacky Claw")
	ClawStep = { Id = "rbxassetid://9125467664", Volume = 0.8, Pitch = 0.7, Range = 60 },
	-- (v176) the winter event: the sleigh bells he's wearing, one shake a stride (ProSoundEffects "Horse Bells Sleigh Shaking Movement 2 / 1";
	-- Region: only that part of the file)
	Jingle1 = { Id = "rbxassetid://9114826043", Volume = 0.6, Range = 60, Region = { 0.86, 1.95 }, Caption = "[Sleigh bells]", Gain = 4 },
	Jingle2 = { Id = "rbxassetid://9114826043", Volume = 0.6, Range = 60, Region = { 2.86, 3.7 }, Caption = "[Sleigh bells]", Gain = 4 },
	Jingle3 = { Id = "rbxassetid://9114826038", Volume = 0.6, Range = 60, Region = { 0.36, 1.2 }, Caption = "[Sleigh bells]", Gain = 4 },
	-- the present nobody bought: APM's "Silent Night" on a music box, and a big cardboard lid
	SilentNight = { Id = "rbxassetid://1838103193", Volume = 0.5, Range = 60, Caption = "[A music box: Silent Night]" },
	GiftLid = { Id = "rbxassetid://9113722147", Volume = 0.8, Range = 40, Region = { 3.05, 4.4 }, Caption = "[A lid, lifting]", Gain = 4 },
	-- a deep, wordless whisper (ProSoundEffects "Whisper Bursts Eerie Unintelligible Phrases")
	CreatureWhisper = { Id = "rbxassetid://9126213744", Volume = 0.8, Range = 40, Caption = "[Whispering]", Gain = 1.6 },
	-- fingernails on the glass ("Tap On Glass Window 1")
	GlassTap = { Id = "rbxassetid://9119918673", Volume = 0.8, Range = 30, Caption = "[Tapping on the glass]", Gain = 1.8 },
	-- the house settling in the storm, now and then ("House Creaks 13", "House Creaks 12"; client ambience)
	HouseCreak1 = { Id = "rbxassetid://9114839397", Volume = 0.35, Gain = 6 },
	HouseCreak2 = { Id = "rbxassetid://9114838434", Volume = 0.3, Gain = 1.6 },
	-- the heartbeat minigame: a beat you hit, and the one he hears
	HeartHit = { Id = "rbxassetid://9120316945", Volume = 0.8, Pitch = 0.7 },
	Cough = { Id = "rbxassetid://9113948412", Fallback = ENGINE_THUD, Volume = 1, Range = 60, Caption = "[A man coughing and choking]" },
	-- ProSoundEffects "Electric Zaps 6": the taser
	TaserZap = { Id = "rbxassetid://9114277402", Volume = 0.9, Range = 70 },
	-- the rocket launcher: Roblox's own "Rocket shot.wav", and a big gas explosion (Pro Sound Effects)
	RocketLaunch = { Id = "rbxassetid://12222084", Fallback = ENGINE_THUD, Volume = 1, Range = 120 },
	RocketBoom = { Id = "rbxassetid://9114361763", Fallback = ENGINE_THUD, Volume = 1, Range = 400, Caption = "[A huge explosion]" },
	-- Casey's firecrackers (Pro Sound Effects "Fireworks Sparse 2", the first seconds) and Morgan's drink
	Firecracker = { Id = "rbxassetid://9112780898", Fallback = ENGINE_THUD, Volume = 1, Range = 160, Length = 4 },
	Gulp = { Id = "rbxassetid://9114171957", Volume = 0.7, Range = 18, Gain = 2.5 },
	Spray = { Id = "rbxassetid://9113044265", Fallback = ENGINE_SPLASH, Volume = 0.8, Range = 30, Caption = "[Pssshhht]" },
	ZipTie = { Id = "rbxassetid://9118047781", Fallback = ENGINE_THUD, Volume = 0.6, Range = 25, Caption = "[Zip ties ratchet]" },
	Struggle = { Id = "rbxassetid://9113535436", Fallback = ENGINE_THUD, Volume = 0.7, Range = 35, Caption = "[Muffled struggling]" },
	-- v99: wet, rasping, not-quite-human breathing (ProSoundEffects "Creature Mix Weird Deep
	-- Monster Breathing 3"; the loop: "Creature Dying Pterodactyl Breathing 2", slowed)
	ManWhisper = { Id = "rbxassetid://9113984056", Volume = 0.7, Pitch = 0.85, Range = 22, Caption = "[Wet, rasping breathing, very close]", Gain = 3.5 },
	-- (v143, the owner: "much better sounds") more of him, all ProSoundEffects (licensed): two more takes of the deep
	-- monster breathing ("Creature Mix Weird Deep Monster Breathing 1 / 2"), so it isn't the same breath every time;
	-- a pained, wheezing demon screech up close ("Demon Scream By Pained Screeches Wheezing 4", its first seconds); (v174) a long
	-- run of porcelain cracking ("Ice Freeze Large Piece Crackles")
	Breath2 = { Id = "rbxassetid://9113983944", Volume = 0.7, Pitch = 0.85, Range = 22, Caption = "[Wet, rasping breathing, very close]", Gain = 3.5 },
	Breath3 = { Id = "rbxassetid://9113984054", Volume = 0.7, Pitch = 0.8, Range = 22, Caption = "[Wet, rasping breathing, very close]", Gain = 3.5 },
	DemonScreech = { Id = "rbxassetid://9114038247", Volume = 1, Pitch = 0.9, Range = 40, Length = 2.4, Caption = "[A shriek, right behind you]" },
	BoneRun = { Id = "rbxassetid://9125611312", Volume = 0.8, Pitch = 0.9, Range = 34, Length = 3, Caption = "[Porcelain cracking, on and on]", Gain = 0.8 },
	-- his breathing, always with him: you hear it only when he's a few steps away
	IntruderBreath = { Id = "rbxassetid://9113971010", Volume = 0.4, Pitch = 0.8, Range = 26, Looped = true, Gain = 3 },
	-- Creator Store (public): "Phone Vibrating On Table"
	-- (the file buzzes for 3 s: the owner found it "so loud, long and annoying". One short, quiet buzz)
	PhoneVibrate = { Id = "rbxassetid://121031853982816", Fallback = ENGINE_BEEP, Volume = 0.16, Length = 0.55 },

	-- Interface / handling (mostly client-side)
	Pickup = { Id = "rbxassetid://9113849306", Volume = 0.5, Range = 20, Gain = 1.6 },
	Paper = { Id = "rbxassetid://9125723307", Volume = 0.6, Gain = 2 },
	FlashlightClick = { Id = "rbxassetid://9114479661", Volume = 0.6, Range = 15, Gain = 2 },
	Matches = { Id = "rbxassetid://9120930385", Volume = 0.7, Range = 25, Gain = 2.5 },
	LogDrop = { Id = "rbxassetid://9120871246", Volume = 0.7, Range = 30 },
	ObjectiveDone = { Id = "rbxassetid://9126073001", Volume = 0.35, Gain = 1.6 },

	-- Handling: drawers, cupboards, hiding, items (ProSoundEffects)
	DrawerOpen = { Id = "rbxassetid://9125756882", Volume = 0.6, Range = 25, Gain = 9 },
	ClosetOpen = { Id = "rbxassetid://9113817128", Volume = 0.5, Range = 25, Gain = 5 },
	ClosetClose = { Id = "rbxassetid://9113817295", Volume = 0.5, Range = 25, Gain = 12 },
	BedCreak = { Id = "rbxassetid://9113383926", Volume = 0.6, Range = 22, Gain = 5 },
	KeysJingle = { Id = "rbxassetid://9116178785", Volume = 0.7, Range = 20 },
	ScissorsSnip = { Id = "rbxassetid://9118831072", Volume = 0.8, Range = 25, Caption = "[Snip]" },
	TapeRip = { Id = "rbxassetid://9114200028", Volume = 0.7, Range = 25, Gain = 2.5 },
	FlashlightOn = { Id = "rbxassetid://9114480271", Volume = 0.6, Range = 15, Gain = 3 },
	FlashlightOff = { Id = "rbxassetid://9114479857", Volume = 0.6, Range = 15, Gain = 2.5 },
	SwitchClick = { Id = "rbxassetid://9119717523", Volume = 0.6, Range = 15 },
	BreakerClick = { Id = "rbxassetid://9119716652", Volume = 0.9, Range = 40, Gain = 2 },
	StairCreak = { Id = "rbxassetid://9114493757", Volume = 0.6, Range = 40, Gain = 1.6 },
	WalkieChirp = { Id = "rbxassetid://9120456889", Volume = 0.7, Range = 20 },
	ToolDrop = { Id = "rbxassetid://9114007026", Volume = 0.8, Range = 50, Caption = "[Metal clatters to the floor]", Gain = 2 },

	-- Being caught, and everyone else hearing it
	BodyFall = { Id = "rbxassetid://9113481839", Volume = 1, Range = 70, Caption = "[A heavy thud]" },
	MuffledScream = { Id = "rbxassetid://9125652443", Volume = 0.55, Pitch = 0.82, Range = 160, Caption = "[A muffled scream somewhere in the house]" },
	Gasp = { Id = "rbxassetid://9125572450", Volume = 0.8 },
	GaspDeep = { Id = "rbxassetid://9114554949", Volume = 0.7, Gain = 3 },
	-- APM "Horror Hits 11" / "Horror Kit Hits 19": layered under the jumpscare scream
	HorrorHit = { Id = "rbxassetid://1840927273", Volume = 0.9 },
	HorrorHitLow = { Id = "rbxassetid://1841093403", Volume = 0.8 },
	-- APM "Modern Horror sting": a danger notification
	DangerSting = { Id = "rbxassetid://1841714843", Volume = 0.45 },

	-- The way out
	CarDoor = { Id = "rbxassetid://9113204879", Volume = 0.9, Range = 60, Caption = "[A car door slams]" },
	CarDriveAway = { Id = "rbxassetid://9112945344", Volume = 1, Range = 260, Caption = "[A car tearing away down the street]" },
	SirenApproach = { Id = "rbxassetid://9112871822", Volume = 1, Range = 900, Caption = "[Sirens, getting closer]", Gain = 2.5 },
	PoliceRadio = { Id = "rbxassetid://9125774594", Volume = 0.8, Range = 60, Caption = "[Police radio chatter]" },

	-- Music for the end of the night (APM)
	VictorySting = { Id = "rbxassetid://1837953552", Volume = 0.6 },
	DeathSting = { Id = "rbxassetid://1839909461", Volume = 0.7 },
	SadPiano = { Id = "rbxassetid://1844613809", Volume = 0.35, Looped = true },
	Riser = { Id = "rbxassetid://1843492737", Volume = 0.5 },
	RisingWhoosh = { Id = "rbxassetid://9125805579", Volume = 0.6 },
	-- APM "Deciding Vote 30 A": under the difficulty vote
	VoteMusic = { Id = "rbxassetid://9045139214", Volume = 0.3, Looped = true },

	-- Interface (Roblox)
	UIClick = { Id = "rbxassetid://15675032796", Volume = 0.5 },
	UISelect = { Id = "rbxassetid://15675059323", Volume = 0.5 },
	UIWhoosh = { Id = "rbxassetid://15674975792", Volume = 0.4 },
	NotifyLow = { Id = "rbxassetid://17208372272", Volume = 0.35 },
	NotifyHigh = { Id = "rbxassetid://17208361335", Volume = 0.35 },
	CountBeep = { Id = "rbxassetid://9113399926", Volume = 0.4 },

	-- v161 the weapon roll (ProSoundEffects / APM, licensed): swings, hits, the gun, the plasma cannon, the slap glove, the spin
	WeaponSwing = { Id = "rbxassetid://9120972321", Volume = 0.8, Range = 50 },
	WeaponSwing2 = { Id = "rbxassetid://9120972444", Volume = 0.8, Range = 50 },
	BatHit = { Id = "rbxassetid://9125380872", Volume = 1, Range = 90, Caption = "[A heavy hit]" },
	BladeHit = { Id = "rbxassetid://9125672726", Volume = 0.9, Range = 80, Caption = "[Metal striking]" },
	GunShot = { Id = "rbxassetid://9117402631", Fallback = ENGINE_THUD, Volume = 1, Range = 260, Caption = "[A gunshot]" },
	PlasmaBlast = { Id = "rbxassetid://1841352043", Fallback = ENGINE_THUD, Volume = 1, Range = 260, Caption = "[A plasma blast]" },
	Slap = { Id = "rbxassetid://9114788747", Volume = 1, Range = 120, Caption = "[A huge slap]" },
	SlapCrack = { Id = "rbxassetid://9120663217", Volume = 0.8, Range = 120 },
	RollDice = { Id = "rbxassetid://9114073627", Volume = 0.6 },
	RollWin = { Id = "rbxassetid://9042409054", Volume = 0.6 },
	RollLegendary = { Id = "rbxassetid://9044820101", Volume = 0.7 },
}

-- The dark house (client Dread, v104: a player wrote '"horror game" but almost no audio for it'):
-- an eerie room tone once the power's gone, a low rumble that swells as he gets close, and noises
-- off somewhere in the house during the hunt (ProSoundEffects, licensed for every experience)
Sounds.Library.DarkBed = { Id = "rbxassetid://9112775175", Volume = 0.5, Looped = true } -- "Eerie Ambience 1"
Sounds.Library.Presence = { Id = "rbxassetid://9112795295", Volume = 1.4, Looped = true } -- "Hollow Rumble 1"
Sounds.Library.WoodSplinter = { Id = "rbxassetid://9126239755", Volume = 1, Gain = 3, Range = 90, Caption = "[Wood splintering somewhere in the house]" }
Sounds.Library.DistantShriek = { Id = "rbxassetid://9125361248", Volume = 1, Gain = 4, Pitch = 0.7, Range = 220, Caption = "[An inhuman shriek, somewhere in the house]" }

-- (v179, the owner: "Make it scarier with more sound effects") the house itself (client HouseVoice), more noises off, and what comes
-- with him. All ProSoundEffects / APM, licensed for every experience; Gains from tools/audio_audit.py
local L = Sounds.Library
-- waterphones, one by turns: as he sees you and bows
L.Waterphone1 = { Id = "rbxassetid://9120574812", Volume = 0.8, Range = 110 }
L.Waterphone2 = { Id = "rbxassetid://9120574965", Volume = 0.8, Range = 110 }
L.Waterphone3 = { Id = "rbxassetid://9120575145", Volume = 0.8, Range = 110 }
L.Waterphone4 = { Id = "rbxassetid://9120575390", Volume = 0.8, Range = 110 }
-- three soft knocks on the door you're hiding behind
L.PoliteKnock = { Id = "rbxassetid://9120918534", Volume = 0.8, Range = 45, Caption = "[A polite knock]" }
-- the rooms, each with a sound of its own in the dark
L.CellarDrips = { Id = "rbxassetid://9126190654", Volume = 0.5, Gain = 1.8, Looped = true, Range = 46 }
L.TapDrip = { Id = "rbxassetid://9126190860", Volume = 0.3, Looped = true, Range = 26 }
L.AtticWind = { Id = "rbxassetid://9114228832", Volume = 0.5, Looped = true, Range = 60 }
L.HallWind = { Id = "rbxassetid://9114057104", Volume = 0.3, Gain = 8, Looped = true, Range = 44 }
-- an old valve radio finding him between the stations
L.RadioTuning = { Id = "rbxassetid://9112851664", Volume = 0.6, Looped = true, Range = 48, Caption = "[An old radio hisses to life]" }
-- noises off
L.PipeGroan1 = { Id = "rbxassetid://9125667610", Volume = 0.8, Range = 80, Length = 7, Caption = "[The pipes groan]" }
L.PipeGroan2 = { Id = "rbxassetid://9125667565", Volume = 0.8, Gain = 2, Range = 80, Length = 7, Caption = "[The pipes groan]" }
L.HullBuckle1 = { Id = "rbxassetid://9119387876", Volume = 0.8, Gain = 8, Range = 90, Length = 6 }
L.HullBuckle2 = { Id = "rbxassetid://9119387133", Volume = 0.8, Gain = 6, Range = 90, Length = 6 }
L.BeamThud1 = { Id = "rbxassetid://9120885468", Volume = 0.9, Range = 90 }
L.BeamThud2 = { Id = "rbxassetid://9120885223", Volume = 0.9, Range = 90 }
L.WallBumps = { Id = "rbxassetid://9113135641", Volume = 0.8, Gain = 1.6, Range = 80, Length = 7, Caption = "[Something moving inside the wall]" }
L.LongDoor1 = { Id = "rbxassetid://9120838480", Volume = 0.8, Range = 80, Length = 7, Caption = "[A door, opening very slowly]" }
L.LongDoor2 = { Id = "rbxassetid://9114145202", Volume = 0.8, Gain = 5, Range = 80, Length = 6, Caption = "[A door, opening very slowly]" }
L.ChairScrape = { Id = "rbxassetid://9113776775", Volume = 0.8, Range = 80, Caption = "[A chair dragged across the floor]" }
L.ChainRattle = { Id = "rbxassetid://9113763820", Volume = 0.8, Range = 80, Length = 4 }
L.WhisperWind1 = { Id = "rbxassetid://9125440130", Volume = 0.6, Gain = 7, Range = 70, Length = 8, Caption = "[Whispering, from nowhere]" }
L.WhisperWind2 = { Id = "rbxassetid://9125440141", Volume = 0.6, Gain = 8, Range = 70, Length = 8, Caption = "[Whispering, from nowhere]" }
L.OverheadCreak = { Id = "rbxassetid://9120829698", Volume = 0.8, Range = 50, Length = 2.5 }
-- the piano (Director.Piano): Satie's first Gymnopédie, slow and flat, and a hand coming down on the keys
L.PianoGhost = { Id = "rbxassetid://9045766377", Volume = 0.6, Pitch = 0.84, Range = 95, Caption = "[Someone is playing the piano]" }
L.PianoSlam = { Id = "rbxassetid://9120219400", Volume = 1, Gain = 3.5, Pitch = 0.42, Range = 120, Length = 2.6, Caption = "[The piano stops]" }

function Sounds.get(name: string)
	return Sounds.Library[name]
end

-- the volume a sound is actually played at: the one asked for (or the library's), corrected for
-- how loud the file is
function Sounds.volume(name: string, asked: number?): number
	local def = Sounds.Library[name]
	local v = asked or (def and def.Volume) or 0.6
	return math.min(10, v * ((def and def.Gain) or 1))
end

function Sounds.resolve(name: string): string?
	local def = Sounds.Library[name]
	if not def then
		return nil
	end
	if def.Id ~= nil and def.Id ~= "" then
		return def.Id
	end
	return def.Fallback
end

return Sounds
