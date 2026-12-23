# Kaiju Bloodlines: backlog

What to build next, in order within each part. Take an item, build it, move what
was decided into `GAME_DESIGN.md` and delete it here. Numbers are first guesses
to tune in `data/`.

**Suggested order:** H4 (tiny), F1 and F2 (small, and they give each day a
purpose), F4, P1 to P4 (one kaiju earns fire breath, passes it on, and it
is seen in a fight), then G1 to G4. After that B1, H1, B2, B3, H2, H3, L1, L2:
bodies and memory first, as legends are made of both. The rest as it appeals. P1 to P3 only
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
  defences for the watch.
- Nothing has a last level, so tiers live in `data/`.

### F4. Little is known at first
- A new game shows little, and knowing more is something to earn. Now a kaiju's
  card and genes page give away nearly everything on the first day.
- **Always shown:** name, species, age, what it can do now, tiredness, wounds, and
  why something is not allowed. Also the risk of dying on watch: a kaiju must
  never be lost to something the player was not told.
- **Learned by playing, for free:** which training it loves or dislikes, once it has
  tried it; what a form's ability does, once seen in a fight; a hidden gene, once
  it has shown in a child.
- **Bought for the lab,** each machine for every kaiju from then on:

| Machine | Shows | Before that |
|---|---|---|
| Scales and charts | growth potential in numbers | "promising", "ordinary" |
| Essence meter | the exact blend | the main element, and "something else stirs in it" |
| Gene scanner | hidden genes | "not known yet" |
| Gene scanner, second tier | sleeping powers and organs | "not known yet" |
| Gene scanner, third tier | who carries a species gene (L2) | "something unknown" |

- What it takes to evolve or become a legend is **never** for sale. That stays
  secret for good.
- What is known of a kaiju is part of the save, so raise `VERSION`. The lab on the
  title screen goes on showing everything.
- Comes after F1 and F2, as it needs money to spend. Until then nothing is
  hidden, or there would be no way to find it out.
- *Done when* a new player's first card fits in a few lines, and each machine
  visibly adds to it.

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
- An `organ` gene slot, shown and hidden like horns, holds the power (B2 adds
  organs that are not powers). All wild kaiju have "none".
  An elemental form puts its power first in `heritage()`, as forms do with parts.
- **Mutation must not pick from this slot.** It draws from every part at 6%, so
  powers would appear from nowhere and founding a line would mean nothing.
- The power is asleep until the child is grown, then works at reduced strength.
  Its own elemental evolution brings it to full.
- By the present odds, a Drake and a pure Poison kaiju give a child that shows
  breath about 1 time in 3 and carries it hidden about as often, and shows
  poison breath about 1 time in 6, which is what we want. Two breathing parents: about 2 in 3.
- **A sleeping power is a surprise.** Until the child is grown, neither its body
  nor its genes page gives it away; the page says "not known yet". A lab
  upgrade can change that (F4). Once grown, the page shows the power and where it
  came from. The first of each
  power in each element is a First.
- Changes the save, so raise `VERSION`.
- *Done when* a check breeds many pairs and finds those odds, and a grandchild
  can bring back a hidden breath.

### P4. Powers show, on the body and in the fight
- On the body: a glowing throat and vents for breath, in its element's colours,
  smaller on one that only inherited it, and not there at all before it is grown. You should be able to spot a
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

## Bodies that adapt

**The idea.** Wings, armour, extra limbs, organs and senses grow from how a kaiju
lives, can be seen, and matter. Half of this exists: horns, arms, back and tail
have 19 parts between them, passed on and changed by forms and realms, and forms
can add arms and heads. But no part does anything, and a realm picks its new
part blindly.

### B1. Every part does something
- Each part gets a small effect and, where it is strong, a price. `battle.gd`
  already adds up traits from forms and gifts; parts become a third source, in
  the same words, so most of this is data.
- First move "which part does it have now" out of `body_plan.gd`, where only the
  drawing can see it, into `kaiju.gd`, so what is drawn and what fights agree.
- Rivals and raiders get this too, so the ladder needs a fresh look.
- First guesses:

| Part | In a fight | Elsewhere |
|---|---|---|
| Wings | dodges more, less health | tires less on rampages |
| Plates, shell | takes less damage, strikes less often | |
| Spikes | returns some damage | |
| Crystals | its power comes sooner | |
| Sail | | heals and rests faster |
| Fists, claws, pincers, scythes | ignore guard, strike twice, hit harder, finish the wounded | |
| Club, spiked, blade, whip | one small effect each | |

- Wings and plates share the back, so a kaiju has one or the other. That is a
  good choice to have to make, and it keeps bodies readable.
- *Done when* no part wins clearly more than the rest between equal kaiju.

### B2. Limbs, organs and senses
Three new gene slots, inherited like horns. "None" is what wild kaiju have, and
as with powers, mutation may not hand these out freely.

- **Limbs:** second arms or extra heads. The bodies can already be built, but
  come only from a form or a realm and are **not inherited** now. More arms
  strike again; more heads are harder to surprise. A form that has them by nature
  (Asura, Hydra) does not count them twice.
- **Organs:** the powers of P1 to P5, and quiet ones that use the same slot.
  *Second heart:* slowly heals in a fight and overnight, seen as a pulsing chest.
  *Ember gland:* essence absorbed counts for more.
- **Two organs are possible, but earned.** The hidden organ gene sleeps at first.
  After its first evolution, a hard life or a new realm may wake it, and both then
  work: breath and a second heart, say, or two hearts for twice the healing. The
  price is that powers come a little slower. A child still gets one gene from each
  parent, so a good pair of organs has to be bred for and then woken.
- **Organs can open evolutions.** Besides an `element` (P2), a form can name the
  organs it needs, awake: one that takes a second heart, or a rarer one that takes
  two hearts or breath and a heart together. The first to build is the *Titan*,
  after Colossus, for a kaiju with two hearts: huge, and it survives, once a fight,
  a blow that would bring it down. As with elements, such a form is always taken
  when it is open.
- **Senses:** *Third eye:* ignores dodging. *Antennae:* on watch, raids are seen
  sooner. *Heat pits:* finds more essence and wild kaiju on rampages. All new to
  draw, on five kinds of head.
- Extra legs need a new way of walking. Leave them out until the rest works.

### B3. Parts grow from living
- One night a grown kaiju may grow a part that answers how it has lived. Once
  before it evolves and once in each form, so it stays an event.
- What calls for what, from its life record (H1): struck often, armour; brought
  down and lived, a second heart; much Reflex training and rampages, wings; long
  on watch, antennae or a third eye; many enemies at once, more limbs.
- In a realm, the new part is then picked this way too, not blindly. Realm changes
  follow from the birth seed and are not saved now; these would have to be.
- A part it grew is passed on ahead of its birth genes, like a form's.
- A later form may replace it. Never fill a slot its present form just filled.
- **Watch out:** `Genome._origin` knows at most three genes in a slot (acquired,
  shown, hidden) and fails with four. Pass on one acquired part a slot, as now.
- The morning says what grew and hints at why: "Hardened by many blows, Vulnak has
  grown a shell." This is not a secret like evolving, since it has happened.

## The bloodline remembered

### H1. Life records
The base for B3, legends and the book, so it comes before them.

- Each kaiju counts what it lived through: days on each ground and on watch,
  rampages by district, fights and raids won, times brought down, blows taken,
  children. In its own file, as `run.gd` is at 648 lines of 800.
- Everyone ever born gets a page that outlives it. Now a kaiju that leaves keeps
  only name, day and how it went (`run.gone`), and **its parents are forgotten**,
  so no tree can reach past the living. Keep parents, genes, final body, record.
- About 1.5 KB each in the save, so 500 ancestors is under 1 MB. Check the time
  to save in a browser, as the whole file is written each time.
- Genes note where the *shown* gene came from, not the hidden one. Note both, or a
  mutation cannot be followed through the generations.

### H2. The bloodline book
- **Family tree:** one kaiju in the middle, up to four generations of ancestors
  above and its children below; click anyone to go to them. Not everybody at once:
  everyone breeds with everyone, and one big tree is a knot within ten
  generations.
- **Houses:** each wild kaiju that joined founds one. A house is as alive as the
  share of its blood in those living, and **extinct** when none is left. The book
  keeps its page, with when it ended and who was last. Exiles still count: a
  house can live on in the wild.
- **Mutations** carry the name of whoever had them first, "Vulnak's antlers", and
  the book shows who has them now. Needs both origins from H1.
- **Achievements:** Firsts get a home here, with blanks for what is unfound. A kaiju
  can earn a title from its record, such as "Six Raids", shown by its name.
- Start with names, colours and element icons. Portraits later: each body must be
  sculpted again, which is slow in a browser, so make them one by one and keep
  them as pictures.
- A new screen in its own file; `play_screen.gd` has little room left.

### H3. Retired kaiju as prized breeders
- A retiring kaiju can move to a **meadow** behind the paddock. It takes none of
  the ten places, and does nothing but breed. The bloodline gains from its
  retirement as now.
- Prized for its life, not only its genes: a child gains a little potential for
  each great deed of a breeder parent.
- **It must not stop the generations.** Three places in the meadow, a rest of some
  days between eggs, and five eggs each. Then it lives out its days in the book.
  Children outgrow their elders anyway, so an old breeder fades by itself.
- Keeps an endangered house alive, which gives extinction some weight.
- *Also touches:* code that looks up a parent in the paddock only, such as its
  potential rising when a child evolves; eggs still need a place there.

### H4. Who may breed
- Parent and child may not, as now. **Siblings may not either**, which is new.
  Cousins and anyone further apart may, at no price. A small change to
  `breeding_block` that needs nothing else here, so it can be done any time.
- Siblings share *both* parents. Half-siblings may breed: with ten places and few
  wild kaiju, barring them too would leave many paddocks stuck.
- Wild kaiju have no known parents; that must not make them all siblings.
- **A new game would get stuck:** all children of the first two are siblings, and
  their parents are barred, so the second generation has nobody until a wild one
  joins. So when no two in the paddock are far enough apart, the next rampage is
  sure to bring a wild one home. A full paddock or sending it away is the
  player's own choice.
- The breeding page says why a pair is barred: "They are siblings."

## Legends and new species

Called *legends*, since "breakthrough" already means entering a realm.

### L1. Legendary forms
- A legend asks for three things at once: **ancestry** (who came before),
  **environment** (where and with whom it has lived) and **experience** (what it
  went through). Each is a row in `data/legends.json`, made of a few kinds of
  condition that the rules can check, so a new legend needs no new rules.
- Environment is what the game already has: districts, training grounds, those it
  trained beside. No new places are needed for this.
- **It comes in place of a realm breakthrough**: on that night, if a legend fits,
  the kaiju enters the realm *as* the legend. A further form after the final ones
  would break retiring, realms and training capacity, which all take a final form
  to be the last.
- **Any line can reach a legend again**, with the same body and ability. Only the
  first is an event: a big First for the bloodline and a scene of its own. Later
  ones get ordinary news, a page in the book and a small bonus at most.
- Each has its own body and one ability nobody else has. Rare, so stronger, but
  about one realm's worth and not more.
- Start with three, using what is there by then:

| Legend | Ancestry | Environment | Experience |
|---|---|---|---|
| **Cinder Phoenix:** rises once when brought down | a parent or grandparent of Fire fell on watch | rampaged often in the Foundry | Fire with wings, brought down in a raid and lived |
| **Harbour King:** many arms, strikes everyone | three generations of Water | ten rampages in the Harbour | grew extra limbs by itself |
| **Old Worldroot:** heals all its allies | both parents retired, fifth generation or later | trained beside many others, never rampaged | a long life, no fight lost |

- Later: a **Chimera**, with all seven elements among its ancestors, and one that
  can only come from the last of a dying house.
- *Hints:* the game never lists what it takes. When two of the three are met, the
  kaiju's card has a vague line, and the book shows a dark outline with one line
  of verse.

### L2. New species
- A legend founds a species. Its line carries a **species gene**, which shows only
  when a child has it **twice**; with one, it is a carrier and looks ordinary.
- By the present rules a legend and an ordinary kaiju give a carrier 7 times in
  10. Two carriers, or a legend and a carrier, give the new species 1 time in 4
  and 1 in 3. So a species takes at least two more generations and some planning,
  and as
  siblings may not breed (H4), the two carriers must be half-siblings, cousins or
  further apart: the legend needs children with more than one partner.
- One born to it has its own body from birth, a fifth frame beside Tyrant, Brute,
  Crawler and Stalker, and keeps one feature through every form. It has part of
  the legend's ability, and evolves like any other.
- Two of the species always breed true. The first born of each is a First.
- The genes page names the gene only once the species has been seen; before that a
  carrier has "something unknown". Now frames are no gene at all but blended
  measurements, so this is a new slot that pulls the shape as a form does.
- *Done when* a check breeds the line and finds those odds, and the species can
  be told apart from the four frames at a glance.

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
- **Planning a pair.** The breeding page shows what each parent may pass on,
  including hidden genes already seen in the family, without giving odds.
- **Named rivals.** Now and then a rival with its own look, a power the player
  has not seen, and a line about it. Shows what is possible without explaining.
- **Kaiju with character.** Playing, sulking, sleeping against a parent. Makes
  losing a guard hurt.
