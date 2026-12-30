extends "res://tools/capture_change.gd"
## Inspect all saved discoveries in the Book after a normal hatch and reload.


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	a.growth = 1.0
	b.growth = 1.0
	for row: Dictionary in Run.Genes.data().variations:
		a.genome.slots[row.slot] = [row.shown, row.shown]
		b.genome.slots[row.slot] = [row.hidden, row.hidden]
		var child: RefCounted = Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, run.rng)
		while child.variation(row.slot).is_empty():
			child = Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, run.rng)
		run.eggs.append({"genome": child.snapshot(), "parents": [a.id, b.id], "days": 1})
	run.next_day()
	run = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
	main._play(run)
	await frames(4)
	main.open_book(int(run.first_hatch.child.id))
	await frames(3)
	play = main.screens.current
	await press("firsts")
	await shot("g5a_firsts")
	await press("replay_plated_wings")
	await seconds(1.0)
	await shot("g5a_wings_replay")
	await press("back")
	await press("replay_crested_sail")
	await seconds(1.0)
	await shot("g5a_sail_replay")
	await press("back")
	await press("replay_canopy_antlers")
	await seconds(1.0)
	await shot("g5d_antlers_replay")
	await press("back")
