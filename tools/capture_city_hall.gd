extends "res://tools/capture_game.gd"
## City Confidence: City Hall at the gate, a night with a paid crew and an open
## city, and the way back up to both rewards.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_city_hall.gd


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for i in range(3):
		run._join(Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	run.day = run.raid_day
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("", 0.6)
	await click(play.stage.sign_point("city") - Vector2(0, 40), 1, 4)
	_expect("the gate opens City Hall", play.buttons.has("hall_close"))
	await shot("hall_gate")
	await press_key(KEY_ESCAPE, 1, 4)
	_expect("Esc closes it", not play.buttons.has("hall_close"))
	play._heading._hall.grab_focus()
	await press_key(KEY_ENTER, 1, 4)
	_expect("the keyboard opens it", play.buttons.has("hall_close") and play.buttons.hall_close.has_focus())
	await press("hall_close")
	await drag_to(1, "city")
	await drag_to(2, "city")
	await press("next")
	await seconds(1.0)
	_expect("contract and open city are summed", run.confidence == 36 and run.hall_report.changes.size() == 2)
	await shot("hall_bad_night")
	await tap_control(play._heading._events, 1, 4)
	await shot("hall_events")
	await press_key(KEY_ESCAPE, 1, 4)
	await press("raid_done")
	await press("report")
	# Good work and a held watch bring the trust back.
	run.confidence = 58
	run.raid_day = run.day
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 0
	run.roster[3].blood = 40.0
	run.set_job(run.roster[3], "watch")
	play.refresh()
	await frames(3)
	await drag_to(1, "city")
	await press("next")
	await seconds(1.0)
	_expect("recovered past the first reward", run.confidence == 64)
	await shot("hall_recovered")
	await press("raid_done")
	await press("report")
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 0
	run.confidence = 80
	play.refresh()
	await frames(3)
	await drag_to(1, "city")
	await press("district_3")
	await seconds(0.4)
	_expect("the premium contract is taken", run.district == 3)
	await shot("hall_premium")


func _expect(what: String, ok: bool) -> void:
	if not ok:
		push_error("Expected: " + what)
		failed = true
