# Kaiju Bloodlines: game design

## Pitch

A monster collector about raising kaiju and the generations that follow them.
What you raise a kaiju to be shows on its body.

## Status

Only the kaiju generator exists: a lab for judging whether generated 3D kaiju
are interesting enough to build the game on. There is no training over time,
fighting, economy or roster yet, and the sliders stand in for raising.

## Decided

- Evolving gives a kaiju a new body, not decoration. Forms branch, and which
  ones open depends on how it was raised.
- Children inherit what their parents became. A fed element and a form's parts
  are passed on ahead of birth genes, so a line can be founded by raising.
  Children are still born unevolved, on their parents' birth proportions.
- An element fed to a kaiju changes what it is made of: hide, horns and growths.
- Kaiju are never discarded. One that has peaked may break through later.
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

## Open questions

- Are the kaiju interesting and varied enough to collect?
- What makes a peaked kaiju break through later? One idea: a descendant's success.
- Do body parts change how a kaiju fights, or only how it looks?
