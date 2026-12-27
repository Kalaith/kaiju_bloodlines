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
	await _forgiving(run)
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


## Letting go beside a place, on its sign, just after leaving it and long after, each
## doing what was lit; and Watch and the wilds never reaching past their edge.
func _forgiving(run: RefCounted) -> void:
	var stage: Node3D = play.stage
	var beside := func(job: String, x: float, z: float) -> Vector2:
		var spot: Dictionary = stage.grounds.spots[job]
		var out: float = stage.grounds.BORDER * stage.grounds._patch * 0.5
		return stage._camera.unproject_position(spot.at + Vector3(x * (spot.half.x + out), 0, z * (spot.half.y + out)))
	run.find(1).job = "guard"
	play.refresh()
	await frames(3)
	var nowhere := Vector2(120, 520)
	await _carry_along(1, [beside.call("endurance", 0.0, 1.0)], 0.0, "endurance", "beside endurance")
	await _carry_along(1, [play._labels.signs.reflex.get_global_rect().get_center()], 0.0, "reflex", "on the sign of reflex")
	await _carry_along(1, [stage.sign_point("power") - Vector2(0, 40), nowhere], 0.0, "reflex", "a full place is not remembered")
	run.find(3).job = "rest"
	await _carry_along(1, [stage.sign_point("power") - Vector2(0, 40), nowhere], 0.0, "power", "let go just past power")
	await _carry_along(1, [stage.sign_point("endurance") - Vector2(0, 40), nowhere], 0.3, "power", "let go long after")
	await _carry_along(4, [stage.sign_point("watch") - Vector2(0, 20), nowhere], 0.0, "power", "watch is not remembered")
	await _carry_along(4, [beside.call("wilds", 1.0, 0.0)], 0.2, "power", "beside the wilds")


func _carry_along(id: int, way: Array, pause: float, job: String, what: String) -> void:
	var from: Vector2 = body_point(id)
	InputFeed.send(InputFeed.mouse_button(from, true))
	await frames(1)
	var at: Vector2 = from
	for to: Vector2 in [from.lerp(way[0], 0.5)] + way:
		InputFeed.send(InputFeed.mouse_motion(to, to - at, MOUSE_BUTTON_LEFT))
		at = to
		await frames(1)
	if pause > 0.0:
		await seconds(pause)
	var lit: String = play._over_place
	InputFeed.send(InputFeed.mouse_button(at, false))
	await frames(4)
	var now: String = play.main.run.find(id).job
	if now != job or (lit != "" and lit != now) or not play.main.run.wilds.is_empty():
		push_error("%s: lit %s, went to %s, not %s" % [what, lit, now, job])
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
