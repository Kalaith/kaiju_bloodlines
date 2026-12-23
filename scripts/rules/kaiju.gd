extends RefCounted
## One kaiju in the lab: its genome, and how it has been raised so far.
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")

var genome: RefCounted
## 0 newborn, 1 fully grown.
var growth: float = 1.0
## stat -> 0 to 1, how hard it was trained in each. Shapes the adult body.
var raised: Dictionary = {"power": 0.0, "guard": 0.0, "reflex": 0.0, "endurance": 0.0}
## The forms it has evolved through, in order.
var forms: Array[String] = []
## The element it was fed, or "" while it is only what it was born.
var fed: String = ""


static func make(from: RefCounted, grown: float = 1.0) -> RefCounted:
	var it: RefCounted = load("res://scripts/rules/kaiju.gd").new()
	it.genome = from
	it.growth = grown
	return it


## Its present form, or "" before it evolves.
func form() -> String:
	return "" if forms.is_empty() else forms[-1]


func element() -> String:
	return genome.element[0] if fed == "" else fed


func next_forms() -> Array[String]:
	return Genes.forms_after(form())


## Stats still too low for `id`; empty when its training is enough.
func missing(id: String) -> Array[String]:
	var short: Array[String] = []
	for stat: String in Genes.form(id).needs:
		if raised[stat] < float(Genes.form(id).needs[stat]) - 0.001:
			short.append(stat)
	return short


func can_evolve(id: String) -> bool:
	return growth >= 1.0 and id in next_forms() and missing(id).is_empty()


func evolve(id: String) -> bool:
	if not can_evolve(id):
		return false
	forms.append(id)
	return true


## What it is now: "Poison Hydra", or "Ice Stalker" before it evolves.
func species() -> String:
	var body: String = genome.frame_name() if form() == "" else String(Genes.form(form()).name)
	return "%s %s" % [Genes.element(element()).name, body]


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
	return it


## The genome it passes on: its fed element and its forms' parts come first,
## ahead of the two genes it was born with. For breeding only, never saved.
func heritage() -> RefCounted:
	var it: RefCounted = Genome.from_snapshot(genome.snapshot())
	if fed != "" and fed != genome.element[0]:
		it.element.push_front(fed)
	var parts: Dictionary = {}
	for id in forms:
		parts.merge(Genes.form(id).parts, true)
	for slot: String in parts:
		if parts[slot] != genome.part(slot):
			it.slots[slot].push_front(parts[slot])
	return it


func raised_fully() -> float:
	var best: float = 0.0
	for stat in Genes.STATS:
		best = maxf(best, raised[stat])
	return best * growth


func snapshot() -> Dictionary:
	return {"genome": genome.snapshot(), "growth": growth, "raised": raised.duplicate(), "forms": forms.duplicate(), "fed": fed}


static func from_snapshot(data: Dictionary) -> RefCounted:
	var it: RefCounted = make(Genome.from_snapshot(data.genome), float(data.growth))
	for stat in Genes.STATS:
		it.raised[stat] = float(data.raised[stat])
	it.forms.assign(data.forms)
	it.fed = data.fed
	return it


static func problems(data: Variant) -> Array[String]:
	if not data is Dictionary or not data.get("raised") is Dictionary or not data.get("forms") is Array \
			or not Genome._number(data.get("growth")):
		return ["a kaiju's upbringing is damaged"]
	for stat in Genes.STATS:
		if not Genome._number(data.raised.get(stat)):
			return ["a kaiju's training is damaged"]
	var before: String = ""
	for id: Variant in data.forms:
		if not id is String or not Genes.data().forms.has(id) or Genes.form(id).after != before:
			return ["a kaiju's forms are damaged"]
		before = id
	if not data.get("fed") is String or (data.fed != "" and not Genes.data().elements.has(data.fed)):
		return ["a kaiju's fed element is unknown"]
	return Genome.problems(data.get("genome"))
