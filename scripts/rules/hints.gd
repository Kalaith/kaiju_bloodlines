extends RefCounted
## What Pip offers when the player seems stuck: a training ground nobody has ever
## tried, drops turned down again and again, a first raid nobody stands ready for,
## and money for the Lab lying about. Each is for as long as the game is open: once
## the player has done the thing, its hint never comes back. It reads the run and
## changes nothing in it.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const DROPS: String = "drops"
const RAID: String = "raid"
const GROUND: String = "ground"
const LAB: String = "lab"
## Drops turned down in a row before Pip says why.
const TRIES: int = 3
## From this day an untried ground counts as overlooked.
const SETTLED: int = 4
## Days that money for the Lab lies about first.
const IDLE_DAYS: int = 2
## What there is to do about each reason for turning a drop down.
const ADVICE: Dictionary = {"rampage_young": "pip_drop_young", "rampage_tired": "pip_drop_tired", "ground_full": "pip_drop_full", "rampage_full": "pip_drop_full", "wilds_full": "pip_drop_full"}

## Which hints did their work: id -> true.
var done: Dictionary = {}
## The drops turned down since one last succeeded, and the last of them.
var _turned_down: int = 0
var _last: Dictionary = {}
## The ground Pip is looking at, or "".
var _ground: String = ""
var _seed: int = 0
var _day: int = 0
var _bought: String = ""
## The first day something in the Lab could be paid for, or 0.
var _rich_since: int = 0


## A drop was turned down: whom (its name), where (the place's name) and why (a label key).
func turned_down(who: String, where: String, why: String) -> void:
	_turned_down += 1
	_last = {"name": who, "place": where, "why": why}


func dropped() -> void:
	if _turned_down >= TRIES:
		done[DROPS] = true
	_turned_down = 0


## Takes note of where things stand. As often as anyone likes.
func look(run: RefCounted) -> void:
	var bought: String = str(run.machines, run.works)
	if run.seed_value != _seed:
		_seed = run.seed_value
		_bought = bought
		_rich_since = 0
		_ground = ""
		_turned_down = 0
	if run.day != _day:
		# Yesterday's trouble.
		_day = run.day
		_turned_down = 0
	if bought != _bought:
		_bought = bought
		done[LAB] = true
	if cheapest(run) == "":
		_rich_since = 0
	elif _rich_since == 0:
		_rich_since = run.day
	if not Raid.guards(run).is_empty():
		done[RAID] = true
	if _ground != "" and _is_used(run, _ground):
		done[GROUND] = true
	_ground = "" if done.has(GROUND) else _overlooked(run)


## Whether nobody ever held off a raid here and nobody is about to.
func needs_guard(run: RefCounted) -> bool:
	return not done.has(RAID) and run.raid_rank == 0 and run.boss_log.is_empty() and Raid.is_near(run) and Raid.guards(run).is_empty()


## Why drops keep failing, as a line for Pip, or empty.
func refusal() -> Dictionary:
	if done.has(DROPS) or _turned_down < TRIES:
		return {}
	return {"text": ADVICE.get(_last.why, "pip_drop_other"), "args": _last}


## What to try on a quiet day, as a line for Pip with `ground` or `lab`, or empty.
func idea(run: RefCounted) -> Dictionary:
	if _ground != "":
		return {"text": "pip_try_ground", "args": {"stat": Genes.data().stats[_ground]}, "ground": _ground}
	if not done.has(LAB) and _rich_since > 0 and run.day - _rich_since >= IDLE_DAYS:
		return {"text": "pip_try_lab", "args": {"name": name_of(cheapest(run))}, "lab": true}
	return {}


static func name_of(id: String) -> String:
	return Machines.work(id).name if id in Machines.works() else Machines.one(id).name


## The least dear thing in the Lab there is money for, or "".
static func cheapest(run: RefCounted) -> String:
	var best: String = ""
	var least: float = INF
	for id: String in Machines.offered(run) + Machines.works():
		var price: float = float(Machines.work_price(run, id)) if id in Machines.works() else float(Machines.one(id).price)
		if price <= run.funds and price < least:
			least = price
			best = id
	return best


static func _is_used(run: RefCounted, stat: String) -> bool:
	return run.roster.any(func(one: RefCounted) -> bool: return one.job == stat or stat in one.known)


## A ground nobody here ever tried, though somebody rested could go there today.
static func _overlooked(run: RefCounted) -> String:
	if run.day < SETTLED:
		return ""
	for stat: String in Genes.STATS:
		if not _is_used(run, stat) and run.roster.any(func(one: RefCounted) -> bool: return one.id not in run.party and not run.too_tired(one, stat) and run.ground_block(one, stat) == ""):
			return stat
	return ""
