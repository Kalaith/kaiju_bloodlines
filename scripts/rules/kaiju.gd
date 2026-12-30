extends RefCounted
## One kaiju: its genome, how it has been raised so far, and its days.
const Machines = preload("res://scripts/rules/machines.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Life = preload("res://scripts/rules/life.gd")
const Looks = preload("res://scripts/rules/looks.gd")
const WildEggs = preload("res://scripts/rules/wild_eggs.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")

## Regular jobs, alongside the facilities. A rampage is for one
## day, so it is not a job (see `run.party`).
const JOBS: Array[String] = ["power", "guard", "reflex", "endurance", "watch", "rest"]

const NAME_LIMIT: int = 16

var genome: RefCounted
## 0 newborn, 1 fully grown.
var growth: float = 1.0
## stat -> 0 to 1, how hard it was trained in each. Shapes the adult body.
var raised: Dictionary = {"power": 0.0, "guard": 0.0, "reflex": 0.0, "endurance": 0.0}
## The forms it has evolved through, in order.
var forms: Array[String] = []
## The element or compound it turned into, or "" while it is what it was born.
var turned: String = ""
## element -> its share of what this kaiju is made of; together 1. It moves
## with everything it meets (see attune.gd).
var blend: Dictionary = {}
## How hurt it is by an element that beats its own, 0 to 100. It heals.
var wound: float = 0.0
## Set by the game; 0 in the lab.
var id: int = 0
var parents: Array[int] = []
var age: int = 0
var fatigue: int = 0
var job: String = "rest"
## What it learned from living rather than training. It makes evolving likelier
## and is spent by it.
var insight: float = 0.0
## How far past its final form it has come. There is no last realm.
var realm: int = 0
## One from each realm; the same one again adds up.
var gifts: Array[String] = []
## What has been found out about it by living with it (see knowledge.gd).
var known: Array[String] = []
## Parts its life and its realms gave it, in order: {slot, part, stage (how many
## forms it had), realm} (see growth.gd).
var grown: Array[Dictionary] = []
## The legend it became, or "" (see legends.gd).
## How it looked at the turns of its life (see looks.gd).
var looks: Array[Dictionary] = []
## Who laid it out in the wilds, unknown to the lab, and the region its egg was
## found in, or "" (see wild_eggs.gd).
var kin: Array[int] = []
var found: String = ""
var legend: String = ""
## The named boss it is, or "" (see boss.gd). Never one of the paddock, never saved.
var boss: String = ""
## Whether its second organ has woken.
var woken: bool = false
## What it has lived through (see life.gd).
var life: Dictionary = {}
## How many times as strong its bloodline made it.
var blood: float = 1.0


static func make(from: RefCounted, grown: float = 1.0) -> RefCounted:
	var it: RefCounted = load("res://scripts/rules/kaiju.gd").new()
	it.genome = from
	it.growth = grown
	it.blend = Attune.birth(from)
	return it


## Names are part of the existing genome snapshot. Kinship uses permanent ids.
static func valid_name(value: String) -> bool:
	var clean: String = value.strip_edges()
	if clean.is_empty() or clean.length() > NAME_LIMIT:
		return false
	var visible := RegEx.create_from_string(r"[^\p{C}\p{Z}]")
	var control := RegEx.create_from_string(r"[\p{Cc}\p{Zl}\p{Zp}]")
	return visible.search(clean) != null and control.search(clean) == null


func rename(value: String) -> bool:
	if not valid_name(value):
		return false
	genome.name = value.strip_edges()
	return true


## Its present form, or "" before it evolves.
func form() -> String:
	return "" if forms.is_empty() else forms[-1]


func element() -> String:
	return genome.element[0] if turned == "" else turned


## The element that shows on its whole body, or "": it turned into it, or it
## holds much of its own.
func manifest() -> String:
	return element() if turned != "" or genome.attuned >= Balance.number("essence.shows_at") else ""


func next_forms() -> Array[String]:
	return Genes.forms_after(form())


## Stats still too low for `id`; empty when its training is enough.
func missing(id: String) -> Array[String]:
	var short: Array[String] = []
	for stat: String in Genes.form(id).needs:
		if raised[stat] < float(Genes.form(id).needs[stat]) - 0.001:
			short.append(stat)
	return short


## Whether its element and organs let it take a form. Most forms are for anyone;
## an elemental one is only for a kaiju that element shows on.
func fits(id: String) -> bool:
	return has_organs(id) and Genes.suits(id, manifest())


## Whether the organs a form asks for all work in it, or `asleep`, are in it.
func has_organs(id: String, asleep: bool = false) -> bool:
	var have: Array[String] = [organ(), sleeping_organ() if asleep else second_organ()]
	for one: String in Genes.form(id).get("organs", []):
		if one not in have:
			return false
		have.erase(one)
	return true


## The next forms one of its element could come to, for those raised elsewhere.
func forms_in_reach() -> Array[String]:
	return next_forms().filter(func(id: String) -> bool: return has_organs(id) and Genes.suits(id, element()))


func can_evolve(id: String) -> bool:
	return growth >= 1.0 and id in next_forms() and missing(id).is_empty() and fits(id)


## Close to a form its kind does not usually take: of the right element and
## organs or trained for it, but not both.
func is_near_rare_form() -> bool:
	return is_adult() and next_forms().any(func(id: String) -> bool:
		if not Genes.is_rare(id) or can_evolve(id):
			return false
		var trained: bool = missing(id).is_empty()
		var nearly: bool = has_organs(id, true)
		if Genes.form(id).has("element"):
			var asked: Array = Genes.makeup(Genes.form(id).element)
			nearly = nearly and asked.all(func(one: String) -> bool: return blend.get(one, 0.0) >= 0.3 / asked.size())
		return (fits(id) and training() >= capacity() * 0.6) or (trained and nearly))


# --- powers ---

## The organ it has, asleep while it is young, or "none".
func organ() -> String:
	return parts()[Powers.SLOT]


## The organ in its genes that does not work: the hidden one, or the one it was
## born with where a form or its life gave it another. Two of one power would
## be no use, but two hearts are.
func sleeping_organ() -> String:
	var genes: Array = genome.slots[Powers.SLOT]
	var given: bool = grown.any(func(one: Dictionary) -> bool: return one.slot == Powers.SLOT) \
			or forms.any(func(one: String) -> bool: return Genes.form(one).parts.has(Powers.SLOT))
	for gene: String in genes if given else [genes[1]]:
		if gene != "none" and not (Powers.is_power(gene) and gene == organ()):
			return gene
	return "none"


## The organ working beside the first since it woke, or "none".
func second_organ() -> String:
	return sleeping_organ() if woken else "none"


## Every power it can use, its first organ's first. None while it is young.
func powers() -> Array[String]:
	var found: Array[String] = []
	if is_adult():
		for one: String in [organ(), second_organ()]:
			if Powers.is_power(one):
				found.append(one)
	return found


## Its main power, or "" while it has none or is too young for it.
func power() -> String:
	var all: Array[String] = powers()
	return "" if all.is_empty() else all[0]


## 1 for a kaiju whose own evolution founded it, less for one born with it.
func power_strength(which: String = power()) -> float:
	if which == "":
		return 0.0
	var own: bool = forms.any(func(one: String) -> bool: return Genes.form(one).parts.get(Powers.SLOT, "") == which)
	return 1.0 if own else float(Powers.data().inherited)


func evolve(id: String) -> bool:
	if not can_evolve(id):
		return false
	forms.append(id)
	insight = 0.0
	return true


## Whether anything but insight or luck stands between it and the next realm.
func is_at_the_edge() -> bool:
	return is_adult() and not forms.is_empty() and next_forms().is_empty() and has_peaked()


func can_ascend() -> bool:
	return is_at_the_edge() and insight >= Realm.needed(realm)


## Into the next realm: stronger and changed, with much to train anew.
func ascend(gift: String) -> bool:
	if not can_ascend():
		return false
	enter_realm(gift)
	insight = 0.0
	for stat in Genes.STATS:
		raised[stat] *= float(Realm.data().training_kept)
	return true


## One realm further, with its gift and what that does to its body.
func enter_realm(gift: String) -> void:
	realm += 1
	gifts.append(gift)
	Growth.enter_realm(self)


## The chance to evolve on a night when it could. Insight a breakthrough needs
## anyway does not count towards it.
func evolve_chance() -> float:
	var spare: float = insight - (Realm.needed(realm) if next_forms().is_empty() else 0.0)
	return minf(Balance.number("evolve_chance") + maxf(spare, 0.0) * Balance.number("insight_chance"), Balance.number("evolve_chance_most"))


## A strong bloodline learns faster.
func learn(much: float) -> void:
	insight += much * blood


## What it is now: "Poison Hydra", or "Ice Stalker" before it evolves.
func species() -> String:
	if boss != "":
		return Boss.one(boss).title
	var body: String = genome.frame_name() if form() == "" else String(Genes.form(form()).name)
	var kin: String = Legends.species_of(genome)
	if legend != "":
		body = Legends.one(legend).name
	elif kin != "":
		body = Legends.one(kin).species + ("" if form() == "" else " " + body)
	return ("" if realm == 0 else "Realm %d " % realm) + ("" if legend != "" else Genes.element(element()).name + " ") + body


## This kaiju as it would be in form `id`, trained just as that asks and
## having passed through every form before it.
func imagined(id: String) -> RefCounted:
	var it: RefCounted = from_snapshot(snapshot())
	it.growth = 1.0
	it.forms.clear()
	var step: String = id
	while step != "":
		it.forms.push_front(step)
		for stat: String in Genes.form(step).needs:
			it.raised[stat] = maxf(it.raised[stat], float(Genes.form(step).needs[stat]))
		step = Genes.form(step).after
	if Genes.form(id).has("organs"):
		var asked: Array = Genes.form(id).organs
		it.genome.slots[Powers.SLOT] = [asked[0], asked[-1]]
		it.woken = asked.size() > 1
	if not it.forms_fit():
		Attune.turn(it, Genes.form(id).element)
	return it


## Whether it is of the element its form asks for.
func forms_fit() -> bool:
	return forms.all(func(id: String) -> bool: return Genes.suits(id, element()))


## The part it has in every slot now: over what it was born with, what its life,
## its forms and its realms gave it, in the order they came.
func parts() -> Dictionary:
	var found: Dictionary = {}
	for slot: String in genome.slots:
		found[slot] = genome.part(slot)
	for stage in range(forms.size() + 1):
		if stage > 0:
			found.merge(Genes.form(forms[stage - 1]).parts, true)
		for one: Dictionary in grown:
			if one.stage == stage:
				found[one.slot] = one.part
	# One feature of its species stays through every form.
	var kin: String = Legends.species_of(genome)
	if kin != "":
		found.merge(Legends.one(kin).keeps, true)
	return found


## How big it stands in the end, before realms.
func stature() -> float:
	if boss != "":
		return Boss.one(boss).size
	if legend != "":
		return Legends.one(legend).size
	return 1.0 if form() == "" else float(Genes.form(form()).size)


## The parts that do something for it: organs only once it is grown, a second
## one once it woke, and not the limbs its form's own ability is about.
func working() -> Dictionary:
	var found: Dictionary = parts()
	if not is_adult():
		found[Powers.SLOT] = "none"
	elif woken:
		found[Parts.SECOND] = second_organ()
	if form() != "" and Genes.form(form()).parts.get("limbs", "") == found.limbs:
		found.limbs = "none"
	return found


## The genome it passes on: what it turned into and its forms' parts come first,
## ahead of the two genes it was born with. For breeding only, never saved.
func heritage() -> RefCounted:
	var it: RefCounted = Genome.from_snapshot(genome.snapshot())
	if turned != "":
		it.element.push_front(turned)
	var now: Dictionary = parts()
	now.species = legend if legend != "" else genome.part("species")
	for slot: String in now:
		# A later form can cover a part grown in life. Keep it between the
		# current form and the birth genes so it can still return in a child.
		var grown_part: String = ""
		for entry: Dictionary in grown:
			if entry.slot == slot and entry.part in Genes.data().acquired:
				grown_part = entry.part
		if grown_part != "" and grown_part != now[slot]:
			it.slots[slot].push_front(grown_part)
			it.slots[slot].push_front(now[slot])
		elif now[slot] != genome.part(slot):
			it.slots[slot].push_front(now[slot])
	return it


# --- raising ---

func is_adult() -> bool:
	return growth >= 1.0


## The training it takes to best, and the one it dislikes. Fixed at birth.
func loves() -> String:
	return Genes.STATS[absi(genome.seed_value) % 4]


func dislikes() -> String:
	return Genes.STATS[(absi(genome.seed_value) % 4 + 1 + absi(genome.seed_value / 7) % 3) % 4]


## The most a stat can reach in its present form.
func ceiling(stat: String) -> int:
	var total: int = genome.potential[stat]
	for step in forms:
		total += Balance.integer("form_bonus.needed" if Genes.form(step).needs.has(stat) else "form_bonus.other")
	return total


func stat_value(stat: String) -> int:
	return roundi(raised[stat] * ceiling(stat))


## What its health and damage are multiplied by, on top of its stats.
func might() -> float:
	return Realm.might(realm) * blood


## What its blows are multiplied by for how strong its element is in it.
func elemental() -> float:
	return Attune.strength(self)


## How much of its health it can fight with while hurt.
func health_share() -> float:
	return 1.0 - Balance.number("essence.wound_health") * wound / 100.0


## All its stats together, as a rough guide to how well it fights.
func strength() -> int:
	var total: int = 0
	for stat in Genes.STATS:
		total += stat_value(stat)
	return roundi(minf(total * might() * sqrt(elemental()) * health_share(), 9e18))


## How much training, over all stats, its present form can hold.
func capacity() -> float:
	return Balance.list("train.capacity")[forms.size()]


func training() -> float:
	var total: float = 0.0
	for stat in Genes.STATS:
		total += raised[stat]
	return total


## It holds all the training it can. More of one stat costs the others.
func has_peaked() -> bool:
	return training() >= capacity() - 0.005


## What a day of it tires without any machine to help (see `run.cost_of`); for
## standing watch, what a raid would.
func cost_of(what: String) -> int:
	return 0 if what == "rest" or what not in JOBS else Balance.integer("fatigue.watch" if what == "watch" else "fatigue.train")


## Rested and given nothing to do.
func is_idle() -> bool:
	return job == "rest" and fatigue == 0


## How readily it learns today: tiredness and wounds slow it, youth helps.
func readiness() -> float:
	var much: float = 1.0 - Balance.number("train.tired_loss") * fatigue / 100.0
	much *= 1.0 - Balance.number("essence.wound_training") * wound / 100.0
	return much if is_adult() else much * Balance.number("train.young_bonus")


## The share of a stat one day's training would add. `company` is what
## sharing the place with another multiplies it by (see `run.company`).
func gain(stat: String, company: float = 1.0) -> float:
	var much: float = Balance.number("train.gain") * readiness() * company
	if stat == loves():
		much *= Balance.number("train.loved")
	elif stat == dislikes():
		much *= Balance.number("train.disliked")
	return minf(much, 1.0 - raised[stat])


## One day's training. Past its peak, the other stats give way evenly.
func train(stat: String, company: float = 1.0) -> void:
	raised[stat] += gain(stat, company)
	var over: float = training() - capacity()
	var others: float = training() - raised[stat]
	if over > 0.0 and others > 0.0:
		for other in Genes.STATS:
			if other != stat:
				raised[other] = maxf(raised[other] - over * raised[other] / others, 0.0)


## Growth from anything but training: it only fills free room, and never
## costs what was trained before.
func grow(stat: String, much: float) -> void:
	raised[stat] += clampf(minf(much, capacity() - training()), 0.0, 1.0 - raised[stat])


func raised_fully() -> float:
	var best: float = 0.0
	for stat in Genes.STATS:
		best = maxf(best, raised[stat])
	return best * growth


func snapshot() -> Dictionary:
	return {"genome": genome.snapshot(), "growth": growth, "raised": raised.duplicate(), "forms": forms.duplicate(), "turned": turned,
		"blend": blend.duplicate(), "wound": wound,
		"id": id, "parents": parents.duplicate(), "age": age, "fatigue": fatigue, "job": job,
		"insight": insight, "realm": realm, "gifts": gifts.duplicate(), "blood": blood, "known": known.duplicate(), "life": life.duplicate(),
		"grown": grown.duplicate(true), "woken": woken, "legend": legend, "looks": looks.duplicate(true), "kin": kin.duplicate(), "found": found}


static func from_snapshot(data: Dictionary) -> RefCounted:
	var it: RefCounted = make(Genome.from_snapshot(data.genome), float(data.growth))
	for stat in Genes.STATS:
		it.raised[stat] = float(data.raised[stat])
	it.forms.assign(data.forms)
	it.turned = data.turned
	it.blend.clear()
	for element_id: String in data.blend:
		it.blend[element_id] = float(data.blend[element_id])
	it.wound = float(data.wound)
	it.id = int(data.id)
	for parent: Variant in data.parents:
		it.parents.append(int(parent))
	it.age = int(data.age)
	it.fatigue = int(data.fatigue)
	it.job = data.job
	it.insight = float(data.insight)
	it.realm = int(data.realm)
	it.gifts.assign(data.gifts)
	it.blood = float(data.blood)
	it.known.assign(data.known)
	for one: Dictionary in data.grown:
		it.grown.append({"slot": one.slot, "part": one.part, "stage": int(one.stage), "realm": int(one.realm)})
	it.woken = data.woken
	it.legend = data.legend
	it.looks = Looks.restore(data.looks)
	it.kin.assign(WildEggs.whole(data.kin))
	it.found = data.found
	for what: String in data.life:
		it.life[what] = int(data.life[what])
	return it


static func problems(data: Variant) -> Array[String]:
	if not data is Dictionary or not data.get("raised") is Dictionary or not data.get("forms") is Array \
			or not Genome._number(data.get("growth")):
		return ["a kaiju's upbringing is damaged"]
	for stat in Genes.STATS:
		if not Genome._number(data.raised.get(stat)):
			return ["a kaiju's training is damaged"]
	if not Life.is_sound(data.get("life")):
		return ["a kaiju's life is damaged"]
	if not Growth.is_sound(data.get("grown")) or not data.get("woken") is bool:
		return ["what a kaiju has grown is damaged"]
	if not WildEggs.is_kin(data.get("kin"), data.get("found")):
		return ["where a kaiju was found is damaged"]
	if not Looks.is_sound(data.get("looks"), Growth.is_sound):
		return ["how a kaiju looked is damaged"]
	if not data.get("legend") is String or (data.legend != "" and not Legends.exists(data.legend)):
		return ["a kaiju's legend is unknown"]
	var before: String = ""
	for id: Variant in data.forms:
		if not id is String or not Genes.data().forms.has(id) or Genes.form(id).after != before:
			return ["a kaiju's forms are damaged"]
		before = id
	if not data.get("turned") is String or (data.turned != "" and not Genes.has_element(data.turned)):
		return ["a kaiju's element is unknown"]
	if not Attune.problems(data.get("blend")).is_empty():
		return Attune.problems(data.get("blend"))
	for key: String in ["id", "age", "fatigue", "insight", "realm", "blood", "wound"]:
		if not Genome._number(data.get(key)) or data[key] < 0:
			return ["a kaiju's %s is damaged" % key]
	if not data.get("gifts") is Array or not data.gifts.all(func(gift: Variant) -> bool: return Realm.data().gifts.has(gift)):
		return ["a kaiju's gifts are unknown"]
	if not data.get("known") is Array or not data.known.all(Knowledge.is_known):
		return ["what is known of a kaiju is damaged"]
	if not data.get("job") is String or (data.job not in JOBS and data.job not in Machines.FACILITIES):
		return ["a kaiju's job is unknown"]
	if not data.get("parents") is Array or not data.parents.all(Genome._number):
		return ["a kaiju's parents are damaged"]
	return Genome.problems(data.get("genome"))
