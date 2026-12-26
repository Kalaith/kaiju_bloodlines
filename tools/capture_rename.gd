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


	await press("leave")
	await frames(4)
	play = main.screens.current
	await _wide_names(run)


func _wide_names(run: RefCounted) -> void:
	var wide: String = "W".repeat(16)
	while run.roster.size() < 9:
		run._join(Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0))
	run.raid_day = run.day
	run.raid_rank = 12
	run.rank = 8
	for one: RefCounted in run.roster:
		one.fatigue = 0
		one.growth = 1.0
		if one.id <= 3:
			run.set_job(one, "watch")
			run.rename_kaiju(one, wide)
	run.team.assign([1, 2, 3])
	play.refresh()
	await sculpted("", 0.4)
	await choose(2)
	await press("rename")
	await _type_name("Étoile du Matin")
	await press("save_name")
	await frames(5)
	if run.find(2).genome.name != "Étoile du Matin" or run.find(1).genome.name != wide or run.find(3).genome.name != wide:
		push_error("Rename affected the wrong resident")
		failed = true
	await press("card")
	await seconds(0.4)
	await shot("names_watch")
	for id: int in [1, 3]:
		var guard: Button = play.buttons["guard_%d" % id]
		if not guard.tooltip_text.ends_with(wide) or not guard.text.contains("% risk") or not play._labels.tags[id].text.begins_with("#%d " % id):
			push_error("Missing guard ID, name or risk")
			failed = true
	await press("guard_1")
	await press("guard_3")
	if run.guard_order != [3, 2, 1]:
		push_error("Guard order did not follow IDs")
		failed = true
	run.raid_day += 10
	play.refresh()
	await frames(4)
	await choose(1)
	await press("breed")
	await shot("names_breed")
	await press("mate_3")
	await shot("names_plan")
	if play.card.mate != 3 or run.selected != 1:
		failed = true
	await press("cancel")
	await press("cancel")
	await press("book")
	await frames(5)
	play = root.get_node("Main").screens.current
	await seconds(0.8)
	await shot("names_book")
	if play.centre != 1 or not play.buttons.go_1.tooltip_text.begins_with("#1 " + wide):
		failed = true
	await press("back")
	await frames(5)
	play = root.get_node("Main").screens.current
	await press("fight")
	await frames(5)
	play = root.get_node("Main").screens.current
	await sculpted("names_team", 0.4)
	await press("start")
	await seconds(0.5)
	await press("skip")
	await seconds(0.6)
	await shot("names_results")
	for i in range(3):
		var fighter: RefCounted = run.find(i + 1)
		var details: VBoxContainer = play._row.get_child(i + 1).get_child(1)
		var block: String = run.fight_block(fighter)
		if not details.get_child(0).tooltip_text.ends_with(fighter.genome.name) or details.get_child(2).text != play.Text.label("fight_ready" if block == "" else block):
			push_error("Challenge result lost identity or readiness")
			failed = true
	if run.team != [1, 2, 3] or play.phase != "done" or play.buttons.back.get_global_rect().end.x > 1920:
		push_error("Wrong team or clipped challenge controls")
		failed = true


func _type_name(value: String) -> void:
	for letter: String in value:
		var code: Key = letter.to_upper().unicode_at(0) as Key
		var down: InputEventKey = InputFeed.key(code, true)
		down.unicode = letter.unicode_at(0)
		InputFeed.send(down)
		InputFeed.send(InputFeed.key(code, false))
	await frames(3)
