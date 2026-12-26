# Kaiju Bloodlines polish backlog

Work down each section in order. Each checkbox is one
independently testable change. Move lasting decisions into `GAME_DESIGN.md`
and remove the entry when it ships.

Keep the current game intact. Preserve costs, odds, timing, capacity, combat
outcomes, save data and the order in which the player learns secrets. Keep the
dog bed and bone. City Hall can be funny. A warning about losing a kaiju must
be plain. For suspected problems, reproduce the case first and record what
happened before deciding whether a change is needed.

## Paddock assistant

Give the player a familiar face to turn to each morning. A small portrait
and one short observation replace the stack of event text in the top left.
The assistant names who needs attention, explains what happened and offers
one useful next step. Keep the voice warm and specific. Save jokes for
uneventful days. The player still makes every decision.

- [ ] **Pick one thing worth saying.** Build a read-only briefing from
  `run.news` and current paddock conditions outside the scene tree. Put
  immediate danger first, then losses and returns, care needs, milestones
  and routine gains. Break ties in event order. Use the opening training,
  first job and all-kin hints from `ui/day_heading.gd` when relevant.
  Recheck advice after assignments so posting a guard clears an unguarded
  alert. Test a busy morning, a quiet day and a resolved warning. The same
  state must give the same advice without consuming random numbers.
- [ ] **Meet the assistant on day one.** Give the portrait a readable
  expression for calm, delight and concern. Pair it with a plain sentence
  and an optional action such as **Show Pip** after “Pip was too tired to
  train today. Let’s check on them before tomorrow’s session.” Use the
  actual name and neutral wording in `data/text_ui.json`. Open the existing
  card only for a valid roster member. Keep the day, resources, deadlines
  and raid warning visible independently. Preserve floating gains, opening
  instructions and report controls. Check that the assistant waits for
  replays and transformations to finish and never takes focus on arrival.
- [ ] **Let me catch up.** Open **Today’s events** from the portrait or
  count. Replace “and N more” with access to every entry in today’s news,
  including routine results grouped separately. Keep the original wording
  and order within each group. Allow the briefing to collapse to its button.
  Check long names, more events than fit, an empty day, mouse and keyboard
  access, Escape and focus return. Reopening must neither advance time nor
  dismiss reports. A new day replaces the list. Since news is unsaved,
  rebuild guidance on Continue from current conditions and label an empty
  log “No events recorded since loading” when appropriate.
- [ ] **Teach the assistant through Lab instruments.** Start with free
  care, danger and previously learned facts. Make each existing instrument
  double as an assistant upgrade and preview its benefit in the Lab. Show
  the extra explanation under **Why?** so the headline stays short.
  - **Scales and charts** compare remaining training room across stats
    and suggest a ground where the kaiju can still improve.
  - **Essence meter** explains the current blend and hardening when
    considering another infusion.
  - **Gene scanner** highlights a known carried trait when comparing a
    pair. **Deep scanner** adds the parents’ dormant organs.
  - Check each example before purchase, immediately after and on Continue.
    Use `knowledge.gd` for both the suggestion and its explanation. Changing
    a hidden fact alone must never change the advice. Respect discoveries
    made through play, unknown species and the distinction between unknown
    and absent. Never give inheritance odds or evolution and legend recipes.
    Reuse ownership and prices so no separate purchase or save field is needed.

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
