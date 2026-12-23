extends RefCounted
## The meadow behind the paddock: a few retired kaiju that still breed. They
## take no place, do no work and fight nobody. Each lays a set number of eggs,
## with days of rest between, always with someone from the paddock, so that the
## generations go on. After its last egg it leaves for good.
## `run.meadow` holds {kaiju, eggs (it may still lay), rest (days until the next)}.
## Rules code: no scene tree, no Time and no global randomness.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Book = preload("res://scripts/rules/book.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Life = preload("res://scripts/rules/life.gd")


static func has_room(run: RefCounted) -> bool:
	return run.meadow.size() < Balance.integer("meadow.places")


static func enter(run: RefCounted, kaiju: RefCounted) -> void:
	kaiju.job = "rest"
	kaiju.fatigue = 0
	run.meadow.append({"kaiju": kaiju, "eggs": Balance.integer("meadow.eggs"), "rest": 0})


## Its place in the meadow, or {} for one that is not there.
static func place_of(run: RefCounted, kaiju: RefCounted) -> Dictionary:
	for one: Dictionary in run.meadow:
		if one.kaiju == kaiju:
			return one
	return {}


static func kaiju_in(run: RefCounted) -> Array[RefCounted]:
	var found: Array[RefCounted] = []
	for one: Dictionary in run.meadow:
		found.append(one.kaiju)
	return found


## What stands in the way of an egg of these two, or "".
static func block(run: RefCounted, a: RefCounted, b: RefCounted) -> String:
	var places: Array = [place_of(run, a), place_of(run, b)].filter(func(one: Dictionary) -> bool: return not one.is_empty())
	if places.size() == 2:
		return "breed_elders"
	return "breed_elder_rests" if places.size() == 1 and places[0].rest > 0 else ""


## The great deeds of its life: one for each title it could bear.
static func deeds(kaiju: RefCounted) -> int:
	var count: int = Book.data().titles.filter(func(one: Dictionary) -> bool: return Growth.answer(kaiju, one) >= 1.0).size()
	return mini(count, Balance.integer("meadow.deeds_most"))


## An egg of one from the meadow: its deeds lift the child's potential.
static func bless(kaiju: RefCounted, child: RefCounted) -> void:
	for stat in Genes.STATS:
		child.potential[stat] = mini(child.potential[stat] + deeds(kaiju) * Balance.integer("meadow.deed_potential"), 100)


static func laid(place: Dictionary) -> void:
	place.eggs -= 1
	place.rest = Balance.integer("meadow.rest_days")


static func night(run: RefCounted) -> void:
	for place: Dictionary in run.meadow.duplicate():
		place.kaiju.age += 1
		place.rest = maxi(place.rest - 1, 0)
		if place.eggs <= 0 and place.rest == 0:
			run.meadow.erase(place)
			run.gone.append(Life.page(place.kaiju, "retired", run.day))
			run._tell("news_elder_gone", {"name": place.kaiju.genome.name})
