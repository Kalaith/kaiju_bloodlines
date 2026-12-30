# Kaiju Bloodlines: the city defence campaign

City Hall needs the lab to stop the **World Eater on day 200**. The player
knows the deadline from the start. Lab upgrades buy time to train, recover
and raise replacements. No purchase, particular evolution or legend is
required to win. The test is whether the kaiju on Watch can hold the city.

## The approaching threat

For ordinary raids use the higher of the existing victory-based level and a
minimum level set by the calendar. A loss leaves rank alone while the calendar
keeps moving. Lock the attackers when announced so the forecast stays honest.
Neither the strongest kaiju nor Lab spending sets enemy strength.

| Days | Threat | What the player has time to prepare |
|---|---|---|
| 1–30 | Wild kaiju | Establish the paddock and train the first guards |
| 31–60 | Evolved packs | Raise defenders with different strengths |
| 61–100 | Apex predators | Breed and train replacements |
| 101–150 | Ancient kaiju | Pursue realm breakthroughs |
| 151–200 | Cataclysm | Prepare a team for the World Eater |
| 201 onward | Continuing escalation | Raise the next generation between attacks |

These bands are initial tuning targets. Keep the first raid on day 18 and
leave quiet stretches for raising. Keep the threat curve and boss profiles in
`data/`. Test the curve against both a Lab rush and a lab that trains throughout.

## Named bosses

Rules in `boss.gd`, content in `data/bosses.json`, growths in `kaiju/boss_parts.gd`.

- A named boss attacks on every night that is a multiple of 50: Old Smokestack,
  Whiteout, the Conductor, then the World Eater from day 200 until it is beaten.
  Who comes and how strong follows only from the night, so it never changes.
- The boss takes the place of a raid due that night or later. A due exile waits
  and the next raid is planned from the boss night. One battle a night at most.
  Bosses leave raid rank alone. Casualties, plunder and damage work as in a raid.
- Each has a body, a way to fight and a weakness of its own. No rare form is
  needed: `checks_bosses.gd` beats each with two unlike teams of ordinary forms.

| Boss | Night | How it fights | Weakness |
|---|---|---|---|
| Old Smokestack | 50 | resists most elements | Water and Void |
| Whiteout | 100 | crushing first blows | tires, so outlast it |
| The Conductor | 150 | brings two players | open when two face it: a sturdy guard first, the others join |
| World Eater | 200 | strikes every guard, heals when one falls | keep everyone standing; splits below half health |

- Bosses are tuned against `tools/checks/checks_realms.gd`, a trainer who never stops:
  the best three it has win about half the time, more with the right teams.
  Old Smokestack is gentler, as the first: such a lab wins about nine in ten, and three
  evolved guards of strength 150 without a matchup win about two in three.

- The World Eater's day stands in the heading from the first day; its button tells
  what is known. A boss is sighted 15 days ahead: Pip says so, and a second button
  counts down and opens its picture, danger, weakness, strength and how the present
  Watch would fare (`ui/boss_panel.gd`). Both stay with the briefing folded.
- The city shows it too (`boss.nearing`, `kaiju/omens.gd`), beside the landmarks and never
  over one, so that a raid's damage stays in sight. Ten days ahead the boss's own sign
  appears: a walking chimney, a snow cloud, humming masts, a standing wave, a ring of
  leaves. The World Eater's dome is bigger every day. At five days helicopters and trucks
  patrol, at two traffic thins and red lamps blink, and on the night searchlights sweep, a
  siren sounds and everyone awake keeps looking that way. After a win the lamps are green
  for a day. An ordinary raid in between changes none of it.
- An ordinary raid in sight is warned of beside it. Matchups appear when an attack is
  as close as any raid would be.
- Losing never ends the game. After a loss to the World Eater another try can be
  asked for 25 days later. It is offered 15 days before, once, costs nothing to turn
  down, and its strength never changes. An accepted night is a boss night in full.
- Beating it the first time wins the campaign. When the morning's reports are read, a
  summary of the bloodline is shown once (`campaign.gd`, `ui/campaign_end.gd`).
- After that the paddock goes on. The next night in 50 brings the Undertow, Red Harvest
  and the Long Winter in turn, with half again as much might each time.
- `campaign_*` and `boss_*` captures come from `capture_campaign.gd` and `capture_bosses.gd`.

## How ways to play compare

`tools/compare_strategies.gd`, ten fixed seeds to day 250, bots that pick no matchups:
(Measured before Old Smokestack was weakened, so night 50 is now won more often.)

| Way | Spent | Raids lost | Fallen | Bosses 50/100/150/200/250 | Best realm |
|---|---:|---:|---:|---|---:|
| Trains all the time | 0 | 0.4 | 2 | 4, 6, 7, 4, 10 of 10 | 5 |
| Trains and works | 5250 | 0.3 | 1 | 5, 7, 9, 10, 10 | 7 |
| Works and shops, never trains | 2900 | 24 | 11 | none | 0 |
| The same until day 100, then trains | 3200 | 20 | 9 | 0, 0, 0, 0, 2 | 4 |
| Trains and works, zero confidence and its best lost on day 120 | 5450 | 0.2 | 1 | 5, 7, 10, 10, 10 | 7 |

Funds without training buy nothing that holds the city. A lab that starts training
late is behind the raids for a long time, but all ten beat the World Eater by day 400.
