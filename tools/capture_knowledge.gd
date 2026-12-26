extends "res://tools/capture_game.gd"
## What is known of the same kaiju before the lab has any machines, once it has
## been tried out, and with each machine; and abilities nobody has seen yet.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_knowledge.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Parts = preload("res://scripts/rules/parts.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined("asura"))
	run.selected = 3
	run.find(3).genome.slots.species = ["phoenix", "none"]
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 0.5)
	await press("card")
	await seconds(0.3)
	await shot("known_little")
	await press("genes")
	await seconds(0.2)
	await shot("known_little_genes")
	await press("genes")
	await press("fight")
	await frames(3)
	play = main.screens.current
	await sculpted("known_little_fight", 1.0)
	await press("leave")
	await frames(3)
	play = main.screens.current
	run.find(3).known.assign([run.find(3).loves(), run.find(3).dislikes()])
	run.machines.assign(["press", "scales", "meter", "scanner", "scanner2"])
	# Every part seen at work: as long as the genes page gets.
	for slot: String in Parts.data():
		for part: String in Parts.data()[slot]:
			run.seen.append("part:%s:%s" % [slot, part])
	run.selected = 3
	await sculpted("", 0.5)
	await press("card")
	await seconds(0.3)
	await shot("known_much")
	await press("genes")
	await seconds(0.2)
	await shot("known_much_genes")
	await press("genes")
	run.machines.append("scanner3")
	await press("genes")
	await seconds(0.2)
	await shot("known_carrier_genes")
	run.machines.erase("scanner3")
	await press("card")
	await press("machines")
	await seconds(0.3)
	await shot("known_machines")
