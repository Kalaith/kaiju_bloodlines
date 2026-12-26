extends "res://tools/capture_game.gd"
## Compare the last meadow place, a full meadow and the last two residents.
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["asura", "titan", "hydra", "reaper"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	for id: int in [3, 4]:
		Leaving.retire(run, run.find(id), true)
	var traveller: RefCounted = run.find(1)
	traveller.growth = 1.0
	traveller.fatigue = 100
	traveller.wound = 100
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 0.6)
	await drag_to(1, "wilds")
	await shot("wilds_max_risk")
	await press("cancel")
	if not run.wilds.is_empty() or run.selected != 1:
		failed = true
	await choose(5)
	await press("leave")
	await shot("leave_page")
	await press("meadow")
	await sculpted("", 0.4)
	await choose(6)
	await press("leave")
	await shot("leave_full")
	if not play.buttons.meadow.disabled or play.buttons.retire.disabled:
		failed = true
	await press("cancel")
	await choose(1)
	await press("leave")
	await press("exile")
	await sculpted("", 0.4)
	await choose(6)
	await press("leave")
	await shot("leave_blocked")
	for key: String in ["retire", "meadow", "exile"]:
		if not play.buttons[key].disabled:
			failed = true
	await press("cancel")
	if run.selected != 6 or run.roster.size() != 2:
		failed = true
