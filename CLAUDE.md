# someone lives in our attic. [HORROR] — project memory

Read this first, every session. It is the owner's standing instructions: what they want and how they
want it. It overrides habit and defaults. When something here and a later message disagree, the later
message wins — then update this file.

Design detail lives in `docs/GDD.md` (keep it current). Test notes in `tools/harness/README.md`.

---

## The owner, and the goal

- **You're in charge of the whole game.** The owner said so. Make the calls a good lead dev would make.
- The owner **plays on a phone (mobile)** and tests with friends. Judge every UI change at phone size:
  small, out of the way, nothing covering the middle of the screen, touch buttons tap-only (dragging the
  camera across a button must never press it).
- The owner posts reels on **Instagram** (several accounts) to bring players.
- **Goal: maximize players and engagement** ("a game that will get millions of visits"). Numbers so far:
  0 → 500 → 850 → 1.1k → 1.8k → 13.5k → 19k visits (2 Nov); **all ages since 2 Nov** (400 highly engaged players, the owner
  paid the 1,000 R$ publishing fee; the API reports AGE_RATING_ALL). Reels are what brought the traffic.

## How the owner wants work done

- **Go all out.** Big, thorough passes. Don't stop at the minimum; keep going until it's genuinely done.
  ("I ask you to go all out and you use only 9% of usage.")
- **Don't ask permission.** "Assume what I would ask for and improve it… do what you think is right."
  Only stop to ask when it's truly the owner's decision.
- **Make no mistakes / perfection.** Fix any bug or anything visually off you run into along the way,
  even if it wasn't in the request. Test properly before calling it done.
- Big requests: work **in sections**, carefully.
- **After every game change: test → typecheck → build → publish to Roblox → commit → push.** Every time.
- Be honest about what couldn't be checked here (you can't hear audio or see the real Roblox client).
- Replies: short and direct. Captions short and simple ("shorter like the original ones").

## Hard rules (never break)

- **Never spend Robux.** Badges only from the free quota: `tools/mkbadge.sh <Key>` (checks the quota,
  `expectedCost=0`). Icons in `marketing/badges/`, names in `tools/badges.tsv`.
- **The full admin panel is only for the owner** — UserId **915496194** (`Config.Admins`), checked on the
  server for every command — **and the owner's testers (v163**, the owner: "give my friends all gamepasses and the same admin panel I
  have so they can test for issues"): added / removed only by the owner in the panel's **TESTERS** tab (by username, lobby or night;
  saved in DataStore `Testers_v1`, plus fixed ids in `Config.Testers`; server `TesterService`). A tester gets the full panel (every tab,
  coins too) and every pass switched on (attributes only, nothing owned); can't manage testers, can't troll the owner or slap them, is
  kept off the boards; taken off the list, the panel goes and the passes fall back to what they own. **Admin panel pass (v106**, the owner: "a new gamepass for 249 Robux called
  admin panel… except maybe not the coins part and some other unfair stuff"): id 2044988494, 249 R$;
  buyers get the panel in a night without COINS/SHOP (no coins, candy, passes, paid gear, Become Him,
  saved credits) and no free revive; anything that changes the night only when everyone else in the
  server is a friend or has the pass; a night it's used on pays nothing and counts for nothing
  (`Admin.uncredited`: coins, quests, titles, badges, candy, nights, boards) and strangers can't
  match into it. Lobby: no panel for buyers.
  **Trolls (v149**, the owner: "Make admin panel have 'troll' abilities"): a TROLL tab (pick a player or EVERYONE): jumpscare, blind,
  whisper, footsteps behind them, shake, fling, launch, spin, freeze, trip, tiny / giant (15 s), bring to me / go to them, and in a night
  sic him on them, him right behind them, him looking round a corner at them (v188), flicker their lights (server `AdminService` COMMANDS.troll, client `Troll`;
  the victim sees "😈 trolled by <name>"). The owner anywhere (the lobby too, without the ones that need him); pass holders only in a
  night with friends (it counts as NIGHT_WIDE: that night pays nothing) and never on the owner. One troll per target per 1.5 s.
- **Paid random items (the Weapon Roll, v161) stay honest**: the real odds shown before buying, the spin lands on the server's roll
  with filler cards at the real odds (not uniform: equal odds put a Legendary beside your result ~44% of spins vs ~4% real, the
  same near miss; the owner asked for both, v161-162, declined), no staged near misses, not offered where PolicyService restricts paid random items.
- **The owner is left off all leaderboards.**
- **Revives are Robux only** (10 R$ product since 11 Oct; 25 R$ sold 0 of 35 deaths). No coin revive — it would kill Robux revive sales.
- Git: develop on the designated branch, `git push -u origin <branch>`. **No PRs unless asked.** No model
  names in commits/code. End commit messages with the Co-Authored-By / Claude-Session lines the session
  gives.

## Game decisions to keep (the owner asked for each of these)

**Lobby**
- Third-person, foggy (feels endless), minimal and monochrome. Quiet music.
- **v140 (the owner crossed out the title, FIND PLAYERS and How to play on the v138 lobby: "Do UI properly this is so
  bad.. Cut invite. Make everything smaller… Use only icons.."):** top left only a small **▶ PLAY** (into a group circle:
  alone, the countdown still takes you in) and two icons, 🏆 endings and ⚙️ settings. No title, no record line, no How to
  play, no FIND PLAYERS, no INVITE. The dock on the right is **icons only** (48 px, no labels; `Dock.add` keeps the name as
  an attribute), the coin pill and the 🎟️ RELEASE chip small. Text that pointed at a label now points at the icon (🎁, 🎟️,
  🔦, 🛒). Don't add text buttons back. **v143 (the owner: "UI should have names under them")**: every icon (the dock's and
  🏆 ⚙️) has its name in small caps under its tile (`Dock.LabelH`, `Dock.CellW`).
- **The first-visit welcome card (v155**, players: "dont teleport us in", "do not make us spawn in a game"): ▶ PLAY plus a quiet
  LOOK AROUND FIRST (`Notice` `Secondary`: closes it without queueing; the close key does the same). Its only button used to be
  PLAY, so closing it queued you and the circle teleported you 10 s later.
- **The queue bar (v158**, a tablet player: "Make it so you can leave the little server circles"): your circle's status and its
  ✕ LEAVE sit in a slim bar at the bottom centre (it was at the top left, where Roblox's chat opens on phones and tablets);
  a short circle says "friends: step in now". **v160**: the circle's sign and your queue bar say who's on it ("Starting in 9... ·
  Sam, Bo"), and a "👥 Name" tag floats over each of your Roblox friends in the lobby (client `Friends`, lobby mode).
- **Floodlights over the circles (v168**, the owner: "place a big light over the lobby circles that area is quite dark"): a dark gantry
  along the patio's back edge (two 20-stud poles at x ±33.2, a crossbar) with a big lamp aimed at each circle (SpotLight 4.5 / 42 / 62°,
  one with shadows) and a soft fill over the patio (LobbyServer). Look at it: `dump_lobby.luau` + `marketing/reel_source/tools/render.mjs`.
- Queue circles: white **outline** only, spread out so labels don't overlap. **Every circle counts down
  15 s from the moment someone steps in, 5 s once full; at 0 it teleports whoever's on it** (the owner's
  rule; no START NOW. v159, the owner: "Yes 15 secs. If it's full already start counting down from 5"; it was 10 s / 3 s,
  and 645 of 1,107 first-night act I quits were lone players sent in within 15 s of arriving). **v118: once in, you're held in (invisible walls only queued
  players bump into); ✕ LEAVE is the only way out** (the owner).
- Returning players get a small "BACK FOR ANOTHER NIGHT?" card (streak, daily reward, quests, NIGHTMARE,
  ▶ PLAY). The dock wraps into two columns. **Never offer Become Him in the lobby** (v119, the owner).
- Shop has a pulsing "!" to attract; donation board on the lawn.
- **Friends find each other (v124):** a Roblox friend's house you can still join shows a small "👥 Sam is in a house ·
  JOIN ▶" card at the top of the lobby (MatchService `friendHouse`, `FriendNights_v1`); the house reads "Bo is in the lobby:
  they can join you" (the quick quitters were players going back for a friend the countdown left behind).
- **Codes (v138**, the owner: "Like ratio is really low... 'Use Code RELEASE'"): 🎟️ CODES dock icon + a gold "USE CODE: RELEASE"
  chip under the coins (the newest code: **HIDE** = 400 coins since v171, for 200 likes; **SNOW** = 500 coins + Snowed In until 5 Jan; next at 250 · 500 · 1,000); RELEASE = 300 coins + the title Day One, once per player (server `EconomyService.redeem`, `Economy.Codes`).
  The panel asks for a 👍 ("new codes at 50 · 100 · 250 likes"); nothing is gated on liking (Roblox can't check it and doesn't
  allow rewards for votes). Next code: add to `Economy.Codes` when the likes reach a milestone.
- **Lobby look (v138**, "heavily rework the UI... particularly lobby"): dark glass, hairlines, the typewriter face for panel titles
  over a short red bar (`UI.Color.Blood`, the one colour). Top centre left free. (v140 cut the left column down: see above.)
- **Feedback mailbox (v123, the owner):** across the walk from the donation board, "📝 LEAVE FEEDBACK!"; its prompt opens
  Roblox's own feedback window (`Social.feedback`). Read what players send in Creator Hub → Audience → Feedback.
  **v143**: a 📝 Feedback button on every result card too (`Social.button "feedback"`, logged as `Feedback` in the night log).
  **v150 → v151**: a v150 box of our own was removed at the owner's word ("I don't want our own feedback system Roblox's is
  enough"): both buttons open Roblox's window. Roblox's feedback has no API: to have it read, the owner exports its CSV (Creator
  Hub → Audience → Feedback → export, top right) into `marketing/feedback/`. Don't build our own feedback box again.
- **No random strangers (v150**, the owner: "many people saying that the people joining your game randomly or joining others game
  randomly is really annoying"): `Config.Lobby.MatchStrangers` false: no circle joins a night under way, no night lists itself for
  strangers, nobody's told to follow a short group. You go in with who's on your circle; Roblox friends (the JOIN card) and invites
  still come in. Don't turn it back on without the owner.

- **Join the community (v175**, the owner: "Make a join the community pop up in game"): the owner's Roblox community **AlderLane Games**
  (id 974539287, `Config.Community`). **Roblox's own join window opens by itself as the night starts** (the owner: "Cant you just do this
  Roblox prompt automatically. And I want it to pop up right when they start playing (after teleport)"): no card of ours before it; after
  the opening shot, never on a night that starts in the dark. A 👥 JOIN icon beside 🏆 ⚙️ and a "Join us" pill (in the result card's Favorite
  pill's place) until they're in. At most every 3 days, 4 times in all, never to members; +100 coins once (Roblox's advice: keep
  join rewards small, badly timed asks earn dislikes). Server `CommunityService`, client `Community`, saved `Comm` in Economy_v1, test
  `community_test`. The game itself is still on the owner's account (advice given: transfer it in January, not at Christmas; it may cost the
  1,000 R$ all-ages fee again).

**HUD / text**
- Monochrome, bold but smaller text on dark boxes. One message at a time — never several in a couple of
  seconds; lines must not arrive late or out of order.
- Onboarding: one notice with OK, then the character **thinks out loud** (big text, ~5 s each) to say
  what to do. Multi-step tasks.
- **One thing to do (v184**, the owner: "too many exclamation points everywhere. Make it only at the immediate quest location. And make the
  objective box much clearer and like the first thing you see"): one box at the **top centre** (the order big, bright for its first seconds, then
  dark), **one "!"** at that step's nearest spot, never one per task. The rest of the list is only in the journal (tap = track). `Urgent` in
  Story.Tasks decides what takes the box. Step texts: an order, one line on a phone. GDD "One thing to do (v184)".
- Roblox's standard ProximityPrompts for interactions.
- **Bodies move (v147**, the owner: "make animations for everything like brushing and peeking out and all things"): every
  prompt action, the phone, the 911 call, the drink and being tied up pose the player's R15 arms on every screen (shared
  `ActPose` + client `Actions`, IK on each avatar's own joints; server attributes Act/ActAt/ActHold, PhoneOut); in first
  person your arms show and the camera dips. New prompt actions: add a keyword to `ActPose.Keywords` (actpose_test lists the
  house's prompts).
- **PC is not a big phone (v104**, a player: "unnecessary mobile UI for pc"): with mouse and keyboard
  the HUD stays ~real size (`UI.rescale`; touch/console keep the big one), the heartbeat shows Q / E key
  caps, no "tap" wording. Look at layouts with `ui_dump.luau` + `tools/assets/ui_preview.mjs`.
- **No invite or Starter Pack buttons in the house, no standing lobby lines on the HUD (v126**, the owner: "UI is
  cramped... this 'lazytoast is waiting in the lobby and can join you'... remove that"): only "N players on their way"
  while someone really is. The Starter Pack window opens by itself 6 s into a night (never on the result card).
- **Usable items are Roblox tools in the hotbar** (equip, click / tap to use; v94, the owner). **Our own
  hotbar since v109** (the owner: "only 3 items got in hotbar"; Roblox's shows 3 on a phone): client
  `Gear` draws a slot for every item, sized to fit; Roblox's backpack stays off.
  Touch buttons are only SPRINT and CROUCH (plus BREATH/LEAVE/STRUGGLE in context).
- **v152 (players' feedback, a PC downvote: "Way too many UIs overlapping, not enough time to read anything")**: nothing of the HUD
  shows under a result card (out early, the card sat on the objective, notes and act label: `HUD` root hides while
  `EndingUI.isShowing()`); notes 4 s apart, up 7 s, two on screen at most; the card's Starter offer is one short line.
  **LEAVE TO LOBBY** in the house's settings (from the journal; two taps; a player: "how do i leave it"). **v160**: **I'M STUCK** beside
  it (a player: "I get stuck"; it was only in the journal): a step onto the nearest walkable spot of his survey, refused while he's
  within 18 studs (the old version moved you to a patrol node, a room away: a free escape), logged as `Unstuck` with the room. The
  hotbar hides under a result card too (it sat on the card's bottom line), the hiding/struggle hint sits 16 px up (an iPhone's home bar). Look at the card:
  `ui_dump.luau card|card_dead pc|touch` + `ui_preview.mjs`.
- Secret-ending HUD is one slim bar at the top (it was "way too big" before).
- **Buy buttons on the right (v165**, the owner, a screenshot with chat open: "only the clickable UI needs to move the time and info
  can stay. Also the UI kinda blocks my joystick... The animation of it going down is laggy"): the 🎲 / 🚀 / 😱 / BE HIM / night vision
  buttons live in `HUD.OfferColumn`: small tiles (icon, short name, price; `HUD._tile` draws whatever Text a controller sets) in a grid
  stacked up from just above the touch buttons (`MobileControls.clusterTop`), as many columns as the room under the objective needs; on a
  computer, bottom right. The clock / room / items stay top left (chat may cover them). The lobby's PLAY + icons slide **right**, beside the
  chat window (`ChatDodge.register(menu, "right")`, a Quint tween), never down onto the thumbstick. Roblox moves none of a game's own UI for
  its chat. New buy buttons: parent them to `HUD.OfferColumn`.
- **Out from under the chat (v164**, the owner: "the chat box hides some UI when opened. Make it so that that UI moves up/down when chat
  box is closed/opened"): client `ChatDodge` watches Roblox's chat window (GetCore "ChatActive", else the window's size; where it is from
  ChatWindowConfiguration / ChatInputBarConfiguration AbsolutePosition + AbsoluteSize) and slides what's under it down to just below it,
  back up when it closes: the house's clock / items column with the 🎲 / 🚀 / 😱 buttons (HUD, `offsetFor`, eased), the lobby's ▶ PLAY +
  icons (`register`). New top-left UI: register it too. Preview: `CHAT=1 lune run ui_dump.luau <scene> touch`; test `chatdodge_test`.
- **Less talk (v139**, a PC downvote: "bro too many voicelines, crappy jumpscares"; the owner: "reduce the amount of
  information constantly coming and make it more relevant"): thoughts are read, not spoken (`Config.Thoughts.Spoken`); his
  voice lines rare (`Story.HisLines` Gap 35, each kind 60-150 s; Sense no longer forced); the friends' banter one per act + 2
  reactions a night; a scare's reaction line at most every 45 s per player (`Director.react`, `ReactGap`); no room-entry lines,
  no flavour act lines, act IV opens on one line, no "Someone flipped the main breaker" banner, no in-house invite nudge,
  filler texts cut (Mom landed, Dad, Riley's mom); idle hints 45 s first, 120 s in the hunt; **sound captions ("[Joints
  cracking]") off unless turned on in Settings** (saved `Captions`). Don't add lines that only narrate what the player just saw.

**Pacing / story**
- **v188 — HE LOOKS ROUND CORNERS (the owner: "The jumpscares that happen across the run are really bad... Make it so like we see him rarely peeking at
  us from a turn and when we look at him he slowly goes away. And we can't see him after that")**: once an act his hat and half his face lean out from a
  door frame; look at him and he slowly draws back, and there's nobody there. No sound but a floorboard. The room scare, HallStare, the yard and window
  figures, the one behind you with a screech, the piano's and the present's lunges are **gone: don't bring pop-ups back** (this overrides v132 / v141 / v144 and
  "new scares should be this kind: seen, sudden, loud, gone"). Kept: being caught, the closet ambush, the yanked door, Jumpscare Everyone. Shared `Corners`, client `Peeker`, server
  `Director/Peeks`, `Config.Director.Peek`, test `corner_test`. GDD "Round the corner".
- **v188 — THE NIGHT'S WORDS (the owner: "the dialogue and its flow is really messy... the line the character says makes no sense")**: act II is one thread, each
  thing the reason for the next (the pizza man saw somebody upstairs -> lock up -> the news -> Mrs. Okafor's "dad's friend" -> footsteps -> the hatch -> Mom's
  goodnight -> teeth -> dark). One line at a time, true for one player or four, never the objective box read out loud. **After any change to dialogue run
  `lune run flow_test.luau 1` and `3` and read the output.** His lines are a polite old gentleman's. GDD "The night's words, in order".
- **v144 — TWO SCARES BEFORE THE BLACKOUT, NO MORE (the owner: "Way too many scares there is like one every single room. Also
  they aren't even scary. Check doors that is your only reference. Make it 1-2 scares the whole run before blackout.")**: acts I-II
  are quiet, Doors-style (`Config.Director.QuietActs`): the scheduler only picks the house's own sounds there (`Director.Ambient`:
  thunder, the dog), the story beats stay (footsteps upstairs → "Check upstairs", the TV's alert), and the only scares are the
  act I room scare (`Apparition.FirstAt` 90 s; v148: 55 s) and act II's **HallStare** (rebuilt: the lights stutter, he's at the end of the hall,
  dark, he's halfway to you with a loud hit, dark, gone). No room-by-room scares, no window glance, no knocks/slams/flickers/
  figures/haunt events before the blackout; after it, everything as before. Test `quiet_test`. Don't add scares to acts I-II.
- **Into the attic (v154**, the owner: "very short... add new parts to make it longer. For this story bit consult me first"; picked
  "Into the attic" + "Never caught"): the first 911 call from the bathroom window drops (Dad's signal booster in the attic was
  unplugged: zero bars everywhere); the goal becomes the attic: up the hatch, plug the booster in by his photo wall (full bars up
  there), the ladder creaks and he comes up through the hatch after whoever's there (hide under the dust sheet / in the trunk),
  call from the attic. `Director/AtticRun`, `Config.Attic`, test `attic_test`. **He's never caught**: every ending says he got
  away / was never found (no arrest). New story parts: ask the owner first.
  **v155 (the v154 logs: 906 drops, then 1,538 captures, 158 plugs, 559 of those nights ended on Mrs. Okafor's call)**: whoever's at
  the window when the call drops is spared `DropGrace` 32 s (v176; was 20; Hard 8) to get to the hatch; Mrs. Okafor waits `OkaforWait` 60 s
  longer while the booster's still out; and the attic is no safe room: stay up there `CampAfter` 18 s (`CampPending` 30 while the
  booster still needs plugging; Hard x0.6) and he comes up the ladder after you (his routes into the attic used to just fail).
  **v157 (the owner's screenshot: him standing still in the attic, "He isn't even doing anything... the messages... 911 what's your
  emergency just to cut off. In the attic there should be wardrobes and all and exclamation point prompting the user to hide. And he
  should come and really check. At the end we must escape through the front door. Keep a pepper spray in attic.")**: NavGrid had no
  attic floor (he stood at the hatch with no route): `NavGrid.Attic` adds a second ray pass inside its bounds, Navigator counts it as
  grid. The attic has two old wardrobes (`World/Haunt` `oldWardrobe`, HidingFurniture) + the dust sheet + the trunk, and when he comes up
  "HIDE. He's coming up the ladder" puts a "!" on each (`AtticHide`, `Attic.HideMarkers` 22 s); he goes straight to the occupied spots
  (`Intruder.inspectSpot`, the heartbeat), anyone in the open is charged. A pepper spray can lies in the attic ("Take"). The window
  call is cut off mid-line (the dispatcher's first line, then `Calls.DropCut`, then "CALL DROPPED"), and the attic call is the same
  dispatcher calling back (`Calls.Redial`, never "911, what's your emergency?" again). The final run is a real escape: anyone free
  still inside when GET OUT (`Help.FinalRun` 45 / Hard 35) runs out is taken (`CaughtHow` FinalRun); Sirens only if someone got out.
  **v158 (the v157 logs: `FailGrid_UpperHall_Attic` 12 a night: every chase after someone in the attic failed and he stood under the
  hatch)**: the hatch is a ladder on his routes (`Navigator` `Climb`, `OnClimb` in Intruder): a route between the house and the attic
  goes to the ladder's end, the creak, `Attic.LadderUp` 3 s (whoever's up there gets the HIDE thought and the "!" markers:
  `AtticRun.ladder`), then he's up; down again in 1.4 s (`AtticRun.downAgain`). (v160: the HIDE objective and its "!" go only to whoever
  is up there: `Objectives.add(id, optional, only)`; it used to send players downstairs up into him.) Test `navai_test ladder`. v157's final run is fair
  (421 out the front door, 43 taken at 0).
- **Endings on the card (v155**, players: "Make different endings", "maybe more endings?": there are ten, nobody knew): every result
  card without a new ending says "🏆 2 / 10 endings · next: <hint>" (`Ending.nextHint`, the good ones first, `Story.EndingHints`).
- It's a horror game, not a chore simulator: few tasks, multi-step, no dead time. No "stay together"
  task that solo can't do.
- Friends speak in dialogue boxes (not texts), **out loud (v106: Roblox text-to-speech, client
  `Voices`, `Story.Voices`)**: the delivery man, friends' chatter, your picked lines, your thoughts
  (quieter). Voices setting in Settings. **Anyone in the conversation can answer the delivery man:
  the first click moves it on** (v106). Pizza delivery with two dialogue choices; delivery man is
  a normal Roblox avatar in a red pizza shirt, creepy not goofy.
- Mom texts about the news → phone chat with replies → "watch the news" task; the TV has a real news
  presenter with text-to-speech (no laugh track). TV voice only heard when you can see the TV.
- Endings: short cutscene + simple result card (no logs). Solo: escape/death ends it. Co-op: your own
  card with SPECTATE (spectating must work, also from the neighbour's after escaping — no bare rooms).
- Second capture = death. ANOTHER NIGHT button keeps a group together.

**The intruder (Curtis)**
- Genuinely scary creature; smart (Doors' "Figure"-style: hunts by sound and sight, charges, inspects
  hiding spots, heartbeat minigame). Players must **hide**.
- **Faster than your walk, slower than your sprint** (v102, the owner: "make him faster"; until v101 he
  was always under the walk speed): **v126 (the owner: "much scarier and harder")** chase 13.5 / charge 13, cap 15
  (Hard 14.5 / 14 / 16, NIGHTMARE 15.5 / 14.5 / 16.8); you walk 10, sprint 17. After a capture he leaves so friends
  get a rescue window.
- **He knows where you are (v126**, the owner: "He didn't even check my hiding spot. I want him to automatically sprint
  to my current location"): every `Intruder.SenseEvery` (24-34 s; Hard 16-24; NIGHTMARE 11-17) he sprints at
  `SenseSpeed` to one player's current position (the one he went for longest ago): a re-aiming charge in the open, or
  straight to their hiding spot to listen (heartbeat). The first run of the night is the **HeKnows** cutscene.
- **Always after someone (v127**, the owner: "Make him constantly run after someone"): between those loud runs, whenever
  he has nothing else to do (patrol, search, lying low) he's running after a player again within `PursueGap` (2.5 s; Hard
  1.5, NIGHTMARE 1): the same one for up to `PursueFor` 18 s (re-aiming at them), then whoever he went for longest ago;
  hiding, he runs to the spot and listens. These runs are quiet (no roar); the player gets "He's after me" at most every
  25 s. Not while he carries someone off (the rescue window stays), is stunned or listens at a door.
  **v128 (the stats: deaths x6 in pairs)**: those quiet runs go at `PursueSpeed` (11.5 / Hard 13 / NM 14.5, the loud ones keep
  SenseSpeed), Normal's freed grace 60 s + `FreedLeaveAlone` 45 s, not-caught-yet players picked before last-life ones
  (`LastLifeLast`, Normal), `HideStaleAgain` 25. Don't make Normal's runs faster again without checking deaths/player.
  **v129**: on Normal he chases first-nighters `RookieChaseSlowdown` 1.5 slower (12 / lunge 13); veterans as before.
  **v133** (the owner: "he's still so dumb sometimes just walks past me. Make him constantly run after players"): sharper senses
  (SightDark 18 / Hard 21 / NM 24, was 13/15/14; PeripheralRange 10, was 7; HearWalk 15 / Hard 17), he chases anyone he sees within
  16 studs on his way to a hiding spot (was 9), and running to a spot shows as running (it showed as a walk).
- **SLAM the door on him (v182)**: chased, just through a door: SLAM 🚪 (touch, beside SPRINT), Q / Y elsewhere: it shuts in his face, he knocks three times,
  then breaks it in (3.4 s; Hard 2.4, NIGHTMARE 1.6; the same door again after 20 s). The answer to being caught in the open; keep it short: it buys a
  hiding spot, not the night (`Config.Slam`, test `slam_test`, GDD "Slam the door on him").
- **HAUNT HIM (v183)**: dead with a friend still in: 👻 on the death card ("HELP YOUR FRIENDS", under the revive offer) and in the spectator's view: a noise
  far from everyone who's left, he goes to look, stands about 4 s, hunts on; 5 s after dying, then every 25 s; busy when he can see someone. Not in
  ENDLESS, the last run, or while a friend is him; +30 coins if a friend gets out. `HauntService`, `Config.Haunt`, test `ghost_test`.
- **He must always reach you (v177**, the owner: "I want perfect pathfinding"): before publishing any change to the house or his brain, delete the
  survey cache and run `navai_test catch <seed> <trials> [house|chase|attic|attic2|island|perch]`: nobody uncaught, no wedges, no failed routes.
  His costume parts hang on `Weld`s with an explicit C0, never WeldConstraints (`make_lodger.luau`).
- **v174 — THE LODGER (the owner: "my games monster is just a typical zombie I want some sophistication"; this is his look now, it replaces
  v156's man and everything below about bodies and masks)**: a ~9.4-stud gentleman in a long black mourning coat, waistcoat, dark red tie,
  white gloves and a top hat; a serene **porcelain face mended with gold** (kintsugi cracks), black hollows with an ember in each; a **candle
  lantern** in his right hand that really lights the walls (you see his light before you see him). Unhurried and polite, upright, his left hand
  behind his back; **when he's seen you he bows (gait `Bow`, the Glare state, `GlareFor` 1.5 s), then he runs**: huge even strides, coat flying,
  the arm out. The only time the face changes is the scream: the porcelain opens into one long black mouth (`SkinPose.maw`; no teeth, no gore).
  Built by `tools/creature/make_lodger.luau` (+ `kintsugi.py`) into assets/Creature.rbxm: 4 skinned pieces on 60 bones and rigid props (head,
  hat, maw, collar, lantern) on Motor6Ds that SkinPose moves (`bindProps` / `propFrames` / `placeProps`; attributes `Prop`, `PropPart`). His
  sounds went with it: hard leather heels, the lantern's rattle under his runs, glass and ice cracking, a man's whisper; no growls, skitters or
  bones. Preview: `skin_frames.luau` + film2. Tests skin_test, creature_skin_test, client_test. **Keep him elegant: no zombie skin, no claws.**
- **v156 — HIS BODY IS A MAN NOW (the owner: "I already said i don't like this model for monster why did you bring it back. Not so gory
  and regular humanoid looking but also really scary")**: the v112 store creature (the skinless body, the maw splitting his face and
  chest, its bloody colour map that v149 brought back) is gone. He's a gaunt, starved man: Creator Store 9324817907 (14 skinned mesh
  pieces on a 55-bone biped with a jaw and eyelids), rebuilt by `tools/creature/make_curtis.luau` into assets/Creature.rbxm (an
  invisible "Body" MeshPart holding the bones, the pieces welded to it, each with the source's colour map as its TextureContent (v157: a
  SurfaceAppearance made outside Studio drew nothing, he showed grey)). `Rig.SkinScale` 0.05485 (~9.8 studs). SkinPose keeps every gait: the joints map onto the biped's bones
  (Neck2 merges into Neck), each limb has a rest correction K (the biped's A-pose turned into the old body's rest), the gaits' body
  offsets grow by `SkinPose.Units`; the scream drops his jaw (`JawSign`), a little slack when he's agitated; a man's proportions (stretch
  1.08 / 1.12 / neck 1.18); eyeshine on his eye bones. film2 draws the 14 pieces (skin_frames writes `skin.pieces`). **Don't bring the
  v112 creature, its maw or any gore back.** Previews: `skin_frames.luau` + film2 with a small spec (the scratchpad's `cur/`).
- **v149 look and chase (the owner: "Work properly on the monster model it is too plain the face looks dumb. Make it proper and actually
  scary and texture and animations and make the monster always chasing you")**: **no mask any more** (`Rig.Masked` false): his own sculpted
  face and body with the store asset's colour map back, darkened by a tint (`Rig.SkinTint` 135,126,128 on the SurfaceAppearance; no
  metalness map: `tools/creature/tex_skin.luau` after make_asset), two pinprick eyeshine points riding the head bone (`Rig.EyeAt`, BillboardGuis
  EyeShineL/R), a lurching limp for a walk (SkinPose Walk: one long stride, one dragged), the jumpscare (Prank) on his own face. Between
  v112's "too much" (gore colours, the open maw) and v114-148's "too plain" (charcoal + a mask). The hunt: `PursueGap` 0.4 / Hard 0.3 /
  NM 0.25, `PursueFor` 40, `PursueSpeed` 12.5 / 13.5 / 15 (still under your sprint 17), `SenseFirst` 6 / 5 / 4, `SenseEvery` 18-26 /
  13-19 / 9-14. Acts I-II stay quiet (v144). Check deaths/player after this (v128's warning about Normal's runs). Look at him:
  the scratchpad's `lookstudio/runv.sh <name> no <tint|none>`, `GAIT=Walk runstudio/rung.sh <name>`.
- **v148 face (the owner: "Make the monsters face better"; not worn since v149, `Intruder/Face` kept)**: his mask is a sculpted porcelain human face now (Creator Store mesh
  6671078520 in `Intruder/Face`, generated feature layout: hollow flat-black mismatched eyes, streaks, a too-wide slit mouth with gappy
  teeth, cracks), not an egg of parts. Re-make the layout with `tools/creature/facegen.py` (after facemesh.mjs + facegrid.py), never
  by hand. **The stare (v148)**: before a loud run at someone who can see him he stops dead and stares (`GlareFor` 1.3 s), then charges.
- **v147 look (the owner: "Make the monsters model much creepier")**: the mask re-made (yellowed porcelain, small mismatched
  sockets in flat black with one pinprick each, dark streaks running from them, a thin crooked mouth of small yellowed teeth with
  gaps, cracks and a broken chip) and his body drawn out (`SkinPose.stretch`: long arms, fingers and neck, done on the server);
  his head jerks over at rest. Look at him: the scratchpad's `lookstudio/run.sh <name>`. GDD "Peeking, bodies that move, a
  creepier him (v147)".
- **v146 (the owner's screenshot: him a dark statue in his rest pose, no mask, again)**: the client posed his bones once per frame on
  Stepped, and his Humanoid's Animator (replicated from the server's loadAnims) could put them back to rest before render. Now the pose
  is written again on PreRender, the Animator is destroyed on clients (the server never plays animations on him), and a pose found
  undone is logged as Perf.Skin "reset" (pull_stats: check it).
- **v135 (the owner's screenshot: him a grey statue on the stairs again, "make it scarier... he isn't chasing")**: the client drops
  a skeleton that's no longer the model's own (body streamed out and back in) and rebinds; if the skinned body can't be driven for 2 s
  the part-built figure shows instead (server keeps each hidden part's `T0`); night log `Perf.Skin` ok/stale/fallback (pull_stats:
  check it). Quiet runs also break off checking an empty hiding spot, `PursueGap` 1.2 (Hard 0.8, NM 0.6). Runs are heard: a growl as
  a run starts, bones cracking as he runs, a shriek within 16 studs (20 s apart). Test `creature_skin_test`.
- **Fair when you keep still (v136**, a player's downvote: "how is it scary but fair when the ghost can literally find you when
  you're standing completely still and it's says it hears me... the protag won't shut the hell up every 1 minutes"): standing still
  `StillAfter` 1.5 s (flashlight off) makes his runs go `StillMiss` 11 studs off (Hard 8, NM 6) with no re-aim until you move; still
  in the dark = sight x0.75; the sense line no longer says "he knows exactly where I am"; run lines every 90 s at most; task
  reminders back off (35/70/140, max 180, 90 in the hunt, never within 20 s of another line). Test `fair_test`. Keep him always
  after someone, but stillness must keep working.
- **His model on every client (v133**, the owner's screenshot: a black upright figure gliding, the mask beside its head): the client
  kept a bone-less skeleton when his body reached it before its 68 bones (`Creature` skinOf now only accepts a whole skeleton and
  retries every 0.25 s), and his model streams in whole (`ModelStreamingMode.Atomic`, `Rig.build`).
- **You must be able to see him** (v102: "I can't even see the monster… because of how dark it is"):
  charcoal body, brighter face glow + a cold chest light, a faint outline/fill in the house (client
  Highlight, occluded, not in the lobby), and the dark house after the blackout is moonlit
  (Atmosphere OUTAGE_AMBIENT). Don't make him or the blackout pitch black again.
- **ENDLESS mode (v172)**: a fourth vote box for anyone who's finished a night ("No police. No way out. How long can you last?").
  Straight into the dark, every outside door nailed shut, him 12 s later; a level every 45 s, his numbers sliding from Normal's to
  NIGHTMARE's by level 10; supplies (coins + something to use on him) with a "!" to draw you out of the wardrobe; tied up 45 s, then he
  comes back; caught again = out. Your time is your record (`StatEndless`, `Endless_v1` board, on the TOP LEVELS sign by turns), on the
  card and the lobby's welcome-back card; pays 10 coins a minute (30 at most) + 25 for a record. No endings, no secret ending, no Okafor.
  `EndlessService`, `Config.Endless`, test `endless_test`.
- **NIGHTMARE mode** (v103, the owner asked whether a much harder monster would sell more revives:
  forced difficulty would mostly add quits; an opt-in mode instead): a third vote box, locked until
  you've finished a night (the server checks too); Hard plus `Config.Difficulty.Nightmare.Intruder`
  on top (chase 15, still under your sprint 17; sharper senses, shorter breaks); **caught once =
  dead** (a revive is offered); **2x coins** (`Economy.Night.NightmareMultiplier`); title "Nightmare
  Survivor"; badge Nightmare 3428208981624377. Workspace `Difficulty` stays "Hard" so every Hard rule
  applies, plus `Nightmare` = true; the night log's Diff says "Nightmare".
- **The revive offer sits right under the death card's headline** (v103; it was at the bottom under
  the coins, off a phone's screen): big, green, pulsing, with why ("Your friends are still in there"
  / "Back on your feet, far from him"), the last one standing's countdown under it.
- **Unloopable (v104**, a player: "most loopable enemy in horror games"): his run speed stays under
  your sprint, but chasing you round something low (a table, a bed, the kitchen island; never a wall,
  never another floor) he pounces over it (`leapOver`/`leap`, 3 s apart); run dry and you're
  **winded** (no sprint until 35%: `Movement.WindedRecover`, red bar).
- *(v188: only the closet ambush is left of these; "behind someone alone" is gone.)* **Surprises in the hunt (v104**, a player: "no surprise factor"): from a minute in, every 75-120 s
  he either waits in an empty hiding spot near someone (a creak at 15 studs, bursts out at 7.5) or
  appears behind someone alone (turn round: he screams and chases; don't: gone in 7 s). 0.7 s
  scream before he runs, so it's a scare, not a free catch.
- **PEEK (v147**, the owner: "Make a way to peek out of hiding spots"): hold R / Y / the PEEK button while hidden: the eye
  leans out (`Config.Hiding.PeekOut`), a wardrobe opens a crack. He catches a peeker he's facing within 15 studs after 0.6 s
  (red bleed + heartbeat meanwhile: duck back in) and comes for the spot as if he'd seen you get in. Not during the heartbeat.
  Test `peek_test`.
- **Hiding doesn't win the night (v125**, a player: "you can literally just hide and wait 2 mins and you've won, not scary
  either"): a hiding spot goes **stale** (`Intruder.HideStale` 40 s / Hard 30 / NIGHTMARE 24: a warning thought 8 s before, then he
  comes to listen at it (heartbeat); stay anyway and `HideStaleAgain` later he rips it open; moving resets it), and the police
  pulling up is a **last run**, not the end: the front door opens, GET OUT (HUD `GET OUT 0:45`, `Help.FinalRun` 45 / Hard 35),
  he goes for the nearest player still inside, hiding or not; out on the porch is out (`Escaped = "FrontDoor"`); then the police
  come in (Sirens). GDD "Hiding goes stale", "The last run". Test `stale_test`.
- **Taser auto-hits up close** (`Taser.AutoRange` 26, in plain sight, wherever you point; aim cone 30°
  further out).
- Before the hunt he stays hidden — no pointless noises or knocked-over chairs in front of you.
- **He enters the house far from everyone** when the hunt starts (the owner: "why does he spawn
  upstairs. Spawn him far away").
- Never stuck on doors/walls (NavGrid survey + navigator).
- Footsteps clearly audible and louder the closer he is.
- **He talks (v106**, the owner: "make it scarier, like actually creepy"): his voice (TTS, slowed and
  pitched down, reverb; only heard near him, quieter through walls) during the hunt only
  (`Intruder.speak`, `Story.HisLines`): murmurs while he searches near you, "There you are." /
  "Found you.", "I can hear your heart." at your hiding spot, "Turn around." when he's behind you,
  "Come closer..." from a closet, "We're a family now." when he grabs you. Also **the mimic** (act
  II-III event: a friend's voice, or Mom's, calling you to the other floor) and **the mirror** (after
  brushing teeth the bathroom mirror steams up: "I WATCH YOU SLEEP").
- **Look (v99, the owner: "look at the Locust or Threshold games… their monster is actually creepy"):**
  a ~10-ft black jointed mannequin (ball joints, ribcage, long two-jointed fingers, pale nails), a
  long porcelain mask with big round sockets, pinprick pupils and a stretched toothy grin, wet black
  hair; played in **stop-motion** (12-18 poses/s); runs on all fours; head lolls 90°, now and then
  turns right round (`Rig`, `CreaturePose`, client `Creature`). The server sees from an invisible
  `Eyes` point at the old head height (7.8). He stands across the street in the lobby fog (Watcher).
  Previews: the creature studio in the scratchpad (`cstudio/run.sh <gaits> lit|dark`, film2).
  v100: tapered limbs, jointed fingers, a mouth that opens (gaping as he runs, screaming in the
  jumpscare); stills can hide parts (`hideParts`) and set joints (`joints`) in creature_frames2.
- **v112 look (the owner, at a 36% rating: "Reword the monster… proper animation… blender level"):**
  a sculpted, textured **skinned mesh** (`assets/Creature.rbxm`, Creator Store 17737124382: pale,
  skinless, the face and chest splitting into a vertical maw of teeth; 68 bones) replaces the
  mannequin's look (`Rig.skin`; the part figure stays as the invisible frame). **Smooth procedural
  animation** (`shared/SkinPose`, client `Creature`): blended gaits, all fours in the chase, feet
  planted by FK, the head following you, the maw tearing open in the scream/jumpscare. Needs
  **Rojo 7.5.1+**. Previews: `tools/creature/pose_dump.luau` + `skinview.mjs`; test `skin_test`.
  GDD "The creature, v112". Reels: film2 draws it from `tools/creature/skin_frames.luau` (reel 43 on).
- **v114 (the owner: the v112 monster was "a bit too much. Make it simpler but not that simple"):** the
  sculpted body and its animation stay, the gore goes: no colour map (`tools/creature/plain_skin.luau`; v149 has it back, `tex_skin.luau`:
  charcoal `Rig.SkinColor` + the normal map's sculpted detail), and he wears the **porcelain mask and wet
  hair** again (`Rig.MaskParts` / `Rig.maskLayout`: the part-built Head and what's welded to it, 1.2x,
  moved onto the new face by `Rig.MaskOffset`; the client turns the Neck joint so they ride the head
  bone, `Creature` applySkin). The chest maw only opens in the scream; his mouth is the mask's again.
  Reels: `tools/harness/mask_dump.luau` → `skin_frames.luau ... mask.json` (third argument).
- **v143 run and sounds (the owner: "Improve monster design make creepier, better run animation, much better sounds")**: the
  Chase gait is a low splayed scuttle (SkinPose: torso flat, hips high, arms thrown wide and planted far ahead like a spider's
  front legs, elbows and knees jutting out, the head cocked and snapping round, more stutter). New licensed sounds (Sounds:
  Breath2/3, Skitter1-3, RunAttack1-2, DemonScreech, BoneRun, DeepGrowl): a skitter under every run, the run's start growl in
  three kinds by turns, three breathing takes, the close shriek by turns with a wheezing demon's, now and then a long run of
  wet bone cracks. Preview his run: the scratchpad's `runstudio/run.sh <name>` (side + front, 8 phases).

**Audio**
- **v104** (a player: '"horror game" but almost no audio'): every sound file was measured
  (`tools/audio_audit.py`): many were mastered very quiet → per-sound `Gain` on top of any volume
  (`Sounds.volume`). Client `Dread`: eerie room tone in the dark house, a rumble + heartbeat as he
  gets close, noises off during the hunt. Still no music.
- Lots of small sounds (doors, items, sirens, jumpscares…). **Occasional** sudden loud stingers are
  wanted (the owner liked the door-yank scare) — rare only.
- **No loud music**: none at night start/end, no chase/tension music, no music in the secret ending.
- No coughing/grunting breath loop on the player (it sounded like someone saying "hello").
- The text-message buzz is one short quiet buzz (the 3 s one was "so loud, long and annoying").
- **Small sounds (v139**, the owner: "Add more sound effects for the smaller things"): client `Foley`, quiet and local: a
  prompt's action (search = a drawer, read/look = paper, code = keypad beep, switches/breaker clicks, splice = tape, cut =
  scissors, take = pickup, drive = keys), items out of your pocket (the flashlight clicks) and back, the phone out/away,
  crouching (a floorboard), landing a real drop. Doors, hiding, the call keep the server's sounds.
- **The capture jumpscare (v167**, the owner: "i don't even see him... comes up to your face and shakes and screams"): aimed at his eyes
  (`Creature.focusFor`; it aimed at his throat), it ends 1.45 studs from his face (was 2.2), stays 1.3 s (`ScareTime`, v168; CaptureService
  waits the same), lunging at the lens again and again with a second scream half way and a harder shake.
- **The jumpscare (v139**, "crappy jumpscares"): a beat of silence and black, his face lit cold from the lens slamming in, a
  white hit-frame + blur punch, the shudder, then a hard cut to black that the capture fade takes over (`Effects.jumpscare`,
  `ScareTime` 1.05, CaptureService waits for it). The room scare: a string stab as the lights come up, he lunges at you, then
  the snap. Small scares a little further apart (Gap Evening 26-42, SmallThings 22-38, BeatSpacing 30).
  **The hunt's surprises were dead from v127 to v139** (the logs: 0.00 surprised/player): the constant pursuit took every idle
  moment before `trySurprise` was reached. Now a due surprise (the closet ambush, "behind you") goes first (leap_test checks
  it through the brain). When adding anything to the brain's think order, check the surprises still fire.
  **v141**: they still logged 0.01 per player on place version 140: "behind you" only counted when you turned round, and almost
  nobody did. Now if you never turn, he screeches right behind you before he's gone (it lands, and counts).
  **v142**: still 5 players of 456 on 141: the brain only tried from Patrol / Search, which the pursuit hardly leaves him in, and the
  hunt is 2-3 min. Now from any `PURSUE_FREE` state, the first 22 s into the hunt, then every 40-65 s; each one begun is logged
  (`Surp` Behind / Closet).

**World**
- **Winter event (v172**, until 5 Jan 2027 12:00 UTC, `Economy.Winter.Until`; then everything goes back by itself): the storm is snow
  (client `Atmosphere`; every rain / flood line says snow: shared `Winter`, applied to Story on both sides; a new line about the rain:
  winter_test catches it), white ground and roofs, lights on the eaves, one line of long footprints across the lawn that stops at our
  wall (`World/Frost`), a lit tree in the living room and five stockings on the mantel (four of ours, and a fifth), a snowman on the lawn that
  stands nearer the house every act and is never seen moving, the dead tree lighting up once in the hunt. **Five presents hidden in the
  house every night** (+2 for surviving; 3 / 10 / 20 unlock Northern Lights, First Snow, Naughty List) and **one a day under the lobby's
  big tree** (75 coins; more on 24-26 Dec and 1 Jan). `WinterService`, client `Winter`, test `winter_test`. Next holiday: copy this pattern.
  **v176 (the owner: "go hard on creepy Christmas vibes")**: he wears sleigh bells and holly while it runs (shared `Festive`; one jingle a step,
  every other one in a run, silence when he stands still) and has a few Christmas lines; the stockings have names (DAD, MOM, JAMIE, LILY and a
  fifth in his handwriting: "me"); milk and cookies by the fire with Lily's letter to Santa: a couple gone every act, after the blackout crumbs
  and an answer under her letter; and **the present nobody bought** (`Winter.putBox` / `openBox`): some time after the blackout, while nobody's in
  the room, a box as tall as you stands by the tree in our own wallpaper, "To: all of you / From: me". It knocks if you come near. Open it (your
  choice): he rises out of it to a music box, lunges, gone (client `Effects.unbox`); +2 presents and 40 coins for everyone there, and the noise
  brings the real one. All of it goes with the event on 5 Jan.
- **New Year's Eve (v183**, 29 Dec 2026 to 4 Jan 2027, `Economy.NewYear`, then gone by itself): the evening's clock runs to 11:59, the blackout lands on the
  countdown's last second (5-4-3-2-1, HAPPY NEW YEAR, dark), fireworks light the rooms through the windows from then on (lobby too), he wishes everyone a
  happy new year from downstairs, title "Survived 2026". Client `NewYear`, test `newyear_test`.
- **v185 — FROM PAINT TO FILM (the owner, a reel of a game going flat to filmic in 12 rendering steps: "Watch this video and apply changes to the map")**:
  real surfaces (`World/Grain`: MaterialVariants with bumps and shine out of Creator Store pack 13538302090, loaded like the furniture; a missing one
  leaves the old picture: never set PBR maps on Textures or SurfaceAppearances from code) on the wood floors, attic boards, carpets, cellar brick and flagstones, the
  siding; soft shades where furniture meets the floor (`World/Contact`); a moonlit cloudy sky (**v187**: `World/NightSky`; the owner, twice: "The sky is just fully dark". **Roblox blacks out the sky's picture when
  ClockTime is night: the engine's clock stands at noon (12.2)** and Brightness 0.18 makes the night; plain fog, no Atmosphere; never set the clock back; `sky_test`); **moonlight through
  the nearest windows** (client `Moonlight`: a barred patch, a soft beam, dust; stronger after the blackout, lightning comes in the same way; 3 lights with
  shadows on a computer, 2 without on a phone, 1 on a slow device); lampshades glow while their bulb is on (`PowerService`); snow drifts on the
  lawns; a faint smear when you whip round (client `Lens`, not on phones, off with Shake). Tried and left out: stucco ceilings and walls, the pack's brick in the
  garage. New floors or walls: add a rule in `Grain.rule` + a row in `tools/assets/grain.json` (the renders). Tests grain_test, client_test.
- **v179 — REFITTED (the owner: "Make it scarier with more sound effects. Also just rework a lot of map and models")**: `World/Refit` puts the
  proper models in (Creator Store meshes on `Kit.standin` boxes, `Props.Models`; check triangles, facing and scripts first). The house has its own
  voice (client `HouseVoice`) and it means something: radios, creaks overhead and the stopped clock tell you where he is. No music except the
  piano he plays himself. New house sounds: only after the blackout, placed, with a `Range`, `Gain` from `tools/audio_audit.py`.
- **v174 — THE GRAND HOUSE (the owner, about a hotel horror trailer: "I like this map design much better and the graphics look really good")**:
  halls in gold fans on deep emerald over ivory panels, a **black and ivory marble checker floor** in the front hall and the downstairs bathroom,
  brass beads on the rails, valances over the windows; ivory damask + emerald curtains in the living room, a sage kitchen, blue-grey damask in the
  master bedroom, dusty rose in the guest room, long pale tiled bathrooms upstairs; walnut only in the den and office. **Candelabras** (Kit.
  `candelabra`: front hall, upstairs hall, dining table) aren't on the house's power: they keep burning after the blackout. Warmer grade and
  ambient, softer bloom, chandeliers with real candles. Textures in World/Textures (Fans, Ivory, Checker, TileGreen), rows in Finish `PALETTE`
  (`Gilt`). Look at it: stage_dump + film2 with `spec.fx` (shadows) and `shotCfg.mirror` (polished floors).
- **v146 (the owner, a screenshot of him as a dark statue: "Now the map is too brown. Tone it down. Also many models still
  floating/pushed into ground. Check each one and improve. Also the models are still blocky/squares. Make them proper models.")**:
  walnut only in the den, Dad's office and on the doors; the halls sage-grey damask over slate-green panels with cream trim, cream
  panelling and casings elsewhere, cream stair risers/balusters, beams only in the den and office (Finish `Palette`). Rugs are two
  thin layers (they stood 0.1-0.18 high and swallowed the feet of everything on them), fitted bases snap to the floor (World/Depth
  had pushed the office desk's 0.18 under). **Proper models**: Props `Stretch = true` fills the stand-in's box exactly (each axis;
  tops stay where lamps/plates/mugs sit, the space under a table stays for hiding): nightstands, dressers, coffee tables, the dining
  tables, desks, console tables, TV stands, side tables; plus toilets, the plain chairs, Jamie's desk chair, the office loveseat.
  Beds, wardrobes, kitchen appliances, lamps stay built (hidden in / used / lit). Checks: `tools/rest_audit.py` (every object on
  its surface), settle_check (bases + Stretch tops), props_test (stretch).
- **v145 (the owner: "Check the doors Hotel rooms. I want that level of design... objects are too low and phases through...
  Remodel the whole house")**: Doors' hotel look in the halls and the grown-ups' rooms (Finish `Palette`: walnut raised-panel
  wainscoting, walnut trim and a two-step crown, deep damask; walnut doors, casings with cornice caps, ceiling beams, brass
  chandeliers with medallions, the walnut stair). **Props no longer `settle()`** (it sank the dining chairs 1.3 studs and floated the
  teddies in the live game). Before any house change: `stage_dump.luau` → `python3 tools/house_audit.py <stage>` (SUNK / FLOAT / WALL /
  FACING / CLIP / HUNG) and `node tools/assets/settle_check.mjs <stage> <cache>` (SETTLE OK), plus dress_test. Renders (film2) now show
  the textures and paintings. GDD "Doors' hotel remodel and the house audit (v145)".
- **v143 (the owner: "Map is still bad. Heavily rework map... Imagine this is Doors")**: `World/Furnish` (checked by dress_test):
  the front hall's stairwell wall (console, lamp, three paintings, two sconce pools), the foyer and back-hall walls; the upstairs
  hall's west wall (console, lamp, photos, three paintings, one crooked, two sconces), a lamp chest by Lily's room, more paintings;
  the master bedroom's dressing table, mirror, lamp, bookcase and reading corner; the guest room's dresser, armchair, floor lamp
  and two pieces under dust sheets. Ceiling globes dimmer and warmer (rooms 1.2 / 24, halls 0.95 / 19) so lamps and sconces make
  pools. Lit house renders: the scratchpad's `map143/look/views.py` + film2 (stage_dump first).
- Warm, cozy, polished interior; real textures; models from anywhere (Creator Store/UGC) when they look
  better; no z-fighting, floating/sunken props, blocked doorways or 90° flipped props. Taller players (v169: to 5.6 studs, x1.2 at most;
  6.1 / x1.4 looked "so tall" once the scale stuck).
- Rain sound and occasional thunder; fog outside.
- **The house haunts you (v131**, the owner: "Seriously rework the whole map and perfect it. Add way more scares. Actually scary
  and creepy stuff"): the floor plan stays (nav, hiding, tasks hang on it); `World/Haunt` adds the attic as a real attic (sheeted
  furniture, dress form, crib, dolls looking at the hatch, rocking chair, bulbs), the back hall's photos (Grandma's face gouged), the
  fridge drawing (him in the attic window) and Lily's (her "frend"), scratches round the hatch, a chair facing the basement wall. Nine
  new scares in Director/Events: Follower, StairBall, ToysTurn, UnderBed (his hand), Scrawl (red writing, sometimes your name),
  KitchenChairs, ClosetKnock, HousePhone, Rocker. GDD "The house haunts you (v131)"; test `haunt_test`.
- ~~The room scare (v132-187), HallStare, the yard and window figures~~: removed in v188 at the owner's word (see Pacing, v188).

**Retention (the 250 highly-engaged goal)**
- **Invites pay (v121)**: a brand-new friend you bring = +200 coins for you (kept until you're back), +100 for them;
  the 👥 INVITE dock icon and "+200" on every invite button. Referral = LaunchData `ref:<id>`, Roblox's
  `ReferredByPlayerId`, or a Roblox friend in the same lobby on their first visit (StatsService).
- ~~Every group circle at 0 first tries to join a group night that started short~~ (off since v150: players found strangers
  joining annoying; see Lobby). An arrow at the screen edge points to the current task when its "!" is off screen.
- Levels (XP = coins earned playing) with rewards at milestones; LV on the lobby tag, XP bar on the
  result card; tomorrow's daily reward shown at the end of every night.
- Analytics funnels (TelemetryService): check Creator Hub → Analytics → Funnels to find where new
  players quit, and fix that step first. **Our own logs** (JourneyService → NightLog_v1 / LobbyLog_v1)
  say exactly when, where and in what state each player left, with device and frame rate:
  `python3 tools/pull_stats.py <scratch>/dump.json --logs-only [--since=VERSION]` (logs carry the place
  version from v74). Read them before every big change.
- The hunt's main goal from the blackout is **Call 911** from the one bar of signal at the upstairs
  bathroom window (a prompt sits there); every other way out is listed as optional.
- ~~The result card's countdown starts the next night with everyone still there~~ **v152 (players' feedback: "have it so when you
  click play it doesnt make me automatically join the house"; returning players quit 48% of their nights, a median 0.9 min in):
  at 0 only whoever pressed ANOTHER NIGHT stays, everyone else goes back to the lobby** ("Back to the lobby in Ns · ANOTHER NIGHT
  to stay"). The welcome card's button
  is ▶ PLAY (into a group circle): abandonment falls with group size (solo 88%, 2: 31%, 3: 7%, 4: 0%).
- Night streak: another night within 15 min of the last pays +25% / +50%. Groups where everyone has
  finished a night can vote ⏩ SKIP TO THE BLACKOUT. 🔔 Remind me (notification opt-in) on the result
  card. Out early, you can already press ANOTHER NIGHT.
- **The blackout is short (v134-135**, the owner: "Blackout part is too long", then a screenshot of "Police: 4:48": "still too
  long"; this overrides the 15-20 min below): `Config.MinNight` 0 (v134's 600 still held the police for an early call), police 75 s
  after the call (neighbour 75, car 60), exits after 60 s, act III (no help called) 2-2.5 min then Mrs. Okafor calls 30 s in and the
  police come 60 s later, the final run 30 s (Hard 25). ~2-3 min of dark. Don't bring a minimum night length back.
- **Night length: 15-20 minutes (v126**, the owner: "The game is too short... I want this to be a fully polished 15-20
  minute game where BPM goes 120+. Make it constantly scary"; replaces v117's ~10 min average). `Config.Acts` (Evening
  2.5-5, SmallThings 4.5-6), police 150 s, `Config.MinNight` 900 (police/car/next door wait for it, skip nights
  excepted), exits 240 s into the hunt, Mrs. Okafor 300 s. ~~Scares 16-32 s apart~~ (v144: two before the blackout, see Pacing). Every night still gets the full build-up. Act II events take turns: scares 35 s apart, Mom's texts only when nothing
  else is going on, the TV alert never during the news, a breather before the blackout.
- The heartbeat minigame must stay passable (logs: 0/22 passes before the fix); Normal is
  forgiving, Hard is tight.
- **Asking for likes (v141**, the owner: "Likes have fallen much more. Fix." 28 up / 53 down on 4 Nov; 25 / 36 on 31 Oct): on
  every good result card a gold pill bounces in, "👍 Did he scare you? LIKE the game!" (`LikeAsk`; it was one dim line, only for a
  player's first 5 nights); the welcome-back card for anyone who's survived says to like it (new codes at 50 likes). Never reward
  a like (Roblox's rules); only ask at good moments, never on a death card.
- Chat: name tags ★ (supporter) and the equipped title in its colour; no level (the owner asked).
  Level and nights survived are in the server's player list (leaderstats; not for the owner).
- **No quick exits (v116**, a player: "escaped in 3 mins"): the car and Mrs. Okafor's door only work 90 s into
  the hunt (`Config.Help.ExitsAfter`, v117) and after MinNight (before: car floods, nobody answers, both loud).
  NeighborWait 20 s.
- **The second lobby sign is TOP LEVELS (v126**, the owner: "Why is the leaderboard only till 6:00 there's so many
  people with that": no night can end before MinNight, so FASTEST WINS was a list of ties at the floor): lifetime XP
  (`TopEarned_v1`, `Stats.recordEarned`), shown as LV n. The result card still shows your time.
- "Secret ending: found by N players" is one small line at the bottom of the NIGHTS SURVIVED board
  (the owner found a separate board "too much").

**Economy / monetization**
- Coins from playing (daily streak, quests, night pay); store with one-night gear (no revive), crates
  with cosmetics (beams, trails), Robux coin packs. Cheap passes starting at 10 R$; donations.
- **Titles are never in crates** (the owner asked): each is earned in the game (Attic Explorer =
  climb into the attic, Pizza Lover, Scaredy Cat, Survivor, Night Owl, Phrogger, The Quiet One,
  Legend of Alder Lane, levels). Old crate titles stay with whoever has them.
- Admin COINS tab (lobby + game) for the owner.
- **14 Oct (v89), the owner: "I want Robux, I need 1000 to make the game available to all ages."**
  The pepper spray pass (id 2006030307) is a **Taser** now (49 R$; owners keep it): 3 shots a night,
  aim with the camera (T / click / TASER button), a hit stuns him 4 s then slows him to 55% for 14 s;
  a yellow-and-black taser shows in your hand. **VIP** pass (2036510399, 99 R$): +50% coins, VIP tag,
  all colours, Marathon, endless battery. Supporter +20% coins; Marathon also regains breath 2x;
  Battery never runs out; Head start adds a pepper spray. **Become him** (dev product 3718593338,
  50 R$, bought again every night, co-op only): the buyer drives Curtis (MonsterService, the
  puppet): before the blackout it waits for the hunt; LUNGE / SEARCH; survivors' noises ping for
  them; a taser stuns them; survivors are told; it can't be used → saved as a free credit
  (MonsterCredits). Icons + `update_passes.sh` in `marketing/passes/`.

- **15 Oct (v92)**, the owner: 240/250 highly engaged, 300 of 1,000 R$: "capitalize more", roles
  were "so useless", "add a rocket launcher or something people will buy", everything in the admin
  panel. **Rocket Launcher** pass (2039534472, 99 R$: 2 rockets a night, knocked flat 7 s then slowed
  20 s; a miss is a big noise) and **Rocket (tonight)** product (3718739690, 15 R$ since v110, a button during
  the hunt). **Roles start with items** (Jamie flashlight+keys, Riley multitool+tape, Morgan 2 energy
  drinks, Casey 2 firecrackers that lure him); Pick your role 25 R$, in VIP. Sales logged in
  `Sales_v1` (pull_stats prints them). Admin SHOP tab. Head Start's description had been filtered ("pepper spray" gets hashed on the pass page).

- **18 Oct (v98)**, the owner: "I need more Robux." 291 R$ in three days (Rocket pass 99, Become Him 2x,
  Pick your role, donations, 2 revives of 74 deaths), falling; no data on how often anything was offered.
  Done: **funnel** (every purchase window: `Ask:<key>` in Sales_v1 + `Ask` in the night log; pull_stats
  prints bought / asked); **Starter Pack** (`Config.Shop.Starter`, 19 R$ once: 500 coins + a rocket + a
  revive; top of the SHOP and a small button on the result card; **v130: 9 R$**, the old 19 struck through); **live since v110**
  (product 3721088307, made through the API);
  **😈 BE HIM NEXT NIGHT** on a group's result card (bought now, used when the next night opens);
  the 🚀 button says **STOP HIM** and flashes while he chases you. Also fixed: Mom's texts (and her
  replies) wait until a scare is 4 s back (hunt_goal_test caught one landing 2 s after the music box).

- **21 Oct (v108)**, the owner: "Change the gamepass prices and add new ones… maximizing sales." ~8 of
  2,714 players owned a pass. Prices now: Supporter 10; Pick your role, Marathon, Battery, Colours 15;
  Head start 19; Silent Steps 29; Taser 39; 2x Coins 39; Night Vision 49; Rocket 79; VIP 99; Admin 249;
  Become Him 25 (was 50, 0 of 49 bought). New: **Night Vision** (2045276660: goggles, 60 s of green
  sight a night, offered for a minute after the blackout), **2x Coins** (2045798689: the night's pay
  doubled), **Silent Steps** (2044448668: half the footstep noise, 50% longer breath). GDD
  "Monetization (v108)".

- **26 Oct (v118)**, the owner: "Check current gamepasses data and analyze and improve." Sales since 15 Oct
  (Sales_v1; the API has no sales counts): 660 R$, Become Him 295 (8 of 99 offers), revive 3/12 at 10, nothing
  else selling; passes were barely ever seen. Done: Pick your role (pass) 15 → 10
  (0/20), Rocket (tonight) 15 → 10 (0/13), both live through the API. Next: bought/asked for those two. (v118 also put
  BE HIM in the lobby dock; removed in v119, the owner: "dont offer become him in lobby".)

- **25 Oct (v115)**, the owner (a screenshot of another game's "Jumpscare Everyone" for 19 R$): "Add
  something like this for 10 Robux". **Jumpscare Everyone** (developer product 3722081951, 10 R$,
  `Config.Shop.JumpscareAll`, icon `marketing/passes/jumpscare_all.png` from `make_jumpscare.py`): bought,
  it scares everyone else in the server at once, house or lobby (ShopService → Remotes.JumpscareAll →
  client `Prank`: black screen, his mask lunging at you in a ViewportFrame, jaw dropping, screech + hit,
  red flash, shake; then "😱 <name> jumpscared everyone!"; the buyer gets "You jumpscared N players").
  Bought from a small 😱 button under the inventory in the house and a 😱 SCARE dock icon in the lobby,
  only while someone else is in the server. Logged in Sales_v1 as JumpscareAll, night log event Prank.
  It sells: 8 bought of 51 asked in its first two days (the best rate of anything). **v165 (the owner: "make the jumpscare everyone much
  scarier and also make it so I can be jumpscared i cant even see how it is")**: `Prank.scare` is three beats (~2.6 s): dread (the screen
  dims, static creeps, a rumble and a speeding heartbeat), black silence with two glimpses of his face (far, then closer), then the slam
  (his face rushes the lens screaming, the picture shaking apart, a white hit-frame, red pulses, static, five sounds layered, a buzz on
  controllers/phones that support it), a hard cut to black, then who did it. ~~The buyer sees it too~~ (**v170**, the owner: "jumpscare other people in the server only, not the user": the buyer
  is only told "You jumpscared N players!"); the full panel's TROLL tab has "😱 Jumpscare Everyone (just me)" to try it.
  **v167 (the owner: "Jumpscare looks terrible i don't even see him. Make it so that he comes up to your face and shakes and screams")**:
  `Prank.scare` (v168: ~1.5 s, faster and scarier: the lights stutter twice on him, a 0.12 s lunge, then he thrashes and screams) is his real 3D body (built on the device from ReplicatedStorage.Assets.Creature, scaled like Rig.SkinScale, anchored,
  in the world in front of your camera; `scareWorld`): the lights die around you (Lighting and the Atmosphere darkened, put back after),
  he stands a few steps away in a cold light (never inside a wall: a ray decides how far), rushes you in stop-motion with a screech,
  then his face an arm's length from the lens, jaw open, shaking violently, five screams layered, red pulses, a buzz; a hard cut to
  black, then who did it. The camera holds still at your eyes (in the lobby: your head, not behind your avatar). The old viewport scare
  only if his body can't be built. Test: client_test steps its frames on a fake clock.

- **27 Oct (v120)**, the owner: "put the starter pack on the side and prompt them to buy it with the transaction
  screen without them pressing anything or maybe accidentally pressing". It had been opened 4 times in a week (0 sold).
  Done: client `Starter`: a ⭐ STARTER dock icon in the lobby, a small gold button in the house before the hunt, and the
  purchase window opens by itself once a visit (lobby: stepping into a circle, if you've finished a night; house: the
  result card, not over a revive; **v124: lobby window removed, 0 of 197 auto windows sold; v126: the house's button and
  the card's window removed, it opens by itself 6 s into a night instead** (the owner: "put it at the beginning")). **Never timed to catch a tap** (waits for no finger down + 1.2 s still): tricking
  players into buying breaks Roblox's rules (moderation, refunds) and the all-ages goal. Funnel: `Ask:StarterAuto`.

- **31 Oct (v137)**, the owner: "CCU and players are good right now but Robux is slow". Bought / windows: Revive 9/23, RocketNight 6/32,
  JumpscareAll 24/195, BecomeHim 18/149, Starter 2/1211, StarterAuto 0/824. Done (GDD "Selling at the right moment (v137)"): the
  revive's window opens by itself once a night on the death card (idle-guarded; `Ask:ReviveAuto`), dead players with a friend still
  in the hunt get 😈 HUNT THEM · BECOME HIM (`Monster.revengeOK`), 😱 JUMPSCARE EVERYONE on out-early cards, the Starter Pack's
  night-start window removed (it replaced v120/v126's auto windows; the Starter stays in the dock/shop/card).

- **6 Nov (v145)**, the owner: "check out gamepasses and analyze and make necessary changes". Since 15 Oct 3,063 R$: BecomeHim 1,166
  (43/319 windows), JumpscareAll 918 (93/538, the best rate), Revive 15/300, ReviveAuto 3/263, RocketNight 9/54, **Starter 14/1,840**
  (opened by a third of lobby visitors, bought by 0.8%), passes almost never (lobby shop only). Done: the Starter Pack (still 9 R$, the
  owner's price) now also holds **a free Become Him night (MonsterCredits) and a free Jumpscare Everyone** (new `PrankCredits`, used
  from the same 😱 button, `Remotes.PrankFree`); Night Vision pass 49 → 25 (0/19). Next: Starter bought/asked (want several %), whether
  BecomeHim sales hold.

- **11 Nov (v155)**, the owner: "improve the game, prices and gamepasses". Since 15 Oct 12,282 R$; 10 Nov alone ~3,190 R$. Bought /
  windows: JumpscareAll 431/2,988 (14%), BecomeHim 169/1,441 (11.7%, 10-13% every day), Revive 91/2,569, ReviveAuto 51/2,388,
  Starter 73/5,236, RocketNight 29/319, NightVision 1/115, ChooseRole 3/132. Done: **Become Him 25 → 35** (the owner set it back to 25 the same day,
  v157: keep 25), **Night Vision pass 25 → 15**. Kept: JumpscareAll 10, Starter 9 (the owner's prices),
  Revive 10 (hard rule). Repeat buying is low (89 prank buyers in the house, 110 pranks), so no multi-packs.

- **14 Nov (v161)**, the owner: "roll for a random weapon (10 Robux)... normal- bat, axe, rare- dagger, katana, epic- gun, scythe,
  legendary- hand flinging thing (like the one from slap battles, can also fling players as troll), plasma cannon... adjust the cooldown...
  spinning animation... legendary very hard to get but make the animation show it as just barely missing". **Weapon Roll** (developer
  product 3731210089, 10 R$, `Config.Shop.WeaponRoll`, `Config.Weapons`, server `WeaponService`, client `WeaponRoll`; GDD "Weapon Roll"):
  a 🎲 WEAPON button under the inventory in a night → a window with every weapon's real chance and the guarantees → Roblox's purchase
  window → a spin that stops on the server's roll. **v171**: also a 🎲 ROLL icon in the lobby dock (saved, spins at your next
  night's start; the icon counts saved rolls). Odds 30/30 · 14/14 · 5/5 · 1/1; Epic+ guaranteed within 10 rolls, a Legendary within 60
  (`WeaponPity`, saved); a Legendary stays 3 nights; weapons stun/shove/slow him with cooldowns, and `StunImmune` 6 s stops stun-locks; the
  glove also slaps every player its hitbox touches (v162; never the owner). **The near-miss animation was not built, on purpose**: the strip's other cards are drawn
  at the real odds. A staged near miss misleads kids, and Roblox's paid random items rules want honest, shown odds. Don't add one. Not offered where
  PolicyService restricts paid random items (`RollRestricted`). Next: `== SALES` WeaponRoll bought / asked, `weapon rolls` in the
  night logs, deaths/player (weapons make nights easier: if captures drop a lot, lengthen cooldowns).
  **v166 (the owner: "the weapon models look bad make it look much better and proper like the ones shown in image")**: each weapon is a
  textured Creator Store mesh (`Config.Weapons.List[k].Model`: nail bat 10365570926, fire axe 13074348727, Daedric dagger 9644828051,
  glowing cyan katana 8286185899, purple laser pistol 8886621180, red-black reaper scythe 8186983320, Slap Battles glove 15255642371,
  rainbow blaster 344218444), loaded when the server starts, every part pulled out of whatever held it, everything but meshes and
  textures thrown away, fitted to the grip by `shared/WeaponFit` (Axis / Tip / Len / Grip / Spin / Gun / Pre) in ToolService; the
  fitted copy sits in ReplicatedStorage.WeaponModels for the roll's 3D reveal; the old block models stay as the fallback. The hotbar
  and the roll's cards show each model's Creator Store thumbnail. Check a new one: inspect.luau for scripts, then
  `lune run tools/harness/fit_weapon.luau <Key> <cache> out.json` + `preview.mjs out.json <cache> out.png "<Key> noperson"` (the red box
  is the hand, the grey bar the forearm; forward is -Z). Test `weaponfit_test`.

- **30 Dec (v184)**, the owner: "Also improve gamepasses". 112,738 R$ since 15 Oct. **Passes sold to about half of whoever opened their window, but almost
  nobody opened one**, so no price changed; they're seen now: icons made for Roblox's round crop, a card shop, four stands beside the lobby walk
  (`World/PassStands`), one pass tile at the moment it would help (client `Offers`), the result card's one offer = what went wrong that night, VIP holds
  seven passes (99, 118 apart), bought mid-night = yours at once. GDD "Game passes you can see (v184)". Next: `== SALES` asked per pass (was 11-30 in
  ten weeks each), VIP.

**Secret ending "Down Here"** (2+ players, everyone zip-tied at once): the dinner (struggle while his back
is turned), he really leaves up the ladder for a while, signposted tunnels, notes give the cellar code,
alcoves to hide in, cellar hatch out. Endings Not Your Family / Forever Family.

## Marketing (Instagram reels)

- **WHAT THE NUMBERS SAY (23 Oct, the owner's screenshot; build every reel from this):**
  | reel | views | sends |
  |---|---|---|
  | #2 "you can't play alone" (`cant_play_alone_2.mp4`, 4 Oct, caption "he's still up there 👀") | **314K** | **26K** |
  | PEAK Part 1 (13 Oct) | 63K | 4.4K |
  | PEAK Part 5, "he was right outside the curtain" (15 Oct) | 24K | 2.7K |
  | PEAK Part 9, "he left you tied up down here" | 8.2K | 296 |
  | #N "never sleep over at jake's" (5 Oct) | 7.5K | 457 |
  | PEAK Part 7, candy trail | 5.4K | 236 |
  | PEAK "peak roblox horror game t..." (12 Oct) | 5.4K | 284 |
  | the gameplay series with HUDs and avatars (reels 36-41, 20-22 Oct) | under 5.4K each | |
  What won: **the game's own premise as a mystery told night by night** ("night 1: footsteps in the
  ceiling" → "night 4: the food goes missing" → "night 9: we found the hatch" → "someone's been sleeping up
  here" → "photos. of us." → "he's been counting the days." → "and tonight he's coming down."), the
  case-file card (TITLE / FEAR LEVEL 10/10 / SQUAD 1-4 / GOAL), a caption that implies he's still there
  (people send it to a friend: 8% send rate), real dread before one big scare, no HUD, no friends on screen.
  What didn't: other stories in the same format (jake's sleepover 7.5K), gameplay montages, HUDs, text
  overload, many small scares. **Rule: every new reel is a chapter of the attic mystery in #2's exact
  format (`comp_cantplay.mjs`, #2's slots and track), with a caption that leaves him still in the house.**
  Reel 42 = #11, its sequel: "he isn't up there anymore 👀". Reel 43 = #12 (`cant_play_alone_12.mp4`, 23 Oct):
  he's living in the house now (the TV on by itself, him at the top of the stairs, watching from the bedroom
  doorway, crawling down the upstairs hall, the lights out, behind the sofa: the maw tears open on the hit;
  RUN down the stairs), the **first reel with the v112 creature** (film2 draws the skinned mesh from
  `tools/creature/skin_frames.luau`, the game's own SkinPose). Caption: `he's not hiding anymore 👀 game in comments`. Reel 44 = #13 (`cant_play_alone_13.mp4`, 25 Oct): he wants a place in the family (five plates for four,
  someone ate from the fifth, him bent over the little sister's bed, him sitting at the head of the table
  (SkinPose `Sit`), "so tonight we're leaving", the car keys on his plate, at the front door: he's right behind
  you), the first with the v114 masked creature. Caption: `he doesn't want us to leave 👀 game in comments`.
  Reel 45 = #14 (`cant_play_alone_14.mp4`, 25 Oct): he sleeps where we hide (the hall closet open with his blanket
  inside, him in the bedroom doorway, him bent down at the bed, hiding in mom's closet: "it was still warm in here",
  his mask between the coats at the back of it; RUN, him crawling out after you). New for film2: skin_frames
  `head` + `noSkin` (only the mask, placed exactly). Caption: `he sleeps where we hide 👀 game in comments`.
  Reel 46 = **#1 again** (`cant_play_alone_1_v2.mp4`, 26 Oct; the owner: "Start from part one again"): #2's own story
  (314K) told from the start with the v114 creature and new shots: "night 1: footsteps in the ceiling." → "night 4:
  the food went missing." (the fridge, the dish licked clean) → "night 9: we found the hatch open." → "someone's been
  sleeping up here." (his nest) → "photos. of us." → "he's been counting the days." (the tally) → "and tonight he's
  coming down." (under the open hatch: his mask comes down out of the dark, then drops at you) → RUN (he crawls after
  you from under the hatch). Caption: `he's still up there 👀 game in comments` (#2's). The next reels count up again
  from #2 in this new run.
  Reel 47 = **#2** of the new run (`cant_play_alone_2_v2.mp4`, 26 Oct): he comes into my room at night: "night 10: my door
  was open." → "night 11: wet footprints. to my bed." → "night 12: a photo on my pillow." → "so we set up a camera." (on
  Jamie's bookcase, red light) → "3:12 am." (the camera's view of the door opening) → "he stood there all night." (the
  camera's view: him bent over the bed) → "he knew about the camera." (his head turns up to the lens, he comes at it) →
  RUN. Caption: `he knew about the camera 👀 game in comments`.
  Reel 48 = **#3** (`cant_play_alone_3_v2.mp4`, 27 Oct): he's learned our voices (the game's mimic): "night 13: mom called
  me downstairs." (the top of the stairs) → "mom was asleep." (her bed) → "night 14: it called lily. in my voice." (her door
  open, the bed empty, her blanket on the floor) → "her bear was on the stairs." → "tonight it was mom's voice again." (the
  kitchen arch glowing at the end of the hall) → "\"i made you something.\"" (a pot on the blue flame) → "mom doesn't cook at
  3 am." (him at the stove, back to you; his head turns right round, `Look` = [yaw, pitch]; he comes at you) → RUN.
  Caption: `he knows all our voices 👀 game in comments`.
  **The views (28 Oct, the owner's screenshot):** #12 **46.7K**; #11 3,787; #3 v2 3,097; #2 v2 2,401; #14 1,981;
  #1 v2 1,529; #13 1,525; PEAK gameplay Parts 5/6 1.3K/1.6K. #12 is the one reel with the **v112 look (no mask: the pale
  skinned body, the maw)**, and it shows him in four clips before the scare; the masked reels since show him once or
  twice and stay under 4K. **So: the v112 look in reels (skin_frames without mask.json) and him in most clips.**
  Reel 49 = **#4** (`cant_play_alone_4_v2.mp4`, 28 Oct), #12's recipe: he gets closer every night: "night 15: he was at
  the end of the hall." → "night 16: closer." → "night 17: at my door." → "night 18: at the foot of my bed." → "so tonight
  i stayed awake." (lamps on, the doorway empty) → "the hall was empty." → "he was already in here." (turn in bed: he's
  crouched beside it, the maw tears open on the hit) → RUN. Caption: `he gets closer every night 👀 game in comments`.
  Reel 50 = **#5** (`cant_play_alone_5_v2.mp4`, 28 Oct), the same recipe in the upstairs bathroom (the house's one bar of
  signal): "night 19: someone was on the roof." (lightning: him on the garage roof outside its window) → "night 20: at the
  window." → "night 21: in the shower." (his shape behind the drawn curtain, head turning) → "night 22: in the doorway." →
  "so tonight i locked the door." → "and hid in the shower." → "he was in here with me." (turn round inside: he's in its
  corner under the showerhead; the maw tears open) → RUN. Caption: `he wants the bathroom 👀 game in comments`.
  Reel 51 = **#6** (`cant_play_alone_6_v2.mp4`, 28 Oct), the same recipe in Lily's room: "night 23: lily said she made a
  friend." (lightning: him in her far corner, from her bed) → "night 24: he played with her dollhouse." (a light on inside it,
  him bent over it) → "night 25: he watched her sleep." (bent over the foot of her bed) → "night 26: he said goodnight." (in
  her doorway) → "so tonight i slept in her room." (on the floor, the door shut) → "3 am. her music box opened." → "someone
  was at her tea party." (sit up and turn: him hunched over her little table, back to you; his head turns right round over
  his right shoulder (`Look` yaw negative here), the maw tears open) → RUN. Caption: `she says he's her friend 👀 game in
  comments`. Captions keep their last words together with `\u00a0`.
  Reel 52 = **#7** (`cant_play_alone_7_v2.mp4`, 29 Oct), **a new hook** (after #4-#6 sat at ~1.4K), the masked v114 look as in
  the game, him twice before the scare (#3's dose): mom's texts. "night 27: mom texted "you up?"" (the phone lights up by my
  pillow) → "night 28: "come downstairs."" (him standing at the bottom of the stairs) → "night 29: "i'm in the attic."" (the
  hatch open, the ladder down, his mask in the dark above) → "mom's phone was in the kitchen." (face up on the island) → "so i
  texted back." (my phone in my hand, two bubbles) → ""where are you?"" (the empty upstairs hall) → ""behind you."" (turn
  round: him right there; the mask lunges into the lens) → RUN. Phones are film2 extras (`phone()` in reel52/scene.py: real
  size 0.25 x 0.47, a dim screen, ei ~0.5 or it blows out white). Caption: `don't answer mom's texts 👀 game in comments`.
  **#7 got 50K views** (30 Oct, the owner; #4-#6 ~1.4K): an everyday, relatable hook (texts from mom) beat the monster's look.
  Reel 53 = **#8** (`cant_play_alone_8_v2.mp4`, 30 Oct), the same idea: **the doorbell camera**. "night 30: the doorbell cam. 3 am."
  (its view: him at the end of the front walk in the rain) → "night 31: closer." (on the porch steps) → "night 32: he looked right
  at it." (bent down to the lens until his mask fills it) → "tonight it went off again." (my phone, the notification) → "the porch
  was empty." → "the front door was open." (from the stairs) → "he was already inside." (turn round in the hall; the mask lunges) →
  RUN (out onto the porch, him through the door after you). New in comp_cantplay: **`fr.cam`** = { label, clock [h, m, s], date,
  rain }: grey night vision through a round lens, ● FRONT DOOR / LIVE, a running clock, rain streaks; film2's IR is a wide spot
  `flash` from the camera (keep `bright` ~1.05 on cam frames or the porch blows out white). Caption: `never open the door at 3am 👀
  game in comments`.
- **Fourth format: "FIND HIM" — REJECTED** (the owner: "This is so bad Im not even uploading it… just make the next reel #8"). Don't
  make spot-the-monster / challenge reels again; stay with the #N format and everyday hooks. What it was: (reel 54, `find_him_1.mp4`, 30 Oct; the owner: "completely different than everything else… the
  maximum possible amount of views… <35 secs"): a 25 s spot-the-monster challenge, built for rewatches, pauses, comments ("found
  him on 3") and sends ("bet you can't get level 4"). Four still dark rooms with him hidden, harder each time: LEVEL 1/4 EASY (the
  front hall, standing by the door), 2/4 MEDIUM (the top of the stairs), 3/4 HARD (Lily's room, two eyes in the dark corner), 4/4
  IMPOSSIBLE (the open attic hatch, his mask far up in the black); a timer bar + seconds run out, a red ring snaps onto him and the
  shot punches in (and pulls him to the middle), "THERE."; on level 4 the mask drops at you (the scare). Hook from frame 0: "FIND
  HIM / only 1% find him on level 4". End card: the name, a search bar typing it, "what level did you find him on? ↓". No orange,
  no case file, no #2 track: white Outfit text, level colours green/yellow/orange/red, its own track (`reel54/audio.py`: a clock
  tick per second, a heartbeat faster each level, a drone a semitone up each level, ring stingers, silence before the drop).
  Tools: `comp_find.mjs`; scene.py writes `targets.json` (his face projected to the screen, per frame) for the ring. Caption:
  `can you find him? 👀 game in comments`.
  Reel 55 = **#8 (again)** (`cant_play_alone_8_v3.mp4`, 30 Oct; the owner asked for "the next reel #8" after rejecting FIND HIM;
  the doorbell reel 53 was also numbered #8 and may not have been posted), #7's recipe: **the family location map**. "night 33:
  someone joined our family map." (the phone by my pillow: a map, a new red dot) → "night 34: his dot was in our yard." (from my
  back window in a lightning flash: him on the lawn by the swings, looking up) → "night 35: in our kitchen." (from the hall arch:
  him at the island, back turned; his head turns right round) → "tonight his dot was on mine." (my phone: the two dots on one
  spot) → "i checked my room." (my door swings open: empty) → "i checked the hall." → "then i looked up." (the hatch open, his
  mask comes down out of the dark; it drops at you on 22.15 s) → RUN. film2 phones in reel55/scene.py draw the map (`phone(...,
  dots)`). Caption: `he joined our family map 👀 game in comments`.
  **The views (30 Oct, the owner's screenshot): #7 mom's texts 115K**, #8 the doorbell 12.6K, #8 the family map 4,956 (newest),
  #6 1,843, #5 1,467, #4 1,579. Quoted texts with a twist ("behind you.") win; sequels of the hit next.
  Reel 56 = **#9** (`cant_play_alone_9_v2.mp4`, 30 Oct), **the sequel to #7: mom texts again**. "night 36: mom texted "are you
  awake?"" (the phone by my pillow) → "night 37: "let me in."" (from my back window, lightning: him on the lawn looking up) →
  "night 38: "i'm upstairs."" (my door eases open: him at the far end of the hall) → "mom works nights." (her bed, made, empty)
  → "so i called her." (my phone: calling) → "it rang under my bed." (a light on the floor under the foot of my bed) → "someone
  picked up." (down on the floor looking under the bed: her phone lit, his mask behind it on its side, looking at me; it comes
  at you on 22.15 s) → RUN. Under Jamie's bed: a 1.6-stud gap at the foot (x -31.4), the camera at U + 0.85; the mask on its
  side is `head.roll` 1.45. Caption: `don't answer if mom calls 👀 game in comments`.
  Reel 57 = **#10** (`cant_play_alone_10_v2.mp4`, 31 Oct), the mom thread again: "night 39: mom texted "don't open the door."" (the
  phone by my pillow) → "night 40: someone knocked." (from the stairs, the front door jumping in its frame) → "night 41: "honey, open
  the door."" (from mom's window: his mask floating on the dark lawn; lightning shows the rest of him, looking up) → "mom has a key."
  (close on the knob) → "so i looked through the peephole." (walking up to it) → "nobody was there." (the peephole: a round fisheye
  porthole, the empty porch in the rain; comp_cantplay **`fr.peep`** = { rain }, drawn under the captions) → ""i'm not outside,
  sweetie."" (turn round from the door: him in the hall; the mask lunges on 22.15 s) → RUN (out the front door). Caption: `don't
  open the door for mom 👀 game in comments`.
  Reel 58 = **#11** (`cant_play_alone_11_v2.mp4`, 31 Oct), another everyday hook: **Lily's baby monitor** (mom works nights, #9).
  "night 42: lily's baby monitor turned on." (by my pillow) → "night 43: someone was humming to her." (the monitor's view: him in her
  room) → "night 44: "shh. go back to sleep."" (bent over her bed; his head turns to the lens) → "so lily sleeps in my room now." (her
  blanket on my floor) → "tonight it turned on again." → "it was showing my room." (him over her, by my bed) → ""shh. go back to
  sleep."" (turn in bed: he's crouched there; the lunge on 22.15 s) → RUN. The monitor's views use comp's `fr.cam` (label "LILY'S
  ROOM"). film2 now has no screenshot time limit (parallel full-size frames timed out). Caption: `don't check the baby monitor 👀 game
  in comments`.
  Reel 59 = **#12** (`cant_play_alone_12_v2.mp4`, 31 Oct), another everyday hook: **the smart speaker** on my nightstand (a film2
  cylinder with a cyan ring; the laptop hidden). "night 45: our speaker turned on at 3 am." → "night 46: "goodnight, jamie."" (him in
  my doorway) → "night 47: "playing lily's lullaby."" (him bent over her bed) → "so i asked who was home." → ""three people are home.""
  (the ring pulsing) → "mom's at work." (her bed, empty) → ""the third one is behind you."" (turn round at the speaker: him; the mask
  lunges on 22.15 s) → RUN. Caption: `don't ask it who's home 👀 game in comments`.
  Reel 60 = **#13** (`cant_play_alone_13_v2.mp4`, 2 Nov), another everyday hook: **the house alarm** (a film2 keypad by the front door,
  flashing red / armed green). "night 48: our alarm went off. 3 am." → "night 49: "motion: stairs."" (him at the bottom of the stairs)
  → "night 50: "motion: upstairs hall."" (him at the end of it) → "so mom changed the code." → "tonight it went off again." (my phone
  by the pillow) → ""motion: jamie's room."" (my door, shut) → "i was the only one in here." (turn in bed: he's crouched there; the
  lunge on 22.15 s) → RUN. Caption: `the alarm was right 👀 game in comments`.
  Reel 61 = **#14** (`cant_play_alone_14_v2.mp4`, 2 Nov), the texts again with a new twist: **the family group chat**. "night 51:
  "dad" joined our family chat." (the phone by my pillow) → "we don't have a dad." (him at the bottom of the stairs) → "night 52:
  "which room is lily's?"" (him in Lily's doorway) → "so mom blocked him." (my phone in my hand) → "tonight he texted me." → ""you
  look so peaceful."" (my door, open a crack) → ""goodnight, son."" (turn in bed: he's crouched there; the lunge on 22.15 s) → RUN.
  Caption: `we don't have a dad 👀 game in comments`.
  Reel 62 = **#15** (`cant_play_alone_15_v2.mp4`, 3 Nov): **a voicemail from my own number**. "night 53: a voicemail from my own
  number." (the phone by my pillow) → "it was my voice." (him at the bottom of the stairs) → "night 54: "i'm outside lily's room.""
  (him stooped in her doorway) → "so i turned my phone off." (in my hand: lit, then black) → "tonight it rang anyway." → ""i'm in your
  room."" (my door ajar, nobody) → ""in your closet."" (turn to my wardrobe: its left leaf creaks open, his mask in the gap; it comes at
  you on 22.15 s) → RUN. film2 gained `door2` (a second rig per shot: `shotCfg.door2` + `fr.door2`). Caption: `don't listen to the
  voicemail 👀 game in comments`.
  Reel 63 = **#16** (`cant_play_alone_16_v2.mp4`, 3 Nov): **Lily's walkie-talkie**. "night 55: my walkie-talkie crackled." (a yellow
  kid's walkie standing by my pillow, its red light) → ""is she asleep?"" (him at the foot of Lily's bed) → "night 56: "which bed is
  hers?"" (bent over her bed, his head comes round) → "so i took lily's walkie." (in my hand in the hall) → "tonight mine crackled
  again." → ""i can see you."" (the empty hall) → ""turn around."" (he's right behind you; the lunge on 22.15 s) → RUN. Caption:
  `don't answer the walkie talkie 👀 game in comments`. (Waiting for a render: `pgrep -f` on a pattern that's also in the waiting
  command's own line never ends; match the node process another way.)
  Reel 64 = **#17** (`cant_play_alone_17_v2.mp4`, 3 Nov): **the sleep app** that records you at night. "night 57: my sleep app
  recorded something." (the phone by my pillow: a waveform) → ""3:12 am: footsteps."" (from my doorway: him at the end of the hall)
  → ""3:14 am: breathing."" (him bent over my bed, his head comes round) → "so i slept with the lamp on." → "i woke up in the dark."
  (my door open a crack) → "new recording. 3:16 am." → "it was 3:16 am." (turn from the phone: he's crouched by the bed; the lunge
  on 22.15 s) → RUN. Caption: `don't check your sleep app 👀 game in comments`.
- **A new run from #1 (11 Nov**, the owner: "prepare the next two reels. Start from part 1 again with the original reel style. Make it
  high paced tension."): #2's format, look, music and slot lengths, but **cut fast**: every caption holds 2-3 shots, each inner cut a
  jolt (comp_cantplay `fr.jolt`, the edit.py's SLOTS of sub-shots), and the audio adds a hit on every inner cut plus a heartbeat speeding
  up to the silence before the scare (`audio.py`, on top of #2's track). His v149+ look (no mask; `skin_frames.luau` now writes
  `skin.tint` from Rig.SkinTint), the v154 house (`$S/stage154.json`). Reel 74 = **#1** (`cant_play_alone_1_v3.mp4`): footsteps in the
  ceiling, the hatch jumping, the fridge, the hatch open (him over the edge pulling back into the dark), up the ladder, the dolls facing
  the hatch, the photos, the tally (a fresh last mark), "then the ladder creaked." (his head and shoulders rise up through the hatch,
  he comes at you on 22.15 s) → RUN along the walkway. Caption: `he's still up there 👀 game in comments`.
  Reel 76 = **#3** (`cant_play_alone_3_v3.mp4`, 14 Nov): mom's texts (the 115K hook) meet the house's hall camera: "night 13: mom texted
  "who's in the hall?"" (the phone by my pillow | from my door's crack: nobody) → "nobody was." → "night 14: "why is the hatch open?""
  (the hatch down | him over the edge pulling back | my door shut) → "mom watches the cameras at work." (the camera in its corner | its
  view) → "tonight: "he's outside your door."" (my phone | my door) → ""don't open it."" (the camera: him hunched against my door, the
  zoom) → ""he's not in the hall anymore."" (the camera: my door open | turn in bed: he's there, the lunge on 22.15 s) → RUN. Caption:
  `mom watches the cameras 👀 game in comments`. Reel 77 = **#4** (`cant_play_alone_4_v3.mp4`): the doorbell cam turned round: "night
  15: the doorbell cam. 6 am." (our front door opens from inside, him walking away down the walk) → "he left every morning." → "night
  16: 11 pm. he came back." (up the walk, the steps, at the door) → "with his own key." (a key turning in our lock | the door shutting
  behind him) → "tonight he didn't leave." → "he's still inside." → "he's been upstairs all day." (the bottom of the stairs: he's on
  them, he comes down at you) → RUN out the front door. A second camera (`PORCHCAM`, the porch corner) for views of the door itself.
  Caption: `he has a key to our house 👀 game in comments`. Reel 78 = **#5** (`cant_play_alone_5_v3.mp4`, 17 Nov): hide and seek with
  Lily: "night 17: lily wanted to play hide and seek." (her room, her count) → "she always hid in her closet." → "night 18: "someone else
  is playing too."" (him silhouetted in her corner) → "tonight it was my turn to hide." (into my wardrobe) → "someone started counting."
  (through the crack: my room, a shadow crossing) → "but lily was asleep." → "so who was counting?" (his legs go past the crack; the
  doors whip open on 22.15 s, his face) → RUN. Caption: `never play hide and seek at 3am 👀 game in comments`. Reel 79 = **#6**
  (`cant_play_alone_6_v3.mp4`): my closet door: "night 19: my closet door was open." → "i shut it." → "night 20: wider." (my bedroom door
  ajar too) → "so i taped it shut." (grey tape across the doors) → "tonight the tape was on the floor." → "the closet was empty." → "so
  where was he?" (the torch across my room: nothing; turn in bed: he's crouched beside it, his face fills the screen on 22.15 s) → RUN.
  Caption: `don't tape the closet shut 👀 game in comments`. (A scare at a lying camera: keep his lean small (Duck ~1.4) and stop him ~5
  studs off, or his head ends up behind the lens.) Reel 80 = **#7** (`cant_play_alone_7_v3.mp4`, 22 Dec; the owner: "Yes make the reel"), Christmas, in the v172 winter house:
  "night 21: footprints in the snow." → "barefoot." → "they stop at our wall." (up the wall: him in the dark window above, pulling back) →
  "none of them lead away." (the lawn | the attic hatch, shut) → "night 22: five stockings. we're four." (the fifth big and brown) →
  "christmas eve: the tree turned itself on." (it flickers on; a music box Jingle Bells) → "there's someone behind it." (he rises behind
  the tree, leans out; the lunge on 22.15 s) → RUN out into the snow. Caption: `he's home for christmas 👀 game in comments`. film2 gained
  `fr.snow` { n, b } (falling flakes, never indoors) and `spec.neon`; comp_cantplay takes `fr.bright` on the card / end card too.
  Reel 82 = **#8** (`cant_play_alone_8_v4.mp4`, 22 Dec; the owner: "like the original one not the one we just did"), the first #N reel with the
  Lodger and the marble hall: five candles, and **the viewer can count them**: "night 24: the power went out." → "so we lit five candles." →
  "we put them down the hall." → "3 am. i counted six." (one more flame, higher up, hanging in the dark) → "the sixth one was moving." (his
  lantern; his shoes past a candle) → "then they went out. one by one." → "only his was left." (he bows, it goes out, his face on 22.15 s) →
  RUN; end card "count them again...". Caption: `we only lit five candles 👀 game in comments`. film2 gained `fr.xli` { index: factor } (a
  shot's lights one by one); `reel82/post.py` puts the glow round flames; comp_cantplay's first frame isn't black any more, and `text.polaroid` puts his real face on the card (`reel82/face_card.png`: use it from now on). Its
  clip filter multiplies by 1.45 unless edit.py sets `bright` (~1.1 for the fx renders, or the marble burns out).
  Reels 83-84 = **#9 and #10**, 23 Dec (the owner: "like the original style but go hard on creepy Christmas vibes"), in the v176 house. **#9**
  (`cant_play_alone_9_v4.mp4`): him walking the roof ridge across a huge moon, "christmas eve: lily heard bells on the roof." → "so we left cookies
  out." → "he ate them all. then he wrote back." ("Thank you, Lily.") → "then the bells came upstairs." → "one jingle. every step." → "then they
  stopped. at my door." (his feet in the light under it) → "that's not santa." → RUN. Its sound is the story: one jingle a step, then none.
  Caption: `if you hear bells, hide 👀 game in comments`. **#10** (`cant_play_alone_10_v4.mp4`): "christmas morning: one more present." ("To: Jamie
  / From: me") → "wrapped in our own wallpaper." → "inside: a photo. of me, asleep." (he's in it, by the bed: so who took it?) → "it was taken
  last night." → "then we saw the big one." → "it was breathing." (his face in the gap) → "don't open it." (the lid goes up, he rises) → RUN.
  Caption: `don't open the last present 👀 game in comments`. New shared tools: **`tools/xmas.py`** (a reel's `Reel` class, lights, tree, box);
  film2 extras take `text` / `img` / `wrap`, avatars `rot`; `reel84/photo.py` makes the photo; `FESTIVE=1` skin_frames, `BOX=1` stage_dump. **Keep the picture clear of the words**: the hook
  title covers y 0.34-0.68 of the frame, captions y 0.73-0.82: put him, faces and written props above or below them.
  Reel 85 = **#11** (`cant_play_alone_11_v4.mp4`, 23 Dec), the game's own piano: "night 28: someone was playing our piano." → "none of us can
  play." → "so we locked it. he played it anyway." (a chain and a padlock; the chain on the floor) → "tonight he set out four chairs." → "one had my
  name on it." → "the others were already taken." (the family sat there, smiling, clapping) → "then he stopped playing." (his head turns; the candles
  go) → his face on 22.15 s → RUN; end card "don't clap...". The piano is in the track and stops when he does. Caption: `none of us can play piano 👀
  game in comments`. film2 extras take `shape: "ring"`; `reel85/post.py` `LIFT` raises a dark shot's shadows before the comp's contrast (it puts everything
  under ~0.07 at black: use it for any candle-lit shot).
  Reels 86-87 = **#12 and #13**, 24 Dec. **#12** (`cant_play_alone_12_v4.mp4`), he knocks: "night 29: someone knocked on my door." → "nobody was there." → "night
  30: he knocked on every door." (he bows to each) → "he waits for someone to answer." (two shoes in the light under it) → "so we stopped answering." → "tonight the
  knocking was closer." → "it was coming from my closet." (its door creaks open, he's standing in it) → RUN; end card "don't answer it...". The knocks are in the
  track on the frames the door jumps (`knocks.json`). Caption: `if he knocks, don't answer 👀 game in comments`. **#13** (`cant_play_alone_13_v4.mp4`), our family photo:
  "night 31: someone was in our family photo." (far back in the dark arch: the viewer can find him) → "he wasn't there before." → "night 32: he was closer." → "so we
  burned it." → "in the morning it was back." → "tonight he wasn't in it." → "then i saw the glass." (his reflection comes up in it; turn round: nobody, then his face) →
  RUN; end card "check yours...". Caption: `check your family photos 👀 game in comments`. `reel87/photo.py` makes the prints (four real avatars on our sofa; `print_`, the
  reflection, the burnt one), `reel87/post.py` `flames()` draws real-looking fire over a shot: use it instead of glowing balls.
  Reels 88-89 = **#14 and #15**, 28 Dec. **#14** (`cant_play_alone_14_v4.mp4`), New Year's Eve (the game's v183 event): him on our roof under the fireworks → "new year's
  eve: we counted down from ten." → "someone counted with us." → "from upstairs. three. two. one." → "at midnight the lights went out." → "the fireworks lit up the
  hall." (red, blue: nobody) → "then he was in every flash." → "closer every time." → RUN; end card "don't count down...". Post it before 1 Jan. Caption: `if someone
  counts with you, run 👀 game in comments`. `reel88/post.py` draws the fireworks (`fireworks()`, behind him: the sky is masked by its flat colour); film2's `burst` +
  `flash` with one colour light a whole room; every flash has its bang in audio.py (`flashes.json`). **#15** (`cant_play_alone_15_v4.mp4`), the snowman (the game's own;
  the viewer can check it): "night 33: we built a snowman." → "it faced the road." → "night 34: it was facing us." → "night 35: it was closer." (shoe prints up to it) →
  "so we knocked it down." → "tonight there were two." (him beside it, snow on his shoulders; he looks up at our window) → "only one was snow." → RUN; end card
  "look outside...". Caption: `never build a snowman at night 👀 game in comments`. (A prop at several places: copies in `reel89/stage.py`, each shot hides the others by `near`. A shot light with `sh` keeps the shadow of
  its first frame: add `"dyn": 1` when he moves in it, or a lifted face stays black.)
  Reels 90-91 = **#16 and #17**, 30 Dec. **#16** (`cant_play_alone_16_v4.mp4`), a phone that sends me photos: him in the flash of a camera down the dark hall → "night 36:
  someone sent me a photo." (from "Attic") → "it was our front door." → "then our stairs. then my door." → "it only works from close by." → "so i turned it off." →
  "tonight one came anyway." (me, asleep) → "the last one was from right now." (me in bed, looking at my phone; a flash across the room: him) → RUN; end card "check your
  phone...". Caption: `don't accept the photo 👀 game in comments`. `reel90/photo.py` takes the flash photos in our real house and draws the phone's screens (PIL);
  scene.py's `phone` / `held` / `lying` put any screen in my hand or on the bed. **#17** (`cant_play_alone_17_v4.mp4`), Lily's dollhouse (the viewer can count): our house
  in small, four dolls; its attic lights up: a fifth → "night 39: lily's dollhouse looked like our house." → "four dolls. four of us." → "night 40: there was a fifth. in the
  attic." → "night 41: he was in our hall." → "so i threw him out." → "tonight he was back. in my room." → "i looked in its little window." (his real eye behind it, then over the
  roof) → RUN; end card "count the dolls...". Caption: `count the dolls 👀 game in comments`. The house and the dolls are extras in `reel91/scene.py` (`doll`, `tall`).
  Reel 75 = **#2**
  (`cant_play_alone_2_v3.mp4`): scratching above my bed, the hatch open again, wet footprints to my room, "so we nailed it shut.",
  "tonight i heard the nails." (a board hanging, the nails on the floor), the hatch open, "he was already down here." (turn round: him
  stooped right behind you) → RUN. Caption: `he's not in the attic anymore 👀 game in comments`. film2 gained `fr.extrasOver` (move an
  extra per frame). The compositors find Chromium at /opt/pw-browsers/chromium (PW_CHROME overrides).
- **Fifth format: the trailer (reel 81, `trailer_1.mp4`, 22 Dec**; the owner sent a hotel horror game's trailer: "Try making a reel based on this
  flow. The audio used is some liminal dreamy audio"): 23.4 s of slow, near-still, beautifully lit shots, one letter-spaced serif line each (EB
  Garamond, cream), a film print look, one sudden rush, an end card. The house in the snow "a new roblox horror game" → the marble hall "you're
  home alone for the night" → the long pale bathroom "your only task: survive the night" → him over the open hatch "don't go up to the attic" →
  his lantern crossing the upstairs hall "don't follow the light" → he bows "and if he bows to you..." → the lights go, he's running, the face
  opens (386-394) → his back "run" → at the head of our table "he thinks you're family" → the face, the name → in the snow, the upstairs light
  goes out "free on roblox, play it with friends" → PLAY NOW / ON ROBLOX. **Its own track** (`reel81/audio.py`, "Guest Room": warm detuned pads,
  felt piano, a music box, tape wow; one bar = 77 frames = one cut; everything drops out as he bows). Tools: `reel81/scene.py`, `render.sh`,
  `probe.sh`, **`comp.py`** (the grade, bloom, captions, end card; Python, reusable). Caption: `if he bows to you, run 👀 game in comments`.
- **Winning format: "ROBLOX HORROR GAMES YOU CAN'T PLAY ALONE #N"** — orange, plain outlined captions,
  case-file card (FEAR LEVEL 10/10), escalating captions ("night 1… night 19… tonight he's coming down"),
  RUN. + flash, end card "SEARCH IT ON ROBLOX". #2 got **115k** views, #5 61k, #7 did well. #8: the secret
  ending. #9: the pizza man → the 911 call (`reel20`). Latest: **#10** (bedtime: brushing teeth, lights out, the hall
  closet, "don't breathe."; `reel_source/reel21`). Keep #2's slot lengths so the cuts and **the same music** land identically;
  change the story/clips each time.
- **Second format: "PEAK ROBLOX HORROR GAME TO PLAY WITH FRIENDS (Part 1)"** (reel23, built to match the
  owner's reference reel instagram.com/reel/Dd4Lknqg4hh as closely as possible): slow first-person
  handheld walk through dark rooms (porch in the rain → lights out → hall → him), the hook word by word
  in the middle (PEAK yellow, ROBLOX red, HORROR GAME white, TO PLAY WITH / FRIENDS green, "(Part 1)"),
  then a small three-line card at the top (NAME / GAMEPLAY 10.5/10 / GENRE Survival Horror) and one
  spaced line low ("OUT NOW"), a pixelated grey jumpscare, a stretched blue glitch line, a noise-block
  glitch into a black end card. Music: **dark phonk** (`reel23/audio.py`, 112 BPM, E Phrygian: distorted
  808, cowbell riff, choir, a half-beat gated drop on the scare). Tools: `comp_peak.mjs`.
  reel22's version (third person, upbeat 128 BPM track, name banner on top, `comp_gameplay.mjs`) was
  rejected: "not at all what I wanted", and the upbeat song "sounded Christmas, not horror". Keep music
  dark; when copying a reference, match it closely (watch it frame by frame first).
  **Part 2** (`reel24`, `peak_horror_game_friends_2.mp4`): the owner asked for this format with **#2's
  song**: the clips keep #2's slot lengths (105/120/72/33/90/60/60/60/75/30 + 180 end) so #2's track
  (`reel24/audio.py`, a copy of #10's) lands identically; hook words on the music-box notes, the card's
  lines pop with the track's four pops after the drop, the scare on #2's 22.15 s hit, the glitch on
  RUN. Story: hiding under the dining table, he drops in upside down. The renders now include the
  Creator Store furniture (film2 `spec.props`, world = a stage.json).
  **Part 3** (`reel25`, `peak_horror_game_friends_3.mp4`; the owner: Part 2 "did really well, more
  like that"): same format and #2's track, new story: hiding in the upstairs linen closet, watching
  him through the crack (film2 `door` rig swings one wardrobe leaf), he leans to the gap, backs off,
  then the door is torn open on the 22.15 s hit; RUN: he comes up the stairs. Glitch "he's listening".
  (film2 now renders twice after a light-rig change: the first frame of every shot came out dark.)
  **Part 4** (`reel26`, `peak_horror_game_friends_4.mp4`): same format and track; hiding under the
  master bed, the room seen through the slit between frame and floor: the bedroom door swings open
  (film2 `door` rig on the door), his legs cross the room to the bed, walk off round the side, and on
  the 22.15 s hit the bed is torn up off you (the rig tilts the whole bed around z: film2 rigs take
  axis x / y / z). Card shot: the living-room fire; the far shot: him on the front lawn in a
  lightning flash, from the bedroom window. RUN: him coming down the stairs. Glitch "he can hear you"
  (longer lines run off the screen).
  **Part 5** (`reel27`, `peak_horror_game_friends_5.mp4`): the game's own big moment: the bathroom
  window with the one bar (rain on the glass), him at the bottom of the stairs in a lightning flash,
  hiding in the shower: his shape and glowing mask through the curtain (film2 `translucent` parts
  per shot), the curtain ripped open on the hit (curtain rig), RUN: he bursts out of the bathroom
  after you. Glitch "stay quiet".
  **Part 6** (`reel28`, `peak_horror_game_friends_6.mp4`): the game's name, the attic: the hatch open
  with the ladder down (film2 `door` rig on HatchPanel, axis x; ladder + boxes as `extras`), the climb
  looking up through the hole, his nest in his lantern's light (sleeping bag, bottles), the tally
  marks, his photos of the family and the scratched portrait, his head rising through the hatch,
  hiding behind a box while he goes to his photo wall, the lunge on the hit, RUN: he slides down
  the ladder after you. Glitch "don't go up". (He's taller than the attic's roof ties: stand him
  between them, x = -36 + 3.79n.)
  **Part 7** (`reel29`, `peak_horror_game_friends_7.mp4`): Halloween (the v96 event): the front walk
  of glowing jack-o'-lanterns, the candy hunt (a candy in the dark hall, taken: film2 `hideExtras`),
  a jack-o'-lantern on the top step and a trail of candy up the stairs, his legs in its glow, the
  tilt up to his mask (he looks down at you), the lunge on the hit, RUN: he comes down the stairs.
  Glitch "trick or treat". Pumpkin + candies are film2 `extras`; the world is a Halloween stage dump.
  **Part 8** (`reel30`, `peak_horror_game_friends_8.mp4`): the secret ending's family dinner under
  the house: zip-tied at his candlelit table, two friends (film2 `avatars`, seated pose, scared
  faces) across from you, him at the camping stove with his back turned, he turns and watches,
  walks round behind your friends and leans in over one, the struggle (shaky view), the stove's
  empty... he's beside you on the hit; RUN: out the dining-room door (rig on DiningDoor). Glitch
  "don't move". Place cards hidden (their names are SurfaceGui text, which film2 can't draw).
  **Part 9** (`reel31`, `peak_horror_game_friends_9.mp4`): the boiler room (what a capture is): you
  and a friend (avatar, arms behind, turned towards you) zip-tied to the pipes; the door opens, him
  in the doorway, he goes; you struggle free, the friend shakes their head; hide at the boiler's back
  corner; he comes back round past the water heater to your empty pipe, his head turns to the
  boiler... and he's at you on the hit; RUN out the door. Glitch "he heard that". (The boiler's
  burner faces +x: light our side of the room too or its back is a black block.)
  **Part 10** (`reel32`, `peak_horror_game_friends_10.mp4`): the garage: the red car under a dim
  bulb, the car keys on the pegboard (extras), the door from the house creaks open (rig on its
  Panel/Inset/Knob), crouched behind the car's trunk while he walks down its far side, bends to look
  in the back window, his head turns to the back of the car... he's round the corner on the hit; RUN
  out the side door. Glitch "he's in here". (The sedan is solid inside: no shots from its seats.)
- **The gameplay series** (`reel36`, `peak_gameplay_part1.mp4`, 20 Oct; the owner: the peak format "was
  better. But I don't want this whole story thing… I want gameplay… scenes like hiding, monster finding
  you, chasing you, scary jumpscare", "call it part 1"): the PEAK format numbered from (Part 1) again, on
  #2's track and slot lengths, no story text; a night as you'd play it, first person with two friend
  avatars (Riley blue, Jamie green): the living room → he's by the fireplace, they bolt → the chase up the
  stairs → the linen closet → Riley grabbed and dragged off ("Riley was caught!") → he folds down to the
  crack (the heartbeat minigame, "He's moving away...") → the doors torn open on 22.15 s → RUN. comp_peak
  now draws the **game's HUD** from `fr.hud` (objective, hotbar flashlight/taser, sprint bar, chat with
  the friends, notice, heartbeat lane), the **brand** (red tag every clip, name under it on the hook,
  the search-bar end card; `text.brand`, default on) and a stronger scare (`scareI`: 3 pixelated frames,
  then the real frame punched in, shaking, red flash). Fonts now from `marketing/fonts` (Outfit added).
  **Part 2** (`reel37`, `peak_gameplay_part2.mp4`, 21 Oct; the owner: "Make the next reel. I want it to be
  perfect."): same format and track; the 911 call at the bathroom window (call bar), a lightning flash:
  him standing on the garage roof right outside the glass (the roof is 3 studs under the sill) → the
  call goes through ("Police: 2:00" counting under the objective), running footsteps, the door bursts
  open, "[A voice, close] There you are." → he charges, the taser (held bottom right, mirrored; the bolt
  drawn to where he is on screen, projected from the shot's camera in edit.py) → into the shower (the
  translucent curtain) → Riley runs for it, "Riley was caught!" → boiler room: Riley zip-tied, the
  "Cut free" ProximityPrompt filling → "We're a family now." → turn round to the doorway → the lunge on
  22.15 s → RUN, glitch "he heard the call". comp_peak gained: `meter`, `cap`, `police`, `cnt`,
  `prompt`, per-frame `vm` and `zap` (header). Lightning seen through a window: a spotlight outside
  (`flash`) + a sky colour (`bg`), not film2's `lightning` (it lights the room). His face glow
  (`glow`) lights ceilings/floors near him: keep it low (0.5-2) when he's near a surface.
  Caption: `he heard the call game in comments` + the hashtags.
  **Part 3** (`reel38`, `peak_gameplay_part3.mp4`, 21 Oct; the owner on Part 2: "too much text… reduce
  text, increase gameplay and scares. Try using actual Roblox characters instead of your blocky thing"):
  **real Roblox avatars** in Roblox's own catalog items (film2 `avatar_rbx.js` + `avatar_items.luau`: the
  classic shirt/pants templates mapped onto the R15 block body, the classic head with real face decals
  (Smile, ZOMG, Uh Oh, :-o), real hair meshes on their attachments; spec avatar `rbx: { cache, skin,
  shirt, pants, faces, hats }`, per-frame `face`): Riley = Pal Hair (bacon hair) + Blue and Black
  Motorcycle Shirt + Black Jeans, yellow skin; Jamie = Orange Beanie with Black Hair + Denim Jacket with
  White Hoodie + Black Jeans with White Shoes. **Text cut to the hook, the tag + NAME line
  (`cardLines: 1`), the glitch line and the end card; HUD only the hotbar and the stamina bar.**
  **Four scares**: he climbs onto the kitchen island and pounces (comp_peak `jolt`: punched in, shaking,
  red flash, a hit + screech in audio.py), he grabs Riley in the front hall, he takes Jamie while you
  hide under the master bed (seen through the slit: his legs, Jamie lifted away kicking, the dropped
  flashlight), the turn-round lunge on 22.15 s; RUN. Glitch "he saw you". Portrait frames: friends
  10-15 studs away and fov ~70, or they fill the frame; his face glow near a ceiling makes a halo
  (glow 0.25 there). `reel38/probe.sh <frames>` renders single frames at full size.
  **Part 4** (`reel39`, `peak_gameplay_part4.mp4`, 21 Oct): same style as Part 3 (real avatars, little
  text). The upstairs hall → Jamie opens the linen closet, he's folded up inside and bursts out (jolt) →
  the chase down the hall, Riley and Jamie dive aside → **the ROCKET LAUNCHER** (the pass in action:
  comp_peak `vm: {item: 'rocket', kick, loaded}` on your shoulder, `rocket: {from, to, k}` trail projected
  to him, `boom: {at, k}`; film2 per-frame `burst` light paints the hall orange) → he's down; into Lily's
  play tent → through the flap: Riley crouched by the tea chair, he comes in and lifts Riley away (jolt)
  → he comes back, folds down to the flap, his face at the gap on 22.15 s → RUN. Glitch "he came back".
  Hotbar text.items flashlight + rocket. Caption: `he came back game in comments` + the hashtags.
  **Part 5** (`reel40`, `peak_gameplay_part5.mp4`, 22 Oct): **Become Him** (the 25 R$ product, the one that
  sells: 4 of 76): you play him, the camera behind him up under the ceiling (a 10-ft body indoors), his
  vision (the game's MonsterVision: comp_peak `fr.mv`, desaturated first so the tint reads red-grey, not
  purple), the YOU ARE HIM bar + LUNGE / SEARCH buttons (`hud.mon {caught, lunge, search}`) and red pings
  where a noise came from (`fr.pings`, projected in edit.py). Upstairs hall: Riley and Jamie ahead, Riley's
  flashlight swings onto him, they split; the lunge (jolt) → after Riley into the bathroom, the shower
  curtain pulled shut → a ping behind it → the curtain ripped open (jolt), Riley lifted kicking ("caught
  1") → out in the hall the linen closet door eases shut, a ping → Jamie's eyes in the closet: he folds
  down to the crack, backs off, the doors torn open on 22.15 s → RUN. Glitch "you are him". film2 `hide`
  takes `{names, near: [x, z], r}` (the bathroom door hidden, not every Panel). Caption: `you are him
  game in comments` + the hashtags.
  **Part 6** (`reel41`, `peak_gameplay_part6.mp4`, 22 Oct): the garage and **the TASER** (the 39 R$ pass): Riley
  and Jamie at the side door, the door from the house swings open behind you, him in the doorway, he comes on
  all fours (jolt) → the taser (comp_peak `vm` + `zap`, the slot's count 3 → 2), he goes down in the rig's
  `Stunned` gait, his head turns right round → he gets up and goes over the car (an arc of Chase poses
  in stop-motion steps) onto Riley (jolt) → Riley carried off → into the storage cabinet (rig on its left
  WardrobeLeaf, hinge z -16.1; the eye right behind the gap at z -18.7) → the heartbeat lane while he
  stands at it; his mask fills the crack (`Stare` with `duck` 3.4 and neck [0.9, 0, -0.4], ~5 studs out:
  the `Peek` gait leans him sideways out of a crack's view) → the doors torn open on 22.15 s → RUN.
  Glitch "he got back up". Caption: `he got back up game in comments` + the hashtags. (In the garage keep
  cameras off the workbench: x 61.6..65, z -27..-16.)
- **PEAK, again from Part 1 (4 Nov**, the owner: "Bring back the peak Roblox game thing with this sound. Start from part 1."):
  `peak_horror_game_friends_v2_part1.mp4` / `_part2.mp4`, reel 25's format (`comp_peak.mjs`) on #2's track, cut from reels 61-64's
  full-size renders by `marketing/reel_source/peak_r1/edit.py 1|2` (no new render: the raw frames were still in the scratchpad).
  Part 1: Lily's dark room, him in her doorway, at the end of the hall, bent over my bed, the lamp on then dark, my door ajar, the
  wardrobe creaks open (his mask in the gap) → scare → RUN; glitch "he was in the closet". Part 2: the empty upstairs hall, him at
  the foot of Lily's bed and bent over it, the stairs, my lit room, my door ajar, the hall, turn round: right behind you → RUN;
  glitch "don't turn around". Captions: `he was in the closet game in comments` / `don't turn around game in comments` + hashtags.
  **Part 3** (`reel65`, `peak_horror_game_friends_v2_part3.mp4`, 4 Nov): new footage (scene.py, downstairs): the fridge open a crack,
  it swings open by itself, him bent into it (his head turns right round), down behind the island, his legs go by, the kitchen empty
  over the counter, crawl for the arch: he's standing in it; back behind the island, look up: his mask over the counter edge, it comes
  at you on 22.15 s → RUN; glitch "he was in the kitchen". `reel65/edit.py` is the PEAK edit (no per-reel audio: #2's track).
  Crouched shots: keep the camera ~3 studs off the island or its edge hides him. Caption: `he was in the kitchen game in comments`.
  **Part 4** (`reel66`, `peak_horror_game_friends_v2_part4.mp4`, 5 Nov): the living room: the TV clicks on by itself, him standing
  in its static with his back to you (his head turns right round), down behind the sofa, his legs round its end, over the back: the
  static, nobody; crawl for the hall door: he's crouched in it; back behind the sofa, the TV goes dark, turn round: his mask right
  there, down at your level → RUN; glitch "he was behind the sofa". Caption: `he was behind the sofa game in comments`.
  **Part 5** (`reel67`, `peak_horror_game_friends_v2_part5.mp4`, 5 Nov): reel 50's bathroom night (#5 of the #N run) re-shot with the
  masked creature and cut as PEAK (the old shower PEAK Part 5 was 24K): lightning, him on the garage roof outside the window, his face
  at the glass, his shape behind the shower curtain (head turning), in the doorway, the door locked, inside the shower: he's in its
  corner → RUN; glitch "he was in the shower". Caption: `he was in the shower game in comments`.
  **Part 6** (`reel68`, `peak_horror_game_friends_v2_part6.mp4`, 5 Nov): the first reel of the v143 house and his v143 scuttle,
  rendered from a fresh stage dump (`$S/map143/stage3.json`): the upstairs hall's new console, lamp, paintings and sconces; the
  lights stutter out; him crouched low at the far end, head cocked; he scuttles at you and after you down the hall; down in the
  master bedroom's corner, the door creaks open (him low in the doorway), he crawls in; turn: his mask right beside you → RUN out
  of the door; glitch "he crawls now". Caption: `he crawls now game in comments`.
  **Part 7** (`reel69`, `peak_horror_game_friends_v2_part7.mp4`, 6 Nov): the first reel of the v145 house (walnut panels, burgundy
  damask, chandeliers; stage `$S/map145/stage_reel.json`, film2 now draws the wallpaper and the paintings): the lit front hall, along the
  family photos to Grandma's gouged portrait, the lights stutter out, him crouched on the top step, he comes down the stairs head first,
  after you down the hall; down by the foyer bench he crawls into the moonlight at the stair foot, looks round, goes off into the living
  room; look up: he's bent over you → RUN; glitch "he came down the stairs". (Bent over, his Duck leans him ~3 studs forward: keep him ~6
  studs from a crouched camera or his head ends up behind it.) Caption: `he came down the stairs game in comments`.
  **Part 8** (`reel70`, `peak_horror_game_friends_v2_part8.mp4`, 6 Nov): Dad's office (navy damask, walnut): from the lit hall the office
  door creaks open on the dark room and his desk lamp, his mask rises behind the desk, he comes over it, after you into the hall; in the
  coat closet watching through the crack (the north leaf open 0.5: film2 rig, positive opens it outward), he comes into the hall, his mask
  at the crack, he backs off... the door torn open on 22.15 s → RUN; glitch "he was in dad's office". Caption: `he was in dad's office game in comments`.
  **Part 9** (`reel71`, `peak_horror_game_friends_v2_part9.mp4`, 6 Nov): the first with the v147 creature and the game's new PEEK
  (stage `$S/map146/stage_reel.json`): the dark master bedroom, pushing in on the wardrobe; through its crack the bedroom door eases
  open, him stooped in the doorway; peek (the left leaf eases out): him in the middle of the room, back turned, long arms hanging;
  his head snaps round; back in, he walks right past the crack; peek again: empty, the door empty; back in, nothing; one more peek...
  his mask right there (22.15 s) → RUN. (From the left leaf's gap the bed side is hidden behind the open leaf: keep him right of the
  wardrobe's middle; the rig opens that leaf with a negative angle, scene.py flips every `door` value.) Glitch "he saw me peeking".
  Caption: `he saw me peeking game in comments`.
  **Part 10** (`reel72`, `peak_horror_game_friends_v2_part10.mp4`, 9 Nov): the first with the v148 face. The basement: down the stairs
  with the torch; in the far corner by the child's chair that faces the wall, him standing facing the wall too; closer, his long back;
  his head turns right round (the sculpted face in the torchlight); down behind the dust-sheeted furniture, his legs go past; peek over:
  the corner empty, the stairs empty; down again; turn... he's beside you (22.15 s) → RUN up the stairs. Glitch "he was facing the
  wall". (Bent over, Duck hid his head from behind: stand him straight for the back shots.) Caption: `he was facing the wall game in comments`.
  **Part 11** (`reel73`, `peak_horror_game_friends_v2_part11.mp4`, 9 Nov): the living room in the storm: lightning, his face pressed to
  the front window (him outside at z -31.3, lit by `bolt()` from high over the lawn); the next flash, gone; he crawls in from the hall;
  behind the long curtain (x -37.4) through the gap, he crawls across the rug; peek round it: him by the coffee table, back turned; his
  head turns to the curtain; back behind it; one more peek... his face right there (22.15 s; shoot the scare from the leaned-out
  position or the curtain blocks it) → RUN. Glitch "he was at the window". Caption: `he was at the window game in comments`.
- **Winter store art (v172)**: `reel_source/art172/` (scene.py + run.sh + post.py; needs `S`, see run.sh): real avatars in Santa hats, him,
  the snowy house → `icon_winter_*.png`, `thumbnail_winter_1/2.png`. (`tools/assets/mesh.mjs`: version 1 meshes' V was upside down.)
- **Third format: the "story" reel** (`reel33`, `someone_lives_story_1.mp4`, 19 Oct; the owner: "different
  style now (same sound but better writing)", not Part 11): a first-person story in short typed lines
  over found footage, on **#2's track and slot lengths**. Lowercase serif captions (Libre Baskerville)
  typed in the lower middle with one word in red, a soft dark backdrop; a camcorder overlay (● REC,
  "OCT 31 2026", a running clock, PLAY ▶ for the first second, scanlines, colour bleed); the scare as a
  negative flash into a shaking red frame; "RUN." huge and red; a black end card ("someone lives in our
  attic." / "search it on roblox."). The writing: "my sister kept saying / someone lives in our attic."
  (chunks on the music-box notes) → "we laughed at her. / every night." (on the drop's pops) → "then the
  power went out." → "those aren't ours." (his footprints) → "that's not a man." → "and it heard me."
  (his head turns right round) → "so i hid." → "i didn't breathe." → "it stopped." → the doors torn
  open on 22.15 s → "RUN." (up the stairs on all fours). Tools: `comp_story.mjs`; store art from the same
  renders: `reel33/stills.py icon|thumb` → `marketing/attic/icon_v99_*.png`, `thumbnail_v99_1920.png`.
  **Story #2** (`reel34`, `someone_lives_story_2.mp4`, 20 Oct): same format, branded, the v102 creature
  (his mouth opens; visible in the moonlit dark). "something has been / eating our food." → the fridge
  door swings open (film2 rig on the left leaf; its insides are `extras`, hidden while shut with
  `hideExtras`): "mom's lasagna was gone. / licked clean." → "the back door was open." (rig on its
  Panel) → "it never left." (wet prints between the island and the table) → "it stood in the dark."
  (living room) → "and it smiled." (close-up, the jaw opening in stop-motion) → "so i hid." (behind the
  living-room curtain, the hiding spot's view) → "it could smell me." (he creeps across the gap) →
  "i held my breath." (he leans down to the gap, reel 33's pitch trick; the curtain torn away on the
  22.15 s hit) → RUN. down the front hall.
  **Story #3** (`reel35`, `someone_lives_story_3.mp4`, 20 Oct): Lily's room (the v101 tea party):
  "my little sister / set a place for a guest." → "we thought he was / imaginary." (the empty chair)
  → "her music box opened." (rig on MusicBoxLid, axis x) → "the door creaked." (her door's rig) →
  "he came for tea." (him folded on the floor at her tea table: film2 `joints` with a Root
  translation, `[rx,ry,rz,tx,ty,tz]`) → "and he saw me." (head turns, mouth opens) → "so i hid in her
  tent." (the camera at the tipi's flap, two canvas `extras` framing it: the store tipi is one-sided)
  → "he knew i was there." → "don't. move." (his face folds down into the flap: from a flap at
  eye height 1.75 he stands ~10.5 studs out, pitch -1.36) → RUN. into the upstairs hall.
- **Every reel says plainly it's a new Roblox game, with the name** (19 Oct, the owner: the story
  reel "is barely advertising a new Roblox game to play… make sure people clearly see that"): a red
  **NEW ROBLOX HORROR GAME** tag + the name on screen from the first frame to the last clip, and an
  end card with the name big, "SEARCH IT ON ROBLOX" and a search bar typing the name, "FREE · 1-4
  PLAYERS · WITH FRIENDS" (`comp_story.mjs` `text.brand`, on by default). Reel 33 rebranded:
  `someone_lives_story_1_branded.mp4`. Do the same in any new format.
- Reels that show little of the game didn't work ("the goal is to maximize players"). Don't copy other
  creators' reels; vary colours; avoid AI-looking purple.
- **Caption format:**
  ```
  <short hook> game in comments

  #roblox #robloxhorror #horror #fyp
  ```
  **Pinned comment (2 Nov on: the game is all ages now; the 26 Oct text asked for Robux to unlock it):**
  ```
  Game- someone lives in our attic.
  Free on Roblox, now for ALL ages. Play it with a friend 👀
  ```
  **Every reel: give the caption and this comment as separate code blocks** (copyable; the owner asked).
- **The beat** is original (synthesized in code, no samples): "someone lives in our attic". Viewers ask
  for it — `marketing/beat/` has the 64 s MP3/WAV and a video to post it as Instagram audio (rename the
  audio to the game's name).

## Where we left off (update this at the end of every session)

- **1 Jan (v189 = place version 189)**, published; the owner: "Now check stats". v188's first 19 h (184 nights, 316 first-nighters, New Year's Eve): **v188's peek never
  ran**: `Peeker` asked `ctx.Thoughts.Pace` (it's `ctx.Pace`) and died on every device, 0 peeks; its test used stand-ins and client_test didn't have Peeker in its list. Fixed;
  client_test now fails if a controller the house starts isn't run by a test, and plays the peek with the real controllers and body. **A new client controller: run it in client_test, not
  only with stand-ins.** So v188 had no scare at all before the blackout: act I quits 22% of first-nighters (was 20%), those at 45-90 s 4% (was 7%), quit mid-night 63% (was 56%), deaths 0.34, captures
  0.60. The bathroom's share of captures 34% (was 42%), but the crash only drew him off on 25 of 75 drops (he wasn't in the house yet): it waits for him now. Visits 762,991, 242 up / 273 down (next code at
  250), 2 playing at 07:00 UTC; 31 Dec ~159 R$. Next: `--since=189`: `looked round a corner` (seen / player; no answer must be ~0), act I quits, `DrawnAway` vs `DrawBusy`.

- **31 Dec (v188 = place version 188)**, published; the owner: "Check game statistics and improve. Also the dialogue and its flow is really messy... The
  jumpscares that happen across the run are really bad..." Done: he looks round corners, the night's words (see Pacing, v188), out of the bathroom. v184-187's logs (396 nights, 633
  first-nighters): first task in 17 s (was 41), act I quits 132 (was 232 of 629), but first-nighters still quit mid-night 56%, **58 of 159 act I quits at 45-90 s, right on
  the old room scare**; **42% of all captures were in the upstairs bathroom** after the 911 call; deaths 0.31 / player; surprises landed 0.03; 7/7 surfaces loaded, his body ok 772 of 772,
  wedged 0.4 a night. 112,977 R$ since 15 Oct, no price changed (WeaponRoll 816 / 2,238, JumpscareAll 3,838 / 44,278, BecomeHim 1,512 / 18,168). Can't see or hear the real client: check on a
  phone that you notice him (not too rare, not too far), that he draws back slowly and isn't seen through the wall, and that the lines read in order. Next: `--since=188`: `looked round
  a corner` seen / player (want 1-2), act I quits at 45-90 s, HallBath's share of captures (want well under 42%), `DrawnAway`. Next reel: #18.

- **31 Dec (v187 = place version 187)**, published; the owner's second screenshot: the sky still black (the ADMIN pill was right). v186 blamed the Atmosphere's haze; that
  wasn't the main cause. Boosted 18x the screenshot had our clouds in it: Roblox fades the skybox to almost nothing at night (several devforum threads say the same). Done:
  GDD "The night sky (v187)". The moonlight's strength is a guess (a noon sun is much stronger than the moon was): **check on a phone** that the street isn't
  too bright or too dark, the lobby too; the one number to turn is `Brightness` in `NightSky.Air`, the fog's `FogStart` / `FogEnd` beside it.

- **31 Dec (v186 = place version 186)**, published; the owner (a phone screenshot of the street): "The sky is just fully dark". It didn't fix the sky (see v187). Done: `World/NightSky` (see World, v185; GDD "The night sky"): haze 0, moonlit
  clouds over snowy hills until 5 Jan, then pale clouds with Roblox's moon; the street a little lighter; the ADMIN pill off the objective box, top right. Can't
  see the real client: check on a phone that the moon and clouds show from the street and the lobby, the far houses still fade, the snowy hills join the snow without a
  hard edge, and the house isn't brighter by the windows than you'd like.

- **31 Dec (v185 = place version 185)**, published; the owner sent a reel of 12 rendering techniques: "Watch this video and apply changes to the map." Done: see
  World, v185 (GDD "From paint to film"). Roblox can't do: real mirrors (shiny floors reflect the sky and light, not the room), its own ambient occlusion on
  phones (hence the soft shades). Can't see the real client: check on a phone that the living room's parquet, the attic and the cellar show the new surfaces (the server log says
  "[Grain] 7 real surfaces loaded"), no grey floors, the moonlight in the dark house reads as moonlight (not a torch), the beams have no hard edges, the lampshades
  aren't too bright, the frame rate. Next: `--since=185`: "real surfaces loaded (of 7)" (want 7 every night), phone fps and `Perf.Low` against v184.

- **30 Dec (v184 = place version 184, reels 90-91 = #16-#17)**, published; the owner: "I feel like the starting of the game is a bit complex... There's too many
  exclamation points everywhere. Make it only at the immediate quest location. And make the objective box much clearer and like the first thing you see. Also
  improve gamepasses. Make the next 2 reels." Done: one box, one "!" (see HUD); game passes you can see (see Economy, v184). v183's logs (690 nights): first-nighters
  quit mid-night 53% (232 of 629 in act I), solo no ending 84%, deaths 0.38 / player, SLAM offered 0.73 / used 0.07 per player, HAUNT HIM used by 77 of 444 dead,
  wedged 0.4 a night. 760K visits, 239 up / 272 down (next code at 250). Can't see the real client: check on a phone that the box sits in the middle of Roblox's
  top bar and is easy to read, the shop's cards and icons load, the four stands by the lobby walk and their prompts, the new models in the hand (taser, rocket,
  goggles, flashlight). Next: `--since=184`: time to OrderPizza:Menu and act I quits (want under 232 / 629), passes asked and bought, `PassOffer`. After 5 Jan the owner
  puts the usual icon, title and description back. Next reel: #18.

- **28 Dec (v183, reels 88-89 = #14-#15)**, the owner: "Continue updating the game and make the next 2 reels". **Published as place version 183, 28 Dec 11:45 UTC** (the API key
  "Publisher" had expired that morning and the owner renewed it: every call answering 401 means that again; only the owner can renew it in Creator Hub → API Keys). Done in v183: HAUNT HIM and New Year's Eve (GDD),
  from v181's logs (276 nights): 57 of 132 hunt quitters were dead, gone a median 13 s after the card; 141 of 223 deaths had friends still in. Next: `--since=183`:
  the HAUNT HIM line (how many of the dead use it, how long they stay), 238 likes: at 250 add the next code. Can't see or hear the real client: check on a phone the 👻 button and
  him going to the noise, the countdown, the fireworks (sound 138080762's loudness was never measured). Don't name a new test like an old one (`haunt_test` is v131's;
  v183's is `ghost_test`). After 5 Jan the owner puts the usual icon, title and description back. Next reel: #16.

- **24 Dec (v182 = place version 182, reels 86-87 = #12-#13)**, published; the owner: "Continue updating the game and make next 2 reels". Logs of v180-181 (379
  nights): v180-181's fixes worked (first task 25 s, was 51; last chore to doorbell 17 s, was 30), but 545 of 600 players who reached the dark were caught, 338 of
  466 first times in an open chase, deaths 0.39 / player (was 0.27); the attic chapter hardly happened (98 dropped calls, 22 booster plugs). Done: SLAM the
  door (see The intruder), the bow in the middle of a run, the booster blinks and beeps, longer peace up there. `pull_stats.py` has a SLAM line. Can't see or
  hear the real client: check on a phone that the SLAM button comes up in time and sits clear of SPRINT, and that the knocks and the break-in read. Next:
  `--since=182`: slams offered / used / caught within 60 s, deaths/player (want ~0.27), booster plugs per drop, Glared/player. Next reel: #14.

- **23 Dec (v181 = place version 181, reel 85 = #11)**, published, same request. The logs again: 29 s of nothing between the last chore and the doorbell, then 68 s of the
  pizza man talking. Done (GDD "The pizza man, without the waiting (v181)"): his car sets off while the last step is still being done, and a tap on the
  conversation box moves a line on (anyone in it; it never picks an answer). Can't see the real client: check on a phone that a tap on the box works and the
  thumbstick still does once he's gone. Next: `--since=181`: Windows -> Door (want ~10 s, was 29), Door -> act II (was 68 s). Looked at and
  left alone: "hatch opened, booster never plugged" (mostly groups fetching the car keys early, who still reached an ending). Next reel: #12.

- **23 Dec (v180 = place version 180)**, published; the owner: "Find work for yourself and work. Keep working". From the logs of v171-179: **the first
  task is the leak** (first-nighters took a median 41 s to find the pizza menu, alone 48-76 s, veterans ~17 s; 106 of 219 solo first nights ended with
  nothing done; whoever does the first task mostly stays), and in-hunt deaths rose with v177's better hunter (39% → 50%). Done (GDD "The leaks (v180)"):
  the menu hangs at eye level on the fridge, big and drawn, and the fridge's own "Open" waits until it's read; **he no longer hears his own doors** (their
  slam pulled his charge back to the door: he paced there and lost the player; the police bursting in drew him too): a door he opens makes an "Intruder"
  noise he ignores; Mrs. Okafor waits `Attic.OkaforAfterPlug` 50 s once the booster's in (she rang the police 0-1 s after it, so nobody made the attic
  call); on a first night, Normal, whoever gets free is left alone longer (`RookieFreedGrace` 16, `RookieFreedLeaveAlone` 18). In the harness: 0 late, 0
  wedges, 0 failed routes in all six catch modes. hunt_test had hung silently since v179 (the piano's loop): fixed, and `runall.sh` now shows a test that
  times out. Can't see the real client: check the menu on the fridge on a phone. Next: `--since=180`: time to OrderPizza:Menu (want ~20 s), solo first
  nights with nothing done, Help:Cell per plug (was 39 of 89), deaths/player and hunt quits (he's relentless now: if they climb, lengthen the graces).

- **23 Dec (v179 = place version 179)**, published; the owner: "Make it scarier with more sound effects. Also just rework a lot of map and
  models." Done (GDD "The house's own voice", "Somebody at the piano", "The house, refitted", all v179): client `HouseVoice` (radios that hiss as he
  nears, his steps and dust overhead, the clock stopping, drips and wind, the hush when he bows, three polite knocks at your hiding spot), 13 more
  noises off; **the piano** (once a night in the dark: go and look and he's sitting at it); ~25 new Creator Store models and a wine cellar,
  pool room, garage in brick, marble washstands, carved wardrobes; at the blackout a coat and top hat nobody owns hang in the front hall.
  Can't hear or see the real client: check on a phone the balance (radios, drips, knocks not too loud), that all the models load, the piano
  figure sits on the stool, and the frame rate. Next: `--since=179`: `Piano` (Saw) per night, deaths/player, hunt quits, phone fps.

- **23 Dec (v178 = place version 178)**, published; the map pass goes on ("Just keep working on new things and find things to fix"): real cars
  everywhere (GDD "Real cars (v178)"), the police car above all (it was four boxes at the winning moment), the pizza and police cars drive round
  the parked van instead of through it. **Check a Creator Store model's triangles before using it** (one car had 104,000). Can't see the real
  client: check that the cars load (garage, street, the pizza man's, the police's) and the lamps sit on the cruiser's roof.

- **23 Dec (v177 = place version 177)**, published; the owner (a phone screenshot: him standing at the top of the ladder): "What is he even doing...
  He isn't even trying to catch me half the time. After he climbs up doesn't even do anything. I want perfect pathfinding. And the map still needs
  refining... I don't see a most time survived leaderboard from endless. And his hat is bugged into his face... Make the designs even more
  sophisticated." Done (GDD "A hunter that reaches you (v177)" and the two after it): the real cause of his ~24 wedges a night (Roblox's MoveTo stops
  a stud short of a corner), hops off cut-off spots, routes that end on your side of the wall and your floor, the pounce on anyone up on
  furniture, no grabs through walls, straight at you after the ladder, shorter leave-alone times; the hat on his head and a richer dress; rugs, tiled
  floors, brick cellar, attic boards, bare trees, the hole by the stairs; an ENDLESS board of its own in the lobby. **He's much better at
  catching now: check deaths/player and hunt quits first** (v128's warning), and `--since=177`: wedged, `Hop`, `Around`, failed routes. In the
  harness: 0 wedges, 0 failed routes in the final catch runs. Can't see the real client: check on a phone the hat, the pounce when you're up on
  a table, the rugs and trees loading, the ENDLESS board (the owner is left off it, "Your best" shows).

- **23 Dec (v176 = place version 176, reels 83-84 = #9-#10 of the new run)**, published; the owner: "Continue updating and refining the game.
  Make the next two reels. I want it like the original style but go hard on creepy Christmas vibes." Logs since 171 (1,827 lobby visits; 695
  nights on 174-175): first-nighters quit mid-night 48% (phones 56%, PC 38%), saw the end 61%, ANOTHER NIGHT 14%; solo nights 24%, 83% no ending;
  join-the-community 992 asked / 51 joined; his body ok 1,324 / fallback 1; deaths 0.27 and captures 0.65 / player; heartbeat 993 passed / 216
  failed; the stare 0.08, surprises begun 0.27 / landed 0.04. 110,696 R$ since 15 Oct, rates unchanged, no price changed. Done: the Christmas
  layer (see World, winter event v176); **he stood still under anyone on the ladder, in the hatch or up on furniture** (one night in 15 logged up
  to 384 failed routes: such a goal is now taken at the floor under it, and he gets off a cut-off spot of the survey first:
  `NavGrid.findPathOff`, stat `Off`, test `navai_test pockets`); `Attic.DropGrace` 20 → 32 (65 of ~110 captures within 40 s of the dropped call
  were in that bathroom). Can't hear or see the real client: check on a phone that the bells read as sleigh bells and aren't too loud or constant,
  the names on the stockings, the letter's prompt, and that he rises out of the present (not through its side). Next: `--since=176`:
  FailGrid_UpperHall_UpperHall (was 5.5 a hunt), HallBath captures, `GiftBox` / `Letter` per night, act I quitters who'd done nothing yet (43 of
  ~140, mostly phones). **After 5 Jan: put the usual icon, title and description back.** Next reel: #11.

- **22 Dec (reel 82)**: #8 of the new run, five candles (see Marketing). No game change. Next: its views against #7 (Christmas) and the trailer;
  if people comment counts, make another one the viewer can check (count, spot the change). Next reel: #9.

- **22 Dec (v175 = place version 175)**, published; the join-the-community window at the start of a night (see Lobby, v175). Can't see the
  real client; the owner is in the community, so they never see it: a friend who isn't has to check it. Next: `--since=175`:
  `asked to join the community` / joined in the lobby and the nights (and act I quits in the first 30 s against v174: if they rise, move the window later).

- **22 Dec (v174 = place version 174, reel 81 = the trailer)**, published; the owner, with another game's trailer: "Try making a reel based on this
  flow... I like this map design much better and the graphics look really good. And my games monster is just a typical zombie I want some
  sophistication. So improve the map and the monster, and then make the reel." Done: the Lodger (The intruder, v174), the grand house (World,
  v174), the trailer (Marketing, fifth format); the TV report now says "a very tall man, last seen in a long black coat". Can't see or hear the
  real client: check on a phone that all of him loads (head, hat and lantern on the body, not left behind), his lantern's light doesn't cost frame
  rate, the coat doesn't tear when he runs, the bow reads before a run, the marble floor isn't too shiny, the halls aren't too dark after the
  blackout. Next: `--since=174`: Perf.Skin (ok / reset / fallback), phone fps with him on screen, rating; the trailer's views against #3-#7.

- **22 Dec (v173 = place version 173, reel 80 = #7 of the new run, Christmas)**: the reel (see Marketing) showed that the winter footprints ran
  through the lawn's tree and under a bush, and in the lobby through a circle and the big tree: both lines moved onto open snow
  (winter_test checks the house's), and the stockings are rounded (they looked like pipes). Next: the reel's views against #3-#6 of this
  run, lobby visits per hour after it's posted.

- **22 Dec (v172 = place version 172)**, published; the owner, after a month away: "update the game and make major improvements. Update
  and improve everything." Live before it: 0 playing, 746,220 visits, 10,175 favorites, 230 up / 262 down (47%). Lobby visits a day 2,516
  (17 Nov) → 240-362 (Dec); ~100 R$ a day in December, 13,488 since 18 Nov; bought / asked held up (WeaponRoll 156/643, JumpscareAll
  463/4,746, BecomeHim 161/1,877), so it's **traffic, not prices: none changed**. Logs since 4 Dec: 65% brand new, ~1% back another day,
  ANOTHER NIGHT 15% / 21%, first-nighters quit mid-night 50%, bunched 20-80 s into the blackout (dark, him not there yet); the stare
  fired 0.01 / player, surprises 0.14 begun / 0.03 landed. Done: **ENDLESS mode**, **the winter event** (both below), he's in the
  house 15 s after the blackout (`Director.HuntDelay`, was 35), the stare before every kind of loud run, surprises may cut into a quiet
  chase, his wedging in doorways fixed (his head hit every door frame: `IntruderGhost` collision group), code SNOW. Test fix: a failing test could print past its FAIL line
  and look fine (lobby_client_test did): `runall.sh` now shows the FAIL. The free badge quota can't be read with this key ("Scope not
  authorized"), so no winter badge. **For the owner** (the key can't): paste `marketing/attic/description.txt`, upload
  `icon_winter_512.png` + `thumbnail_winter_1.png` / `_2.png`, title `[❄️ WINTER] someone lives in our attic. [HORROR]`. **After 5 Jan:
  put the usual icon, title and description back** (the game's winter turns itself off; the description names SNOW and the event).
  Can't see the real client: check on a phone the snow (thick enough, not in the rooms), the tree and snowman models loading, the
  present's sign in the lobby, four vote boxes, ENDLESS's clock at the top. Next: `--since=172 --from=2026-12-22`: ENDLESS runs per
  veteran and their length, returning players, quits 20-80 s into the blackout, `Gift` / `Present`, stare and surprises per player.

- **17 Nov (v171 = place version 171, reels 78-79 = #5-#6 of the new run)**, the owner: "Analyze all game and gamepass statistics and
  improve each. Give ways to increase player count", then "Player count dipped a lot (peaked at 1350 now 30)". **The cliff**: lobby
  visits climbed for 38 h after the last publish (peaks ~2,200/h in the sample on 15 Nov, ~1,240/h on 16 Nov), then fell from 433/h to
  50/h in one hour at 17 Nov 05:00 UTC, with no script errors, no change in quit rates and no publish: Roblox's recommendations stopped
  sending players (the game itself didn't break). 660K visits, 9,117 favorites, rating 201 / 224 (47%; under 50% hurts discovery).
  **Sales: 95,719 R$ since 15 Oct; 15 Nov 28,883 R$, 16 Nov ~22,000.** Bought / windows since the funnel: WeaponRoll 614 / 1,419 (43%),
  JumpscareAll 3,279 / 38,385 (8.5%), BecomeHim 1,313 / 15,883 (8.3%), RocketNight 222 / 3,276, Revive 969 / 38,942, Starter 507 /
  40,558 (1.3%), NightVision 25 / 1,354, ChooseRole 19 / 1,708. Logs since 165: 69% of lobby visits brand new; first-nighters quit mid-night
  53% (act I 2,104: 633 within 15 s of arriving, 363 of them alone; the rest over the pizza/popcorn chores at 1-4 min); solo nights 22%,
  91% no ending; heartbeat fails 27% of first-night tries (was 40%); deaths 0.23 / player; consoles 21% of visits, tablets 22%. Done: the lobby 🎲 ROLL,
  code HIDE (see Lobby, Economy; GDD "The roll in the lobby... (v171)"). Told the owner: drop "[🎃]" from the title (Creator Hub; the key
  can't), new icon/thumbnail test, post reels daily, ask for likes. Next: `--since=171`: WeaponRoll asked (want far more than 1,419 /
  2 days) and bought rate, lobby visits per hour (did discovery come back), rating.

- **15 Nov (v170 = place version 170)**, published; the owner: "Make jumpscare everyone jumpscare other people in the server only, not the
  user". Done: the buyer isn't scared any more (v165-169 scared them too), only told "😈 You jumpscared N players!"; the full panel's
  TROLL "😱 Jumpscare Everyone (just me)" still shows it (see Economy, v115 note). client_test checks the buyer gets no scare.

- **15 Nov (v169 = place version 169)**, published; the owner: "Why is player so tall now". v166 made the house's height scaling wait
  for the whole avatar (the hair/face fix), but it still measured with the Head part found at spawn: stale by then (moved or swapped),
  so the height could come out tiny and the scale hit its x1.4 cap; and scaling that now sticks (before, a scale-up made before the
  avatar loaded was mostly undone by it) made everyone the full 6.1 studs. Now: measured from the parts there now (head top to the
  feet), nothing outside 3.5-9 studs trusted, target **5.6** (was 6.1), x1.2 at most (was 1.4) (`PlayerStateService` measure /
  normalizeHeight; test `height_test`). Can't see the real client: check on a phone that players look a normal adult height.

- **15 Nov (v168 = place version 168)**, published; the owner: "Make the jumpscare faster and scarier. Also place a big light over the
  lobby circles that area is quite dark". Done: Jumpscare Everyone ~1.5 s (was ~2.5): the lights stutter and show him in two flashes,
  he's at your face in 0.12 s, then thrashes and screams against the lens (harder shake, his head whipping, a blur punch, a second
  scream, the light buzzing); the capture jumpscare 1.3 s (was 1.7), a faster slam; a floodlight gantry behind the circles (see Lobby,
  v168). Can't see the real client: check the gantry's light on the circles at night (not blown out, no harsh shadow) and the scare's pace.

- **15 Nov (v167 = place version 167)**, published; the owner: "Jumpscare looks terrible i don't even see him. Make it so that he comes
  up to your face and shakes and screams." Found: Jumpscare Everyone drew him in a ViewportFrame from a copy of whichever model of him
  was nearby (in the lobby only the far-off watcher, maybe not streamed in; his skinned body didn't show there), and the capture
  jumpscare's camera still aimed between his neck and head (the v112 creature's maw), his face off the top of the picture. Done: see
  Economy (v115 note, v167) and The intruder's jumpscare line (v167). Can't see the real client: check both on a phone (his face fills
  the screen, the shake, the room really goes dark behind him in the lobby and the house, the camera and lights come back after).

- **15 Nov (v166 = place version 166)**, published; the owner sent Roblox's feedback CSV + a screenshot of glowing card-art weapons:
  "Analyze all game statistics and gamepass statistics and improve them. Also the weapon models look bad make it look much better and
  proper like the ones shown in image. Also analyze all feedback and make valuable changes." **Sales: 48,233 R$ since 15 Oct; 14 Nov
  alone 15,289 R$** (BecomeHim 5,572, JumpscareAll 4,830, Revive 1,485, WeaponRoll 1,055). Bought / windows since the funnel: WeaponRoll
  **190 / 493 (38%, the best rate of anything)**, JumpscareAll 1,630 / 18,277 (9%), BecomeHim 697 / 8,364 (8%), RocketNight 130 / 1,688,
  Revive 464 / 18,371, Starter 266 / 20,495 (1.3%), NightVision 10 / 749, ChooseRole 9 / 730. Logs since 161 (a 4,000-key sample: 36,684
  lobby visits, 3,317 nights): consoles 19% of visits; first-nighters quit mid-night 59% (act I 1,587, **481 of them within 15 s: 30%, was
  58% before v159's 15 s countdown**); solo nights 24%, 92% no ending; heartbeat failed 1,164 of 2,905 first-night tries (40%), 271 of
  the 1,307 fails quit within 90 s; v165's climb gap logged 3.2 failed attic routes a night (he stood still instead of waiting at the
  ladder). Feedback (~130 new comments, mostly kids, mostly positive): two phone downvotes in Spanish / German ("the instructions block
  my view, it says to tap to remove it, why doesn't it go away? I died because of it", "the writing didn't go away so I couldn't see
  anything"), "too much things pop out at the same time", "wheres my hair and face bro??" / "fix avatars items" (PC), "zoom all the
  way in to my avatar", "my screen moves by itself" + "very laggy" (console), "more than 4 players" / "make slots" / "6 people" (3),
  "no one to play with" / "I need friends" (3), scarier vs scared (mixed). Done: **the weapons are textured Creator Store meshes**
  (see Economy, v166), with their thumbnails on the roll's cards and in the hotbar and a turning 3D reveal of what you won; **the
  survival tips' card** ("HE'S IN THE HOUSE", opened as the hunt starts) was taller than a phone once translated, its GOT IT off the
  screen: four short lines now, and every notice card shrinks to fit the screen and has a ✕ (`Notice` fit); **avatars**: the house
  scales everyone to adult height and gave up waiting for the avatar after 6 s, so hair / a face / a head that loaded later stayed small,
  sunk in the body: it waits for the whole avatar now (30 s); the lobby lets you zoom right in (min zoom 9 for the first second, then
  0.5); the fear tremor that drifted the camera at low nerve is a fifth as strong and only near the bottom; a first night's heartbeat on
  Normal allows one more miss (`Heartbeat.RookieMisses`); he waits at the ladder's foot during the climb gap instead of failing the
  route (`LadderWait`); the 🎲 tile flashes gold when the hunt starts and when he comes after you, if you've no weapon (45 s apart);
  the Starter Pack now holds a free Weapon Roll too (`Starter.Rolls`, its Roblox description updated; never where paid random items
  are restricted: the lobby checks PolicyService now too). Kept: WeaponRoll 10 (a day and a half of data), every other price. **For
  the owner**: more than 4 a night (3 asks) needs the game place's max players raised in Creator Hub (the key can't) plus roles / the
  secret ending's seats for 6: say if you want it. Can't see the real client: check each weapon in the hand on a phone (the fire axe,
  the nail bat, the reaper scythe, the glove, the two blasters), the roll's card pictures and the reveal, and that the tips card fits.
  Next: `--since=166`: WeaponRoll bought / asked (the flash should raise "asked"), Starter bought / asked (the roll in it), heartbeat
  fails per first-nighter, LadderWait vs FailGrid_UpperHall_Attic.

- **14 Nov (v165 = place version 165)**, published; the owner's screenshot (chat open over the moved column) + "the monster keeps
  randomly teleporting between upstairs and the attic and doesn't properly hunt. Make the jumpscare everyone much scarier and also make it
  so I can be jumpscared". Found: AtticRun's `bringDown` **teleported him down** 6 s after the attic emptied, and every chase aimed at
  someone up there sent him up the ladder again (a teleport-like 3 s wait at the foot, then he was on top): up, down, up. And the
  navigator skipped its update while his root was anchored, so a climb could hang. Done: he **climbs** where you can see it (rung by rung
  from the foot, through the hatch: `onClimb`, `Intruder.climbInto` too, so the camping scene and bringDown are climbs; the brain waits
  while `S.Climbing`); no second climb within `Attic.ClimbGap` 10 s; after a climb he picks players on his own floor first for 25 s
  (`runTarget`); a climb interrupted (stun, capture) finishes where it was going (`Navigator:stop`); `LeaveAfter` 12. Buy buttons moved
  right (see HUD, v165). Jumpscare Everyone rebuilt (see Economy, v115 note). Can't see / hear the real client: check his climb looks
  like climbing (he faces the ladder, steps up in jerks), the tiles above CROUCH don't sit on the objective, the lobby's PLAY beside the
  chat, and the new scare's timing and volume.

- **14 Nov (v164 = place version 164)**, published; the chat window no longer covers the top-left UI (see HUD, v164). Can't see the
  real client: check on a phone that opening chat slides the clock column / PLAY down under it and closing brings them back. If they
  don't move at all, GetCore("ChatActive") isn't answering for TextChatService and the size fallback isn't either (look at
  `ChatDodge.isOpen`); if they move to the wrong height, the inset guess in `rect()` is off.

- **14 Nov (v163 = place version 163)**, published; the owner: "I wanna give my friends all gamepasses and the same admin panel I have
  so they can test for issues. Make a way for this". Done: testers (see Hard rules; GDD "Testers (v163)"; test `tester_test`). How: open
  the ADMIN pill → TESTERS → type a friend's username (or tap them under IN THIS SERVER) → ➕ Add tester; tap a name to remove. It works in
  every server; a tester already in a server gets it at once. Can't see the real client: check the 9 tabs fit on a phone (TESTERS is the
  last) and that a friend sees "🧪 Tester: every game pass and the admin panel are on for you".

- **14 Nov (v162 = place version 162)**, published; the owner: "Make slap glove work on other players when it touches their hit box.
  Also bloc fruits and many big games do that faking part." Done: the glove slaps every player its hitbox touches (a 6x6x6 box 3.5 studs
  in front of you along the swing, plus a box round the glove's palm; `slapTargets`), in the same swing as hitting him, 3 s apart
  (`PlayerCooldown`), flung away from you; never the owner or anyone hiding / tied up / out. **The faked near miss stays out** (asked a
  second time; the hard rule above stands: answered the owner why). Can't see the real client: check the glove's reach feels like a touch,
  not too long.

- **14 Nov (v161 = place version 161)**, published; the Weapon Roll (see Economy, v161). Can't see the real client here: check on a
  phone that the 🎲 button sits clear under the inventory, the spin reads (top third, ticks slowing to the stop), each weapon's model sits
  in the hand the right way up (blades up, guns forward), the swing/slap/shoot poses look right, the glove's fling distance, and that the
  odds window fits. Next: `--since=161`: WeaponRoll bought / asked, Roll/WeaponHit per night, deaths/player and hunt length.

- **14 Nov (v160 = place version 160)**, published; the owner: "Deeply go through the entire game and fix any and all bugs/issues you find.
  Also make several QoL changes." Found and fixed: **the typecheck had never checked anything** (the downloaded definitions were newer than
  luau-lsp 1.53: all 101 "baseline" lines were syntax errors in them; see Workflow); with real checking, StatsService called
  `IsFriendsWithAsync` (doesn't exist, inside a pcall: the friend-in-the-lobby referral never credited anyone); the attic HIDE objective
  went to everyone (see Pacing); the hotbar showed under result cards; the hiding hint under the home bar; endings hints spilled out of
  their rows; I'M STUCK teleported you a room away. New: chaos_test (players leaving mid-hide / tied up / in a call / last one out: all
  clean), navai_test `probe` (FROM=/TO= one route). QoL: names on the circles and the queue bar, friend tags in the lobby, I'M STUCK in
  Settings (see Lobby, HUD). Logs since 158 (~0.5 day): his failed routes 16.2 → 3.5 a night (the ladder), wedges 18.8 a night (UpperHall
  6.6); routes from upstairs to the garage still fail ~0.9 a night (fine in the sim: probably players on the car or shelves). Next:
  `--since=160`: Unstuck events by room (where players get stuck), act I quits within 15 s (v159's longer countdown), the garage routes.

- **14 Nov (v159 = place version 159)**, published; the owner answered the circle question: "Yes 15 secs. If it's full already start
  counting down from 5." Done: `Config.Lobby.Countdown` 15, `FullCountdown` 5 (the queue bar reads them). Next: `--since=159
  --from=2026-11-14 --sample=5000`: first-night act I quits within 15 s of arriving (v157: 645 of 1,107; want far fewer), solo nights'
  share, circle picked, queued-but-never-sent (a longer wait may add step-offs).

- **14 Nov (v158 = place version 158, reels 76-77 = #3-#4 of the new run, store art v158)**, published; the owner sent Roblox's
  feedback CSV: "Deeply analyze all game statistics and the given player feedback and find bugs, and highly improve the game. Make next
  2 reels." Feedback since 11 Nov (~60 comments, mostly kids, mostly positive): "AI slop" / "stop using ai" downvotes (3) and "make the
  background NON AI" (the store cover), "let people join with friends first not just straight to the game", "Make it so you can leave
  the little server circles", "I get stuck", "a little to hard" vs "make it even scarier", "6 players". Logs since 157 (a random
  sample: `pull_stats.py --sample=5000`, the API gives ~3 entries/s; 1,742 nights, 39,972 lobby visits): first-nighters quit mid-night
  64%, 1,073 in act I and **645 of those within 15 s of arriving** (group-shoppers sent alone by a 2-player circle; the owner's
  10 s rule, asked again); solo nights 36%, 93% no ending; deaths 0.18 / player; the attic chapter: AtticDrop 326 → hatch 201 → plug 96
  → Help:Cell 47, Okafor 487; his routes into the attic failed 12 a night (fixed: the ladder). **Sales 27,934 R$ since 15 Oct, ~4,300-
  6,000 R$ a day on 11-13 Nov** (JumpscareAll 1,016 / 8,576 asked, BecomeHim 390 / 4,060: 7-8% at 25 since v157, Revive 251 / 8,645).
  Done: the ladder (see Pacing), the queue bar (see Lobby), reels #3-#4 (see Marketing), new store art: `marketing/attic/icon_v158_512.png`
  / `_1024.png`, `thumbnail_v158_1.png` / `_2.png` (real Roblox avatars running from him, a plain bold title; `reel_source/art158/`):
  **the owner uploads them in Creator Hub** (the key can't). Can't see the real client: check that his climb reads (the creak, the HIDE
  line, him at the top) and the queue bar sits clear of the thumbstick and jump button on a phone. Next: `--since=158 --from=2026-11-14
  --sample=5000`: FailGrid_*_Attic (want ~0), AtticHunt, captures in the attic, act I quits within 15 s.

- **11 Nov (v157 = place version 157)**, published; the owner's screenshot (him grey and still in the attic) + "He isn't even doing
  anything..." (see Pacing, v157) and "make become him 25" (done through the API). Can't see the real client: check on a phone that his
  skin now shows its texture (not flat grey), he walks the attic and stoops under the roof, the "!" markers on the wardrobes/sheet/trunk,
  the wardrobe views from inside, and that the cut-off call reads in order. Next: `--since=157 --from=2026-11-11`: AtticHunt and
  captures in the attic, final-run deaths vs OutFront escapes (if far more die, lengthen FinalRun), BecomeHim bought/asked at 25.

- **11 Nov (v156 = place version 156)**, published; the owner: "I already said i don't like this model for monster why did you bring it
  back. Not so gory and regular humanoid looking but also really scary." Done: the new body (see The intruder, v156; GDD "A man, not a
  creature (v156)"); reels 74-75 re-rendered with him. Can't see the real client: check on a phone that all 14 pieces load and move
  together (no piece left standing in the rest pose), his skin reads pale grey in the torchlight, the eyeshine sits in his eyes, the jaw
  drops in the jumpscare, and Jumpscare Everyone shows his face. If a piece doesn't follow the bones in the live game, the skinning
  across separate MeshParts is the suspect (each piece is skinned to the bones under Body).

- **11 Nov (v155 = place version 155, reels 74-75 = #1-#2 of a new run)**, published; the owner sent Roblox's feedback CSV again:
  "Analyze all game statistics deeply and the feedback and improve the game, prices and gamepasses. Also prepare the next two reels.
  Start from part 1 again with the original reel style. Make it high paced tension." Feedback since v152 (15 comments): mostly
  positive ("fantastic", "so tuff", "scary"); asks: more/different endings (2), "dont teleport us in" / "do not make us spawn in a
  game" (2), "even scarier" (1). Logs since 152 (~1 day: 12,490 lobby visits, 5,676 nights, 9,856 players-in-a-night): first-nighters
  quit mid-night 59%, but **2,090 of 3,473 act I quits are within 15 s of arriving**, and 1,933 of them were back in the lobby within
  15 min (1,722 queued again; their next night was bigger, 905 saw an ending): group-shoppers sent alone (927) or in a pair (727) by a
  "2 players" circle's countdown. Solo nights 38% of nights, 90% no ending. v154's attic: of 2,482 nights that reached the blackout,
  906 called from the window (the drop, a median 48 s in), 158 plugged the booster in, 76 called from the attic; 1,558 ended on Mrs.
  Okafor's call. Done: the welcome card's LOOK AROUND FIRST, the endings line, the drop grace / Okafor wait / attic camping (see
  Lobby, Pacing), the two prices (see Economy), reels #1-#2 (see Marketing). `pull_stats.py --from` now lists only those days' keys
  (by prefix; it listed the whole history before filtering). **For the owner**: the circle rule (10 s, then whoever's on goes) sends
  lone players into empty houses and they re-queue (2,090 a day); asking whether a 2+ circle may wait for a second player. Next:
  `--since=155 --from=2026-11-11`: BecomeHim bought/asked at 35 (back to 25 under ~8%), Booster:Plug and Help:Cell per drop (want far
  more than 158/906), captures after the drop, AtticHunt from camping, the card's endings line (Again rate).

- **10 Nov (v154 = place version 154)**, published; the owner's picks from the v153 consult: "Into the attic" and "Never caught". Done:
  the call drops → the attic chapter, and every ending says he was never found (see Pacing; GDD "Into the attic, and he's never
  caught (v154)"). Can't see the real client: check on a phone that the drop captions read, the booster's red/green light shows in
  the nest, his climb up through the hatch looks right (he's placed at the hatch top, no climbing animation), and the two attic
  hiding views (under the sheet's hem, the trunk's crack). Next: `--since=154 --from=2026-11-10`: night length (want longer),
  `AtticDrop` / `BoosterOn` / `AtticHunt` counts, quits between the drop and the plug (if many, signpost the attic harder),
  deaths in the attic.

- **10 Nov (v153 = place version 153)**, published; the owner played and sent screenshots: "so many models that are bugged... Fix all of them.
  Search for others like this too... Pizza guy looks dumb make him an actual character. The monster is too dark colored... The results card
  is so overcrowded also it doesn't make much sense for him to get arrested. The whole experience is still very short... add new parts to
  make it longer. For this story bit consult me first." Done: **World/Surfaces** (every part, ours or a store model's: Roblox's Fabric
  renders as knitted wool, 2,951 parts in the house: rugs → Carpet, the rest SmoothPlastic; lamp shades cast no shadow), the pendant bulbs
  hang under their shades (the stripes), the three bathroom mirrors above the tiles (the steamed writing was half behind them), the stair
  photos under the crown, the guitar turned round (Props Yaw 180), `UI.fitLabel` wraps (thoughts were cut to one line), his tint
  212,202,200 + brighter face/chest lights, the pizza guy a real avatar (Roblox "Man" body, a red pizza polo 7166679138, black jeans
  8964106097, falls back one item at a time: every live build had failed to the blocky stand-in), the result card cut down (ending and
  time on one line, no coin breakdown / tomorrow / streak lines, one offer at most, smaller pills), the Sirens ending says they never
  found him. **Waiting on the owner**: which new story parts to build for a longer night, and what the other endings that "arrest Curtis
  Vane" (Case Closed, Locked In...) should say. Can't see the real client: check the pizza guy loads as the avatar (the server log warns
  "[Delivery] avatar level N failed" if not), his colour, the sofas/beds without the knit, the card.

- **10 Nov (v152 = place version 152)**, published; the owner sent Roblox's feedback CSV (46 comments; kept only in the scratchpad /
  `marketing/feedback/*.csv`, git-ignored: player text stays out of the repo): "Use it properly and improve the game. Analyze all game
  statistics too." The feedback: strangers joining (3 comments; done in v150), being carried into the next night (2), "how do i leave
  it", PC downvotes on overlapping UI / no time to read / ~10 min / "AI slop" (and the store cover looks AI-made), "more jumpscares"
  (phone; left as is: v144's two before the blackout). Stats on place versions 148-151 (12,452 lobby visits, 4,080 nights, 7,893
  players-in-a-night): first-nighters quit mid-night 54% (2,285 of them in act I, median minute 1.5), solo nights 79% no ending,
  **37% of teleports went into a stranger's night under way** (now off), card: neither 3,030 / again 896 / lobby 466, deaths 0.11 /
  player, the v148 stare 0.01 / player (it hardly fires), surprises begun 0.07, his wedges 17 a night (UpperHall). One device logged
  `SkinPose:187` 16,104 times (fixed). **Sales: 9,227 R$ since 15 Oct, ~1,400-1,600 R$/day on 8-10 Nov** (JumpscareAll 321/2,080,
  BecomeHim 125/1,022, Starter 57/4,079, Revive 56/1,580). Done: no auto next night, the HUD under cards, slower notes, LEAVE TO LOBBY,
  the SkinPose guard (see HUD, Retention). `pull_stats.py --from=YYYY-MM-DD` fetches only recent logs (the whole history took >1 h).
  Next: `--since=152 --from=2026-11-10`: veterans' quick quits (want far under 48%), solo share now that strangers aren't merged, the
  card's lobby rate; ask the owner whether to make a new store icon/thumbnail (the "AI cover" comment).

- **10 Nov (v151 = place version 151)**, published; the owner: "I don't want our own feedback system Roblox's is enough bring that
  back." Done: the 📝 mailbox and the result card's Feedback open Roblox's window again; FeedbackService, the box and
  pull_feedback.py are gone. The no-strangers change from v150 stays. Next: as v150's.

- **10 Nov (v150 = place version 150)**, published; the owner: "Is there a way to get you to be able to see the feedback comments
  there is a lot. Tell me how to. Also many people saying that the people joining your game randomly or joining others game randomly
  is really annoying." Done: our own feedback box (removed again in v151), strangers no longer matched into
  each other's nights (see Lobby; GDD "Feedback we can read, no strangers in your night (v150)"). Told the owner how to export
  Roblox's own feedback CSV into `marketing/feedback/` (no API reads it). Next: read any CSV in
  `marketing/feedback/` first thing; `--since=150`: solo nights' share and abandonment (matching used to fill lone nights: watch
  that first-night quits don't climb), votes.

- **9 Nov (v149 = place version 149)**, published; the owner: "Work properly on the monster model it is too plain the face looks dumb.
  Make it proper and actually scary and texture and animations and make the monster always chasing you. Make admin panel have 'troll'
  abilities". Done: the unmasked textured creature with eyeshine and a limp, the relentless hunt, the trolls (see The intruder, Hard
  rules; GDD "His own face, always after you, trolls (v149)"); the Admin panel pass's description on Roblox says it has trolls. Can't see
  the real client: check on a phone that his skin reads dark and wet, not pale/shiny (the SurfaceAppearance tint), the two eye points
  show and sit in his sockets as he moves, the jumpscare shows his face, and that each troll feels right (fling distance, giant indoors).
  Next: `--since=149`: deaths/player and hunt quits (the faster pursuit), Trolled events, AdminPanel pass sales.

- **9 Nov (v148 = place version 148, reels 72-73 = PEAK Parts 10-11)**, published; the owner: "Analyze all the game statistics past few
  days and improve everything in the game. Make the monsters face better. Make the whole experience much scarier. Make next 2 reels."
  Visits 42,017 (24.4K on 6 Nov), 14 playing, 748 favorites, votes 41 up / 75 down. Logs since 145 (9,761 lobby visits, 3,627 nights):
  first-nighters quit mid-night 48%, but the 1,000 who leave in act I's first 30 s are group-shoppers (1,066 of 1,249 back in the lobby
  within 10 min, 1,043 queue again; next night mostly bigger and 440 of 783 stay to the end); real quits bunch at act I minute 1-3, the
  139 s wait after brushing teeth (BedtimeMinAct), and the hunt's first 2 min (a third tied up). Peeks 1.41 / first-nighter (34% peeked),
  caught 17. Surprises begun 0.09 / player. Sales since 15 Oct 5,869 R$, ~1,000 R$/day lately (JumpscareAll 208/1,312, BecomeHim 80/641,
  Revive 33/938, Starter 33/2,887). Done: his face, the stare, FirstAt 55, BedtimeMinAct 150, struggle 2.2% (see The intruder; GDD "His
  face, the stare, less waiting (v148)"). Can't see the real client: check on a phone that the face mesh loads (not a grey box: the mesh
  must be public), sits on his head as he runs, and the jumpscare frames it. Next: `--since=148`: act I quits at 1-3 min, act II quits at
  Bedtime, Glared/player, votes.

- **6 Nov (v147 = place version 147)**, published; the owner: "Make a way to peek out of hiding spots. Also make animations for
  everything like brushing and peeking out and all things. Also make next reel. Make the monsters model much creepier". Done:
  PEEK, the action poses, his new mask and long body (see The intruder, HUD; GDD "Peeking, bodies that move, a creepier him
  (v147)"). Reel 71 = PEAK Part 9 (see Marketing). Can't see the real client: check on a phone that the PEEK button sits with
  BREATH/LEAVE, the lean feels right, your arms show while brushing/searching in first person (not too close or clipped), and
  that friends' poses look natural on other avatars (Rthro too). Next: `--since=147`: peeks/player, caught peeking, Perf.Skin.

- **6 Nov (v146 = place version 146)**, published; the owner (a screenshot: him a dark upright statue with an outline, no mask): "Now the map is
  too brown. Tone it down. Also many models still floating/pushed into ground. Check each one and improve. Also the models are still
  blocky/squares. Make them proper models. And the monster still isn't loading as in the image." Done: the client pose fix (see The
  intruder, v146), the toned palette, thin rugs, floor-snapped bases, 15 kinds of furniture as Creator Store models stretched to their
  stand-ins (see World, v146). Can't see the real client: check that he's posed and masked on a phone now (if not, `--since=146` Perf.Skin
  "reset" says whether something still undoes the pose), the halls' new colours, and the new furniture. Next: `--since=146`: Perf.Skin.

- **6 Nov (v145 = place version 145, reels 69-70 = PEAK Parts 7-8)**, published; the owner: "Analyze game statistics and improve the game. Also
  check out gamepasses... Check the doors Hotel rooms. I want that level of design... some objects are too low and phases through, some
  objects are turned wrong way... Remodel the whole house. Also make the next 2 reels." Votes 33 up / 56 down, 24.4K visits, 477
  favorites. Logs since 143 (724 lobby visits, 293 nights; v144 alone 262): first-nighters still quit mid-night 48% (quiet acts changed
  nothing either way); **69 of 112 act I quits are in the first 30 s having done nothing** (45 alone: the countdown sends them, they go
  back for players); solo nights 84% no ending; room scares 0.88-1.1 / player, surprises begun 0.11; his nav: FailGrid_UpperHall_UpperHall
  1.5 and FailPF_Outside_Out 2.4 a night on 144 (both swing a lot between versions; not looked into). Done: the sinking/floating props
  (Props `settle()` removed), the house audit and its fixes, the Doors-hotel remodel (see World), the Starter Pack's new contents and
  Night Vision 25 (see Economy). "Turned the wrong way": no prop or Kit piece faces wrong in the renders or the audit's FACING check;
  the sunk chairs and floating teddies were most likely it. Can't see the real client: check on a phone that the walnut halls aren't too
  dark, the chandeliers read, and that the dining chairs, sofas and armchairs now stand on the floor. Next: `--since=145`: act I quits,
  rating, Starter bought/asked.

- **5 Nov (v144 = place version 144)**, the owner: "Way too many scares there is like one every single room. Also they aren't even
  scary. Check doors that is your only reference. Make it 1-2 scares the whole run before blackout." Done: the quiet acts (see
  Pacing, v144; GDD "Two scares before the blackout (v144)"). Can't see the client: check that HallStare reads (the hall's lights
  stutter, him far then close, the hit) and that acts I-II don't feel empty. Next: `--since=144`: act I-II quits (want fewer),
  room scares/player (want 1 + HallStare), votes.

- **5 Nov (v143 = place version 143, reel 68 = PEAK Part 6)**, the owner: "Is there a way to add a feedback thing in the result card
  if so add it. Improve monster design make creepier, better run animation, much better sounds. Map is still bad. Heavily rework
  map. Make next reel. UI should have names under them. Imagine this is doors and make it as good as that." Done: the card's
  📝 Feedback, names under the lobby icons, World/Furnish + the lighting pass, his scuttle and his new sounds (see Lobby, World,
  The intruder; GDD "Doors-grade pass (v143)"). Can't see or hear the real client here: check on a phone that the new hall lamps
  and sconces read as warm pools (not too dark), the dock names fit, his run looks right in motion (spider-like, not broken), and
  the new sounds aren't too loud. Next: `--since=143`: card `Feedback` presses, quits in acts I-II, votes.

- **5 Nov (v142 = place version 142, PEAK Parts 4-5, see Marketing)**, the owner: "Analyze statistics and improve. Make the next 2 reels." Votes
  30 up / 55 down (+2 / +2 in a day), 22.9K visits, 461 favorites. Logs since 141 (570 lobby visits, 248 nights): first-nighters
  quit mid-night 49%; of 118 act I quits, 55 within 30 s (mostly solo: the circle split, left as is) and ~45 at 2.5-4 min, 114 never
  having seen his body; surprises 5 of 456 players; room scares weren't logged. Sales since 15 Oct 2,691 R$ (Starter at 9 R$: 13 of
  1,735 windows; JumpscareAll 79/480, BecomeHim 34/283). Done: a second act I sighting, surprises from any free state, both logged
  (see The intruder, World; GDD "Seen and surprised (v142)"). Next: `--since=142`: `room scares/player` and "quitters who'd seen a
  room scare first", surprises begun/player (want ~1), act I quits at 2.5-4 min; votes. His route to the attic fails ~2 times a
  night (FailGrid_UpperHall_Attic 530): not looked into yet.

- **4 Nov (v141 = place version 141, PEAK Parts 1-2 again)**, the owner: "Likes have fallen much more. Fix. Also make next two reels.
  Bring back the peak Roblox game thing with this sound. Start from part 1." Votes 28 up / 53 down (31 Oct: 25 / 36), 21.9K visits,
  451 favorites. Logs since 137 (1,500 lobby visits, 634 nights): first-nighters quit mid-night 48%, 286 of 501 in act I (median minute
  3.1, him offstage); deaths 0.13 / player (not the cause); surprises still 0.01 / player on 140. Done: the first sighting at 50 s,
  surprises that land, the like pill (see World, The intruder, Retention). Reels: PEAK Part 1 and Part 2 again (see Marketing). Next:
  votes in a day or two (want the downs to stop climbing); `--since=141`: quits in act I (want well under 286/501), surprised/player.

- **3 Nov (v140 = place version 140)**, the owner (the v138 lobby with the title, FIND PLAYERS and How to play crossed out): "Do UI
  properly this is so bad.. Cut all things i crossed. Cut invite. Make everything smaller… Use only icons..". Done: see Lobby (v140).
  Next: `--since=140`: lobby queue rate (PLAY now always queues a group circle), first-night solo vs group.

- **3 Nov (v139 = place version 138, reels 62-63)**, the owner forwarded a PC downvote ("bro too many voicelines, crappy jumpscares.
  its just...") and asked: "Fix this and reduce the amount of information constantly coming and make it more relevant. Add more sound
  effects for the smaller things too. Make the next 2 reels." Done: less talk, the new jumpscare, Foley (see HUD / Audio; GDD "Less
  talk, better scares (v139)"). A night sim's message log (night_test with every remote): thoughts 31 -> 20, his lines 5 -> 3, no
  spoken thoughts, captions off. Can't hear or see the client here: check on a PC that the jumpscare reads (his face lit, the hard
  cut to black) and the Foley sounds aren't too loud. Logs since v135 (2,628 lobby visits, 991 nights): first-nighters quit
  mid-night 49%, 473 of 765 of those quits in act I (median minute 2.4, him offstage); solo nights 87% no ending; surprises 0.00 per
  player (fixed, place version 139). Next: `--since=139`: surprised/player (want ~1), rating trend, quits in act I.

- **2 Nov (v138 = place version 137)**, the owner: "Like ratio is really low. Create a code section in lobby in the UI and make it say
  'Use Code RELEASE' and make it say that you have to like the game before using codes. Make the code give coins and a title or
  something. Also heavily rework the UI of the game particularly lobby." Done: codes (RELEASE: 300 coins + Day One) and the lobby's
  new look (see Lobby). The "like before using codes" gate became a like ask + like-milestone codes (Roblox doesn't allow rewards for
  votes and can't tell who liked). Next: the like ratio on the page; when it reaches 50 / 100 / 250 likes, add the next code
  (`Economy.Codes`) and say so in a reel/caption; Telemetry `CodeRedeemed` count. Can't see the real client: check on a phone that
  the chip and the dock fit under the coins, the CODES box takes typing, and the left column isn't cramped.

- **28 Oct (v122 = place version 121)**, the owner: "Deeply analyze statistics and improve the game." Visits 13,405 (+158 in a
  day), rating 20 up / 33 down. Logs since 112 (1,082 lobby visits, 446 nights): first-nighters quit mid-night 41%, 185 of 672
  in act I (median minute 1.3); **lone first nights: 46% gone within 30 s** (groups 6-7%), and 30 of those 35 had others in
  the lobby when sent (the countdown split them; 28 of 30 who played again landed in a group). Done: **nobody left behind**
  (GDD): who's still in the lobby rides in the teleport data, they're told they can follow, the lone house says who's coming
  and when someone's on the way. **His wedges** (~40 a night live, ~3 in the sim): holds no longer count as wedges
  (`Navigator:idle`), and he's kept server-owned (three unanchors gave his physics to a player's device). Sales 1,060 R$ (Admin
  panel 249 on 28 Oct, Starter 1 of 70 windows, StarterAuto 0/39, Jumpscare Everyone 10/66). "Hunt quits" in the report are
  mostly players leaving after the ending (his state Stopped). Next: `--since=121`: lone nights' "someone followed" line,
  solo <30 s quits (want well under 46%), wedges/night and `Owner`/night.

- **2 Nov**, the owner: "I paid the 1000". The universe API now reports `ageRating: AGE_RATING_ALL` (was UNSPECIFIED): every age
  can play. 19,084 visits, 433 favorites, 6 playing. The in-game Halloween event ended at 12:00 UTC today (`Economy.Halloween.Until`);
  the page title still reads "[🎃] someone lives in our attic. [HORROR]" and the key can't rename the place (Scope not authorized):
  the owner swaps the title and icon back in Creator Hub. New pinned comment (see Marketing). Next: `--since=136` once traffic
  from the all-ages opening shows: new players' devices/ages behaviour, first-night quits, sales.

- **31 Oct (v137 = place version 136)**, the owner: "CCU and players are good right now but Robux is slow". Done: selling at the right
  moment (see Economy, v137). Next: `--since=136`: Ask:ReviveAuto / ReviveAuto, BecomeHim bought from dead players (the night log's
  Monster events after Dead), PrankOffer sales, and any quit spike right after a death.

- **31 Oct (v136 = place version 135)**, the owner forwarded a player's downvote (PC): "how is it scary but fair when the ghost can
  literally find you when you're standing completely still and it's says it hears me also the protag won't shut the hell up every 1
  minutes spilling some worthless info." Done: fair when you keep still + fewer lines (see The intruder; GDD "Fair when you keep
  still (v136)"). Reels 58 (#11, baby monitor) and 59 (#12, smart speaker). Next: `--since=135`: deaths/player, hunt quits, rating.

- **31 Oct (v135 = place version 134)**, the owner (a screenshot: "Police: 4:48", him a grey statue on the stairs): "Blackout still
  too long. Also the monster didn't load again. Make it scarier, scarier sound effects too. Actually scary. And I want him to constantly
  chase". Done: no minimum night (police 75 s after the call), the client's stale-skeleton fix + part-figure fallback, his runs heard
  (growl, bone cracks, a close shriek), pursuit breaks off empty spot checks (see The intruder; GDD "Shorter still... (v135)").
  Logs since 132 (27 nights): Nightmare 2, first-nighters quit mid-night 60% (15 of 26 in Evening, him Offstage). Next: `--since=134`:
  `his body on devices` (want all ok; any fallback = the skin still fails somewhere), hunt quits, night length.

- **31 Oct (v134 = place version 133)**, the owner: "Blackout part is too long". Done: the short blackout (see Retention). Next:
  `--since=133`: quits in the hunt (want well under v128's 20 of 47), night length (~11-12 min), help-called rate.

- **31 Oct (v133 = place version 132)**, the owner (screenshots: him as a black upright silhouette): "What happened to his model. Fix it
  and make it scary. Also he's still so dumb sometimes just walks past me. Make him constantly run after players… the window scare thing I
  don't think light flickered. And the lights out time is way too long people would leave." Done: the model fix, his senses, the room
  scare's server-driven lights (see The intruder / World). Can't see the client here: check on a phone that he runs on all fours with
  the mask on his face from the first moment he appears, and that the guest room's lights really stutter and stay on.

- **31 Oct (v132 = place version 131)**, the owner: the room scare (see World/The house haunts you; GDD "The room scare (v132)").
  Can't see the client here: check on a phone that the flicker reads, he's in view when the lights come up (not half inside the
  furniture), and the hit is loud. hunt_goal_test's beat check now uses Config.Director.BeatSpacing (it asserted 30 s against 25).

- **31 Oct (v131 = place version 130)**, the owner: "Make the map (house) much better. Seriously rework the whole map and perfect it.
  Add way more scares. Actually scary and creepy stuff." (The only player feedback in Creator Hub so far: "Worst AI slop I have ever
  seen. Bro is desperate to make a quick buck." 18 Oct.) Done: the house haunts you (see World; GDD). Can't see the real client:
  check on a phone that the attic reads in its bulbs' light, the red writing and the crayon drawings are legible (SurfaceGuis), the
  hand under the bed reads as a hand, and Lily's ball really rolls down the stairs. Next: `--since=130`: quits in acts I-II (want
  lower), the new events in the night logs' truth lines.

- **31 Oct (v130 = place version 129)**, the owner: "Make starter pack cheaper maybe then we get purchases." Starter Pack 19 → 9 R$
  (product 3721088307 through the API; 2 bought of 906 windows at 19). Shop button shows the old price struck through, the card says
  "(was 19)". Next: `--since=129`: Starter / StarterAuto bought / asked (want well above 1 in 100), and revive sales (the pack holds one).

- **31 Oct (v129 = place version 128, reel 57)**, the owner: "Make the next reel. Also analyze game statistics and improve". Visits
  15,732, 25 up / 36 down, 414 favorites. First 2 h of v128 (121 lobby visits, 41 nights, 67 first-nighters): free → dead median
  140 s (was 61; 0 of 23 within 60 s), but captures 0.58 and deaths 0.34 per first-nighter unchanged, quit mid-night 70%, 20 of 47
  quits in the hunt (13 before help was called); captures 47 of 66 in open chases. Lobby (first real numbers): feedback mailbox 4
  visits, friend's house offered 17 / JOIN 3, circle picked 2 players 88 of 101. Lone first nights: 81 of 107 <30 s quitters came
  from the "2 players" circle (sent alone), 71 went straight back to the lobby (the owner's countdown rule: left as is). Starter
  2/906 (StarterAuto 0/597; no extra quits after it), Revive 8/21, JumpscareAll 19/165, BecomeHim 16/140; 1,427 R$ total. Done:
  the rookie chase (see The intruder; GDD "Fair runs"); reel 57 = #10 (see Marketing). Next: `--since=128`: captures/deaths per
  first-nighter (want captures well under 0.5), hunt quits before the call; reel 57's views against #7 (115K) and #9.

- **31 Oct (v128 = place version 127)**, the owner: "Deeply analyze the statistics and improve the game". Visits 15,507 (+1.4K
  since 30 Oct), 25 up / 36 down, 413 favorites. First-nighters quit mid-night: v119-124 38% (471), v125 52%, **v126-127 66%**
  (223); 69 of them quit in the hunt (was 12%), 58 of those had been caught, 41 dead; captures per first-nighter 0.30 → 0.57;
  pairs lost a player to death 6% → 36%; free → dead median 61 s (46 of 96 within 60 s; grace was 40). Night length is right
  (median 15.3 min to the ending). Act I <30 s quits unchanged (37/223, the circle split). Phones quit 80%. Heartbeat 264 pass /
  58 fail; stale 131 listens / 50 rip-opens; 57 out the front door. Sales 1,417 R$ total: JumpscareAll 19/156, BecomeHim 16/137,
  Revive 7/20, RocketNight 5/26, Starter 2/815 (StarterAuto 0/526, but only 10 of 107 quit within 20 s of it). The lobby log
  never saved Leave / Feedback / FriendSeen / FriendJoin (always 0 in pull_stats): fixed. Done: fair runs (see The intruder;
  GDD "Fair runs (v128)"). Next: `--since=127`: deaths/player (want ~0.1), free → dead gap, hunt quits, the friend card and
  mailbox numbers (first real ones).

- **31 Oct (v127 = place version 126)**, the owner: "Make him constantly run after someone". Done: constant pursuit (see
  The intruder; GDD "Always after someone"). Next: `--since=126`: `Pursued` per player, captures and deaths per player,
  quits in the hunt (the hunt is much harder now: watch for rage-quits).

- **31 Oct (v126 = place version 125)**, the owner after a run: "too short. I barely saw the monster once... He didn't even
  check my hiding spot. I want him to automatically sprint to my current location. UI is cramped. Remove the invite friends
  and starter pack while in game... 'lazytoast is waiting in the lobby'... remove that. Make the monster much scarier and
  harder... starter pack pop up... at the beginning... a fully polished 15-20 minute game where BPM goes 120+... cutscenes
  sound effects. Why is the leaderboard only till 6:00". Done: all of it (see The intruder, Retention, HUD; GDD "The v126
  night", "UI (v126)"); the navigator's speed cap was Normal's on every difficulty (fixed). Next: `--since=125`: night length
  (want 15-20), `Sensed` per player, quits per act (a longer night may add quits: watch act III), captures/deaths per player.

- **30 Oct (v125 = place version 124)**, the owner forwarded a comment: "This game was terrible bru, you can literally just hide
  and wait 2 mins and you've won, not scary either". It was true: help called (or Mrs. Okafor's call 60 s into the last act) +
  one closet = a win when the police pulled up. Done: stale hiding spots + the last run to the front door (see The intruder).
  Next: `--since=124`: `Stale` events (how often 1 vs 2), `OutFront` escapes, captures and quits in the last run (act Guest after
  FinalRun), and whether the rating moves.

- **30 Oct (reel 56)**: #9, mom texts again (see Marketing; #7 is at 115K). Next: its views against #7; if sequels of the hit
  work, a #10 in the same thread (mom's voicemail, mom's location, mom at the door).

- **30 Oct (reels 54-55)**: FIND HIM (reel 54) rejected by the owner, not posted. Reel 55 = #8, the family map (see Marketing).
  Next: its views against #7 (50K). Next reel #9: another everyday thing turned (the baby monitor, the smart speaker, a voicemail
  from your own number).

- **30 Oct (reel 53)**: #8, the doorbell camera (see Marketing). Next: its views against #7 (50K). Next reel #9: another
  everyday thing turned (ideas: the baby monitor, the smart speaker answering at night, the family location app showing someone
  home, a voicemail from your own number).

- **30 Oct (v124 = place version 123)**, the owner: "#7 did well; 50k views. Also game stats have gotten better. Now analyze and
  improve the game and make next reel". Visits 14,103 (+593 in ~1.5 days; was ~100/day), 22 up / 35 down, 5 playing. Logs since 121
  (425 lobby visits, 192 nights): first-nighters pressed ANOTHER NIGHT 33% (was 20%), quit mid-night 38%; 62 of 100 first-night quits
  in act I, **34 of them within 30 s of the start, and 33 of 36 such quitters went straight back to the lobby (30 played later)**:
  sent ahead by a "2 players" circle's countdown before their friend arrived. Solo nights 85% no ending; the v122 "left behind"
  line got 0 followers of 15. Done: **friends find each other** (see Lobby; GDD "Friends find each other (v124)") and the Starter
  Pack's lobby window removed (StarterAuto 0/197). Wedges 21/night (was 24-40). Sales 1,187 R$ total (BecomeHim 13/121, Jumpscare
  Everyone 13/92). Feedback mailbox: 0 uses so far. Next: `--since=123`: FriendSeen / FriendJoin, first-night quits within 30 s (want
  far under 36), solo nights.

- **29 Oct (v123 = place version 122)**, the owner (screenshots of another game's feedback mailbox and Roblox's "Share Your
  Feedback" window): "Add something like this in the lobby". Done: the feedback mailbox (see Lobby; GDD Act 0). Next: read
  Creator Hub → Audience → Feedback; `pull_stats` prints how many visits opened it.

- **29 Oct**, the owner: "Game visits are so low even after the reels". Lobby visits per day: ~450 (18-22 Oct) → 235 / 114 /
  84 (26-28 Oct); 13,510 visits, rating 20 up / 34 down, 388 favorites. Nothing broke in the game (no client errors, queue and
  teleport as before). Two causes: (1) visits follow reel reach, and only #12 (46.7K) reached far lately (the rest 1.5-4K views
  ≈ 10-30 visits each); (2) **the game is 16+ only** (Roblox Kids and Select, June 2026 rules: under-16s see the page but
  can't play until the game has 250 highly engaged players in 60 days AND the creator has paid the one-time refundable 1,000 R$
  publishing fee *or* has 2 consecutive months of Roblox Plus/Premium; staying in needs 25 HEP). Most people who watch Roblox
  horror reels are under 16, so most reel viewers can't play. Our players are 55-65% PC/console now. Told the owner: the
  Premium route, check the HEP count in Creator Hub, a Roblox Event for Halloween night, cross-post to TikTok/Shorts.
  Sales since v120: StarterAuto 0/65, Starter 1/109, JumpscareAll 10/70, BecomeHim 10/112.
  Same day, the owner: 750 R$ + 465 pending, **400 highly engaged**. So all ages only waits for the pending Robux to clear and
  the owner to pay the refundable 1,000 R$ fee in Creator Hub (their call; we never spend Robux). Also check the Maturity &
  Compliance questionnaire is filled (the API reports ageRating UNSPECIFIED): its label sets the youngest age that can play.
  Reel views (29 Oct screenshot): #6 1,444 / #5 1,252 / #4 1,341 (all three the v112 look, him in most clips), #3 5,299 (masked),
  #2 2,454, #1 1,548, #14 2,000, #13 1,536, #12 47.3K. **The v112 look didn't repeat #12: #12 was a one-off**, and the series
  sits at ~1.5K a reel. Next reel: change the hook, not the monster (e.g. the all-ages opening once it's live).

- **29 Oct (reel 52)**: #7 of the new run, mom's texts (see Marketing). Next: its views against #4-#6 (~1.4K) and #3 (5.3K):
  does a new hook beat the series' floor? Next reel: #8.

- **28 Oct (reel 51)**: #6 of the new run (see Marketing). Next reel: #7, the same recipe (ideas: the garage / the car, the
  basement boiler, the attic itself again).

- **28 Oct (reel 50)**: #5 of the new run (see Marketing). Next reel: #6, the same recipe (the v112 look, him in most clips).

- **28 Oct (reel 49)**: #4 of the new run, the v112 look (see Marketing, the views). Next: compare #4's views with
  #12's; if the v112 look wins again, keep it for reels (the game's creature is the masked v114 one: an option is
  NIGHTMARE nights without the mask). Next reel: #5.

- **27 Oct (v121 = place version 120)**, the owner: "Gained like no visits past 2 days". Logs: lobby visits per day
  ~450 (18-22 Oct) → 182 / 214 / 388 / 235 (23-26) → 73 by 16:00 UTC on the 27th; the visits come in spikes after reel
  posts and the spikes shrink (25 Oct 16:00 UTC 55/h, 26 Oct 18:00 26/h, then ~10/h). Nothing broke in the game
  (no script errors; queue/teleport and quit rates as before; 13,247 visits total, rating 20 up / 33 down). ~45%
  of lobby visits come through a friend (`Ref`). Done: **invites pay** (`Config.Referral`: +200 coins to whoever
  brings a brand-new friend, kept as `RefCoins` in PlayerStats_v1 until their next visit if away; +100 to the
  friend), Roblox's `ReferredByPlayerId` now counts (before, a lobby invite carried no LaunchData and a night invite
  only a house code, so most invites never credited anyone), lobby invites carry `ref:<userId>`, a 👥 INVITE dock
  icon, "+200" on every invite button. Asked the owner for the views of reels 46-48. Next: `--since=120`: `Ref`
  share of lobby visits, Referral coins paid (Telemetry sku "Referral" / "Referred").

- **27 Oct (v120 = place version 119)**: the Starter Pack on the side + its window by itself (see Economy, v120).
  ui_preview now draws UIGridLayout (the dock). Next: `--since=119`: StarterAuto bought / asked (if it sells under
  ~1 in 20, try the window only on the result card), lobby queue drops right after the window.

- **27 Oct (reel 48)**: #3 of the new run (see Marketing). The stage dump carries the Halloween candies: hide
  `CandyWrap`/`CandyBody` in reel shots. `reel48/probe.sh <frames>` renders single frames full size. Next reel: #4.

- **26 Oct (reel 47)**: #2 of the new run (see Marketing). The pinned comment is now the owner's donation text; every
  reel gets the caption and the comment as code blocks. Renders: a full disk makes film2's WebGL fail ("could not create
  a WebGL context"); delete finished reels' raw/final frame folders in the scratchpad first. Next reel: #3 of the new run.

- **26 Oct (v119 = place version 118)**, the owner: "Give proper caption like before. Also dont offer become him in
  lobby". Done: the lobby BE HIM icon removed (the result card's BE HIM NEXT NIGHT and the in-house offer stay).

- **26 Oct (v118 = place version 117, reel 46 #1)**, the owner: "1. Make a leave button instead of walking off and
  create a barrier… 4. Fix this properly [his pathfinding]. 5. Sure [veterans]. 7. Check current gamepasses data and
  analyze and improve. Also make the next reel. Start from part one again." Logs since 112 (523 lobby visits, 204
  nights): queued-never-sent 124/452, first-nighters quit mid-night 44% (93 of 133 in act I, median minute 1.7),
  solo nights 89% no ending, veterans left the lobby 70%, his nav 41 failed routes + 27 wedges a night. Done: queue
  walls + LEAVE, in/out-of-the-house routing (GDD "How he walks"), the welcome-back card, two
  prices (see Economy, v118). Reel 46 = #1 (`cant_play_alone_1_v2.mp4`, see Marketing). skin_frames' `head.look`
  now really turns the face to `look` in film2 (probed: (dx, -dy, -dz)); reel 45's scare re-rendered with it. Next:
  `--since=117`: queued-never-sent (want near 0), Leave marks, veterans' queue rate, FailPF/Repeat/Wedge_ by room.

- **25 Oct (reel 45)**: #14 (see Marketing). Next reel: #15, the next chapter (ideas: he leaves something for us
  every night; the mimic's voice calling from the attic; Lily says he reads her stories).

- **25 Oct (v117 = place version 116)**, the owner: "the whole game take on average 10 mins and down to
  7mins… don't just limit the leaderboard time to 6:00… just don't include runs finished by skip to
  blackout." Logs (v104-111, 199 full nights): mean 11.5 min, median 11, p10 8.8, p90 15. Done: shorter acts
  and help times, the 7:00 floor (`MinNight`), no board floor (GDD "Night length (v117)"). Next:
  `--since=116`: night length (want mean ~10, min 7), quits per act vs before.

- **25 Oct (v116 = place version 115)**, the owner: a comment said "way too short, I escaped in 3 mins". The board
  already only counts wins of 6:00+ and never skip-to-blackout nights. Logs: escapes 3-48 s after the blackout
  (car keys taken off the hook in act I were kept; Mrs. Okafor answered from the first second). Done: car and
  her door only work 120 s into the hunt (`Help.ExitsAfter`), her wait 20 s (see Retention). Next: `--since=115`:
  time from the blackout to each escape kind, quits while knocking early.

- **25 Oct (v115 = place version 114, reel 44)**, the owner: "Add something like this [Jumpscare Everyone]
  for 10 Robux or smth. Also make next reel." Done: Jumpscare Everyone (see Economy, v115). Reel 44 = #13
  (`cant_play_alone_13.mp4`): the first reel with the v114 masked creature (see Marketing). SkinPose got a
  `Sit` gait (reels only). Can't see the real client: check the scare on a phone (the mask fills the
  screen, the banner reads) and that the 😱 button doesn't crowd the left column. Next: `pull_stats.py`
  `== SALES` JumpscareAll bought / asked; reel 45 = #14.

- **24 Oct (v114 = place version 113)**, the owner: the new monster is "a bit too much. Make it simpler but
  not that simple." Done: the body without its bloody colour map (charcoal + sculpted normal detail), the
  porcelain mask and hair back on his head, the chest maw only in the scream (see The intruder, v114).
  Can't see the real client: check on a phone that the mask sits on his face (not floating or inside the
  head) while he walks, runs on all fours and turns his head, and that the body reads charcoal, not
  black. Reel 43 still shows the v112 look (rendered before this change).

- **23 Oct (v113 = place version 112)**, the owner (screenshot: First Night badge won yesterday 67, "300 at
  one point. Do better."). The badge follows traffic × conversion. Daily lobby visits 981 (12 Oct) → 377
  (22 Oct); first-nighters who finished: 22% on 21 Oct → 14% on 22 Oct (the v110 prompt regression, fixed
  in v111). By place version, first-nighters who finished: 104 70%, 108 47%, 109 52%, 110 75% (n=20).
  **Solo is the leak**: group first nights finish 55-83%, solo ~11% (114 solo player-nights on 108-110,
  60 left within 60 s); 20 of 38 lone quitters went straight back to the lobby (half then played a group
  night): they wanted players. Done: alone in an open night the HUD reads like matchmaking ("Finding
  players... 0:23 · N in the lobby": lobby servers pulse their head count into MemoryStore
  `LobbyPulse_v1`, MatchService `LobbyNow`), the notice at 7 s (was 14) says anyone who presses PLAY
  lands here; **footsteps cross the ceiling ~20 s in** (`Director.ceilingSteps`, `Config.Director.CeilingSteps`;
  the first minute had nothing in it). Next: `--since=112`: solo early quits (want well under 60 of 114),
  first-night finish rate by size; reel 44 = #13, the next chapter (film2 now draws the new creature: frames from `tools/creature/skin_frames.luau`).

- **23 Oct (v112 = place version 111)**, the owner: "36% rating right now. Seriously improve the build, map,
  monster, jumpscare and everything… high tier blender level work… perfect cutscenes." Done: the skinned
  creature + smooth procedural animation (see The intruder, v112), the jumpscare on his maw, cutscenes shot
  like a film (lens, handheld drift, autofocus DOF, grade, per-shot sound/scream; He comes down = 3 shots).
  Can't see the real client here: check on a phone that he loads (not the old mannequin), stands on the
  floor, his gallop reads, the head-follow isn't silly, the jumpscare framing, and his frame rate. Next:
  `--since=111`: rating trend, quits right after first seeing him, phone fps with him on screen; move
  film2 (reels/store art) to the new creature; the house lighting pass (not done this round).

- **23 Oct (v111 = place version 110, reel 42)**, the owner: "Game statistics have dropped and also the reel views…
  construct much better reels… elite game design." Reels: see Marketing, WHAT THE NUMBERS SAY (#2's
  attic-mystery format is the only big winner; the HUD gameplay series flopped). Reel 42 = #11 in #2's exact
  format, its sequel: `cant_play_alone_11.mp4`, caption `he isn't up there anymore 👀 game in comments`.
  Logs since 109 (~1 day: 197 lobby visits, 71 nights, 11.6k visits, 18 up / 29 down): first-nighters quit
  mid-night 44% (was 54%); 33 of 48 of those quits in act I, 21 of 45 act I quits in the first 30 s; solo
  nights 90% no ending, 15 of 34 lone players gone within 26 s (new, queued for "2 players", landed alone);
  **v110 regression: time to the first task doubled** (the menu's prompt didn't reach the new spawn). Sales
  610 R$ total: Become Him 6/83 (the earner), nothing else since v108. Done: menu/note reach 10 + test; the
  short-circle line in the lobby. Next: `--since=110`: time to OrderPizza:Menu (want back to ~12 s), act I
  quits in the first 30 s, solo arrivals' quit times; reel 43 = #12, the next chapter of the attic story.

- **22 Oct (v110 = place version 109)**, the owner: "Analyze all game statistics and improve the game… gamepass
  prices and purchases." Logs since 106 (241 nights, 560 lobby visits, 11.2k visits, 18 up / 26 down):
  first-nighters quit mid-night 54% (v104 27%), act I quits in the first minute 22% of players (was 8%),
  phones 68%; 65 of 123 act I quitters never found the menu on the fridge (phones median 55 s to it);
  20 left while loading. Sales 560 R$: Become Him 4/76 at 25 (keep), revive 3/11, Pick your role 0/18,
  Rocket (tonight) 0/10 at 25; no pass sold since v108 (passes are only in the lobby shop; median lobby
  visit 28 s). Done: spawn in the kitchen facing the fridge, the night waits for every client (12 s max),
  the intro hands the camera over facing forward; Starter Pack live (19 R$), Rocket (tonight) 15 R$, a
  2x Coins offer on the result card. Other prices kept (too few sales to tell). Next: `--since=109`:
  first-step time on phones, act I quits in the first minute, Ask/bought for Starter, DoubleCoins, RocketNight.

- **22 Oct (reels 40-41)**: the gameplay series Part 5 (Become Him) and Part 6 (the garage, the taser, the
  heartbeat at the cabinet; see Marketing). Next reel: Part 7 (ideas: the secret ending's dinner with real
  avatars, Night Vision in the dark house, the 911 call at the window with friends, NIGHTMARE mode).

- **21 Oct (reels 38-39)**: the gameplay series Parts 3 and 4 with real Roblox avatars, little text,
  several scares; Part 4 shows the rocket launcher pass (see Marketing). Next reel: Part 5 in the same
  style (ideas: the taser up close, the shower, Become Him from his side, the heartbeat minigame, the
  secret ending's dinner with real avatars).

- **21 Oct (v109 = place version 108)**, the owner: "only 3 items got in hot bar and rest sit in
  inventory. Increase hot bar size." Roblox's hotbar can't show more than 3 on a phone, so it's
  replaced by our own (see HUD; GDD "Our own hotbar"). Can't see the real client here: check on a
  phone that all slots show, the taps equip, and nothing overlaps the thumbstick / jump button.

- **21 Oct (v108 = place version 107)**: the pass prices + three new passes (see Economy, v108). Can't
  see the green grade in the real client here: check that Night Vision reads well (not too bright) on
  a phone. Next: `pull_stats.py` `== SALES` bought / asked for NightVision, DoubleCoins, Silent and
  the cheaper tiers; keep the prices that sell more R$ in total, not more units.

- **21 Oct (v107 = place version 106)**, the owner: "Deeply analyze game statistics and improve the game." Logs v104-v105
  (94 nights, 238 lobby visits): brand-new players queued 93% but only 71% got teleported (37 of 168
  stepped off the ring on a phone or waited on a hung MatchService lookup); new solo players waited
  ~20 s (countdown + a vote with nothing to choose) and 14 of 25 act I quits were in the first 30 s;
  phones reached the first task in 47 s (PC 19 s), phones quit mid-night 53% (PC 12%), solo nights
  81% no ending; sales: Become Him opened 49 times, bought 0 (50 R$), Pick your role 0/18, revive 2/8;
  joins in progress are rare because traffic is low (not a bug). HallBath captures fell after v105
  (26 of 57 → 2 of 12, small sample). Done: sticky queue + lookup timeout + teleport retry (lobby),
  no countdown/vote for first nights, the first task before the journal (GDD "From PLAY to the first
  task, fast"), a light mode for slow devices (thinner rain/mist, no dust under 28 fps for 4 s;
  logged as Perf.Low). **Published as place version 106** (logs say 106). Become Him went to 25 R$ in
  v108. Next: `--since=106`: "queued but never sent" and its Off/TpFail/MatchSlow, act I quits in the first 30 s,
  phone time to OrderPizza:Menu.

- **21 Oct (reel 37)**: the gameplay series Part 2 (see Marketing). Next reel: Part 3 (ideas: the
  mimic calling you upstairs, the mirror "I WATCH YOU SLEEP", hiding under a bed while he says "I can
  hear you breathing", the rocket launcher, Become Him from his side).

- **21 Oct (v106)**, the owner: "Remove that npc thing. Add a new gamepass for 249 Robux called admin
  panel… let both players chat with the guy… text to speech to almost everything… Make it scarier."
  Done: the v105 NPC friend removed; anyone can answer a dialogue; the Admin panel pass (see Hard
  rules); TTS voices + a Voices setting; his voice lines, the mimic, the mirror (see The intruder).
  Can't hear the voices here (TTS only runs in the real client): check the volumes and that his
  voice reads as creepy, not silly. **Published as place version 105** (the v105 work was never
  published on its own, so "v106" in these notes = place version 105 in the logs). Next: `--since=105`: AdminPanel events / pass sales, quits right
  after the mimic, captures after his lines.

- **21 Oct (v105, unpublished; went live inside place version 105 with v106)**, "improve the game further", from the v104 logs (67 nights): (1) solo nights 13 of 15
  abandoned → an NPC friend for nights alone was built, then **removed at the owner's request**
  ("Remove that npc thing"): don't add NPC companions; (2) 23 of 45 captures in the upstairs bathroom after
  the 911 call → the whole group at the window gets the head start + a linen cupboard there;
  (3) live nav logged ~32 failed routes/night (0 in the sim) → routes to a goal he can't stand on end as
  near as he can get, and failures are logged by kind and room (`FailGrid_<Room>`, pull_stats);
  (4) surprises sooner (35 s, every 55-90 s). MatchService: 0 of 114 joined a night in progress, but
  traffic is so low that overlaps are rare (couldn't read MemoryStore: the key lacks the scope).
  Next: `--since=105`: bathroom captures, failed routes by room, surprised/player.

- **20 Oct (v104)**, the owner forwarded a review: "Unpolished, unnecessary mobile UI for pc players,
  most loopable enemy in horror games, no surprise factor to scare you, 'horror game' but almost no
  audio for it." → "Improve the game." Done: audio gains + Dread, the leap + winded, the two hunt
  surprises, the PC layout (see the sections above; GDD "The dark house", "Surprises during the
  hunt", "Over the furniture", "PC and phone layouts"). Can't hear the mix here: the gains come from
  measured peaks. Next: `--since=104`: surprised/player and leaps/player (pull_stats), quits right after
  a surprise, PC quits vs phone.

- **20 Oct (reel 36)**: the gameplay series Part 1 (see Marketing). Next reel: Part 2 of it (new
  gameplay beats: the taser, the 911 call, a friend's rescue, the shower/bed hides).

- **20 Oct (v103)**: NIGHTMARE mode + the revive panel (see The intruder). Next: `--since=103`:
  revive bought / asked (want well above 2 of 74), how many groups pick NIGHTMARE and how they do,
  quits right after a death.

- **19 Oct (v101)**: the lived-in layer (`World/Dress`, GDD "The lived-in layer"): ~40 placements
  in rooms that read empty (kitchen counters, master bedroom, Jamie's and Lily's rooms, den, upstairs
  hall, garage, bathrooms), Creator Store stand-ins swapped by `Props.Models`; all clear of doorways,
  door swings, hiding spots, prompts, nav nodes and candy spots (`dress_test`); nav sweep 60/60 on
  the new layout.

- **19 Oct (v100)**, the owner (after showing a reel of another game: raw first-person gameplay, a
  black spindly monster in a doorway): "Make proper icon and thumbnail. Make the monster even better
  and improve pathfinding a lot. Make icons for inventory items." Done: **store art**
  (`marketing/reel_source/art100/`: scene.py icon|thumb|thumb2 → run.sh (film2) → post.py grade +
  title, Lora Bold in `marketing/fonts/`): `marketing/attic/icon_v100_1024/512.png` (him leaning
  over a kid who hasn't seen him), `thumbnail_v100_1.png` / `_2.png` — the owner uploads them (the
  key has no asset:write). **Monster**: tapered bones + tendons, jointed fingers, the mouth opens
  (see GDD). **Pathfinding**: clearance-aware routes (wall-hugging 23% → 5.5%), step back when
  wedged, the chase re-route bug (wedges never escalated), nav stats in the night log (`Nav`,
  pull_stats). **Item icons** in the hotbar + a held-item line. navai_test: the police fallback
  ended its night 3 sim-minutes in (every later trip "failed"): it now stubs the ending; `bench`
  mode. Next: `--since=100`: `his navigation` line (wedged / slips per night), phone quits in
  SmallThings (v99: 4 of 5 phones quit mid-night).

- **19 Oct (v99)**, the owner: comments say "this game sucks dont play it"; "the monster and builds
  especially need reworking", Locust / THRESHOLD-level creepy, proper scares, better sounds, top build,
  and a new-style reel. Stats since v98 (103 nights, 269 lobby visits, rating 18 up / 24 down = 43%):
  first-nighters quit while he was **offstage** 27 of 64 (acts I and the blackout act: nothing scary
  yet), console quits 46%; sales 0 of 10 Become Him windows bought. Done: the new creature (see The
  intruder), stop-motion animation, new jumpscare (lunge + screech), new scares (**YardFigure** in act I,
  also when you close an upstairs window; **HallStare** before he's in; tap on the glass before the
  window figure; hands slammed on the glass), new licensed sounds (screech, bone cracks, claw steps,
  wet breathing, whisper, glass taps, house creaks), his wet footprints at the blackout (`World/Signs`),
  flashlight dust, colder grade in the dark, him watching from the lobby fog. Reel 33: the new "story"
  format (see Marketing). Next: `--since=99`: quits while Offstage in Evening, YardFigure/HallStare in
  the truth logs, rating trend.

- **18 Oct (v98)**, stats since v97 (140 nights, 424 lobby visits, 8,275 visits, votes 18/20): solo
  nights 94% no ending (size 2: 33%, 4: 0%); first nights saw the end 69%; veterans quit 49% (median
  minute 1.1); heartbeat 35/49 passed; secret ending 2 Not Your Family / 2 Forever Family. Sales: see
  Economy (v98). Owner to do: make the Starter Pack product (Creator Hub → Monetization → Developer
  Products: "Starter Pack", 19 R$, icon `marketing/passes/starter_pack.png`) and send the id, or allow
  the developer-products API call. Next: `--since=98`: bought / asked per product, then tune prices.

- **17 Oct (v97)**, stats on v96 (113 nights, 350 lobby visits, 233 players-in-a-night): first-nighters
  quit mid-night 31% (was 42%), saw their night's end 72% (was 62%); heartbeat 24/35 passed; the
  Halloween candy: 156 of 239 player-nights took some, 25 players reached 5 (Pumpkin), 1 reached 15;
  joins in progress 6 of 206; invites used 0; solo nights still 87% no ending (size 2: 30%, 3: 17%,
  4: 0%); median night 10.1 min (police 120 s since v94). Found: the **secret ending** lost players:
  of 35 nights that reached it, 13 ended Forever Family (many in 60-80 s: ~9 strikes from mashing
  STRUGGLE into his turn) and 12 were abandoned ~100 s in. v97: Normal forgives a 0.8 s reaction,
  the first strike only warns, strikes cost 20 s and a quarter of the struggle, a free player caught
  is put back at their chair (Hard unchanged: 30 s, half, re-tied), struggle 1.2%/press (was 0.8).
  Next: `--since=97`: secret-ending outcomes, candy totals, solo nights.

- **16 Oct (v96)**, the owner: "these reels are losing their effect. 0 ccu". Logs: traffic only in
  reel spikes (150-250 visits in ~2 h each: 13 Oct 20:00, 14 Oct 16:00, 15 Oct 01:00 UTC), ~5/h
  otherwise; nothing organic. Solo nights 86% abandoned (26 of 98 solo quits in the first minute);
  with so few players almost everyone plays alone. Done: **Halloween event until 2 Nov** (GDD
  "Halloween 2026": candy hunt, Pumpkin beam / Candy Corn trail / Trick or Treat title at 5/15/30
  candy, badge Halloween2026 1401087647562759, jack-o'-lanterns at the house and in the lobby).
  Owner to do: Halloween icon (`marketing/attic/icon_halloween_512.png`) + title "[🎃 HALLOWEEN]",
  cross-post every reel to TikTok and YouTube Shorts, send the game to small Roblox horror
  YouTubers/TikTokers. Next: `--since=96`: Candy events, solo abandonment; after 2 Nov swap the
  icon and title back.

- **16 Oct (v95)**, the owner: "players have reduced more than 5x". Numbers: daily visits 981 (12 Oct,
  after reel #2-style posts) → 422 → 513 → 371; returning visits 135 → 5; rating 14 up / 17 down
  (45%), 7.0k visits. Traffic comes only in bursts after a reel, so no reel = no players: post
  Parts 4/5, schedule posts (~20:00 and ~01:00 UTC), spread over the accounts. In the game (v94 logs):
  solo nights 82% abandoned vs 30% with two, but only 1 of 124 teleports joined a night in progress,
  and the old invite dropped friends in the lobby. Done: **invite straight into your night**
  (NightCode / InviteOpen, LaunchData "night:<code>", lobby `invited`, ➕ INVITE A FRIEND button,
  solo nudge at 14 s); the flashlight no longer switches on when taken out (click / F); own beam
  shadows off on phones and on slow PCs (PC fps < 30 nights 18/55 in v94, was 7/70). Next:
  `--since=95`: invites used (`Invited` arrivals in the logs), solo abandonment, FpsMin on PC.

- **15 Oct (v94)**, the owner (after reel 26): "make the game more fun", police too long, less time
  before the blackout, the 911 call felt random, "I don't even think taser works", the item
  buttons "so crowded: use the Roblox inventory". Done: items → Roblox tools (ToolService / client
  Gear); taser aim assist 24°, sparks, no shots wasted before the hunt; spray aimed + cloud; police
  120 s; bedtime/blackout gaps shorter; at the blackout a door slams + footsteps far from everyone,
  then "the man from the news is in the house: call 911". Can't see the real hotbar here: check
  the tools' grip/orientation and the HUD lift on a phone.
- **15 Oct (v92)**: monetization pass 2 (see Economy: rocket launcher, Rocket (tonight), role items,
  sales log, admin SHOP tab). Next: `pull_stats.py` (no --logs-only needed for sales) to see what
  sells (`== SALES`), then tune prices; check rocket hits/misses in the logs (events Rocket, Tase,
  Drink, Firecracker).
- **15 Oct (v91)**, stats pass on v88-90 (216 nights, 568 lobby visits, 411 players-in-a-night;
  no script errors). Better than v87: heartbeat Normal 28/60 passed (was 15/50), joins in progress
  37 of 387 teleports (was 9), solo nights 74% abandoned (was 84%). Found: (1) the longest dead time
  of nearly every night was pizza delivered → act II, median 78 s (the man walking back and driving
  off), with a run of act I quits there → act II starts as he turns to go; (2) only 7 of 200 players
  quit while waiting for the police, but 48 of 328 between the blackout and the call (1 min median);
  act III's thoughts started under the cutscene ("the power's out" with the lights on) → they come
  with the dark, and whoever's at the bathroom window (bedtime) is told to call right there; police
  150 → 200 s (nights ran ~11 min, not ~13); (3) 43 of 70 lone nights had another night start within
  a minute → the lobby lists a short group's house at once (`Match.listNew`) and the game server
  stays listed while players arrive/vote; (4) heartbeat lead-in 1.4 → 2.4 s, listen 7-10 s, the last beat always counts. Still open: phones quit
  52% (solo phones 22 of 24), 43 captures in the upstairs bathroom (most 10-50 s after the call).
  Monetization since v89: 2 Become Him, 1 revive, 0 taser uses logged. Next: `--since=91`.
- **14 Oct (v90)**: looks pass: Creator Store washer/dryer, water heater, floor lamps, bar stools,
  guitar (Kit pieces record their frame as WorldPivot); swapped furniture casts shadows. Skipped on
  purpose: stove/fridge/TV/beds (used or hidden in), the car (only script-carrying or union models).
- **14 Oct (v89)**: monetization pass (see Economy: Taser, VIP, Become him, better passes).
  The free creature models found all carry the same hidden ScreenGui/RemoteFunction/Script bundle
  (a backdoor pattern): not used. Next: check Become Him / Taser sales and the v88 numbers
  (`--since=88`).

- **14 Oct (v88)**: spawn-far + short text buzz back (the owner wanted them). Deep stats pass (v87:
  224 nights, 443 players, rating 10 up / 15 down, 5,744 visits): solo nights 84% no ending (23 of
  52 lone players left within 45 s; another group teleported within 60 s half the time, but only 9
  joins); heartbeat passed 15 / 50 on Normal; 29 of 50 captures came within 25 s of a 911 call in
  the bathroom (he charged and went straight to the caller's shower); 42 of 48 act III quitters never
  got help called and 27 never saw him (he patrolled empty rooms); 21 players left a game server
  whose night never started. Fixed: heartbeat buttons on every device (PC had only Q/E), A/D + d-pad,
  Normal forgives the first wrong side per beat (not more misses: doing nothing would pass); caller grace 10 s and no beeline to the caller's spot while it lasts;
  "Others can join your night · 1/4" line (MatchService OpenNight); ArrivalTimeout 20 s; drift
  (after 60 s without contact his patrols lean toward players out in the open). Night length kept.
  Next: re-check these numbers with `--since=88`.

- **13 Oct (v87)**: v86 (pizza-only act I, 8-10 min nights, rewritten short text, tension drone, glimpses
  in act II, he enters far from players, short text buzz) was **"way too short… literally undo that
  entire update"**: v87 reverts all of v86. **Don't shorten the night again.** The owner also said
  the AI is "still bad": standing right in front of him while he walked off after a capture, he
  ignored them (Retreat was blind for its whole length) → v87: blind only 4 s after a capture
  (10 s after pepper spray), then anyone he sees within 30 studs gets chased (hunt_test 8b).

- **13 Oct (v85)**: the owner added `legacy-asset:manage` to the key: models can be downloaded,
  inspected and rendered before use (`tools/assets/`, README there). v85 swaps the big furniture for
  checked Creator Store models (sofas, armchairs, bookcases, dining chairs, Dad's office chair, big
  plants) with a new fitter (facing via WorldPivot + Yaw, Fit width/inside, Back to the wall;
  props_test). Not swapped: beds, wardrobes, desks, appliances, tables with things on them. The
  creature is still part-built: free R15 creature rigs were private meshes or carried hidden
  scripts. Next visual steps: beds with open space under them (check the hiding camera), a better
  creature (needs a model we can actually load), kitchen appliances.
- **13 Oct (v84)**: the owner: comments say "bad" / "AI slop", nothing specific. v84: **night variety**
  (NightPlan: first nights pizza+popcorn+windows; repeat nights pizza + 2 of popcorn/windows/fire/
  movie, never last night's pair; logged as Plan) and **acoustics** (room reverb, muffled through
  walls and while hiding). The game page description can't be changed through the API: new plain
  text in `marketing/attic/description.txt` for the owner to paste (old one saved). Visual pass
  (Creator Store models for the house, a better creature) needs the API key to download assets
  (the asset delivery API answers "Scope not authorized"): ask the owner to add it, then inspect
  models with lune before placing them (no flipped/floating props).
- Owner said NO to skip-to-blackout by default for veterans.
- **13 Oct (v82)**: rating 9 up / 11 down (45%), 4.8k visits. 17 h of v81 logs (194 nights, 520 lobby
  visits, 399 players): late joins 15 of 354 teleports (lone nights grew to 3-4 and ended in Sirens);
  solo nights 38, 82% abandoned; solo first-nighters 22 of 57 quit before the first task (groups 3-4%);
  first-nighters quit mid-night 38% (was 45%), now mostly in act III (54) and act I (36). 152 of 178
  captures were in the open, 42 in the upstairs bathroom, most of them 3-12 s after the 911 call
  (he screams and charges the caller); heartbeat failed 34 of 61 on Normal; 'Again' pressers: 12 of 60
  quit the next night within 2 min (the same chores again); skip-to-blackout used in 9 of 46
  all-veteran nights. Fixed in v82: caller grace (6 s Normal) + urgent "HIDE. NOW." thought with the
  how-to; heartbeat wider/slower; death card TIP (how he got you); script error logging (client
  Perf.Err, server SErr; pull_stats lists them); winning cards (first 5 nights) ask for a 👍.
- **12 Oct (v81)**, from 4.5 h of v78-80 logs (46 nights, 101 lobby visits): new players queue 97%; the
  quit rate per minute is ~7x higher before the first task than after; **solo nights: 14 of 15
  abandoned** (11 in act I), and half of solo phone players never found the pizza menu. Groups of 2
  and 3: 40% / 20% no ending. Help got called in 22 of 25 blackouts (cell 14, neighbour 5, Okafor 3).
  Fixed in v81: (1) MatchService only caught 1 of 68 teleports (150 s window; only short circles
  looked) while 44 of 57 lone departures had another departure within 8 min → open until bedtime
  (max 420 s), room up to 4, full circles look too, "X made it here" notice, solo "not coming" texts
  wait until nobody can join; (2) edge arrow to the current task when its "!" is off screen.
- **12 Oct (v78)**, from 17 h of v77 logs (292 nights, 1,038 lobby visits, 1,275 players):
  - **Highly engaged player = a user who spent a minimum amount anywhere on Roblox in the last 60
    days and plays our game** (Roblox's Kids/Select page). So it's unique paying players over a rolling
    60 days: more players who stay and play is the lever, not returns.
  - Worked: ▶ PLAY (new players queue 91%, bounce 7%); the phone prompt fix (touch groups' popcorn
    step 104 s → 20 s); revive at 10 R$ sold 2 (0 at 25).
  - Fixed in v78: (1) nerve: the dark alone drained everyone to 0 three minutes into the hunt
    (55/102 alive hunt quitters had nerve < 20) → floor 50 (`Nerve.DarkFloor`), softer vignette;
    (2) the 911 call: 36% of nights never got help → Normal whispers a 10 s call (Hard unchanged);
    Mrs. Okafor calls the police 100 s into the last act if nobody did; act III max 7 min;
    (3) "Get ready for bed" (brush teeth upstairs, the phone finds the bar) fills the 149 s of nothing
    before the blackout; (4) **MatchService**: lone/short circles join a group night that started
    short (92% of solo nights abandoned, 18/52 in the first minute); alone in the lobby, circles
    start after 20 s.
- **Next:** `pull_stats.py --logs-only --since=82`: read the script errors first and fix them; bathroom
  captures after the call, heartbeat pass rate (want > 60% on Normal), deaths per player. Then: "joined a night in progress" (v78: 1 of 68), solo
  night count and abandonment (v78: 14/15), solo phone players reaching OrderPizza:Menu (v77-80: 20/40),
  night length (should stay ~12-13 min). Phones still quit most (62% vs PC 30%).
- Daily reminder routine's first send (11 Oct 22:53) failed on the usage limit; it retries daily.
- Coming back another day is ~1%; veterans quit at minute 1 (mostly auto-continued nights they didn't want).

## Workflow and commands

Paths: repo `/home/user/Horror`. `/tmp` scratch space does **not** survive sessions — anything worth
keeping goes in the repo.

- **Typecheck** (baseline = same error count as HEAD, currently 97 lines matching `Error|Warn` (52 unique: type-inference noise in
  non-strict code) with luau-lsp 1.53; never add new ones. **v160: the definitions must be the 1.53.0 tag's** (`.../luau-lsp/1.53.0/scripts/
  globalTypes.d.luau`): main's newer file is all syntax errors to 1.53, which hit the error limit before our code was ever checked):
  `rojo sourcemap -o sm.json && luau-lsp analyze --definitions=globalTypes.d.luau --sourcemap=sm.json src`
  (`globalTypes.d.luau` from the luau-lsp repo's `scripts/globalTypes.d.luau`, e.g.
  `curl -sL https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.53.0/scripts/globalTypes.d.luau -o globalTypes.d.luau`
  (gitignored-worthy, don't commit); tools in `/root/bin`. A fresh container may lack them: download
  the release zips (the API is blocked, direct downloads work) into /root/bin:
  `github.com/rojo-rbx/rojo/releases/download/v7.5.1/rojo-7.5.1-linux-x86_64.zip` (7.5.1 or newer: 7.4.4 silently drops Content-typed properties such as the creature's MeshContent and SurfaceAppearance maps),
  `github.com/lune-org/lune/releases/download/v0.10.4/lune-0.10.4-linux-x86_64.zip`,
  `github.com/JohnnyMorganz/luau-lsp/releases/download/1.53.0/luau-lsp-linux-x86_64.zip`).
- **Tests** (Lune harness, runs straight from the repo): `cd tools/harness && ./runall.sh` — every
  `*_test.luau` (finale_test with escape|bedtime|patrol). Add/extend a test for each feature.
- **Build + publish:**
  `rojo build -o HomeAlone.rbxl && python3 tools/place_flags.py HomeAlone.rbxl` (needs `pip install lz4`) then
  `curl -X POST "https://apis.roblox.com/universes/v1/$ROBLOX_UNIVERSE_ID/places/$ROBLOX_PLACE_ID/versions?versionType=Published" -H "x-api-key: $ROBLOX_API_KEY" -H "Content-Type: application/octet-stream" --data-binary @HomeAlone.rbxl`
  (last published: version 189, 1 Jan; "v189" = place version 189, "v188" = place version 188, "v187" = place version 187, "v186" = place version 186, "v185" = place version 185, "v184" = place version 184, "v183" = place version 183, "v182" = place version 182, "v181" = place version 181, "v180" = place version 180, "v179" = place version 179, "v178" = place version 178, "v177" = place version 177, "v176" = place version 176, "v175" = place version 175, the notes' "v174" = place version 174, "v173" = place version 173, "v172" = place version 172, "v171" = place version 171, "v170" = place version 170, "v169" = place version 169, "v168" = place version 168, "v167" = place version 167, "v166" = place version 166, "v165" = place version 165, "v164" = place version 164, "v163" = place version 163, "v162" = place version 162, "v161" = place version 161, "v160" = place version 160, "v159" = place version 159, "v158" = place version 158, "v157" = place version 157, "v156" = place version 156, "v155" = place version 155, "v154" = place version 154, "v153" = place version 153, "v152" = place version 152, "v151" = place version 151, "v150" = place version 150, "v149" = place version 149, "v148" = place version 148, "v147" = place version 147, "v146" = place version 146, "v145" = place version 145, "v144" = place version 144, "v143" = place version 143, "v142" = place version 142, "v141" = place version 141, "v140" = place version 140, "v139" = place versions 138-139, "v138" = place version 137, "v137" = place version 136, "v136" = place version 135, "v135" = place version 134, "v134" = place version 133, "v133" = place version 132, "v132" = place version 131, "v131" = place version 130, "v130" = place version 129, "v129" = place version 128, "v128" = place version 127, "v127" = place version 126, "v126" = place version 125, "v125" = place version 124, "v124" = place version 123, "v123" = place version 122, "v122" = place version 121, "v121" = place version 120, "v120" = place version 119, "v119" = place version 118, "v118" = place version 117, "v117" = place version 116, "v116" = place version 115, "v115" = place version 114, "v114" = place version 113, "v113" = place version 112, "v112" = place version 111, "v111" = place version 110, "v110" = 109, "v109" = 108, "v108" = 107, "v107" = 106).
- **Player feedback**: Roblox's own window only (no API); read any CSV the owner exports into `marketing/feedback/`.
- **Player data** (read-only key scopes added by the owner): `python3 tools/pull_stats.py <scratch>/dump.json`
  dumps PlayerStats_v1 + Economy_v1 and prints nights played, endings, returners. Snapshot 10 Oct (680
  records): 56% never finished a night; of those who reached the hunt, ~half quit before the night ended;
  only 14% of finishers played a 2nd night; ~2% came back another day; 58% came with a Roblox friend.
  First logs (11 Oct, 52 nights): new players 71% queue and 68% reach the house; first-nighters 82%
  see their night's end; phones/tablets quit mid-night ~42% vs PC 26% (mostly in Act I); deaths
  are caught → struggled free → caught again; Call 911 via the bathroom bar is the main way out.
- **Daily reminder notification** (Roblox experience notifications; string "Your daily reward is ready.
  Don't break your streak!", id `4b35088f-90bc-7d4e-9361-d9ba1176dd42`): `python3 tools/notify.py
  [--dry-run]` sends it to players who claimed their daily reward yesterday or the day before (Roblox
  delivers only to opted-in 13+, max 1/day). A daily Claude Code routine runs it at ~22:53 UTC (an
  hour before the US-evening peak, 00-04 UTC). The key has `user.user-notification:write`.
- **Dev products:** POST `https://apis.roblox.com/developer-products/v2/universes/$ROBLOX_UNIVERSE_ID/developer-products`.
- **Creator Store models:** `tools/assets/` (search → fetch/inspect → preview → Props.Models →
  stage_dump + stage render; README there). Check every model's facing and look before it goes in.
- **Reels / renders:** sources per reel in `marketing/reel_source/reelN/` (scene.py → shots, edit.py →
  edit.json, audio.py → music). Shared tools in `marketing/reel_source/tools/`: `film2.mjs` (three.js
  render of the world dump + creature + avatars), `comp_cantplay.mjs` (the #N caption format),
  `render.mjs` (quick previews), `dump_world_b.luau` / `dump.luau` (world → JSON, run from
  tools/harness), `creature_frames2.luau` (poses him per frame). Encode with
  New reel: `npm install` in tools; dump the world (dump_world_b.luau from tools/harness); scene.py
  preview → contact sheet → fix → full render in 4 parallel `film2.mjs <from> <to>` runs (the street shot is
  slow); edit.py → `comp_cantplay.mjs` (4 parallel); audio.py (#2's track); encode with
  `ffmpeg -framerate 30 -i final/%04d.png -i reel_audio.wav -c:v libx264 -crf 17 -pix_fmt yuv420p -c:a aac -b:a 192k -shortest -movflags +faststart`.
  Finished reels go in `marketing/attic/`.
