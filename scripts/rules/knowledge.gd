extends RefCounted
## What the player has found out. Some is learned by living with a kaiju, which
## it carries itself (`Kaiju.known`): what it likes once it has tried it, a hidden
## gene once a child shows it. What forms do in a fight is learned once for all
## (`run.seen`). Machines show the rest, for everyone. Dangers are never hidden.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const SCALES: String = "scales"
const METER: String = "meter"
const SCANNER: String = "scanner"
const DEEP_SCANNER: String = "scanner2"
const SPECIES_SCANNER: String = "scanner3"
const GENE: String = "gene:"
const POWER: String = "power:"
const LEGEND: String = "legend:"
const PART: String = "part:"


## Whether what training a stat is like for it is known.
static func tried(kaiju: RefCounted, stat: String) -> bool:
	return stat in kaiju.known


## Whether a day's gain in a stat can be told: its potential and its taste for
## it both show in that number.
static func can_foretell(kaiju: RefCounted, stat: String) -> bool:
	return tried(kaiju, stat)


## Whether its card already says that a change is due: it is full and may evolve, it
## stands before a new realm, or its colours will not settle. Which forms are open to
## it, or that a rare one is, is never part of this.
static func is_due(kaiju: RefCounted) -> bool:
	return (kaiju.has_peaked() and (kaiju.can_ascend() or not kaiju.is_at_the_edge())) or Attune.is_changing(kaiju)


static func hidden_gene(run: RefCounted, kaiju: RefCounted, slot: String) -> bool:
	if slot == "species":
		return SPECIES_SCANNER in run.machines
	return (DEEP_SCANNER if slot in Genes.INNER else SCANNER) in run.machines or GENE + slot in kaiju.known


## Whether what is inside it is known: it wakes when it is grown.
static func organ(run: RefCounted, kaiju: RefCounted) -> bool:
	return kaiju.is_adult() or DEEP_SCANNER in run.machines


## A day on a ground shows whether it likes it. Returns "loves", "dislikes",
## "" when it does not care, or "" when that was known.
static func try_out(kaiju: RefCounted, stat: String) -> String:
	if tried(kaiju, stat):
		return ""
	kaiju.known.append(stat)
	if stat == kaiju.loves():
		return "loves"
	return "dislikes" if stat == kaiju.dislikes() else ""


## What it may pass on, as far as is known: slot -> {shown (ids: what it has now,
## then what it was born with), hidden (ids), unknown (whether there may be more)}.
static func passes_on(run: RefCounted, kaiju: RefCounted) -> Dictionary:
	var found: Dictionary = {}
	var heritage: RefCounted = kaiju.heritage()
	for slot: String in Genes.SLOTS + Genes.RARE + ["element"]:
		var genes: Array = heritage.element if slot == "element" else heritage.slots[slot]
		var known: bool = hidden_gene(run, kaiju, slot)
		var row: Dictionary = {"shown": [], "hidden": [], "unknown": not known}
		for i in range(genes.size()):
			# A later form can cover a part grown earlier in life.
			var hidden: bool = i == genes.size() - 1 or (genes.size() > 3 and i == 1)
			if genes[i] in row.shown or genes[i] in row.hidden or (hidden and not known):
				continue
			row["hidden" if hidden else "shown"].append(genes[i])
		found[slot] = row
	return found


## A child shows what its parents carried unseen. Returns [{parent, slot, gene}]
## for what nobody knew. What is inside a child shows only once it is grown.
static func read_child(run: RefCounted, child: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for slot: String in child.genome.origins:
		# Nobody can see a species in one that only carries it.
		if slot == "species" or (slot in Genes.INNER) != child.is_adult() or child.parents.size() < 2:
			continue
		var origin: String = child.genome.origins[slot]
		if not origin.ends_with("hidden"):
			continue
		var parent: RefCounted = run.anyone(child.parents[0 if origin.begins_with("A") else 1])
		if parent == null or hidden_gene(run, parent, slot):
			continue
		parent.known.append(GENE + slot)
		found.append({"parent": parent, "slot": slot, "gene": child.genome.element[0] if slot == "element" else child.genome.part(slot)})
	return found


## Everyone's forms in a battle are seen at work.
static func watch(run: RefCounted, fighters: Array) -> void:
	for kaiju: RefCounted in fighters:
		for form: String in kaiju.forms:
			if form not in run.seen:
				run.seen.append(form)
		if kaiju.legend != "" and LEGEND + kaiju.legend not in run.seen:
			run.seen.append(LEGEND + kaiju.legend)
		var parts: Dictionary = kaiju.parts()
		for slot: String in Parts.data():
			if part_key(slot, parts[slot]) not in run.seen:
				run.seen.append(part_key(slot, parts[slot]))
		if part_key(Powers.SLOT, kaiju.second_organ()) not in run.seen:
			run.seen.append(part_key(Powers.SLOT, kaiju.second_organ()))
		for power: String in kaiju.powers():
			if POWER + power not in run.seen:
				run.seen.append(POWER + power)


static func part_key(slot: String, part: String) -> String:
	return PART + slot + ":" + part


static func is_seen(value: Variant) -> bool:
	if value is String and value.begins_with(PART):
		var named: PackedStringArray = value.trim_prefix(PART).split(":")
		return named.size() == 2 and not Parts.one(named[0], named[1]).is_empty()
	if value is String and value.begins_with(LEGEND):
		return value.trim_prefix(LEGEND) in Genes.parts("species")
	return value is String and (Genes.data().forms.has(value) or (value.begins_with(POWER) and Powers.is_power(value.trim_prefix(POWER))))


## A word for a growth potential, without the number.
static func word(potential: float) -> String:
	for step: Array in [[45.0, "potential_modest"], [60.0, "potential_ordinary"], [75.0, "potential_promising"], [90.0, "potential_remarkable"]]:
		if potential < step[0]:
			return step[1]
	return "potential_extraordinary"


static func overall(genome: RefCounted) -> float:
	var total: float = 0.0
	for stat in Genes.STATS:
		total += genome.potential[stat]
	return total / Genes.STATS.size()


static func is_known(value: Variant) -> bool:
	return value is String and (value in Genes.STATS or (value.begins_with(GENE) and value.trim_prefix(GENE) in Genes.SLOTS + Genes.RARE + ["element"]))


## Only the body in front of us can be observed. An egg has no Book entry.
static func visible_back(kaiju: RefCounted) -> Dictionary:
	if kaiju.parents.size() != 2 or kaiju.parts().back != kaiju.genome.part("back"):
		return {}
	return kaiju.genome.back_variation()
