# Kaiju Bloodlines polish backlog

Work down each section in order. Start with **T01, T02, U01, G01** for a first
pass from the title screen through the first paid job. Each checkbox is one
independently testable change. Move lasting decisions into `GAME_DESIGN.md`
and remove the entry when it ships.

Keep the current game intact. Preserve costs, odds, timing, capacity, combat
outcomes, save data and the order in which the player learns secrets. Keep the
dog bed and bone. City Hall can be funny. A warning about losing a kaiju must
be plain. For suspected problems, reproduce the case first and record what
happened before deciding whether a change is needed.

## Words and first impressions

- [ ] **T01 · Explain the two jobs at the right ages.** In `data/text_ui.json`
  and `day_heading.gd`, separate adult Watch duty from the earlier demolition
  threshold. Try “City Hall pays us to knock down buildings. Just the ones on
  the list, please.” Follow it with the first action. In `capture_city.gd`,
  check day one, the first eligible morning, a tired crew and a day-one reload.
  Never direct a player to send a kaiju that cannot go.
- [ ] **T02 · Tell the two labs apart.** The title's Kaiju lab is an unsaved
  sandbox. The paddock Lab sells upgrades. Distinguish them in the title button,
  sandbox heading and return action. Verify with and without a saved game that
  the sandbox explains itself before the first edit and Continue is unchanged.
- [ ] **T03 · Give the eight demolition jobs a payoff.** Pair every target in
  `data/rampages.json` with both of its thank-you lines. For example, the rail
  crew can thank the player for removing platform nine and ask where eight went.
  Keep the target unmistakable and put actual pay in the report. Exercise all
  eight districts and both lines per district with a fixed-seed fixture.
- [ ] **T04 · Make a bad morning unambiguous.** In `raid_panel.gd` and the raid
  replay, distinguish a guard knocked down, a permanent death, paddock theft
  and city damage. Test no guard, one surviving guard after defeat, all dead
  and a win with a casualty. Check egg-only theft and nothing taken. Never
  imply that all guards lived just because the city is safe.
- [ ] **T05 · Fix singulars and short timers.** Audit `play_subtitle`,
  `book_life`, `book_trained`, `book_watched`, `meadow_rests`, egg timers,
  raid warnings and return dates. Use “tomorrow” where it means the next day.
  Check zero, one and several of each unit and the transition to “tonight”.
  Keep substitutions and key hints intact.
- [ ] **T06 · Explain what the scanner knows.** Replace “as many again” in
  `genes_all_unknown` with a short explanation of hidden inheritance. Compare
  `known_little_genes.png`, `known_much_genes.png` and a carrier of an undiscovered
  species. Distinguish unknown, absent and inherited traits without disclosing
  the hidden part or a legend requirement early.
- [ ] **T07 · Put the consequence beside each farewell.** Tighten the retirement,
  meadow, exile and wilds copy in `kaiju_card.gd` and the text catalog. Say
  whose place becomes free, who may still breed and who might never return.
  Check a full meadow, a blocked departure and the highest displayed risk.
  Keep Cancel, the selected name and every irreversible consequence visible.

## Paddock and menus

- [ ] **U01 · Show which job will happen tonight.** In `rampage_panel.gd`,
  distinguish the assigned district from keyboard focus with a persistent
  checkmark and a short word. Move focus across all three offers without
  confirming. The marker, target, crew pay and injury warning must describe
  the same assignment. Verify switching and removing the last crew member.
- [ ] **U02 · Keep the morning reports readable together.** Extend
  `capture_city.gd` with a raid, a three-kaiju job and a wilds return on one
  morning. Inspect `play_screen.gd` and the report panels for obscured actions.
  Give each dismiss button an identifiable purpose. Closing one must keep the
  other reports readable and the day unchanged.
- [ ] **U03 · Make long names usable everywhere.** Exercise two identical
  names, wide 16-character names, accents and spaces through rename, a crowded
  paddock, breeding, guard swaps, challenge results and the book. Keep the full
  selected name accessible, reserve space for risk and readiness, and verify
  by ID that only the intended kaiju changes. Start in `capture_rename.gd`.
- [ ] **U04 · Keep the tallest card on screen.** In `kaiju_card.gd`, combine
  a title, compound element, wound, gifts, mood, both parents and every scanner.
  Inspect About, Genes and Essence beside a kaiju at each edge. Keep the name,
  close path and last action reachable. Scroll the details only if necessary.
- [ ] **U05 · Make a rejected drag explain itself.** Check a full ground,
  exhausted worker, young guard and unsafe wilds trip in `play_screen.gd`.
  Keep the reason next to the intended destination and clear of the pointer.
  After release, the prior job must still be obvious. Retest click-away,
  camera drag and a successful drop.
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

- [ ] **G01 · Give the store portraits a clean entrance.** In `kaiju_store.gd`
  and `portraits.gd`, inspect the first uncached frame, the first finished
  portrait and the complete row. Reserve a stable silhouette or loading
  treatment until the correct baby appears. Close and reopen during sculpting,
  then buy the middle baby. No shifting buttons, stale portraits or empty sold tiles.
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
