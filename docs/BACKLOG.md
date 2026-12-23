# Kaiju Bloodlines: backlog

What to build next, in order within each part. Take an item, build it, move what
was decided into `GAME_DESIGN.md` and delete it here. Numbers are first guesses
to tune in `data/`.

**Suggested order:** F1 and F2 (small, and they give each day a purpose), P1 to P4 (one kaiju earns fire breath, passes it on, and it
is seen in a fight), then G1 to G4, then the rest as it appeals. P1 to P3 only
make sense together: a breath nobody can see is just a number.

## Funding and lab upgrades

**The idea.** The lab is funded by the people who rebuild the city, and they need
something to rebuild. So rampages earn money, and money buys equipment that
helps with raising.

### F1. Rampages earn funding
- Each kaiju sent on a rampage earns funding, paid with the next morning's report
  and shown beside the essence. Only the city pays; fights and raids do not.
- **Districts trade off.** Rampages already give growth and essence, so money on
  top could make them better than training. Each district in `rampages.json` gets
  its own pay: Glass Towers pays well and gives less growth, the Foundry pays
  little and gives more. The offer shows the pay before anyone is sent.
- An evolved kaiju earns somewhat more, by how many forms and realms it has. Never
  by its strength, which has no limit and would make every price meaningless.
- The report carries the joke: a thank-you from the rebuilders, with what was
  flattened.
- Changes the save, so raise `VERSION`.

### F2. One upgrade for each training ground
- Training on an upgraded ground tires a kaiju **half as much** (26 to 13), so it
  can train about seven days in a row rather than three, or keep enough energy
  for a rampage or a fight. Nothing about a kaiju's limits changes, so breeding
  matters as much as before.
- One each, the same effect for all four:

| Ground | Upgrade |
|---|---|
| Power | Hydraulic press |
| Guard | Impact cannon |
| Reflex | Laser grid |
| Endurance | Pressure tank |

- By the present rules that means about 40% fewer rest days, and a first form's
  training in about 7 days rather than 9. Over a long time it is only about 8%
  more training, because more of it is done tired. So its real worth is the
  energy left over, for rampages and fights. A smaller cut would barely be felt.
- The extra tiredness of sparring stays as it is, so sparring keeps its price.
- Bought by clicking the ground, which says what it does and costs. The machine
  then stands there, homely rather than clinical: a bit battered, hand-painted.
- Aim for the first after three or four outings and all four by about day 20 to
  25, so which comes first is a choice that leans the paddock to certain forms.
- *Done when* a check shows the longer training runs, and a simulated player
  reaches those days.

### F3. More to buy, later
- Second tiers that each do something different, such as room for a third kaiju
  or better teaching. Then a softer bed, a warmer nest, paddock places and
  defences for the watch. Nothing has a last level, so tiers live in `data/`.

## Powers and elemental evolutions

**The idea.** Today a form depends only on trained stats, so a Fire Hydra and an
Ice Hydra differ in colour and match-ups. Elemental forms are open only to a
kaiju of the right element, and each founds a *power*, such as breath. A power
is a gene of its own, and **takes the element of whoever has it**:

> A Fire Ravager becomes a Drake and gains fire breath. Bred with a Poison
> kaiju, its child may inherit the breath from one parent and Poison from the
> other: poison breath, which neither parent had.

So 7 powers and 7 element effects make 49 combinations, and more with the 21
compounds, without writing each one.

### P1. Powers in battle
- A fighter with a power uses it instead of a normal blow every few turns.
  `battle.gd` has only passive traits now, so this is a new kind of action and
  new log entries for the fight screen to play.
- The **power** decides who is hit and how; the **element** decides what is left
  behind. A compound leaves both its elements' effects, each at half strength.
- Start with Breath (hits every enemy in the fight) and two effects, fire and
  poison. The other effects follow in P5.
- It grows with the strength of its element (`Attune.strength`), so absorbing
  essence is how a breath is upgraded.
- *Done when* fire and poison breath give visibly different fights, and the
  battle checks show a power helping without deciding every fight.

### P2. Drake, the first elemental form
- A form in `genes.json` can name an `element`. It opens only while that element
  shows on the body (`Kaiju.manifest`: it turned into it, or holds enough of its
  own). Compounds count if either half is the right one.
- Drake: Fire, after Ravager, Power and Endurance. No form follows Ravager
  with that pair now.
- It is a final form beside the others, not a third step: `train.capacity` and
  the realms both assume two steps.
- **If an elemental form is open, it is always taken.** Forms are picked at
  random from those open, and a rare one should not lose to a common one.
- A Drake that later turns to ice stays a Drake and breathes ice.
- The game still never says what it takes. A kaiju close to it gets a vague line
  on its card, as with realms.
- *Also touches:* exiles and rivals pick forms by their own code and must respect the
  element; every form needs a trait in `fights.json`; the lab's "Final forms"
  page says there are eight.

### P3. Powers are inherited
- A `power` gene slot, shown and hidden like horns. All wild kaiju have "none".
  An elemental form puts its power first in `heritage()`, as forms do with parts.
- **Mutation must not pick from this slot.** It draws from every part at 6%, so
  powers would appear from nowhere and founding a line would mean nothing.
- The power is asleep until the child is grown, then works at reduced strength.
  Its own elemental evolution brings it to full.
- By the present odds, a Drake and a pure Poison kaiju give a child that shows
  breath about 1 time in 3 and carries it hidden about as often, and shows
  poison breath about 1 time in 6. Two breathing parents: about 2 in 3.
- The genes page shows the power and where it came from. The first of each
  power in each element is a First.
- Changes the save, so raise `VERSION`.
- *Done when* a check breeds many pairs and finds those odds, and a grandchild
  can bring back a hidden breath.

### P4. Powers show, on the body and in the fight
- On the body: a glowing throat and vents for breath, in its element's colours,
  smaller on a child that only inherited it. You should be able to spot a
  breather in the paddock.
- In the fight: it rears back, the mouth opens (the roar already does this), and
  a cone of flame or gas crosses to the enemies. All heads of a Hydra breathe.
- Burning and poisoned kaiju look it until it ends.

### P5. A form and a power for every element
Each has a first form it follows, a body of its own and one power. No
existing final form follows the same first form with the same pair. Names and pairs are open to change.

| Form | Element | After, and trains | Power it founds | What its element leaves behind |
|---|---|---|---|---|
| Drake | Fire | Ravager, Power + Endurance | **Breath:** hits everyone in the fight | Burning: strong damage for a short time |
| Leviathan | Water | Colossus, Endurance + Guard | **Wave:** pushes enemies back, delaying their next blow | Soaked: strikes less often |
| Thunderbird | Electric | Strider, Reflex + Endurance | **Bolt:** leaps on to a second enemy, even in another fight | Shocked: may lose a turn |
| Greatwood | Nature | Bastion, Guard + Reflex | **Roots:** holds an enemy and heals allies | Drained: some damage returns as health |
| Frostmaw | Ice | Bastion, Guard + Reflex | **Armour:** a shell that takes the next blows and bursts | Brittle: guard counts for less |
| Maw | Void | Ravager, Power + Endurance | **Pull:** drags in an enemy from another fight | Faded: hits weaker |
| Basilisk | Poison | Strider, Reflex + Endurance | **Spit:** one enemy, hard, ignoring guard | Poisoned: weak damage that stacks and lasts |

Build one at a time, each with its body, effect and a side-by-side capture.

### P6. Upgrades that fit the kaiju
- Realm gifts are 11 small bonuses picked blindly. Make some specific: only for
  an element, form or power, and likelier than the plain ones when they fit.
- For powers: Twin Breath (breathes twice), Lingering (effects last longer),
  Deep Lungs (used sooner), Backdraft (breath hits burning enemies harder).
- For forms: Hydra grows another head, Wyvern strikes from above first, Fortress
  shields allies in the next fight too.

### P7. Compound forms
- A few hidden forms for compounds only, needing a power as well: a Plasma kaiju
  with breath becoming a Star Drake, say. The long-term goals of a bloodline.
- Three or four good ones, not all 21.

### P8. Body parts matter in a fight
- Answers an open question in the design. Small and readable: a club may stun,
  a shell blunts the first blow, scythes hit harder on wounded enemies.
- After powers, so that fights are not changed twice at once.

## Graphics pass

From the captures in `docs/verification/`. The kaiju are the best-looking thing
in the game; the world around them lets them down.

### G1. Light and colour
- Pink haze tints everything: ground, city and sky are one colour, and red and
  purple kaiju sink into it. Cooler, darker surroundings and a warm light on the
  paddock would make the kaiju stand out.
- Keep the haze for the distance. Try mornings and evenings that differ.
- *Compare:* `realms_side_by_side.png` before and after.

### G2. Paddock ground
- It stays a homely paddock: wooden fence, dog bed and bone, with lab machines
  standing among them (F2).
- The training grounds are flat, single-colour shapes. Give them surfaces: grass
  with tufts, packed dirt and rubble, track, bubbling mud, trampled edges.
- Footprints and dust where heavy kaiju walk.

### G3. A city worth destroying
- Every building is the same box with the same windows, in even rows. Add a few
  shapes, roofs, streets with cars and lights, and one landmark for each district.
- Fights happen in a district rather than an empty square, and buildings near a
  fight break. A rampage leaves smoke over its district the next morning.

### G4. Attacks with weight
- Every kaiju attacks with the same one-second lunge and every hit is the same
  puff of balls. Give claws, fists, scythes, pincers, tail and bite their own
  motion, and each element its own impact.
- A moment's freeze and camera shake on strong hits; a real fall, with dust.
- Bodies sink into each other when they meet (`fight_three_early.png`).

### G5. Better bodies
- Legs of thin forms are plain tubes; they need knees, heels and thighs
  (`finals.png`: Wyvern, Reaper).
- Wings are flat sheets with a hard neon edge; give them folds, thickness and
  the element's own pattern.
- Juggernaut's head is lost in its shoulders.
- Eyes: lids and blinking, and a look that suits the head.

### G6. Evolving is an event
- Evolving, turning and breaking through happen overnight and are read as a line
  of text. Show it the next morning: camera close, light through the skin, the
  old body giving way to the new, a roar. Can be skipped.
- Hatching gets a smaller version.

### G7. Screens
- **Bug:** "Look closer" at a kaiju on the bed shows the side of the bed
  (`paddock_close.png`). Hide what stands in the way or raise the camera.
- Labels cover kaiju and each other ("City gate" and "Power" in
  `rampage_report.png`). Move them out of the way, and use a small icon for idle.
- The title screen has no kaiju on it. Show one from the player's own paddock.
- Icons for elements, stats and powers in place of lists of words.
- While watching a fight, the bottom bar is empty. Show each kaiju's power
  filling up there.

## Beyond that

- **Sound.** The game has none, only a volume setting. Roars pitched by size and
  element, steps, hits, breath, a quiet paddock theme. The toolkit has a synth
  and players in `addons/hatchery/audio`. Probably the most felt for its cost.
- **The bloodline book.** Family tree with portraits, every form, element and
  power found so far, and blanks for the rest. Gives the Firsts a home.
- **Planning a pair.** The breeding page shows what each parent may pass on,
  including hidden genes already seen in the family, without giving odds.
- **Named rivals.** Now and then a rival with its own look, a power the player
  has not seen, and a line about it. Shows what is possible without explaining.
- **Kaiju with character.** Playing, sulking, sleeping against a parent. Makes
  losing a guard hurt.

## To decide

- Is one shown power per kaiju right? One slot makes Breath or Spit a real
  choice when breeding; two would make for wilder late generations.
- Should a sleeping power be visible before the child grows up, or a surprise?
- Is 1 in 6 for poison breath right, with an egg every few days and ten places?
