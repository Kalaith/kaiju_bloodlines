extends "res://tools/capture_game.gd"
## The two city contracts, both on the same night.


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("game_first_day", 1.0)
	var hint: Label = play._heading._hint_steps
	var opening: String = hint.text
	run = Run.from_snapshot(run.snapshot())
	main.run = run
	play.refresh()
	await frames(4)
	if not hint.visible or hint.text != opening or hint.get_line_count() != 3:
		push_error("Opening instructions changed on reload")
		failed = true
	await press("store")
	if not play.buttons.buy_0.disabled:
		push_error("Store offers credit")
		failed = true
	await click(Vector2(160, 520), 1, 4)
	if play._store != null:
		push_error("Clicking outside did not close the store")
		failed = true
	await press("next")
	await seconds(0.6)
	await shot("city_first_job")
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 100
	play.refresh()
	await frames(4)
	if hint.visible or play._heading._hint_title.visible:
		push_error("A tired crew was offered work")
		failed = true
	run.roster[1].fatigue = 0
	play.refresh()
	await frames(4)
	if not hint.visible or not hint.text.contains(run.roster[1].genome.name):
		push_error("The hint did not name the rested kaiju")
		failed = true
	run.roster[0].fatigue = 0
	run.day = run.raid_day
	run.news.clear()
	run.essence = {"water": 8}
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	play.refresh()
	await sculpted("city_warning", 1.0)
	await drag_to(1, "city")
	await press("district_1")
	await seconds(0.6)
	await press("next")
	await seconds(1.0)
	if run.damaged == "" or run.report.is_empty() or play.stage.city._plumes.size() != 2 or run.essence.water > 5:
		push_error("Expected both a paid job and damage from the unguarded raid")
		failed = true
	await shot("city_damage")
	await press("raid_done")
	await press("report")
	await seconds(0.6)
	await shot("city_repairs")
	await press("next")
	if play.stage.city._plumes.size() != 0 or run.damaged != "":
		push_error("Repairs did not finish")
		failed = true

	await _busy_morning(run)


func _busy_morning(run: RefCounted) -> void:
	for i in range(5):
		run._join(Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0))
	run.day = run.raid_day
	run.raid_rank = 9
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 0
		kaiju.growth = 1.0
	Run.Wilds.send(run, run.roster.back())
	run.wilds[0].back = run.day + 1
	run.wilds[0].risk = 0.0
	for i in range(3):
		run.join_party(run.roster[i])
		run.set_job(run.roster[i + 3], "watch")
	play.refresh()
	await sculpted("", 0.3)
	await press("next")
	await sculpted("city_three_reports", 0.6)
	if run.report.get("tales", []).size() != 3 or run.raid_report.get("battle") == null or run.wilds_report.is_empty():
		push_error("Missing report on a busy morning")
		failed = true
		return
	var morning: int = run.day
	if not play.buttons.raid_done.has_focus():
		push_error("Pip took focus from the morning reports")
		failed = true
	await tap_control(play._heading._events, 1, 4)
	await press_key(KEY_ESCAPE, 1, 4)
	if run.day != morning or run.report.is_empty() or run.raid_report.is_empty() or run.wilds_report.is_empty():
		push_error("Reading the event log changed the morning")
		failed = true
	play.buttons.raid_done.grab_focus()
	var remaining: Array[String] = ["wilds_done", "raid_done", "report"]
	while not remaining.is_empty():
		var expected: String = "raid_done" if "raid_done" in remaining else "report"
		if not play.buttons[expected].has_focus():
			push_error("Unread report lost focus")
			failed = true
		for key in remaining:
			if not play.buttons.has(key) or not play.buttons[key].is_visible_in_tree():
				push_error("Missing action " + key)
				failed = true
				return
		var action: String = remaining.pop_front()
		await press(action)
		await frames(5)
		if run.day != morning or play.buttons.has(action):
			push_error("Closing " + action + " changed the day or left the report open")
			failed = true
		if not remaining.is_empty():
			await shot("city_after_" + action)
