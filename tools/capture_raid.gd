extends "res://tools/capture_game.gd"
## Standing watch, a raid led by an exile, shown by itself, and the morning after,
## and parting with a kaiju.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_raid.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Raid = preload("res://scripts/rules/raid.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["wyvern", "hydra", "bastion", "ravager", "colossus"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	for i in range(run.roster.size()):
		run.roster[i].growth = 1.0
		run.roster[i].job = ["power", "guard", "rest", "endurance", "watch", "watch", "reflex"][i]
	run.raid_rank = 7
	Leaving.exile(run, run.roster[6])
	run.exiles[0].back = 1
	run.day = 20
	Raid.plan(run)
	run.day = run.raid_day - 1
	run.essence = {"fire": 6, "ice": 3}
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("raid_warning", 1.0)
	await drag_to(3, "watch", "raid_drag")
	if run.find(3).job != "watch":
		push_error("Dragging to the watch did nothing")
		failed = true
	await seconds(2.0)
	await press("next")
	await seconds(1.0)
	await shot("raid_watch")
	var order: Array = Raid.guards(run).map(func(one: RefCounted) -> int: return one.id)
	await press("guard_%d" % order[0])
	await press("guard_%d" % order[1])
	if Raid.guards(run)[0].id != order[1]:
		push_error("Swapping guards did nothing")
		failed = true
	await seconds(0.3)
	await shot("raid_swapped")
	main.shows_changes = true
	await press("next")
	await frames(2)
	main.shows_changes = false
	if run.raid_report.is_empty() or run.raid_report.battle == null:
		push_error("There was no raid")
		failed = true
	play = main.screens.current
	if play.name != "FightScreen" and not play.buttons.has("skip"):
		push_error("The raid did not show itself")
		failed = true
	await sculpted("", 5.0)
	await shot("raid_replay")
	await press("skip")
	await seconds(0.6)
	await shot("raid_replay_over")
	await press("back")
	play = main.screens.current
	await sculpted("", 0.6)
	# Whatever the night changed comes first.
	for scene: Node in play.get_children().filter(func(one: Node) -> bool: return one.has_method("_skip")):
		scene._skip(true)
	await seconds(1.0)
	await shot("raid_report")
	await press("raid_done")
	await choose(run.roster.filter(func(one: RefCounted) -> bool: return one.next_forms().is_empty())[0].id)
	await press("leave")
	await seconds(0.3)
	await shot("leave_page")
	var before: int = run.roster.size()
	await press("retire")
	if run.roster.size() != before - 1 or run.bloodline <= 1.0:
		push_error("It did not retire")
		failed = true
	await seconds(0.6)
	await shot("leave_retired")
