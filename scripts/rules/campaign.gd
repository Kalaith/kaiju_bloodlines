extends RefCounted
## What the lab has to show for itself once the World Eater is beaten. All of it
## is worked out from the book and the boss nights.
## Rules code: no scene tree, no Time and no global randomness.
const Book = preload("res://scripts/rules/book.gd")
const Boss = preload("res://scripts/rules/boss.gd")
## How a defender or traveller was lost.
const LOST: Array[String] = ["fallen", "lost"]


## Whether the win is still to be celebrated: once ever, when the reports are read.
static func is_due(run: RefCounted) -> bool:
	return run.saved_on > 0 and not run.cheered and run.raid_report.is_empty() and run.report.is_empty()


## {day, houses (names of founders with living blood), founders, raised, generation,
## fallen (names), legends (names), bosses (names, in order, once each)}
static func summary(run: RefCounted) -> Dictionary:
	var book: RefCounted = Book.of(run)
	var own: Array = book.pages.values()
	var houses: Array[Dictionary] = book.houses()
	var bosses: Array[String] = []
	for row: Dictionary in run.boss_log:
		if row.won and Boss.one(row.id).name not in bosses:
			bosses.append(Boss.one(row.id).name)
	return {
		"day": run.saved_on,
		"houses": houses.filter(func(one: Dictionary) -> bool: return one.living > 0).map(func(one: Dictionary) -> String: return book.pages[one.founder].name),
		"founders": houses.size(),
		"raised": own.size(),
		"generation": own.map(func(one: Dictionary) -> int: return one.kaiju.genome.generation).max(),
		"fallen": own.filter(func(one: Dictionary) -> bool: return one.how in LOST).map(func(one: Dictionary) -> String: return one.name),
		"legends": own.filter(func(one: Dictionary) -> bool: return one.kaiju.legend != "").map(func(one: Dictionary) -> String: return one.name),
		"bosses": bosses,
	}
