extends RefCounted
## Districts with a local hero: the kaiju its people have seen most of. It has
## nothing to do with City Confidence, pays nothing and asks nothing. One is chosen
## at a time and stays until it leaves the lab; the district remembers it, its
## first child and those of its family it recognises.
## `run.favourites` holds, by district: {id (0 for nobody), day, gift, invite (the
## day the traders ask again, 0 for never), lantern (whether it went), feast (the
## morning after), child, known
## (family already recognised), past: [{id, how, day, gift, lantern, child}]}.
## `run.letters` are the district's news, kept until each is read: {kind, district,
## id, other, slot, day}. Neither follows from or uses the run's luck.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Life = preload("res://scripts/rules/life.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const PATH: String = "res://data/favourites.json"
const RAMPAGES: String = "res://data/rampages.json"
## "returned" is no district's: a line found again (see wild_eggs.gd).
const KINDS: Array[String] = ["returned", "adopted", "invite", "festival", "child", "farewell", "family"]
## Counted in a life for a day spent at the festival.
const FESTIVAL: String = "festival"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func nobody() -> Dictionary:
	return {"id": 0, "day": 0, "gift": "", "invite": 0, "lantern": false, "feast": 0, "child": 0, "known": [], "past": []}


static func of(run: RefCounted, district: String) -> Dictionary:
	return run.favourites.get(district, nobody())


## The district whose favourite this is, or "".
static func district_of(run: RefCounted, id: int) -> String:
	for district: String in run.favourites:
		if id != 0 and run.favourites[district].id == id:
			return district
	return ""


## After a night, with the new day begun and its eggs hatched.
static func night(run: RefCounted) -> void:
	# Yesterday's invitation is over, answered or not.
	run.letters = run.letters.filter(func(one: Dictionary) -> bool: return one.kind != "invite")
	for district: String in data().districts:
		var now: Dictionary = of(run, district)
		_see_off(run, district, now)
		_after_festival(run, district, now)
		_greet_child(run, district, now)
		_recognise(run, district, now)
		if now.id == 0:
			_adopt(run, district, now)
		_invite(run, district, now)
		if now.id != 0 or not now.past.is_empty():
			run.favourites[district] = now
	run.guest = 0


static func _write(run: RefCounted, kind: String, district: String, id: int, other: int = 0, slot: String = "") -> void:
	run.letters.append({"kind": kind, "district": district, "id": id, "other": other, "slot": slot, "day": run.day})


## Of last night's crew there, whoever has come most often; the one longest here
## when two are level.
static func _adopt(run: RefCounted, district: String, now: Dictionary) -> void:
	var best: RefCounted = null
	for kaiju: RefCounted in _crew(run, district):
		var visits: int = Life.of(kaiju, Life.RAMPAGE + district)
		if visits < int(data().districts[district].visits):
			continue
		var most: int = 0 if best == null else Life.of(best, Life.RAMPAGE + district)
		if visits > most or (visits == most and kaiju.id < best.id):
			best = kaiju
	if best == null:
		return
	now.merge({"id": best.id, "day": run.day, "gift": _gift(run, best), "invite": run.day + int(data().invite.first), "lantern": false, "child": 0}, true)
	_write(run, "adopted", district, best.id)


static func _crew(run: RefCounted, district: String) -> Array[RefCounted]:
	var found: Array[RefCounted] = []
	if run.worked == district:
		for one: RefCounted in run.report.crew:
			if run.find(one.id) != null:
				found.append(run.find(one.id))
	return found


## Something made for a part of its body that anyone can see.
static func _gift(run: RefCounted, kaiju: RefCounted) -> String:
	var fits: Array = data().gifts.filter(func(slot: String) -> bool: return kaiju.parts()[slot] != "none")
	return fits[hash([run.seed_value, kaiju.id, "gift"]) % fits.size()]


# --- the festival ---

static func _invite(run: RefCounted, district: String, now: Dictionary) -> void:
	if now.id == 0 or now.invite == 0 or run.day < now.invite or run.find(now.id) == null:
		return
	# Turned down or not, nobody asks again for a while.
	now.invite = run.day + int(data().invite.again)
	_write(run, "invite", district, now.id)


## Today it does nothing else. Its job is there for it tomorrow.
static func accept(run: RefCounted, letter: Dictionary) -> bool:
	if letter.kind != "invite" or letter.day != run.day or run.find(letter.id) == null or district_of(run, letter.id) != letter.district or of(run, letter.district).lantern:
		return false
	run.party.erase(letter.id)
	run.guest = letter.id
	return true


static func _after_festival(run: RefCounted, district: String, now: Dictionary) -> void:
	if run.guest == 0 or run.guest != now.id or now.lantern or run.find(now.id) == null:
		return
	now.lantern = true
	now.feast = run.day
	now.invite = 0
	Life.count(run.find(now.id), FESTIVAL)
	_write(run, "festival", district, now.id)


# --- its family ---

## Someone who left for good; one on a journey is only away.
static func _see_off(run: RefCounted, district: String, now: Dictionary) -> void:
	if now.id == 0 or run.find(now.id) != null or run.wilds.any(func(trip: Dictionary) -> bool: return trip.kaiju.id == now.id):
		return
	var how: String = how_it_left(run, now.id)
	now.past.append({"id": now.id, "how": how, "day": run.day, "gift": now.gift, "lantern": now.lantern, "child": now.child})
	now.merge({"id": 0, "gift": "", "invite": 0, "lantern": false, "child": 0}, true)
	_write(run, "farewell", district, now.past[-1].id)


static func how_it_left(run: RefCounted, id: int) -> String:
	for one: Dictionary in run.gone:
		if one.id == id:
			return one.how
	return "retired"


static func _greet_child(run: RefCounted, district: String, now: Dictionary) -> void:
	for hero: Dictionary in now.past + [now]:
		if hero.id == 0 or hero.child != 0:
			continue
		for child: RefCounted in run.roster:
			if child.age == 0 and hero.id in child.parents:
				hero.child = child.id
				now.known.append(child.id)
				_write(run, "child", district, child.id, hero.id)
				break


## Family of a favourite, by what the lab itself knows, that also looks like it.
## Nobody is told of a likeness without a known line, nor of a line without a likeness.
static func _recognise(run: RefCounted, district: String, now: Dictionary) -> void:
	for kaiju: RefCounted in _crew(run, district):
		if kaiju.id in now.known or kaiju.id == now.id:
			continue
		var above: Array[int] = ancestors(run, kaiju.id)
		for hero: Dictionary in [now] + now.past:
			if hero.id == 0 or hero.id not in above:
				continue
			var like: Array[String] = likeness(kaiju, _body(run, hero.id))
			if like.size() >= int(data().resemblance):
				now.known.append(kaiju.id)
				_write(run, "family", district, kaiju.id, hero.id, like[0])
				return


## Everyone the lab knows it descends from.
static func ancestors(run: RefCounted, id: int) -> Array[int]:
	var everyone: Dictionary = Life.everyone(run)
	var found: Array[int] = []
	var left: Array = [id]
	while not left.is_empty():
		for parent: Variant in everyone.get(left.pop_back(), {"parents": []}).parents:
			if int(parent) not in found and everyone.has(int(parent)):
				found.append(int(parent))
				left.append(int(parent))
	return found


## The slots in which both bodies show the same.
static func likeness(a: RefCounted, b: RefCounted) -> Array[String]:
	return Genes.SLOTS.filter(func(slot: String) -> bool: return a.parts()[slot] == b.parts()[slot] and a.parts()[slot] != "none")


## Anyone who ever lived here, as it is or was on its last day.
static func _body(run: RefCounted, id: int) -> RefCounted:
	var here: RefCounted = run.anyone(id)
	if here != null:
		return here
	for one: Dictionary in run.gone:
		if one.id == id:
			return run.roster[0].from_snapshot(one.kaiju)
	return null


# --- what the city shows ---

## A district's banners: the favourite's, and beside it the last one remembered:
## [{kaiju, memorial, honoured (retired, not lost), lantern, party}].
static func banners(run: RefCounted, district: String) -> Array[Dictionary]:
	var now: Dictionary = of(run, district)
	var found: Array[Dictionary] = []
	if now.id != 0 and _body(run, now.id) != null:
		var party: bool = run.guest == now.id or now.feast == run.day
		var left: bool = run.anyone(now.id) == null or not Meadow.place_of(run, run.anyone(now.id)).is_empty()
		if not left or how_it_left(run, now.id) != "exiled":
			found.append({"kaiju": _body(run, now.id), "memorial": left, "honoured": how_it_left(run, now.id) == "retired", "lantern": now.lantern, "party": party})
	for i in range(now.past.size() - 1, -1, -1):
		if now.past[i].how != "exiled":
			found.append({"kaiju": _body(run, now.past[i].id), "memorial": true, "honoured": now.past[i].how == "retired", "lantern": now.past[i].lantern, "party": false})
			break
	return found


# --- the save and the data ---

static func restore(saved: Dictionary) -> Dictionary:
	var found: Dictionary = {}
	for district: String in saved:
		var one: Dictionary = saved[district].duplicate(true)
		for key: String in ["id", "day", "invite", "feast", "child"]:
			one[key] = int(one[key])
		one.known = one.known.map(func(id: Variant) -> int: return int(id))
		for hero: Dictionary in one.past:
			for key: String in ["id", "day", "child"]:
				hero[key] = int(hero[key])
		found[district] = one
	return found


static func is_sound(saved: Variant, letters: Variant) -> bool:
	if not saved is Dictionary or not letters is Array:
		return false
	for district: Variant in saved:
		var one: Variant = saved[district]
		if not data().districts.has(district) or not one is Dictionary or not one.has_all(nobody().keys()) or not _numbers(one, ["id", "day", "invite", "feast", "child"]) \
				or not one.lantern is bool or not one.known is Array or not one.known.all(_is_number) or not one.past is Array \
				or not (one.gift in data().gifts or (one.gift is String and one.gift == "" and one.id == 0)):
			return false
		for hero: Variant in one.past:
			if not hero is Dictionary or not hero.has_all(["id", "how", "day", "gift", "lantern", "child"]) or not _numbers(hero, ["id", "day", "child"]) or not hero.how is String or not hero.lantern is bool:
				return false
	return letters.all(func(one: Variant) -> bool:
		return one is Dictionary and one.get("kind") in KINDS and (data().districts.has(one.get("district")) or (one.kind == "returned" and one.get("district") == "")) and _numbers(one, ["id", "other", "day"]) and (one.get("slot") is String and (one.slot == "" or one.slot in Genes.SLOTS)))


static func _numbers(one: Dictionary, keys: Array) -> bool:
	return keys.all(func(key: String) -> bool: return _is_number(one.get(key)))


static func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and value == int(value) and value >= 0


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.has_all(["districts", "invite", "resemblance", "gifts"]):
		return ["favourites.json is damaged"]
	var errors: Array[String] = []
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAMPAGES)).districts
	for id: String in parsed.districts:
		if not known.has(id) or int(parsed.districts[id].get("visits", 0)) < 1:
			errors.append("favourites.json: %s is damaged" % id)
	if int(parsed.invite.get("first", 0)) < 1 or int(parsed.invite.get("again", 0)) < 1:
		errors.append("favourites.json: the festival needs its days")
	# There must be a gift for every body.
	if not parsed.gifts.all(func(slot: Variant) -> bool: return slot in Genes.SLOTS) or not parsed.gifts.any(func(slot: String) -> bool: return "none" not in Genes.parts(slot)):
		errors.append("favourites.json: a gift is damaged")
	return errors
