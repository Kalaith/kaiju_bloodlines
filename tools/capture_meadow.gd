extends "res://tools/capture_game.gd"
## Retiring to the meadow, breeding from there, and visiting one in the book.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_meadow.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["asura", "titan", "hydra", "reaper"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	run.roster[0].growth = 1.0
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 0.5)
	for id: int in [3, 4]:
		await choose(id)
		await press("leave")
		if id == 3:
			await shot("meadow_leave")
		await press("meadow")
	if run.meadow.size() != 2:
		push_error("Nobody went to the meadow")
		failed = true
	await sculpted("meadow", 3.0)
	await choose(1)
	await press("breed")
	await shot("meadow_mates")
	await press("mate_3")
	await press("lay")
	if run.eggs.size() != 1:
		push_error("No egg from the meadow")
		failed = true
	# The card may lie over the meadow.
	await press("card")
	await click(body_point(4), 1, 2)
	await seconds(0.4)
	if main.screens.current.name != "BookScreen":
		push_error("Clicking an elder opened no book")
		failed = true
	await shot("meadow_book")
