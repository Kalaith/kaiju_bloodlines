extends "res://tools/capture_game.gd"
## Test both routes through the sandbox against a private, disposable save.
const SaveGame = preload("res://scripts/core/save_game.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const Expect = preload("res://addons/hatchery/testing/expect.gd")
const Text = preload("res://scripts/core/text.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var path: String = Expect.scratch_path("sandbox_%d.json" % Time.get_ticks_usec())
	SaveGame.use_path(path)
	SaveGame.enabled = true
	await frames(4)
	await seconds(1.0)
	await shot("title")
	await _visit(main, false)
	var saved: RefCounted = Run.new_game(42)
	saved.current().rename("Pebble")
	SaveGame.save_run(saved)
	var before: String = FileAccess.get_file_as_string(path)
	main.show_title()
	await frames(5)
	await _visit(main, true)
	if before != FileAccess.get_file_as_string(path):
		push_error("Sandbox changed the saved file")
		failed = true
	await tap_control(_button(main, "title_continue"), 1, 5)
	if main.run == null or main.run.current().genome.name != "Pebble":
		push_error("Continue did not resume the paddock")
		failed = true
	SaveGame.enabled = false
	SaveGame.use_path()
	AtomicFile.remove_all(path)


func _button(main: Node, key: String) -> Button:
	for button: Button in main.screens.current.find_children("*", "Button", true, false):
		if button.text == Text.label(key):
			return button
	return null


func _visit(main: Node, saved: bool) -> void:
	if _button(main, "title_continue").disabled == saved:
		push_error("Wrong Continue state")
		failed = true
	seed(42)
	await tap_control(_button(main, "title_lab"), 1, 5)
	play = main.screens.current
	await sculpted("lab" if not saved else "")
	await press("new")
	if saved:
		await press_key(KEY_ESCAPE, 1, 5)
	else:
		await press("return")
	await frames(5)
	if SaveGame.exists() != saved or _button(main, "title_continue").disabled == saved:
		push_error("Leaving the sandbox changed Continue")
		failed = true
