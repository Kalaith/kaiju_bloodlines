extends RefCounted
## What a kaiju has lived through, counted: `kaiju.life` is a plain list of
## numbers by name, so that new things can be counted without touching the save.
## Children are not counted here; the bloodline knows them (see `children`).
## Rules code: no scene tree, no Time and no global randomness.

## Days spent on a ground, on watch or at rest: DAY + the job.
const DAY: String = "day:"
## Days in the city: RAMPAGE + the district.
const RAMPAGE: String = "rampage:"
const FIGHTS: String = "fights"
const FIGHTS_WON: String = "fights_won"
const RAIDS: String = "raids"
const RAIDS_WON: String = "raids_won"
## Named bosses it helped to beat, also counted among the raids.
const BOSSES_WON: String = "bosses_won"
## Times it was brought down and lived, in fights and in raids.
const DOWNS: String = "downs"
const RAID_DOWNS: String = "raid_downs"
## Essence it was fed.
const FED: String = "fed"
const BLOWS: String = "blows"
## The most enemies that struck it in one battle.
const MOST_FOES: String = "most_foes"
## Days it trained beside another.
const COMPANY: String = "company"
## Journeys into the wilds it came home from.
const WILDS: String = "wilds"


static func count(kaiju: RefCounted, what: String, much: int = 1) -> void:
	kaiju.life[what] = kaiju.life.get(what, 0) + much


static func of(kaiju: RefCounted, what: String) -> int:
	return kaiju.life.get(what, 0)


## Everything whose name starts like this, together: all rampages, say.
static func all_of(kaiju: RefCounted, start: String) -> int:
	var total: int = 0
	for what: String in kaiju.life:
		if what.begins_with(start):
			total += kaiju.life[what]
	return total


## A battle it fought in as fighter `index`.
static func after_battle(kaiju: RefCounted, battle: RefCounted, index: int, raid: bool) -> void:
	count(kaiju, RAIDS if raid else FIGHTS)
	if battle.won:
		count(kaiju, RAIDS_WON if raid else FIGHTS_WON)
	if battle.fighters[index].health <= 0.0:
		count(kaiju, RAID_DOWNS if raid else DOWNS)
	var blows: int = battle.log.filter(func(one: Dictionary) -> bool: return one.kind == "hit" and one.to == index).size()
	if blows > 0:
		count(kaiju, BLOWS, blows)
	kaiju.life[MOST_FOES] = maxi(of(kaiju, MOST_FOES), battle.attackers(index).size())


## The page of someone who left: all it was on its last day.
static func page(kaiju: RefCounted, how: String, day: int) -> Dictionary:
	return {"id": kaiju.id, "name": kaiju.genome.name, "how": how, "day": day, "kaiju": kaiju.snapshot()}


## Everyone who ever lived here, as snapshots by id: those alive, then those gone.
static func everyone(run: RefCounted) -> Dictionary:
	var found: Dictionary = {}
	for kaiju: RefCounted in run.living():
		found[kaiju.id] = kaiju.snapshot()
	for one: Dictionary in run.gone:
		if not found.has(one.id):
			found[one.id] = one.kaiju
	return found


## The ids of all its children, living and gone.
static func children(run: RefCounted, id: int) -> Array[int]:
	var found: Array[int] = []
	for kaiju: RefCounted in run.living():
		if id in kaiju.parents:
			found.append(kaiju.id)
	for one: Dictionary in run.gone:
		if one.kaiju.parents.any(func(parent: Variant) -> bool: return int(parent) == id) and one.id not in found:
			found.append(one.id)
	return found


static func is_sound(life: Variant) -> bool:
	return life is Dictionary and life.keys().all(func(what: Variant) -> bool:
		return what is String and (life[what] is int or life[what] is float) and life[what] >= 0)
