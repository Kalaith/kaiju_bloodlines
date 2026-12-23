extends RefCounted
## Powers in a battle. A power is an organ, a gene of its own, and works in the
## element of whoever has it: the power decides who is hit and how, the element
## what is left behind (data/powers.json). It is used in place of a normal blow
## every few turns. A compound leaves both its elements' effects, each weaker.
## Rules code: every roll uses the battle's generator.
const Genes = preload("res://scripts/rules/genes.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const PATH: String = "res://data/powers.json"
## The gene slot powers are in, and having none.
const SLOT: String = "organ"
const NONE: String = "none"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func is_power(organ: String) -> bool:
	return data().powers.has(organ)


## "Poison Breath"
static func title(organ: String, element: String) -> String:
	return "%s %s" % [Genes.element(element).name, data().powers[organ].name]


## What a fighter brings into a battle: its powers, taking turns, and how strong
## it is in each (1 for full). A second organ makes them a little slower. Its blows already carry how strong its element is in it.
static func ready(kaiju: RefCounted) -> Dictionary:
	return {"powers": kaiju.powers().map(func(id: String) -> Dictionary: return {"organ": id, "strength": kaiju.power_strength(id)}),
		"used": 0, "turn": int(data().first_blow), "blows": 0,
		"sooner": int(Parts.worth(kaiju.working(), "sooner")) - int(kaiju.second_organ() != NONE)}


## Its turn to act: true when it used its power instead of a blow.
static func use(battle: RefCounted, by: int, foes: Array[int]) -> bool:
	var own: Dictionary = battle.fighters[by].power_of
	if own.powers.is_empty():
		return false
	own.blows += 1
	if own.blows < own.turn:
		return false
	var now: Dictionary = own.powers[own.used % own.powers.size()]
	own.used += 1
	var how: Dictionary = data().powers[now.organ]
	own.turn = own.blows + maxi(int(how.every) - int(own.sooner), 1)
	battle.log.append({"t": battle.time, "kind": "power", "power": now.organ, "by": by, "foes": foes.duplicate(), "element": battle.fighters[by].element})
	match now.organ:
		"breath":
			for foe in foes:
				_hit(battle, by, foe, float(how.worth) * now.strength)
	return true


## A power's hit on one enemy, and what its element leaves there.
static func _hit(battle: RefCounted, by: int, to: int, worth: float) -> void:
	var dealt: float = battle.strike(by, to, worth, true)
	if dealt <= 0.0:
		return
	var parts: Array = Genes.makeup(battle.fighters[by].element)
	for element: String in parts:
		_leave(battle, by, to, element, dealt, 1.0 if parts.size() == 1 else float(data().compound))


static func _leave(battle: RefCounted, by: int, to: int, element: String, dealt: float, share: float) -> void:
	var foe: Dictionary = battle.fighters[to]
	var how: Dictionary = data().effects[element]
	if how.has("drain"):
		battle.heal(by, dealt * float(how.drain) * share)
	if foe.health <= 0.0:
		return
	if not how.get("stacks", false):
		foe.effects = foe.effects.filter(func(one: Dictionary) -> bool: return one.id != element)
	foe.effects.append({"id": element, "by": by, "share": share, "until": battle.time + float(how.seconds), "next": battle.time + float(how.get("tick", INF)), "hurt": dealt * float(how.get("hurt", 0.0)) * share})
	battle.log.append({"t": battle.time, "kind": "effect", "to": to, "id": element, "until": battle.time + float(how.seconds)})
	foe.next += foe.wait * float(how.get("slow", 0.0)) * share


## Time passes: what burns hurts, and what is over ends.
static func tick(battle: RefCounted) -> void:
	for i in range(battle.fighters.size()):
		var one: Dictionary = battle.fighters[i]
		if one.effects.is_empty():
			continue
		for effect: Dictionary in one.effects:
			if one.health > 0.0 and battle.time >= effect.next:
				effect.next += float(data().effects[effect.id].tick)
				battle.hurt("burn", effect.by, i, effect.hurt, 0)
				battle.log[-1 if one.health > 0.0 else -2].id = effect.id
		one.effects = one.effects.filter(func(effect: Dictionary) -> bool: return one.health > 0.0 and battle.time < effect.until)


## What all its effects together take from something, as a factor: "guard" and
## "weak" of what it is, "slow" of how fast it strikes.
static func left(fighter: Dictionary, key: String) -> float:
	var factor: float = 1.0
	for effect: Dictionary in fighter.effects:
		factor *= 1.0 - float(data().effects[effect.id].get(key, 0.0)) * effect.share
	return factor


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.get("powers") is Dictionary or not parsed.get("effects") is Dictionary:
		return ["powers.json is damaged"]
	var errors: Array[String] = []
	for key: String in ["inherited", "compound", "first_blow"]:
		if not parsed.has(key):
			errors.append("powers.json: %s is missing" % key)
	for id: String in parsed.powers:
		for key: String in ["name", "text", "every", "worth"]:
			if not parsed.powers[id].has(key):
				errors.append("powers.json: %s has no %s" % [id, key])
		if id not in Genes.parts(SLOT):
			errors.append("powers.json: %s is not an organ in genes.json" % id)
	for id: String in Genes.data().elements:
		if not parsed.effects.get(id) is Dictionary or not parsed.effects[id].has_all(["name", "seconds"]):
			errors.append("powers.json: %s leaves nothing behind" % id)
	for id: String in Genes.data().forms:
		var form: Dictionary = Genes.form(id)
		if form.has("element") and not Genes.data().elements.has(form.element):
			errors.append("genes.json: form %s needs an unknown element" % id)
	return errors
