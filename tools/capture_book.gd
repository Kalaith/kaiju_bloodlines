extends "res://tools/capture_game.gd"
## The bloodline book: a deep tree, houses, mutations and firsts, clicked through.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_book.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")


func tour() -> void:
	var run: RefCounted = Run.new_game(12)
	for i in range(3):
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	for one: RefCounted in run.roster:
		one.growth = 1.0
	# A few dozen lives, so that there is something to tell.
	for i in range(46):
		var a: RefCounted = run.roster[(i * 3) % run.roster.size()]
		var b: RefCounted = run.roster[(i * 3 + 1 + i % 2) % run.roster.size()]
		if a == b:
			continue
		var child: RefCounted = Kaiju.make(Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, run.rng), 1.0)
		child.parents.assign([a.id, b.id])
		child.life = {"day:power": i, "day:watch": i % 7, "raids": i % 8, "raids_won": i % 7, "fights": 5, "fights_won": i % 6, "blows": i * 6, "rampage:docks": i % 9}
		child.age = 20 + i
		run._join(child)
		run.day += 3
		if run.roster.size() > 9:
			Leaving._go(run, run.roster[i % 4], ["retired", "fallen", "exiled"][i % 3])
	run.selected = run.roster[-1].id
	run.firsts.assign(["fire:ravager", "ice:ravager", "fire:drake", "element:steam", "element:storm", "power:breath:fire", "power:breath:ice", "realm:2", "legend:king", "species:king"])
	var main: Node = await open_scene("res://scenes/main.tscn")
	main._play(run)
	await frames(2)
	play = main.screens.current
	await press("book")
	play = main.screens.current
	await drawn()
	await shot("book_family")
	await press("go_%d" % play.book.parents(play.centre)[0])
	await drawn()
	await shot("book_parent")
	for page: String in ["houses", "mutations", "legends", "firsts"]:
		await press(page)
		await drawn()
		await shot("book_" + page)
	await press("back")
	await frames(2)
	if main.screens.current.name != "PlayScreen":
		push_error("Back did not lead to the paddock")
		failed = true


## Until every portrait on the page is made.
func drawn() -> void:
	await seconds(0.2)
	while root.get_node("Main").portraits.is_busy():
		await frames(1)
	await frames(2)
