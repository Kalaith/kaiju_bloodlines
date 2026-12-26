extends "res://tools/capture_game.gd"
## A full paddock: nine kaiju of every kind and a store baby, chosen by
## clicking on them and dragged about.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_paddock.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["wyvern", "", "hydra", "fortress", "", "asura", "strider"]:
		var kaiju: RefCounted = Kaiju.make(Genome.wild(run.rng), 0.2 if form == "" else 1.0)
		run._join(kaiju if form == "" else kaiju.imagined(form))
	var jobs: Array[String] = ["power", "guard", "reflex", "endurance", "rest", "rest"]
	for i in range(run.roster.size()):
		run.roster[i].job = jobs[i % 6]
	run.roster[6].job = "rest"
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("paddock_full", 2.0)
	for id: int in [5, 6, 7, 3, 8]:
		await click(body_point(id), 1, 2)
		await frames(3)
		var panel: Rect2 = play.card.get_global_rect()
		if not is_equal_approx(panel.end.x, 1896.0) or not is_equal_approx(panel.position.y, 16.0):
			push_error("Card moved away from the right edge " + str(panel))
			failed = true
		if run.selected != id or not play.card.visible:
			push_error("Clicking kaiju %d chose %d" % [id, run.selected])
			failed = true
	await seconds(0.3)
	await shot("paddock_card")
	await _click_away()
	await click(body_point(8), 1, 3)
	if not play.card.visible:
		push_error("Could not reopen stats")
		failed = true
	await press_key(KEY_ESCAPE, 1, 3)
	if play.card.visible or main.screens.current != play:
		push_error("Escape did not dismiss stats")
		failed = true
	await drag_to(6, "power", "paddock_drag")
	if run.roster[5].job != "power":
		push_error("Dragging to a ground did nothing")
		failed = true
	await drag_to(3, "power")
	if run.roster[2].job != "reflex":
		push_error("A full ground took a third")
		failed = true
	run.set_job(run.roster[5], "rest")
	play.refresh()
	await frames(3)
	await press("next")
	await seconds(0.5)
	_check_results(run)
	await shot("paddock_morning")
	await drag_to(3, "city")
	await press("district_2")
	_check_assignment(run, 2)
	run.set_job(run.find(3), "rest")
	play.refresh()
	await seconds(1.5)
	if play._rampage.visible or not run.party.is_empty():
		push_error("The assignment stayed after the crew left")
		failed = true
	for id: int in [3, 5, 6]:
		await drag_to(id, "city", "rampage_drag" if id == 6 else "")
	if run.party.size() != 3:
		push_error("Dragging to the gate did nothing: %s" % [run.party])
		failed = true
	await press("district_1")
	var chosen: String = run.offers()[1].id
	for i in range(3):
		play.buttons["district_%d" % i].grab_focus()
		await frames(2)
		_check_assignment(run, 1)
	await seconds(2.5)
	if not play._labels.results.is_empty():
		push_error("Morning results did not fade")
		failed = true
	await shot("rampage_gate")
	await press("next")
	await seconds(0.6)
	if run.report.is_empty() or run.report.tales.size() != 3 or run.report.district != chosen:
		push_error("There was no rampage")
		failed = true
	await shot("rampage_report")
	await press("report")
	await seconds(1.0)
	await shot("rampage_smoke")
	await press("idle")
	if not run.current().is_idle():
		push_error("The idle button chose a busy kaiju")
		failed = true
	await _store_arrivals(main, run)
	var funds: int = run.funds
	var baby: String = run.store_baby(1).genome.name
	await press("buy_1")
	await sculpted("", 0.6)
	if run.roster.size() != 10 or run.current().genome.name != baby or not play.card.visible or run.funds != funds - Run.Balance.integer("store.price"):
		push_error("The chosen baby did not join at the displayed price")
		failed = true
	await press("store")
	await frames(4)
	await shot("store_sold")
	if play.buttons.has("buy_1") or not play.buttons.buy_0.disabled:
		push_error("Sold or full places still available")
		failed = true
	await press_key(KEY_ESCAPE, 1, 4)
	if play._store != null:
		push_error("Escape did not close the store")
		failed = true
	run.roster.resize(7)
	run.next_id = 8
	run.selected = 7
	for pair: Array in [[2, 4], [2, 5], [4, 5]]:
		for one: int in pair:
			run.roster[one].fatigue = 0
		run.breed(run.roster[pair[0]], run.roster[pair[1]])
	for i in range(run.eggs.size()):
		run.eggs[i].days = 1 + i / 2
	play.refresh()
	await frames(3)
	await press("pair")
	await seconds(1.0)
	await shot("paddock_eggs")
	await _click_away()
	run.selected = 7
	await press("card")
	await frames(3)
	await press("look")
	if play.stage.focus != 7:
		push_error("The camera did not go close")
		failed = true
	await sculpted("paddock_close", 1.5)
	var start := Vector2(210, 420)
	var move := Vector2(80, 0)
	InputFeed.send(InputFeed.mouse_button(start, true))
	await frames(1)
	InputFeed.send(InputFeed.mouse_motion(start + move, move, MOUSE_BUTTON_LEFT))
	await frames(1)
	InputFeed.send(InputFeed.mouse_button(start + move, false))
	await frames(2)
	if play.stage.focus != 7 or not play.card.visible:
		push_error("Rotating the view dismissed stats")
		failed = true
	await _click_away()


func _click_away() -> void:
	var at := Vector2(100, 400)
	if play.card.get_global_rect().has_point(at):
		at.x = 1800
	await click(at, 1, 3)
	if play.card.visible or play.stage.focus != -1:
		push_error("Clicking away did not dismiss " + play.card.page)
		failed = true


func _check_results(run: RefCounted) -> void:
	var results: Dictionary = play._labels.results
	var expected: int = 0
	for one: Dictionary in run.news:
		if one.text != "news_trained" or one.args.gain <= 0:
			continue
		expected += 1
		if not results.has(one.id):
			push_error("Missing gain for %d" % one.id)
			failed = true
			continue
		var plate: PanelContainer = results[one.id]
		var row: HBoxContainer = plate.get_child(0)
		if row.get_child(0).id != run.find(one.id).job or row.get_child(1).text != "+%d" % one.args.gain:
			push_error("Wrong training result for %d" % one.id)
			failed = true
		for tag: Label in play._labels.tags.values():
			if plate.get_global_rect().intersects(tag.get_global_rect()):
				push_error("Training result covers " + tag.text)
				failed = true
	if expected == 0 or results.size() != expected:
		push_error("Unexpected number of training results")
		failed = true


func _check_assignment(run: RefCounted, chosen: int) -> void:
	for i in range(3):
		var button: Button = play.buttons["district_%d" % i]
		if button.has_node("Assigned") != (i == chosen) or run.district != chosen:
			push_error("District checkmark disagrees with the job")
			failed = true


func _store_arrivals(main: Node, run: RefCounted) -> void:
	# Hold the queue at the two transient states for deterministic captures.
	main.portraits.set_process(false)
	await press("store")
	await frames(4)
	var positions: Array[Rect2] = []
	for i in range(3):
		positions.append(play.buttons["buy_%d" % i].get_global_rect())
	await shot("store_loading")
	main.portraits.set_process(true)
	for frame in range(180):
		await frames(1)
		if play._store.find_child("Portrait2", true, false).texture != null:
			break
	main.portraits.set_process(false)
	await shot("store_arriving")
	if play._store.find_child("Portrait2", true, false).texture == null or not main.portraits.is_busy():
		push_error("Missed the partial store row")
		failed = true
	await press_key(KEY_ESCAPE, 1, 4)
	await press("store")
	main.portraits.set_process(true)
	for frame in range(180):
		await frames(1)
		if not main.portraits.is_busy():
			break
	await frames(4)
	for i in range(3):
		var image: TextureRect = play._store.find_child("Portrait%d" % i, true, false)
		var expected := TextureRect.new()
		main.portraits.ask(run.store_baby(i), expected, false)
		if image.texture == null or image.texture != expected.texture or positions[i] != play.buttons["buy_%d" % i].get_global_rect():
			push_error("Wrong portrait or moved purchase button in slot %d" % i)
			failed = true
		expected.free()
	await shot("kaiju_store")
