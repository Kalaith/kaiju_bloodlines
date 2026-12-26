extends "res://tools/capture_fight.gd"
## Three against three evolved rivals, skipped to the end.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_fight_three.gd


func tour() -> void:
	await arrive(8, 60)
	await sculpted("fight_three", 1.5)
	await press("start")
	await seconds(4.0)
	await shot("fight_three_early")
	await press("skip")
	await seconds(1.5)
	_check_results()
	await shot("fight_three_over")
	if play.phase != "done" or Engine.time_scale != 1.0:
		push_error("Skipping did not finish the battle")
		failed = true
