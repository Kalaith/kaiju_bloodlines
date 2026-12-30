extends "res://tools/capture_game.gd"
## The book's memory: one kaiju then and now, and the player's note on it, typed,
## cancelled and saved.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_memory.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Notes = preload("res://scripts/rules/notes.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")


func tour() -> void:
	var run: RefCounted = Run.new_game(12)
	var pair: Array = run.roster.duplicate()
	for one: RefCounted in pair:
		one.growth = 1.0
	var child: RefCounted = Kaiju.make(Genome.breed(pair[0].heritage(), pair[1].heritage(), 1.0, 1.0, run.rng), 0.0)
	child.parents.assign([1, 2])
	run._join(child)
	child.growth = 1.0
	child.age = 10
	run.day = 11
	run.Looks.night(run)
	for i in range(2):
		for stat: String in child.raised:
			child.raised[stat] = 1.0
		run.evolve(child, child.next_forms().filter(child.can_evolve)[0])
		child.age += 9
		run.day += 9
		run.Looks.night(run)
	Growth.add(child, {"slot": "tail", "part": "fluke"})
	run.selected = child.id
	var main: Node = await open_scene("res://scenes/main.tscn")
	main._play(run)
	await frames(2)
	main.open_book(child.id)
	await frames(3)
	play = main.screens.current
	await press("note")
	play.get_child(-1).field.text = "Never mind"
	await press_key(KEY_ESCAPE, 1, 4)
	if not run.notes.is_empty() or not play.buttons.note.has_focus():
		_fail("Esc kept the note or lost the focus")
	await press("note")
	var editor: Control = play.get_child(-1)
	if not editor.field.has_focus():
		_fail("The field has no focus")
	editor.field.text = "Mum's jaw, Dad's back.\nTry it with a crystal line next?"
	editor._measure()
	await shot("memory_note")
	await press_key(KEY_TAB, 1, 4)
	if not play.buttons.note_save.has_focus():
		_fail("Tab did not lead to Save")
	await press("note_save")
	if Notes.read(run, Notes.of_kaiju(child.id)) == "" or play.buttons.note.text != "Your note":
		_fail("The note was not kept")
	while main.portraits.is_busy():
		await frames(2)
	await shot("memory_family")
	await press("looks")
	await seconds(4.0)
	await shot("memory_looks")
	await press("back")
	await press("houses")
	await seconds(1.0)
	await shot("memory_houses")
	await press("family")
	await press("compare")
	await seconds(2.0)
	await shot("memory_pair")


func _fail(what: String) -> void:
	push_error(what)
	failed = true
