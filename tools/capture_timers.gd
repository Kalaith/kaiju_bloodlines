extends "res://tools/capture_game.gd"
## The last night before a raid, a hatch and a return from the wilds.
const KaijuLeaving = preload("res://scripts/rules/leaving.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["asura", "titan", "hydra"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	run.day = run.raid_day - 1
	run.roster[0].growth = 1.0
	run.roster[1].age = 1
	KaijuLeaving.retire(run, run.find(3), true)
	run.breed(run.find(1), run.meadow[0].kaiju)
	run.eggs[0].days = 1
	run.meadow[0].rest = 1
	Run.Wilds.send(run, run.find(4))
	run.wilds[0].back = run.day + 1
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("timers_tomorrow")
	await press("next")
	await sculpted("timers_tonight")
