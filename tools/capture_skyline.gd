extends "res://tools/capture_game.gd"
## The same city through all five looks of its confidence, up and down again, with
## raid damage, demolition dust and a boss on its way over the last of them.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_skyline.gd [-GameArgs '--only=busy']
## `--only` takes looks or busy.
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const LOOKS: Dictionary = {"shuttered": 5, "quiet": 25, "ordinary": 50, "building": 65, "party": 90}


func tour() -> void:
	var only: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined("wyvern"))
	for one: RefCounted in run.roster:
		one.job = ["power", "reflex", "endurance"][one.id - 1]
	run.raid_day = 1000
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 0.5)
	if only in ["", "looks"]:
		for id: String in LOOKS:
			await _live(LOOKS[id])
			await shot("city_" + id)
		for id: String in ["building", "ordinary", "quiet", "shuttered"]:
			await _live(LOOKS[id])
			if play.stage.skyline._look != LOOKS.keys().find(id):
				push_error("The city did not come back down to " + id)
				failed = true
	if only in ["", "busy"]:
		run.worked = "foundry"
		run.damaged = "harbour"
		for one: Array in [["shuttered", 48], ["party", 48], ["party", 50]]:
			run.day = one[1]
			run.raid_day = 50
			await _live(LOOKS[one[0]])
			await shot("city_busy_%s_%d" % [one[0], one[1]])


func _live(confidence: int) -> void:
	play.main.run.confidence = confidence
	play.refresh()
	await frames(3)
	while play.main.portraits.is_busy():
		await frames(2)
	await seconds(1.5)
