extends "res://tools/capture_game.gd"
## The trail into the wilds: carried there, asked about, away, and both ways home.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_wilds.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["ravager", "hydra", "wyvern"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	run.raid_day = 99
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 1.0)
	await drag_to(1, "wilds", "wilds_drag")
	if play.card.page != "wilds" or not run.wilds.is_empty():
		push_error("Dropping it on the trail did not ask")
		failed = true
	await seconds(0.3)
	await shot("wilds_ask")
	await press("wilds_go")
	await drag_to(3, "wilds")
	await press("wilds_go")
	if run.wilds.size() != 2:
		push_error("They did not set out")
		failed = true
		return
	await seconds(0.5)
	await shot("wilds_away")
	run.wilds[0].risk = 0.0
	run.wilds[1].risk = 1.0
	main.shows_changes = false
	for i in range(int(Wilds.data().days)):
		await press("next")
	await sculpted("wilds_home", 0.6)
	await press("wilds_done")
	# Once more, and this time it comes home evolved.
	main.shows_changes = true
	Wilds.data().changed = 1.0
	await drag_to(1, "wilds")
	await press("wilds_go")
	run.wilds[0].risk = 0.0
	for i in range(int(Wilds.data().days)):
		await press("next")
	if run.find(1).forms.is_empty():
		push_error("It did not come home evolved")
		failed = true
	await sculpted("", 3.4)
	await shot("wilds_changed")
