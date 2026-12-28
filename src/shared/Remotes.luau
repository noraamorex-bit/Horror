--[[
	Remotes — the single registry of RemoteEvents.
	The server creates them; clients wait for them. Use Remotes.<Name>.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NAMES = {
	-- server -> client
	"Caption", -- (text, position?, style?)
	"Objectives", -- (list)
	"Chapter", -- (title, subtitle)
	"Document", -- (docId)
	"Notify", -- (text, kind?)
	"Lightning", -- (intensity, thunderDelay)
	"PlaySound", -- (soundName, position?, opts?) local-only sound for one player
	"Fade", -- (toBlack: boolean, duration)
	"Shake", -- (magnitude, duration)
	"Ending", -- (payload)
	"Texts", -- (list of phone messages)
	"Lobby", -- (state)
	"Figure", -- (cframe, duration) a figure only this player sees
	"Apparition", -- (cframe, roomName, powered) the room scare: the lights stutter, him for a second, a snap and a hit (v132)
	"Piano", -- ("Play" | "Turn" | "Gone", cframe?) v179: someone at the piano (client Effects.piano)
	"GiftBox", -- (cframe) v176: the present nobody bought has been opened: he stands up out of it (client Effects.unbox)
	"Knockdown", -- (direction: Vector3) shoved off your feet (your client owns your physics)
	"Queue", -- (state | nil) lobby: your queue circle
	"Thought", -- (text, hintKey?) your character thinking out loud
	"Dialogue", -- (line | nil) a conversation line, maybe with choices; nil closes the box
	"Intro", -- () the night's opening shot: the house from the street, and him in the window
	"Result", -- (payload) you're out of the night early (escaped / died) while others still play
	"Revived", -- () you're back in the night (the revive product)
	"Cutscene", -- ({Name, Shots, Subtitle}) a short cinematic in the middle of the night
	"Heartbeat", -- ({Id, Start, Beats, Travel, Window, Misses} | {Id, Result}) the heartbeat minigame
	"Vote", -- (state | nil) the difficulty vote before the night: {Ends, Votes, Mine}
	"Puzzle", -- ({Id, Kind, Data} | {Id, Result}) a puzzle at the electrics (PuzzleService)
	"EconomyResult", -- ({Kind = "Crate"|"Buy"|"Daily"|"Quest"|"Code"|"Error", ...}) coins: what just happened
	"Finale", -- ({Phase, ...}) the secret ending's state for the HUD (FinaleService)
	"Zap", -- (from, to, hit) a taser shot, for everyone to see
	"Rocket", -- (from, to, seconds, hit, shooterName) a rocket in flight, then the blast
	"Throw", -- (from, to, fuse) a firecracker flying through the air
	"SprayFx", -- (from, dir) a cloud of pepper spray
	"Monster", -- (state | nil) "Become him": you're him now ({Active, Captures, GrabReady, ...})
	"HisVoice", -- (text) he says something (client Voices: only heard near him)

	-- client -> server
	"Movement", -- ({Sprint, Crouch})
	"Flashlight", -- ()
	"UseItem", -- (itemName)
	"Ready", -- (bool)
	"Hide", -- ("Exit")
	"HoldBreath", -- (bool)
	"Peek", -- (bool) leaning out of a hiding spot (v147)
	"SlamDoor", -- () shut the door behind you in his face (v182, DoorService)
	"Haunt", -- () dead, with friends still in: a noise to draw him off them (v183, HauntService)
	"Struggle", -- ()
	"Phone", -- (action)
	"LeaveQueue", -- () lobby: step off your circle
	"DialogueChoice", -- (index) the line you picked
	"Jumpscare", -- (head part) he got you: the camera snaps to his face
	"JumpscareAll", -- (buyerName, buyerUserId, count) v115: someone bought JUMPSCARE EVERYONE (client Prank)
	"PrankFree", -- (client -> server) v145: use a free Jumpscare Everyone (the Starter Pack's PrankCredits)
	"StarterAuto", -- (where) v120: the client opened the Starter Pack window by itself (client Starter; ShopService logs it)
	"Notice", -- ({Title, Body, Button}) a one-button card (first-night tips)
	"QuickPlay", -- (kind) lobby: "Solo" or "Group" walks you into a queue circle
	"JoinFriend", -- () v124 lobby: into the house a Roblox friend is in (LobbyServer, Match.friendHouse)
	"SetBeam", -- (beamId) pick an unlocked flashlight colour
	"Unstuck", -- () wedged in the scenery: move me to the nearest open spot
	"PhoneReply", -- (index) the text you picked to send back
	"LeaveGame", -- () from a result card: back to the lobby now
	"CastVote", -- (choice) "Normal" or "Hard"
	"PickRole", -- (roleId) the "pick your role" pass, on the vote screen
	"SaveSettings", -- (music, sfx, shake) the settings panel
	"UseRevive", -- () spend a saved revive (bought when it couldn't be used)
	"Admin", -- (cmd, arg) owner test panel (AdminService checks the UserId)
	"HeartbeatInput", -- (sessionId, beatIndex, hit) one beat of the heartbeat minigame
	"AdminReply", -- (text) result of an admin command
	"WeaponRoll", -- (kind, tier, pityE, pityL, extra) v161: your weapon roll's result (client WeaponRoll spins to it)
	"WeaponFx", -- (userId, kind, fx, a, b) v161: someone used a rolled weapon (swing arc, tracer, beam, slap)
	"Troll", -- (kind, fromName) v149: the admin panel trolled you (client Troll: fling, spin, freeze, blind, scare...)
	"PuzzleInput", -- (puzzleId, action, payload) "Slip" | "Click" | "Submit" | "Cancel"
	"Economy", -- (action, arg) "Buy" itemId | "Crate" crateId | "Equip" cosmeticId | "Unequip" kind | "Daily" | "Code" text
	"PlayAgain", -- () from a result card: stay with this group for another night
	"Community", -- (v175) client: "Asked" (we showed the ask) | "Joined" (Roblox's window says so: checked); server: (coins) the thank-you
	"CardFeedback", -- () (v143) the result card's 📝 Feedback button was pressed (logged in the night log)
	"ClientInfo", -- ({Dev, Mem, Fps, Q}) the device and how well it's running (JourneyService)
	"MonsterAction", -- (action, arg) as him: "Grab" | "Search" | "Lunge"
}

local Remotes = {}

if RunService:IsServer() then
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in NAMES do
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		Remotes[name] = remote
	end
else
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in NAMES do
		Remotes[name] = folder:WaitForChild(name)
	end
end

return Remotes
