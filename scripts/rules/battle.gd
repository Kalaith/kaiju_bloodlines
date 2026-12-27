extends RefCounted
## A whole battle, worked out at once from two teams and a seed. It is several
## fights side by side: as many as the smaller team has kaiju, with the larger
## team's extras doubling up. Whoever wins a fight walks over and joins the
## one where its side is doing worst. `log` tells it in order for the screen.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const PATH: String = "res://data/fights.json"
const TICK: float = 0.05
## How much harder something must make a blow for the log to tell of it.
const TELLING: float = 1.065
const TRAITS: Dictionary = {"rage": 1.0, "taken": 1.0, "haste": 1.0, "health": 1.0, "again": 0.0, "pierce": 0.0,
	"shield": 0.0, "thorns": 0.0, "dodge": 0.0, "finish": 1.0, "all": 0.0, "dealt": 1.0, "scare": 1.0,
	"sure": 0.0, "mend": 0.0, "survive": 0.0, "rise": 0.0, "tend": 0.0,
	"twin": 0.0, "lasting": 0.0, "deep": 0.0, "kindle": 0.0, "dive": 0.0, "brand": 0.0, "cover": 1.0,
	"every": 0.0, "alone": 0.0,
	# The bosses': weak to what beats it, tiring by the second, bad with two enemies, healed
	# by whoever it brings down, and split open below half health.
	"frail": 0.0, "tire": 0.0, "flanked": 0.0, "feed": 0.0, "crack": 0.0}
## However long a fight lasts, a tiring kaiju keeps this much of its blows.
const LEAST_BLOW: float = 0.3
## These multiply when a kaiju has passed through several forms; the rest add.
const FACTORS: Array[String] = ["rage", "taken", "haste", "health", "finish", "dealt", "scare", "cover"]

## Side 0 first, then side 1: {side, lane, health, most, power, guard, haste,
## dodge, element, resist, traits, next (when it strikes), here (when it arrives), foe,
## power_of and effects (see powers.gd)}
var fighters: Array[Dictionary] = []
var lane_count: int = 1
var won: bool = false
## {t, kind} and: "hit" by, to, amount, left, edge (1 strong, -1 weak);
## "miss" by, to; "thorns" by, to, amount, left; "down" who; "join" who, lane;
## "power" by, foes, power, element, whose hits follow it and say `special`;
## "effect" to, id, until; "burn" by, to, amount, left, id; "heal" to, amount, left;
## "trait" by, trait: one of TRAITS that matters to the blow told next;
## "stunned" who; "survive" who, right after what should have brought it down;
## "rise" who, left, when a Phoenix comes back.
var log: Array[Dictionary] = []
var time: float = 0.0
var _rng := RandomNumberGenerator.new()

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## 1 when `element` is strong against `other`, -1 when weak, else 0.
static func edge(element: String, other: String, resist: Dictionary = {}) -> int:
	return int(signf(match_up(element, other, resist)))


## The same from -1 to 1: compounds are strong and weak only as far as what
## they are made of is, and never through an element both share. `resist` is
## what `other` is hardened to.
static func match_up(element: String, other: String, resist: Dictionary = {}) -> float:
	var mine: Array = Genes.makeup(element)
	var theirs: Array = Genes.makeup(other)
	var total: float = 0.0
	for a: String in mine:
		for b: String in theirs:
			if a in theirs or b in mine:
				continue
			if b in data().beats[a]:
				total += 1.0 - float(resist.get(a, 0.0))
			elif a in data().beats[b]:
				total -= 1.0
	return total / (mine.size() * theirs.size())


## How `mine` stands against `foe` by element, -1 to 1. Weak only as far as it is
## not hardened to it.
static func advantage(mine: RefCounted, foe: RefCounted) -> int:
	var found: int = edge(mine.element(), foe.element(), foe.genome.resist)
	return 0 if found < 0 and edge(foe.element(), mine.element(), mine.genome.resist) <= 0 else found


## Who struck fighter `index`, each once.
func attackers(index: int) -> Array[int]:
	var found: Array[int] = []
	for one in log:
		if one.kind == "hit" and one.to == index and one.by not in found:
			found.append(one.by)
	return found


## Which fight each of a team of `size` starts in.
static func lanes(size: int, other_size: int) -> Array[int]:
	var found: Array[int] = []
	for i in range(size):
		found.append(i % mini(size, other_size))
	return found


## `share` is how much of their health the other side comes with.
static func between(mine: Array, theirs: Array, seed_value: int, share: float = 1.0) -> RefCounted:
	var it: RefCounted = load("res://scripts/rules/battle.gd").new()
	it._rng.seed = seed_value
	it.lane_count = mini(mine.size(), theirs.size())
	it._enter(mine, 0, theirs.size())
	it._enter(theirs, 1, mine.size(), share)
	it._run()
	return it


func _enter(team: Array, side: int, other_size: int, share: float = 1.0) -> void:
	var where: Array[int] = lanes(team.size(), other_size)
	var rules: Dictionary = data()
	for i in range(team.size()):
		var kaiju: RefCounted = team[i]
		var traits: Dictionary = traits_of(kaiju)
		var reflex: float = kaiju.stat_value("reflex")
		var most: float = roundf((float(rules.health.base) + float(rules.health.per_endurance) * kaiju.stat_value("endurance")) * traits.health * kaiju.might() * kaiju.health_share() * share)
		var wait: float = float(rules.wait.base) / ((1.0 + float(rules.wait.per_reflex) * reflex) * traits.haste)
		fighters.append({"side": side, "lane": where[i], "health": most, "most": most, "wait": wait, "traits": traits,
			"power": (float(rules.damage.base) + float(rules.damage.per_power) * kaiju.stat_value("power")) * kaiju.might() * kaiju.elemental(),
			"guard": float(kaiju.stat_value("guard")), "element": kaiju.element(), "resist": kaiju.genome.resist,
			"dodge": minf(float(rules.dodge_per_reflex) * reflex + traits.dodge, float(rules.dodge_most)),
			"power_of": Powers.ready(kaiju), "effects": [], "mended": 0.0,
			"next": 1.0 + wait * _rng.randf_range(0.5, 1.0), "here": 0.0, "foe": -1})
		if traits.dive > 0.0:
			fighters[-1].next = 0.9
		if traits.deep > 0.0:
			fighters[-1].power_of.turn = 1


static func traits_of(kaiju: RefCounted) -> Dictionary:
	var total: Dictionary = TRAITS.duplicate()
	for trait_data: Dictionary in kaiju.forms.map(func(form: String) -> Dictionary: return data().traits[form]) \
			+ kaiju.gifts.map(func(gift: String) -> Dictionary: return Realm.data().gifts[gift]) + Parts.traits(kaiju.working()) + Legends.traits(kaiju) + [Boss.traits(kaiju)]:
		for key: String in trait_data:
			if key in FACTORS:
				total[key] *= float(trait_data[key])
			elif TRAITS.has(key):
				total[key] += float(trait_data[key])
	# Gifts add up without end, but nobody has less than no guard.
	total.pierce = minf(total.pierce, 1.0)
	return total


## How much one entry of traits has of `key`, to compare entries with.
static func _size(trait_data: Dictionary, key: String) -> float:
	if not TRAITS.has(key) or not trait_data.has(key):
		return 0.0
	return absf(log(float(trait_data[key]))) if key in FACTORS else float(trait_data[key])


## The name of what gives a kaiju most of a trait: a part of its body, a form, a
## gift or what it has of a legend. "" when nothing does.
static func source_of(kaiju: RefCounted, key: String) -> String:
	if kaiju.boss != "" and Boss.one(kaiju.boss).names.has(key):
		return Boss.one(kaiju.boss).names[key]
	var named: Array[Dictionary] = []
	var parts: Dictionary = kaiju.working()
	for slot: String in parts:
		var of: String = "organ" if slot == Parts.SECOND else slot
		if parts[slot] != "none" and not Parts.one(of, parts[slot]).is_empty():
			named.append({"name": Genes.part_name(of, parts[slot]), "has": Parts.one(of, parts[slot])})
	for form: String in kaiju.forms:
		named.append({"name": Genes.form(form).name, "has": data().traits[form]})
	for gift: String in kaiju.gifts:
		named.append({"name": Realm.data().gifts[gift].name, "has": Realm.data().gifts[gift]})
	for trait_data: Dictionary in Legends.traits(kaiju):
		var kin: Dictionary = Legends.one(kaiju.legend if kaiju.legend != "" else Legends.species_of(kaiju.genome))
		named.append({"name": kin.name if kaiju.legend != "" else kin.species, "has": trait_data})
	var best: String = ""
	var most: float = 0.0
	for one: Dictionary in named:
		if _size(one.has, key) > most:
			most = _size(one.has, key)
			best = one.name
	return best


## The names of the parts that do most for it in a fight, powers aside.
static func main_parts(kaiju: RefCounted, count: int) -> Array[String]:
	var found: Array[Dictionary] = []
	var parts: Dictionary = kaiju.working()
	for slot: String in Parts.data():
		if slot == Powers.SLOT or parts.get(slot, "none") == "none":
			continue
		var worth: float = 0.0
		for key: String in Parts.one(slot, parts[slot]):
			worth += _size(Parts.one(slot, parts[slot]), key)
		if worth > 0.0:
			found.append({"name": Genes.part_name(slot, parts[slot]), "worth": worth})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.worth > b.worth)
	var names: Array[String] = []
	names.assign(found.slice(0, count).map(func(one: Dictionary) -> String: return one.name))
	return names


func _run() -> void:
	while time < float(data().longest):
		time += TICK
		Powers.tick(self)
		for i in range(fighters.size()):
			var one: Dictionary = fighters[i]
			if one.health > 0.0 and time >= one.next and time >= one.here:
				_act(i)
		_move_winners()
		for side in [0, 1]:
			if standing(side).is_empty():
				won = side == 1
				return
	# Too even to call: the side with more health left takes it.
	won = _share(standing(0)) > _share(standing(1))


## Everyone of `side` still up, in one fight or in all of them.
func standing(side: int, lane: int = -1) -> Array[int]:
	var found: Array[int] = []
	for i in range(fighters.size()):
		if fighters[i].side == side and fighters[i].health > 0.0 and (lane == -1 or fighters[i].lane == lane):
			found.append(i)
	return found


func _share(who: Array[int]) -> float:
	var total: float = 0.0
	for i in who:
		total += fighters[i].health
	return total


func _act(i: int) -> void:
	var one: Dictionary = fighters[i]
	var foes: Array[int] = standing(1 - one.side, one.lane).filter(func(foe: int) -> bool: return time >= fighters[foe].here)
	if foes.is_empty():
		return
	one.next = time + one.wait / maxf(Powers.left(one, "slow"), 0.1)
	for ally in standing(one.side) if one.traits.tend > 0.0 else ([] as Array[int]):
		_mend(ally, one.traits.tend)
	if one.traits.mend > 0.0:
		_mend(i, one.traits.mend)
	if not one.effects.is_empty() and _rng.randf() >= Powers.left(one, "stun"):
		log.append({"t": time, "kind": "stunned", "who": i})
		return
	if Powers.use(self, i, foes):
		return
	if one.traits["all"] > 0.0:
		for foe in foes:
			if one.health > 0.0:
				strike(i, foe)
		return
	var at: int = target(i, foes)
	strike(i, at)
	if _rng.randf() < one.traits.again and fighters[at].health > 0.0 and one.health > 0.0:
		log.append({"t": time, "kind": "trait", "by": i, "trait": "again"})
		strike(i, at)


## Whom it goes for. It keeps at the same enemy until that falls, unless
## another steps in.
func target(by: int, foes: Array[int]) -> int:
	var one: Dictionary = fighters[by]
	if one.foe not in foes:
		one.foe = foes[_rng.randi_range(0, foes.size() - 1)]
	for foe in foes:
		if fighters[foe].traits.shield > 0.0:
			return foe
	return one.foe


## One blow, or one hit of a power, worth so many times a blow. Returns the
## damage it did: 0 when dodged.
func strike(by: int, to: int, worth: float = 1.0, special: bool = false) -> float:
	var one: Dictionary = fighters[by]
	var foe: Dictionary = fighters[to]
	if _rng.randf() < foe.dodge * (1.0 - minf(one.traits.sure, 1.0)):
		log.append({"t": time, "kind": "miss", "by": by, "to": to, "special": special})
		return 0.0
	var rules: Dictionary = data()
	var strong: float = match_up(one.element, foe.element, foe.resist)
	if one.traits.every > 0.0:
		strong = maxf(strong, minf(one.traits.every, 1.0))
	if foe.traits.every > 0.0:
		strong = minf(strong, 0.0)
	var amount: float = one.power * worth * Powers.left(one, "weak") * one.traits.dealt * foe.traits.taken
	amount *= 1.0 + _rng.randf_range(-1.0, 1.0) * float(rules.damage.spread)
	var guarded: float = foe.guard * Powers.left(foe, "guard") * float(rules.guard_worth)
	amount *= 100.0 / (100.0 + guarded * (1.0 - one.traits.pierce))
	if not special:
		_tell_trait(by, "pierce", (100.0 + guarded) / (100.0 + guarded * (1.0 - one.traits.pierce)))
	amount *= lerpf(1.0, float(rules.strong if strong > 0.0 else rules.weak), absf(strong))
	if one.health < one.most * 0.5:
		amount *= one.traits.rage
		if not special:
			_tell_trait(by, "rage", one.traits.rage)
	if foe.health < foe.most * 0.5:
		amount *= one.traits.finish
		if not special:
			_tell_trait(by, "finish", one.traits.finish)
	amount *= _boss_share(by, to, strong)
	for ally in standing(foe.side):
		if ally != to:
			amount *= fighters[ally].traits.cover
	if one.traits.alone > 0.0 and standing(one.side).size() == 1:
		amount *= 1.0 + one.traits.alone
	if foe.traits.alone > 0.0 and standing(foe.side).size() == 1:
		amount /= 1.0 + foe.traits.alone * 0.5
	# Only the first blow falls from above.
	amount *= 1.0 + one.traits.dive
	one.traits.dive = 0.0
	for scary in standing(foe.side, one.lane):
		amount *= fighters[scary].traits.scare
	amount = Powers.behind_shell(self, to, amount)
	hurt("hit", by, to, amount, int(signf(strong)), special)
	Powers.burst(self, to)
	if not special and one.traits.brand > 0.0 and one.health > 0.0 and _rng.randf() < one.traits.brand:
		Powers.leave_behind(self, by, to, amount)
	if foe.traits.thorns > 0.0 and not special:
		hurt("thorns", to, by, amount * foe.traits.thorns, 0)
	return amount


## What the bosses' own traits make of a blow: its giver's, then its taker's.
func _boss_share(by: int, to: int, strong: float) -> float:
	var one: Dictionary = fighters[by]
	var foe: Dictionary = fighters[to]
	var share: float = maxf(1.0 - one.traits.tire * time, LEAST_BLOW) if one.traits.tire > 0.0 else 1.0
	if one.traits.tire > 0.0 and share < 0.7:
		_tell_trait(by, "tire", 1.0 / share)
	for case: Array in [["frail", maxf(strong, 0.0)], ["crack", 1.0 if foe.health < foe.most * 0.5 else 0.0],
			["flanked", 1.0 if standing(one.side, foe.lane).filter(func(i: int) -> bool: return time >= fighters[i].here).size() > 1 else 0.0]]:
		var more: float = 1.0 + foe.traits[case[0]] * case[1]
		_tell_trait(to, case[0], more)
		share *= more
	return share


## Logs what makes the coming blow this many times as hard, if that is much.
func _tell_trait(by: int, key: String, times: float) -> void:
	if times >= TELLING:
		log.append({"t": time, "kind": "trait", "by": by, "trait": key})


## Heals a share of all its health. Whole points only, so what is less is kept
## for later.
func _mend(who: int, share: float) -> void:
	var one: Dictionary = fighters[who]
	one.mended += one.most * share
	if one.mended >= 1.0:
		heal(who, floorf(one.mended))
		one.mended -= floorf(one.mended)


func heal(who: int, amount: float) -> void:
	var one: Dictionary = fighters[who]
	var whole: float = minf(roundf(amount), one.most - one.health)
	if one.health > 0.0 and whole > 0.0:
		one.health += whole
		log.append({"t": time, "kind": "heal", "to": who, "amount": whole, "left": one.health})


func hurt(kind: String, by: int, to: int, amount: float, strong: int, special: bool = false) -> void:
	var foe: Dictionary = fighters[to]
	# Not an int: far realms outgrow one.
	var whole: float = maxf(roundf(amount), 1.0)
	var survives: bool = whole >= foe.health and foe.traits.survive >= 1.0
	foe.health = 1.0 if survives else maxf(foe.health - whole, 0.0)
	log.append({"t": time, "kind": kind, "by": by, "to": to, "amount": whole, "left": foe.health, "edge": strong, "special": special})
	if survives:
		foe.traits.survive -= 1.0
		log.append({"t": time, "kind": "survive", "who": to})
	if foe.health <= 0.0 and foe.traits.rise > 0.0:
		foe.health = maxf(roundf(foe.most * foe.traits.rise), 1.0)
		foe.traits.rise = 0.0
		log.append({"t": time, "kind": "rise", "who": to, "left": foe.health})
	if foe.health <= 0.0:
		log.append({"t": time, "kind": "down", "who": to})
		if fighters[by].traits.feed > 0.0 and fighters[by].side != foe.side:
			_tell_trait(by, "feed", INF)
			heal(by, fighters[by].most * fighters[by].traits.feed)


## Anyone with no enemy left in its fight goes to the one that needs it most.
func _move_winners() -> void:
	for i in range(fighters.size()):
		var one: Dictionary = fighters[i]
		if one.health <= 0.0 or not standing(1 - one.side, one.lane).is_empty():
			continue
		var worst: int = -1
		var least: float = INF
		for lane in range(lane_count):
			var foes: Array[int] = standing(1 - one.side, lane)
			if foes.is_empty():
				continue
			var odds: float = _share(standing(one.side, lane)) / _share(foes)
			if odds < least:
				least = odds
				worst = lane
		if worst == -1:
			continue
		one.lane = worst
		one.foe = -1
		one.here = time + float(data().walk_seconds)
		one.next = one.here + 0.4
		log.append({"t": time, "kind": "join", "who": i, "lane": worst})


## Problems in fights.json; empty when every kaiju can fight by it.
static func problems() -> Array[String]:
	var errors: Array[String] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["fights.json is not a JSON object"]
	for key: String in ["team_size", "fatigue", "win_potential", "win_essence", "health", "damage", "guard_worth", "wait", "dodge_per_reflex",
			"dodge_most", "strong", "weak", "walk_seconds", "longest", "beats", "traits", "rivals"]:
		if not parsed.has(key):
			errors.append("fights.json: %s is missing" % key)
	if not errors.is_empty():
		return errors
	for id: String in Genes.data().elements:
		if not parsed.beats.get(id) is Array or not parsed.beats[id].all(func(other: Variant) -> bool: return Genes.data().elements.has(other)):
			errors.append("fights.json: what %s beats is damaged" % id)
	for id: String in Genes.data().forms:
		if not parsed.traits.get(id) is Dictionary or not parsed.traits[id].has("text"):
			errors.append("fights.json: form %s has no trait" % id)
			continue
		for key: String in parsed.traits[id]:
			if key != "text" and not TRAITS.has(key):
				errors.append("fights.json: form %s has an unknown trait %s" % [id, key])
	for gift: String in Realm.data().gifts:
		for key: String in Realm.data().gifts[gift]:
			if key not in ["name", "text", "for"] and not TRAITS.has(key):
				errors.append("realms.json: gift %s has an unknown trait %s" % [gift, key])
	return errors
