extends "res://tools/capture_game.gd"
## The two city contracts, both on the same night.


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("game_first_day", 1.0)
	var opening: String = play._heading._news.get_child(0).text
	run = Run.from_snapshot(run.snapshot())
	main.run = run
	play.refresh()
	await frames(4)
	if play._heading._news.get_child(0).text != opening:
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
	if play._heading._news.get_child_count() != 0:
		push_error("A tired crew was offered work")
		failed = true
	run.roster[1].fatigue = 0
	play.refresh()
	await frames(4)
	if play._heading._news.get_child_count() != 1 or not play._heading._news.get_child(0).text.contains(run.roster[1].genome.name):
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
