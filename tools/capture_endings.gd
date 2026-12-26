extends "res://tools/capture_fight.gd"
## How fights end: one duel watched fast, and three skipped to the end.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_endings.gd [-GameArgs --only=duel]
const PARTS: Array[String] = ["duel", "skip"]


func tour() -> void:
	for part in PARTS:
		if "--only=" + part in OS.get_cmdline_user_args() or not "--only=" in " ".join(OS.get_cmdline_user_args()):
			await call("_" + part)


func _duel() -> void:
	await arrive(1)
	while play.team.size() > 1:
		await press("card_%d" % play.team[-1])
	await press("start")
	await press("speed")
	var waited: float = 0.0
	while play.phase == "watch" and waited < 40.0:
		await seconds(0.2)
		waited += 0.2
	_check_nothing_left()
	await seconds(1.4)
	await shot("ending_duel")


func _skip() -> void:
	await arrive(5)
	await press("start")
	await seconds(4.0)
	await press("skip")
	await frames(2)
	_check_nothing_left()
	await seconds(1.6)
	await shot("ending_skipped")


func _check_nothing_left() -> void:
	if play.phase != "done" or not play._floats.is_empty():
		push_error("Words are left over the results")
		failed = true
