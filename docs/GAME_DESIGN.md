# Kaiju Bloodlines: game design

## Pitch

A monster collector about raising kaiju and the generations that follow them.
What you raise a kaiju to be shows on its body.

## Status

Raising works: days pass, kaiju train, rampage and rest, grow up, evolve, breed
and hatch, and teams of up to three fight a ladder of rivals. The generator's lab stays on the title screen as an unsaved sandbox.

## Decided

- Evolving gives a kaiju a new body, not decoration. Forms branch, and which
  ones open depends on how it was raised.
- Children inherit what their parents became. A fed element and a form's parts
  are passed on ahead of birth genes, so a line can be founded by raising.
  Children are still born unevolved, on their parents' birth proportions.
- An element fed to a kaiju changes what it is made of: hide, horns and growths.
- Kaiju are never discarded. When a child evolves, its parents' potential
  rises, so one that has peaked can grow again.
- Offspring should be born weak, with higher growth potential than their parents.

## How the generator works

- **Genes** (`data/genes.json`, `scripts/rules/`): six body slots and an
  element, each with a shown and a hidden gene. A hidden gene can return in a
  child (a "throwback"). Body measurements blend between parents. Growth
  potential leans to the better parent, and well-raised parents pass on more.
- **Body** (`scripts/presentation/kaiju/`): `body_plan.gd` turns genes, age and
  training into bones and muscles, `skin_mesher.gd` sculpts one continuous skin
  over them and weights it to the bones, and `hard_parts.gd` seats horns,
  plates, claws and wings on that skin. No model files are used.
- **Upbringing**: Power thickens arms and lengthens claws, Guard adds armour,
  Reflex gives longer legs and fins, Endurance adds bulk.
- **Forms** (`forms` in `data/genes.json`): one trained stat opens a first form
  (Ravager, Bastion, Strider, Colossus), and a second stat opens one of two
  final forms after it. A form sets proportions and some parts, and can add
  arms, legs or heads. Head, hide and other inherited parts carry through.

## Raising

Numbers are in `data/balance.json`; rules in `run.gd` and `kaiju.gd`.

- Each kaiju has one job a day: train a stat or rest.
  Work tires it, tired training gains less, and one too tired rests by itself.
- Each stat has a training ground in the paddock with room for two. Two equals
  there spar: both gain more and tire more. Beside one that has evolved
  further, the other learns and gains more still.
- Any day, up to three can go on a rampage in one of three city districts
  instead (`data/rampages.json`, `rampage.gd`). Grounds are directed training
  and rampages undirected: they give more growth, but only part of it in the
  district's stat, and it only fills free room. They tire far more, bring home
  the district's essence, and each kaiju is back at its place the next day.
- Kaiju grow up in about ten days and train faster while young. Each loves one
  stat and dislikes another.
- A form holds only so much training. At that peak, new training replaces old,
  so a plan can always change. Evolving makes room for more.
- Evolving is not the player's to press, and the game never says what it takes.
  Each night a grown kaiju trained enough for a form has a 5% chance
  (`evolve_chance`) to take it, or one of them at random if several are open.
- Three essence of one element feed it to a kaiju. Rampages and
  won fights bring essence home.
- Two rested adults lay an egg that hatches in three days. Parent and child
  cannot breed. Eggs lie in a nest at the front of the paddock in the colours
  of the kaiju inside, rocking on their last day, and hatchlings walk out of it.
  Breeding starts from the bar (choose both parents) or a kaiju's own card.
- The paddock is the home view and the interface: dragging a kaiju to a place
  gives it that job, and clicking it opens a card with everything else. Tired
  kaiju are sent to a giant bed in the middle, which has room for all. A rested kaiju with no job is flagged as idle.
- Wild kaiju never join by themselves. One sometimes follows a rampage home and
  waits three days for the player to welcome it or send it away.

## Fighting

Numbers and form abilities are in `data/fights.json`; rules in `battle.gd`
(one battle), `rivals.gd` (the ladder) and `run.gd` (cost and reward).

- A battle is several fights at once, as many as the smaller team has kaiju.
  Extras double up: 3 against 1 is one 3-1, 3 against 2 is a 2-1 and a 1-1, and
  3 against 3 is three duels. The player chooses who meets whom.
- Whoever wins a fight joins the one where its side is doing worst, wounds and
  all. This holds for both sides, so numbers help, and one strong kaiju can
  make up for weak ones.
- Power is damage, Guard cuts it, Reflex strikes sooner and dodges, Endurance
  is health. Each element is strong against two others and weak to two.
- Every form has one ability, and a final form keeps its first form's too.
- Fighting tires a kaiju and does not use up the day. Losing costs only that.
  Winning earns essence of the first rival's element, and one point of
  potential in every stat for each fighter.
- Rivals follow from the game's seed and the rank, so a lost challenge can be
  prepared for. They grow without end.
- A battle is settled and saved the moment it starts. The screen plays its log
  back, so skipping or leaving cannot change it.

## Open questions

- Are the kaiju interesting and varied enough to collect?
- Forms and elements change how a kaiju fights. Should single body parts too?
