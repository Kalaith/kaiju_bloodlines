extends "res://tools/capture_game.gd"
## The city as a named boss comes nearer. Each boss's own sign ten days before it,
## and the stages up to its night, a raid that comes first and the all-clear.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_omens.gd [-GameArgs '--only=signs']
## `--only` takes signs, stages or raid.
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Boss = preload("res://scripts/rules/boss.gd")

var game: Node
var lab: RefCounted


func tour() -> void:
	var only: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	game = await open_scene("res://scenes/main.tscn")
	lab = Run.new_game(12)
	for form: String in ["behemoth", "wyvern"]:
		lab._join(Kaiju.make(Genome.wild(lab.rng), 1.0).imagined(form))
	for i in range(lab.roster.size()):
		lab.roster[i].growth = 1.0
		lab.roster[i].job = ["power", "reflex", "watch", "endurance"][i]
	lab.raid_day = 1000
	lab.cheered = true
	if only in ["", "signs"]:
		var night: int = 50
		for id: String in Boss.data().order + [Boss.data().goal] + Boss.data().endless:
			lab.saved_on = Boss.goal_day() if night > Boss.goal_day() else 0
			await _day(night - 10, "omen_%s" % id)
			night += 50
	if only in ["", "stages"]:
		lab.saved_on = 0
		for left: int in [10, 5, 2, 0]:
			lab.raid_day = Boss.goal_day() if left <= 2 else 1000
			await _day(Boss.goal_day() - left, "omen_stage_%d" % left)
		game.screens.current.stage.go_close(3)
		await seconds(1.5)
		await shot("omen_night_close")
		lab.raid_day = 1000
		lab.boss_log.assign([{"id": Boss.data().goal, "day": Boss.goal_day(), "won": true}])
		lab.saved_on = Boss.goal_day()
		lab.cheered = true
		await _day(Boss.goal_day() + 1, "omen_clear")
	if only in ["", "raid"]:
		lab.saved_on = 0
		lab.boss_log.clear()
		lab.raid_day = 46
		lab.worked = "foundry"
		lab.damaged = "reservoir"
		await _day(45, "omen_raid_first")


func _day(day: int, label: String) -> void:
	lab.day = day
	game._play(lab)
	await frames(2)
	play = game.screens.current
	await sculpted("", 1.6)
	await shot(label)
