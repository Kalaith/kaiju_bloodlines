extends RefCounted
## What a kaiju is made of and how essence changes it. It is born by its genes
## as a blend of elements, and everything it meets pulls that blend: essence it
## absorbs, whom it trains beside and whom it fights. Once the blend points at
## another element, or at a compound of two, it may turn into that at night.
## More of its own element makes it stronger; an element that beats it hurts,
## and hardens it. Rules code: every roll uses the given generator.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Battle = preload("res://scripts/rules/battle.gd")


## The blend a genome is born as: mostly the element that shows.
static func birth(genome: RefCounted) -> Dictionary:
	var blend: Dictionary = {}
	for i in range(2):
		_add(blend, genome.element[i], [0.75, 0.25][i])
	return blend


static func _add(blend: Dictionary, id: String, share: float) -> void:
	var parts: Array = Genes.makeup(id)
	for part: String in parts:
		blend[part] = blend.get(part, 0.0) + share / parts.size()


## Its elements, the largest share first.
static func order(blend: Dictionary) -> Array:
	var ids: Array = blend.keys()
	# By name when even, so a loaded game sorts the same.
	ids.sort_custom(func(a: String, b: String) -> bool: return a < b if is_equal_approx(blend[a], blend[b]) else blend[a] > blend[b])
	return ids


## The element or compound its blend points at, or "" when it is a muddle.
static func leaning(kaiju: RefCounted) -> String:
	var ids: Array = order(kaiju.blend)
	if kaiju.blend[ids[0]] >= Balance.number("essence.pure"):
		return ids[0]
	if ids.size() > 1 and kaiju.blend[ids[1]] >= Balance.number("essence.mixed"):
		return Genes.compound(ids[0], ids[1])
	return ""


static func is_changing(kaiju: RefCounted) -> bool:
	return leaning(kaiju) not in ["", kaiju.element()]


## How badly an element hurts it now, 0 to 1. Resistance takes it away.
static func harm(kaiju: RefCounted, element: String) -> float:
	return maxf(Battle.match_up(element, kaiju.element(), kaiju.genome.resist), 0.0)


## Meets `much` essence of an element or compound. Returns the elements it can
## no longer be hurt by since.
static func expose(kaiju: RefCounted, element: String, much: float, gentle: bool = false) -> Array[String]:
	var hardened: Array[String] = []
	var parts: Array = Genes.makeup(element)
	much *= Parts.worth(kaiju.working(), "absorb")
	for part: String in parts:
		if _absorb(kaiju, part, much / parts.size(), gentle):
			hardened.append(part)
	return hardened


static func _absorb(kaiju: RefCounted, element: String, much: float, gentle: bool) -> bool:
	var genome: RefCounted = kaiju.genome
	var clashes: bool = Battle.match_up(element, kaiju.element()) > 0.0
	var pull: float = Balance.number("essence.step") * much
	if element in Genes.makeup(genome.element[0]) + Genes.makeup(genome.element[1]):
		pull *= Balance.number("essence.affinity")
	if clashes:
		pull *= Balance.number("essence.clash")
	_pull(kaiju.blend, element, minf(pull, 0.9))
	if element in Genes.makeup(kaiju.element()):
		genome.attuned += much
		kaiju.learn(much * Balance.number("essence.insight"))
	if gentle or not clashes:
		return false
	kaiju.wound = minf(kaiju.wound + harm(kaiju, element) * much * Balance.number("essence.wound"), 100.0)
	var before: float = genome.resist.get(element, 0.0)
	genome.resist[element] = minf(before + much * Balance.number("essence.hardening"), 1.0)
	return before < 1.0 and genome.resist[element] >= 1.0


## A controlled bath changes the blend without the strength or harm of feeding.
static func treat(kaiju: RefCounted, element: String, share: float) -> void:
	_pull(kaiju.blend, element, share)


static func _pull(blend: Dictionary, element: String, share: float) -> void:
	for id: String in blend:
		blend[id] *= 1.0 - share
	blend[element] = blend.get(element, 0.0) + share


## A night: it heals, and turns if it is ready to and luck has it. Otherwise it
## settles back a little into what it is. Returns "" or what happened:
## "turned", or "held" when its blood would not let it become a compound.
static func night(kaiju: RefCounted, rested: bool, rng: RandomNumberGenerator) -> String:
	kaiju.wound = maxf(kaiju.wound - Balance.number("essence.heal_rest" if rested else "essence.heal"), 0.0)
	if not is_changing(kaiju):
		_settle(kaiju)
		return ""
	if rng.randf() >= Balance.number("essence.turn_chance"):
		return ""
	var to: String = leaning(kaiju)
	var blood: String = kaiju.genome.element[0]
	if kaiju.genome.element[1] == blood and to != blood and blood in Genes.makeup(to) and rng.randf() < Balance.number("essence.blood_holds"):
		_pull(kaiju.blend, blood, Balance.number("essence.blood_pull"))
		to = blood
		if to == kaiju.element():
			return "held"
	turn(kaiju, to)
	kaiju.learn(Balance.number("essence.turn_insight"))
	return "turned"


static func _settle(kaiju: RefCounted) -> void:
	var ideal: Dictionary = {}
	if kaiju.turned == "":
		ideal = birth(kaiju.genome)
	else:
		_add(ideal, kaiju.turned, 1.0)
	for id: String in ideal:
		kaiju.blend[id] = kaiju.blend.get(id, 0.0)
	for id: String in kaiju.blend:
		kaiju.blend[id] = lerpf(kaiju.blend[id], ideal.get(id, 0.0), Balance.number("essence.settle"))


## Becomes `id`. Strength in an element is partly lost with it.
static func turn(kaiju: RefCounted, id: String) -> void:
	if not related(kaiju.element(), id):
		kaiju.genome.attuned *= Balance.number("essence.strength_kept")
	kaiju.turned = "" if id == kaiju.genome.element[0] else id


static func related(a: String, b: String) -> bool:
	return Genes.makeup(a).any(func(part: String) -> bool: return part in Genes.makeup(b))


## What its blows are multiplied by for all the essence of its own it holds.
## Each step takes more than the last, and there is no end to it.
static func strength(kaiju: RefCounted) -> float:
	return 1.0 + Balance.number("essence.strength") * sqrt(kaiju.genome.attuned)


## A child is born with part of its parents' strength, where that is of its own
## element, and part of what they were hardened to.
static func inherit(child: RefCounted, a: RefCounted, b: RefCounted) -> void:
	for parent: RefCounted in [a, b]:
		if related(parent.element[0], child.element[0]):
			child.attuned += parent.attuned * Balance.number("essence.strength_child")
		for id: String in parent.resist:
			child.resist[id] = child.resist.get(id, 0.0) + parent.resist[id] * 0.5 * Balance.number("essence.resist_child")


static func problems(blend: Variant) -> Array[String]:
	if not is_shares(blend) or blend.is_empty():
		return ["a kaiju's blend is damaged"]
	return []


## Whether it is {element: number from 0 to 1}.
static func is_shares(value: Variant) -> bool:
	return value is Dictionary and value.keys().all(func(id: Variant) -> bool:
		return Genes.data().elements.has(id) and (value[id] is float or value[id] is int) and value[id] >= 0.0 and value[id] <= 1.001)
