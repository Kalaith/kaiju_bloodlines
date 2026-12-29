# Kaiju Bloodlines backlog

Work down each section in order. Each checkbox is one
independently testable change. Move lasting decisions into `GAME_DESIGN.md`
and remove the entry when it ships.

Preserve costs, odds, timing, capacity,
combat outcomes, save data and the order in which the player learns secrets. Keep the
dog bed and bone. City Hall can be funny. A warning about losing a kaiju must
be plain. For suspected problems, reproduce the case first and record what
happened before deciding whether a change is needed.

Add new items here, under a heading of their own.

## Checks take over a minute

- [ ] `tools/sim_checks.gd` run whole does not finish in 52 seconds (30 December
  2026, with other checks running beside it). `checks_fights.gd` alone passes that
  too: its four `check_no_form_rules_teams_*` scenarios take 17 to 18 seconds
  each. Every scenario passes. Until there is a parallel runner like
  scrapyard_planet's `tools/CheckAll.ps1`, run it by `--module=`, and those four by
  `--only=`, side by side.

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
