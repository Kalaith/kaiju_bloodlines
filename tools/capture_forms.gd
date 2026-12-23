extends "res://tools/capture.gd"
## The second half of the lab tour: what one kaiju can become. Runs on its own,
## so both halves can be captured at once.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_forms.gd


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	main.lab.breed()
	main.lab.current.growth = 1.0
	play.show_one(main.lab.current)
	await sculpted("", 0.0)
	await tap_control(play.buttons.forms)
	await sculpted("forms")
	await tap_control(play.buttons.finals)
	await sculpted("finals")
	await tap_control(play.buttons.elements)
	await sculpted("elements")
	for one: Array in [["hydra", "poison"], ["asura", "fire"], ["reaper", "void"], ["fortress", "nature"]]:
		var kaiju: RefCounted = main.lab.current.imagined(one[0])
		kaiju.turned = one[1]
		play.show_one(kaiju)
		await sculpted(one[0], 0.2)
	# The nature Fortress and a plain mate, until a child is born nature.
	main.lab.parent_a = main.lab.current
	for i in range(20):
		main.lab.breed()
		if main.lab.current.genome.origins.element == "A acquired":
			break
	play.show_family()
	await sculpted("nature_family", 0.2)
	main.lab.current.growth = 1.0
	play.show_one(main.lab.current)
	await sculpted("nature_child", 0.2)
