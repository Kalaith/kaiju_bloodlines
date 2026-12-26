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
