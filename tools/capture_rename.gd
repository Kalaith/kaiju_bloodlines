extends "res://tools/capture_game.gd"
## Rename a kaiju from the paddock, then see the same name on the challenge team.


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	while not run.roster[0].is_adult():
		run.next_day()
	var day: int = run.day
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("", 1.0)
	await choose(1)
	var old: String = run.current().genome.name
	await press("rename")
	var field: LineEdit = play.buttons.rename_field
	if not field.has_focus() or field.get_selected_text() != old:
		push_error("The old name was not selected for replacement")
		failed = true
	await _type_name("   ")
	if not play.buttons.save_name.disabled:
		push_error("A blank name was accepted")
		failed = true
	await press_key(KEY_ESCAPE, 1, 4)
	if not play.card.visible or play.card.page != "about" or run.current().genome.name != old:
		push_error("Escape did not cancel editing")
		failed = true
	await press("rename")
	field = play.buttons.rename_field
	await _type_name("Captain Pebble")
	await frames(4)
	await shot("rename")
	await press_key(KEY_ENTER, 1, 5)
	if run.current().genome.name != "Captain Pebble" or play._labels.tags[1].text != "Captain Pebble":
		push_error("Enter did not update the paddock name")
		failed = true
	await press("rename")
	field = play.buttons.rename_field
	await _type_name("  Tiny Terror  ")
	await press("save_name")
	await frames(4)
	if run.current().genome.name != "Tiny Terror" or run.day != day:
		push_error("Saving the new name failed")
		failed = true
	await shot("renamed")
	await press("rename")
	await _type_name("Discard")
	await press("cancel")
	if run.current().genome.name != "Tiny Terror" or play.card.page != "about":
		push_error("Cancel changed the name")
		failed = true
	await press("fight")
	await frames(4)
	play = main.screens.current
	if not play.buttons.card_1.text.contains("Tiny Terror"):
		push_error("The new name did not reach the challenge roster")
		failed = true


func _type_name(value: String) -> void:
	for letter: String in value:
		var code: Key = letter.to_upper().unicode_at(0) as Key
		var down: InputEventKey = InputFeed.key(code, true)
		down.unicode = letter.unicode_at(0)
		InputFeed.send(down)
		InputFeed.send(InputFeed.key(code, false))
	await frames(3)
