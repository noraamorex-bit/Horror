# HOME ALONE — Game Design Document

*A realistic psychological horror game for Roblox · 2–4 players · 30–60 minutes*

---

## 1. Pitch

It's a cold, rainy Friday night in November. Jamie Whitaker's parents are out of state at a wedding, and three friends have come over to eat bad food, watch a movie and stay up too late.

Somebody else is already in the house. He has been living there for nineteen days.

**Home Alone** is a slow-burn thriller with nothing supernatural in it. Every creak, open door and missing plate of leftovers has a real cause. The game shows every one of those causes at the end.

### Design pillars

1. **Everything is real.** No ghosts and no monsters. Every event is caused by the intruder, the storm, the house or the players. The ending screen, "What Really Happened", shows the real explanation for every strange event that happened in *your* session.
2. **Presence over pursuit.** The intruder mostly stays unseen. Tension comes from not knowing where he is. He chases rarely, for a short time, and only when the odds are on his side.
3. **Together is safe.** He is one desperate man, not a slasher. He avoids groups and lit rooms. He hunts people who are alone. So the multiplayer game is about how the group splits up, talks and trusts each other.
4. **Your choices change the night.** Whoever grabs the house keys, whoever walks out into the rain to splice the phone line, whether you stay in the light: each of these changes what the intruder does and which ending you get.
5. **Cinematic pacing.** Four acts with a director that adapts to the players. Quiet stretches are part of the design.

---

## 2. Story

### Setting
**14 Alder Lane, Hollis Creek.** A two-storey suburban colonial with a basement, an attic and an attached garage. The houses are far apart. Old Mrs. Okafor lives next door with her dog, Biscuit. The creek at the bottom of the hill floods every November. There's a flash-flood warning tonight, and the cell tower on Route 9 has been down since the afternoon.

### The friends (player roles)
Roles are dealt when the night starts. Each role has a personality blurb, a perk and **its own starting item** (v92: the owner found picking a role "so useless": it was a name and nothing else). The vote screen shows all four with what they start with (`Story.Roles` Gear); pass owners tap one, anyone else gets the pass offered. A few seconds into the night, a notice says who you are and what you start with.

| Role | Character | Starts with | Perk |
|---|---|---|---|
| Host | **Jamie Whitaker**, 17. It's their house. Responsible, but out of their depth. | 🔦 Dad's **flashlight** + the **house keys** | Keys open dad's office and the basement deadlock. Sees room names. |
| Tinkerer | **Riley Chen**, 17. Fixes things. Has always got a multitool. | 🔧 **Multitool** + electrical tape | Repairs and frees captured friends twice as fast. |
| Runner | **Morgan Hale**, 16. Cross-country varsity. | 🥤 **2 energy drinks** (X / R1 / DRINK): 10 s of sprinting that never tires you, at 19 (`Config.EnergyDrink`) | More stamina, and sprinting is quieter. |
| Observer | **Casey Brooks**, 17. Notices everything. Nobody listens. | 🧨 **2 firecrackers** (V / Y / THROW): thrown where you look (34 studs), a 1.4 s fuse, then a string of bangs (a 75-stud noise) | Hears sounds from farther away. Gets extra detail when examining clues. |

**Firecrackers** pull him to the bang from anything but a chase, a stun or a retreat, even from a hiding spot he's listening at (the heartbeat minigame stops: "The bang pulled him away"): a friend's way to save you.

### The intruder — Curtis Vane
In game (`server/Intruder/Rig`, built from parts, no catalog dependency; v99, after the owner pointed at Roblox's Locust / THRESHOLD monsters) he is nearly ten feet of black, oil-dull jointed limbs as thin as broom handles, joined at swollen ball joints like a mannequin left out in the rain: a ribcage you can count, a visible spine, shoulder blades, rags of the shirt he came in with. His arms hang past his knees and end in long black fingers (two joints each) with pale split nails; long narrow three-toed feet. His face is a long porcelain mask: two big round sockets sunk deep with a grey bruise round each and a tiny pale pupil far inside, not quite level, and a grin stretched cheek to cheek, curling up at the corners, two rows of small teeth; cracks, streaks run down from the eyes; wet black hair in clumps from the crown, down past his shoulders and down the edges of the mask. The clients animate him procedurally (`shared/CreaturePose`, `client/Controllers/Creature`) and play it back in stop-motion (each pose held for a few frames, 12-18 a second, unevenly), so his limbs jerk from one position to the next like a puppet's while he glides: he walks hunched with his head hanging forward and lolling, arms swinging loose; he runs on all fours, the long arms thrown out and slapped down like front legs, head craned up at you; standing still his head lies over on one side, snaps, and now and then turns right round to look behind him (and back); searching, one hand feels the air; stunned, he claws at his mask; a Peek pose leans out from behind a door frame with the head laid flat. He stoops under door frames (9.5 studs). **v100**: the limb bones taper (three stacked segments, thick at the top), with bare tendons strung down the forearms and the backs of the calves; each finger hangs on its own joint (`LeftFinger1`..), so the fingers claw as his hands slap down running, spread and close reaching for you, drum one after another while he stares, and clench at his mask stunned; and **the mouth opens** (`CreaturePose.jaw`/`setJaw`: the black of the grin stretches down the face from a still top edge and the lower teeth drop with it, through the meshes' scale and offset, client-side): gaping and panting as he runs, slowly opening while he stares at you, then snapping shut, now and then a silent yawn as he walks, wide open screaming in the jumpscare (`Creature.scream`) and when stunned. The two hair strips across the mask moved out to its edges (they read as bars), and the pale pupils sit proud of the sockets so both catch the light. **v102 (the owner: "I can't even see the monster… because of how dark it is")**: his body is charcoal (38,36,36), not black; the face glow is brighter and wider (1.3, 7 studs) and a faint cold light off his chest (0.8, 11 studs) lights the walls and floor around him; in the house the clients give him a faint pale outline and fill wherever he's actually in view (a Highlight, occluded: never through walls; not in the lobby fog). After the blackout the dark house is moonlit: a cold blue ambient (70,76,100) and a slightly lifted grade instead of near-black, so you can find your way and see him coming; your flashlight still matters for detail. The server judges sight and sound from an invisible "Eyes" point at the old head height (7.8 studs), so door headers and tunnel roofs never block it; the jumpscare looks at the real head. Near him your flashlight stutters, lights flicker, and his running footfalls shake the screen.
Curtis Vane, 41, is a laid-off insulation contractor. In April his company re-insulated the Whitakers' attic. The invoice has a temporary garage keypad code on it. **Nobody ever reset it.**

After he lost his job and then his apartment, Curtis came back. For nineteen days he has lived in the crawl space above the garage and the main attic. This is called *phrogging*. He comes down when the house is empty. He eats a little from the fridge, showers while the family is at Lily's swim practice, and keeps a notebook of their schedule. Lily, who is seven, saw him once at night. Her parents told her it was a dream.

The Whitakers were meant to take the kids to the wedding. Curtis expected three days alone in an empty house. Then a car pulled into the driveway.

He isn't a murderer. He is frightened, possessive and desperate, and that makes him dangerous. At first he just wants to wait them out. Once they find his nest, he wants to keep them from telling anyone. He takes people down to the basement boiler room and zip-ties them to the pipes while he decides what to do.

### Why every "strange" thing happens

| What players experience | What really happened |
|---|---|
| The back door is unlocked | Curtis came back in through the back door at 8:30 PM and forgot to lock it when he heard the car. |
| A mug of coffee in the sink is still warm | He made coffee at 8:15. He ran for the attic when headlights hit the kitchen window. |
| The attic hatch won't open | He latched it from above with a bungee cord. |
| The hatch's pull cord is swinging on its own | He had just climbed up and pulled the hatch shut. |
| Footsteps upstairs while everyone is downstairs | He crossed the upstairs hall from Lily's room back to the hatch. |
| A door that was closed is open | He moved between rooms while nobody was looking. |
| The leftover lasagna is gone | He was hungry. He'd been waiting for the house to empty. |
| The upstairs shower is wet | He showered at 7:50 PM, just before you arrived. |
| The landline rings and nobody speaks | Curtis called from his prepaid phone in the attic to hear how many voices were downstairs. |
| A figure outside the window during a lightning flash | He went out through the garage side door to move his van off the street. He stopped when he saw you. |
| Biscuit is barking next door | Curtis walked along the side yard. |
| The TV switches channels on its own | An Emergency Alert System broadcast overrode the channel, a real flash-flood warning. |
| The lights flicker | The storm. Not everything was him. |
| The power goes out completely | Curtis flipped the main breaker in the garage so he could move in the dark. |
| The landline is dead | He cut the line at the junction box outside the garage. |
| The car keys are gone from the hook | He took them so nobody could drive for help. |
| Muddy footprints in the garage | His boots, size 12. Nobody in the house wears size 12. |

The Director logs each event that actually fires, with the in-game clock time. The ending screen then plays these back as **"What Really Happened"**.

---

## 3. Structure & Pacing

Real minutes are shown on an in-game clock that starts at **8:47 PM** and runs 1.5× faster than real time. Act lengths flex with what the players are doing (min/max in `Config.Acts`).

### A different house every night
Eleven drawers and shelves are **stashes** (end tables, kitchen drawers, the hall console, the mudroom shelf, the garage workbench, the bedroom nightstands). Each night two flashlights (one always downstairs), two rolls of electrical tape and a pack of batteries go into different ones; the objective markers point at wherever they ended up. Searching an empty one says "Nothing useful in here."

### More small things (Act II/III)
- **The music box:** Lily's music box starts playing upstairs while nobody is in her room.
- **The shower:** the upstairs shower turns itself on and runs for twenty seconds.
- **The light upstairs:** with everyone downstairs, the light in Lily's room clicks on.
- **The back door:** the unlocked back door is found swinging open, rain blowing in, a line of wet boot prints across the kitchen tile.
- **Knocking in the wall:** three slow knocks inside the wall right next to someone who is alone.
Each has its own line in the truth log, a thought, and a spoken reaction if friends are together.

### Furniture from the Creator Store (`World/Props`, v85)
The house is built from parts first (Kit), so it always works; then the big pieces are swapped for checked Creator Store models in the background: the living room's patterned three-seater, the den's worn leather sofa (taped up), wingback armchairs, painted-book bookcases (tall old ones in Dad's office), Doors-style wooden dining chairs, Dad's old leather office chair, and big house plants (a palm, a monstera on a stand, a dracaena). Each model's facing was checked (`tools/assets/preview.mjs`), turned to face the way our furniture faces (`Yaw`), scaled into the old piece's box (`Fit`), set against the wall (`Back`) and stood on the floor; the old piece's parts go invisible but stay, so collisions, seats and prompts don't change. Throws and cushions now belong to their sofa, so they go with it. A model that fails to load leaves ours in place. Things you hide in or use, and things with objects on top, stay hand-built. v90 adds the basement's washer, dryer and water heater, floor lamps, the kitchen bar stools and Jamie's guitar, and swapped furniture now casts shadows. The whole layout is checked in renders of the real house first (`tools/assets/stage.mjs`). See `tools/assets/README.md`.

### The lived-in layer (`World/Dress`, v100)
Rooms that read empty got the things a family leaves about at night, built after Interior into its room folders (about 40 placements, ~850 parts, no new lights): on the kitchen counters a paper-towel roll, a knife block, a toaster, a coffee maker, a utensil crock and a cutting board; in the master bedroom a bench under the front window with a folded throw, a laundry basket heaped with clothes by the dresser, a side table with books and a mug by the reading chair, a console under the painting (flowers, photos, a jewellery box), slippers by the bed and a palm; in Jamie's room a dresser with an old TV and the console, three posters (a basketball tournament, a galaxy print, "Flight to Mars"; free Creator Store decals put on by `World/Props`), a basketball, dumbbells, sneakers and a skateboard; in Lily's room a play tent, a rocking horse, a tea party (a little table, three chairs, two of her bears sat at it with a pink toy tea set), building blocks and a low toy shelf; in the den a wingback by the side window with a side table and a console behind the sofa; at the back of the upstairs hall a low bookcase and a laundry basket, a palm at the front; in the garage storage totes, a shelf of paint over the bins, a camping cooler and a fuel can; in the bathrooms folded towels, toothbrush cups, a soap pump and lidded hampers. Creator Store pieces (toaster, knife block, paper towels, coffee maker, laundry basket, tent, rocking horse, tea set, two teddies, cooler) are stand-ins swapped by `Props.Models` like the furniture. Everything keeps clear of doorways, door swings, open windows, hiding spots (their exits and the view from inside), prompts, his nav nodes and the candy spots: `tools/harness/dress_test.luau`.

### Music and sound
A quiet music box in the rain in the lobby ("Eerie Music Box", APM, volume 0.06); soft piano indoors in Act I; no chase or tension music (it used to slam in whenever he chased anyone nearby, even a friend in another room: the hunt is his footsteps, his breathing and your heartbeat); and from Act II the house creaks somewhere near you every 20-50 s.

**The dark house** (client `Dread`, v104; a player: '"horror game" but almost no audio for it'). Still no music. Once the power's gone, an eerie room tone sits under everything indoors (ProSoundEffects "Eerie Ambience 1"), a little louder while he hunts. As he gets close (within 55 studs, half as much through a floor) a low rumble swells ("Hollow Rumble 1"), your heartbeat starts and quickens with it (also when your nerve is fine), and your flashlight stutters now and then. While he hunts and isn't on you, every 14-30 s there's a noise off 18-34 studs away, maybe a floor up or down: creaks, a floorboard, the stairs, a thud upstairs, wood splintering, his joints, a door handle, a whisper, and rarely a shriek far off.
**Loudness** (v104, `tools/audio_audit.py`): every sound in the library was downloaded and measured. They all play, but many were mastered very quiet (his footsteps peaked at -18 dB, the tunnel ones at -43, the house creaks at -21 played at a third of the volume). Each sound now has a `Gain`, a correction for its file, applied on top of whatever volume it's played at (`Sounds.volume`, up to Roblox's 10): his footsteps, breathing (heard from 26 studs now) and listening breath, the creaks, closets, drawers and beds he rips open, the light switches, the rumble of the storm.

**Acoustics** (client `Acoustics`, v84). The reverb follows the room you're in (tiled bathrooms ring, the basement, boiler room and garage are stone, halls are halls, the living room and den are soft, the tunnels under the house echo). A sound in the world with something solid between you and it (a wall, a floor, a closed door; not glass) loses its highs and some body, eased in and out, so his footsteps behind a wall sound behind a wall and turn sharp the moment there's nothing between you; shut in a hiding spot, everything outside is muffled. Only sounds placed in the world are touched (not your own footsteps, the UI, the heartbeat or the music). The grandfather clock now ticks (Creator Store "Clock Tick (1 Second Long, Loopable)") and texts buzz like a phone on a table.

### Hanging out
The living-room sofa, both armchairs and the den sofa have seats: a **Sit** prompt puts you on the nearest free cushion (walking into them does nothing), jump to get up. Hiding or getting caught pulls you off the seat first.

### Night recap
The ending card adds a line under each player: how many times they hid, were spotted, got caught and freed a friend (or "never saw him coming").

### The secret ending: Case Closed
Ten clue documents are **evidence** (`Story.Evidence`): the warm mug, the invoice, Lily's drawing, the notebook, the polaroids, the footprints, the trash can, the wet shower, the empty key hook and the lanyard. Reading a new one shows "Evidence n / 10" to everyone. If the group has read at least 7 (`Story.EvidenceNeeded`) when the police arrive, SIRENS becomes **CASE CLOSED**: the kids have already worked out who he is.

### He's hiding, not haunting
Before the hunt, Curtis is trying not to be found. Anything he does in person (a door easing open, food gone from the fridge, the music box) can only happen where he actually is, and only when nobody can see him (`Where` on an event in `Director/Events.luau`). He doesn't knock on walls or throw chairs for effect. The one loud thing he does by accident: if you spot him, he bolts, and sometimes knocks a chair flying on the way. Walk right up to him in the dark and he shoves you to the floor and runs. Open a door he's standing behind and it gets yanked shut in your face (a few minutes apart at most). Door leaves never trap him: he pushes half-open doors wide and walks through them.
Once the hunt begins he is physically in the house, so the house's tricks stop: only events marked `DuringHunt` (storm, the neighbour's dog, floorboards, and the second breaker flip when he's really at the panel) still play.

### Surprises during the hunt (v104)
A player: "no surprise factor to scare you". A minute into the hunt, then every 75-120 s, instead of just patrolling he does one of these (`trySurprise`, alternating):
- **In a closet.** He slips unseen into an empty hiding spot 14-32 studs from someone out in the open and waits there (out of sight, silent). Come within 15 studs and it creaks (the warning); within 7.5 and he bursts out at you (a slam, his screech, the sting, the screen jolts), screams for 0.7 s, then chases. Nobody comes in 40 s: he slips out. Climb into it and he has you (Normal: thrown out with a beat to run; Hard: caught).
- **Behind you** *(removed in v188)*. Someone alone (nobody within 25 studs), out in the open: he's suddenly standing 5.5-8 studs behind them in the same room, breathing. Turn round and he screams and comes for you (0.7 s to run); don't, and after 7 s there's a whisper and he's gone.
Both count in the night log (`Surprised` per player). (v105: the first comes 35 s into the hunt, then every 55-90 s: v104 logged 0.07 per player, the hunt is only ~3 minutes.)

### After the 911 call (v105)
v104 logs: 23 of 45 captures were in the upstairs bathroom, 5-35 s after the call, and almost none through the heartbeat minigame: friends standing at the window in the open, one shower to hide in. Now everyone within 14 studs of the caller gets the caller's head start (`Help.CallerGrace`) and the "HIDE. NOW." thought names the places ("The shower, the cupboard, anywhere."), and the bathroom has a second hiding spot, a tall linen cupboard on the north wall.

### Hiding goes stale (v125)
A player: "you can literally just hide and wait 2 mins and you've won, not scary either". True: once help was called (or Mrs. Okafor called by herself a minute into the last act), you could sit in one closet until the police pulled up, and nothing ever made you move. Now a hiding spot goes stale (`Intruder.HideStale`, Normal 40 s / Hard 30 / NIGHTMARE 24): a thought warns you 8 s before ("I've been in here too long. He can smell me..."), then he comes and listens at it (the heartbeat minigame), wherever he was. Get through that and stay anyway: he says so ("He knows I'm in here. He's coming back. MOVE.") and `HideStaleAgain` (20 / 15 / 12 s) after he walked off he's back and rips it open. Moving to another spot starts the clock again. Hiding buys time; it doesn't win the night. Night log: `Stale` (1 = he came to listen, 2 = he came back to open it).

### The last run (v125)
The police pulling up no longer ends the night by itself for whoever is still inside. "Red and blue light" → 8 s later the front door swings open, "THE POLICE ARE HERE. GET OUT THE FRONT DOOR!", the objective becomes GET OUT (the "!" on the front door) and the HUD counts down (`GET OUT 0:45`; `Help.FinalRun` 45 s, Hard 35). He screams, and for those seconds he knows where everyone still inside is, hiding or not (`Intruder.finalRun`, after a 3 s grace): every 1.5 s he goes for the nearest: a charge at whoever is in the open, their hiding spot torn open for whoever is hiding. Out on the porch is out (`Escaped = "FrontDoor"`, night log `OutFront`). When nobody is left inside, or the time runs out, the police come in: the night ends "Sirens" (or Case Closed), and whoever is still alive in there, zip-tied or hiding, is found. Car, next door, dawn and the locked basement end as before.

### The v126 night (15-20 minutes, him everywhere)
The owner, after a run: "The game is too short. I barely saw the monster once throughout the run. He didn't even check my hiding spot. I want him to automatically sprint to my current location... Make the monster much scarier and harder... a fully polished 15-20 minute game where BPM goes 120+. Make it constantly scary." Replaces v117's ~10 minutes.
- **Length**: acts I-II longer (`Config.Acts` Evening 2.5-5, SmallThings 4.5-6 min, act II at least `BedtimeMinAct` 260 s), `Config.MinNight` 900 (no night ends before 15:00 except skip nights), police 150 s after the call (never before MinNight), next door / the car only 240 s into the hunt, Mrs. Okafor calls only 300 s into the last act.
- **Scares, closer together**: `Director.Gap` Evening 18-32 s, SmallThings 16-30 s, `BeatSpacing` 25 s. Every sighting of him is a scheduled beat now: him in the yard (act I), at the window, staring down the hall and the mimic (act II).
- **He knows where you are** (`Intruder.SenseEvery`, Normal 24-34 s, Hard 16-24, NIGHTMARE 11-17; first `SenseFirst` s into the hunt): he picks whoever he went for longest ago and sprints at `SenseSpeed` (14 / 15 / 16, all under your sprint 17) to where they are now. In the open: a charge that keeps re-aiming at them for `SenseHoming` 10 s. Hiding: straight to their spot to listen (the heartbeat). The one he's after gets a thought ("Footsteps. Running. Straight at me...") and a shake; he says something (`HisLines.Sense`). The first run of the night is a cutscene (**HeKnows**: his face, close, the scream; "He knows where you are."). Night log `Sensed`.
- **Harder**: Normal chase 13.5 / charge 13 / cap 15 (Hard 14.5 / 14 / 16, NIGHTMARE 15.5 / 14.5 / 16.8), shorter breaks between hunts, sharper hearing and sight in the dark, more hiding spots opened, hiding goes stale in 30 s (Hard 22, NIGHTMARE 18), heartbeat Normal 2 misses / 0.38 s window. (Fixed: the navigator capped every difficulty at Normal's top speed.)
- **The police**: a cutscene (**PoliceHere**: the house in red and blue from the front walk, the door swinging open, him screaming inside), then the last run.

### Always after someone (v127)
The owner: "Make him constantly run after someone." Between the announced runs (above), whenever he has nothing else to do (Patrol, Investigate, Search, Prowl, Withdraw) he starts another within `Intruder.PursueGap` (Normal 2.5 s, Hard 1.5, NIGHTMARE 1): the same player for up to `PursueFor` 18 s, re-aiming at where they are every half second, then whoever he went for longest ago. A hiding player: he runs to the spot and listens (the heartbeat; a spot he listened at in the last 30 s is skipped for someone else). These runs are quiet (no roar, `charge(..., quiet)`); the player he's after thinks "He's after me. Keep moving." at most every 25 s; night log count `Pursued`. He still leaves after a capture (the rescue window), and a stun or the taser stops him as before. Surprises (the closet, behind you) now come rarely: they need him idle on a patrol.

### Fair runs (v128)
The v126-127 logs (223 first-nighters): mid-night quits 38% → 66%, captures per first-nighter 0.30 → 0.57, groups of two lost a player to a second capture 6% → 36% of the time, and half of those deaths came within 60 s of getting free (median 61 s; the grace was 40 s). So, Normal only loosens where it kills: the quiet runs go at `Intruder.PursueSpeed` (Normal 11.5, Hard 13, NIGHTMARE 14.5: over your walk 10, under your sprint 17; the announced sense runs keep `SenseSpeed`); `FreedGrace` 40 → 60 s; after it, neither run picks a freed player for `FreedLeaveAlone` more (Normal 45, Hard 15, NIGHTMARE 0; `Intruder.spare(p, s, true)` from CaptureService only, not a caller's head start); with `LastLifeLast` (Normal) anyone not caught yet is picked before anyone on their last life (`runTarget`, shared by both runs); `HideStaleAgain` 15 → 25 s. Second capture still = death. Hard and NIGHTMARE unchanged apart from PursueSpeed. pull_stats prints deaths/player and the free → dead gap. Test `stale_test` section 6.

**v129:** the first 2 h of v128 (67 first-nighters): free → dead went from median 61 s to 140 s (0 of 23 within 60 s), but captures stayed at 0.58 per first-nighter, 47 of 66 of them in open chases, and first-nighters still quit mid-night 70%. So on Normal he chases someone on their first night (`StatNights` 0) `Intruder.RookieChaseSlowdown` 1.5 studs/s slower (chase 12, lunge 13; solo 1 less again; still over your walk 10), via `chaseSpeed(t, lunge)`. Veterans, Hard and NIGHTMARE unchanged. Test `stale_test` section 7.

### UI (v126)
No ➕ INVITE A FRIEND and no Starter Pack button in the house (the owner: "UI is cramped"); no standing lines about the lobby ("X is in the lobby: they can join you", "Finding players...", "Waiting for X") — only "N players on their way" while someone really is. The Starter Pack's purchase window opens by itself once a visit, 6 s into a night (not on the result card: "put it at the beginning otherwise just doesn't make sense"). The second lobby sign is **TOP LEVELS** (lifetime XP, `TopEarned_v1`), replacing FASTEST WINS, where every winner tied at the minimum night length.

### Over the furniture (v104)
A player: "most loopable enemy in horror games". He's slower than your sprint by design, so circling the dining table, a bed or the kitchen island kept him going round forever. Chasing someone in sight with something low between them (anything under his chest, never a wall, never onto another floor) when going round is 1.3x the distance or more, he pounces over it in stop-motion and lands on the far side with a thud (`leapOver` / `leap`; every 3 s at most; `Leaps` in the night log). And running dry winds you: no sprint until your breath is back to 35% (`Movement.WindedRecover`; the stamina bar goes red). Before, a sprint at 0 flickered back on at 1, so you could stutter-sprint forever at about his speed.

### A short blackout (v134)
The owner: "Blackout part is too long." The dark ran ~6-7 minutes when help was called (Config.MinNight 900 held the police off until 15:00) and up to ~19 when it wasn't (act III's 10-12 minutes before Mrs. Okafor's part began). Now: MinNight 600; police 90 s after the call (neighbour 90, car 60); the car and her door after 90 s of dark; act III 3-4 min with no help called, then Mrs. Okafor calls 30 s into the last act and the police come 60 s later; the final run to the front door 30 s (Hard 25). ~3 minutes of dark typically, ~6 at most; nights ~11-12 min.

### Two scares before the blackout (v144)
*(v188: none now. HallStare, the act I room scare and the window glance are gone; he looks round a corner instead: "Round the corner". The quiet acts stay.)*
The owner: "Way too many scares there is like one every single room. Also they aren't even scary. Check doors that is your only reference. Make it 1-2 scares the whole run before blackout."

Doors earns its scares with long quiet stretches: the house's own sounds, then one big, staged moment. Before the blackout (acts I and II, `Config.Director.QuietActs`) the Director now does just that:
- **The scheduler** picks only ambient events (`Config.Director.Ambient`: Thunderclap, DogBark), and they no longer count as scares for spacing. No knocks, slams, flickers, figures, haunt events or moving toys in these acts.
- **The beats**: act I has none; act II keeps its story (FootstepsUpstairs, which starts "Check upstairs"; TVAlert, the news) and one scare, HallStare, at 80% of the act.
- **The room scare**: once in act I, scripted (`Apparition.FirstAt` 90 s, `Director.firstScare`); walking into rooms (the open-window rooms included) and the window glance (YardFigure) bring nothing before the blackout. v142's `SecondAt` is gone.
- **HallStare, rebuilt to land** (Rush-style): the lights of your room and his stutter (`Events.HallStareLights`); up, he's standing at the end of the hall; dark; up again and he's halfway to you, a loud hit and a screech, the screen shakes; dark again and he's gone.

After the blackout (act III and the hunt) everything is as before. `quiet_test` walks a player through a whole act I and act II and checks that only those two reach them.

### A man, not a creature (v156; replaced by the Lodger in v174, see the end)
The owner: "I already said i don't like this model for monster why did you bring it back. Not so gory and regular humanoid looking but
also really scary." Curtis is a gaunt, starved man now: bald, sunken eyes that catch the light, veins under grey skin, ragged trousers,
barefoot, a little too long in the arm and the neck, ~9.8 studs tall. Everything he does stays (the lurching walk, the all-fours scuttle,
the stare, the head turning right round, the scream with his jaw dropping open, the duck under doorways).
- Asset: Creator Store 9324817907 through `tools/creature/make_curtis.luau`: Model "Creature" > invisible MeshPart "Body" (the 55 bones)
  + 14 skinned pieces welded to it, each with the colour map as its `TextureContent` (v157: a SurfaceAppearance written by lune
  drew nothing in the live game, he looked flat grey).
- SkinPose: the biped's bone names; MERGE (Neck2 → Neck); REST_DIR + K (each limb's rest correction, so gaits written for the old body
  pose this one the same); `Units` (gait offsets in the old mesh's units); finger curl about Z; the jaw for the scream.
- Server `Rig.skin`: the pieces move and stay visible with the body; the face and chest lights and the eyeshine from his own bones.
  Client `Creature`: names from `SkinPose.Joints`, the fallback hides the pieces; `Prank` copies the pieces into its viewport.
- Tests: skin_test (pieces, tint, bones, fingers, rest arms ~28 degrees, feet planted, head down on all fours, the jaw), creature_skin_test.

### The bug sweep and QoL (v160)
- **Found**: StatsService's friend referral called a method that doesn't exist (`IsFriendsWithAsync`, swallowed by a pcall); the attic's
  HIDE objective went to everyone (now `Objectives.add(id, optional, only)`: per-player payloads while a private objective is up); the
  hotbar showed under result cards; the hiding / struggle hint sat 6 px off the bottom (under an iPhone's home bar); two-line endings
  hints spilled out of their rows; I'M STUCK moved you to the nearest patrol node (often a room away, an escape from a chase).
- **I'M STUCK** (Settings, beside LEAVE TO LOBBY, and the journal): the nearest walkable spot of NavGrid within 10 studs of your feet;
  refused while he's hunting within 18 studs; 15 s apart; logged `Unstuck` with the room.
- **Friends in the lobby**: the circle's sign and the queue bar name who's on it (two display names, then "+N"); a "👥 Name" tag over each
  Roblox friend (client `Friends` runs in the lobby too).
- **Tests**: chaos_test (three players; one leaves mid-heartbeat in a hiding spot, one tied up, one finishes the call and runs out;
  then the last one leaves); navai_test `probe` (FROM=x,y,z TO=x,y,z: one route, its failure keys).

### The ladder, the queue bar, new store art (v158)
- **He climbs the ladder on his own**: NavGrid surveys the attic and the house as two floors with nothing between them, so on v157
  every chase after someone in the attic failed (`FailGrid_UpperHall_Attic`, 12 a night) and he stood under the hatch. A route that
  can't be found between the two now goes to the ladder's end on this floor (`Layout.Attic.HatchBelow` / `HatchTop`), the ladder
  creaks, `Config.Attic.LadderUp` (3 s) passes (whoever's up there gets the OnTheLadder thought and the "!" on every hiding spot:
  `AtticRun.ladder`), and he's through; down takes 1.4 s and clears the attic's search (`AtticRun.downAgain`). The camping rule and
  the booster's scripted climb stay. Test `navai_test ladder`.
- **The queue bar**: your circle's status and ✕ LEAVE in a slim bar at the bottom centre (320 x 62), clear of the thumbstick and the
  jump button and of Roblox's chat window (which opens top left on phones and tablets, over where the panel was).
- **Store art** (`marketing/reel_source/art158/`): real Roblox avatars (film2 avatar_rbx.js) running down the dark upstairs hall from
  him, a plain bold title; the owner uploads it (players called the old cover AI).

### The attic, done properly (v157)
The owner, with a screenshot of him standing still in the attic: "He isn't even doing anything.. also check the messages that come up
either Theres too many to read or dont make sense like your having a conversation with 911 and then they start again from 911 what's
your emergency just to cut off. In the attic there should be wardrobes and all and exclamation point prompting the user to hide. And he
should come and really check. At the end we must escape through the front door. Keep a pepper spray in attic."
- **He moves up there**: NavGrid surveyed one floor per column from above, so the attic (under the roof, over the upstairs ceiling) had no
  nodes; he climbed up and stood at the hatch. `NavGrid.Attic` (x -39..39, z -12..12) adds a second ray pass from y 35.8 down and keeps
  floors at 28.4-31 with 5.2 studs of headroom; `Navigator.inGrid` counts those. The client already stoops him under low ceilings.
- **Hide, and he checks**: two old wardrobes (`Haunt` `oldWardrobe`: by the far wall and by the hatch), the dust sheet and the trunk.
  When he comes up the objective is "HIDE. He's coming up the ladder" with a "!" on each (`AtticHide1-4`, 22 s). His search goes to the
  occupied spots first (`Intruder.inspectSpot`: he walks up, listens, the heartbeat); anyone in the open he charges.
- **Pepper spray** on a crate by the far wall ("Take" → Inventory PepperSpray 1).
- **The call**: the window call is cut off mid-line: the dispatcher's first line, "Someone's in your house? Okay, stay on the l-",
  then [Static] CALL DROPPED and one thought 2.4 s later (it used to play the whole call, then drop, then caption twice). The attic
  call is the same dispatcher calling back (`Calls.Redial`: "you called a minute ago and got cut off. Is this 14 Alder Lane?").
- **Out the front door**: the final run (GET OUT, `Help.FinalRun` 45 / Hard 35) is required now: whoever is free and still inside at 0
  is taken (`CaughtHow` FinalRun, a death tip); the ending is Sirens only if someone got out (or is tied up alive), else GotAway.
- Tests: attic_test (the cut-off order, the markers, the wardrobe inspected first, the spray, the redial lines, the final run kills).

### What the logs and players said (v155)
- **The attic part, made to happen**: after the dropped call, everyone at the window is spared `Config.Attic.DropGrace` (20 s, Hard 8)
  to get to the hatch; Mrs. Okafor's fallback call waits `OkaforWait` (60 s) longer while the booster is still out; anyone who stays
  in the attic `CampAfter` s (18; 30 while the booster still needs plugging; Hard x0.6) brings him up the ladder after them
  (`AtticRun` watchdog, same scene as after the booster; he goes back down when the attic's empty, and can come again).
- **Ten endings, said on the card**: "🏆 n / 10 endings · next: <hint>" on every card without a new ending (`Ending.nextHint`).
- **The welcome card doesn't queue you**: ▶ PLAY or LOOK AROUND FIRST (`Notice` `Secondary`).
- **Prices**: Become Him 35 (from 25, an experiment), Night Vision pass 15.

### Into the attic, and he's never caught (v154)
The owner: "The whole experience is still very short and just gets it over with for the sake of ending it. Get creative and add
new parts to make it longer. For this story bit consult me first." Asked; the owner picked **Into the attic** and **Never caught**.
- **The call drops** (`Director/AtticRun`): the first 911 call from the upstairs bathroom window gets through ("Nine-one-one,
  what's your emerg-") and drops: zero bars everywhere (workspace `SignalDead`). The thought says why: that one bar came from
  Dad's signal booster in the attic, and it's been unplugged. Call 911 leaves the list; **Get the signal back: the attic**
  takes its place (Hatch → Plug the booster in → Call from the attic). Not from the attic itself; once a night.
- **His nest**: the booster sits on a crate by his photo wall, red light, its plug on the boards. "Plug in" (hold 1.2 s): green,
  full bars up in the attic (`BoosterOn`, PlayerState computeSignal), the window's bar back. 2.5 s later the ladder creaks
  ("He heard that. Someone's on the ladder... hide"), 4 s after that his head comes up through the hatch and he hunts whoever is
  up there (`Intruder.climbInto`; he can't walk the ladder, so it's a scene). Two places to hide up there: under the dust sheet,
  in the old trunk (World/Haunt). The booster has its own Call 911 ("Full bars"). Nobody left up there for 6 s: he goes back down.
- The landline, next door, the car and Mrs. Okafor's call work as before. `Config.Attic` (Enabled, PlugHold, HeHearsAfter,
  ClimbDelay, LeaveAfter). Night log: team `AtticDrop`, `BoosterOn`, event `AtticHunt`. Test `attic_test`.
- **Never caught**: every ending's text says he got away (CaseClosed: the attic empty when they open it; Sirens: a nest still
  warm, something scratching at the nailed hatch; LockedIn: the basement empty, a window scratched raw; GoneQuiet, GotAway,
  NotYourFamily, Dawn: never found). Nobody arrests Curtis Vane.

### Bugged models, the pizza guy, a lighter him, a calmer card (v153)
The owner's playthrough screenshots.
- **World/Surfaces**: Roblox's Fabric material is a chunky knit; 2,951 house parts used it (sofas, beds, curtains, wallpaper,
  the pizza guy's stand-in sweater) and some store models too. Every part that appears gets SmoothPlastic, rugs Carpet. Lamp
  shades cast no shadows; the pendant bulbs hang just under their shades (their light streaked across the inside).
- Placement: the bathroom mirrors were half behind the tile wainscot and chair rail (the steamed "I SAW YOU" was cut); the
  stair photos ran into the crown; the guitar showed its back. `UI.fitLabel` measures its text (TextService) so long lines wrap
  onto a second line instead of being cut.
- **Him**: `Rig.SkinTint` 212,202,200, face glow 2.2/10, chest aura 1.6/14.
- **The pizza guy**: a real avatar (Roblox "Man" body, a red pizza polo, black jeans, hair, visor); each extra is dropped in turn
  until one builds (live, every build had failed to the part-built stand-in).
- **The result card**: the ending and your time on one line, one coin total (no breakdown), no "tomorrow" line, the streak bonus
  on the countdown line, one offer at most (BE HIM in a group > Jumpscare Everyone out early > Starter Pack > 2x Coins), smaller
  like pill and buttons. The Sirens ending: they search every room and never find him.

### What the players said (v152)
Roblox's feedback (46 comments, the owner's CSV) and the logs of place versions 148-151.
- **No night you didn't choose**: the result card's countdown used to start the next night with everyone who hadn't tapped
  LOBBY; now only those who pressed ANOTHER NIGHT stay (`EndingService`: `finishNight(true)` in a reserved server), the rest go
  back to the lobby. The card says "Back to the lobby in Ns · ANOTHER NIGHT to stay".
- **Less on screen at once**: the HUD hides under any result card (it showed through the out-early cards); notes come 4 s
  apart, stay 7 s, two at most; the card's Starter Pack offer is one short line.
- **LEAVE TO LOBBY** in the house's settings (two taps; `LeaveGame` "Quit", logged `Quit`).
- **A crash on one device** (`SkinPose` foot planting on a body whose leg bones hadn't arrived) is skipped instead.

### No strangers in your night (v150), Roblox's feedback window (v151)
The owner: "Is there a way to get you to be able to see the feedback comments there is a lot... Also many people saying
that the people joining your game randomly or joining others game randomly is really annoying."
- **Feedback** (v151: back to Roblox's own window, the owner: "I don't want our own feedback system Roblox's is enough"):
  v150's own box is gone; the mailbox and every result card's 📝 button open Roblox's window. Its CSV export goes in
  `marketing/feedback/` to be read.
- **No strangers** (`Config.Lobby.MatchStrangers` false; MatchService and LobbyServer keep the old matching behind it): a
  circle at 0 goes to a house of its own with whoever's on it; no night is listed for strangers (`Match.isOpen`, `find`,
  `listNew`), so no one lands in yours and you never land in someone else's; the "X just went into a house with room for
  you" notice and the teleport data's `Behind` go with it. Still in: friends (the JOIN card, `FriendNights_v1`) and invites
  (`InviteOpen`). lobby_test and match_test check both ways.

### His own face, always after you, trolls (v149)
The owner: "Work properly on the monster model it is too plain the face looks dumb. Make it proper and actually scary and
texture and animations and make the monster always chasing you. Make admin panel have 'troll' abilities".
- **No mask** (`Rig.Masked` false; `Rig.maskLayout`, `Rig.MaskOffset` and `Intruder/Face` stay for when it's wanted again): the
  sculpted body's own face, the long skull and the open features of the Creator Store sculpt (17737124382), now **textured**:
  its colour map back on the SurfaceAppearance (v114 took it off for being "too much"), multiplied by a dark tint
  (`Rig.SkinTint` 135,126,128: grey-pink, wet, not the bloody v112 red), its normal and roughness maps, no metalness map (it
  read as plastic): `assets/Creature.rbxm` is made by `tools/creature/make_asset.luau` then `tex_skin.luau`.
- **Eyeshine**: two Bones on the head bone (`EyeShineL` / `EyeShineR` at `Rig.EyeAt`, mirrored) carry a tiny round
  BillboardGui each (`Rig.EyeSize` 0.075, unlit, cold white, hidden behind walls): two pinpricks that catch your light and
  follow his head wherever it turns. The face and chest lights stay.
- **The walk** (SkinPose Walk): a limp: one leg takes a long stride, the other drags short behind it with the toes trailing,
  the step hitching, the body dropping onto the short side; one arm swinging late, the other hanging; the head rolled over
  and drifting. The run (v143's scuttle) and the rest stay.
- **The jumpscare** (client `Prank`) poses a copy of his body in a ViewportFrame (the `Stare` pose screaming open) instead of
  the mask; `Creature.poseCopy` takes extra pose options. film2 draws a tinted colour map (`skin.tint`) for reels.
- **Always after you** (the hunt only; acts I-II stay quiet, v144): `PursueGap` 1.2 -> 0.4 (Hard 0.3, NIGHTMARE 0.25),
  `PursueFor` 18 -> 40 (he stays on one of you), `PursueSpeed` 11.5 -> 12.5 (13.5, 15: still under your sprint 17),
  `SenseFirst` 15 -> 6 and `SenseEvery` 24-34 -> 18-26 (Hard 13-19, NIGHTMARE 9-14), and his pursuit can start from any free
  state (`PURSUE_FREE` adds Ambush). Stillness still works (v136).
- **Trolls** (the admin panel's TROLL tab; `AdminService` COMMANDS.troll -> `Remotes.Troll` -> client `Troll`): pick a player
  (or everyone), then: on their screen a jumpscare (Prank's), 4 s of black with a heartbeat and a whisper, his breath and
  "I can see you." at their ear, his footsteps coming up behind them, a shake; their body flung, launched, spun, tripped,
  frozen 4 s (held by the server, an icy screen), tiny or giant for 15 s (`Model:ScaleTo`, back at once if they hide, are
  caught or the night ends), brought to you or you to them; in a night, him set on them (`Intruder.adminHunt`), him right
  behind them (`adminBring`), the room scare where they stand (`Director.adminApparition`), their room's lights stuttering
  out (`Power.flickerRoom`). The victim always sees "😈 trolled by <name>" (never a bug). Not on someone hidden or tied up
  (the server holds them), not on someone playing him; one per target per 1.5 s. The owner anywhere, the lobby included;
  pass holders in a night only with friends (it's NIGHT_WIDE: the night pays nothing) and never on the owner. Logged
  `Trolled` in the night log. admin_test, client_test and lobby_client_test check it.

### His face, the stare, less waiting (v148)
The owner: "Analyze all the game statistics past few days and improve everything in the game. Make the monsters face better.
Make the whole experience much scarier." Logs since place version 145 (9,761 lobby visits, 3,627 nights, ~6,900 players in a
night; visits 24.4K -> 42K in three days, 41 up / 75 down): first-nighters quit mid-night 48%, but 987 of the 1,000 who left in
the first 30 s of act I had done nothing and **1,066 of 1,249 such players were back in the lobby within 10 minutes (1,043
queued again)**: they're shopping for a group (their next night is mostly bigger, and 440 of 783 then stay to the end), not
leaving the game. The real quits (30% of first nights, after 30 s) bunch at act I minute 1-3 (around the first sighting, then
at 98 s), the end of act II (**a median 139 s of nothing between brushing your teeth and the blackout**: act II waited for
`BedtimeMinAct` 260), and the first two minutes of the hunt (a third of those tied up).
- **His face** (`Intruder/Face`, `Rig.build`): a sculpted porcelain human face (Creator Store mesh 6671078520: one MeshPart,
  no scripts), drawn long (`Face.Scale` 0.74 x 1.12 x 1.15), 0.14 in front of a slightly shallower skull, with what's been done
  to it laid on its surface (generated from the mesh: `tools/creature/facemesh.mjs` -> `facegrid.py` -> `facegen.py`):
  hollowed-out flat-black eyes (the left squeezed half shut, the right wide and drooping) with a pinprick each, dried streaks
  running down from them, a slit of a mouth wider than the lips with the corners dragged up, small yellowed teeth with gaps
  (`CreaturePose` MAW_H 0.05), cracks from the brow through the left eye. film2 draws file meshes now (mask_dump writes their
  id / Scale / Offset), so the reels show the same face. Look at him: the scratchpad's `lookstudio/run.sh <name>`.
- **The stare** (`Intruder` STATES.Glare, `Config.Intruder.GlareFor` 1.3 / Hard 1.0 / NIGHTMARE 0.8): a loud run (senseTick) at
  someone who can see him, 10-70 studs away, starts with him stopped dead, his face turned to them, a low growl; then he charges,
  homing in. Up close he grabs; hidden, he goes back to what he was doing. Night log `Glared`; peek_test checks it.
- **Sooner, and no dead wait**: the night's first sighting `Apparition.FirstAt` 90 -> 55 s; `Director.BedtimeMinAct` 260 -> 150 s
  (the blackout comes `AfterBedtime` after you've brushed). Still only the two scares before the blackout.
- **Tied up**: `Capture.StrugglePerPress` 1.6 -> 2.2% (~45 presses).

### Peeking, bodies that move, a creepier him (v147)
The owner: "Make a way to peek out of hiding spots. Also make animations for everything like brushing and peeking out and
all things... Make the monsters model much creepier".
- **PEEK** (hold R / gamepad Y / the PEEK button while hidden; `HidingService.peek`, client `HidingCam`): the eye eases out
  from the spot's view to its `Peek` view (by default `Config.Hiding.PeekOut` 1.5 studs towards the way out), the head
  tilting into the lean, a wider look-around; a wardrobe's doors ease open a crack (`Anim.ajar`, `PeekAjar` 32°) and shut
  again. **He can catch you at it** (`Intruder` watchPeekers, `Perception.peekSeen`): facing the peek point, within
  `PeekSeenRange` 15, nothing in between; while his eyes are on you the screen bleeds red and your heart thumps
  ("PeekWatched"), and after `PeekSeenTime` 0.6 s he's seen you: he comes for the spot as if he'd watched you get in
  (`SawHide`, "There you are.", the thought "He saw me looking."). Ducking back in time is safe. No peeking while he
  listens at your door (the heartbeat pulls you back in). Getting in, the camera eases into the spot (0.4 s). Night log:
  `Peeks` (count), `PeekSeen` events; pull_stats prints them. Test `peek_test` (every spot's peek is clear of walls).
- **Animations for what you do** (shared `ActPose`, client `Actions`, InteractionService): every prompt's action has a body
  pose on every screen, laid over the walk/idle animation by a two-bone arm IK that reads each avatar's own R15 joints:
  brushing (toothbrush at the mouth, scrubbing, the other hand on the basin), searching (bent over, both hands
  rummaging), taking (reach and bring back), doors (a shove), switches/locks/breakers (a poke), the keypad (tapping),
  reading (a page held up), splicing/cutting/the fire (fiddly two-handed work), pulling (heaving back), knocking, the
  phone in your hand while it's out (`PhoneOut`), the phone to your ear while calling 911, the energy drink, and zip-tied
  (wrists behind the back, jerking with every struggle press). Props in the hand: toothbrush, phone, page. In first person
  your arms appear (posed further out, into view) and the camera dips or rocks a little (`Actions.cameraOffset`). R6
  avatars are skipped. Tests `actpose_test` (mapping, IK, first-person hands on screen), client_test (a posed rig).
  Preview the poses: `tools/harness/actpose_dump.luau` + `tools/creature/actpose_view.py`.
- **A creepier him**: the mask re-made (`Rig.build`): old yellowed porcelain, the eye sockets smaller and mismatched (the
  left squeezed half shut, the right wide and drooping), flat black (Neon) with one pinprick each, dark dried streaks
  running from both; a thin crooked mouth cheek to cheek, higher on one side, crowded with small yellowed teeth of
  different lengths, some missing (`CreaturePose` MAW_H 0.13); cracks from the brow through the left eye, a chip broken
  off the top. His body is drawn out (`SkinPose.stretch`, on the server before it replicates, and in the reel tools):
  upper arms x1.18, forearms x1.3, fingers x1.55, neck x1.35 (the hands hang past his knees); at rest his head jerks over
  every few seconds; the skin a touch paler (`Rig.SkinColor` 58, 55, 56) so the long limbs read in the dark. Look at him:
  the scratchpad's `lookstudio/run.sh <name>` (6 views; re-dumps the mask).

### Toned down, proper furniture, his pose kept (v146)
- **Palette**: walnut stays in the den, Dad's office and on the doors; the halls are a sage-grey damask over slate-green raised
  panels with cream trim, the living room a lighter gold over cream panels, the bedrooms cream panelling; casings, stair risers
  and balusters cream; ceiling beams only in the den and office.
- **On the floor**: rugs are two layers 0.03 apart (a border and its field, 0.05 high; the old four-layer stack was pushed apart by
  World/Depth to 0.18 and swallowed the feet of sofas, tables, chairs, nightstands and lamps). Props snaps a fitted base that's a
  little under its floor up to it (Depth had pushed the office desk's stand-in 0.18 under). `tools/rest_audit.py <stage>`: every
  object against whatever is under it.
- **Proper models** (`Props.Models`, `Stretch = true`: after the uniform fit, each axis scaled on its own so the model fills the
  stand-in's box; a part's size grows along its own axes by how much they point along the frame's): Nightstand, Dresser,
  CoffeeTable, DiningTable (also the secret ending's long table), Desk, ConsoleTable, MediaConsole, SideTable; Toilet; Chair and
  OfficeChair (the store chairs already used); Loveseat (the den's leather sofa). Kit.desk, toilet and mediaConsole record their
  frame as WorldPivot now.
- **His pose** (client `Creature`): written on Stepped and again on PreRender; the Animator on his Humanoid destroyed on clients;
  a pose undone between frames is counted and logged ("reset").

### Doors' hotel remodel and the house audit (v145)
The owner: "Check the doors Hotel rooms. I want that level of design... some objects are too low and phases through, some
objects are turned wrong way... Remodel the whole house."
- **Why things sank (World/Props)**: after a Creator Store model was fitted to its placeholder, `settle()` probed its lowest
  point with 5 rays up through the middle of its footprint and the surface under it with one ray down. The rays up hit a
  chair's seat or a sofa's base instead of its legs; the ray down only meets CanQuery parts (colliders, the structure),
  never the visible table top a mug stands on. In the live game the dining chairs sat 1.34 studs into the floor, the
  armchairs, bookcases, monsteras and the rocking horse 0.3-0.8, and Lily's teddies and two mugs floated 0.5. Removed:
  the fit already stands every model's box on its placeholder's base. `tools/assets/settle_check.mjs <stage> <cache>`
  replays the placement for every prop (SETTLE OK = every model's real geometry on its base).
- **The audit** (`tools/house_audit.py <stage.json>`, the stage from `tools/harness/stage_dump.luau`, which now also writes
  model pivots, object ids, CanQuery colliders and textures): every object checked for SUNK (under its floor), FLOAT (in the
  air, not touching a wall or anything under it), WALL (into a wall or its finishes), FACING (its front against a wall),
  CLIP (two objects through each other) and HUNG (wall things through each other). Fixed with it: plants, the garage fridge
  and bin, the linen cupboard and a painting pushed into walls; v143's dressing table built on top of the master bedroom's
  console (removed); the guest armchair in the dresser; the v143 paintings and sconces hung through the family photos on the
  front hall's stairwell wall (the photos stay, the sconces moved between them); pictures, a mirror, sconces and the shower
  head hanging 0.1-0.4 off their walls; Finish's framed art over Lily's drawings and the back hall's pictures.
- **The look**: the halls and the grown-ups' rooms (front and upstairs halls, living room, den, office, master and guest
  bedrooms) get walnut wainscoting in raised panels (Finish `panels()`, one proud panel every ~3 studs between openings),
  walnut chair rail, skirting and a two-step crown; deeper damask papers (burgundy in the halls, olive-gold, green, navy,
  teal; roses in the guest room); the front hall's long stairwell wall gets the hall's finish (it had none). Interior doors
  and casings in walnut, a cornice cap over every door. Walnut beams across the living room, den, master, office and guest
  ceilings. Brass chandeliers (five candle arms, shades, a ceiling medallion; the flames switch with the room) in the halls,
  living room, office and guest room. The main stair's risers, stringer and balusters in walnut, a dark handrail; the halls'
  closets walnut. Sconces either side of the living room's chimney breast. The children's rooms, kitchen and wet rooms keep
  their own colours.
- The reel renderer (`film2.mjs`) now draws the surfaces' textures (wallpaper, floors, tile) and the paintings, so renders
  look like the game.

### Doors-grade pass (v143)
The owner: "Is there a way to add a feedback thing in the result card if so add it. Improve monster design make creepier, better run animation, much better sounds. Map is still bad. Heavily rework map. Make next reel. UI should have names under them. Imagine this is doors and make it as good as that."

**The house (World/Furnish).** Lit renders of every room (film2 with the house's own lights) showed the long halls as bare beige tubes and the big bedrooms as a bed in a lot of floor, all under one flat ceiling globe. Furnish adds, clear of every doorway, door swing, hiding spot and its view, prompt, nav node and candy spot (dress_test): the front hall's stairwell wall (a console with a lamp under three paintings, between two sconces), a painting over the foyer bench and one by the living room arch, a lamp table in the nook by the back hall, two pictures in the back hall; the upstairs hall's long west wall (a console with a lamp and photos, three paintings, the last one crooked, two sconces), paintings either side of the east sconce and by Jamie's door, a lamp chest and a plant between the bathroom and Lily's room; the master bedroom's dressing table (mirror, lamp, flowers, chair), a bookcase and a reading corner (armchair, floor lamp); the guest room half storage (a dresser with a lamp, mirror and photo, an armchair under a floor lamp, a chair and a tall mirror under dust sheets). Lamps are on their room's circuit, sconces on Decor. The ceiling globes went dimmer and warmer (rooms 1.2 / range 24, halls 0.95 / 19, 255,190,128), so the light comes in pools. Most of the new parts are Creator Store stand-ins swapped for one mesh each at runtime; dress_test's part cap went 1,200 → 2,000.

**His run.** SkinPose `Chase` is a low, splayed scuttle: the torso flat and close to the floor, hips high, the long arms thrown out wide and planted far ahead like a spider's front legs, the elbows and knees jutting up and out, the hind legs splayed and a beat apart, the head cocked over and locked on you with a sudden snap now and then (`snap`), one arm reaching further than the other, more finger twitch.

**His sounds.** All ProSoundEffects (licensed; each checked downloadable and measured with tools/audio_audit.py for its gain): a big spider's legs and hiss under every run (Skitter1-3, every 1.6-3 s within 50 studs), the run's start sound by turns a growl, a big spider's attack hiss and steps (RunAttack1-2) or a deep throaty growl (DeepGrowl), his breathing in three takes (ManWhisper, Breath2, Breath3), the close shriek by turns the old one and a pained, wheezing demon's (DemonScreech, its first 2.4 s), and now and then a long run of wet bone cracks (BoneRun) when he stands near you.

**UI.** The result card's row of small buttons gets 📝 Feedback (Roblox's own feedback window, as at the lobby mailbox; the press is logged as `Feedback`); the buttons size to their text. The lobby's icons (the dock and 🏆 ⚙️) have their names under them.

### Seen and surprised (v142)
The owner: "Analyze statistics and improve." Votes 30 up / 55 down (+2 / +2 in a day), 22.9K visits. The v141 logs (570 lobby visits, 248 nights): first-nighters quit mid-night 49%, 118 of them in act I: 55 within 30 s of the start (mostly alone, sent by a "2 players" circle: the owner's countdown rule, left as is) and ~45 between minute 2.5 and 4, 114 of the 118 having never seen his body. Surprises: 5 players of 456 in 248 nights. The room scare wasn't in the night log at all, so the first sighting couldn't be checked.

**A second sighting.** `Apparition.SecondAt` (150 s): the room scare comes a second time in act I, in a room that hasn't had one if the player's in one (after 30 s of waiting, any room); while waiting, a thought being read no longer holds it back after 20 s (`Director.firstScare`, two marks). apparition_test "first sighting" checks both.

**Surprises from any free state.** The brain only tried a surprise while he was in Patrol / Search; the constant pursuit (v127) keeps him in a run or a spot check, and the hunt is 2-3 minutes since v134, so a first one at 35 s and then every 55-90 s gave a night one try at most. Now any state the pursuit may take him from (`PURSUE_FREE`), the first 22 s into the hunt, then every 40-65 s (retry 6 s).

**Logged.** Every room scare goes in the night log as `Appar` (`First` for the act I ones, else the room), every surprise begun as `Surp` (`Behind` / `Closet`, to whoever it was for). pull_stats prints room scares / surprises per player and how many act I quitters had seen a room scare before leaving.

### Likes (v141)
The owner: "Likes have fallen much more. Fix." 28 up / 53 down (31 Oct: 25 / 36): 3 likes against 17 dislikes in four days, the days the game opened to all ages. The v137-140 logs: deaths were low (0.13 per first-nighter); the leak was act I: 286 of 501 first-night quits, a median 3.1 minutes in, before he'd been seen. And the hunt's surprises still logged 0.01 per player.

**The first sighting.** `Config.Director.Apparition.FirstAt` (50 s) into every night's first act, as soon as nobody's talking and no cutscene runs, whoever is in a room he can stand in gets the room scare there and then (`Director.firstScare`, called from `apparitionTick`): the lights stutter, he's standing in front of you, the snap. Once a night (it counts as that room's scare); if he fits nowhere in view it keeps trying for a minute. apparition_test "first sighting".

**Surprises that land.** "Behind you" counted only when the player turned round within 7 s, which almost nobody did: he vanished unseen. Now, not turned, he screeches right behind them (Screech + Stinger + a shake) and is gone when they whip round; it counts as Surprised. leap_test checks it.

**The ask.** Likes decide how often Roblox shows the game. The good result card's dim lines are replaced by one gold pill that bounces in 1.4 s after the headline: "👍 Did he scare you? LIKE the game!" (every good night, not only a player's first five). The lobby's welcome-back card adds "👍 LIKE the game on its page: new codes at 50 likes" for anyone who has survived a night. Never on a death card; never a reward for a like.

### Less talk, better scares (v139)
A PC downvote: "bro too many voicelines, crappy jumpscares. its just..."; the owner: "reduce the amount of information constantly coming and make it more relevant. Add more sound effects for the smaller things too."

**Less talk.** Thoughts stay on screen but are no longer spoken (`Config.Thoughts.Spoken` false; people and he still speak). His voice: at least 35 s between any two lines, each kind 60-150 s apart, the sense line no longer forced on every loud run (only the grab, "turn around" and the closet always speak). The friends' conversations: one per act (`BanterPerAct`), two scare reactions a night (`BanterReacts`). A scare's reaction thought ("Did a chair just fall over?") comes at most every 45 s per player and only to those who haven't just had one (`Director.react` / `reactNear`, `ReactGap`; every `Story.Thoughts.Events` line goes through it). Cut: first-visit room lines (`RoomLines` false), the act II flavour lines, act III's second line (one line: "The power's off. He's IN the house. Call 911: one bar at the upstairs bathroom window."), act IV's four lines (one: `Thoughts.GuestStart`), the "Someone flipped the main breaker" banner, the solo invite nudge (the matchmaking line stays while players can still land), the texts from Mom (landed), Dad and Riley's mom. Idle reminders 45 s first (doubling), 120 s at least in the hunt. Sound captions are off unless turned on (Settings → Sound captions, saved with the other settings); story captions ("A hand clamps over your mouth...") still show.

**The jumpscare.** The capture scare (`Effects.jumpscare`): the world's sound drops and the screen goes black for 0.12 s, then his face, lit cold from the lens (a local spotlight), slams in from 7 studs to an arm's length in 0.16 s (FOV 70 → 44), a white hit-frame, a blur punch, desaturated high contrast, the picture shuddering on his screaming face, then a hard cut to black that the server's capture fade carries on from (`Effects.ScareTime` 1.05 = CaptureService's wait; a safety net gives the picture back if no fade follows). The room scare: a string stab when the lights come up on him, he lunges a few studs at you, then the snap (two hits and his screech, a FOV kick). Small scheduled scares a little further apart (Gap Evening 26-42, SmallThings 22-38; BeatSpacing 30) so each one lands.

**The surprises are back.** The v135-138 logs had 0.00 surprises per player: since v127 his constant pursuit (`pursueTick`) ran before `trySurprise` in the brain and took every idle moment, so the closet ambush and "behind you" never happened. A surprise that's due now goes first (from Patrol or Search, nobody in sight); leap_test checks it through the brain, not only by forcing one.

**Small sounds.** Client `Foley`, local and quiet: a prompt's action by its words (search: a drawer as you hold; read / look / inspect: paper; enter code: a beep; press / switches: a click; the breaker; splice: tape; cut: scissors; take / pick up; put down; sit; drive: keys), items out of your pocket (flashlight click, taser / goggles click, the rest a rustle) and back, the phone out and away, crouching and standing (a floorboard), landing a real drop (a thud by height). Doors, hiding spots, the 911 call and knocking keep their server sounds. Tests: client_test "captions gated", "foley"; haunt_test "react gap".

### Selling at the right moment (v137)
The owner: "CCU and players are good right now but Robux is slow." Sales_v1 (bought / windows opened): Revive 9 / 23, Rocket (tonight) 6 / 32, Jumpscare Everyone 24 / 195, Become Him 18 / 149; the Starter Pack 2 / 1,211, its window opening by itself at the start of a night 0 / 824. What sells was rarely shown (a revive is offered on every death, ~700 of them, and only 23 opened its window); what was shown every night sold nothing.
- **The revive's window opens by itself** on the death card, once a night, 2.5 s after the card, only when nobody's touching anything (the Starter's idle guard: never timed to catch a tap), never over a saved revive. Funnel `Ask:ReviveAuto` / `ReviveAuto`.
- **Hunt them**: dead, with a friend still in the hunt (not dead, not out; tied up counts), the death card offers 😈 HUNT THEM · BECOME HIM (free with a saved one): bought, you become him for the rest of the night (`Monster.revengeOK`; the card and the spectator camera make way; no revive while you're him).
- **😱 JUMPSCARE EVERYONE** on any out-early card while others are in the server (it sells 1 in 8 windows).
- **The Starter Pack no longer opens by itself** at the start of a night (0 of 824); it stays in the lobby dock, the shop and the result card.

### Fair when you keep still, and a quieter head (v136)
A player's downvote (PC, 31 Oct): "how is it scary but fair when the ghost can literally find you when you're standing completely still and it's says it hears me also the protag won't shut the hell up every 1 minutes spilling some worthless info." Both true: every run (the quiet pursuit and the loud sense run) went to exactly where you stood, and the line said "He knows exactly where I am"; and the task reminder repeated every 35 s all night.
- **Keeping still works:** someone who has stayed put `Intruder.StillAfter` 1.5 s (flashlight off, not hiding) isn't run at exactly: the run goes to a guess `StillMiss` studs off (11; Hard 8, NIGHTMARE 6) and doesn't re-aim at them while they stay still; move and he's right on you again. Standing still in the dark, his sight range is ×`StillSightMultiplier` 0.75 (crouched and still was already harder to see). He's still always after someone (v127/v135): stillness makes him miss, not stop.
- **Honest words:** the sense run's line is "Footsteps. Running. Coming this way. Get out of sight, or keep still." (was "He knows exactly where I am"); run lines ("Footsteps. Running.", "He's coming. Straight for my hiding spot.", "He's after me.") at most every `Thoughts.RunLineGap` 90 s per player.
- **Fewer reminders:** each reminder of the same step waits twice as long as the last (35, 70, 140, at most `IdleHintMax` 180 s), never more often than `IdleHintHunt` 90 s once he's hunting, and never within `HintQuiet` 20 s of any other line. Test `fair_test`.

### Shorter still, his body on every device, always after you, and louder (v135)
The owner (a screenshot: "Police: 4:48", him a grey statue at the top of the stairs): "Blackout still too long. Also the monster didn't load again. Make it scarier, scarier sound effects too. Actually scary. And I want him to constantly chase, he isn't chasing here."
- **The blackout:** the police still waited for the night's minimum length (MinNight 600 s), so an early call meant ~5 minutes. `Config.MinNight` is 0 now: the police come `PhoneResponse` 75 s after the call (neighbour 75, car 60), the car and her door 60 s into the dark, act III 2-2.5 min with no help called. ~2-3 minutes of dark.
- **His body:** the client kept his skeleton per model; when his body streamed out and back in, the kept skeleton drove bones that weren't his any more: the body on screen stayed in its rest pose and the mask stayed inside it. The client now checks twice a second that the skeleton, body and mask neck are still the model's own and rebinds if not; and if the skinned body can't be driven for 2 s, the part-built figure (mask, jointed limbs, stop-motion; each hidden part's own transparency kept by the server as `T0`) shows instead of a statue, until it can. Each device reports how it went (`Perf.Skin`: ok / stale / fallback) in the night log. Test `creature_skin_test`.
- **Always after you:** his quiet runs now also break off a walk to check an empty hiding spot (not one he saw someone get into, not one he's opening), and come round faster (`PursueGap` 1.2 s; Hard 0.8, NIGHTMARE 0.6).
- **Sound:** a run is heard: a growl as each quiet run starts (if the one he's after is within 55 studs), bones cracking every 2-5 s while he runs within 45 studs of them, and a shriek right behind them when he's within 16 studs (once per 20 s each), with a jolt.

### The house haunts you (v131)
The owner: "Make the map (house) much better. Seriously rework the whole map and perfect it. Add way more scares. Actually scary and creepy stuff." The floor plan stays (his navigation survey, the hiding spots, every task and prompt depend on it); what's in it, and what it does, changes.

**What he's done to the house** (`World/Haunt.luau`, built after Dress into the same room folders, under the same rules: `dress_test` checks every part):
- **The attic** is a real attic now (`AtticJunk`): a sheeted armchair and a sheeted standing mirror, a headless dress form in a yellowed wedding dress turned to the hatch, an old steamer trunk, a white crib with one of Lily's dolls in it face down, a row of five porcelain dolls on a plank between two boxes all looking at the hatch, stacked moving boxes and Christmas tubs, an old portrait leaning on the boxes with the eyes scratched out, three bare bulbs hanging from the ridge on long cords, cobwebs where the rafters meet the boards, and a rocking chair by his nest.
- **The back half of the front hall**: a runner past the stairs, four family photos on the wall by the basement stairs (Grandma's face gouged out, four nails at a time), a sconce.
- **The fridge drawing** (the blank paper under the menu): MY FAMLY, the house, Mom, Jamie and Lily, and in the round attic window something black with white eyes, "and HIM". **Lily's drawing** on her wall: ME AND MY FREND, her holding the hand of something three times her height. (Crayon: frames on a SurfaceGui, `Haunt.familyDrawing` / `friendDrawing`.)
- Long scratches in the upstairs hall ceiling round the attic hatch; a child's chair in the basement against the far wall, facing it, a doll sat on it.

**New scares** (`Director/Events`; each has a thought and a truth):
- **Follower** (acts I-II): walking alone, footsteps behind you step for step (the client hears them 6 studs back); they stop when you stop; then one more step, and a breath, right behind you.
- **StairBall** (act II, once): at the bottom of the stairs looking up, a red ball comes bouncing down them.
- **ToysTurn** (once): with nobody in Lily's room, every bear in it turns to face her door and the rocking horse rocks; whoever walks in first finds them looking at them.
- **UnderBed** (cooldown 150 s): alone, looking at a bed from 4-12 studs, his long charcoal hand slides out from under it, fingers spread on the floor (`Haunt.hand`), a sting, then it snaps back.
- **Scrawl** (act II and the hunt, up to 4 a night): red writing (Creepster, runs) appears on a wall in a room nobody's in (`Events.Scrawls`: over the stairwell, over Jamie's bed, the master bedroom, the basement, over the den TV, the garage): I'M IN THE WALLS / WE'RE A FAMILY NOW / {NAME} IS MINE / DON'T LOOK UP / NOBODY LEAVES / I LIKE IT WHEN YOU SLEEP / {NAME}, COME UPSTAIRS. Found later (in the room facing it, or in sight within 22): a low hit and a thought.
- **KitchenChairs** (act II, once): with the kitchen empty, every dining chair is pulled out and turned to face the doorway; put back when he starts hunting (the hiding spot under the table stays clear).
- **ClosetKnock** (any act, the hunt too, cooldown 180 s): alone by a closet, three slow knocks from inside it, then scratching.
- **HousePhone** (acts I-II, once): the kitchen landline rings, up to 15 s; it stops the moment anyone gets within 7 studs.
- **Rocker** (once, the hunt too): climbing into the attic, the rocking chair by his nest is rocking.

Test `haunt_test` (each scare staged and checked). The harness's `CFrame.lookAt` flips a view toward +Z (a lune bug), so the new code faces things with a yaw (`facing`), and env.luau gained `GetBoundingBox`.

### The room scare (v132)
*(Removed in v188: "Round the corner".)*
The owner: "When a person enters the upstairs room to close the window make the light flicker and let him show for a sec and then disappear suddenly with a loud sound effect too. These are the types of scares I want you to add through the game."

Walking into a room (Director.apparitionTick, four times a second, tracks who's in which room; `Director.ApparitionRooms`: every bedroom, bathroom, the living room, kitchen, office, den, mudroom, basement and boiler room, not the halls): the room's lights stutter (six flickers in 0.6 s and a breaker click), go dark, and he's standing there (client `Effects.figure`, Stare); the lights come up on him for 0.75 s (a crack of his neck); then they snap off with a loud hit (HorrorHit + a short screech at him, a shake), and when they come back he's gone. It's all local to the players in that room (client `Effects.apparition`: the room's lights and your flashlight dimmed and put back exactly; in the dark house after the blackout it's your flashlight that stutters and dies). Nerve -14, a thought, a truth line.
- **The first act's open windows** (the guest room, Lily's room): the first time anyone walks in while the window's open, always, and he stands just inside the window (2.6 studs in from the glass), the one you came to close.
- **Other rooms**: `Config.Director.Apparition`: by chance (45%) on walking in, once a room a night, 55 s apart, never in the first 25 s of a night or within 10 s of another scare; during the hunt 25%, 100 s apart, and only when he's really 45+ studs away.
- **Where he stands** (`Director.apparitionSpot`): in the room, in front of you (straight ahead, then 20° and 35° either side), 5.5-13 studs off, with a clear line from your eyes to his knees and his chest, nothing solid where he stands; facing you.
Test `apparition_test`.

**v133** (the owner: "the window scare thing I don't think light flickered. And the lights out time is way too long people would leave"): the first act's upstairs rooms start with their lights off, so the client-side dimming had nothing to flicker and the room just stayed dark. Now the server drives the room's lights (`Power.flickerRoom(room, Events.ApparitionLights, true)`: forced on/off whatever the switch says, everyone in the room sees it): stuttering on (0.54 s), a 0.25 s blink of dark as he appears, the lights up on him for 0.7 s, a 0.35 s snap of dark with the hit, then on, and the switch left on. The client (`Effects.apparition(cf, room, powered)`) keeps the same timeline for the figure and the sounds; with the power out it flickers your flashlight instead.

### Sudden scares, rarely
A loud musical sting (APM "Fear Hit") lands with the big scares: a door slam, the plate smashing, the window bang, a thunderclap right on top of the house. It plays at most once every 2½ minutes, so it stays a shock.

### One message at a time
Thoughts, notifications and sound captions share the screen (`ctx.Pace` in `Thoughts.luau`). Each message waits its turn, sound captions are dropped while something else is being said, and the Director only fires a new event when nothing is being said (`Director.isQuiet`).

### Safety nets
- **I'm stuck** (in the journal): moves you to the nearest open spot on your floor, 15 s cooldown. Reset stays off because it would break captures.
- A player who leaves mid-night frees their hiding spot and restraint slot, and their phone call.
- Hidden players are invisible to everyone, so nothing pokes through the bed or the wardrobe door.
- Characters are placed feet-on-floor whatever their height when they're captured, leave a hiding spot, escape, climb through a window or use "I'm stuck".
- If Curtis wedges on furniture while nobody can see him, he slips along to his next waypoint.
- The police timer belongs to its night, and calling for help completes only the route that was used.

### He likes the dark
While lurking, patrolling or searching, if he passes through a lit room that nobody is in and nobody can see him, he sometimes switches the light off (at most every 45 s). Rooms you left lit go dark one by one. The truth log explains it once.

### Fairness
- **Last chance:** when everyone is tied up (always true when playing alone), the bad ending waits 45 s (`Config.Capture.LastChance`) so captives can struggle free; anyone getting loose cancels it.
- **Alone:** he chases a step slower (`SoloChaseSlowdown`) and gives up a quarter sooner.
- **First night:** the first time someone plays, a "HE'S IN THE HOUSE" card explains hiding, breath, light and noise, friends and the ways out, right after the power dies.

### Getting caught
When he grabs you, your camera snaps onto his masked face as it lunges at you (from 3.6 studs to 1.3, fast then slow, the picture jerking between angles like his stop-motion), with an inhuman screech (PSE "Creature Screech Pterodactyl Vocals"), the scream hit ("Eyes Scream Horror Hit", APM), a red flash and a hard shake. Then the hand over your mouth and the fade to black. His footsteps are loud and carry (full volume within 10 studs, fading out by 60 walking or 110 running), louder the closer he gets, and heavier on the dirt under the house. He also breathes: a slow, wet, rasping loop on him (v99: PSE "Creature Dying Pterodactyl Breathing 2", slowed; it was a man's breath) that you only hear from a few steps away, which is how you know he is right outside your hiding spot. v99 sounds: when he charges, a shrill screech (PSE "Creature Vocal Spider Screech (attack)", was a roar); running on all fours, his hands slap down a beat after his feet ("Creature Footsteps Clacky Claw"); standing still within 30 studs of someone, his joints crack every 6-14 s (PSE "Squishy Bone Cracks 4" / "Bone Cracks 22"); listening at your hiding spot, wet monster breathing ("Monster Breathing 3"); a deep wordless whisper for the hall figure; fingernails tapping the glass before the window figure; and the house settles now and then ("House Creaks 12/13", client ambience).

**v99 scares** *(YardFigure and HallStare were removed in v188)* (each once a night, `Director/Events`): **YardFigure** (first act): looking out of a ground-floor window (or a second after you close one of the open windows upstairs, `Director.windowGlance`), lightning, and for a second something impossibly tall stands out in the yard (14 studs past the window's watch spot), head on one side. **HallStare** (acts II-III, before he's in for good): at the far end of the hall you're looking down (a Layout node 16-40 studs ahead, clear sight of his whole height, nobody near it), he stands dead still in the dark with his head laid over; a whisper; 1.7 s later he's gone and something cracks like a knuckle. **FigureWindow** now starts with a tap, tap on the glass so you're looking right at it when the lightning comes; **WindowBang** shows him with both long hands slammed flat on the glass (Reach). Every figure is a posed copy of the real rig (`Effects.figure(cf, duration, gait)`) that twitches in stop-motion while it's there. At the blackout, his wet footprints (`World/Signs`: long, narrow, three toes, too far apart) lie on the upstairs hall floor from under the attic hatch towards the front. In your flashlight, dust hangs in the air (a local particle box, indoors only); the dark house is graded colder and more contrasty. In the lobby he stands across the street under the far streetlamp in the fog (`Watcher`: the same rig, the clients animate it; Stare, sometimes Idle so the head turns round), never closer.

### Badges (`BadgeService`)
`Config.Badges` holds one badge ID per ending, plus FirstNight (finish any night), HardSurvivor (make it through a Hard night) and Rescuer (cut a friend free). Create the badges in Creator Hub (icons in `marketing/badges/`), paste the IDs, and the game awards them. An ID of 0 is skipped.

### Solo nights
Alone, Jamie expects the others; 24 s in, Riley and Morgan text that the creek road flooded and they had to turn around ("stay dry, don't get murdered lol"). Friends' banter never plays solo. 14 s in, a solo player is told "More is scarier. ➕ INVITE A FRIEND (left): they come straight into your house." (v105 tried an NPC friend for nights alone; the owner had it removed the same day.)
### Invite a friend into your night (v95)
Solo nights are abandoned 82% of the time, nights with two 30%. The in-game invite used to land a friend in the lobby (game servers are reserved), so they started a night of their own. Now the game server knows its own access code (`NightCode`, from the lobby's TeleportData) and, while the night can still take a player (lobby vote, act I, act II until bedtime, room left: `InviteOpen`, MatchService), a small **➕ INVITE A FRIEND** button sits in the HUD's left column (client `Offers`). The invite carries `LaunchData = "night:<code>"`; the lobby reads it on arrival (`LobbyServer` `invited`) and teleports them straight into that house (2 tries, then "That night has ended. Step into a circle to start your own."). The game side treats them as a late arrival ("X made it here. You're not alone tonight.").

### First impression, sharing and records
- **Loading screen** (`src/first/Loading.client.luau`, ReplicatedFirst): replaces Roblox's default. Rain streaks down a black screen, one warm window glows, and every few seconds a figure is standing in it. Title, a one-line hook, a gameplay tip and a progress bar; it fades out once the game has loaded.
- **Lobby menu:** a small, plain column in the top-left corner (dark glass, thin outline, white text): PLAY SOLO and FIND PLAYERS, then three small links: Endings, How to play, Settings. While you're queued, your queue status takes the play buttons' place.
- **Queue circles hold you (v118,** the owner: "make a leave button instead of walking off and create a barrier"; since v112, 124 of 452 who queued were never sent, nearly all of them walked off): an invisible wall round every circle that only queued players bump into (collision groups `QueueWall` / `Queued`; anyone can walk in, nobody queued can walk out); anyone who still ends up outside (a fling, a respawn) is put back. **✕ LEAVE** in the queue panel is the only way out: it stands you just outside the circle.
- **Welcome back (v118;** 70% of returning players left the lobby within a minute without queueing): a small card at the top for anyone who has played before: the night streak bonus and how long it lasts, the daily reward if it's waiting, today's unfinished quests with progress and coins, NIGHTMARE if they've survived a night; ▶ PLAY (into a group circle) and ✕; it goes after 25 s or when you queue.
- **Lobby dock** (`client/Controllers/Dock`): icons on the right edge with your coin balance on top: 🎁 REWARDS, 🛒 STORE, 🔦 LOCKER, ⭐ SHOP, 😱 SCARE (others here); four to a column (v119: no BE HIM in the lobby, the owner), then a second column (`UIGridLayout`). Each opens one panel; a dot pulses on REWARDS while today's reward is unclaimed. Play solo / Find players put you straight into a queue circle (FIND PLAYERS picks the group circle with the most people waiting, or the smallest when all are empty); walking into a circle still works.
- **Invite, favorite and remind** (`client/Controllers/Social`): on the ending screen; the favorite prompt also appears once, 8 s into the first ending of a session. **🔔 Remind me** is Roblox's experience-notification opt-in, shown only when Roblox can ask (not opted in yet); it's also in the lobby's REWARDS panel in the claim button's place once today's reward is claimed. Opted-in players get "Your daily reward is ready. Don't break your streak!" once a day (`tools/notify.py`, run daily at ~22:53 UTC by a Claude Code routine: players who claimed yesterday or the day before). After a good ending one small line asks for a 👍 on the game page (likes decide how often Roblox recommends it). (The lobby no longer has these buttons: inviting lives in the Locker, where a locked invite colour asks you to bring a friend.)
- **Invites pay (v121)** (visits fell to ~200/day; ~45% of lobby visits come through a friend): bringing a brand-new player pays you `Config.Referral.Coins` (200; kept as `RefCoins` in PlayerStats_v1 and claimed on your next visit if you're away) and them `Welcome` (100), on top of the flashlight colours. A referral is LaunchData `ref:<userId>` (lobby invites carry it now), Roblox's `ReferredByPlayerId` (any invite: before v121 a lobby invite carried nothing and a night invite only its house code, so most invites credited no one), or a Roblox friend in the same lobby on their first visit (StatsService `checkReferral`). A 👥 INVITE icon in the lobby dock; the invite buttons say "+200"; the invite prompt says so too.
- **Saved records** (`Services/StatsService`, DataStore `PlayerStats_v1`): nights played, nights survived, and endings found. The lobby shows `NIGHTS · SURVIVED · ENDINGS x / y`; the ending card says NEW ENDING FOUND the first time you see one.
- **Endings collection:** an ENDINGS button in the lobby lists all six endings; found ones by name, the rest as ??? with a hint.
- **Survivors' board:** a lit sign beside the queue circles shows the top 10 players by nights survived (OrderedDataStore `NightsSurvived_v1`). Beside it, FASTEST WINS. The survivors' board is a little taller (still the top 10), with one small line at the bottom: "Secret ending: found by N players" (each player counted once, the owner never; DataStore `Global_v1` key `SecretFound`).
- Store page text: `docs/STORE_PAGE.md`.

### From PLAY to the first task, fast (v107)
The v104-v105 logs (94 nights, 238 lobby visits) showed new players lost before anything happened: **22% of brand-new players stepped into a circle and were never sent** (12 left in the countdown, 22 stood in the lobby 20 s to 24 min afterwards: on a phone, nudging the stick to look around stepped them off the ring and silently cancelled it); a new solo player then sat through a 4 s countdown, a 12 s vote with nothing to choose and a 2 s result in the house, and **14 of 25 act I quits came in the night's first 30 s**, almost all new players alone; and **phones took a median 47 s to the first task (PC/console 19 s)**, because the first thought sent them to the journal. So:
- **Lobby**: once you're queued you stay queued until you've clearly walked away (`STICKY_RADIUS`, 7 studs beyond the ring; the line says "walk away to cancel"); the open-night lookup (MatchService, MemoryStore) gets 2.5 s, then a fresh house (a lookup that hung used to hold the circle at "Starting in 0..."); a teleport that fails on the way retries by itself (into the same house, then a fresh one) before the player is told. Logged per visit: `Off`, `TpFail`, `MatchSlow` (pull_stats: "queued but never sent").
- **Game server**: one second once the whole group is here (was 4); **no vote when everyone is on their first night** (NIGHTMARE is locked and HARD is no first night: Normal, straight in). A veteran among them: the vote as before.
- **First night**: the opening line, then the first task's own line ("I'm starving. Mom keeps the pizza menu on the fridge.") at 3 s, then where the rest of the list is (the journal).

### Spawn at the fridge, wait for the client (v110)
The logs since v107 (241 nights, 560 lobby visits) went the wrong way: first-nighters quit mid-night 54% (v104: 27%), act I quits inside a minute rose from 8% to 22% of players, phones 68% (PC 43%). **65 of 123 act I quitters never found the first step** (the menu on the fridge), a median 37 s in; phones took a median 55 s to reach it (PC 21 s); 20 players left before their client ever reported in. Two causes: everyone spawned in the living room facing the fireplace, 36 studs from the menu, and v107's instant start began the night (notice, first lines) while a phone was still loading. So:
- **Spawn in the kitchen** (`Layout.LobbySpawns`, south of the island stools) facing the fridge with the menu (`Layout.SpawnLook`); the intro's last frame hands the camera over looking the way you face.
- **The night waits for every client** (`ClientReady`, set when the client's first ClientInfo report arrives, now 1 s after start) up to `Config.Lobby.ReadyWait` = 12 s after the first arrival.

### The first task in reach, and an honest queue (v111)
v110's kitchen spawn put everyone 5 studs from the fridge, but the pizza menu hangs 9.4 up and its prompt reached 7.5 studs: you landed facing a fridge with nothing to press, and the time to the first task went from a median ~12 s to ~30 s (16-47 s). The menu's and Mom's note's prompts now reach 10 (+1.5), and `act1_test` checks both are in range from every spawn. In the lobby, a group circle that will go short says so during its countdown ("the next player to queue joins your house"): 15 of 34 lone players left their house within 26 s, nearly all brand new, after queuing for "2 players" and landing alone.

### Act 0 — Lobby
Players land in the **lobby** (third-person camera): Alder Lane on a rainy, foggy night — the street, lawns and woods run on past the invisible walls and fade into thick fog, so the town never seems to end — in front of the Whitaker house (porch light on, two windows lit), with the neighbors, street lamps and the gray van at the curb. A welcome notice (until your first finished night) explains the one thing to do; its button is **▶ PLAY**, which puts you in a group circle with whoever's there (FIND PLAYERS). (New players took a median 39 s to queue and a third never did; solo nights were abandoned 7 times out of 8, nights of three or four almost never.) Four **white outline circles** on the front patio queue **1, 2, 3 and 4 players**. Stand in a circle to queue and step off (or tap LEAVE) to cancel. **Every circle counts down 10 s from the moment someone steps in, and drops to 3 s once it's full** (a solo circle is full at once); at 0 it reserves a private game server and teleports whoever's on it (the owner's rule: no waiting for players, no START NOW). The panel says "Starting in 7... step off to cancel". A circle frees up the moment its group has left for the house. **Joining a night in progress** (`MatchService`): a group night that started short (fewer players than its circle) lists itself in a MemoryStore map, with room up to 4, while late arrivals can still join (`Director.lateJoinOpen`: acts I and II until bedtime, at most `Lobby.JoinOpenFor` = 420 s); every group circle that reaches 0, full or not, joins one of those with room for all of them instead of a fresh house ("Joining a night that's under way..."; they arrive with "You made it just in time", and the ones already there are told "<name> made it here. You're not alone tonight."); if the join fails, a fresh house straight away. A short group sent to a fresh house is listed by the lobby the moment it leaves (`Match.listNew`), and its game server keeps it listed while its players arrive and vote, so the next lone circle joins it from the very start (v88-90: 43 of 70 lone nights had another night start within a minute; only 8 got company). PLAY SOLO nights, nights that started full and veterans' skip-to-the-blackout nights are never offered. A lone player who could still get company doesn't get the friends' "we had to turn around" texts until nobody else can come (and never, once someone has). (v78 logs: the 150 s window caught 1 of 68 teleports, while 44 of 57 lone departures had someone else leave the lobby within 8 minutes; 14 of 15 solo nights were abandoned.) (Logs, v77: 92% of solo nights were abandoned, 18 of 52 solo players in the first minute; 127 of 568 new players queued and left before teleporting.)

In the game server the group spawns in the kitchen, facing the fridge (v110). Once everyone has arrived (or after 20 s without stragglers; they can still join the night) the **CHOOSE MODE** screen opens: NORMAL or HARD, live vote counts, a 12 s countdown (ends early when everyone has voted). More votes for HARD makes it a Hard night; a tie stays Normal. The result shows for 2 s, then the night starts and roles are dealt. (No music on this screen, and none on the result card at the end of the night: they used to blare a track and a sting.) The four roles and what each starts with show on the same screen: owners of the "Pick your role" pass tap one; for everyone else the cards are locked (🔒) and tapping one offers the pass.

**Hard** (`Config.Difficulty.Hard`): he is faster, senses you sooner, checks more hiding spots and rests less; flashlight batteries last 70%; help takes 25% longer; the everyone-captured last chance is 30 s. The HUD shows "· HARD" next to the act. After the ending, everyone is teleported back to the lobby.

**The lobby's look (v138**, the owner: "heavily rework the UI of the game particularly lobby"). One style for every lobby window: dark glass (`UI.Color.Glass`), hairline strokes, the house's typewriter face for titles over a short dried-blood red bar (`UI.Color.Blood`, the one colour; also the badges, LEAVE and the house's OBJECTIVE heading). The left column (`LobbyHub`, `LobbyMenu`) holds the name ("someone lives / in our attic."), your record (NIGHTS · SURVIVED · ENDINGS, or HORROR · 1-4 PLAYERS for a first visit), ▶ PLAY SOLO ("just you and him") and FIND PLAYERS ("N players here now · up to 4"), the streak line, then one glass card with Endings (n / 7) · How to play · Settings. The top centre is left to the friend's-house card, the welcome-back card (now with a red edge and the code line) and toasts; the middle stays clear. The queue panel drains a countdown bar (10 s, 3 once full). Dock icons are one size (66), dark glass with a white hairline, their emoji the only colour, a press dip, named orders (`Dock.Order`). Panels: Dock.panel's header (Store, Locker, Rewards, Codes, Endings; the Shop's own matches). The teleport screen shows a tip. Preview: `ui_dump lobby|lobby_codes|lobby_queue|lobby_back|lobby_endings|lobby_store|lobby_shop|lobby_locker|lobby_rewards|lobby_settings`.

**The lobby, smaller (v140**, the owner crossed out the title, FIND PLAYERS and How to play: "Do UI properly this is so bad.. Cut invite. Make everything smaller… Use only icons.."). Top left: a small ▶ PLAY (`LobbyHub` "Play": QuickPlay "Group", into a group circle; alone, the 10 s countdown takes you in anyway) and two 40 px icons, 🏆 the endings panel and ⚙️ settings; the streak line under PLAY while it runs. Gone: the title, the record line, How to play, FIND PLAYERS, the Halloween line, the INVITE dock icon. The dock: 48 px icons with no labels (the name kept as the button's `Label` attribute), smaller badges; the coin pill 102 x 30 with the level under it; the code chip "🎟️ RELEASE". The welcome-back card 360 wide; its lines and other notices name the icons (🎁, 🎟️, 🔦, 🛒) instead of labels. lobby_client_test checks it.

**Codes (v138**, the owner: "Like ratio is really low. Create a code section in lobby... 'Use Code RELEASE'... you have to like the game before using codes... coins and a title"). A 🎟️ CODES dock icon (badge until used) and a gold "🎟️ USE CODE: RELEASE" chip under the coins open the CODES panel: the code big with what it gives and USE, a box to type any code + REDEEM, the answer, and "👍 LIKE THE GAME: new codes come out at 50 · 100 · 250 likes" (`Economy.LikeMilestones`). The welcome-back card lists the code too. Server: `Economy.Codes` (RELEASE: 300 coins, not XP, + the title **Day One**, worn straight away if you had no title on), `EconomyService.redeem` (remote Economy "Code"), once per player (`Owned["Code_<CODE>"]`, saved, union-merged), every try answered (EconomyResult Kind "Code"), Telemetry `CodeRedeemed`. Nothing checks likes (Roblox can't tell a game who liked it) and nothing is withheld for them: Roblox doesn't allow rewards for votes, so the panel asks and the milestones carry the incentive. A new code: add it to `Economy.Codes` (optional `Until`); the panel shows the newest. Tests: economy_test "codes", lobby_client_test "codes".

**Feedback mailbox (v123, the owner asked).** On the lawn across the front walk from the donation board (to the left of where you spawn) stands a dark mailbox, lit, with a "📝 LEAVE FEEDBACK!" sign floating over it. Its prompt ("Leave some feedback! · Send message", no hold) opens Roblox's own feedback window (`SocialService:PromptFeedbackSubmissionAsync`, client `Social.feedback`): what players write shows in Creator Hub → Audience → Feedback (Roblox allows one a day per player per game). The lobby log counts each use (`Feedback`).

How it works: one place serves both. Public servers run the lobby (`server/Lobby/LobbyServer`); reserved servers created by `TeleportService:ReserveServer` run the house (`shared/Mode`). Studio can't teleport, so a Studio test runs the house directly with the old in-house READY screen (`Config.ForceMode = "Lobby"` shows the lobby instead). To split them into two places later, set `Config.Lobby.GamePlaceId` / `LobbyPlaceId`. Because lobby and game share one place, **Server Size also caps the lobby**: set it higher than 4 (e.g. 20) so more people can gather; a game server only ever receives one group, and the game caps a night at 4.

### Onboarding: one notice, then your own thoughts
When the night starts each player sees **one notice** (who they are, their perk) with an **OK** button. Nothing else competes with it: the chapter card and everything after wait until it's dismissed, and the journal stays closed until the player opens it.

After that the character **thinks out loud** (`Story.Thoughts`, `client/Controllers/Thoughts`): big text, one line at a time, 5 seconds each. It points the way ("Mom left me a couple of things to do. It's in my journal." / "I'm starving. Mom keeps the pizza menu on the fridge."), reacts to strange events ("Footsteps... upstairs? But we're all down here."), and comments on first pickups, hiding and being captured. A line can carry a control tip that matches the device (keyboard, touch or gamepad). If nobody makes progress for 35 s, someone remembers the next task.

**Nothing talks over anything else.** Phone texts, toasts and the friends' banter wait until no thought line is on screen and no conversation is running, plus a short gap (`Config.Thoughts.QuietGap`); texts arrive at least 8 s apart. Only the instant "task done" tick skips the queue.

**The friends talk out loud.** They also react a few seconds after a scare if two of them are standing together ("WHAT was that?!" / "Kitchen. Something fell in the kitchen."), once per event, and they talk in the final act too. Friends in the house don't text each other — they speak, in the same dialogue box as the delivery man but in green, with no choices and without hiding the touch controls (`Story.Banter`, `Dialogue.say`). Each scene is cast from players standing together (Jamie takes the "Host" lines); with fewer than two people together it waits, and it never plays solo.

**Nobody left behind (v122).** The v116-121 logs: 35 new players who landed alone left within 30 s; 30 of them had other people in the lobby when their circle sent them (22 saw one of those teleport within 5 minutes), and 28 of the 30 who played again landed in a group: they'd been split from the others by the countdown and went back for them. New players alone in the lobby stayed and played (29 of 40). So when a short group goes to a fresh house, the lobby puts who's still there in the teleport data (`Behind`, `BehindNames`: two names, friends first) and tells them "<name> just went into a house with room for you. Press FIND PLAYERS: you'll land with them" (not those already in a group circle: they're matched anyway). In the house the line reads "Waiting for Sam and Jo..." for the first two minutes, the 7 s notice says "Sam and Jo are still in the lobby. When they press PLAY they land right here, in this house", and once a lobby has claimed a place in the house (MatchService) it reads "1 player on their way..." (`OnTheirWay`). The night log keeps `Behind`; pull_stats prints how many of those lone nights someone followed into.

**Friends find each other (v124).** The v121-122 logs: 36 first-nighters left their night within 30 s of its start, and 33 of them went straight back to the lobby (30 played a night afterwards). They had queued for 2 players, and a circle's 10 s countdown sent them ahead before their friend got there: they left the house to go and find them. So every house a friend can still come into (`InviteOpen`: while late arrivals can join, PLAY SOLO nights too) lists who's in it in a MemoryStore sorted map (`FriendNights_v1`, key `f:<code>`: user ids and names). Every few seconds the lobby looks for a Roblox friend of each of its players in that list (`Match.friendHouse`, one read of the list for the whole lobby, each friendship asked once with `IsFriendsWith`): if there's one, a small card at the top says "👥 Sam is in a house · JOIN ▶" (client `Social`, player attribute `FriendHouse`), and JOIN takes them straight into Sam's house as an invited player (out of any circle). The lobby also leaves word for that house (`c:<code>`): the people in it read "Bo is in the lobby: they can join you..." on the HUD, then "Bo is on the way..." once JOIN is pressed, and get one notice ("Bo is in the lobby and can join you right here. Wait for them."). The lobby log counts `FriendSeen` and `FriendJoin` (pull_stats).

**Others can join your night.** A night that started short (a group circle that left with fewer players than it was for) shows a slim line at the top while late arrivals can still come in: "Others can join your night · 1/4" (`MatchService` sets `OpenNight`; v87 logs: alone in such a night, 23 of 52 players left within 45 s, while another group teleported within a minute half of the time).

### Monetization (v89)
- **Taser** (the old pepper-spray pass, 49 R$): 3 shots a night (`Config.Taser`), fired where the camera looks (T, a left click, R2 or the TASER button), with a little aim assist (9°) up to 45 studs. A hit: stunned 4 s, then every one of his speeds at 55% for 14 s (`Intruder` tune() while `SlowUntil`). Everyone sees the blue bolt (Remotes.Zap) and the yellow-and-black taser in your right hand while it has shots.
- **VIP** (99 R$): +50% night coins, a ★ VIP tag (lobby and chat), every flashlight colour (Gold too), Marathon, endless battery. **Supporter** now also +20% coins; **Marathon** regains breath twice as fast; **Long-life battery** never runs out; **Head start** adds a can of pepper spray.
- **Become him** (developer product, 50 R$, bought again every night; `MonsterService`, client `Monster`): co-op only (2+ survivors). A small 😈 BECOME HIM button under the inventory while it's on sale. Bought before the blackout, you become him when the hunt starts; during the hunt, at once. Your character is parked out of sight; your controls steer him through the puppet (a little under a survivor's walk), LUNGE (Shift / button: 17 for 1.4 s, every 9 s), SEARCH (E / button: the hiding spot in front of you; whoever's inside gets the heartbeat minigame). Anyone in the open you touch is caught (6 s cooldown). Every survivor noise shows as a red ping. A taser or spray stuns you. Survivors are told "X has become HIM". Your card says YOU WERE HIM. If it can't happen (someone else already is, you're out), it's saved as a free credit for another night. The secret ending is off on such a night.

### Monetization (v92: the owner had 300 of the 1,000 R$ needed to publish for all ages)
- **Rocket Launcher** (game pass 2039534472, 99 R$): 2 rockets every night (`Config.Rocket`), fired where the camera looks (R, L2 or the ROCKET button; 2.5 s reload). An olive tube with a red warhead in your hand (it takes the taser's place there). The rocket flies at 120 studs/s with a smoke trail (Remotes.Rocket) and goes off where it hits: a Roblox Explosion that never hurts or moves anyone (BlastPressure 0). Within 12 studs of him: knocked flat for 7 s (a taser is 4), then slowed to 55% for 20 s while he limps away (Stunned with Rocket → retreat). Only during the hunt (not a glimpse before it). A miss is a 90-stud noise: he comes to see. Bought mid-night, its rockets come at once.
- **Rocket (tonight)** (developer product 3718739690, 25 R$): one rocket for this night. A small 🚀 ROCKET R$ 25 button under the inventory during the hunt for anyone without a rocket in hand (client `Offers`). Bought where it can't be used, it's saved (RocketCredits) and comes with the next night. When anyone hits him with a rocket, everyone sees "X knocked him flat with a ROCKET LAUNCHER!" and the button pulses.
- **Pick your role** 15 → 25 R$ (roles now start with items); **VIP** now includes it.
- **Sales log**: every pass and product sold is counted per UTC day in `Sales_v1` (`pull_stats.py` prints it), and each player's owned passes go in the night log (`Pass`). Before this there was no way to see what sold except Creator Hub.
- **Admin SHOP tab** (owner only): every pass on/off for yourself (this server, not saved), the paid gear (rocket, taser, spray, energy drinks, firecrackers), become him (or stop), a saved rocket or revive.

### Monetization (v98: 291 R$ in three days, falling; nothing showed how often anything was offered)
- **The funnel**: every purchase window that closes, bought or not, counts as `Ask:<key>` on the day's `Sales_v1` row and goes in the night log (`Ask`, "Revive+" / "Revive-"). `pull_stats.py` prints "bought / asked" per product. Read it before changing a price or an offer.
- **Starter Pack** (developer product, `Config.Shop.Starter`, 19 R$, once per player): 500 coins, a rocket for the next night (RocketCredits) and a revive (ReviveCredits), worth 60 R$ bought apart. Saved as `Owned.StarterPack` in Economy_v1, in the same write as its coins and receipt; `StarterOffer` is on until then. Shown at the top of the SHOP's passes and as a small gold button on every result card. Live since v110 (product 3721088307). (v124: the window that opened by itself in the lobby is gone, 0 bought of 197 auto windows; it opens by itself only on the result card now.) The result card also offers the **2x Coins** pass (39 R$) to anyone without it, at most two offers per card. The one-night rocket went 25 → 15 R$ in v110 (0 of 10 at 25).
  **v120** (the owner: "put the starter pack on the side and prompt them to buy it"; it had been opened 4 times in a week, 0 sold): client `Starter` puts it on the side (a ⭐ STARTER icon at the top of the lobby dock; a small gold button in the house's left column before the hunt) and opens its purchase window by itself, once a visit, at two calm moments: in the lobby when someone with a finished night steps into a circle, and 2.5 s into a result card (not one offering a revive). It waits until no finger or mouse button is down and nothing was pressed for 1.2 s (gives up after 8 s): a tap meant for the game must never land on Buy. Those windows are logged again as `Ask:StarterAuto` / `StarterAuto` (0 R$) in Sales_v1 (ShopService), so pull_stats shows the auto prompt's own bought / asked.
- **BE HIM NEXT NIGHT**: a small red button on the result card when a group stays for another night. It buys Become him now (the night being over, it's saved as a free credit) and the client uses it as soon as the next night opens it (it asks on every change until the server says MonsterPending); with a saved one it's free.
- **STOP HIM**: while he chases or charges within 70 studs of you, the 🚀 ROCKET button flashes and says STOP HIM.

### Monetization (v108: about 8 of 2,714 players owned any pass)
The passes were priced like a big game's (25-99 R$) and opened rarely; most players have a small balance. Now a ladder: **impulse tier** 10-19 R$ (Supporter 10, Pick your role / Marathon / Long-life battery / Flashlight colours 15, Head start 19), **mid tier** 29-49 (Silent Steps 29, Taser 39, 2x Coins 39, Night Vision 49), **anchors** (Rocket Launcher 79 under VIP 99, so VIP reads as the deal; Admin panel 249). Become Him (dev product) 50 → 25 R$ (opened 49 times, bought 0). Three new passes:
- **Night Vision** (2045276660, 49 R$): goggles in the hotbar every night (ToolService `NightVision`, no count). Click: a green view of the dark (client `NightVision`: a ColorCorrection grade + a local light only you see) while the night's charge lasts, `Config.NightVision.Seconds` = 60 a night, on and off as you like (`NVLeft`, drained in PlayerState, shown on the held line: "NIGHT VISION · 42 S"); putting them away turns them off. Offered for the first minute after the power goes out (👁 NIGHT VISION button in the left column, Offers) to anyone without it; bought mid-night, the goggles come at once.
- **2x Coins** (2045798689, 39 R$): the night's whole pay again, its own "2x Coins" line on the card (after every other bonus, so it stacks with VIP / Supporter).
- **Silent Steps** (2044448668, 29 R$): footsteps carry half as far (`PlayerState.stepRadius`) and you hold your breath 50% longer in a hiding spot (`Hiding` breathMax).
Icons: `marketing/passes/make_v108.py`. Read `pull_stats.py`'s bought / asked before the next price change.

### NIGHTMARE mode (v103)
A third choice in the vote, for people who know the house (locked until you've finished a night; the server ignores a vote from anyone who hasn't). It's a Hard night (every Hard rule: batteries, police, heartbeat, last chance) with `Config.Difficulty.Nightmare.Intruder` laid over Hard's settings: walk 9, patrol 10, charge 14.5, chase 15, lunge 16, cap 16.5 (you sprint at 17: you still get away running, for as long as your stamina lasts), sharper sight (36 lit / 14 dark / 50 at your beam), he feels you 1.5 s late, 5 s of grace after you leave a hiding spot, opens the right spot 90% of the time, three checks per search, ambushes more, short breaks. **Caught once and you're dead**: no boiler room, no struggling free (the revive offer is right there). The night pays **2x coins** (instead of Hard's 1.5x), surviving it earns the title **Nightmare Survivor** and the **Nightmare** badge. The vote's most votes win; a tie goes to the easier mode. Workspace `Difficulty` = "Hard" plus `Nightmare` = true (the HUD's act line says NIGHTMARE; the night log's Diff says "Nightmare").

### The revive offer (v103)
Dead, the revive is the first thing under the headline on your card: a big green pulsing "⟳ REVIVE · 10 R$" (or USE REVIVE with a saved one), with why it matters right now ("Your friends are still in there. Get back in and help them." in co-op, "Back on your feet, far from him. The night goes on." for the last one standing, with the night's countdown under it). Before, it sat at the bottom under the coin breakdown, off the screen on a phone: 2 of 74 deaths bought one.

### Repeat nights
Every night has the full build-up (a shorter one for repeat groups, `Config.VeteranPace`, is off: the owner found a 7-minute night too fast).

**A different first act** (`Director/NightPlan`, v84). Anyone's first night gets the chores the act was tuned around (pizza, popcorn, the upstairs windows). Every other night keeps the pizza (the delivery man is the act's story) and draws two of four chores: **popcorn**, **the upstairs windows**, **get the fire going** (it went out before anyone arrived: firewood from the pile in the garage, into the fireplace and light it) and **movie night** (the remote is in the couch, then channel 4), never the same two as the server's last night, so at least one chore is new every time and all six pairs come round. A fire nobody lit is lit when Act II starts (it's the living room's light in the blackout). Each night's set is logged (`NightLog_v1.Plan`, e.g. "Fire+Movie"). (Logs, v81: 12 of 60 players who pressed ANOTHER NIGHT left within two minutes of the same chores again.)

**Skip to the blackout.** On the CHOOSE MODE screen such a group also gets a toggle, **⏩ SKIP TO THE BLACKOUT** (with the count, e.g. 1 / 2): if more than half of them want it, the night starts straight at Act III (no first chapter card, intro thoughts or solo texts; the truth log says you skipped ahead) and the power goes 8 s later. The result shows "Skipping to the blackout." (The logs showed a whole group of returning players leaving 40 s into a night they'd already played.)

### Act I — "Friday Night" (4–7 min)
*Social and cozy, with something slightly off.*
- Only three short objectives (`Story.Tasks`) — this is a horror game, not a chore list (repeat nights swap two of them, see Repeat nights):
  - **Order pizza:** find the menu on the fridge → call Tony's on the kitchen phone.
  - **Make popcorn:** take a bag from the kitchen cupboard → microwave it.
  - **Close the upstairs windows:** guest room, Lily's room (a storm is coming).
  - (repeat nights) **Get the fire going:** firewood from the garage → into the fireplace and light it.
  - (repeat nights) **Movie night:** the remote in the couch → channel 4.
- **A warm, cozy house.** The night starts as a good night in: the fire is already burning (it's also the light that stays on when the power dies), lamps glow amber, wall sconces light the hall and the TV wall, fairy lights hang along the mantel and in Jamie's and Lily's rooms, strips glow under the kitchen cabinets, candles flicker on the mantel, coffee table, dining table and dresser, knitted throws hang over the sofas and chairs and lie folded on the beds, mugs of cocoa steam next to plates of cookies, baskets of blankets sit by the fire and the den sofa, and family photos climb the stairs. Indoors (ground floor and upstairs, power on) the picture shifts warm and golden and a soft licensed piano track ("Solo Piano - Gentle Rain", APM) plays through the first act. It fades when the pizza car's headlights come up the street. Outside, the basement and the attic stay cold and blue, and when the breaker goes, the warmth drains out of everything.
- **Outside:** it's November: pumpkins on the porch steps and by the columns, pots of rust and gold mums, fallen leaves over the lawns, woodsmoke drifting off the chimney (the fire is lit), puddles on the drive, and rain splashing on the ground around you.
- **First visits:** the first time someone walks into a room in Act I they think a line about it (Jamie knows the house; the friends see it for the first time).
- Things you *can* do but don't have to: put on the TV (the remote is in the couch, or press the button on the set), set the popcorn on the coffee table.
- **Jump scare:** while the windows are still open, the draft slams an upstairs door (loud bang, lightning, screen shake).
- The top-right **OBJECTIVE** panel shows the current task and step; a bobbing **"!"** marks where each step happens (yellow and large for the current task), with the distance. The journal lists every step.
- Clues planted: the unlocked back door, the warm mug, Mom's note on the fridge ("don't use the garage keypad, it's acting up"), the attic hatch that is "stuck".
- Phone texts from Mom and Dad over Wi-Fi; the friends argue about the movie and the pizza out loud.
- **The delivery.** A few seconds after the three tasks are done (or when the act runs out of time) a little Tony's Pizza car pulls up in the rain. The delivery man walks up and rings the bell, and a new objective appears: **Answer the door**. He is a Roblox avatar: Roblox's Man Face head, short brown hair, a red pizza-place visor (UGC, Russ UGC) and a bright red shirt with a TONY'S patch, dark jeans. He carries the two pizza boxes flat in both hands and hands them over at the end. The strangeness is in how he acts: he stands too still with his head a little lowered, walks with a slow, stiff stride (procedural hips and knees so his arms stay on the boxes), his head bobs as he talks, and it follows whoever answers and slowly tilts (`Director/Delivery`; a part-built stand-in, `Kit.deliveryMan`, is used if the avatar can't load).
- **Dialogue with choices.** Whoever answers talks to him in a dialogue box (`Services/DialogueService`, `client/Controllers/Dialogue`, script in `Story.Dialogue.Pizza`). Three times the player picks one of two lines to say ("You're not the usual guy." / "What's that supposed to mean?" / "No. My dad's upstairs."); everyone else reads along. He says Creek Road is going under and he's the last one getting through — the house is now cut off — and tells you to keep every door locked, "even the ones you don't use." Then he backs down the steps, still smiling, and drives away; the pizza ends up on the dining table. If nobody answers he knocks (15 s), rings again (32 s), and after 50 s leaves the boxes on the porch.
- He is a red herring: the truth log reveals he was Tony's nephew on his last run, and the real stranger was above your heads the whole time.
- Act II starts as soon as he turns to go (v91: the walk back to his car and the drive off were 78 s of nothing, the longest wait of the night, and a run of act I quits sat right there); the house stays quiet until his car has gone.

### Act II — "Small Things" (5–8 min)
*Did you hear that?*
The Director plays low-intensity events. Each one needs conditions to be met, for example "every player is on the ground floor", "one player is alone near a window" or "nobody can see this door".
- Objective: **Lock up for the night** (back door, garage side door). After the footsteps upstairs, a second one appears: **Check upstairs** — walk up to the attic hatch.
- Footsteps upstairs, a door left ajar, the attic cord swinging, the lasagna gone, the wet shower, a silent phone call, Biscuit barking, the emergency alert on TV, the storm flickering the lights.
- **Loud, sudden noises** (each with a real cause in the truth log, each shakes the screen and costs nerve): a plate **smashes** in the empty kitchen (the shards stay on the floor), a heavy **thud in the ceiling** right above an upstairs player (dust rains down), someone **bangs on the window** next to a lone player, a door handle is **yanked** hard, a chair **crashes over** in an empty room.
- **The Window.** A lone player near a ground-floor window sees Curtis outside, lit for a moment by lightning. Nobody else sees it.
- Texts: Mrs. Okafor asks whether "your dad's friend" is still staying with them, because she saw a man at the side door on Tuesday.
- **Mom and the news.** A few seconds after the doors are locked, Mom texts: *turn on channel 7*, a man has been living inside houses in Hollis Creek. You **text back** from your phone (two reply choices; the phone shows the whole conversation as chat bubbles). A new objective appears: **Watch the news** (turn on the TV → channel 7 → watch the report). Sitting through ~8 s of the report in front of the screen completes it; your character reacts, the truth log notes it, and later Mom asks if you saw it (another reply). Act II can't end until the news has been watched (or a hard time limit passes). **One thing at a time** (`Config.Director.BeatSpacing`, `AfterNews`, `AfterScare`): a scripted scare waits until the last one is 35 s back, never fires while Mom is texting, and the TV's emergency alert never cuts in while someone's meant to be watching the news (it comes after). Mom's texts start once the house is locked *and* nothing else is going on (no scare in the last 15 s, nobody still meant to be checking upstairs; partway through the act at the latest). The lights go no sooner than 40 s after the news was watched and 30 s after the last scare. **Then bed**: 8 s after the news, "Get ready for bed: brush your teeth in the upstairs bathroom" (a hold prompt at the sink); brushing, your phone notices one bar of signal by that window ("Nowhere else in the house gets any"), and the lights go 12 s later (act II still runs at least 150 s, so its scares have room). Everyone is upstairs, by the 911 window, when the blackout comes. (Logs, v77: the last act II task to the blackout was a median 149 s of nothing to do, and players quit in it: "News", "Door" and "Investigate" were the last steps before most early quits.) (A version that rushed the remaining scares 12 s apart once the tasks were done made the whole night 7 minutes, with "check upstairs", Mom's texts and the emergency alert all at once and the blackout straight after: the owner found it far too fast.)
- **The TV.** Every channel is a real broadcast on the screen: 7 News (BREAKING NEWS bar, suspect silhouette "MALE · 40s · 6'4\"", scrolling ticker, live clock), 11 Weather (radar, FLASH FLOOD WARNING), Ch 4's 1958 black-and-white film with subtitles, Ch 12 colour bars and NO SIGNAL, and the red Emergency Alert screen. The prompt names the channel you're on.

### Act III — "Someone Else" (6–9 min)
*This isn't the storm.*
- **The power dies**, and it's the main breaker, not the storm. Wi-Fi goes with it, so no more texts.
- **The landline is dead.** The car keys are gone. The attic hatch now opens.
- Curtis is now physically in the house. He **lurks**: he moves only while unobserved, watches from doorways, and walks away when someone spots him. Players get glimpses at the end of a hall or in a doorway. He does not attack yet.
- **Objectives arrive with the blackout** (before it, the act shows none): every way out is open from that moment, the quickest first. **Call 911** is the main goal: "Call from the upstairs bathroom window (one bar of signal), or fix the phone line outside". A standard **Call 911** prompt sits right by the bathroom window (only where the bar is, only while a call can be made): press it and stay put for the call. **Normal: a whispered 10 s call** (a 16-stud "Voice" noise every 3 s); **Hard: 15 s at full voice** (30 studs every 2 s, the old version). (Logs, v77: 36% of nights that reached the blackout never got help called, and the upstairs bathroom was one of his top capture spots: standing at the window, talking loud enough for him to charge every 2 s.) **If nobody gets help out**, 60 s into the last act Mrs. Okafor next door sees the van and calls the police herself (they come 60 s later; ending Sirens), so no night drags on (some ran past 20 minutes until everyone left); act III is 4.5–5 min (v117; was 6–7, up to 9 before). **The moment the call goes through he screams and charges the caller** (`Intruder.onHelpCalled`): the caller gets an urgent thought, "He heard that. He's coming. HIDE. NOW." with how to hide on their device, and on Normal **10 s where he can't grab them** (`Help.CallerGrace`; Hard 0), enough to get behind the shower curtain two steps away; while that lasts he charges at the call but **doesn't go straight to the caller's hiding spot** (he searches around). (v81 logs: most of the 42 captures in the upstairs bathroom came 3–12 s after the call ended, the caller still standing at the window. v87: 29 of 50 captures came within 25 s of a call, there: he arrived as the 6 s ran out and went straight to the shower they'd hidden in, and the heartbeat did the rest.) Optional alongside it: Mrs. Okafor's, the car, the attic, the power (flashlight → the **breaker puzzle** at the panel). The act's thoughts come the moment the lights go (they used to start under the cutscene, "the power's out" with the lights still on): whoever is at the bathroom window (most nights: brushing their teeth) gets one line, "Those footsteps... the man from the news is IN the house. One bar, right here: call 911. NOW.", before the first-timers' tips card; everyone else is told where the bar is. **The police take 100 s** (`Help.PhoneResponse`; v117: 120; v91's 200 was "too long", the owner; Hard ×1.25). **Why 911** (v94; the owner: "it seems we are just randomly calling the police when the electricity goes out"): a second after the lights die, a door slams at whichever outside door is farthest from everyone, and heavy footsteps cross the floor ("[Heavy footsteps. Someone is walking around downstairs]"); then the thought ties it to the news: "Someone switched the power off. And those footsteps... the man from the news. He's IN the house." / "Call 911!"; the objective reads "Call 911: he's in the house". Less waiting before it: bedtime comes 4 s after the news (was 8), the lights go 5 s after brushing (was 12) and 5 s after the chapter card (was 8). (Before, Act III only offered the four-step landline repair: find tape in a random drawer while he hunts you. Half the players who reached the blackout left before the night ended.)
- Environmental story: an open hatch in the garage ceiling with a stepladder under it, muddy size-12 prints, the contractor invoice in the office (Host key), Lily's drawing of "the ceiling man".
- **Discovery.** When someone reads Curtis's notebook in the attic nest, Act IV starts at once. Otherwise it starts when the act times out.

### Act IV — "The Guest" (until an ending, ~15–20 min)
*He knows you know.*
The intruder **hunts**. Objectives change to escape and survival:
- **Call 911.** Either splice the cut line at the junction box outside (electrical tape, then the **wires puzzle**) and use the landline, or find the one flickering bar of cell signal at the upstairs bathroom window and hold a 15-second call. Talking makes noise.
- **Reach Mrs. Okafor's house.** Knock, then survive 20 seconds on her porch in the rain until she opens the door.
- **Night length (v117,** the owner: "I want the whole game to take on average 10 mins and down to 7 mins"; logs on v104-111: full nights 11.5 min on average, median 11, 90th percentile 15): acts Evening 2-4 min (was 2.5-5), SmallThings 3-4.5 (was 4-6; bedtime from 120 s, was 150; AfterNews 22 s, AfterScare 22 s), SomeoneElse 4.5-5 (was 6-7); the police 100 s, Mrs. Okafor calls 60 s into the last act and they come 60 s later; event gaps 25-45 s / 25-42 s. **No night ends before 7:00** (`Config.MinNight` 420): the police ETA is held to it, the car and next door only open once you'd be out after it (except skip-to-the-blackout nights).
- **No quick exits (v116,** a player: "way too short, I escaped in 3 mins"): the car and her door only work once the hunt has run 90 s (`Help.ExitsAfter`; 120 s in v116, about as long as the 911 call + the police). Before that the car cranks, floods and dies ("Give it a minute") and nobody answers her door ("She's asleep. Knock again in a minute"); both are loud and he comes to see. (Logs: escapes 3-48 s after the blackout: car keys taken from the hook in act I were kept, and her door answered from the first second.)
- **Escape in the car.** The car keys are in the attic nest (or the spare set is in dad's locked office). The garage door needs power, or the loud manual release.
- **Lock him in the basement.** Lure him down and lock the basement door (house keys or the basement key from the mudroom). This buys time and changes the ending.
- **Free your friends.** Anyone captured is zip-tied in the boiler room. Friends can free them with a 5-second hold, faster with the multitool or scissors. A captive can struggle free alone, but slowly and loudly.

When help has been called, a police timer starts (150 s by phone, 120 s via neighbor, 60 s via car). Curtis panics: for about a minute he goes looking for the caller, then he tries to leave the house.

**Hard cap:** at 60 real minutes, "Dawn" ends the session. Another neighbor reported the van, and the police arrive anyway.

### Endings
| Ending | Condition |
|---|---|
| **Sirens** | The police arrive with at least one player alive (free or zip-tied). Curtis is arrested near his van. |
| **Locked In** | The police arrive while Curtis is trapped in the basement. He is arrested in the house. |
| **Taillights** | Players drove out and brought help. |
| **Next Door** | Mrs. Okafor made the call. |
| **Gone Quiet** (bad) | Every player still in the house was captured before help was called. |
| **He Got Away** (bad) | Help was called, but everyone was taken before it arrived: all dead, or all zip-tied with nobody breaking free in the 45 s last chance. Ends at once; the police timer doesn't run out on an empty house. |
| **Dawn** | The session hit the 60-minute cap. |
| **Not Your Family** (secret) | Everyone was zip-tied at the same time (2+ players)... and at least one of you got out of the burrow under the house. See *The secret ending: Down Here*. |
| **Forever Family** (bad, secret) | Same, but nobody got out before bedtime (or before he had everyone back at the table). |

Paintings are real public-domain artworks: free Creator Store decals (`World/Art`), loaded onto the canvases at runtime by `World/Props`. Wall spans with furniture or fixtures in front are listed in `Layout.NoArt`.

Every ending plays a short letterboxed cutscene for that ending (the car's taillights going down the road, the police at the van, dawn over the house...) with one line of what happened (`Story.Endings[kind].Short`), skippable with SKIP. Then a simple result card: **YOU SURVIVED / YOU ESCAPED / YOU DIED / YOU WERE TAKEN**, the ending's name, that one line, on a win in your first 5 nights a small "Liked tonight? A 👍 on the game page helps a lot." (20 votes, 45%: happy players rarely vote unless asked), and if he killed you **a TIP: how he got you and how not to next time** (like DOORS' guiding light; `Story.DeathTips`: caught in the open, pulled out of a hiding spot, or right after the 911 call), a NEW ENDING tag when it's your first time, the **coins** you earned (counting up, with the reasons and your new balance), and **ANOTHER NIGHT** / LOBBY. ANOTHER NIGHT keeps you in this server: everyone who presses it plays the next night together in a fresh house ("Sam wants another night (1/3)"); once everyone has chosen, it starts at once. **When the countdown ends (35 s, "Next night in 35s · LOBBY to leave"), everyone still there plays the next night together**; only LOBBY takes you back. (It used to send whoever hadn't pressed anything to the lobby: half the players never touched the card, and most of them left the game from the lobby.) Out early (escaped or dead, friends still inside), your own card already has **ANOTHER NIGHT** and LOBBY under SPECTATE: say yes there and the ending card shows WAITING FOR FRIENDS. (In the logs, players who died almost always left alone for the lobby, and the group was gone.) LOBBY says GOING TO THE LOBBY... the moment it's tapped (the teleport takes a few seconds; people tapped it six times).

**Chat tags** (client `ChatTags`, `TextChatService.OnIncomingMessage`): in the chat, a player's name carries ★ (supporter) and their equipped title in its colour, e.g. ★ [Attic Explorer] Sam, in the lobby and the house.

**Player list** (Roblox's own, top right in the lobby; `StatsService` leaderstats): each player's **Level** and **Survived** (nights survived), kept up to date. The owner has none (off every board). The house hides the list, as before.

Out early: escaping in the car or next door, or dying, while friends are still inside gives you your own card straight away (Remotes.Result) with a SPECTATE button. Solo, an escape or death ends the night on the spot. Escaped players wait at Mrs. Okafor's (frozen, out of sight) and watch their friends from there: the spectate camera follows anyone still in the house, including friends tied up at the dinner table. (They used to be left standing in a bare room inside her house.)

### The secret ending: Down Here (`FinaleService`, `World/Burrow`, client `Finale`)
If **every** player in a 2+ player night is zip-tied at the same moment (in Act III or IV, nobody escaped), the bad ending doesn't come. The screen goes black and everyone wakes up **under the house**: the burrow Curtis has dug beneath the basement, 30 studs down. It's a 10–15 minute act of its own (the police and dawn wait while it runs).

**1. Dinner (5½ min to bedtime).** Everyone is zip-tied to a chair at a long table set with place cards ("Jamie", "Riley"...), a chalkboard of "family rules" and a wall of stolen photos. He calls himself the dad. Each player's chair: struggle (tap/press) only while **his back is turned** (he's at the stove, 6–9 s). A creak warns that he's **turning around** (1.1 s), then he **watches** the table for 3½–5½ s. Struggling while he watches is a **strike**: a line from him, the tie tightens (a quarter of the struggle undone; Hard: half) and bedtime comes 20 s sooner (Hard: 30 s). On Normal the first strike of the night is only a warning (no time lost), and the first 0.8 s after he turns round don't count (Hard: 0.3 s): a press that late is a reaction (v97: 13 of 35 secret endings had ended in Forever Family, many inside 60-80 s, about 9 strikes each, and 12 more were abandoned about 100 s in). Struggling takes about 83 presses (1.2% each; was 0.8%). Sometimes the creak comes and he doesn't turn (a fake-out). Free players must stay by their chair while he watches, or that's a strike too (Normal: pushed back to the chair; Hard: tied up again); while his back is turned they can sneak to a friend and cut them loose (2½ s hold). When everyone is free, he unbolts the dining-room door, says "Dessert" and climbs the ladder up into the house: he is really gone (off the map) for 75 s (Hard: 56 s), and the card counts down until he comes back.

**2. The tunnels (11 min to bedtime).** Dirt corridors join the dining room, a nursery, his room, a pantry and the cellar. Every doorway has a plank sign over it (PANTRY, NURSERY, HIS ROOM, STORM CELLAR, DINING ROOM) and each junction has a signpost with an arrow-shaped board per way out. The task names the rooms ("Read his 3 notes for the lock code: PANTRY, NURSERY, HIS ROOM"), each note has a marker until someone reads it and glows a little, and the card shows the code tiles and which notes are left. After the dessert break he comes back down the dining-room ladder (a hatch creak, a warning) and patrols them with his own senses (sight cone of 110°, 22 studs, 34 if your flashlight is on; he always sees you within 3½ studs; he hears noises at 80% range and investigates, never twice the same spot). Hide behind a blanket and crouch: four **blanket nooks** across room corners and seven **alcoves** dug into the tunnel walls (3 wide, 3 deep, a blanket across the opening that blocks his view). He only finds you if he walks right up to it. If he catches you, you're back at the table, tied, and only a friend can cut you loose (3 s). Three **notes** give the cellar's **4-digit lock code** (pantry: the first digit, nursery: the second, his room: the last two) and a piece of who he is. Everyone is told who read which note and the code so far; when it's complete: "Go to the STORM CELLAR (north tunnel) and type it on the keypad". The keypad screen shows the code from the notes too. In the last 70 s it's **bedtime**: he stops patrolling and hunts at a run (still slower than you walk).

**3. Out.** Type the code at the cellar keypad (a wrong code buzzes and he hears it). Bar the cellar door behind you (each plank holds him ~18 s while he bangs on it), push the hatch up (4 loud pushes) and climb the ladder out to the lawn grate. Once nobody is left loose below (everyone either out or tied back at the table), or at bedtime: if **anyone** got out, **Not Your Family** (they bring help); if nobody did, **Forever Family**. Bedtime at the dinner table is always Forever Family. Each has its own cameras and badge, the secret one pays +150 coins and gives the title "Not Your Family".

A grate on the lawn has a prompt with a hint, so people who never saw the ending wonder what's under it.

**The bar** (client `Finale`, top centre) is one slim line: a coloured dot and where he is (HIS BACK IS TURNED / HE'S TURNING / HE'S WATCHING · DON'T MOVE; later HE'S UPSTAIRS · 0:52 / HE'S IN THE TUNNELS / HE'S HUNTING YOU), the lock code so far (CODE 4 _ _ _), and bedtime, free players, strikes, the hatch. A short line of what to do appears under it only when it matters (at the table, or tied back up); in the tunnels the objective panel says where to go. The edges of the screen breathe red while he watches the table. No music plays in the finale (no stings when he turns, no music box).

### Halloween 2026 (`HalloweenService`, `Economy.Halloween`, until 2 Nov 12:00 UTC)
Halloween is when Roblox horror gets searched most, and traffic had fallen to ~5 visits an hour between reels. During the event:
- **Candy hunt:** 5 wrapped candies (orange, foil ends, a faint glow so they can be found in the dark) at random spots each night, at least 12 studs apart, picked from `Layout.CandySpots` (24 floor/rug/table/hearth/bed/desk spots computed from the world dump with nothing in the way, at most 5 studs above the floor, checked in renders). "Take Candy" prompt; "🍬 Candy! 12 in all · Candy Corn at 15 · 3 more in the house". Surviving the night adds 2. Told once, 40 s into the night.
- **Saved candy** (`Economy_v1` field `Candy`, added through the pending delta like coins) unlocks limited cosmetics at 5 / 15 / 30: the **Pumpkin** flashlight colour, the **Candy Corn** trail and the title **Trick or Treat** (earned in the game, never in crates). After the event they show "Halloween 2026 event" and can't be earned. Reaching 5 also gives the free **Halloween 2026** badge.
- **Jack-o'-lanterns:** the big porch pumpkins are carved (triangle eyes and nose, a grin, glowing Neon, a candle PointLight; `Kit.jackFace`), two more light the front walk, and the lobby's big pumpkins grin at the queue circles. Carved pumpkins keep the Kit shape (`PropKey = "JackOLantern"`, so the Creator Store pumpkin swap skips them).
- **Where you see it:** a small orange line under PLAY in the lobby ("🎃 HALLOWEEN · 🍬 7 · Candy Corn at 15"), the candy line on the result card, progress on locked Locker rows, and an admin COINS-tab candy button. Logged as `Candy` events.
- **For the owner:** `marketing/attic/icon_halloween_512.png` (the icon with a HALLOWEEN ribbon and a jack-o'-lantern) and the title "someone lives in our attic. [🎃 HALLOWEEN]" until 2 Nov.

### Coins (`EconomyService`, `shared/Economy`, client `Store`, `Locker`, `Rewards`)
Every player has a coin balance (DataStore `Economy_v1`; 100 welcome coins). Saves are merges: pending changes are added onto whatever another server saved, owned cosmetics are a union, and Robux receipts are recorded in the same document, so a coin pack pays exactly once.

**Earning, per night** (shown on the result card): 20 for playing, 1 per minute you lasted, 40 for surviving, 15 per friend you freed, 50 for an ending you hadn't seen, 150 for the secret ending. Hard nights ×1.5; the Lucky charm ×1.5.

**Night streak:** start another night within 15 minutes of the last one ending and it pays more: the 2nd night in a row +25%, the 3rd and on +50% (a "Night streak ×N" line on the card). Saved with the coins (merged: the latest night wins). The result card says "Play another night in the next 15 min: +25% coins" under ANOTHER NIGHT, and the lobby shows "NIGHT STREAK +25% coins · 12:31" under the play buttons while it's alive.

**Daily reward:** a 7-day streak (25, 40, 60, 80, 100, 130, 200 coins, plus an Attic Crate on day 7). Missing a day starts it over. The panel opens by itself when you join with a reward waiting (players who have finished a night). **It also comes with the night:** finishing a night (2+ min) claims today's reward if it's still waiting ("Daily reward, day 1" on the card), so everyone who plays a night has a streak to keep; day 7 (the crate) is left for the lobby, where its reel plays. The card then says what tomorrow's is. (Half the players never opened the panel: it doesn't open for brand-new players.)

**Quests:** 3 a day out of 12 (survive a night, cut a friend free, hide from him, solve the electrics, read clues, play on Hard, find a new ending...), 40–120 coins each, progress shown in REWARDS.

**Store, Items tab:** one-night gear, bought in the lobby and handed to you when the next night starts (one of each kind per night): Flashlight 60, Walkie-talkie 40, Multitool 70, Pepper spray 90, Energy drink 50 (more stamina), Lucky charm 80. (No revive for coins: revives are Robux only.)

**Store, Crates tab:** Attic Crate 150 (62% common, 27% rare, 9% epic, 2% legendary) and Midnight Crate 450 (rare or better). A crate spins a reel and lands on a flashlight colour or a trail (no titles: those are earned, below). A duplicate pays back coins by rarity. Odds are printed on each crate.

**Store, Coins tab:** Robux coin packs (developer products): 250 coins for 25 R$, 650 for 49, 1,500 for 99, 4,000 for 199.

**Locker:** equip flashlight colours (invite rewards, passes, crate colours incl. the rainbow one), a title shown above your name in the lobby (and in the chat), and a lobby trail. Locked items say how to get them (crates, "Reach level 10", "Climb into the attic"); tapping a locked title does nothing (it isn't for sale).

**Titles are earned, never in crates** (`Economy.Special`, `EconomyService.achieve`: granted once, with "Title unlocked: ... (equip it in the lobby LOCKER)"). Anyone who got one from a crate before keeps it (same ids).

| Title | How |
|---|---|
| Pizza Lover | Answer the door to the pizza man |
| Attic Explorer | Climb into the attic |
| Scaredy Cat | Hide from him 5 times in one night (while he hunts) |
| Survivor | Survive a night (escape, or still standing at a good ending) |
| Night Owl | Play 3 nights in a row (night streak ×3) |
| Phrogger | Find his nest in the attic (read his notebook or polaroids) |
| The Quiet One | Survive a night without him ever seeing you |
| Legend of Alder Lane | Survive a Hard night without being caught |
| Not Your Family | The secret ending |
| Insomniac, Still Breathing, Attic Veteran, He Can't Catch Me | Levels 5, 10, 20, 30 |

**Levels.** XP is every coin earned by playing (nights, quests, daily rewards; never bought coins). Level L takes 50·L·(L−1) XP in all (level 2 at 100, 5 at 1,000, 10 at 4,500). Each level up pays 20 × level coins (level-up coins aren't XP), and some levels give more: 3 an Attic Crate, 5 the title "Insomniac", 8 an Attic Crate, 10 "Still Breathing" + a Midnight Crate, 15 a Midnight Crate, 20 "Attic Veteran" + Midnight, 25 Midnight, 30 "He Can't Catch Me" + Midnight. Rewards are paid once per level (`LevelPaid`, merged as the highest across servers); a player counted for the first time gets the titles of the levels they already have, no back pay. Shown as "LV 7" before your title over your head in the lobby, with an XP bar under the coin balance, and on the result card: the XP bar fills with the night's coins and LEVEL UP if it goes over. The card also says what tomorrow's daily reward is ("Don't break your streak!").

---

## 4. Core Mechanics

### Movement & stealth
- First-person camera, locked.
- Walk 10 · Crouch 5 (**C**) · Sprint 17 (**Shift**, uses stamina; run dry and you're winded until it's back to 35%).
- **Footstep noise is calculated on the server** from real velocity: crouch 4, walk 16, sprint 38 studs.
- Noise is heard at ~55% range through floors.

### Noise system
Everything loud emits a noise event (position, radius, kind): doors, the microwave, knocking, breaking glass, phone calls, struggling, the manual garage release. The intruder hears events inside the radius and investigates. Interactions are designed around the trade-off between noise and speed.

### Light & darkness
- Every room has a switch. Lit rooms make players visible from much farther away, but they also make Curtis cautious before Act IV.
- **Flashlight** (**F**; two in the house, in different drawers or shelves every night: one is always downstairs). Its battery drains. You see farther, and you are **visible from across the house**.
- After the breaker is flipped, only flashlights, phone screens, the fireplace, Lily's battery nightlight and lightning light the house.

### Nerve (composure)
0–100 per player. It falls when you are alone in the dark, when you see the intruder, when you hear scary events and when a friend is caught. It recovers near friends and in light (your flashlight counts). **The dark alone only takes you down to 50** (`Config.Nerve.DarkFloor`): below that it takes seeing him or having him close. (Logs, v77: 55 of the 102 players who quit alive during the hunt had nerve under 20. Alone in the dark it used to drain 0.55/s, so everyone hit 0 about three minutes into the hunt: half the screen black, a pounding heart, and panicked breathing he could hear.) The low-nerve vignette closes to 0.6 at most (it was 0.85).

Low nerve causes heavy breathing he can hear (louder when crouched or hiding), camera tremor, a darkening vignette, a faster heartbeat and faster stamina drain. (You don't hear your own breathing: the only licensed clip was a man grunting and coughing, which players heard as someone coughing and saying "hello" every few seconds.)

### Hiding
Wardrobes, closets, under beds, behind the shower curtain, under the basement stairs.
- Hiding switches to a fixed peek camera.
- Hold **Space** to hold your breath for up to 8 s. This matters when he's close.
- If Curtis **saw you hide**, he goes straight to that spot. Otherwise he checks nearby spots at random while searching. Lower nerve makes him more likely to find you.

### Capture & rescue
If Curtis grabs you, the screen fades and you wake zip-tied in the boiler room. He takes your pepper spray and car keys (the keys go back to his nest).
- **Rescue**: a friend holds the prompt for 5 s, or 2.5 s with the multitool.
- **Struggle**: mash **Space** (about 63 presses, 1.6% each: doable in the 45 s last chance on a phone). It's noisy.
- Curtis comes back regularly to check on his captives.
- **A head start once you're free.** Breaking your zip tie (or being cut loose) gives you 40 s (Hard: 20 s) in which he can't see, hear or grab you, and he forgets your trail: "Get out of the basement. Quietly." (The logs: 9 of 35 deaths came within a minute of getting free, often still in the basement.)
- **One second chance only.** Getting caught a second time is fatal: a jumpscare, then you're out of the night and **spectate** your friends (tap to switch; with nobody left, the camera watches the house from the street). Your fate on the recap reads *Didn't make it*.

### The electrics puzzles (`PuzzleService`, client `Puzzle`)
Two small hands-on puzzles, in a panel in the middle of the screen (big targets for thumbs). You stay at the box while you do them, and he can still find you there.
- **Splice the phone line** (junction box, with tape): four cut wires (three for the Tinkerer) on the left, their ends in a different order on the right. Tap a wire, then the end of the same colour; each one you join is drawn across. A wrong end **sparks** (a 22-stud noise he can hear) and you try again.
- **Reset the breakers** (the MAIN, with the power off): three of eight circuits (KITCHEN, LIVING RM, HALL, BEDROOMS, BATHS, GARAGE, BASEMENT, PORCH) have tripped. Tap them back ON (tap a good one by mistake and it goes off too), then throw the MAIN. The MAIN with anything still off just **clunks** (30-stud noise). Turning the power *off* is still one flip.
- The server deals each puzzle and checks the answer (the breaker taps are replayed in order). Walking more than 10 studs away, hiding, or being caught closes it; slips are limited to one noise every 0.6 s.

### The intruder AI (`src/server/Intruder`)
**The Figure brain** (`Config.Intruder.Brain = "Figure"`, the default; modelled on the Figure in DOORS). He hunts by **sound**, not by a sixth sense:
- **Patrol**: room to room between nav nodes (weighted to the floors players are on), stopping to listen; now and then he stops at a hiding spot and listens.
- **Investigate**: a quiet noise (a door, a lock, the microwave, a tied-up friend struggling, at most once a minute) makes him growl and walk over, then pace around where it came from before going back to his patrol.
- **Charge**: a loud one (anyone walking within 16 studs or running within 38, glass, a slam, a phone call, someone being cut free) makes him roar and go for it (9 studs/s, 9.6 on Hard), re-aiming at every new footstep; then he thrashes about where it was. Anyone he runs into, he grabs. Louder (its reach minus its distance) beats quieter. **Crouching is silent** (4 studs).
- **Inspect + heartbeat minigame**: hide near him (or let him walk right past you without holding your breath) and he stops at your hiding spot, swaying, listening, for 7 to 10 s, ignoring everything else. Half-hearts fly in from the left and right; press that side as each reaches the heart (the big LEFT/RIGHT buttons on every device, Q/E, A/D, arrows, LB/RB or the d-pad). Three misses (two on Hard, beats faster and a tighter window) and he rips the door open. The heart shows 2.4 s before the first half arrives (v91; it was 1.4 s, barely time to read it: v88-90 Normal still passed only 28 of 60), he listens 7-10 s (was 6-9), and the last half lands at least 1.2 s before he decides, so it counts (unanswered, it's a miss: doing nothing always fails). Each beat counts if pressed within 0.42 s (0.22 on Hard); the halves take 1.3 s to fly in, about one every 1.25 s (Hard: 0.9 s, every 0.8 s). (v81: Normal still failed 34 times in 61, so it got wider and slower again. v87: 35 of 50 failed on Normal; PC players only had Q/E named and no buttons, so the buttons show everywhere now, and on Normal the first wrong-side press on a beat is forgiven: the other side in time still counts. Doing nothing still fails; more misses allowed would have let a player who pressed nothing outlast his 6 s listen.) Step out while he's there and he has you. The server deals the beats and counts misses; unanswered beats are misses. When he walks off without hearing you, it's a **pass** ("He's moving away...", and the heartbeat quest counts it). (The first day of logs had 0 passes in 22: he walked off a moment before the session's own end and every success was recorded as a plain stop; Normal was also failed 14 times out of 22, so it got a wider window and slower halves.)
- **Sight** is short (28 studs in a lit room, 10 in the dark, 40 with your flashlight on; Hard: 32 / 10 / 45): close up he sees you and follows you (9 studs/s, 9.6 on Hard); he saw you get in a hiding spot = found. Grab range 4.5 (5 on Hard).
- **After a capture** (the captive is already zip-tied in the boiler room) he doesn't go down there: he walks off to a dark spot on another floor, far from the boiler room, and for **45 s** (30 on Hard) nothing from the basement brings him back (struggling, a friend cutting them free) and his patrols skip it. The captive hears him go: "His footsteps are going back up the stairs. Struggle. NOW." (Before, he walked the captive's way to the boiler room and was standing right there while they struggled.) He ignores people only for the first **4 s** of walking off (10 s after pepper spray); after that anyone he sees within 30 studs gets chased (the owner stood right in front of him while he walked away). **He enters the house far from everyone**: down the garage hatch, or (someone near it) the shadow spot farthest from all players; caught mid-glimpse near someone when the hunt starts, he slips away first. **Drift**: when nobody has run into him for 60 s of the hunt, his patrol routes lean toward players who are out in the open (not hiding), so the dark never goes dead (v87: 42 of 48 who quit in the dark never got help called; 27 never saw him).
- **v102: he's faster than your walk, slower than your sprint** (the owner: "make him faster"). Chasing 12.5, charging 12, the last lunge 13.5, patrol 8.5 (Hard 13.5 / 13 / 14.5 / 9), capped at 14.5 (`Config.Intruder.MaxSpeed`); you walk at 10 and sprint at 17, so once he's seen you, you run and break line of sight, then hide. Alone he's 1 stud/s slower. The secret ending's tunnels: 11; a player who has become him: 11.5.
- His footsteps shake your screen, harder the closer he is. The first hunt starts with him charging the nearest player (he heard the whole house).
- `Brain = "Classic"` keeps the older brain (he always feels roughly where you are, a few seconds late).

**How he walks** (`NavGrid.luau`, `Navigator.luau`). PathfindingService's navmesh lost narrow doorways, and with no path he used to walk face-first into walls, furniture and doors. Now, a couple of seconds after the server starts, the house is **surveyed on a 1-stud grid** (a few ms a frame): each column is probed for its surfaces, and a surface counts only if a box the size of his body (2.2 wide, 1.2 to 8 studs up) touches nothing he collides with (CanCollide, Intruder collision group: door leaves don't count, characters don't count). Neighbouring cells within a step's height are linked, so the stairs are ramps and a bed top is an island nothing is routed to. Routes are A* on that grid (a small cost for hugging walls keeps him mid-hall and mid-doorway), pulled taut into straight runs whose every point sits in a square of four standable cells, so his body never clips a jamb or a table corner. He steers every frame: the moment the next corner is in a clear straight line from where he actually is, he heads for it. A goal nobody can stand on (in a cupboard, on a bed) ends at the closest reachable spot. Chasing or charging, he runs straight at you only when the grid says the straight line is clear; otherwise he takes the route. Pacing about a noise picks points he can walk to. Closed doors on the route are opened (forced, if locked). Wedged for a second: re-route; still wedged and unseen: he slips to the next corner. Outside the surveyed area (the yard), PathfindingService. A patrol leg gives up after 40 s. **In and out of the house (v118):** PathfindingService can't get through the house's closed doors, so once he'd gone outside (a knock at Mrs. Okafor's, the car, the junction box) he could never get back in, and nobody outside could be followed (since v112, 31 of 205 nights logged hundreds of failed routes each: him stuck retrying one route). A route that crosses the walls now goes through the best exterior door (front, back, garage side, the garage door when it's up): the survey to the door and out, then straight on; from outside, PathfindingService to the door, then in and on through the survey (`Navigator._planCross`). A route that just failed isn't planned or counted again for the same errand from the same spot for 2.5 s (`Repeat`). The night log now says where failed routes started (`Fail<kind>_<goal room>_<from room>`) and where he got wedged (`Wedge_<room>`); pull_stats prints both. **v122:** live games still logged ~40 wedges a night to the sim's ~3 in 4 minutes. Two live-only causes: (1) while the brain held him still (the 0.7 s scream, a cutscene, a stun) the navigator wasn't updated, so its progress clock went stale and the first frame after counted a wedge and threw the route away (`Navigator:idle`, and an anchored or stopped body is never "wedged"); (2) unanchoring a part hands it back to automatic network ownership, and three places unanchored him without taking it back (the surprises' scream and whisper, the puppet's moves), so a nearby player's device ran his physics. Now every unanchor calls `serverOwn()`, and once a second a guard takes him back if a client has him (logged as `Owner`).
- **v100 ("improve pathfinding a lot")**: routes keep their distance. After the survey every cell gets its **clearance** (0 = against a wall or furniture, 1, 2, more), and A* pays 1.5 / 0.5 / 0.15 to step on them, so routes run mid-room and give corners and jambs room; the taut-pulling may not cut across a cell the route itself kept off (a doorway is all clearance 0, so it's on the route and allowed), and his look-ahead takes a shortcut only when it doesn't brush past anything either. In plain sight with room either side, no search at all (two waypoints). Of a route's length, 23% ran against a wall before, 5.5% now (`navai_test bench`). **Wedged twice**: he steps back off whatever caught him (2-3 studs, straight back or fanning to the sides, a spot with room) and goes round again; still wedged and unseen, he slips. **Chase bug**: a chase re-routes every second, and each re-route used to reset his wedge count and his "last moved" clock, so a wedged chase never got to a step back or a slip, he just stood there re-routing; the same errand now keeps both, and a door he's waiting for or a step back finishes first. **Telemetry**: how he got about each night goes in the night log (`Nav`: wedged, step-backs, slips, failed routes, routes and ms each; pull_stats prints it).
- **Tested in the real house** (`tools/harness/navsim.luau`: the built house's parts, ray and box queries, and a body that collides with them, floats over the floor and gives up a MoveTo after 8 s; `navgrid_test.luau`: every nav node and hiding-spot exit reachable; `navai_test.luau sweep`: 450 random trips between rooms and hiding spots, none failed, none wedged; `navai_test.luau brain`: the Figure brain hunting three players for 5 minutes, worst stall under 3 s).
- The survey found the coat closet hanging over the basement stairs (he couldn't get down them under it); it's now in the front hall against the office wall.

Newest behaviour: he **investigates noises** when nobody is out in the open (a door, the microwave, someone running, a friend being cut free): goes there, stands and listens, may tear open a nearby hiding spot; a loud noise elsewhere pulls him off a search (players can lure him). His rest is the players' window: footsteps don't end it, but a door slammed or the microwave right next to him does. He **hears breathing**: walk past a hiding spot and, unless its occupant is holding their breath, he may hear them (more likely the more scared they are); they get a "He's right outside. Hold your breath." warning first. Holding your breath runs out after 8 s, with a gasp he can hear. He **prefers the one on their own** and the one waving a flashlight.

A state machine with perception:
- **Vision**: a 100° cone, raycast line of sight. Range depends on light: 80 studs lit, 22 dark, 110 if the target's flashlight is on. Crouching shortens it. Hidden players are invisible. Up close he doesn't need to face you: within 7 studs always, 11 if you're walking upright, 12 with your flashlight on, 16 if you're sprinting. Only a player who is crouched and still can stay right behind him (4 studs). If he's opening a cupboard and someone in the open is within 10 studs and in his senses, he drops the cupboard and goes for them.
- **He always knows roughly where you are** (the hunt): every half second he feels where each player who isn't hiding is, and acts on where they were **3 s ago** (a bloodhound on your trail). Hiding makes the trail go cold; after you leave a hiding spot he can't feel you for **8 s**. Loud noises (sprinting, slammed doors, trying the exits) are felt immediately.
- **Hearing**: noise events, reduced across floors; a loud noise ends his break early.

| State | Behaviour |
|---|---|
| `Offstage` | Acts I–II. In the attic. The Director fakes his presence with real, logged events. |
| `Lurk` | After the blackout, for ~35 s before the hunt starts. Hidden most of the time. He picks a spot 14–38 studs from the loneliest player, in their line of sight but not where they're looking, and **stands there staring**. Once seen he holds the stare for a beat and slips away. Walk up to him and he shoves you and bolts. |
| `Prowl` | The hunt. A door slams and he **runs** (15 studs/s; you sprint at 17 for ~7 s) to where he feels the nearest player is, heavy footsteps thundering through the house. |
| `Chase` | He can see you: **18 studs/s, 22 lunging** in the last 10 studs, and he doesn't tire. Lose his sight for 2.5 s and he's back on your trail. |
| `Search` | His target hid. He goes to where he last felt them, stands and listens, then tears open up to **2 hiding spots** nearby (the one you're really in 1.5x as likely; one he saw you use always first). |
| `CheckSpot` | Opens a spot. Saw you get in: caught. Otherwise 75% you're found, 30% if you're holding your breath. |
| `Ambush` | 40% of the time after a failed search he only pretends to leave: creeps off silently (too slow for footsteps) to a spot 8–20 studs away with a view of the area, stands there 9–14 s, then comes back for one more look at a spot he hasn't opened. Leave your hiding place too soon and he's right there. |
| `Withdraw` | Gives up for now: walks off somewhere dark and stands there 22–34 s (half that once help is called). This is when you move. Seen within 30 studs, he comes anyway. |
| `Retreat` | After pepper spray or a capture. |
| `Trapped` | Locked in the basement. Tries to force the door (~90 s). |

**Balance check** (`tools/harness/sim_test.luau`, bots on the ground floor, room-based line of sight, 3 runs x 5 min): a bot that never hides is caught 17 times (about once a minute); one that hides when he's coming and holds its breath when he's close is caught twice in 20 hides.

**Hiding spots (19):** every bedroom has a bed and a closet; upstairs linen wardrobe and shower curtain; downstairs the den closet, a coat closet at the back of the front hall, a utility closet in the mudroom, a storage cabinet in the garage, under the dining table, under the office desk, and behind the long curtains in the living room and the den; under the basement stairs. When he searches he looks at up to two spots within 18 studs, so a room with several spots is safer than a dead end.

The loop is **hear him coming → break line of sight → hide → hold your breath when the doors open → move while it's quiet**. If you don't hide, he gets you. There is no safety in numbers any more; friends matter because they can cut you loose (once: a second capture kills). Calling for help makes him frantic: shorter breaks, and he goes straight for the caller. He opens doors, and locked doors cost him 5 s.

### The Director (`src/server/Director`)
- It tracks **tension** (0–100), which rises with events, sightings and chases and decays over time.
- It schedules events only when tension is below the act's ceiling, so quiet stretches happen by design.
- It picks targets that are alone or near windows, and only fires events whose conditions hold, for example that nobody is looking.
- Each act has **guaranteed beats** (footsteps upstairs, the window figure, the power cut) with deadlines, plus a pool of weighted optional events.
- It writes the Truth log for the ending screen.

### Communication
- **Proximity text chat**, 50 studs (`TextChatService.ShouldDeliverCallback`).
- **Walkie-talkies** (a pair on the garage workbench) extend chat to anywhere between holders.
- Enable **Spatial Voice** in Game Settings for proximity voice.

### Items
**Usable items are Roblox tools in the hotbar** (v94, `ToolService`, client `Gear`; the owner found eight round action buttons "so crowded"): the flashlight, taser, pepper spray, rocket launcher, energy drink and firecracker each appear in the Roblox hotbar while you have one, named with what's left ("Taser (3)"), with a small model in the hand. Pick one (1-9, tap it, L1/R1), then click / tap / R2 to use it, aimed at the point under the mouse or finger. The flashlight stays off when you take it out (v95: on by itself the moment it was in your hand, everyone walked around lit up for him); a click switches it on and off, F takes it out lit or puts it away. Your own beam casts shadows only on PC, and drops them after three seconds under 40 fps (v94 logs: PC nights under 30 fps 18 of 55, was 7 of 70). The hotbar hides while you hide, are tied up, dead, him, in a cutscene, a conversation or the heartbeat minigame, and the bottom-centre HUD (stamina, hints, subtitles) moves up above it while it shows. Keys, tape and the other story items stay in the HUD list. Taser: aim assist 30° (was 9°: "I don't even think the taser works"), and since v102 within 26 studs with him in plain sight **every shot hits**, wherever you point ("too hard to aim"); range 50, stun 5 s with blue sparks crawling over him; before the hunt a click keeps the shot ("Save your shots for him"), a miss says so. Rocket: aim assist 15°, no rocket wasted before the hunt. Pepper spray: aimed where you click, 45° cone, 15 studs, a visible cloud.

**Our own hotbar (v109**, the owner: "only 3 items got in hotbar and rest sit in inventory"): Roblox's hotbar shows 3 slots on a phone-sized screen and can't be made bigger, so it's off everywhere and client `Gear` draws one slot per item at the bottom centre, in a fixed order (flashlight, taser, pepper spray, rocket, energy drink, firecracker, night vision). Slots shrink to fit (54 px on a phone, between the thumbstick and the jump button; 58 on PC; never under 40), the one in your hand is outlined and lighter, the count is on the slot ("x3", the goggles' "42s"), PC shows the 1-9 key in the corner. Tap a slot (press and release on it: a camera drag across it does nothing) to take the item out, again to put it away; 1-9 on a keyboard, L1/R1 step through them on a pad. Same rules for when it shows (not hiding, tied up, dead, him, cutscenes, conversations, the heartbeat game). `client_test` "custom hotbar", `ui_dump` scenes carry all seven items.

**Item icons (v100)**: each tool shows its own picture in the hotbar slot (`ToolService.Info`: Creator Store images, checked by eye: flashlight, taser, pepper spray, rocket launcher, energy drink, firecracker) with its name under it, and while one is in your hand a small line above the hotbar says what it is and what's left ("TASER · 3 SHOTS", "TASER · LAST SHOT").

Flashlight ×2, Walkie ×2, Pepper Spray (mom's purse, 2 uses), House Keys (Host), Multitool (Tinkerer), Car Keys (hook → attic nest; spare in office), Basement Key (mudroom), Electrical Tape (two rolls, random drawers each night), Fire Poker (breaks ground-floor windows, very loud), Scissors (bathroom).

### PC and phone layouts (v104)
A player: "unnecessary mobile UI for pc players". The HUD is designed for a phone; on a 1080p monitor `UI.rescale` blew it up 1.3x (chunky buttons, huge text). With a mouse and keyboard it now stays at about its real size (`min(w/1320, h/742)`, 0.72-1.05); phones and consoles on a TV keep the big layout. The heartbeat minigame shows two small **Q / E** key caps at the ends of the lane (LB / RB on a pad; still clickable) instead of the phone's big LEFT / RIGHT pads, and no message tells a PC player to "tap". To look at a layout without the Roblox client: `lune run ui_dump <lobby|night|hunt|heartbeat|hiding|captured> <pc|touch> out.json` (tools/harness) then `node tools/assets/ui_preview.mjs out.json out.png pc|phone|tablet [backdrop.png]`.

### Controls
| Key | Touch (phone / tablet) | Gamepad | Action |
|---|---|---|---|
| E | Tap the prompt | X | Interact (press and hold the prompt for hold actions) |
| R | Tap the blue prompt | Y | Lock / unlock (doors), secondary actions |
| 1-9 / click | Tap the item in the hotbar, then tap | L1/R1, R2 | Pick an item, use it (v94) |
| F | (hotbar) | D-pad up | Flashlight out / away |
| C | CROUCH | B | Crouch toggle |
| Shift | SPRINT (toggle; turns off when you stop or run out of stamina) | L3 | Sprint |
| Tab | JOURNAL (top right) | D-pad left | Journal (objectives) |
| P | PHONE (top right) | D-pad down | Phone |
| Space | BREATH (hold) / STRUGGLE (mash) | A | Hold breath (hiding) / struggle (captured) |
| E | LEAVE | B | Leave a hiding spot |

**Mobile layout.** Roblox's own thumbstick (move), camera drag (look) and jump button stay. The action buttons sit in an arc around the jump button and change with context: exploring shows SPRINT and CROUCH (items are in the hotbar since v94: our own since v109); hiding swaps them for a big BREATH button and LEAVE (drag anywhere to peek around); captured shows one big STRUGGLE button. Interactions use the standard Roblox ProximityPrompt, which only fires on a deliberate tap (dragging the camera across it does nothing). Roblox shows only one prompt per key at a time, so a prompt right next to a task's prompt takes the secondary key and sits just below it (the drawers under the microwave and the kitchen phone, the note beside the pizza menu, Sit on the sofa next to Search the cushions, double light switches): on phones the drawer kept winning over "Make popcorn" and phone groups lost 2-3 minutes there. `prompts_test` fails on any such pair. Phones get a lighter rain density, and panels (phone, documents) move off the right side so they never cover the buttons. Every touch button fires the same input action as its key, so there is one code path for all devices (`client/Controllers/Input` → `MobileControls`).

---

### Not alone for long (v113)
Lone first nights finished ~11% of the time (groups 55-83%), and most lone players left within 20 s, half of them straight back to the lobby to find players. Alone in a night that's open for late arrivals, the HUD's top line reads like matchmaking: "Finding players... 0:23 · 3 in the lobby" (each lobby server writes its head count to the MemoryStore map `LobbyPulse_v1` every 8 s; the game server sums the fresh ones into `LobbyNow`), and at 7 s a notice says anyone who presses PLAY now lands in this house. With someone else there it goes back to "Others can join your night · 2/4".
**The first minute** (v113): ~20 s into the Evening (`Config.Director.CeilingSteps`), slow footsteps cross the ceiling right over a player (the floor above theirs: the attic, from upstairs) from behind them to ahead, then a creak, then the thought "...That came from the ceiling. Nobody's up there. Right?" (`Director.ceilingSteps`; truth CeilingSteps). Nothing else happened in the first minute, and that's where most act I quits were.

### Cutscenes (`CutsceneService`, client `Cutscene`)
Short letterboxed moments in the middle of the night, like the endings': **Lights out** (Act III: from across the street, the lit house goes dark all at once as the breaker drops), **He comes down** (the first hunt: him standing under the garage hatch, a slow push-in on his face), and **Tied up** (your first capture: a look at yourself zip-tied to the boiler-room pipes, just for you). Shared cutscenes hold the players and him still, so nobody can be caught while the camera is away. The HUD and touch buttons step aside while one plays. The admin panel can replay each one.
**v112, shot like a film**: the bars slide in; each shot has its lens (`Fov` / `FovTo`), a handheld drift (`Shake`, Perlin noise), smootherstep moves, autofocus depth of field (a ray down the middle of the frame) and a colder, harder grade while it plays; a shot can play a sound (`Sound`) or make him scream (`Scream`: the maw tears open, the screech, a shake). A cutscene can set how he stands (`Gait`, held by `Intruder.hold`): **He comes down** is three shots now (the garage from the door; low at his feet tilting up the length of him; his face, the head turning to the camera, the maw tearing open).

### The creature, v112 ("36% rating… reword the monster, proper animation, blender level")
The part-built mannequin (v99-v111) is replaced by a **sculpted, textured, skinned mesh** (`assets/Creature.rbxm`: one MeshPart, 20k triangles, PBR colour/normal/roughness maps, a 68-bone Rigify skeleton; Creator Store model 17737124382, a pale skinless thing whose face and chest split open down the middle into a vertical maw of teeth). `Rig.skin` clones it from `ReplicatedStorage.Assets.Creature`, scales it 0.72 (9.8 studs standing, like before), welds it to the root and hides the part-built figure, which stays as the invisible frame the rest of the game relies on (Eyes, Head for the jumpscare, the Motor6Ds); the face glow and the chest light move onto extra bones (`FaceLight`, `ChestLight`). Without the asset (the harness), the old figure shows.
**Animation** (`shared/SkinPose`, client `Creature`): procedural, every frame, smooth (no more stop-motion), each gait blended into the next over 0.3 s. Idle/Stare: hunched, breathing, fingers twitching, the head laid over, sudden snaps of the head and shoulders, now and then the head turning right round. Walk: a stalking hunched walk (pelvis roll, arms swinging). Search: the head sweeping the room, a hand feeling ahead. Chase: on all fours, the torso flat, the hind legs bounding, the arms reaching and slapping down, the head craned up at you. Reach (the grab), Stunned (the taser: knees gone, jerking), Peek, Leap. On top: the head turns to follow you when you're near (`Look`), he stoops under door frames (`Duck`), and the scream (`Scream`) flings the arms wide and tears the maw open (the breast bones). **Feet on the floor**: after posing, a little forward kinematics finds the lower ankle/toe and moves the body so it's planted, whatever the legs do. Bones are written via `Bone.Transform` (client only).
**v114, simpler** (the owner: "a bit too much. Make it simpler but not that simple"): the body keeps its sculpt and animation but loses its raw, bloody colour map (`tools/creature/plain_skin.luau`: the SurfaceAppearance keeps only the normal map; the part is charcoal, `Rig.SkinColor`), and he wears the v99 porcelain mask and wet hair again: `Rig.maskLayout` keeps the part-built Head and what's welded to it (`Rig.MaskParts`; not the old neck or the light's anchor), grown 1.2x (the hair strips only spread, not grown) and moved onto the new face (`Rig.MaskOffset`, via the Neck joint's C0). The client keeps them on the head bone: each frame the Neck joint's Transform puts the Head part where the posed head bone carries it (the offset between them taken from rest frames), and the mask's jaw opens with his mouth (`pose.Mouth`). The chest maw opens only in the scream, and he screams straight at you (not back at the ceiling). The jumpscare camera looks at the mask.
**Jumpscare**: the camera goes to his maw (`Creature.focusFor`: between the neck and head bones), 5.6 → 2.3 studs as it tears open. **Previews** offline: `lune run tools/creature/pose_dump.luau frames.json poses.json` (runs SkinPose on the asset) → `node tools/creature/skinview.mjs poses.json <cache> <out> [views.json]` (three.js, Roblox's skinning). Test: `skin_test.luau`. (The model's licence can't be checked: a free Creator Store upload.)

### Voices (v106, client `Voices`, `Story.Voices`)
The owner: "add text to speech to almost everything like when friends talking". Everything said in the dialogue box is spoken with Roblox text-to-speech: the delivery man (flat and a touch too slow), friends' chatter in their role's voice (Jamie, Riley, Morgan, Casey each a different voice/pitch/speed), the line you or a friend picked (in the picker's voice), and your own thoughts (your voice, quieter). Stage directions in [brackets] aren't read. Each line is generated once per player and kept; a new line cuts the last one off. **Settings → Voices** (OFF-100%, saved like the others: `SetVoice`). Narration (no speaker) isn't voiced. If text-to-speech isn't available it's all silent, as before. **Anyone in the conversation can answer** the delivery man: everyone sees the two answers, the first click moves it on and that player says it.

### His voice, the mimic, the mirror (v106: "make it scarier, like actually creepy")
- **He talks** (`Intruder.speak`, `Story.HisLines`, Remotes `HisVoice`): only during the hunt, in his voice (slowed, pitched down to ~0.68, a little distortion, a long reverb), heard within 44 studs (full inside 9), at 45% through a wall, with a "[A voice, close]" caption when he's near. Never the same line twice in a row, 9 s apart at least: **Murmur** (searching/patrolling with someone within 32 studs he can't see: "I can hear you breathing.", "I watched you sleep last night."...), **Found** (0.9 s into a chase: "There you are."), **Lost** ("You can't hide forever."), **Inspect** (heading to a hiding spot: "Are you in here?"), **Heart** (listening at your door, the heartbeat minigame: "I can hear your heart."), **Behind** (standing behind someone alone, 2.2 s in: "Turn around."), **Closet** (waiting in a hiding spot as you come near: "Come closer..."), **Grab** ("We're a family now."). Become Him nights (the puppet) never speak.
- **The mimic** (Events `Mimic`, acts II-III, once, before he's in for good): someone not hiding gets called from a spot on the other floor 16-34 studs away with nobody near it, in the voice of a friend standing right next to them ("Jamie... come upstairs. I need to show you something.") or, with nobody near, Mom's ("Sweetie? I'm home early. Come up to my room."), with a far-off echo. Then: "That was Riley's voice. From upstairs. But Riley is right here..." / "Mom? ...Mom's two states away until Sunday." Truth: he'd been listening through the ceiling long enough to learn your names.
- **The mirror** (`Signs.mirror`): after brushing your teeth at bedtime, the bathroom mirror steams up and words appear in the steam (`Story.Mirror`: "I WATCH YOU SLEEP", "YOUR BED IS WARM", ...), for 45 s; the lights go out a few seconds later.

### The TV (World `TVScreens`, client `TVVoice`)
No laugh track. Channel 7 is a real broadcast: an anchor (Dan Whitlock) at the desk, the SUSPECT box over his shoulder, a BREAKING bar and ticker. Channel 11 has a weather presenter beside the radar. Both read their bulletin aloud with Roblox text-to-speech (`Story.TVVoice`), their mouths move while they talk, and they blink. Channel 4's old film speaks each subtitle as it appears. Louder the closer you are; each line is generated once per player and replayed. The voice isn't positioned in the world (text-to-speech plays straight to the speakers), so it is only heard while you can see the screen, within 34 studs: never through walls or floors, and never during the secret ending under the house (it used to carry through the whole ground floor and down into the burrow, a stray "Good evening..." like a radio).

### The Admin panel pass (v106, `Config.Shop.Passes` AdminPanel, 249 R$)
The owner asked for a 249 R$ pass that gives buyers "exactly what I have except maybe not the coins part and some other unfair stuff". Buyers (`Pass_AdminPanel`) get the same panel in a night's server, headed ADMIN PANEL, with the NIGHT, HIM, ME, EVENTS and ENDINGS tabs. Not in it (refused on the server too): COINS, the SHOP tab (passes on/off, paid gear, Become Him, saved rockets/revives), candy, the free revive, and the paid items from "All items" (rocket, taser, spray, drinks, firecrackers). **Strangers are safe**: anything that changes the night for everyone (start, acts, events, endings, him, help, police, cutscenes, reset) only works when everyone else in the server is the buyer's Roblox friend, the owner or another pass holder ("Only with friends…"); their own tools (god, ghost, items, battery, heal, free me, teleport) always work. **Nothing is earned with it**: a night-wide command marks the night (`AdminUsed` on workspace; everyone is told once, "X is using the admin panel: no coins or records tonight"), a personal one marks the player (and god/ghost left on mark them too): `Admin.uncredited` stops the night's coins and XP, quests, titles, badges, candy, nights survived and the boards; the result card says "Admin panel night: no coins or records". A marked night is never listed for matchmaking (invites still work). Logged as Journey `AdminPanel`. In the lobby buyers have no panel.

### Owner admin panel (`AdminService`, client `Admin`)
Only for `Config.Admins` (the owner's UserId), the experience owner, and Studio; every command is checked on the server. An ADMIN pill at the top (or F2) opens: start the night now (Normal/Hard), jump to any act, next act, restart the act or the house, call any kind of help, police in 5 s, preview the cutscenes; hunt / hunt me / lurk / offstage / show himself / freeze / bring him behind me / trap / X-ray; invisible to him, all items, battery, nerve, free me, revive me, teleport to any room; fire any scripted event; trigger any ending. A debug line shows the act, his state, the difficulty and the police timer. **Can't be caught** (ME tab, `AdminGod`): he still hunts, chases and grabs at you, but every capture, death and hiding-spot rip-out does nothing (a growl, a shake and "[He grabs you. Nothing happens.]"); the debug line shows CAN'T BE CAUGHT. **COINS** tab (also the only tab in the lobby, where the panel opens too): +100 / +1,000 / +10,000 / +100,000, -1,000 or any amount typed in. Saved like any other coins; it can't take you below 0.

### Quality of life
- **Settings** (lobby menu, and the journal in the house): music volume, sound volume, camera shake on/off. Saved with your stats. Every sound is routed into a music or an effects SoundGroup on the client.
- **Friend tags**: each friend's name and distance over their head, through walls, hidden when they're close. A captured friend's tag turns red: "TIED UP".
- **Skip** on ending cutscenes.
- **Messages never overlap**: everything said at the bottom of the screen (sound captions, spoken lines, your thoughts) is one stack; chapter cards hold the queue; nothing talks over a notice, a conversation, a cutscene, the vote or a result card; a line from an earlier act is dropped instead of arriving late; "New objective" is skipped when "Done" beats it to the screen.
- **The yanked door**: after something yanks at an outside door, the first person to open it gets a loud hit. Nothing is there.
- **Lobby**: big PLAY SOLO / FIND PLAYERS buttons, a How to play card, everyone carries their flashlight in the colour they picked, and now and then a light comes on in the dark upstairs window of the house with someone standing in it.
- **Fastest wins**: every win is timed (an escape at the moment you get out; everyone still standing at a good ending at the moment it ends). The result card shows YOUR TIME and ★ NEW PERSONAL BEST; your best shows on the lobby record line; the top 10 go on the FASTEST WINS sign beside NIGHTS SURVIVED (`FastestWin_v1` OrderedDataStore, lowest first). The game's owner (and `Config.Admins`) never go on either board: their nights aren't written, the signs skip them, and on start the server removes any old entries of theirs. **Nights that start at the blackout (⏩ SKIP TO THE BLACKOUT) never count** (no board time, no personal best; the owner saw a 0:51 from one). Nights the admin panel was used on don't either. There's no time floor (v117, the owner: "don't just limit the leaderboard time to 6:00… just don't include runs that were finished by pressing skip to blackout"; v83-116 ignored anything under 6:00).
- **Things open**: the kitchen fridge swings open on both doors (the light comes on with the power; soda, eggs, milk, ketchup, leftovers, juice, and Mom's lasagna until he takes it; Mom's note and the menu ride on the door), and the oven door drops open on its bottom hinge. Each makes a small noise.
- **Props sit on their surfaces**: the Creator Store models (plates, mugs, bowls...) are fitted to their placeholders, then measured with rays (the model's real underside, the real tabletop) and set down exactly on it, so nothing sinks into a table.
- Every button clicks; notifications have their own sounds by kind; the police countdown beeps for its last 10 s.

### Opening shot (client `Intro`)
At the start of each night, for a player's first 3 nights, the camera holds on the house from across the street for 4.6 seconds:
- black bars top and bottom, and the caption "14 Alder Lane · Friday, 8:47 PM";
- at 1.5 seconds, lightning, and for 0.55 seconds he stands in the upstairs front window;
- then a cut inside.

Notices and the chapter card wait until the shot ends (`Notice.hold`). It exists for retention: players see the threat in the first seconds, while the acts keep their slow build.

### Jumpscare Everyone (v115, client `Prank`, 10 R$ developer product)
**v165:** the scare is three beats.
1. **Dread:** the screen dims, static creeps in, a rumble and a heartbeat that speeds up.
2. **Glimpses:** black and silence, then his face far off for two frames, then closer.
3. **The slam:** his face rushes the lens screaming, the picture shakes apart, a white hit-frame, red pulses and static, five sounds layered, and a buzz on devices that support it.

Then a hard cut to black. The buyer sees it too. The full panel's TROLL tab has "😱 Jumpscare Everyone (just me)" to try it. The older description below is the v115 version.
The owner asked for "something like" another game's 19 R$ "Jumpscare Everyone", for 10 R$. Bought (from the small 😱 button under the inventory in the house, or the 😱 SCARE dock icon in the lobby, both shown only while someone else is in the server), ShopService fires `Remotes.JumpscareAll` (buyer's name, id, how many were scared) to the whole server. Everyone else gets a full-screen scare over everything: black, his mask and hair (a copy of the real ones, in a ViewportFrame) lunging out of the dark at them with the jaw dropping, the screech and a hit, a red flash and a shake, ~1.3 s; then "😱 <name> jumpscared everyone!" low on the screen for 4 s (so they know who to pay back). The buyer gets "😈 You jumpscared N players!". Never over a real capture or an ending. Logged as JumpscareAll in Sales_v1 and Prank in the night log.

### The attic ladder, climbed (v165)
- **The bug.** The owner said he kept "randomly teleporting between upstairs and the attic" and didn't properly hunt. Two things caused it:
  - `AtticRun.bringDown` put him back downstairs instantly 6 s after the attic emptied.
  - Every chase aimed at someone up there routed him up the ladder: a wait at the foot, then he was on top.
- **He climbs now.** Every climb (the navigator's ladder routes, `Intruder.climbInto` for the camping scene and the trip back down) moves him rung by rung from the ladder's foot, through the hatch, onto the other floor. He's anchored while he climbs, and the brain waits (`S.Climbing`).
- **No ping-pong.** No second climb within `Attic.ClimbGap` (10 s). For 25 s after a climb, `runTarget` puts players on his own floor first.
- **Interrupted climbs.** A climb that gets interrupted finishes where it was going (`Navigator:stop`).
- **Climbs end on time.** The navigator now ends a climb even though he's anchored; before, it skipped its update and the climb could hang.
- **Test:** `navai_test ladder` checks that he's seen part way up and that there's no climb straight back.

### Buy buttons on the right (v165)
- **Where they are.** The owner's screenshot showed Roblox's chat window over the top-left column, and the column also sat over the thumbstick. The buy buttons (🎲 / 🚀 / 😱 / BE HIM / night vision) now live in `HUD.OfferColumn`.
- **How they look.** Small tiles (the icon, a short name, the price), drawn by `HUD._tile` from the button's own Text.
- **How they're laid out.** A grid stacked up from just above the touch buttons (`MobileControls.clusterTop`), with as many columns as the room under the objective needs. On a computer, the bottom right.
- **What stays.** The time, room and items stay top left.
- **The lobby.** ▶ PLAY and its icons slide beside the chat window while it's open (`ChatDodge`, side "right").

### Weapon Roll (v161, `WeaponService`, client `WeaponRoll`, 10 R$ developer product 3731210089)
The owner asked for "roll for a random weapon (10 Robux)" with tiers: Normal (bat, axe), Rare (dagger, katana), Epic (gun, scythe) and Legendary (a slap glove that also flings players, a plasma cannon), "adjust the cooldown", a spinning animation, and the Legendary "very hard to get".

- **Buying.** A small 🎲 WEAPON R$10 button sits under the inventory (`HUD.LeftColumn`) while you're free in a night. It opens the roll's window first. The window lists every weapon's real chance and what each tier does, plus the guarantees ("EPIC or better within N rolls · LEGENDARY within N"). ROLL opens Roblox's purchase window. A roll bought where it can't be used (the lobby, or a night that's over) is saved and spins when your next night starts.
- **The odds** (`Config.Weapons`, also in the product's description): Bat 30%, Axe 30%, Dagger 14%, Katana 14%, Gun 5%, Scythe 5%, Slap Glove 1%, Plasma Cannon 1%.
- **Guarantees** (`Pity`, saved in PlayerStats_v1 `WeaponPity`): at least one Epic or better every 10 rolls, and a Legendary every 60.
- **How long a weapon lasts.** A weapon is for tonight; the inventory empties at the next night. A Legendary comes back for 3 nights (`Legend`). The same melee weapon twice pays 50 coins; a gun or the cannon twice adds its shots.
- **The spin is honest.** The server rolls first (its own RNG). The client's strip of cards slides under a marker and stops on that result. Every other card on the strip is drawn at the same odds, and the stop lands anywhere inside the winning card. **The owner asked for the animation to show the Legendary "just barely missing" so players buy more. That was not built**: a staged near miss misleads players (mostly kids) about their chances. Roblox's rules for paid random items require the real odds to be shown, and a rigged reel breaks that, which risks moderation and refunds. The guarantees are the honest version of "you'll get it soon".
- **Where it's not offered.** The roll isn't offered where paid random items aren't allowed for a player: PolicyService `ArePaidRandomItemsRestricted` sets the `RollRestricted` attribute.
- **The weapons** (hotbar tools, client `Gear`). Each has an emoji in its slot, a ring in its tier's colour, and a shade that drains while it cools down. Using one poses your body (ActPose `Swing` / `Slap` / `Shoot`), and everyone sees the effect (`Remotes.WeaponFx`: an arc, a flash, a tracer, the beam).

  | weapon | tier | reach | stun | knockback | slow | cooldown | shots | afterwards |
  |---|---|---|---|---|---|---|---|---|
  | Bat | Normal | 8 | 1.6 s | 5 studs | – | 18 s | – | back at you |
  | Axe | Normal | 8 | 2.2 s | 4 studs | – | 22 s | – | back at you |
  | Dagger | Rare | 7 | 1.4 s | – | 6 s | 10 s | – | back at you |
  | Katana | Rare | 10 | 3 s | 6 studs | – | 20 s | – | back at you |
  | Gun | Epic | 80 (aimed; any facing within 18) | 2.5 s | – | 8 s | 4 s | 6 | back at you, loud |
  | Scythe | Epic | 12 (100° sweep) | 4 s | 10 studs | – | 25 s | – | he backs off |
  | Slap Glove | Legendary | 9 | 5 s | 28 studs | – | 30 s | – | he backs off |
  | Plasma Cannon | Legendary | 140 (0.8 s charge) | 8 s | 12 studs | 15 s | 35 s | 3 | he backs off, loud |

- **Nobody can stun-lock him.** For `StunImmune` (6 s) after a weapon stun wears off, a weapon hit only staggers him (a short shove, no stun). A miss costs only a short wait.
- **The Slap Glove on players (v162: by touch).** Every player whose body the glove touches goes flying across the room: a 6x6x6 hitbox 3.5 studs in front of you along the swing, plus a box round the glove's palm (`WeaponService` `slapTargets`, a spatial query on players' characters; client Troll `slap`: "🖐️ slapped by <name>"). It works in the same swing as slapping him. Player slaps are 3 s apart (`PlayerCooldown`). It never hits the owner, or anyone hiding, tied up or out.
- **Rare rolls are announced.** An Epic or Legendary is announced to the others in the server after the spin stops.
- **Logs.** `WeaponRoll` in Sales_v1 (bought / asked); `Roll` and `WeaponHit` in the night log, which pull_stats prints. Test: `weapon_test`. Previews: `ui_dump.luau roll|spin`.

### Testers (v163, `TesterService`, the admin panel's TESTERS tab)
The owner asked: "I wanna give my friends all gamepasses and the same admin panel I have so they can test for issues."

- **Adding and removing.** Only the owner can do it. Open the ADMIN pill → TESTERS, type a Roblox username (or tap someone under IN THIS SERVER) and press ➕ Add tester. Tap a name in the list to remove it. This works in the lobby and in a night.
- **Where the list lives.** It's saved in DataStore `Testers_v1`, so it applies in every server. A tester who's already online gets it at once. `Config.Testers` can also hold fixed UserIds.
- **What a tester gets:**
  - the owner's full panel (`IsAdmin`; titled "ADMIN · tester"), including COINS, SHOP and every night-wide command, with no friends-only check;
  - every game pass switched on (`Pass_*` attributes; nothing is bought or saved as owned);
  - the note "🧪 Tester: every game pass and the admin panel are on for you".
- **What stays the owner's alone.** Managing testers (`OWNER_STRICT` on the server), and being off-limits to trolls and to the Slap Glove.
- **Boards.** Testers are kept off the leaderboards (`Stats.offBoards`), since their nights use god mode and free coins.
- **Taking someone off the list.** The panel is torn down and rebuilt (client `Admin` teardown), and their passes fall back to what they really own (`checkPasses`).
- **Test:** `tester_test`. **Preview:** `ui_dump.luau admin_testers touch` (`TAB=` picks another tab).

### Shop & donations (`ShopService`, client `Shop`)
A **SHOP** button sits on the right edge of the lobby screen. A gold "!" pulses on it until you open it. The panel has two tabs:

| Game pass | Price | What it does |
|---|---|---|
| Supporter | 10 R$ | A ★ SUPPORTER tag above you in the lobby, the Gold flashlight, and a star on the donation board |
| Flashlight colours | 15 R$ | Every invite colour, plus the Ghost beam |
| Rocket Launcher | 99 R$ | 2 rockets every night (v92) |
| Pick your role | 25 R$ | Choose Jamie, Riley, Morgan or Casey, and so your starting item (was 15 before roles had items) |
| Marathon | 20 R$ | Stamina drains 40% slower |
| Long-life battery | 25 R$ | Your flashlight battery lasts twice as long |
| Head start | 25 R$ | You start every night with a flashlight |
| Pepper spray | 35 R$ | You start every night with a can of pepper spray (one use) |

**Revive** (developer product, 10 R$, `ReviveService`; was 25 R$ and sold 0 of the first 35 deaths. The card reads the live price with `GetProductInfo`, so a regional price shows correctly): when you die, your result card (and the spectate view) offers REVIVE. Buying it puts you back on your feet in this night, on the ground floor or upstairs as far from him as possible, and he can't feel you for 10 s. Your slate is clean: the next catch zip-ties you again. In co-op you can revive any time while the night goes on; if you were the last one standing, the night waits 15 s ("The night ends in 15s") before it ends. A revive bought when it can't be used is saved and offered next time as USE REVIVE.

**Support** takes donations of 5, 10, 25, 50, 75, 100, 150, 250, 500 or 1000 R$ (developer products) and shows the top 10 supporters. The **donation board** on the front lawn of the lobby lists them too, and its DONATE prompt opens this tab.
- Each receipt is counted once: a DataStore key per purchase id, then a total in the `Donations_v1` OrderedDataStore.
- Everyone in the server sees a thank-you message.
- Ownership becomes `Pass_<Key>` player attributes, checked on join and set right after a purchase.
- Pass and product IDs go in `Config.Shop`. An ID of 0 shows the item as "Soon".

## 5. Level Layout — 14 Alder Lane

All coordinates are in studs. The front of the house faces −Z (toward the street).

```
                         BACK YARD (fenced)
  z=30 ┌──────────────────┬────────────┬──────────────────┐
       │ KITCHEN / DINING │  HALLWAY   │       DEN        │
       │  sink  stove     │  basement▼ │  couch  console  │
       │  island  table   │   door     ├──────┬───────────┤ z=4
  z=2  ├───────arch───────┤  stairs▲   │ BATH │ MUDROOM   ├─────────────┐
       │                  │ (x -8..-2) ├─door─┘ back hall │  GARAGE     │
       │  LIVING ROOM     │            │   DAD'S OFFICE   │  car        │
       │  TV couch fire   │   foyer    │   (locked)       │  breaker    │
  z=-30└──────────────────┴──front─────┴──────────────────┴──door───────┘
     x=-40              x=-8  door   x=12               x=40          x=66
                          PORCH · DRIVEWAY · STREET (z=-80)
                    Mrs. Okafor's house →  x≈95..130
```

- **Ground floor (y 1–14):** Living, Kitchen/Dining, Hallway/Foyer (main stairs up, basement door), Office (key-locked), Downstairs Bath (its door opens off the back hall, x≈15.6 on the z=−4 wall), Mudroom (door to garage), Den.
- **Stairs** are solid flights: each step is a painted body under an oak tread with a nosing, on a sloped stringer. Players walk an invisible ramp through the middle of the treads that meets both floors flush (no lip), and the top tread collides so the ramp joins the landing. The basement stairwell is an open hole through every slab (the foundation is only a ring round the footprint), boxed in by headers; floor-level trim stops at stairwells.
- **No flicker**: after the build, `World/Depth.luau` finds surfaces that sit in the same plane and face the same way (trim flush with walls, paint layers, window glass and frames, curtain folds) and pulls the smaller one out by 0.03 studs.
- **Scale**: player avatars are scaled up to about 6.1 studs, adult height for the house's 13-stud ceilings. Curtis is 9.9 studs standing (v99), about 9.3 walking hunched: a black jointed body and a porcelain grin (see The intruder).
- **Structure audit** (harness): every door and arch needs floor underfoot and open air on both sides; furniture may not intrude into doorways, stair ends or walls.
- **Upstairs (y 15–28):** Master Bedroom (+ en-suite), Jamie's Room, Upstairs Hall (attic hatch, linen wardrobe), Guest Room, Hall Bath (**cell signal at the window**), Lily's Room.
- **Basement (y −13–0):** open storage, under-stairs hiding nook, **Boiler Room** (captives). Unfinished and lived-in: exposed joists on a steel girder with lally columns, a sheet-metal duct, bare bulbs with pull cords, an old rec corner (sagging couch, tube TV, a sheeted ping-pong table and chair), stacked holiday tubs, the kids' bikes, a spare mattress against the wall, the sump pit, puddles, water stains and cobwebs.
- **Attic (y 29+):** plywood walkway over insulation to **the nest**: sleeping bag (with Lily's pink ribbon on the pillow), lantern, wrappers, a propped-up sheet of plywood with the polaroids and nineteen tally marks, a family photo with the parents' faces scratched out, the notebook, stolen keys.
- **Garage:** car, breaker panel, workbench (walkies, tape), manual release cord, ceiling hatch with stepladder (his route), side door. **Phone junction box on the outside wall**, with the phone line dropping to it from the street pole. Also an oil stain, spare tyres, the mower, rake, shovel and broom, an old fridge and the recycling bin.
- **Exterior:** rain, porch (pumpkins and mums on the steps), chimney smoke, driveway, street lamp, the gray van down the street, fenced back yard, Mrs. Okafor's lit porch, fallen leaves.
- **Alder Lane** (`src/server/World/Neighborhood.luau`): ten neighbours' houses line both sides of the street (one and two storeys, varied siding and roofs, garages, porches, chimneys, a few windows still lit), each with a front walk, a driveway, a mailbox, shrubs and sometimes a car. Telephone poles run along the north side with sagging wires. A bus stop, hydrants, street signs (ALDER LN, CREEK RD, SPEED LIMIT 25).
- **Creek Road** turns south at the west end and runs into the flood: dark water over the road and verges, ripples, branches caught at the edge, a barricade with blinking amber lights, a ROAD CLOSED / FLOODING sign and a stalled sedan up to its doors. It's why nobody is coming quickly.
- **The woods** behind the back fence: dense pines and oaks with undergrowth, fading into fog.

### Sight lines designed on purpose
- From the living room you can see down the hallway to the kitchen arch, the spot where he peeks in Act III.
- The upstairs hall railing overlooks the foyer.
- From the ground-floor windows you can see the side yard and the driveway, where the figure appears in Act II.
- The basement stairs are the single choke point for rescues. That makes "Locked In" possible, and makes rescues risky.

---

### Our own logs (`JourneyService`, client `Diagnostics`, `tools/pull_stats.py`)
Creator Hub's charts are slow and coarse, so the game also writes its own logs to DataStores the owner's read-only Open Cloud key can read:
- **Script errors** (v82+): each device's script errors (`ScriptContext.Error`, up to 5 different, with counts) ride along with its performance report (`Perf.Err`), and each game server's go on the night record (`SErr`); `pull_stats.py` lists the most common. (Before, a bug players hit in the real client was invisible to us.)
- **NightLog_v1**, one record per night: the acts and when they started, each objective step the group finished, help called (how), the ending; and per player: first night or not, nights before, role, device, captures (where), frees (friend or self), deaths, heartbeat minigame results, hides and sightings, ANOTHER NIGHT / LOBBY pressed, and **if they left mid-night: when, in which act, tied up / dead / hiding / free, his state and distance, their nerve**. Also nights nobody started (they left while arriving or voting).
- **LobbyLog_v1**: each lobby visit: brand new or not, nights played, level, came with a friend, how long they stayed, seconds until they first queued (and which circle), teleported.
- Every client reports its device (Phone / Tablet / PC / Console), memory, frame rate and graphics quality every 15 s: a quitter's last frame rate and peak memory show whether they crashed or gave up on lag.
- `python3 tools/pull_stats.py <dump.json>` prints it all: lobby conversion, quit points by act and state, first-nighters vs veterans, devices, objectives reached, plus the player records.

A night now counts the moment a player is out early (escaped, or caught twice while friends play on): it used to be counted only when the whole group's night ended, so anyone who left from their own result card never got the night, the escape, the coins' streak or the FirstNight badge.

### Analytics (`TelemetryService`)
Creator Hub → Analytics shows where players drop off. **Onboarding funnel** (first-time players): 1 Joined lobby, 2 Queued, 3 Arrived at the house, 4 Night started, 5 Act II, 6 Act III, 7 The hunt, 8 Saw an ending, 9 Second night. **Night funnel** (every night): Started, Act II, Act III, The hunt, Ending. **Custom events:** Ending (which), SecretEnding, QuitDuringNight (the act they left in), LevelUp. **Economy events:** every coin in and out, with the reason (Gameplay, TimedReward, IAP, Shop, Onboarding; admin coins aren't logged). All calls are wrapped: analytics can never break the game.

## 6. Technical Architecture

```
src/
├─ shared/            → ReplicatedStorage.Shared
│  ├─ Config          all tunables (timings, speeds, ranges)
│  ├─ Remotes         RemoteEvent registry (server creates, client waits)
│  ├─ Rooms           room volumes + lookup by position
│  ├─ Sounds          audio library (asset ids, fallbacks, captions)
│  ├─ Story           roles, documents, texts, chapter cards, endings, truths
│  └─ Util            helpers
├─ server/            → ServerScriptService.Server (bootstrap: init.server.luau)
│  ├─ World/          Builder (primitives), Layout (data), House, Interior, Exterior
│  ├─ Services/       Audio, Noise, Interaction, Doors, Power, Inventory, PlayerState,
│  │                  Hiding, Capture, Objectives, Phone, Escape, Chat, Ending
│  ├─ Director/       Director (acts, tension, beats), Events (event library)
│  └─ Intruder/       Intruder (rig, states), NavGrid (house survey + A*), Navigator (walking), Perception
└─ client/            → StarterPlayerScripts.Client (bootstrap: init.client.luau)
   └─ Controllers/    UI, Input (keyboard/gamepad/touch actions), MobileControls, Atmosphere
                      (rain, lightning, audio), Movement (+ flashlight aim), HUD, Prompts,
                      Documents, Phone, HidingCam, Effects (nerve), Lobby, Ending
```

### Principles
- **Server-authoritative.** Movement speed, stamina, noise, perception, inventory and all interactions (ProximityPrompts) live on the server. The client only sends *intents* (sprint, crouch, flashlight, use item, struggle, hold breath, phone call).
- **State replicates through attributes.** Per-player values (Role, Nerve, Stamina, Battery, Signal, Hiding, Captured, Escaped, items) are Player attributes, so late-joining clients and UIs read one source of truth.
- **Procedural world.** The house is built by code from `World/Layout` data. It's deterministic, reviewable in diffs, and can be rebuilt for a restart without reloading the server.
- **Context injection.** Every service gets `init(ctx)`. The bootstrap wires them, builds the world, then calls `start()`. No circular requires.
- **Restartable sessions.** After an ending, `ctx.restart()` resets every service and rebuilds the world.

### Performance
- Rain is emitted on the client from a few large particle volumes around the house. It never renders inside the house. Low ground mist (big faint smoke puffs) follows the camera outdoors; Atmosphere fog does the rest.
- Walls and floors carry tiled image textures (`World/Textures`): damask, striped and floral wallpaper tinted per room, dark hardwood and parquet, marble and white tile, carpet, a subway-tile backsplash.
- Every model is built from parts by `World/Kit` (sofas with soft cushions, turned table legs, drum lamps, shaker cabinets, fridge, range, toilets, beds, trees, cars, the delivery man...). Decorative parts never collide or block raycasts; each model adds one or two invisible colliders instead.
- The AI thinks at 10 Hz. Paths are recomputed only on goal change, when blocked, or every 1.5 s during a chase.
- Light fixtures use `Shadows` selectively. Parts are anchored with minimal collision geometry.

### Audio
`Shared/Sounds.luau` holds the library. The storm is loud on purpose: heavy rain outdoors, rain drumming on the windows indoors, and close thunder cracks after lightning (three variations; the lobby runs its own storm). Almost every sound uses a Roblox-licensed **ProSoundEffects** asset (usable in any experience); the few still marked `Id = ""` (clock tick, popcorn, dog, heartbeat) are captions-only until chosen. The game falls back to built-in engine sounds where one fits, and **always shows a caption** (`[Footsteps above you]`). That keeps the game playable and accessible before any audio is imported.

---

## 7. Building & running

1. Install [Rokit](https://github.com/rojo-rbx/rokit) (or Aftman) and run `rokit install` to get Rojo 7.5.1 (7.4.4 silently drops Content properties: the creature's mesh and textures).
2. `rojo build -o HomeAlone.rbxlx` then open it in Roblox Studio. Or run `rojo serve` and connect with the Rojo plugin.
3. Game Settings: set **Max Players = 4**, enable **Spatial Voice** (optional) and **Studio Access to API Services** (not required).
4. Fill the empty `Id` fields in `src/shared/Sounds.luau` with audio from the Creator Store (rain loop, thunder, door creak, and so on).
5. Test: **Studio → Test → Clients and Servers → 2 players**. Set `Config.Debug = true` for fast acts and debug logging.

### Publishing
`rojo build -o HomeAlone.rbxl`, then upload it with the Open Cloud Place Publishing API
(`POST https://apis.roblox.com/universes/v1/{universeId}/places/{placeId}/versions?versionType=Published`,
header `x-api-key`, body = the .rbxl as `application/octet-stream`). Before uploading, run
`python3 tools/place_flags.py HomeAlone.rbxl`: it sets `AssetService.AllowInsertFreeAssets`, which Rojo
can't write yet. The game needs that setting to load free Creator Store models for props
(`World/Props.luau`: the popcorn bowl, the broken plate, plates, mugs, the fruit bowl, pumpkins,
flowers and the kettle). Anything that fails to load keeps its hand-built version. Use `versionType=Saved` to upload
without making the version live.

### Tuning quick reference (`src/shared/Config.luau`)
- `TimeScale`: multiply all act durations (0.25 for fast test runs).
- `Acts`: min/max minutes per act.
- `Intruder.*`: speeds, sight ranges, chase limits, grab range.
- `Help.*`: police response timers.

## Proper weapons, a card that fits, whole avatars (v166)

- **The rolled weapons are real models.** Each `Config.Weapons.List[k].Model` names a textured Creator Store mesh (checked for scripts
  and private meshes): a bat with nails, a fire axe, a Daedric dagger, a glowing cyan katana, a purple laser pistol, a red-and-black
  reaper scythe, the Slap Battles glove, a rainbow blaster. ToolService loads them once when the server starts, pulls every part out
  of its container (three are Tools), keeps only meshes and textures, and fits it to the hand with `shared/WeaponFit` (its length axis
  and tip, the grip point in its box, a turn about its length, a pre-turn for a crooked model, a gun pointing ahead). The fitted copy
  goes in ReplicatedStorage.WeaponModels. Until a model has loaded, the v161 block model is used. The glove keeps an invisible Palm box
  for its slap. The roll's strip and the hotbar show each model's thumbnail (`rbxthumb://type=Asset`), preloaded; when the spin stops,
  the strip gives way to the weapon you got turning in 3D, in the same spot (top third).
- **Seen more:** the 🎲 tile flashes gold as the hunt begins and when he comes after you, if you carry no weapon (45 s apart). The
  Starter Pack adds a free Weapon Roll (spun at your next night's start), never where PolicyService restricts paid random items (the
  lobby checks that now too).
- **Cards fit the screen.** The survival tips ("HE'S IN THE HOUSE", at the start of the hunt) were five long bullets; translated, the
  card ran off a phone's screen and couldn't be closed while he hunted (two downvotes). Four short lines now; every Notice card
  shrinks itself to 92% of the screen's height and has a ✕.
- **Whole avatars.** The house scales characters to 6.1 studs; ScaleTo only scales what's there, and it waited at most 6 s for the
  avatar, so hair, faces and heads that arrived later stayed small inside the bigger body ("wheres my hair and face bro??"). It waits
  up to 30 s for the appearance now. The lobby lets you zoom right in (the 9-stud minimum only for the first second).
- **Smaller fixes:** the low-nerve camera tremor (a console player: "my screen moves by itself") is a fifth as strong and only near
  the bottom; a first night on Normal allows one more heartbeat miss (40% of first-night heartbeats failed); during the attic climb
  gap he walks to the ladder's foot and waits instead of a failed route.

## The jumpscares, in your face (v167)

The owner: "Jumpscare looks terrible i don't even see him. Make it so that he comes up to your face and shakes and screams."
- **Jumpscare Everyone** (`Prank.scare`) no longer draws him in a ViewportFrame (a copy of whatever model of him was nearby: in the
  lobby, the far watcher, often not loaded; his skinned body didn't show in a viewport). He's his real 3D body, built on the device from
  ReplicatedStorage.Assets.Creature, placed in the world in front of the frozen camera: the room goes dark (Lighting / Atmosphere
  darkened, restored), he stands a few steps away in a cold light, rushes you in stop-motion, then shakes and screams with his face an
  arm's length from the lens (jaw open, red pulses, layered screams, a buzz), a hard cut to black, then who did it. ~2.5 s.
- **The capture jumpscare** aims at his eyes (it aimed at the old creature's maw, his throat on the v156 body), ends 1.45 studs from his
  face, and lasts 1.7 s with repeated lunges and a second scream.
- **v168 (the owner: "faster and scarier")**: Jumpscare Everyone runs ~1.5 s: two flashes of him in the dark, a 0.12 s lunge, then he
  thrashes against the lens (head whipping, a blur punch, a second scream, the lamp buzzing). The capture jumpscare is 1.3 s with a 0.1 s
  slam. **The lobby's circles** have a floodlight gantry behind them: two poles, a crossbar, one big lamp aimed at each circle.

## Player height (v169)

The owner: "Why is player so tall now". The house scales characters up to a grown-up's height (`PlayerStateService`). v166 made it
wait for the whole avatar (late hair and faces stayed small otherwise), which also made the scale stick, so everyone stood the full
6.1 studs, and its measurement used the Head part found at spawn, which could be stale by then and push the scale to its x1.4 cap.
Now the height is measured from the parts there at that moment (head top to feet), a reading outside 3.5-9 studs is ignored, the
target is 5.6 studs and the most it scales anyone is x1.2. Test `height_test`.
- **v170 (the owner: "jumpscare other people in the server only, not the user")**: the buyer of Jumpscare Everyone isn't scared any more
  (v165-169 they were), only told how many they got; the admin panel's "Jumpscare Everyone (just me)" is the way to see it.

## The roll in the lobby, the 200-likes code, the traffic cliff (v171)

The owner: "Analyze all game and gamepass statistics and improve each. Give ways to increase player count", then "Player count dipped
a lot (peaked at 1350 now 30)". The logs (versions 165-170, a 5,000-key sample: 53,438 lobby visits, 4,932 nights, 9,921
players-in-a-night) show traffic climbing for 38 hours after the last publish (15 Nov 14:40 UTC) and then dropping tenfold in one
hour (17 Nov 05:00 UTC: 433 lobby visits an hour to 50). Over that hour no script errors appeared, quit rates held and nothing
in the game changed, so Roblox's recommendations stopped sending players. A bug would show up in the logs. Rating then: 201 up / 224 down (47%).

- **🎲 ROLL in the lobby dock** (`Dock.Order.Roll`, client `WeaponRoll` in lobby mode): the Weapon Roll sold 614 of 1,419 windows
  (43%, the best rate of anything) but was only seen in a night. The same odds window, saying the roll spins when your next night
  starts. The lobby server saves it as a roll credit (`Stats.addRollCredit`), shown as a number on the icon (`RollCredits`
  attribute). Never shown where PolicyService restricts paid random items. Test: lobby_client_test.
- **Code HIDE** (400 coins) for passing 200 likes; the CODES panel's next milestones are 250 · 500 · 1,000.

## ENDLESS (v172)

Why: the story is good once or twice; about 1 player in 100 came back another day and 15% pressed ANOTHER NIGHT. ENDLESS is the
reason to play again: a time to beat.

- A fourth box in the vote, open to anyone who's finished a night (the server checks). It wins only with more votes than each other box.
- The power's out, every outside door is nailed shut, no texts, no police, no Mrs. Okafor, no attic call. He comes after
  `Config.Endless.Grace` (12 s). A level every `LevelTime` (45 s); his numbers slide from Normal's (1) to NIGHTMARE's (`TopLevel` 10).
- Supplies: up to two boxes out at once on the checked candy spots, far from everyone, each with a "!": 6 coins and an energy drink,
  firecrackers, pepper spray, a taser or (5%) a rocket. Opening one is heard.
- Caught: 45 s to struggle free or be freed, then he's back. Caught again: out. The run ends when nobody's left. A revive carries on,
  but the record is the run up to the capture.
- Pay: 10 coins a minute (30 minutes at most), 25 for a new record (2 minutes at least). Record: `StatEndless`, the `Endless_v1` board.

## Into the hunt sooner (v172)

Most who gave up on the blackout did it 20-80 s in, alone in the dark before he'd come. `Config.Director.HuntDelay` 35 → 15 s. He stops
and stares before every loud run (it had fired 0.01 times a player), and a due surprise may cut into a quiet chase.
His wedging (~16 a night): Roblox's Humanoid keeps turning collisions back on for his head and torso, and his head ran into every door
frame and arch. Everything of his but the root box is now in the `IntruderGhost` collision group (DoorService), which touches nothing.

## Winter event (v172, until 5 Jan 2027 12:00 UTC)

- `Economy.Winter`: presents (`Gifts`, saved like the Halloween candy). Five a night in the house (`Layout.CandySpots`), two for surviving,
  one a day under the lobby's tree (`Present` = the day it was last opened). 3 / 10 / 20: Northern Lights (flashlight), First Snow (trail),
  Naughty List (title). Code SNOW: 500 coins + the title Snowed In.
- `World/Frost`: a pass over the finished world by part name: snow on lawns, roofs (a slab on top: the attic still sees wood), trees, cars; ice
  for puddles and the flooded road; fallen leaves, pumpkins and mums gone. Also the tree, snowman, presents, stockings, lights, icicles and
  footprints; `World/Props` swaps in Creator Store models for the tree, snowman, wreath and presents.
- `shared/Winter`: every rain / flood line becomes snow, once, at start-up on both sides.
- The snowman stands nearer the house each act, only while nobody's outside. No sound, no pointer: acts I-II stay quiet. In the hunt the
  dead tree lights up once for ~2.6 s, with a few notes of the music box, when someone's in the room.
- Client: flakes in a box that follows the camera outdoors, and in four bands past the windows; no rain sound, more wind.

### More Christmas (v176, same dates)
- **Bells and holly:** he has a sprig of holly in his hat and sleigh bells on the lantern (`shared/Festive`, `Rig`). Every step is a jingle
  (every other one in a run), so you hear where he is; when he stands still there's nothing. Captions say so.
- **Milk, cookies and Lily's letter** by the fireplace (`Frost.cookies`): 5 / 3 / 1 / 0 left as the acts go by, only changed while nobody's in the
  living room. After the blackout the letter has an answer underneath in his handwriting (documents `SantaNote`, `SantaAnswer`).
- **Names on the stockings:** DAD, MOM, JAMIE, LILY, and "me" on the fifth.
- **The present nobody bought:** put beside the tree in the Guest act while the room's empty. Solid to players, not to him. Three knocks from
  inside the first time someone's within 13 studs. Opening (hold 1.2 s) is optional: lid, music box, he rises for everyone in the living room (not if
  the real one is within 24 studs), bows, and is gone (v188: no lunge). -14 nerve, a door-slam's worth of noise, then `Economy.Winter.Box` (2 presents, 40 coins) each.
- Night log: `Letter`, `GiftBox`. Test `winter_test`.

## Routes to somebody above the floor (v176)
- A goal well above the floor of its room (ladder, hatch, the top of a cupboard) is planned to the floor under it. If he's on an island of the
  survey himself, `NavGrid.findPathOff` starts the route from the nearest spot within 7 studs that belongs to the goal's area (`Stats.Off`).

## The Lodger (v174; replaces "A man, not a creature")
- **Who you see:** a gentleman, about 9.4 studs with his hat. Long black mourning coat, waistcoat, dark red tie, white gloves, hard leather
  shoes, a top hat. A calm porcelain face, broken once and mended with gold; two black hollows with an ember far inside. A candle lantern.
- **How he behaves:** unhurried, upright, one hand behind his back; now and then the head ticks a few degrees over, or turns right round.
  He **bows** before he runs at someone who can see him (`Glare` state, gait `Bow`, `Intruder.GlareFor`). Running: long even strides, the coat
  behind him, the free arm out. Stunned he goes down on one knee. Only the scream breaks the calm: the porcelain opens into a long black mouth.
- **How it's built:** `assets/Creature.rbxm` from `tools/creature/make_lodger.luau`: an invisible `Body` MeshPart with 60 bones, 4 skinned pieces
  (coat, trousers, hands...), and rigid props held by Motor6Ds off the body. `shared/SkinPose` poses bones and props together
  (`bindProps`, `propFrames`, `placeProps`), so the server figure, the client, the jumpscares and the reels all move the same way.
  The client waits for every prop (`Props` attribute) before it takes over; the lantern's PointLight casts shadows, its own frame doesn't.
- **Sounds:** hard heels, `LanternRattle` under his runs, glass (BoneCrack) and ice (BoneRun) cracking, `ManWhisper`. No growls.

## The grand house (v174)
- One row per room in `World/Finish` `PALETTE`: paper, panels, trim, curtains, `Gilt` (brass bead on the rail, valance and fringe). Art deco fans on
  emerald in both halls, ivory damask downstairs, sage kitchen, pale tiled baths, walnut kept to the den and Dad's office.
- Marble checker (`Textures.Checker`) in the ground hall and bathroom; darker parquet upstairs.
- `Kit.candelabra(parent, cf, h)`: three candles, one flickering shadow-casting light, off the house's power: islands of light in the blackout.
- The mirrors hang on the taller tiles (Interior: MasterBath, HallBath), so the steamed writing stays in the open.

## Join the community (v175)

The owner's Roblox community (AlderLane Games, `Config.Community`). `CommunityService` (both places) asks Roblox who's in it
(`InCommunity`; unknown shows nothing) and whether they may be asked (`CommunityAsk`: 3 days since the last ask, 4 in all, saved as `Comm`
with their coins). Roblox's own join window opens by itself as a night starts, once the opening shot is over and you're in your own eyes
(not on ENDLESS or skip-to-the-blackout nights: he's seconds away there). A 👥 icon (lobby) and a "Join us" pill
(result card) stay until they're in. Joining is always Roblox's own window (`PromptJoinAsync`); the server checks it
(`GetGroupsAsync`, uncached) before the one-time 100 coins.

## A hunter that reaches you (v177)
The owner's screenshot: him standing at the top of the ladder doing nothing. What was wrong, and the rules now:
- **Corners.** Roblox's `MoveTo` calls itself done about a stud short of its point, so at tight corners he stopped short, never counted the corner as
  passed and "wedged" (~24 times a night live). He's now sent 1.6 studs past each corner (`Navigator._moveTo`, `PAST`). `navsim` stops short the same
  way (env `REACHED`), so the harness shows this kind of bug.
- **Cut-off spots.** The survey knows which floor pieces are the house's and the attic's (`NavGrid.onIsland`, `floorNear`). Standing on anything
  else (a crate, a shelf, the car) he hops down to the nearest real floor on the way to you (`OnHop`, stat `Hop`), in sight, no teleport.
- **Routes end on your side of the wall and on your floor** (`clearLine`'s end height, `snapSeen`).
- **You, up on something.** If he can't stand where you are he comes as near as he can, looks up at you for 0.9 s, then pounces (`REACH`, `perched`,
  `pounce`). No grab goes through a wall.
- **The attic.** After the climb he goes straight for whoever's up there (`climbInto` then `goFor`); `ClimbGap` 3, `CampAfter` 12, `DropGrace` 14.
- **Outside**, when PathfindingService has no answer he walks his own route round the house (`around`, stat `Around`).
- Freed players are left alone 22 s, with a 28 s grace (`FreedLeaveAlone`, `FreedGrace`).
- Checks: `navai_test catch <seed> <trials> [house|chase|attic|attic2|island|perch]` (does he get to a player there, how long, any wedge),
  `navai_test safe` (is there a place he can't reach you). `NAVGRID_CACHE=<file>` keeps the survey between runs: delete it after changing the house.

## The Lodger's dress, second fitting (v177)
A top hat that sits on his head (it cut into his face), black hair tied back with a red ribbon that streams in a run, a starched shirt front, a
garnet tie pin, a dried rose on the lapel, brass buttons and a watch chain. Costume parts hang on `Weld`s with an explicit C0, never
WeldConstraints (those kept the pose the parts happened to be in). The shirt's strips follow the suit's own skin weights (`Blend`).

## The house and the street, v177
Woven rugs, a mosaic and an octagon-tile floor, bare boards and lined gables in the attic, a brick cellar, bare winter trees in the yard and the
lobby, and the hole in the wall by the stairs closed. The lobby has its own **ENDLESS** board (longest survived) with your own best under it.

## Real cars (v178)
Every car was built of boxes; the police car was four. Now (World/Props, `Fit = "depth"`: as long as our own, which stays as the collider and the
fallback): Mom's burgundy sedan in the garage, a sage-green 1930s saloon on Mrs. Okafor's drive, slate-blue ones on the street and for the pizza
man (his sign on its roof), a weathered gray step van at the curb, a black-and-white cruiser for the police with lamps that flash. 140 to
5,000 triangles each. `Kit.sedan(parent, cf, color, key)`; parts marked `PropKeep` stay visible on the model that takes over.
`World/Drive` takes the pizza car and the police down the lane, past the parked van (they drove through it), and in to the curb. The pizza car no
longer sinks 2 studs into the road as it drives. Test `cars_test`; look at them with `POLICE=1 lune run stage_dump.luau`.


## Haunt him: dead, not gone (v183)
Why: on place version 181, 57 of 132 players who quit in the hunt were dead, a median 13 s after the death card; 141 of 223 deaths came with friends
still in the house and a median 45 s of night left to watch. Now the dead have something to do for them (`HauntService`, `Config.Haunt`):
- **👻 HAUNT HIM.** On the death card ("HELP YOUR FRIENDS") and in the spectator's view (the button counts its wait down: 5 s after dying, then every
  25 s). The server picks the spot: far from everyone who's left (22+ studs), not where his way there goes past one of them, never the last
  place again. A noise, and he goes to look (`Intruder.lure`), stands about puzzled for 4 s, says something now and then, and hunts on.
- **It's a favour, not an off switch**: when he can see someone (or is at a door, stunned, carrying) he's **busy** and it can be tried again in
  5 s. Listening at a hiding spot he does leave it.
- Not in ENDLESS (its times are records), not in the last run, not while a friend is him (Become Him).
- The spectator can watch HIM as well as the friends. +30 coins if a friend gets out of a night you haunted (`Economy.Night.Haunted`).
- The revive offer stays right under the headline; this button is below it. Night log `Haunt` (the room, or "Busy"); pull_stats prints
  how many of the dead used it and how long they stayed. Test `ghost_test`.

## New Year's Eve (v183)
29 Dec 2026 to 4 Jan 2027, 00:00 UTC (`Economy.NewYear`), on top of the winter event, then gone by itself:
- The evening's clock runs up to **11:59**, and the blackout comes on the stroke of midnight: 5, 4, 3, 2, 1 on every screen, HAPPY NEW YEAR, and on
  zero the power goes (`Cutscene.lightsOut` with `Count`, client `NewYear`).
- **Fireworks** over the street from then on: colour bursts through the windows of a dark house (heavy for 14 s, then every 7-16 s); in the lobby too.
- He wishes everyone a happy new year from downstairs before anybody thinks a word; four more lines of his in the hunt.
- A survived night gives the title **Survived 2026**.
- It's a dressing of the blackout that was there anyway: no extra scare before it (v144's rule). Test `newyear_test`.

## Slam the door on him (v182)
Why: on place versions 180-181, 545 of 600 players who reached the dark were caught, 338 of 466 first captures in open chases: once he ran at
you there was nothing to do but run. Now there is (`Config.Slam`, `DoorService`):
- **The offer.** He's within 45 studs and after you, you've just come through a door (within 9 studs of it, on the far side from him, him at
  least 3.6 studs from it): a SLAM 🚪 button beside SPRINT / CROUCH on touch, a red-edged "Q SLAM THE DOOR" box on PC (Y on a gamepad). The
  server decides who's offered what (player attribute `SlamDoor`); the client only asks.
- **The hold.** It shuts in his face. He stops at it, knocks (three, politely), then puts his weight on it twice, the door jumping, and it
  bursts open: 3.4 s on Normal, 2.4 Hard, 1.6 NIGHTMARE. He never walks round: `Navigator` waits at a braced door (`AtDoor`, stat `Held`) and leaves it
  if somebody easier shows up. The same door holds again only after 20 s. Closing a door on him with its own prompt counts too.
- It buys a hiding spot, not the night: 3.4 s at your sprint is ~58 studs.
- **He bows more.** The bow before a run was seen 0.06 times a player: a run now breaks off for it when you turn and see him from 16+ studs (45 s
  apart), and his lantern counts as light, so being seen in the dark works.
- **The attic is findable and fair.** The unplugged booster blinks red and beeps every ~2 s while someone's up there (green once it's in); 40 s of
  peace while it's unplugged (was 22); 8 s more after the dropped call on a first night.
- Night log: `Slam` (the door), count `SlamAsk`. Test `slam_test` (every door, both sides; two halves).

## The pizza man, without the waiting (v181)

The logs had a median 29 s between the last chore and the doorbell, then 68 s of him talking.

- `Director.pizzaDue`: once the pizza is ordered, his car sets off when **one step is left**, not when everything's done, so the bell rings about as you
  finish. The act then waits for that last step (or for the act's Max) after he's gone.
- **A tap moves a line on** (`DialogueChoice` with 0): the box itself is the button ("tap ▸", "press 1 ▸", "X ▸"), first to have the whole line, then for the
  next. Anyone in the conversation can, a line stays up at least 0.6 s, and a tap never answers for you: the choices ignore the first 0.35 s.

## The leaks (v180)

What the logs of v171-179 said players were losing time and nights to, and what changed.

- **The menu on the fridge.** It hung 8.4 studs up, at the top edge of a phone's screen. It's at eye level now, 1.45 x 1.95, with TONY'S PIZZA, a pizza and
  the number drawn on it (`Interior` `menuFace`), Mom's note above it. The fridge's "Open" prompt sat in the same place and stole the tap: it's off until the
  menu has been read or the Evening is over.
- **His own doors.** Every door slam was one noise for whoever made it, and he is drawn to loud ones: running through a door re-aimed his charge at the door
  behind him. `Doors.open(door, byWho, fast, by)` now says whose noise it is: a player's is "Door" (with the player as its source), his, the police's and the
  house's are "Intruder", which he ignores. figure_test "his own doors", navai_test `enter`.
- **The attic call is worth making.** Mrs. Okafor's fallback call waited only while the booster was out, then came at once. `AtticRun.okaforWait()`: 60 s
  while it's out, never within `Config.Attic.OkaforAfterPlug` 50 s of plugging it in.
- **A first night's second chance.** Freed on Normal with no finished night: +16 s of grace and +18 s in which he goes for somebody else. Not on Hard,
  NIGHTMARE or ENDLESS.

## The house's own voice (v179)
Client `HouseVoice` (after the blackout, on each device, never music) and `Dread`:
- **Places sound like themselves**: drips by the cellar's sump and in the bathrooms, wind in the attic and under the front door.
- **The old valve radios** (kitchen counter, cellar workbench, attic; tag `HouseRadio`) hiss to life as he comes within 44 studs, louder the
  closer he is, dials glowing: a radio starting in the next room tells you where he's walking.
- **He's overhead**: on the floor above and within 20 studs, the boards creak where he steps and dust falls from the ceiling.
- **The clock stops** while he's within 24 studs of it.
- **The hush**: when he's seen you and bows (`IntruderState` Glare), the rooms, radios and room tone all drop out for 1.7 s, and a waterphone
  sounds from him (server `glare`).
- **He knocks**: at your hiding spot, three polite taps first; then the breath, then his line.
- Thirteen more noises off (pipes, beams, a long door, a chair dragged, a chain, whispering wind), every 9-21 s, rarely the same twice running.
- Before the blackout only a far, quiet settle or pipe every 45-85 s (acts I-II stay quiet).

## Somebody at the piano (v179)
Once a night, from 30 s into the dark (`Director/Piano`, `Config.Director.Piano`): with nobody in the living room, somebody to hear it and him
34+ studs away, a slow, flat piano starts and goes on for up to 44 s. Whoever comes to look (in the room within 21 studs, or by the kitchen
arch; not from a hiding spot) sees him on the stool, his back to them, hands on the keys. The music breaks off, his head comes slowly round, he looks at you
for a second, and the light he sits in goes out: nobody there (client `Effects.piano`; gait `Piano` in SkinPose; v188: no slam, no lunge). It's
a scare, not a catch. Everyone else only hears it stop. It breaks off if the real one comes within 24 studs. Night log `Piano`. Test `piano_test`.

## The house, refitted (v179)
`World/Refit` + new Creator Store stand-ins (`Kit.standin`; ids and triangle counts in Props): an upright piano with a candelabra and stool in the
living room; the den's pool table under a green lamp; the office's deer head, typewriter, globe and gramophone; a marble bust in the front
hall; the cellar as a wine cellar (racks, larder, barrels, crates, dressmakers' dummies, a wheelchair, sheeted furniture, a cast-iron boiler)
on dark slate; claw-foot tubs and marble washstands; carved wardrobes; radiators; the attic's old dolls, steamer trunk, birdcage and
gramophone; bare brick in the garage, a tool chest; a gas grill out back. At the blackout a coat and top hat nobody owns hang on the front
hall's stand (`Refit.uninvited`). `Props` entry `MeshOnly = true` keeps only a model's meshes. Curtains hang in front of the window sills now.

## One thing to do (v184)
The owner: the start was "a bit complex with the way everything is shown. I mean the quests. There's too many exclamation points
everywhere. Make it only at the immediate quest location. And make the objective box much clearer and like the first thing you see."
- **One box, top centre**, in the free middle of Roblox's top bar: a small red line for what it's for (with 1/2), the order itself big under it,
  the distance and floor on the right (or the police clock). It arrives bright, black on white and a fifth bigger, for a few seconds, then
  settles dark. With the chat open over it, it docks at the right under JOURNAL / PHONE. Nothing arrives behind the opening shot, a cutscene,
  the vote or a card. The whole list lives in the journal; tap a line there to track it.
- **One "!"**, on the step in the box (`Markers.pick`: the nearest spot when there are several, the marked one kept unless another is clearly closer).
- What takes the box: `Urgent` in Story.Tasks (GET OUT 5, HIDE 4, a friend tied up 3 after 8 s, SURVIVE 2, the door / check upstairs 1), then the one you
  track, then the first main task, then optional ones (client `HUD.focusObjective`).
- Step texts are orders that fit one line on a phone, with the place in them. No "New objective" notes, no act I chapter card.
Tests: client_test ("one marker"), shop_test.

## Game passes you can see (v184)
From Sales_v1: once a pass's window opened, about half bought (battery 14 of 26, head start 11/21, marathon 10/20, taser 9/17), but almost
nobody opened one: a text list two taps deep in the lobby shop. No price changed.
- **Pictures**: every pass has a rendered icon that survives Roblox's round crop (`marketing/passes/render_icons.mjs`, `make_v184.py`).
- **The shop** is cards on three shelves (Config `Groups`: SURVIVE HIM / COINS & LOOK / WITH FRIENDS), VIP a banner on top; the whole card is the button.
- **VIP holds seven passes** (`VIPIncludes`: Night Vision, Silent Steps and Head Start too): 118 R$ apart, 99 together.
- **Stands in the lobby** (`World/PassStands`): the taser, the rocket, VIP's crown and the admin tablet on plinths beside the front walk, name, use and
  price over each; the prompt opens Roblox's window; what you own says YOURS.
- **The right moment** (client `Offers`): one pass tile at a time, under a minute, three times a visit at most: Night Vision at the blackout, the Taser 6 s
  after you get free, the Battery as your light dies, Marathon the second time you're winded. The result card's one offer answers what went wrong
  that night ("He caught you 2 times. TASER"), before the Starter Pack and 2x Coins.
- **Bought mid-night, yours mid-night** (`ShopService.giveNow`), VIP's items too.
- The taser, rocket, goggles and flashlight in your hand are real models now (`Config.ItemModels`; the block ones are the fallback).

## From paint to film (v185)
The owner's reel shows one scene going from flat colour to film in twelve rendering steps. What each became here:

| step | here |
|---|---|
| noise, normal maps, roughness | `World/Grain`: MaterialVariants (colour + bumps + shine) out of one Creator Store pack (13538302090), loaded in the background with `LoadAssetAsync`, copied into MaterialService as `Attic_<key>`, then named on the parts. `Grain.rule` decides who wears what (Parquet, Mahogany, OldBoards, OldBrick, Flagstone, Carpet, Clapboard); the part's colour multiplies the material's. A surface only changes once its material is there. The papers and the marble stay pictures. |
| ambient occlusion | `World/Contact`: a soft round shade a hair above the floor under each piece of furniture (Roblox's own only runs at high quality) |
| HDRI sky | a moonlit, cloudy skybox (v186: see below). It's also what glass, wax and ice reflect |
| soft shadows, light shafts, particles | client `Moonlight`: the windows are tagged by World/House (`MoonWindow`: In, At, W, H, FloorY); the nearest few on your floor get a cool light from outside (the frame and curtains cut it), a soft beam and slow dust. 42% with the power on, all of it after the blackout; lightning flashes through them. 3 lights with shadows on a computer, 2 without on a phone, 1 on a slow device; a light fades out before it moves to another window |
| reflection | shine maps on the waxed floors; no real mirrors (Roblox has none) |
| glow through leaves | cloth lampshades glow while their bulb is on (`PowerService` glow) |
| motion blur | client `Lens`: starts at 170 degrees a second, 7 at most; not on phones or slow devices, off with the Shake setting |
| grade | the lit house a touch warmer and richer, the dark a touch bluer, no darker |

Also: low snow drifts on the lawns (`Frost.drifts`, the winter event only). Nothing here can be bumped into or seen by his senses. The stage dump
wears the surfaces too (part `gr`, shades in `shades`; `GRAIN=0`: without), film2 draws them from `tools/assets/grain.json`. Tests: grain_test, client_test.

## The night sky (v187)
The owner, twice: "The sky is just fully dark". v186 took the Atmosphere's haze away; the sky stayed black. The real cause: Roblox multiplies the sky's
picture by the time of day, and near midnight that's almost nothing (boosted 18x, the screenshot had our clouds in it). `World/NightSky`:
- **The engine's clock stands at noon (12.2)**, where the picture shows as it was painted: a night. The light makes the night: the sun is turned down to
  moonlight (`Brightness` 0.18 in the house, 0.22 in the lobby), from where the moon stood at midnight. The HUD's clock is the game's own.
- **No Atmosphere**: plain fog the colour of the picture's horizon (house 40-420 studs, lobby 30-290). It leaves the sky alone.
- Outside, the client's grade undoes the contrast that pushed dark tones to black. sky_test fails if anything sets the clock, an Atmosphere or a fixed sun.
- **Until 5 Jan**: moonlit clouds over snowy hills (Creator Store 8130035005). **After**: pale clouds over a low blue fog (94882066); the sun wears Roblox's moon there.
- Jumpscare Everyone puts the clock to midnight for its second and a half, so the sky goes out behind him; the dawn ending starts its own clock at 5.8.
- The ADMIN pill and its debug line moved to the top right corner, over JOURNAL / PHONE (they sat on the objective box).

## Round the corner (v188)
The owner: "The jumpscares that happen across the run are really bad... Make it so like we see him rarely peeking at us from a turn and when we
look at him he slowly goes away. And we can't see him after that." (The logs agreed: act I quits bunched at 45-90 s, right on the room scare.)

Gone: the room scare, HallStare, the yard figure, the figure at the window, the one behind you with a screech, the piano's crash and lunge, the
present's lunge. Left: being caught, the closet he waits in, the door that's yanked, and the bought Jumpscare Everyone.

- **What you see**: the hat, half a white face and a shoulder lean out from behind a door frame, quite still, no sound but a floorboard. Look at him
  and he holds your eye for 0.7 s, then slowly draws back (2.3 s; faster if you walk up to him). Two soft footsteps. Go and look: nobody.
- **How often**: once an act (`Config.Director.Peek`: 80 s into act I, 50 s into the next two), not in ENDLESS, and in the hunt only while the real
  one is 45+ studs away. If you never notice, he goes after 9 s and may try again.
- **Where** (shared `Corners`): both sides of both jambs of every inside door and arch, 70 in the house. Your own device picks one in front of you
  where he'd be wholly hidden and his face would just clear the frame, and fits how far he leans to where you stand.
- Server `Director/Peeks` (who and when), client `Peeker` (the peek itself; only you see him), gait `Peek` in SkinPose. The first time you think
  "Somebody was standing there." Night log `Corner` Seen / Missed (v189: also None, no corner fitted, and NoAnswer). Tests `corner_test` and
  client_test ("peek ok": from the server's word to the answer through the real controllers; v188 went out with it dead on every device).

## The night's words, in order (v188)
The owner: "the dialogue and its flow is really messy... the line the character says makes no sense." `flow_test` plays a whole night and prints every
line with its time; it fails if two land on top of each other or act II's thread is out of order.

- **Act II is one thread** (`Story.MomNews`, `Story.Okafor`, Director `thread`): the pizza man saw somebody at the window upstairs -> "There's nobody
  upstairs. ...I'm still locking the doors." -> Mom: channel 7 -> a man living in people's houses -> Mrs. Okafor asks Jamie if dad's friend is still
  staying -> he hasn't got one -> footsteps upstairs -> just the hatch -> Mom: get some sleep -> teeth -> the lights go. Each waits for the last to be read.
- **The pizza man**: about 8 boxes instead of 17, the question and its answers on one box, his own wording on a night alone (`Solo`).
- **One thing at a time**: texts count as talking (`Director.isQuiet`); friends only talk about what's true right now (`Need` on each scene); alone, one
  text from Riley instead of two; the role note is short and waits for the first thought; no line about the items you start with.
- **Reminders**: one in the character's own words, then the objective box lights up again (workspace `Nudge`) instead of a line reading it out.
- **Reactions** rewritten: most come after the blackout, when you know who's in the house. Short, and true for one player or four.
- **His lines** fit the Lodger: "Good evening." "Is this one taken?" "Don't get up. I'll come to you."

## Out of the bathroom (v188)
v184-187's logs: 223 of 528 captures were in the upstairs bathroom, most in the minute after the 911 call dropped there. On Normal, as the line goes
dead something smashes at the far end of the house and he goes to look (`AtticRun` drawAway, `Config.Attic.DrawAway`); the thought says so and says go.
Night log `DrawnAway` / `DrawBusy`. **v189**: in v188 he was "busy" on 50 of 75 drops: most calls drop 24-36 s after the blackout and he only
comes into the house at ~37 s. Now it smashes the moment he can fall for it, up to `DrawWait` 30 s later, and the thought then says "NOW".
