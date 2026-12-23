extends "res://addons/hatchery/testing/capture_runner.gd"
## The first half of the lab tour (capture_forms.gd is the other), played by clicking its buttons: the title, one kaiju, eight
## wild ones, a family, a newborn raised to an evolved adult, and a roar.
## Saving is off under a script, so the player's save is never touched.
## Run: .\tools\Capture.ps1
const Lab = preload("res://scripts/rules/lab.gd")

var play: Control


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	await shot("title")
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	await sculpted("lab")
	await tap_control(play.buttons.crowd)
	await sculpted("crowd")
	# A click on a kaiju in the crowd brings that one forward.
	var wanted: RefCounted = play.crowd[2]
	await click(play.stage.label_point(2) - Vector2(0, 120), 1, 4)
	if play.mode != "one" or main.lab.current != wanted:
		push_error("Clicking a kaiju did not open it")
		failed = true
	await sculpted("picked")
	play.stage.views[0].attack()
	await seconds(0.5)
	await shot("attack")
	await tap_control(play.buttons.breed)
	await sculpted("family")
	play.show_one(main.lab.current)
	await sculpted("newborn")
	play._sliders.growth.value = 100
	play._sliders.power.value = 90
	await seconds(0.6)
	await sculpted("raised")
	await tap_control(play._evolve.get_node("ravager"))
	if main.lab.current.form() != "ravager":
		push_error("The evolve button did nothing")
		failed = true
	await sculpted("", 0.0)
	await seconds(0.9)
	await shot("evolved_roar")


func sculpted(label: String, rest: float = 0.4) -> void:
	var waited: int = 0
	while play.stage.is_sculpting() and waited < 1500:
		await frames(1)
		waited += 1
	await seconds(rest)
	if play.stage.is_sculpting():
		push_error("Still sculpting: " + label)
		failed = true
	if label != "":
		await shot(label)
