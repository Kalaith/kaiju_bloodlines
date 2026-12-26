extends "res://tools/capture.gd"
## The raising game, played by dragging and clicking: a first day, growing up
## under training, evolving, breeding, and the hatchling.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_game.gd
const Run = preload("res://scripts/rules/run.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main._play(Run.new_game(12))
	await frames(2)
	play = main.screens.current
	await sculpted("game_first_day")
	await drag_to(2, "reflex")
	await drag_to(1, "power")
	if main.run.current().job != "power" or main.run.find(2).job != "reflex":
		push_error("Dragging to a ground did nothing")
		failed = true
	await choose(1)
	for i in range(40):
		if main.run.current().can_evolve("ravager"):
			break
		await press("next")
	await sculpted("game_grown")
	# A night with luck on its side.
	var luck: int = 1
	main.run.rng.seed = luck
	while main.run.rng.randf() >= 0.05:
		luck += 1
		main.run.rng.seed = luck
	main.run.rng.seed = luck
	await press("next")
	if main.run.current().form() != "ravager":
		push_error("It did not evolve")
		failed = true
	await sculpted("", 0.8)
	await shot("game_evolved")
	await press("card")
	await seconds(1.0)
	await drag_to(1, "rest")
	await press("next")
	await press("next")
	await drag_to(2, "rest")
	if main.run.find(1).job != "rest" or main.run.find(2).job != "rest":
		push_error("Dragging to the bed did nothing")
		failed = true
	await choose(2)
	await press("next")
	await press("next")
	await press("breed")
	await sculpted("game_breed")
	await press("cancel")
	await press("card")
	await press("pair")
	await sculpted("game_breed_pair")
	await press("parent_2")
	await press("mate_1")
	await sculpted("game_breed_plan")
	await press("lay")
	if main.run.eggs.size() != 1 or play.card.visible:
		push_error("Breeding from the bar laid no egg")
		failed = true
	await seconds(0.7)
	await shot("game_egg")
	for i in range(3):
		await press("next")
	await sculpted("", 0.1)
	await shot("game_hatching")
	await choose(main.run.roster[-1].id)
	await sculpted("game_hatched")
	await press("genes")
	await sculpted("game_genes")


func press(key: String) -> void:
	if not play.buttons.has(key) or play.buttons[key].disabled:
		push_error("Cannot press " + key)
		failed = true
		return
	await tap_control(play.buttons[key], 1, 2)
	# A tour that leaves a raid unguarded means to.
	if key == "next" and is_instance_valid(play) and play.buttons.has("raid_end_day"):
		await tap_control(play.buttons.raid_end_day, 1, 2)


## Steps through the card to one kaiju, opening the card if need be.
func choose(id: int) -> void:
	if not play.card.visible:
		await press("card")
	for i in range(play.main.run.roster.size()):
		if play.main.run.selected == id:
			return
		await press("following")


func body_point(id: int) -> Vector2:
	return play.stage.label_point(id).lerp(play.stage.head_point(id), 0.45)


## Drags a kaiju to a place, stopping over it for a picture if `label` is given.
func drag_to(id: int, place: String, label: String = "") -> void:
	var from: Vector2 = body_point(id)
	var to: Vector2 = play.stage.sign_point(place) - Vector2(0, 40)
	InputFeed.send(InputFeed.mouse_button(from, true))
	await frames(1)
	for i in range(1, 6):
		InputFeed.send(InputFeed.mouse_motion(from.lerp(to, i / 5.0), (to - from) / 5.0, MOUSE_BUTTON_LEFT))
		await frames(1)
	if label != "":
		await shot(label)
	InputFeed.send(InputFeed.mouse_button(to, false))
	await frames(3)
