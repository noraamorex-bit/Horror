Extra harness checks (run with the lune harness, `env.luau` from the scratch harness):

- `audit2_test.luau`: props that float (nothing under them), prompts buried in walls or out of
  reach from the floor, and headroom along every stair ramp for a 6.1-stud player.
- `intruder_test.luau`: Curtis in Lurk mode shoves a player who walks right up to him, bolts
  when spooked, and pushes half-open doors wide instead of getting pinned behind them.
- `puzzle_test.luau`: the electrics puzzles. `Puzzle.check` takes only right answers (each wire
  to its colour; breaker taps replayed, MAIN last with everything on); the splice prompt opens the
  wires puzzle and only a right answer repairs the line; the MAIN opens the breaker puzzle and only
  solving it brings the power back; walking off closes it.
- `navsim.luau`: a wall-aware world for the harness (the built house's parts answer
  `workspace:Raycast` / `GetPartBoundsInBox`; `Humanoid:MoveTo` walks a body that collides,
  floats over the floor and gives up after 8 s; `Model:PivotTo` moves models).
- `navgrid_test.luau`: surveys the house with `NavGrid` and checks every nav node and
  hiding-spot exit is reachable; writes ASCII maps of each floor to the scratchpad.
- `navai_test.luau sweep <seed> <trips>`: random trips between rooms and hiding spots in the
  real house; none may fail or stall. `navai_test.luau brain <seed> <seconds> [trace]`: the
  Figure brain hunting three players; reports stalls, slips, climbs and time in each state.
  (The survey is cached in the scratchpad as `navgrid_cache.json`: delete it after changing
  the house.)
- `economy_test.luau`: coins. A fake DataStore another "server" writes to as well: coins and gear
  are added onto what's saved (never overwritten), a Robux pack receipt pays once, crate odds hold
  over 5000 rolls and duplicates refund, equip only what you own, the daily streak (once a day,
  resets after a gap), quests pay once, the night's loadout is handed out and used up, the night
  pays once.
- `finale_test.luau escape|bedtime|patrol`: the secret ending in the navsim world. `escape`: two
  players taken at once wake at the dinner table; a strike for struggling while he watches, one
  struggles free, gets caught off their chair and tied again, both get free; he climbs out of the
  burrow (far away, deaf to noise) while the 3 notes carry markers, a read note loses its marker,
  then he comes back down the dining-room ladder; the notes give the code, the marker moves to the
  keypad, the keypad gets the known code as a hint but never the answer and turns down a wrong
  code, the hatch takes four pushes, one climbs out to the yard; the other walks into him → Not
  Your Family. `bedtime`: nobody gets out → Forever Family. `patrol`: 120 s of patrol after he
  comes back visits the tunnel nodes without a long stall and never finds players crouched in the
  nooks.
- `client_test.luau` also feeds the finale card every phase (tied and free) and prints what it says.
- `lobby_test.luau`: queue circles: a full circle teleports, solo, quick play, START NOW takes whoever's
  on a group circle, a circle that never fills starts on its own after FillWait, and a circle frees up as
  soon as its group has left.
- `journey_test.luau`: our own logs (JourneyService, a stand-in DataStore): a night with its acts,
  objective steps, each player's moments, where a quitter was when they left (tied up, his state),
  device and frame rate; the next night is a new record; nights nobody started; lobby visits.
- `hunt_goal_test.luau`: the blackout brings the ways out (Call 911 first, the rest optional); the
  Call 911 prompt by the bathroom window works only in the bar of signal and brings the police;
  veteran nights drop the popcorn chore, a first-timer in the group keeps it.
- `chattags_test.luau`: the chat prefix: ★ for supporters and the equipped title in its colour (no
  level), nothing for a player with none, a title can't break the rich text.
- Titles: `economy_test.luau` (crates never give one, earned once with one note, old crate titles
  kept and wearable, the night titles), `hunt_goal_test.luau` (Scaredy Cat, Phrogger, Attic
  Explorer), `delivery_test.luau` (Pizza Lover for whoever answers the door).
- `stats_test.luau` also checks the player list's leaderstats (Level, Survived), none for the owner.
- `vote_test.luau` (tie | hard) also covers SKIP TO THE BLACKOUT: offered only when everyone has
  finished a night, more than half needed (tie run: one of two, starts at the top; hard run: both,
  starts in act III). `ending_test.luau coop`: an escaper's ANOTHER NIGHT counts before the end; when the card's
  countdown ends everyone still there stays for the next night, except whoever tapped LOBBY.
- `hunt_goal_test.luau` also checks act II's pacing: it runs at least its minimum, scripted scares
  never land within 30 s of each other, Mom's texts never on top of a scare, the TV alert never
  during the news.
- `figure_test.luau` asserts a steady heartbeat is a PASS (it used to end as a plain stop).
- `telemetry_test.luau`: what Creator Hub analytics receives (a stand-in AnalyticsService): onboarding
  steps once each, the night funnel in order, endings once, a quit mid-night logged with its act (not
  after the ending), coins in and out.
- `economy_test.luau` also covers levels: a veteran counted for the first time gets titles but no back
  pay, crossing levels pays each once, level-up coins aren't XP, the highest paid level wins a merge.
- `dress_test.luau`: the lived-in layer (World/Dress, kept as `refs.Dressing`): none of its parts in a
  door's swing, in front of a doorway / arch / open window, on a hiding spot's way out or in the view
  from inside, on or around a prompt, by one of his nav nodes or on a candy spot; nothing sunk into the
  house's furniture; every stand-in has a Props entry; under 1,200 parts.
- `env.luau` loads the code of the checkout it's run from (`tools/harness` inside it), so a git
  worktree tests its own changes.
- `endless_test.luau`: ENDLESS: locked until you've finished a night, no way out, levels, supplies, captures, the revive, the pay.
- `winter_test.luau`: the winter event: no rain left in the Story, presents (saved, merged, the rewards, one a day in the lobby), the snow and
  what it leaves alone, the snowman's moves, the lights at the blackout, and nothing at all once it's over. dress, navai, leap, night and
  zfight tests build the house with the event on. `stage_dump.luau <out> plain` leaves it out.
- `ghost_test.luau`: v183, a dead player's noises: he goes to each, stands about, then hunts again; busy when he can see someone; not in ENDLESS or
  the last run (~45 s; NAVGRID_CACHE saves the survey).
- `newyear_test.luau`: v183, New Year's Eve: the clock up to 11:59, the countdown on the blackout, midnight, his line; and nothing of it any other week.
- `slam_test.luau 1|2`: v182, slamming a door on him: every door from one side (1) or the other (2), how long it holds on each difficulty, who gets
  offered it, the again-timer, him leaving it for somebody easier, the bow in the middle of a run. `DBG=<door id>` runs one door.
- `corner_test.luau`: v188, him looking round corners: the corners in the real house, the peek seen / missed / walked up to, when the server asks for one.
- `flow_test.luau 1|3 [seed]`: v188, every line of a whole night with its time, alone or with friends. Read its output after changing any dialogue.
