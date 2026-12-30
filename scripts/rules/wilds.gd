extends RefCounted
## A journey into the wilds: days on its own, from which many never return. One
## that does has changed out there, or is close to it.
## `run.wilds` holds {kaiju, region, back (the day it is home), risk (of dying, settled
## when it left)}. Those out there keep their place but are not in the roster.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Life = preload("res://scripts/rules/life.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const Populations = preload("res://scripts/rules/populations.gd")
const WildEggs = preload("res://scripts/rules/wild_eggs.gd")
const PATH: String = "res://data/wilds.json"
## What became of one, in `run.wilds_report`.
const LOST: String = "lost"
const CHANGED: String = "changed"
const CLOSER: String = "closer"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func kaiju_in(run: RefCounted) -> Array[RefCounted]:
	var found: Array[RefCounted] = []
	for one: Dictionary in run.wilds:
		found.append(one.kaiju)
	return found


## "" when it can set out, or the label key that says why not.
static func block(run: RefCounted, kaiju: RefCounted) -> String:
	if not kaiju.is_adult():
		return "rampage_young"
	if run.wilds.size() >= int(data().places):
		return "wilds_full"
	return "wilds_few" if Leaving.block(run) != "" else ""


## How likely it is never to return, 0 to 1. Being well trained and evolved
## helps; setting out tired or hurt does not.
static func risk(kaiju: RefCounted) -> float:
	var rules: Dictionary = data().risk
	var much: float = float(rules.base) - float(rules.trained) * minf(kaiju.training() / kaiju.capacity(), 1.0)
	much -= float(rules.per_step) * (kaiju.forms.size() + kaiju.realm)
	much += float(rules.tired) * kaiju.fatigue / 100.0 + float(rules.hurt) * kaiju.wound / 100.0
	return clampf(much, float(rules.least), float(rules.most))


static func send(run: RefCounted, kaiju: RefCounted, region: String = "coast") -> bool:
	if block(run, kaiju) != "" or not data().regions.has(region):
		return false
	run.wilds.append({"kaiju": kaiju, "region": region, "back": run.day + int(data().days), "risk": risk(kaiju)})
	Leaving.take_out(run, kaiju)
	return true


## Another night out there, and for some the last.
static func night(run: RefCounted) -> void:
	run.wilds_report.clear()
	# Nobody took what was offered yesterday.
	run.found_eggs.clear()
	for trip: Dictionary in run.wilds.duplicate():
		var kaiju: RefCounted = trip.kaiju
		kaiju.age += 1
		if trip.back > run.day + 1:
			continue
		run.wilds.erase(trip)
		var end: String = LOST
		if run.rng.randf() < trip.risk:
			Leaving.fall(run, kaiju, LOST)
		else:
			end = _come_home(run, kaiju)
			WildEggs.look_for(run, kaiju, trip.region)
		run.wilds_report.append({"id": kaiju.id, "name": kaiju.genome.name, "end": end, "species": kaiju.species()})


static func _come_home(run: RefCounted, kaiju: RefCounted) -> String:
	run.roster.append(kaiju)
	kaiju.job = "rest"
	kaiju.fatigue = int(data().fatigue)
	Life.count(kaiju, Life.WILDS)
	var changes: bool = run.rng.randf() < float(data().changed)
	var share: float = 1.0 if changes else float(data().closer)
	if kaiju.next_forms().is_empty():
		_fill_up(kaiju, share)
		# What the next realm asks for, or most of it.
		kaiju.insight = maxf(kaiju.insight, Realm.needed(kaiju.realm) * share)
		if changes and kaiju.can_ascend():
			run.break_through(kaiju)
			return CHANGED
		return CLOSER
	var form: String = _nearest(run, kaiju)
	if form != "":
		_train_towards(kaiju, Genes.form(form).needs, share)
		if changes and kaiju.can_evolve(form):
			run.take_a_form(kaiju)
			return CHANGED
	kaiju.insight += float(data().insight)
	return CLOSER


## The form open to one of its kind that its training is closest to.
static func _nearest(run: RefCounted, kaiju: RefCounted) -> String:
	var best: Array[String] = []
	var least: float = INF
	for id: String in kaiju.next_forms().filter(kaiju.fits):
		var short: float = 0.0
		for stat: String in Genes.form(id).needs:
			short += maxf(float(Genes.form(id).needs[stat]) - kaiju.raised[stat], 0.0)
		if short < least - 0.001:
			least = short
			best.clear()
		if short <= least + 0.001:
			best.append(id)
	return "" if best.is_empty() else best[run.rng.randi_range(0, best.size() - 1)]


## Closes this share of what it lacks. Past its peak, what the form does not ask
## for gives way.
static func _train_towards(kaiju: RefCounted, needs: Dictionary, share: float) -> void:
	for stat: String in needs:
		kaiju.raised[stat] += maxf(float(needs[stat]) - kaiju.raised[stat], 0.0) * share
	var over: float = kaiju.training() - kaiju.capacity()
	var spare: Dictionary = {}
	var total: float = 0.0
	for stat: String in Genes.STATS:
		spare[stat] = maxf(kaiju.raised[stat] - float(needs.get(stat, 0.0)), 0.0)
		total += spare[stat]
	if over > 0.0 and total > 0.0:
		for stat: String in spare:
			kaiju.raised[stat] -= spare[stat] * minf(over / total, 1.0)


## Fills this share of its free room, evenly.
static func _fill_up(kaiju: RefCounted, share: float) -> void:
	var goal: float = lerpf(kaiju.training(), kaiju.capacity(), share)
	for i in range(Genes.STATS.size()):
		var open: Array = Genes.STATS.filter(func(stat: String) -> bool: return kaiju.raised[stat] < 1.0)
		var each: float = maxf(goal - kaiju.training(), 0.0) / maxi(open.size(), 1)
		for stat: String in open:
			kaiju.grow(stat, each)


static func problems() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return ["wilds.json is not a JSON object"]
	var errors: Array[String] = []
	for key: String in ["days", "places", "risk", "changed", "closer", "insight", "fatigue", "regions", "eggs"]:
		if not parsed.has(key):
			errors.append("wilds.json: %s is missing" % key)
	for key: String in ["base", "trained", "per_step", "tired", "hurt", "least", "most"]:
		if not parsed.get("risk", {}).has(key):
			errors.append("wilds.json: risk has no %s" % key)
	errors.append_array(Populations.problems(parsed.get("regions")))
	errors.append_array(WildEggs.problems(parsed.get("eggs")))
	return errors
