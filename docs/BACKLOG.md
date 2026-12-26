# Kaiju Bloodlines polish backlog

Work down each section in order. Each checkbox is one
independently testable change. Move lasting decisions into `GAME_DESIGN.md`
and remove the entry when it ships.

Keep the current game intact. Preserve costs, odds, timing, capacity, combat
outcomes, save data and the order in which the player learns secrets. Keep the
dog bed and bone. City Hall can be funny. A warning about losing a kaiju must
be plain. For suspected problems, reproduce the case first and record what
happened before deciding whether a change is needed.

## Paddock and city graphics

- [ ] **W07 · Frame the title kaiju around the menu.** In `title_screen.gd`
  and `lab_stage.gd`, compare a new game, a saved winged adult and a legend.
  Keep eyes, distinctive horns and the main wing silhouette clear of the title,
  menu and version text through the idle loop. Check the replace-save prompt
  and return from Settings. Keep the existing choice of featured kaiju.

## Battle presentation and finishing checks

- [ ] **B01 · Separate fighters when their lanes merge.** Reproduce the group
  piled up on the left in `fight_over.png`. In `arena_stage.gd`, ease the
  camera toward the active group and keep surviving faces apart during the final
  roar. Compare one duel, three versus two, three duels and a comeback. Preserve
  manual camera control, attack order and the settled log.
- [ ] **B02 · Keep the decisive blow readable.** In `fight_screen.gd`, test a
  trait callout, damage, dodge and power arriving close together. Separate them
  from names and health bars. Inspect ordinary speed, fast playback and skipped
  endings. No stray text should survive over the results.
- [ ] **B03 · Give impacts a point of contact.** Use `capture_blows.gd` and
  `capture_powers.gd` to check bite, tail, fists, scythes, breath and a compound
  hit. Start the effect at the striking part and land it on the opponent.
  Compare wind-up, contact and recovery. Preserve hit timing and camera shake limits.
- [ ] **B04 · Balance the sound of a busy scene.** In `sound.gd`, compare
  a quiet paddock, close-up roar, full watch and overlapping team powers.
  Check that footsteps recede with distance and a final roar leaves the outcome
  cue audible. Exercise mute, separate sliders, fast playback and return to title.
- [ ] **B05 · Check the cost of the graphics passes.** Record frame times,
  draw calls and portrait completion times before and after the relevant change
  on the same machine and seed. Cover a full paddock, first store opening and
  six evolved fighters. Investigate sustained regressions or growing node counts
  across repeated visits. Keep the Compatibility renderer.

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
