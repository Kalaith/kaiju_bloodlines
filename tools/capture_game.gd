extends "res://tools/capture.gd"
## The raising game, played by clicking: a first day, growing up under
## training, evolving, breeding, and the hatchling.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_game.gd
const Run = preload("res://scripts/rules/run.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main._play(Run.new_game(12))
	await frames(2)
	play = main.screens.current
	await sculpted("game_first_day")
	await press("kaiju_2")
	await press("reflex")
	await press("kaiju_1")
	await press("power")
	if main.run.current().job != "power":
		push_error("Choosing a job did nothing")
		failed = true
	for i in range(40):
		if play.buttons.has("evolve_ravager") and not play.buttons.evolve_ravager.disabled:
			break
		await press("next")
	await sculpted("game_grown")
	await press("evolve_ravager")
	if main.run.current().form() != "ravager":
		push_error("It did not evolve")
		failed = true
	await sculpted("", 0.8)
	await shot("game_evolved")
	await press("rest")
	await press("next")
	await press("next")
	await press("kaiju_2")
	await press("rest")
	await press("next")
	await press("next")
	await press("breed")
	await sculpted("game_breed")
	await press("mate_1")
	for i in range(3):
		await press("next")
	await press("kaiju_%d" % main.run.roster[-1].id)
	await sculpted("game_hatched")
	await press("genes")
	await sculpted("game_genes")


func press(key: String) -> void:
	if not play.buttons.has(key) or play.buttons[key].disabled:
		push_error("Cannot press " + key)
		failed = true
		return
	await tap_control(play.buttons[key], 1, 2)
