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
	var traits: Dictionary = battle.fighters[by].traits
	own.turn = own.blows + maxi(int(how.every) - int(own.sooner), 1)
	if traits.twin > 0.0 and battle._rng.randf() < traits.twin:
		own.turn = own.blows + 1
	var aimed: Array[int] = _aim(battle, by, foes, now.organ)
	battle.log.append({"t": battle.time, "kind": "power", "power": now.organ, "by": by, "foes": aimed.duplicate(), "element": battle.fighters[by].element})
	var worth: float = float(how.worth) * now.strength * (1.0 + traits.deep)
	match now.organ:
		"breath":
			for foe in aimed:
				_hit(battle, by, foe, worth)
		"wave":
			for foe in aimed:
				if _hit(battle, by, foe, worth):
					_hold(battle, foe, float(how.delay) * now.strength)
		"bolt":
			for i in range(aimed.size()):
				_hit(battle, by, aimed[i], worth * (1.0 if i == 0 else float(how.leap)))
		"roots":
			if _hit(battle, by, aimed[0], worth):
				_hold(battle, aimed[0], float(how.delay) * now.strength)
			for ally in battle.standing(battle.fighters[by].side):
				battle.heal(ally, battle.fighters[ally].most * float(how.heal) * now.strength)
		"armour":
			battle.fighters[by].shell = {"blows": int(how.blows), "holds": float(how.holds) * now.strength, "worth": worth}
		"pull":
			_drag(battle, by, aimed[0], float(how.delay))
			_hit(battle, by, aimed[0], worth)
		"spit":
			var pierce: float = battle.fighters[by].traits.pierce
			battle.fighters[by].traits.pierce = 1.0
			_hit(battle, by, aimed[0], worth)
			battle.fighters[by].traits.pierce = pierce
	return true


## Whom a power is meant for: everyone in the fight, or the one it is fighting
## already (or who shields that one), and for some another elsewhere.
static func _aim(battle: RefCounted, by: int, foes: Array[int], organ: String) -> Array[int]:
	if organ in ["breath", "wave", "armour"]:
		return foes.duplicate()
	var target: int = battle.target(by, foes)
	var others: Array[int] = battle.standing(1 - battle.fighters[by].side).filter(func(foe: int) -> bool: return foe != target and battle.time >= battle.fighters[foe].here)
	if organ == "bolt" and not others.is_empty():
		var near: Array[int] = others.filter(func(foe: int) -> bool: return foe in foes)
		return [target, (others if near.is_empty() else near)[0]]
	if organ == "pull":
		var away: Array[int] = others.filter(func(foe: int) -> bool: return foe not in foes)
		away.sort_custom(func(a: int, b: int) -> bool: return battle.fighters[a].health < battle.fighters[b].health)
		if not away.is_empty():
			return [away[0]]
	return [target]


## Puts off someone's next blow by a share of its wait.
static func _hold(battle: RefCounted, who: int, share: float) -> void:
	battle.fighters[who].next += battle.fighters[who].wait * share


## Into the fight of whoever pulls, if it was in another.
static func _drag(battle: RefCounted, by: int, who: int, share: float) -> void:
	var foe: Dictionary = battle.fighters[who]
	if foe.lane == battle.fighters[by].lane:
		return
	foe.lane = battle.fighters[by].lane
	foe.foe = -1
	_hold(battle, who, share)
	battle.log.append({"t": battle.time, "kind": "pulled", "who": who, "by": by, "lane": foe.lane})


## What a shell lets through of a blow. The last blow it takes breaks it, and
## it bursts over everyone in the fight.
static func behind_shell(battle: RefCounted, who: int, amount: float) -> float:
	var shell: Dictionary = battle.fighters[who].get("shell", {})
	if shell.is_empty():
		return amount
	shell.blows -= 1
	if shell.blows <= 0:
		battle.fighters[who].erase("shell")
		battle.fighters[who].bursting = shell.worth
	return amount * (1.0 - shell.holds)


## After the blow that broke its shell has landed.
static func burst(battle: RefCounted, who: int) -> void:
	var one: Dictionary = battle.fighters[who]
	if not one.has("bursting"):
		return
	var worth: float = one.bursting
	one.erase("bursting")
	battle.log.append({"t": battle.time, "kind": "burst", "who": who, "element": one.element})
	if one.health > 0.0:
		for foe: int in battle.standing(1 - one.side, one.lane):
			_hit(battle, who, foe, worth)


## A power's hit on one enemy, and what its element leaves there. False when dodged.
static func _hit(battle: RefCounted, by: int, to: int, worth: float) -> bool:
	var last: bool = battle.fighters[to].effects.any(func(one: Dictionary) -> bool: return one.by == by)
	var dealt: float = battle.strike(by, to, worth * (1.0 + (battle.fighters[by].traits.kindle if last else 0.0)), true)
	if dealt <= 0.0:
		return false
	leave_behind(battle, by, to, dealt)
	return true


## Everything its element does to someone it hit for so much.
static func leave_behind(battle: RefCounted, by: int, to: int, dealt: float) -> void:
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
	var seconds: float = float(how.seconds) * (1.0 + battle.fighters[by].traits.lasting)
	foe.effects.append({"id": element, "by": by, "share": share, "until": battle.time + seconds, "next": battle.time + float(how.get("tick", INF)), "hurt": dealt * float(how.get("hurt", 0.0)) * share})
	battle.log.append({"t": battle.time, "kind": "effect", "to": to, "id": element, "until": battle.time + seconds})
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
