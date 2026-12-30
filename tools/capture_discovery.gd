extends "res://tools/capture_change.gd"


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.shows_changes = true
	var run: RefCounted = Run.new_game(12)
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	a.growth = 1.0
	b.growth = 1.0
	a.genome.slots.back = ["wings", "wings"]
	b.genome.slots.back = ["plates", "plates"]
	for i in range(2):
		var baby: RefCounted = Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, run.rng)
		while baby.variation("back").is_empty():
			baby = Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, run.rng)
		run.eggs.append({"genome": baby.snapshot(), "parents": [a.id, b.id], "days": 1})
	run.raid_day = run.day + 1
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("")
	await press("next")
	await _until(1.25)
	await shot("discovery_hatch")
	await press_key(KEY_ESCAPE, 1, 3)
	if _scene() != null or run.day != run.raid_day or run.first_hatch.is_empty():
		push_error("Skipped hatch lost the record or displaced the raid")
		failed = true
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.snapshot()))
	if not Run.problems(saved).is_empty():
		push_error(str(Run.problems(saved)))
		failed = true
	run = Run.from_snapshot(saved)
	main._play(run)
	await frames(3)
	main.open_book(int(run.first_hatch.child.id))
	await frames(3)
	play = main.screens.current
	await press("firsts")
	await shot("discovery_firsts")
	await press("replay_plated_wings")
	await seconds(1.0)
	await shot("discovery_replay")
	await press("back")
