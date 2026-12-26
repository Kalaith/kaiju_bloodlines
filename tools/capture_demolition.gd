extends "res://tools/capture_game.gd"
## Watching a finished job. The west tower by crews of one, two and three, with
## finishing and skipping back to the report, then the target of every district:
## before the first blow, mid-collapse, and when the dust has cleared.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_demolition.gd [-GameArgs '--only=harbour']
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")

var main: Node
var only: String = ""


func tour() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	main = await open_scene("res://scenes/main.tscn")
	if only in ["", "report"]:
		await _from_the_report()
	var districts: Array = main.Rampage.data().districts.keys()
	for i in range(districts.size()):
		if only in ["", districts[i]]:
			await _job(districts[i], i % 3 + 1)
	for crew: int in [2, 3]:
		if only in ["", "crews"]:
			await _job("towers", crew, "crew_%d" % crew)


## A working day at a seed, with this many going out.
func _morning(crew: int) -> RefCounted:
	var run: RefCounted = Run.new_game(12)
	for form: String in ["wyvern", "bastion"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	for one: RefCounted in run.roster:
		one.growth = maxf(one.growth, 0.8)
	run.raid_day = 30
	for i in range(crew):
		run.join_party(run.roster[[0, 2, 3][i]])
	return run


func _from_the_report() -> void:
	var run: RefCounted = _morning(2)
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 0.5)
	await press("next")
	await seconds(1.0)
	await shot("demolition_report")
	var kept: Array = [run.day, run.funds, run.report.duplicate(), run.snapshot()]
	await press("report_watch")
	await _until(1.0)
	await press_key(KEY_ESCAPE)
	await _check_back(run, kept, "skipping")
	await press("report_watch")
	await _until(11.5)
	await seconds(0.6)
	await _check_back(run, kept, "finishing")
	await press("report")
	await frames(3)
	if not run.report.is_empty() or play.buttons.has("report_watch"):
		push_error("The report did not close")
		failed = true


func _check_back(run: RefCounted, kept: Array, how: String) -> void:
	await frames(4)
	play = main.screens.current
	if play.name.begins_with("Demolition") or not play.buttons.has("report_watch") or not play.buttons.report_watch.has_focus():
		push_error("No way back to the report after " + how)
		failed = true
	if [run.day, run.funds, run.report, run.snapshot()] != kept:
		push_error("The game changed by " + how)
		failed = true
	await sculpted("", 0.3)


func _job(district: String, crew: int, label: String = district) -> void:
	var run: RefCounted = _morning(crew)
	main.run = run
	run.report = {"district": district, "crew": run.party.map(run.find)}
	main.open_demolition()
	await _until(1.5)
	await shot("demolition_%s_before" % label)
	if district == "reservoir":
		await _until(4.2)
		await shot("demolition_reservoir_seeping")
	await _until(4.9)
	await shot("demolition_%s_during" % label)
	await _until(10.2)
	await shot("demolition_%s_after" % label)
	run.report = {}


func _until(time: float) -> void:
	await frames(2)
	var stage: Node3D = main.screens.current.stage
	while is_instance_valid(stage) and stage.time < time:
		await frames(1)
