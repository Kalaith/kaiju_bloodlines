# Kaiju Bloodlines: game design

## Pitch

A monster collector about raising kaiju and the generations that follow them.
What you raise a kaiju to be shows on its body. City Hall has hired your lab to
protect the city from wild monsters and flatten a very specific list of buildings.

## Status

Raising works: days pass, kaiju train, work demolition jobs and rest, grow up, evolve, breed
and hatch, and teams of up to three fight a ladder of rivals. The paddock is
limited, so kaiju retire, are exiled, fall guarding it or are lost in the wilds, and evolution goes on
through endless realms. The title's Kaiju Sandbox warns that edits are unsaved. Back to title
and Escape leave Continue untouched. The paddock Lab sells upgrades.

## Decided

- Evolving gives a kaiju a new body, not decoration. Forms branch, and which
  ones open depends on how it was raised.
- Children inherit what their parents became. The element it turned into and a form's parts
  are passed on ahead of birth genes, so a line can be founded by raising.
  Children are still born unevolved, on their parents' birth proportions.
- Elements are not chosen, they are grown into. Everything a kaiju meets moves
  what it is made of, its blood has a say in the result, and turning into another
  element changes hide, horns and growths.
- The paddock holds only so many, and what leaves it matters: retiring makes
  the bloodline stronger, an exile comes back as an enemy, and a guard can die.
- The fastest way to evolve is also the likeliest to kill: a journey into the wilds.
- Nothing has a last level. Every way of getting stronger multiplies with the
  others and none has a ceiling, so there is always a next thing. What that
  thing is stays hidden until it happens.
- When a child evolves, its parents' potential rises, so one that has peaked
  can grow again.
- Offspring should be born weak, with higher growth potential than their parents.
- Parents and their children may not breed, and neither may siblings, who share both
  parents. Half-siblings and cousins may, at no price. They are giant monsters; they will be fine.
- A new game tells the player little. More is learned by raising kaiju, or by buying
  machines for the lab, but dangers are always shown.
- Watch protects the city. At the City gate, demolition crews earn funding for
  new equipment and baby kaiju. An unplanned attack never earns demolition pay.
- The paddock stays homely. Lab machines may stand in it, but it never becomes
  a containment yard; the dog bed and the bone stay.

## How the generator works

- **Genes** (`data/genes.json`, `scripts/rules/`): six body slots and an
  element, each with a shown and a hidden gene. A hidden gene can return in a
  child (a "throwback"). Body measurements blend between parents. Growth
  potential leans to the better parent, and well-raised parents pass on more.
- **Variations** (`variations` in `data/genes.json`, `variations.gd`): eight looks only
  breeding can give, each from one shown and one hidden gene of a slot, inherited and
  not mutated. Plated wings, a crested sail and a geode shell on the back, a forked and an
  axe tail, canopy antlers and four horns, and reaping claws, which also need a parent's
  digging claws. Any of them can disappear for a generation and return, and one child can
  have several. Matching parents give one in about four to five of ten eggs. The part keeps
  its ordinary effect, there is no carrier flag, and wild, store and mutated kaiju never
  have one. The first hatch of each stays in the Book whatever comes later.
- **Body** (`scripts/presentation/kaiju/`): `body_plan.gd` turns genes, age and
  training into bones and muscles, `skin_mesher.gd` sculpts one continuous skin
  over them and weights it to the bones, and `hard_parts.gd` seats horns,
  plates, claws and wings on that skin. No model files are used.
- **Mouths** (`mouth.gd`): teeth stand in gums, the upper row on the skull alone and the
  lower on the jaw alone, and in front of the corner of the mouth the skin follows one or
  the other. `tools/capture_heads.gd` shows every head close up.
- **Legs** stand on the whole foot when thick and on the toes, heel raised, when long
  and thin. **Wings** (`wings.gd`) hang in folds and wear their element's own pattern,
  a compound's both. **Eyes** have lids that blink, narrow in a blow and widen in a
  roar, and each kind of head has its own look.
- **Surroundings** stay cool and dark so that the kaiju stand out (`daylight.gd`).
  Haze starts only behind whoever is looked at. Mornings and evenings take turns, and
  the sky turns red the day before a raid. Heavy kaiju leave footprints and dust.
- **The city** (`city.gd`) has a look and a landmark for each district, and traffic.
  Every challenge is fought in one of them, taking turns. Hard blows and falls bring
  down buildings nearby. All landmarks stand beyond the paddock's gate, and the
  district of last night's demolition smokes until the next morning.
- **Blows** follow the arms: claws swipe, fists slam, scythes slash and pincers
  thrust, and every third blow is the tail or a bite. Each element has its own impact.
  Hard ones freeze for a moment and shake the camera, and a fall raises dust.
- **Signs** (`ui/icon.gd`): elements, stats and powers each have a small drawn one, used
  wherever there would be a list of words. Its name shows under the pointer.
- **Words over the paddock** (`ui/paddock_labels.gd`) keep off each other: names stay at
  their owners' feet, and the places' signs move aside. Morning gains rise with the
  trained stat's sign and follow the kaiju as it moves. Names take priority over gains.
  Three dots mean idle, and sleeping kaiju have a sleep sign.
- **The title** opens on a painted guardian above the harbour. With a save, the
  player's proudest kaiju stands on the bank, a legend if there is one, else the strongest.
- **Upbringing**: Power thickens arms and lengthens claws, Guard adds armour,
  Reflex gives longer legs and fins, Endurance adds bulk.
- **Forms** (`forms` in `data/genes.json`): one trained stat opens a first form
  (Ravager, Bastion, Strider, Colossus), and a second stat opens one of two
  final forms after it. An elemental form is a third, rarer end (see Powers). A form sets proportions and some parts, and can add
  arms, legs or heads. Head, hide and other inherited parts carry through.

## Raising

- **Drops forgive a near miss** (`ui/drop_target.gd`). What the pointer is right over always
  wins; then a place's sign, then a narrow border round it, then a place it was over at most
  100 ms ago; grass is a rest. What is lit is where it goes. Watch and the wilds are only ever
  themselves: no sign, border or memory adds to them, and none survives crossing them. A place
  that would refuse is not remembered.
- A rejected drop shows the destination, the reason and the kaiju's
  unchanged assignment together. An available wilds trip shows its risk
  while dragging and still asks for confirmation.
- Click another kaiju to switch directly. The card stays in the upper right.
  On tall About, Genes and Essence cards the name and bottom actions stay
  in place. Scroll the details with the wheel or Page Up and Page Down.
- Duplicate names show a kaiju number in selection lists and on the paddock.
  Short labels keep both ends of long names. The book shows the full name.
- Eggs, meadow rest and expected wilds returns say tomorrow with one day
  left. A raid due today says tonight.

Numbers are in `data/balance.json`; rules in `run.gd` and `kaiju.gd`.

- Each kaiju has one job a day. It trains, rests, stands Watch or uses a facility.
  Work tires it, tired training gains less, and one too tired rests by itself.
- Each stat has a training ground in the paddock with room for two. Two equals
  there spar: both gain more and tire more. Beside one that has evolved
  further, the other learns and gains more still.
- The first demolition hint names an eligible youngster when the starters reach
  working size. Only adults can stand Watch.
- A checkmark and the assigned demolition target stay with the chosen district
  while keyboard focus moves between offers.
- Any day, up to three can take a demolition job in one of three city districts
  instead (`data/rampages.json`, `rampage.gd`). Grounds are directed training
  and demolition jobs less so: they give more growth, but only part of it in the
  district's stat, and it only fills free room. They tire far more, bring home
  the district's essence, and each kaiju is back at its place the next day.
- The city pays for every kaiju sent, more for each form and realm it has but
  never for its strength. Fights and raids pay nothing. Districts trade off: Glass
  Towers pays most and grows least, the Foundry the other way round. The offer
  shows the pay of the whole party.
  The morning report pairs the actual payment with one of two notes about
  the specific target the crew demolished.
- **City Confidence** (`city_hall.gd`, `data/city_hall.json`) starts at 50 of 100. A finished
  contract adds 1 whoever went, a stopped raid 5, a lost one takes 10 and an undefended city 15;
  a night's changes are summed before the limits count. At 60 a premium contract joins the regular
  three, in a district for the stat they leave out, and pays 60% more. At 80 all demolition pays
  25% more. A crew is paid as quoted, whatever the night does to confidence. The gate, the button
  under the funding and the job panel show it with what comes next; the morning report and
  Events give the night's reasons.
- **The city lives by it** (`city_hall.look`, `kaiju/skyline.gd`). The same shops and building
  lots go through five looks: below 15 boarded up with everyone driving away, below 35 every
  other shop shut, then an ordinary day, from 60 cranes at work and from 80 a street party with
  the strongest grown kaiju on a billboard. Lit windows and traffic follow, also behind fights
  and demolitions. All of it stands lower than the landmarks and clear of a boss's sign, and a
  boss on its way still empties the streets.
- Funding buys **machines** (`data/machines.json`, `machines.gd`), from the Lab
  button or by clicking a training ground. Each ground has one, which halves how much
  training there tires for good: about seven days in a row rather than three. The
  extra tiredness of sparring stays. The first comes after four or five outings, all
  four by about day 23. They are all the same price, so which comes first is a choice.
- Each training machine has a second one after it, three times the price, that does
  something else: a third place on Power, sparring on Guard without extra tiredness,
  learning on Reflex worth twice as much, and wounds healing on Endurance as in bed.
- Four **works** have no last level: a softer bed, a warmer nest (eggs sometimes gain
  two days in a night), a longer fence (one more place each) and watchtowers (raiders
  come with less health, which the risk shown for a guard counts). Each step costs half
  as much again. All but the fence near a limit without reaching it, so an early step is
  always worth more than a late one.
- The Lab panel has three pages: training machines, instruments and the paddock.
- Kaiju grow up in about ten days and train faster while young. Each loves one
  stat and dislikes another.
- A form holds only so much training. At that peak, new training replaces old,
  so a plan can always change. Evolving makes room for more.
- Evolving is not the player's to press, and the game never says what it takes.
  Each night a grown kaiju trained enough for a form has a 5% chance
  (`evolve_chance`) to take it, or one of them at random if several are open.
- Demolition jobs, won fights and beaten raids bring essence home (see Essence).
- Two rested adults lay an egg that hatches in three days. Parent and child
  cannot breed, nor can siblings. Eggs lie in a nest at the front of the paddock in the colours
  of the kaiju inside, rocking on their last day, and hatchlings walk out of it.
  Breeding starts from the bar (choose both parents) or a kaiju's own card.
- A bred kaiju can have a visible variation of a part. It occupies the same
  slot and has the same combat effects. Its appearance follows the part through
  changes of form. The first such hatch is saved before the morning scene plays.
  **Firsts** lets you see the newborn again with the names and day from that
  morning, even after a rename or departure. Nothing explains the cause.
- In **Family**, pin up to four relatives and turn them together. They share
  a scale until you choose **Close-ups**. The Book uses the last known body
  for a departed relative. **Compare siblings** includes everyone who hatched
  from the same two known parents. Pins stay in place across pages.
- The paddock is the home view and the interface: dragging a kaiju to a place
  gives it that job, and clicking it opens a card with everything else. Tired
  kaiju are sent to a giant bed in the middle, which has room for all. A rested kaiju with no job is flagged as idle.
- Choose **Rename** on a paddock card to give a kaiju a name of up to 16 characters.
  Enter or Save name confirms it immediately. Esc or Cancel keeps the old name.
  This takes no time and leaves family links intact.
- **Kaiju Store.** The player can buy a baby even when no two kaiju can breed.
  Three babies are offered each day for $12 each (`store` in `data/balance.json`).
  Tracks mark each pending portrait so the purchase buttons stay put as babies appear.
  Each is a new founder at zero growth. A purchase takes one free place and no time.
  Eggs and absent kaiju keep their places. Stock follows the seed and day, and sold
  places stay sold after a reload. No kaiju follow a demolition crew home.

### The Night Market's favourite

- Apart from City Confidence, the Night Market takes to one kaiju (`favourites.gd`,
  `data/favourites.json`): of the crew that just worked there, whoever has worked there most,
  from three jobs on. The game never says why. Ties go to the one longest in the lab.
- The favourite gets one personal present, a banner by the market's gate, and three days later an
  invitation to the lantern festival. Going takes the whole day and brings a paper lantern, once.
  The letter lists what it would miss, Watch and a raid tonight included. Staying home costs
  nothing, and they ask again after ten days. Giving the guest anything else to do cancels it.
- The market greets its first child, keeps a retired or lost favourite's banner beside the next
  one's, and puts an exile's away. A crew member with a favourite in its known line that shares two
  visible parts with it is recognised once. A lookalike without the line, or family without the
  looks, is not mentioned.
- None of it pays, costs or uses the run's luck. Letters are saved until read.

## Facilities

Buy permanent facilities under Lab > Facilities. Drag a kaiju onto the new
grounds outside the fence. It stays assigned across nights and saves. A city
job holds its spot but skips that day’s activity and any shared infusion.
Balance lives in `data/machines.json` and daily effects in `facilities.gd`.

Each facility has two independent upgrade paths in the Lab. Each extra place
costs $60 then $120. The Spa and Garden can hold four guests each, Treatment
and the Academy three each. Extra infusion days cost $45 then $90 and extend
active infusions as well as future ones. A mixture keeps its ingredients and
gains one day per purchase. These upgrades work with or without a mixer.

- **Kaiju Spa** ($45, two places) gives bed recovery plus 35 fatigue recovery
  and 25 extra wound healing. Each guest gains 0.25 insight even at full health.
- **Meditation Garden** ($60, two places) gives 0.5 insight a day without
  fatigue or exposure to raiders.
- **Elemental Treatment** ($75, one place) opens the infusion menu on drop
  when uncharged. Each day an active facility gives each guest a full dose.
  Clashes can cause wounds and hardening each day. A guest too hurt for
  that element skips the dose until it recovers.
- **Training Academy** ($90, one adult) boosts daily training by 25% for
  younger kaiju below their peak on any training ground. The mentor gains
  0.75 insight once per teaching day. Each eligible mentor earns insight,
  and each pupil gets the training bonus once. Tired pupils taking a rest, city crews
  and peaked kaiju do not count as students.

## The paddock and the city

- The gate is the entrance of a work site: striped posts and bar, cones, a hatched
  stop line and an orange wrecking sign. Watch keeps its bare wooden stakes.
- The grounds, bed and nest show wear (`ground_props.gd`, `pad.gdshader`). Whoever
  lies on the bed presses it down and whoever wades in the tar sends out rings.
- Each district is known by one landmark (`landmarks.gd`), the same in the skyline, its
  arena and its demolition. All of them are a shade quieter than any kaiju.
- A demolition job leaves low pale dust over its district for that day. A raided
  landmark stands broken on props under fire and black smoke until repairs finish.
- Windows, joints and lamps too small to see melt into one tone, and the ground runs
  into the haze at the foot of the sky (`sky.gdshader`), so nothing far away sparkles.

## Going back

Esc and a controller's B close one layer at a time: a card's inner page, a step of
breeding, the store, the Lab, Settings, Pause. Focus returns to the button that opened the
layer, and leaving the book or a fight returns to its button on the bar.

## Pip, the paddock assistant

Pip is a small horned lab drone beside the day and stores. The visor changes
with the news. Pip calls out danger first, then losses and returns, care,
milestones and daily work. Posting a guard updates the advice straight away.
The raid warning and deadlines stay visible even with the briefing folded.
**Show** opens the named kaiju’s card while it still lives in the paddock.

- Select Pip or **Events** to review today’s news, with daily results in a
  separate group. Escape returns to the opener without closing a report.
  News clears each morning and on Continue. Pip can still read the paddock.
- **Why?** explains care and discoveries for the open card, or follows the
  briefing and falls back to the selected kaiju. Scales compare the room
  left on available grounds. The meter explains blends and hardening and
  adds a shortcut for the guests in the infusion menu.
- **When the player seems stuck** (`hints.gd`), Pip looks over at a training ground nobody
  ever tried, which lights up; says what to do after three drops in a row were turned down;
  asks for a guard before a first raid; and points out something the Lab could sell when the
  money has lain about for two days. Doing the thing retires its hint for as long as the game
  is open. They come after all danger and care, and the raid warning, the plain call for a
  guard and the question before an unguarded night stay whatever was retired.
- With a pair open, **Why?** highlights known carried traits. The gene,
  deep and species scanners extend what Pip can notice under the same
  discovery rules as the pair plan. No extra fee, predictions or automatic
  assignments. The rules are in `assistant.gd` and `knowledge.gd`.

## The morning after

Raid, wilds and demolition reports each have their own close button.
Closing one leaves the day unchanged and focuses the first remaining report.

**Watch demolition** on the job report plays the job back (`demolition_screen.gd`,
`kaiju/demolition/`). The report keeps the crew as it went to work. They walk up,
land three blows between them, taking turns, and roar when the dust clears. Each
district has a target of its own made of loose pieces, and everything around it
stays standing. The biggest kaiju stands on the left, clear of the landmark. Ending
or skipping returns to the same report. Nothing in the game changes either way.

`change_scene.gd` plays over the paddock, before anything can be done.

- Evolving, turning, breaking through and becoming a legend are shown one by one: the
  camera goes close, light breaks through the old body, and the new one roars. About
  five seconds each. A click or key goes on to the next, Back ends them all.
- The first of each legend is slower, at night, in a shaft of light, with its verse.
- **What builds up to it.** Eggs rock harder and crack in their last two days, the cracks
  glowing on the last, and parents who rest in the bed look in on them. A kaiju flares up in
  its own element only when its card already says a change is due (`Knowledge.is_due`): it
  is full, stands before a new realm or its colours will not settle. That a form, or a rare
  one, is open to it never shows. Whoever is awake turns to one that changes, and a new
  legend lights up the paddock for a few seconds after its scene. None of it takes extra
  time or changes a result.
- Hatching is shorter, looking down into the nest: the egg shakes and breaks open, with the
  eggs that still wait out of the picture.
- Three at most a morning, the grandest first. The rest only roar, as after an infusion.

## Limbs, organs and senses

Effects are in `data/parts.json`, what calls for what in `data/growth.json`; rules in
`growth.gd` and `kaiju.gd`.

Repeated work at the Foundry can turn ordinary claws into broad digging
claws on a kaiju born with claws and sturdy arms. This takes the usual
growth opportunity and keeps the same combat effect. Wild founders,
store stock and random mutations never start with digging claws.
Offspring can inherit them even when a later form has covered them up.
The egg keeps the genes it received when laid. A hatchling showing those
claws reveals nothing about its parent's other hidden arm gene.

Five more ways of living leave a mark (`adaptations` in `data/growth.json`): Harbour jobs
spread a whip tail into a fluke, long watches raise brow horns into lookout horns, and the
hide weathers in the wilds, turns marbled in the Spa and ringed in the Garden. The hides
only show. A mark comes once a stage, by luck of its own, beside whatever else grows, does
what the part before it did, and counts for no legend. Training alone leaves none.
In matched families over 40 days (`checks_lifestyles.gd`) each of the five marked all 12
founders and about a quarter to two fifths of their children. The Foundry marked 4 of 12:
its Power growth often brings a form with fists before the sixth job.

- Three gene slots that wild kaiju have empty and mutation never fills. They come from
  a form, a realm or a kaiju's own life, and are inherited like horns.
- **Limbs:** second arms strike once more now and then, extra heads dodge more, and
  extra legs take less damage and tire less on demolition jobs. Legs grow behind the first
  pair, whatever the stance, and step one after another from the back. Asura,
  Fortress, Reaper and Hydra have them by nature and pass them on, but their own
  ability already covers them, so they do not count twice.
- **Senses:** a third eye sees through dodging, antennae on watch feel a raid two days
  sooner, and heat pits find more essence on demolition jobs.
- **Quiet organs** share the slot with powers: a second heart heals slowly in a fight
  and rests faster, and an ember gland makes more of any essence met.
- **Parts grow from living.** Once before it evolves and once in each form, a grown
  kaiju may grow the part its life calls for most (12% a night): many blows, a shell;
  brought down twice, a second heart; long watches, antennae. The morning says so and
  why. Never in a slot its form just filled, and a later form may cover it.
- A **realm** picks its new part the same way, and blindly only when nothing is called
  for. All of this is saved with the kaiju (`grown`).
- **Two organs.** The hidden organ sleeps. After the first evolution a hard life may
  wake it (8% a night once brought down, or after eight battles), or a new realm (half
  of the time). Then both work, and powers come one turn later. Two hearts count twice;
  two of one power do not.
- **Titan:** after Colossus, for one with two hearts that beat. Like an elemental form
  it is always taken when open. Once a fight it survives a blow that would fell it.
- The genes page shows limbs and senses only where there is something to tell.

## Life records

Rules in `life.gd`.

- Each kaiju counts what it lives through: days on each ground, beside another and on
  watch, demolition jobs by district, fights and raids and how they ended, blows taken, and
  the most enemies it faced at once.
- Whoever leaves keeps a whole page: parents, genes, final body and record. So the
  bloodline can be followed back to the first two.
- A gene notes where it came from, whether it shows or not.

## The bloodline book

Signs drawn on the cards (`fate_mark.gd`) say who died, left or is in the meadow, and mark
houses and findings, so nothing is told by colour alone. Following a relative marks the
one just viewed and the line that leads back.

Rules in `book.gd`, titles in `data/titles.json`, screen in `book_screen.gd`. Opened from
the bar or a kaiju's card. It is worked out from the run each time and never saved.

- **Family:** one kaiju in the middle, up to four generations above it and its children
  below. Everyone is a button that puts them in the middle.
- **Houses:** each starter and purchased baby founded one. Its strength is its share of the
  blood of all living. Exiles still out there and eggs keep a house alive; without
  either it is extinct, and the book says since when and who was last.
- **Mutations** are named after whoever had them first and followed gene by gene through
  the family. Hidden carriers are listed only where the player already knows.
- **Legends:** a dark outline and a verse for each, its picture and ability once found.
- **Firsts:** forms, compounds, powers and the farthest realm, with a blank for each not
  found yet. The four compound forms are not even counted until one is found.
- **Portraits** (`portraits.gd`) are sculpted one at a time while the page is open and
  kept as pictures until the game closes. They are never saved. The smallest cards of
  the tree have none.
- **Titles** are earned by a life record ("of Six Raids"). Only the grandest shows.

- **Then and now** (`looks.gd`) shows a kaiju as it hatched or arrived, full grown, and after each
  form, realm or change of element, beside today or its last day, to one scale. Only what a life
  changes is kept, about 1 KB a life, so nothing it grew later is drawn on a younger body.
- **Notes** (`notes.gd`) are the player's own, up to 600 characters on a kaiju, a house or a pair of
  parents, kept by id. No rule reads them.

## Essence

Numbers are under `essence` in `data/balance.json`; rules in `attune.gd`.

- Every kaiju is a blend of elements. It is born 75% the gene that shows and 25%
  the hidden one, or pure if both are the same.
- Open a facility from its sign, the Lab or an occupant’s card. Spend one
  essence to infuse the facility for three to five calendar days, including today.
  Even an empty facility can be prepared. Its sign shows the element and
  days left, and its surface takes the element’s colour, including the Spa water.
  A new infusion is available once the current one expires.
- Each owned facility has its own permanent **Mixer** upgrade ($60) under
  Lab > Facilities. With one element active, the mixer previews each available
  recipe. Spend one different essence to turn the infusion into a compound
  for its remaining days. Ingredient order does not matter. A compound takes
  no further ingredients. The Spa water shows both colours in motion.
- Adding Water to a Poison Spa makes Acid. All 21 compounds use the same
  recipes as kaiju. Each ingredient provides half of the daily exposure.
  At Elemental Treatment, either ingredient can cause wounds or pause the
  dose for an injured guest.
- Each Next day applies the infusion to everyone using that facility that day.
  Guests can rotate freely. The timer ticks once per day, even when empty.
  The Spa, Garden and Academy give each occupant half a dose without wounds
  or hardening. Elemental Treatment gives a full dose with clash warnings.
- Poison essence strengthens Poison and compounds containing it (such as Acid)
  and pulls other blends toward Poison. The same applies to each element.
- Exposure pulls the blend through facility infusions,
  training beside another kaiju, a demolition job in a district, and being struck in a
  fight or, twice as much, in a raid. Elements in its genes take more easily.
- Once one element passes 65%, or two share it with neither that high, the blend
  points at something new and any night may turn the kaiju into it. If both genes
  are the same, that blood holds against becoming a compound half of the time.
  Left alone, a blend slowly settles back into what the kaiju is.
- **Compounds**: each two elements make one, 21 in all, such as fire and water
  making Steam. A compound has its own colours, grows what both its elements do,
  and is strong or weak only as far as they are, so it has fewer edges and fewer
  weaknesses. It is inherited like any element. The first of each is a First.
- **Strength**: absorbing more of its own element makes a kaiju hit harder, each
  step dearer than the last and without end, shows on its body, and gives insight,
  so it helps evolving. Turning into an unrelated element loses half of it.
  Children of that element are born with part of it.
- **Clashes**: an element that beats its own hurts it, which costs health in
  fights and slows training until it heals, and pulls the blend only half as much.
  But each time it hardens, until that element no longer beats it at all. Children
  inherit part of that too.
- Later rivals and raiders can be compounds.

## Body parts

Numbers are in `data/parts.json`; rules in `parts.gd`.

- Every part of the head, horns, arms, back and tail does one small thing, in the
  same words as the abilities of forms: wings dodge but cost health, a shell is
  strong but slow, spikes hurt back, crystals bring a power sooner, a sail rests
  faster. No part wins more than 62 of 100 fights against the others of its slot.
- What counts is the part it has now, not the one it was born with. The drawing and
  the fights ask the same function (`Kaiju.parts`).
- Rivals and raiders have it too. What a part does is known once seen in a fight,
  and then stands on the genes page.

## Powers

Numbers are in `data/powers.json`; rules in `powers.gd`.

- A form can ask for an **element**. It opens only while that element shows on the
  body, turned into or strong enough in its own; half of a compound will do. If it
  is open it is always the one taken. Rivals and exiles keep to this too. A kaiju
  close to it gets a vague line on its card.
- Each element has one, a final form beside the others with a body of its own. One
  that later turns to another element keeps its form and uses its power in the new one.

| Form | Element | After, and trains | Power | What the power does |
|---|---|---|---|---|
| Drake | Fire | Ravager, Power + Endurance | Breath | hits everyone in its fight |
| Leviathan | Water | Colossus, Endurance + Guard | Wave | hits everyone in its fight, a little less, and puts off their next blows |
| Thunderbird | Electric | Strider, Reflex + Endurance | Bolt | hits one and leaps to another, even in another fight |
| Greatwood | Nature | Bastion, Guard + Reflex | Roots | hits one, puts off its next blow and heals all allies |
| Frostmaw | Ice | Bastion, Guard + Reflex | Armour | halves the next two blows, then bursts over everyone in its fight |
| Maw | Void | Ravager, Power + Endurance | Pull | drags the weakest enemy of another fight into its own and hits it; alone, hits hard |
| Basilisk | Poison | Strider, Reflex + Endurance | Spit | hits one straight through its guard |

- A compound of Nature and Ice, or of Electric and Poison, fits two of these after
  the same training. Which it becomes is chance.
- Four **compound forms** ask for one very compound, half of it will not do, and for a
  power already awake. They are never listed, and win over any other form that is open:
  the Star Drake (Plasma with Breath, after Ravager, Power + Reflex), the Tempest (Storm
  with Bolt, after Strider, Reflex + Guard), the Night Warden (Eclipse with Pull, after
  Colossus, Endurance + Power) and the Gravewood (Blight with Roots, after Bastion, Guard
  + Endurance). They bring an inherited power to its full strength.
- An elemental form founds a **power**, an organ, which is a gene with a shown and a
  hidden half like any other. Wild kaiju have none and mutation never gives one.
  A child of a Drake breathes about 1 time in 3 and carries it hidden as often.
- A power **takes the element of whoever has it**: a Drake's child born of Poison
  has poison breath. The first of each power in each element is a First.
- It sleeps until the kaiju is grown, and nothing but the **deep scanner** (sold once
  there is a gene scanner) gives it away before. Born with it, a kaiju has three
  quarters of its strength; its own elemental evolution brings it to full.
- In a fight it is used in place of the second blow and every third one after. The
  power decides who is hit: **Breath** hits everyone in its fight. The element
  decides what is left behind; a compound leaves both, each at half strength:
  Burning (strong, short), Poisoned (weak, stacks, lasts), Soaked (strikes less
  often), Shocked (may lose a turn), Drained (heals the attacker), Brittle (guard
  counts for less), Faded (hits weaker).
- Essence of its own element strengthens a power exactly as much as it does every
  other blow, not more.
- An inherited power wins 56 to 89 of 100 fights against the same kaiju without it,
  alone or among three. Every final form wins between 27 and 79 of 100 against the
  others. Both are kept in bounds by checks.
- It shows on the body, smaller if only inherited: a glowing throat, gills, coils, roots
  round the arms, slabs on the shoulders, a hole over the back or sacs at the jaw. In
  a fight the kaiju steps back, rears up and blows from every head, and whoever
  suffers from it looks it until it ends.

## What is known

- The Genes card explains that children can inherit unseen traits. None means
  the trait is absent at birth. Unknown means it hasn't been identified.

Rules in `knowledge.gd`.

- Always shown: name, species, age, what it can do now, tiredness, wounds, why
  something is not allowed, and every danger, such as the risk of dying on watch.
- Learned by playing, for free: whether a kaiju loves or dislikes a training, once it
  has tried it (and only then what a day of it adds); what a form's ability does, once
  seen in a fight; a hidden gene, once a child shows it.
- Bought, for every kaiju from then on: **scales** show growth potential and
  room for training in numbers rather than a word, the **essence meter** the exact
  blend, strength and hardening, and the **gene scanner** hidden genes. The
  **deep scanner** after it shows organs, even asleep.
- **Planning a pair:** choosing a mate opens a page with what each parent may pass on:
  what it has now, what it was born with, and what it carries where that is known. It
  says where something is unknown, and never gives odds. The egg is laid from there.
- What it takes to evolve is never for sale. The lab on the title screen shows
  everything.

## Leaving the paddock

The farewell card names the kaiju and explains space, breeding and the
consequences beside each choice. The wilds confirmation gives the chance
of death and says the kaiju keeps its place while away.

Numbers are in `data/raids.json`; rules in `leaving.gd` and `raid.gd`.

- Kaiju and eggs together fill at most ten places (`paddock.places`). With none
  free, nobody breeds and no baby can be bought.
- **Retiring** is for final forms. The bloodline grows stronger for good, more
  so for a kaiju of a high realm: everyone born from then on is that much
  stronger.
- **Exile** is for anyone and frees the place at once. The exile keeps growing
  in the wild, and after a week or more leads a raid under its own name. Beating
  it is worth more to the bloodline than retiring it would have been; losing
  leaves it out there, stronger.
- **Falling**: a guard brought down in a raid may die. Its living children gain
  some of its insight. Only watch and the wilds ever kill, and the last two kaiju
  never die.

### The wilds

Numbers are in `data/wilds.json`; rules in `wilds.gd`.

- A grown kaiju dropped on the trail at the front left of the paddock can be sent
  into the wilds. Its card asks first, with the days and the real risk. It cannot be
  called back. Two may be out at once, and two must always stay home.
- It is gone for five days and keeps its place. It does nothing for the paddock
  meanwhile: no fights, no eggs, no watch.
- The risk of dying is settled as it leaves: 65% for one untrained, down to 40% for
  one fully trained, a little less for each form and realm, never under 30%. Setting
  out tired or hurt adds to it.
- One that lives has an even chance to come home evolved, into the form its training
  was closest to. Otherwise most of the training it lacked is there, and enough
  insight to change soon. A final form breaks through to its next realm the same way.
- One that dies is mourned like a fallen guard, and its children learn from it. Unlike
  an exile, nobody comes back as an enemy.
- Two trails, to the Glass Coast and the Sunken Forest, share one risk. The card tells of tracks, never of genes. Each
  region leans to its own parts and elements and has one family of four founders per game (`populations.gd`).
- About a third of survivors bring an egg home (`wild_eggs.gd`), to take that day if there is a free place. Its
  parents are unknown, its potential is any wild one's, and it never shows what only breeding can give. A new house.
- An exile leaves three eggs in one region on its fourth day out, before it can return to raid. A later exile takes
  over only while none was found.
- Close wild kin refuse each other without a reason. A line to an exile is proven once the grown hatchling shares
  three parts with the exile's page and is seen, through its child or the Gene Scanner, to carry one of them hidden.
  Then the Book joins them, a lost house lives again and the Night Market can know the family. A lookalike never does.

### The meadow

Rules in `meadow.gd`, numbers under `meadow` in `data/balance.json`.

- A retiring kaiju may go to the meadow behind the paddock instead of leaving. The
  bloodline gains the same. It takes no place, does no work and fights nobody.
- It can still have five eggs, with five days of rest after each, and always with
  someone from the paddock: two retired kaiju cannot breed, so generations go on.
  After the last it leaves, and only its page in the book remains. Three fit at once.
- Its deeds are passed on: 2 potential in every stat for each title its life could
  bear, up to five titles.
- Clicking one opens the book at its page.

## The watch and raids

- The replay and morning report name guards who died or survived a knockdown.
  Both report paddock losses or rewards separately from damage to the city.
- Three can stand watch at the front of the paddock instead of training. It
  must be grown and rested enough to fight.
- A raid comes every week or so and is seen three days ahead, with who is in
  it. It is fought at the end of its day by whoever is on watch, by the same
  rules as any fight, and the fight is shown at once, before the morning and what
  the night changed. It can be skipped, or watched again from the morning's report.
- While a raid is in sight, a panel shows which guard meets which raider, who is strong
  against whom, and each guard's risk. Clicking two guards swaps them, as in a challenge.
  The order is saved; someone new on watch goes last.
- Only wins advance raid rank. A calendar minimum (`threat` in `raids.json`) rises with
  the night of the raid, and raiders come at whichever is higher. Both are settled when
  the last raid ends, so raiders in sight never change.
- A guard brought down may die: less likely if the raid is beaten off. The risk
  is worked out from the real teams and shown before a kaiju is put there.
- Pressing Next day on the night of a raid with nobody fit on watch asks first: go back
  and set guards, or end the day anyway.
- With nobody on watch, or a lost raid, the raiders take half of all essence and
  an egg. If nobody defended or every guard died, a district takes unexpected
  damage too. A knocked-out guard who survives can still protect the city.
  The damaged landmark leans and smokes through the following day, even after
  reloading. Repairs cost the lab nothing. If a crew was working that night,
  the damage hits a different district and the city pays for the assigned job.

## City defence campaign

The raids, the named bosses, the World Eater on day 200 and how ways to play compare are
in [CAMPAIGN.md](CAMPAIGN.md).

## Insight

- Insight is what a kaiju learns from living rather than training: standing
  watch, far more from living through a raid, some from fights, demolition jobs, the Spa, meditation and teaching.
- Each point raises the nightly chance to evolve, up to a limit. Evolving
  spends it all. So guards evolve soonest and die soonest.

## Realms

Numbers are in `data/realms.json`; rules in `realm.gd`.

- A final form is not the end. Fully trained and with enough insight, a kaiju
  can break through to the next realm, at night and by chance like evolving.
  There is no last realm.
- Each realm multiplies its health and damage, gives it a gift (a small ability,
  picked at random, that adds up when it comes again) and changes its body: a
  new part, different proportions, brighter veins. Its training falls back to
  half, so the grounds matter again. Each realm needs more insight than the last.
- Eleven gifts are for anyone. Fourteen are made for an element, a form or a power
  (`for` in the data), only go to a kaiju they fit, and are then three times as
  likely as a plain one. Those for powers: used twice in a row, lasting longer, used
  first of all, or harder on whoever still suffers from the last one. A Hydra's heads
  bite once more, a Wyvern or Thunderbird falls on its enemy before anyone moves, and a
  Fortress or Frostmaw shields allies in other fights too. Hydra gets no extra head to
  see: the body has room for three.
- What a realm changed on the body is passed on to children like a form's parts.
- **Firsts**: the first of every element and form, the first in every realm, and
  the first of every element and form in every realm make the whole bloodline a
  few percent stronger, for good and for everyone. These multiply, and as realms
  never end neither do they.
- A stronger bloodline also gains insight faster, so later generations climb
  further than earlier ones did.
- One realm up beats an equal nearly always, but loses to two of them.
- Rivals and raiders climb realms too, once the player is well into the ladder.
- The game never says what a breakthrough needs. A kaiju that is held back or
  close to something gets a vague line on its card.

## Legends and their species

Rules in `legends.gd`, everything else in `data/legends.json`.

- A legend comes **in place of a breakthrough**: on that night a kaiju that meets
  all it asks enters the realm as the legend. So a final form is still the last.
- Each asks for three things at once: ancestry, environment (where and with whom
  it lived) and experience. Each is made of a few kinds of condition.

| Legend | Ancestry | Environment | Experience | Ability |
|---|---|---|---|---|
| Cinder Phoenix | a parent or grandparent of Fire fell on watch | 5 demolition jobs in the Foundry | Fire with wings, brought down in a raid and lived | rises once a fight with a fifth of its health |
| Harbour King | an unbroken line of 3 of Water, itself included | 10 demolition jobs in the Harbour | grew limbs by itself | strikes every enemy in its fight |
| Old Worldroot | both parents retired, generation 4 or later | 20 days beside others, never worked demolition | 60 days old, no fight or raid lost | heals all allies, wherever they fight |

| Chimera | all seven elements among it and its ancestors | demolition jobs in 5 different districts | 2 parts it grew by itself | strong against every element, weak against none |
| Last Heir | nobody else alive or in an egg has the blood of one of its founders, whose house once had 4 | 10 days on watch | 40 days old, 2 raids won | hits 15% harder and takes less while no ally stands |

- A compound counts as both its elements. A parent in the meadow counts as retired.
- Any line can reach a legend again. The first is a First worth 10%, where others
  are worth a few.
- A legend beats its like without the legend about 7 to 9 times in 10 alone, and 5
  to 7 in 10 among three. Measured in `checks_legends.gd`.
- **Hints:** nothing says what a legend asks. When two of the three are met the card
  has a vague line, and the book has a dark outline and a line of verse for each.

**Species.** A legend's children may carry its species gene, which shows only when a
child has it twice.

- A legend and an ordinary kaiju give a carrier 7 times in 10. Two carriers give the
  species 1 time in 4, a legend and a carrier 1 in 3, two of the species always. As
  siblings may not breed, the legend needs children with more than one partner.
- One of a species has its own body from birth, keeps one feature through every form
  (wings, extra arms, horns or antlers) and has a small part of the legend's ability. It
  evolves like any other. The first of each is a First worth 5%.
- A carrier shows nothing. Only the species scanner, the tier after the deep scanner,
  tells, and says "carries an unknown species" until the species has been born once.
- A better scanner takes the place of the one before it in the catalog.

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
  is health. Each element is strong against two others and weak to two
  (compounds and hardening change that, see Essence).
- Every form has one ability, and a final form keeps its first form's too.
- Fighting tires a kaiju and does not use up the day. Losing costs only that.
  Winning earns essence of the first rival's element, and one point of
  potential in every stat for each fighter. Win or lose, fighters gain insight.
- Rivals follow from the game's seed and the rank, so a lost challenge can be
  prepared for. They grow without end.
- **Named rivals** (`champions.gd`, `data/champions.json`) lead every fourth challenge from
  the fourth on. Each has a name, a line about it and a mix of parts nobody else has. It
  is someone new, with a power the player has not seen while there is one, and the same
  one waits after a defeat. It is trained like any rival of its rank, pays double
  essence, and nothing explains how it came to be. After all seven they come back.
- A battle is settled and saved the moment it starts. The screen plays its log
  back, so skipping or leaving cannot change it.
- The camera follows the fights that still go on, and comes closer as they merge. When it
  is over, those left standing step up side by side in front of the fallen and roar.
- An attacker throws itself forward until its jaws, tail or hand meet the other's body, and
  the element bursts there. A blow that is dodged falls short.
- Words and numbers find room beside names, health bars and each other, go along with their
  fighter, and are gone when the result shows.
- After a challenge, battle health disappears. Each fighter's portrait shows its
  fatigue, lasting hurt and whether it can fight again. A win shows the essence
  earned and mentions potential only when the team gained some.

While a fight is watched, a bar along the bottom has everyone's face, the parts that do
most for them and their power, if they have one, filling up (`ui/fight_meters.gd`), read
from the log of the battle. When a part, form or gift makes a blow clearly harder, strikes
again or returns damage, its name is called out over its owner ("Scythes!"), at most once
in eight seconds each. The log says which trait mattered; it changes no outcome.

## Character

`mood.gd` says what each kaiju is like today. It follows from how it lives, shows in how
it moves and as a line on its card, and no number depends on it. What each place has it do is in `ACTIVITIES.md`.

- **Asleep** when it rests and is tired: it lies down, shuts its eyes and has "zz" beside
  its name. A child sleeps against a parent who rests in the same
  place; one worn out at its training rests there and never leaves its ground. Elders doze one day in three.
- **At play** when it is young, rested and at home: it chases another young one, a parent
  or its own tail.
- **Glad** or **sulking** in a training it is known to love or dislike.
- **Missing someone:** after a guard falls everyone hangs their head for a day, and
  parents, children and siblings for five.
- Having nothing to do is three dots beside the name.
- Each has a pose of its own, told apart without the words: glad holds head and tail high,
  play bows and hops, sulking turns its face away and lashes the tip of its tail, and grief
  hangs everything and hardly moves. No two move in step.
- **What it needs shows too** (`mood.needs`). A weary one at work keeps looking at the bed.
  A hurt one spares its right front limb: held up by those who walk on it, against the belly
  by the others. Two at rest in the same place who could breed look at each other.
- **Held over a training it is known to love or dislike**, it perks up or struggles where it
  stands, until it is held elsewhere or let go. Over an untried one it does nothing, so
  carrying it about finds nothing out.
- Whoever sleeps in the bed lies wholly within its rim, wings and arms folded.

## How they walk

`gait.gd` puts every foot down on a spot and keeps it there while the body passes over, so
steps are as long as the way they make. Prints, dust and the sound of a step all come from
that same moment. Speeds are set elsewhere and never follow from the legs.

## Sound

`sound.gd` plays the files in `assets/sound`. `tools/make_sounds.py` makes them all from
maths, the same every time; run it and let Godot import after changing one.

- **Roars:** a voice for each element, lower the bigger the kaiju and higher for the
  young. A compound has both its voices.
- **Blows** land with a thud and their element's own noise; powers are its noise, louder.
- **Feet** are heard as they come down, the hind ones only. The paddock from afar is a murmur, and whoever
  is looked at closely is loud, the others quieter the further off they are.
- **The end of a fight** is heard over the winners, who roar one after another and softly
  (`LAST_ROAR`). A limiter keeps many powers at once from breaking up.
- **Music:** a slow plucked theme in the paddock, drums while a fight is watched. Wind
  under both. Music and the rest have a volume each.

## Open questions

- Is losing a guard for good fair, and does it make children feel precious?
- Losing a guard at the wrong moment can set a small paddock back weeks. Too much?
- Are the kaiju interesting and varied enough to collect?
- Body parts change how a kaiju fights, a little. How much more could they, before
  bodies stop being chosen for their looks?
