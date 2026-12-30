extends RefCounted
## What a kaiju is born with. Each body slot carries two genes: the one that
## shows and a hidden one it can still pass on, so a grandparent's horns can
## return. Measurements blend. Rules code: every roll uses the given generator.
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")

const SYLLABLES: Dictionary = {
	"fire": ["Ig", "Pyr", "Cin", "Vul", "Ash"], "water": ["Mar", "Ner", "Tid", "Aby", "Lev"],
	"electric": ["Vol", "Zar", "Rai", "Teg", "Ark"], "nature": ["Thor", "Mos", "Bri", "Oro", "Syl"],
	"ice": ["Gla", "Kry", "Fro", "Bor", "Hie"], "void": ["Nyx", "Umb", "Xal", "Mor", "Vex"],
	"poison": ["Tox", "Vir", "Mia", "Ven", "Bel"],
}
const MIDDLES: Array[String] = ["a", "o", "ra", "do", "mi", "tha", "ku", "ro"]
const ENDINGS: Array[String] = ["zor", "gon", "dra", "rax", "thos", "nak", "mora", "zilla", "don", "gur"]

var name: String = ""
var generation: int = 0
## slot -> [shown part, hidden part]
var slots: Dictionary = {}
## [shown element, hidden element]
var element: Array = []
## Which of the element's hide colours, and a small hue shift.
var hide: int = 0
var tint: float = 0.0
var shape: Dictionary = {}
## stat -> growth potential, 0 to 100
var potential: Dictionary = {}
var seed_value: int = 0
## How much essence of its own element it holds, some of it inherited, and
## element -> how far it is hardened to it, 0 to 1 (see attune.gd).
var attuned: float = 0.0
var resist: Dictionary = {}
## slot -> "A" or "B", alone or with "hidden" or "acquired", or "mutation",
## for a bred kaiju.
var origins: Dictionary = {}
## The same for the gene that does not show.
var hidden_origins: Dictionary = {}


static func _blank() -> RefCounted:
	return load("res://scripts/rules/genome.gd").new()


static func wild(rng: RandomNumberGenerator) -> RefCounted:
	var it: RefCounted = _blank()
	it.seed_value = rng.randi()
	it.element = [_pick(Genes.data().elements.keys(), rng), _pick(Genes.data().elements.keys(), rng)]
	it.hide = rng.randi_range(0, 2)
	it.tint = rng.randf_range(-0.03, 0.03)
	for slot in Genes.SLOTS:
		it.slots[slot] = [_pick(Genes.rolled_parts(slot), rng), _pick(Genes.rolled_parts(slot), rng)]
	for slot in Genes.RARE:
		it.slots[slot] = ["none", "none"]
	var frame: Dictionary = Genes.data().frames[_pick(Genes.data().frames.keys(), rng)]
	for key in Genes.SHAPE:
		it.shape[key] = float(frame[key]) * (1.0 if key == "plant" else rng.randf_range(0.86, 1.16))
	var start: Array = Genes.breeding("potential_start")
	for stat in Genes.STATS:
		it.potential[stat] = rng.randi_range(int(start[0]), int(start[1]))
	it.name = _make_name(it.element[0], rng)
	return it


## A child of `a` and `b`, as `Kaiju.heritage` gives them. `raised_a` and `raised_b` (0 to 1) say how fully
## each parent was raised, which lifts the child's potential.
static func breed(a: RefCounted, b: RefCounted, raised_a: float, raised_b: float, rng: RandomNumberGenerator) -> RefCounted:
	var it: RefCounted = _blank()
	it.seed_value = rng.randi()
	it.generation = maxi(a.generation, b.generation) + 1
	var mutation: float = Genes.breeding("mutation_chance")
	for slot in Genes.SLOTS:
		it.slots[slot] = _inherit(it, slot, a.slots[slot], b.slots[slot], Genes.rolled_parts(slot), mutation, rng)
	it.element = _inherit(it, "element", a.element, b.element, Genes.data().elements.keys(), mutation * 0.5, rng)
	var from: RefCounted = a if rng.randf() < 0.5 else b
	it.hide = from.hide
	it.tint = clampf(lerpf(a.tint, b.tint, rng.randf()) + rng.randf_range(-0.015, 0.015), -0.06, 0.06)
	var wobble: float = Genes.breeding("shape_mutation")
	# Stance is one decision, so posture and planted arms always agree.
	var stance: float = rng.randf()
	for key in Genes.SHAPE:
		var mix: float = stance if key in ["pitch", "plant"] else clampf(rng.randf_range(-0.25, 1.25), 0.0, 1.0)
		it.shape[key] = lerpf(a.shape[key], b.shape[key], mix)
		if key != "plant":
			it.shape[key] *= 1.0 + rng.randf_range(-wobble, wobble)
	it.shape["plant"] = roundf(it.shape["plant"])
	var gain: Array = Genes.breeding("potential_gain")
	var raised: float = (raised_a + raised_b) * 0.5 * float(Genes.breeding("raised_bonus"))
	for stat in Genes.STATS:
		var high: float = maxf(a.potential[stat], b.potential[stat])
		var low: float = minf(a.potential[stat], b.potential[stat])
		var base: float = lerpf(low, high, Genes.breeding("potential_better_parent"))
		it.potential[stat] = clampi(roundi(base + raised + rng.randi_range(int(gain[0]), int(gain[1]))), 1, 100)
	it.name = _make_name(it.element[0], rng)
	# What is inside follows from the child's own seed.
	var inner := RandomNumberGenerator.new()
	inner.seed = hash([it.seed_value, "inner"])
	for slot in Genes.RARE:
		it.slots[slot] = _inherit(it, slot, a.slots[slot], b.slots[slot], [], 0.0, inner)
		if it.slots[slot][0] == "none":
			it.origins.erase(slot)
	Attune.inherit(it, a, b)
	return it


## One gene from each parent, usually the first it carries. A parent changed by
## its life carries three: what it became, then its two birth genes. Which of
## the parents' two shows is a coin toss.
static func _inherit(it: RefCounted, slot: String, from_a: Array, from_b: Array, pool: Array, mutation: float, rng: RandomNumberGenerator) -> Array:
	var hidden: float = Genes.breeding("hidden_gene_chance")
	var pick_a: int = rng.randi_range(1, from_a.size() - 1) if rng.randf() < hidden else 0
	var pick_b: int = rng.randi_range(1, from_b.size() - 1) if rng.randf() < hidden else 0
	var pair: Array = [from_a[pick_a], from_b[pick_b]]
	var notes: Array = ["A" + _origin(from_a, pick_a), "B" + _origin(from_b, pick_b)]
	if rng.randf() < 0.5:
		pair.reverse()
		notes.reverse()
	if rng.randf() < mutation:
		pair[0] = _pick(pool, rng)
		notes[0] = "mutation"
	it.origins[slot] = notes[0]
	it.hidden_origins[slot] = notes[1]
	return pair


static func _origin(genes: Array, picked: int) -> String:
	var extra: int = genes.size() - 2
	if picked < extra:
		return " acquired"
	return " hidden" if picked == genes.size() - 1 else ""


static func _pick(from: Array, rng: RandomNumberGenerator) -> Variant:
	return from[rng.randi_range(0, from.size() - 1)]


static func _make_name(element_id: String, rng: RandomNumberGenerator) -> String:
	var middle: String = _pick(MIDDLES, rng) if rng.randf() < 0.6 else ""
	return _pick(SYLLABLES[Genes.makeup(element_id)[0]], rng) + middle + _pick(ENDINGS, rng)


func part(slot: String) -> String:
	return slots[slot][0]


## The body frame this shape is closest to.
func frame_name() -> String:
	var best: String = ""
	var best_distance: float = INF
	for id: String in Genes.data().frames:
		var frame: Dictionary = Genes.data().frames[id]
		var distance: float = 0.0
		for key in ["torso", "chest", "arm", "leg", "tail", "neck"]:
			distance += absf(shape[key] / float(frame[key]) - 1.0)
		distance += absf(shape.pitch - float(frame.pitch)) / 25.0
		distance += absf(shape.plant - float(frame.plant))
		if distance < best_distance:
			best_distance = distance
			best = frame.name
	return best


func snapshot() -> Dictionary:
	return {"name": name, "generation": generation, "slots": slots.duplicate(true),
		"element": element.duplicate(), "hide": hide, "tint": tint, "shape": shape.duplicate(),
		"potential": potential.duplicate(), "seed": seed_value, "origins": origins.duplicate(), "hidden_origins": hidden_origins.duplicate(),
		"attuned": attuned, "resist": resist.duplicate()}


static func from_snapshot(data: Dictionary) -> RefCounted:
	var it: RefCounted = _blank()
	it.name = data.name
	it.generation = int(data.generation)
	it.slots = data.slots.duplicate(true)
	it.element = data.element.duplicate()
	it.hide = int(data.hide)
	it.tint = float(data.tint)
	for key: String in data.shape:
		it.shape[key] = float(data.shape[key])
	for stat: String in data.potential:
		it.potential[stat] = int(data.potential[stat])
	it.seed_value = int(data.seed)
	it.origins = data.origins.duplicate()
	it.hidden_origins = data.hidden_origins.duplicate()
	it.attuned = float(data.attuned)
	for id: String in data.resist:
		it.resist[id] = float(data.resist[id])
	return it


## Why a saved genome cannot be used; empty when it can.
static func problems(data: Variant) -> Array[String]:
	if not data is Dictionary:
		return ["a kaiju is not an object"]
	var errors: Array[String] = []
	for key: String in ["name", "generation", "slots", "element", "hide", "tint", "shape", "potential", "seed", "origins", "hidden_origins", "attuned", "resist"]:
		if not data.has(key):
			errors.append("a kaiju has no %s" % key)
	if not errors.is_empty():
		return errors
	for key: String in ["slots", "shape", "potential", "origins", "hidden_origins", "resist"]:
		if not data[key] is Dictionary:
			return ["a kaiju's %s is not an object" % key]
	for slot in Genes.SLOTS + Genes.RARE:
		if not _pair_in(data.slots.get(slot), Genes.parts(slot)):
			errors.append("a kaiju's %s genes are unknown" % slot)
	if not _pair_in(data.element, Genes.data().elements.keys() + Genes.data().compounds.keys()):
		errors.append("a kaiju's element is unknown")
	for key in Genes.SHAPE:
		if not _number(data.shape.get(key)):
			errors.append("a kaiju's %s is not a number" % key)
	for stat in Genes.STATS:
		if not _number(data.potential.get(stat)):
			errors.append("a kaiju's %s potential is not a number" % stat)
	for key: String in ["generation", "tint", "seed", "hide", "attuned"]:
		if not _number(data[key]):
			errors.append("a kaiju's %s is not a number" % key)
	if not Attune.is_shares(data.resist) or (errors.is_empty() and data.attuned < 0):
		errors.append("a kaiju's strength in its element is damaged")
	if errors.is_empty() and (int(data.hide) < 0 or int(data.hide) > 2):
		errors.append("a kaiju's hide is unknown")
	return errors


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


static func _pair_in(value: Variant, allowed: Array) -> bool:
	return value is Array and value.size() == 2 and value[0] in allowed and value[1] in allowed


## A surface detail only. The two inherited genes remain the entire back slot.
func back_variation() -> Dictionary:
	if origins.get("back", "") == "mutation" or not origins.has("back") or not hidden_origins.has("back"):
		return {}
	for row: Dictionary in Genes.data().variations:
		if slots.back == [row.shown, row.hidden]:
			return row
	return {}
