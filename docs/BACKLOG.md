# Kaiju Bloodlines backlog

Work down each section in order. Each checkbox is one
independently testable change. Move lasting decisions into `GAME_DESIGN.md`
and remove the entry when it ships.

Outside the campaign changes below, preserve costs, odds, timing, capacity,
combat outcomes, save data and the order in which the player learns secrets. Keep the
dog bed and bone. City Hall can be funny. A warning about losing a kaiju must
be plain. For suspected problems, reproduce the case first and record what
happened before deciding whether a change is needed.

## City defence campaign

Follow [the campaign design](GAME_DESIGN.md#city-defence-campaign-planned).
Keep rules in `scripts/rules/` and tuning and authored content in `data/`.
For each save shape change raise VERSION in `save_game.gd`, drop old saves
without migration and check that an old or malformed save cannot crash Continue.

### Threat and City Confidence

- [ ] Add the calendar minimum to ordinary raids in `raid.gd`. Check both
  sides of each threat boundary, repeated losses, a higher earned rank and
  day 201 onward. Preserve day 18 and freeze announced teams across reloads.
- [ ] Track and save City Confidence in `run.gd` and `run_save.gd`. Test
  starting at 50, one contract point per crew, ordinary results +5/−10/−15,
  boss results +25/−30 and combined nights at both limits. Replaying a
  fight or loading the morning report must never apply a change twice.
- [ ] Add the premium contract at 60 and demolition bonus at 80. Verify
  crossing each threshold both ways, quoted versus actual pay on raid nights
  and access to all three regular jobs at zero.
- [ ] Show confidence, current benefits and the next reward at the City gate.
  Itemise overnight changes in Events and the morning report. Capture a night
  with a paid crew and an undefended district, then recovery to a higher tier.

### Boss nights

- [ ] Schedule named attacks every 50 days in `raid.gd`. Test days 50, 100,
  150, 200 and 250, a coinciding raid, a waiting exile and the next ordinary
  raid. Verify one battle per night and the same attackers after reloading.
- [ ] Author and name the first three bosses and the World Eater. Give each
  its own appearance, tactics and weakness. Capture all four and demonstrate
  two winning team compositions per boss without requiring a rare evolution.
- [ ] Resolve bosses through Watch. Check guard order, fatigue, risk preview,
  empty Watch confirmation, casualties, plunder, confidence, replay and life
  records. Verify ordinary raid rank stays unchanged on a boss win or loss.
- [ ] Show the day 200 goal from day one. Add Pip's 15-day warning, inspection
  and countdown. Capture day 35, overlapping ordinary and boss warnings,
  folded briefing and attack night. Verify keyboard and mouse access.

### Victory, recovery and endless play

- [ ] Allow day 200 after earlier losses. After defeat offer a day 225 rematch,
  then repeat on the same 50-day cycle until victory. Test accepting, declining
  and reloading before the warning. Declining costs nothing. Keep the World
  Eater at its original strength and cancel pending retries on victory.
- [ ] Record the first World Eater win and show a campaign summary after
  the morning report. Verify family lines, generations, losses, legends and
  boss wins against the book and records. Check Continue and reload preserve
  the paddock and never repeat the celebration.
- [ ] Extend the named boss roster into endless play. Test victories on days
  200 and 225 both lead to a stronger day 250 boss, then day 300. Check
  ordinary threat growth, breeding and realm breakthroughs continue.
- [ ] Compare fixed-seed runs through day 250 using a Lab rush, continuous
  training and a mixed strategy. Record spending, forms, realms, confidence,
  losses and boss results. Tune the curve so skipping training has a cost
  and a lab at zero confidence can rebuild after losing a key defender.

## Paddock and city polish

- [ ] Let kaiju show what they need. Have tired ones glance at the dog bed,
  injured ones favour a limb and eligible mates take an interest in each
  other. While carried, perk up or struggle over grounds with a known
  preference. Check healthy and injured bodies, related pairs and untried
  grounds. Clear the reaction when the player moves away or cancels.
- [ ] Build on Pip's 15-day boss warning. Give each boss a distinct sign on
  the horizon at ten days, send patrols through the city at five and thin
  traffic under warning lights at two. On attack night add searchlights,
  sirens and nervous kaiju. Let the World Eater loom larger each day.
  Capture each stage, an overlapping raid and the all-clear after battle.
- [ ] Once City Confidence is tracked, show it in the skyline. Progress from
  shuttered shops and evacuations through sparse traffic, normal bustle,
  construction and finally celebrations with a named kaiju on a billboard.
  Drive the same district up and down through all five looks. Keep raid
  damage, demolition dust and approaching boss warnings legible throughout.
- [ ] Let Pip offer hints when the player stalls. Look towards unused training
  grounds, explain repeated rejected drops, flag an unguarded first raid
  and draw attention to an affordable Lab upgrade. Check that success
  retires the matching hint for the session, routine advice yields to danger
  and the explicit death warnings always remain available.
- [ ] Make paddock drops more forgiving. Accept destination signs, widen
  safe targets slightly and keep the last highlighted safe target for up
  to 100 ms over empty ground. A direct target always wins. Never extend
  or remember risky targets such as Watch and the Wilds. Test fast releases,
  adjacent grounds, blocked places, cancellation and expiry. Keep the
  highlight in sync with the drop and preserve all confirmations.
- [ ] Build anticipation around hatching and transformation. Let eggs rock
  and crack as hatching nears and parents check the nest. Show elemental
  flickers only when evolution readiness is already known. Have neighbours
  turn towards a breakthrough and let a legend briefly light the paddock.
  Check accelerated hatching, absent parents, secret forms and skipping a
  busy morning without delaying play or changing the results.

## Finishing each item

- Paths above refer to `scripts/presentation/`, its `ui/` and `kaiju/` folders,
  `data/`, and the capture tours in `tools/`. Use the closest existing tour.
  Extend it when a state is missing. Use disposable saves and fixed seeds.
- For visual work, run `./tools/Capture.ps1 -Tour res://tools/capture_paddock.gd`
  with the relevant tour substituted. The wrapper passes `--size=1920x1080`.
  Inspect the actual 1920x1080 images in `docs/verification/`, replacing the
  existing shots for that state. For motion, inspect the sequence as well.
- Run `tools/parse_all.gd` and relevant `tools/sim_checks.gd` checks headlessly.
  For text changes include `check_data_validates`. Verify warnings, focus and
  dismissal on the affected screen. Commit the completed item with its evidence.
