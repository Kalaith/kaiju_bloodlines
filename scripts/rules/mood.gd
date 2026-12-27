extends RefCounted
## What a kaiju is like today, and with whom. It follows from how it lives and is
## only for show: no number depends on it.
## Rules code: no scene tree, no Time and no global randomness.
const Meadow = preload("res://scripts/rules/meadow.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const ASLEEP: String = "asleep"
const PLAY: String = "play"
const SULK: String = "sulk"
const GRIEF: String = "grief"
const GLAD: String = "glad"
const CALM: String = "calm"
## How tired one is that sleeps when it rests; the young sleep sooner.
const SLEEPY: int = 30
const SLEEPY_YOUNG: int = 15
## How tired one is that works on but would sooner be in bed.
const WEARY: int = 50
## Days before hatching that parents start to look in on an egg.
const HATCHING: int = 2
## Days that family misses someone who fell. Everyone else does for one.
const MISSED: int = 5


## {mood, with (the id of whom it sleeps against or plays with, or 0), name
## (whom it misses, or "")}
static func of(run: RefCounted, kaiju: RefCounted) -> Dictionary:
	if kaiju in Meadow.kaiju_in(run):
		# The old doze through one day in three.
		return _is(ASLEEP if (run.day + kaiju.id) % 3 == 0 else CALM)
	if kaiju.id in run.party or kaiju.id == 0:
		return _is(CALM)
	var rests: bool = _rests(run, kaiju)
	if rests and kaiju.fatigue >= (SLEEPY if kaiju.is_adult() else SLEEPY_YOUNG):
		return _is(ASLEEP, 0 if kaiju.is_adult() else _parent_beside(run, kaiju))
	var missed: String = _misses(run, kaiju)
	if missed != "":
		return _is(GRIEF, 0, missed)
	if rests:
		return _is(CALM) if kaiju.is_adult() else _is(PLAY, _playmate(run, kaiju))
	if kaiju.job in kaiju.known:
		if kaiju.job == kaiju.dislikes():
			return _is(SULK)
		if kaiju.job == kaiju.loves():
			return _is(GLAD)
	return _is(CALM)


## Everyone's: id -> as above.
static func all(run: RefCounted) -> Dictionary:
	var found: Dictionary = {}
	for kaiju: RefCounted in run.roster + Meadow.kaiju_in(run):
		found[kaiju.id] = of(run, kaiju)
	return found


static func _is(mood: String, with: int = 0, name: String = "") -> Dictionary:
	return {"mood": mood, "with": with, "name": name}


static func _rests(run: RefCounted, kaiju: RefCounted) -> bool:
	return kaiju.id not in run.party and (kaiju.job == "rest" or run.too_tired(kaiju, kaiju.job))


## Both rest, and in the same place: nobody leaves its ground for company.
static func _rests_by(run: RefCounted, other: RefCounted, kaiju: RefCounted) -> bool:
	return other.job == kaiju.job and _rests(run, other)


static func _parent_beside(run: RefCounted, kaiju: RefCounted) -> int:
	for id: int in kaiju.parents:
		var parent: RefCounted = run.find(id)
		if parent != null and _rests_by(run, parent, kaiju):
			return id
	return 0


## Another young one that is awake, or a parent with time for it.
static func _playmate(run: RefCounted, kaiju: RefCounted) -> int:
	for other: RefCounted in run.roster:
		if other != kaiju and not other.is_adult() and _rests_by(run, other, kaiju) and other.fatigue < SLEEPY_YOUNG:
			return other.id
	return _parent_beside(run, kaiju)


static func _misses(run: RefCounted, kaiju: RefCounted) -> String:
	for i in range(run.gone.size() - 1, -1, -1):
		var lost: Dictionary = run.gone[i]
		var ago: int = run.day - lost.day
		if lost.how not in ["fallen", "lost"] or ago > MISSED:
			continue
		var theirs: Array = lost.kaiju.parents
		var kin: bool = lost.id in kaiju.parents or theirs.any(func(id: Variant) -> bool: return int(id) == kaiju.id or int(id) in kaiju.parents)
		if kin or ago <= 1:
			return lost.name
	return ""


## What each one needs or is after, for its body to show: id -> {weary, hurt (0 to
## 1), fond (the id of a mate it could have, or 0), nest (whether an egg of its own
## hatches within two nights), due (whether its card says it is about to change)}.
## Mates pair off, both at rest in the same place, so that two always look at each other.
static func needs(run: RefCounted) -> Dictionary:
	var found: Dictionary = {}
	var free: Array[RefCounted] = []
	for kaiju: RefCounted in run.roster + Meadow.kaiju_in(run):
		var asleep: bool = of(run, kaiju).mood == ASLEEP
		found[kaiju.id] = {"weary": kaiju.fatigue >= WEARY and not asleep and kaiju.job != "rest", "hurt": kaiju.wound / 100.0, "fond": 0,
			"nest": run.eggs.any(func(egg: Dictionary) -> bool: return egg.days <= HATCHING and egg.parents.any(func(id: Variant) -> bool: return int(id) == kaiju.id)),
			"due": kaiju in run.roster and Knowledge.is_due(kaiju)}
		if kaiju in run.roster and _rests(run, kaiju) and of(run, kaiju).mood == CALM and not found[kaiju.id].nest:
			free.append(kaiju)
	for one: RefCounted in free:
		for other: RefCounted in free:
			if found[one.id].fond == 0 and found[other.id].fond == 0 and _rests_by(run, other, one) and run.breeding_block(one, other) == "":
				found[one.id].fond = other.id
				found[other.id].fond = one.id
	return found


## What being held over a place does to it: 1 it perks up, -1 it struggles, and 0
## while nobody knows how it feels about the place.
static func over(kaiju: RefCounted, place: String) -> int:
	if place not in kaiju.known:
		return 0
	return 1 if place == kaiju.loves() else (-1 if place == kaiju.dislikes() else 0)
