extends "res://tools/capture_game.gd"
## Rejected drops leave a kaiju where it was. A dangerous trip asks first.


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for i in range(3):
		run._join(Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0))
	for one: RefCounted in run.roster:
		one.growth = 0.5 if one.id == 2 else 1.0
		one.job = ["guard", "endurance", "power", "power", "reflex"][one.id - 1]
	run.find(5).fatigue = 100
	run.find(5).wound = 100
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("", 1.0)
	await _reject(1, "power", "full")
	await _reject(5, "city", "tired")
	await _reject(2, "watch", "young")
	await drag_to(5, "wilds", "drop_risk")
	if play.card.page != "wilds" or not run.wilds.is_empty():
		push_error("A dangerous trip needs confirmation")
		failed = true
	await press("cancel")
	var empty := Vector2(175, 490)
	await click(empty, 1, 4)
	if play.card.visible or run.find(5).job != "reflex":
		push_error("Click-away failed or cancelling reassigned the traveller")
		failed = true
	await drag_to(1, "reflex")
	if run.find(1).job != "reflex":
		push_error("A valid drop failed")
		failed = true
	var turn: float = play.stage.turn
	InputFeed.send(InputFeed.mouse_button(empty, true))
	await frames(2)
	InputFeed.send(InputFeed.mouse_motion(empty + Vector2(80, 0), Vector2(80, 0), MOUSE_BUTTON_LEFT))
	await frames(2)
	InputFeed.send(InputFeed.mouse_button(empty + Vector2(80, 0), false))
	await frames(3)
	if play.stage.turn == turn or play.card.visible:
		push_error("Camera drag failed")
		failed = true


func _reject(id: int, job: String, label: String) -> void:
	var run: RefCounted = play.main.run
	var prior: String = run.find(id).job
	var why: String = play.places.promise(run.find(id), job)
	var pointer: Vector2 = play.stage.sign_point(job) - Vector2(0, 40)
	await drag_to(id, job, "drop_" + label)
	await seconds(0.35)
	await shot("drop_" + label + "_after")
	if not play._hand.visible or not play._hand.text.contains(why) or not play._hand.text.contains(play.places.name_of(prior)):
		push_error("Missing reason or prior job for " + job)
		failed = true
	if play._hand.get_global_rect().grow(16).has_point(pointer):
		push_error("Rejection under the pointer")
		failed = true
	if run.find(id).job != prior or not run.party.is_empty() or run.day != 1:
		push_error("Rejected drop changed the schedule")
		failed = true
