# Kaiju Bloodlines polish backlog

Work down each section in order. Each checkbox is one
independently testable change. Move lasting decisions into `GAME_DESIGN.md`
and remove the entry when it ships.

Keep the current game intact. Preserve costs, odds, timing, capacity, combat
outcomes, save data and the order in which the player learns secrets. Keep the
dog bed and bone. City Hall can be funny. A warning about losing a kaiju must
be plain. For suspected problems, reproduce the case first and record what
happened before deciding whether a change is needed.

## Paddock and menus

- [ ] **U06 · Return to the right control.** Trace keyboard and controller
  focus through Store, Rename, Book, Lab, Pause and Settings. Check Esc and
  controller Back at every depth, including an open text field. Closing one
  layer should restore a visible focus indicator without activating Next day,
  buying twice or opening Pause underneath. Use a disposable save.
- [ ] **U07 · Make family lines easy to follow.** In `book_screen.gd`, test a
  child with two parents, many siblings and descendants, including a parent in
  the meadow and one who died. Keep connectors behind portraits and clear of
  names. After following a parent and returning, the selected child and its
  relationship should be obvious in `book_family.png` and `book_parent.png`.
- [ ] **U08 · Read the book without relying on colour.** Review Houses,
  Mutations, Legends and Firsts with living, extinct, egg-only and unknown
  entries. Pair each meaningful colour with a shape or short status. Check
  long founder names and last rows. Keep undiscovered legends anonymous.

## Kaiju, portraits and movement

- [ ] **G02 · Frame faces consistently.** Compare the store's whole-body views
  with Book and fight portraits of a crawler, upright brute, winged baby and
  multi-headed adult. Tune `portraits.gd` so the face reads at a glance and a
  long tail cannot make the body a speck. Check horns, snouts and dark eyes
  against the actual panel colours.
- [ ] **G03 · Clean up the close-up silhouettes.** Use `capture_heads.gd` and
  `capture_forms.gd` to inspect young, grown and evolved mouths at rest and
  mid-roar. Check tooth roots, lip gaps, eyelids and horns from front and side.
  Fix confirmed intersections in `mouth.gd` or `hard_parts.gd` and rerun the
  mouth checks. Keep inherited head shapes recognisable.
- [ ] **G04 · Give heavy steps weight.** Compare a long-legged youngster, a
  broad adult and a six-legged form walking, turning and stopping. In
  `kaiju_view.gd` and `tracks.gd`, align foot plants, prints, dust and footfalls.
  Check consecutive frames for sliding feet, floating prints or double sounds.
  Preserve travel speeds and all simulation timings.
- [ ] **G05 · Let sleeping kaiju settle.** In `paddock_stage.gd` and
  `kaiju_view.gd`, inspect lying down, breathing and waking beside a parent.
  Fold limbs and wings clear of the bed rim and neighbouring faces. Compare a
  tired worker asleep at its ground with a sleeping family in `capture_mood.gd`.
  Neither should teleport or abandon its assigned place.
- [ ] **G06 · Show character before opening a card.** Give existing glad,
  sulking, playful and grieving moods distinct quiet poses using head angle,
  tail motion and posture. Capture the same body in each state with labels
  hidden for comparison. Keep grief subdued, avoid synchronised loops and
  leave the mood rules unchanged.
- [ ] **G07 · Show what changed in an evolution.** In `change_scene.gd`, hold
  a comparable view of the old and new silhouette on either side of the flash.
  Check a new pair of arms, new wings, an element change and a legend in
  `capture_change.gd`. The defining part and eyes should be visible at the
  reveal. Keep the existing skip, skip-all and morning order.

## Paddock and city graphics

- [ ] **W01 · Make the gate look like a work site.** Add worn lane markings,
  small hazard stripes and a recognisable city work sign to the existing gate
  in `training_grounds.gd`. Read it beside the very different Watch stakes.
  Compare `game_first_day.png`, `rampage_drag.png` and a full three-kaiju crew.
  Keep the actual drop area, sign and path clear.
- [ ] **W02 · Give the grounds signs of use.** Break up the round Power rocks
  with chipped faces, dent the Guard wall, scuff the Reflex lane edges and add
  small ripples around Endurance feet. Check all four empty, occupied and
  upgraded in the paddock and machines tours. Keep clear of feet and labels.
- [ ] **W03 · Make the bed and nest feel lived in.** Add subtle seam wear,
  compressed bedding and varied straw direction around the existing shapes.
  Preserve the oversized bone. Check an empty bed, a packed bed, three eggs
  and a hatchling leaving the nest. Egg colours and rocking must remain clear.
- [ ] **W04 · Give each district a recognisable skyline.** In `city.gd`, start
  with the rail shed and foundry. Add roof structure, loading bays and scale
  cues. Carry the same level of detail to the other six landmarks. Compare
  all eight from the paddock and their arena views. Keep distant buildings
  cooler and quieter than the kaiju. Reuse meshes and materials.
- [ ] **W05 · Distinguish planned work from raid damage at a glance.** Give
  authorised demolition a low dust plume and emergency repairs a visibly broken
  outline with temporary supports. Capture both on one morning, after the reports
  close, after reload and after repairs finish. Verify both districts reset
  cleanly without leftover particles or a permanent tilt.
- [ ] **W06 · Calm the distant city.** Inspect moving footage for sparkling
  windows, repeating road patterns and harsh horizon edges in `city.gd` and
  `daylight.gd`. Compare the same camera in morning, evening and raid light.
  Keep traffic visible, haze behind the subject and the raid sky recognisable.
- [ ] **W07 · Frame the title kaiju around the menu.** In `title_screen.gd`
  and `lab_stage.gd`, compare a new game, a saved winged adult and a legend.
  Keep eyes, distinctive horns and the main wing silhouette clear of the title,
  menu and version text through the idle loop. Check the replace-save prompt
  and return from Settings. Keep the existing choice of featured kaiju.

## Watch the kaiju demolish the city’s targets

- [ ] **D01 · Watch the crew at work.** Offer **Watch demolition** on the
  morning demolition report. Show the assigned kaiju as they looked on the
  job. Frame the intact target, let each crew member land a blow, then hold
  on the wreckage as the dust clears. Start with the west tower. Test crews
  of one, two and three. Finishing or skipping returns to the same report
  with focus restored. Closing the report without watching still works.
  Compare all three paths on the same seed. Pay, growth, fatigue and essence
  must match, with no extra day or repeat payout.

### Demolition environments

Build one playable sequence per job in `data/rampages.json`. Reuse the district
landmarks from W04 as scenery. Check each target before impact, mid-collapse
and after the crew finishes. Keep neighbouring structures standing.

- [ ] **D02 · Glass Towers.** Bring down the vacant west tower floor by
  floor. Keep the east tower visible across the plaza.
- [ ] **D03 · The Foundry.** Buckle the old blast furnace’s metal shell
  and spill broken firebricks onto the casting floor.
- [ ] **D04 · The Barracks.** Flatten the condemned mess hall. Let the
  roof fold over rows of long tables beside the parade ground.
- [ ] **D05 · Old Walls.** Knock a gate-sized gap through the stone wall.
  Leave both sides of the opening visible between the guard towers.
- [ ] **D06 · The Rail Yard.** Tear up the disused tracks at platform nine.
  Show rails bending and sleepers lifting beside the platform sign.
- [ ] **D07 · Night Market.** Sweep away the old stalls before sundown.
  Let awnings fold and wooden frames topple down the lantern-lined street.
- [ ] **D08 · The Harbour.** Dismantle the abandoned pier. Break the deck
  in sections and pull the pilings out of the water beside the quay.
- [ ] **D09 · The Reservoir.** Break up the leaking spillway. Show water
  seeping through cracked concrete before the slabs give way. Keep the dam intact.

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
