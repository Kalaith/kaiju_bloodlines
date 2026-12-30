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

## Development queue

Work on one item at a time, in the order of the sections.

## Breeding and discovery

The player supplies the question, chooses the parents and decides what to
try next. Let a surprising hatch lead to another experiment. These five
sections are in priority order. G1–G5, U1–U4, C1–C4, B1–B4 and W1–W6 have shipped.
Continue with the remaining tasks
in order. Task IDs mark dependencies. Keep IDs in commit or verification
notes when removing shipped items so later tasks can find their prerequisites.

Apply these rules to every item below.

- Show observations once the player can make them. Keep recipes, parent
  recommendations, success odds, progress towards secrets, automatic
  conclusions and lists of unseen traits out of play. No new breeding goals
  or prediction tools. Keep ordinary wings and existing inheritance intact.
- Use `scripts/rules/knowledge.gd` for disclosure. Preserve what existing
  scanners reveal, the difference between unknown and absent, and the timing
  of discoveries. Even after a discovery, leave its cause for players to
  work out. Always disclose danger, costs and irreversible consequences.
- Test two families identical in public facts but different in secret
  ancestry. Until something observable changes, compare cards, pair views,
  Pip, Events, Book, tooltips and any new UI at each relevant scanner tier.
  No extra clue through wording, disabled controls, sorting or portraits.
  Keep test recipes in developer fixtures. Sandbox experiments must never
  teach the campaign anything.
- Keep rules in `scripts/rules/` and content and tuning in `data/`. Use
  fixed seeds and a near-miss case for each discovery. Reopening a panel
  or reloading must never reroll an outcome. Preserve unrelated random
  sequences, existing costs, combat balance and timing. Test save/load at
  the moment each feature matters. For changed save shapes bump `VERSION`
  in `scripts/core/save_game.gd`, drop old saves safely, no migrations.

### 3. Let the city adopt a local hero

Prototype the Night Market first. Keep this optional and separate from
City Confidence. The district celebrates what residents have witnessed.

C1–C4 have shipped, and so has the scripted half of C5.

- [ ] **C5. Playtest the prototype.** Needs people. Run
  `docs/PLAYTEST_NIGHT_MARKET.md` and write the results there. C6 waits for them.
- [ ] **C6. Expand only if the family connection works (C5).** Give Foundry,
  Reservoir and Towers distinct preferences based on witnessed deeds, gifts
  and memorials. Test one district at a time. Prototype a living mascot
  as an optional retirement destination with visits and a Book link.
  Explain breeding and space consequences and preserve the meadow choice.
  If testers only want rewards, revise the Night Market before expanding.

## Finishing each item

- Paths above refer to `scripts/presentation/`, its `ui/` and `kaiju/` folders,
  `data/`, and the capture tours in `tools/`. Use the closest existing tour.
  Extend it when a state is missing. Use disposable saves and fixed seeds.
- For visual work, run `./tools/Capture.ps1 -Tour res://tools/capture_paddock.gd`
  with the relevant tour substituted. The wrapper passes `--size=1920x1080`.
  Inspect the actual 1920x1080 images in `docs/verification/`, replacing the
  existing shots for that state. For motion, inspect the sequence as well.
- Run `tools/parse_all.gd` and relevant `tools/sim_checks.gd` checks headlessly.
  Use `./tools/CheckAll.ps1` for the full parallel suite. Allow over a minute
  (165 checks in 87.6 seconds at `82b82d3`).
  For text changes include `check_data_validates`. Verify warnings, focus and
  dismissal on the affected screen. Commit the completed item with its evidence.
