# Kaiju Bloodlines: backlog

What to build next, in order within each part. Take an item, build it, move what
was decided into `GAME_DESIGN.md` and delete it here. Numbers are first guesses
to tune in `data/`.

**Suggested order:** F3, P5, P6, P7, more legends, G5, G6, G7, then the rest.

## Funding and lab upgrades

**The idea.** The lab is funded by the people who rebuild the city, and they need
something to rebuild. So rampages earn money, and money buys equipment that
helps with raising.

### F3. More to buy, later
- Second tiers that each do something different, such as room for a third kaiju
  or better teaching. Then a softer bed, a warmer nest, paddock places and
  defences for the watch.
- Nothing has a last level, so tiers live in `data/`.

## Powers and elemental evolutions

The Drake, breath, inheritance and all seven element effects are built (see Powers
in the design). A power is a gene and takes the element of whoever has it, so 7
powers and 7 effects make 49 combinations without writing each one.

### P5. A form and a power for every element
Each has a first form it follows, a body of its own and one power. No
existing final form follows the same first form with the same pair. Names and pairs are open to change.

| Form | Element | After, and trains | Power it founds | What its element leaves behind |
|---|---|---|---|---|
| Leviathan | Water | Colossus, Endurance + Guard | **Wave:** pushes enemies back, delaying their next blow | Soaked: strikes less often |
| Thunderbird | Electric | Strider, Reflex + Endurance | **Bolt:** leaps on to a second enemy, even in another fight | Shocked: may lose a turn |
| Greatwood | Nature | Bastion, Guard + Reflex | **Roots:** holds an enemy and heals allies | Drained: some damage returns as health |
| Frostmaw | Ice | Bastion, Guard + Reflex | **Armour:** a shell that takes the next blows and bursts | Brittle: guard counts for less |
| Maw | Void | Ravager, Power + Endurance | **Pull:** drags in an enemy from another fight | Faded: hits weaker |
| Basilisk | Poison | Strider, Reflex + Endurance | **Spit:** one enemy, hard, ignoring guard | Poisoned: weak damage that stacks and lasts |

Build one at a time, each with its body, power and a side-by-side capture. The effects
are already in `data/powers.json`.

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

## More legends

Three legends and their species are built (see Legends in the design). A new one is
a row in `data/legends.json` and a body in `legend_parts.gd`.

- A **Chimera**, with all seven elements among its ancestors.
- One that can only come from the last of a dying house.

## Graphics pass

From the captures in `docs/verification/`. The kaiju are the best-looking thing
in the game; the world around them lets them down.

### G5. Better bodies
- Legs of thin forms are plain tubes; they need knees, heels and thighs
  (`finals.png`: Wyvern, Reaper).
- Wings are flat sheets with a hard neon edge; give them folds, thickness and
  the element's own pattern.
- Juggernaut's head is lost in its shoulders.
- Extra legs, which need a new way of walking.
- Eyes: lids and blinking, and a look that suits the head.

### G6. Evolving is an event
- Evolving, turning and breaking through happen overnight and are read as a line
  of text. Show it the next morning: camera close, light through the skin, the
  old body giving way to the new, a roar. Can be skipped.
- The first of each legend gets a scene of its own; later ones the ordinary one.
- Hatching gets a smaller version.

### G7. Screens
- Labels cover kaiju and each other ("City gate" and "Power" in
  `rampage_report.png`). Move them out of the way, and use a small icon for idle.
- The title screen has no kaiju on it. Show one from the player's own paddock.
- Portraits in the bloodline book: each body must be sculpted again, which is slow in
  a browser, so make them one by one and keep them as pictures.
- A dark outline in the book of each legend not yet found, above its verse.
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
