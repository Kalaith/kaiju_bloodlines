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

Work on one item at a time. After the check runner, take G4, U1, U2,
G5a, G5b, G5c and G5d in that order, then U3 and U4. Each G5 batch
must work in ordinary play and meet the shared G5 checks below.

- G5a adds a second inherited back variation with a distinct silhouette.
  Check that it can skip a generation and that ordinary wings still look right.
- G5b adds two more variations, including one outside the back slot.
  Show a second distinct silhouette and check two variations on one animal.
- G5c adds two more, including a third silhouette and a cross between a
  Foundry adaptation and inherited anatomy. Check the same anatomy without
  the adaptation.
- G5d adds the final two and compares all eight across matched and unrelated
  lines, including rare forms and legends.

## Checks take over a minute

- [ ] `tools/sim_checks.gd` run whole does not finish in 52 seconds (30 December
  2026, with other checks running beside it). `checks_fights.gd` alone passes that
  too: its four `check_no_form_rules_teams_*` scenarios take 17 to 18 seconds
  each. Every scenario passes. Until there is a parallel runner like
  hullsong's `tools/CheckAll.ps1`, run it by `--module=`, and those four by
  `--only=`, side by side.

## Breeding and discovery

The player supplies the question, chooses the parents and decides what to
try next. Let a surprising hatch lead to another experiment. These five
sections are in priority order. G1–G3 and B1–B2 shipped together.
Continue with G4, U1–U2, G5 and U3–U4, then the remaining tasks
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

### 1. Discover traits only breeding can produce

- [ ] **G4. Test inheritance across generations (G1–G3).** Let a combination
  go unexpressed and recur through descendants. Record which underlying
  traits actually passed on. Test a three-generation return, loss of the
  required ancestry, a meadow parent and a branch that never expresses it.
  A secret combination must not identify a carrier in advance.
- [ ] **G5. Expand to eight interactions total (G4, U2 for acquired traits).**
  Include three unmistakable silhouette changes, two that can skip a
  generation and one combining an acquired trait with inherited anatomy.
  Ship in small batches with a positive and negative fixture per result.
  Check overlapping rules, rare forms and legends. Compare matched and
  unrelated families across seeds to verify that repeating a promising
  cross is worthwhile and successful offspring are never guaranteed.

### 2. Let upbringing echo through descendants

- [ ] **U1. Compare two upbringings.** Use existing `life.gd` records and
  `growth.gd` calls for one Foundry adaptation, such as broad digging claws.
  Combine inherited suitability with experience. Compare identical starting
  kaiju raised at the Foundry and elsewhere, plus an unsuitable frequent
  worker. Verify different opportunities without a guaranteed unlock on a
  particular visit or a new visible meter.
- [ ] **U2. Pass the adaptation on (U1, G1).** Use `kaiju.gd` heritage and
  `genome.gd` origins. Hatch a descendant that expresses the adaptation
  without visiting the Foundry. Check a sibling that misses it, acquisition
  after an egg was laid, and inheritance after the parent changes form.
  The egg retains the inheritance it had when laid.
- [ ] **U3. Broaden to six adaptations total (U2).** Cover demolition,
  Watch, wilderness survival and quiet lives at facilities. Include at
  least two purely visual outcomes. Reuse existing activities and body
  parts before adding new ones. Capture each result and check that ordinary
  growths, organs and powers still occur without extra stacking.
- [ ] **U4. Check competing lifestyles (U3).** Run matched families with
  different routines across fixed seeds. Record occurrence and transmission
  by generation in test output. Verify multiple viable routines, that no
  routine produces everything and that unadapted lines can still defend
  the city. Keep precise conditions out of Pip and the Book.

### 3. Let the city adopt a local hero

Prototype the Night Market first. Keep this optional and separate from
City Confidence. The district celebrates what residents have witnessed.

- [ ] **C1. Choose a Night Market favourite.** Count completed visits by
  individual ID using `life.gd` and `city_hall.gd`. Start with three visits
  in data. Test a weak regular beating a powerful newcomer, a cancelled
  assignment, shared crews, a tie and a rename. Persist one favourite
  without adding a popularity bar or disclosing the selection rule.
- [ ] **C2. Make adoption visible (C1).** Give the favourite a one-time
  personalised gift from the traders and put its likeness on a district
  banner in `kaiju/skyline.gd`. Check focus, reload and visibility alongside
  district damage, the existing billboard and boss omens. No repeated gift.
- [ ] **C3. Offer a festival (C2).** Let the player spend one working day
  with the traders or decline freely. Show the time cost, scheduling
  conflicts and Watch consequences before acceptance. Give a small local
  keepsake and a visible celebration. Verify no double assignment, lost
  guard without warning, repeat payout or penalty for declining.
- [ ] **C4. Remember the family (C2).** Acknowledge a first offspring and
  commemorate a retired or fallen favourite. Recognise a later descendant
  by a visible resemblance and already known lineage. Test a lookalike
  stranger, concealed ancestry, a renamed descendant and a new favourite
  alongside the old memorial. Never reveal an unknown wild relative.
- [ ] **C5. Evaluate the prototype (C3–C4).** Extend `capture_city_hall.gd`
  through adoption, invitation, departure and descendant return. Verify
  that ignoring it leaves ordinary play intact. Prepare a short unprompted
  playtest measuring favourite recall, voluntary attendance and whether anyone
  returns with family. Keep human observations separate from scripted checks.
  Continue independent Book and wilds tasks while awaiting feedback on C6.
- [ ] **C6. Expand only if the family connection works (C5).** Give Foundry,
  Reservoir and Towers distinct preferences based on witnessed deeds, gifts
  and memorials. Test one district at a time. Prototype a living mascot
  as an optional retirement destination with visits and a Book link.
  Explain breeding and space consequences and preserve the meadow choice.
  If testers only want rewards, revise the Night Market before expanding.

### 4. Investigate families in the bloodline book

- [ ] **B3. Preserve past appearances (B1).** Save compact appearance data
  at birth, adulthood, major evolutions and departure. Rebuild only the
  selected views on demand. Compare before and after a change, reload and
  retirement. A later discovery must not redraw a younger body with parts
  it had yet to develop. Check save size on a long family tree.
- [ ] **B4. Let players keep their own theories.** Add editable plain-text
  notes for an individual, house and unordered pair of known parents.
  Use stable IDs. Test rename, reversed pairing, cancellation, clearing,
  long text, reload and archived relatives. Keep notes distinct from game
  facts. Never validate a theory or use it to influence offspring.

### 5. Discover wild populations and recover lost bloodlines

- [ ] **W1. Offer two destinations.** Extend `wilds.gd` and `data/wilds.json`
  with the Glass Coast and Sunken Forest. Describe tracks or shed skins,
  leaving genetics unexplained. Keep the five-day trip, actual risk,
  confirmation, occupied place and stay-home limits. Test cancellation,
  concurrent trips and reload with one traveller in each region.
- [ ] **W2. Give each region a population (W1).** Generate related local
  founders on demand from the run seed and region, each with a distinct
  tendency and variation within the population. Test repeatability,
  differences across seeds and overlap between regions. Keep breeding-only
  discoveries out of random generation and preserve store stock.
- [ ] **W3. Bring home an unknown egg (W2).** Occasionally let a survivor
  offer a found egg in the return report. Resolve capacity explicitly
  before accepting. Handle two returns competing for the last place,
  refusal, death, a full paddock and reload without duplication or loss
  of existing eggs. Keep normal expedition growth and use the normal nest.
  Verify unknown parents stay unknown and the hatchling can breed as an adult.
- [ ] **W4. Let one exile found a wild branch (W2).** Use `leaving.gd`,
  `raid.gd` and recorded heritage to seed descendants without simulating a
  whole wilderness each night. Preserve the exile's named raid, growth,
  defeat and rewards. Test one branch across multiple expeditions and
  ensure it cannot duplicate a living individual or resurrect a dead exile.
- [ ] **W5. Recover a lost line (W3–W4, B2).** Let a found egg descend from
  the exile. Enforce real kinship restrictions even before origins are
  known. Use a safe generic block reason when needed. Let the player notice
  resemblance first and establish ancestry later through witnessed evidence.
  Test an unrelated lookalike and a true return. Keep Book, house extinction
  history, scanners and city recognition consistent before and after proof.
- [ ] **W6. Check the whole loop (W5, C4).** Follow a family from exile
  through a wild hatch, rediscovery, breeding and district recognition.
  Repeat with no expeditions and confirm the ordinary breeding loop and
  campaign remain viable. Extend `capture_wilds.gd` and `capture_book.gd`
  for hidden and confirmed origins. Check both via Continue.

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
