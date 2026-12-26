extends "res://tools/capture_game.gd"
## Ending the day of a raid with nobody on watch: asked first, by mouse and keys.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_unguarded.gd


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for one: RefCounted in run.roster:
		one.growth = 1.0
	run.day = run.raid_day - 1
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 0.5)
	var tonight: int = run.raid_day
	await tap_control(play.buttons.next, 1, 2)
	_expect("the day before a raid is not asked about", run.day == tonight and not _asking())
	await tap_control(play.buttons.next, 1, 2)
	await seconds(0.5)
	_expect("it asks before the raid", run.day == tonight and _asking())
	_expect("going back has the focus", play.buttons.raid_set_guards.has_focus())
	await shot("raid_unguarded")
	await _key(KEY_UP)
	_expect("the focus stays in the box", play.buttons.raid_end_day.has_focus())
	await _key(KEY_ESCAPE)
	_expect("Esc goes back, without pausing", run.day == tonight and not _asking() and play.buttons.next.has_focus() and not main.pause.visible)
	await tap_control(play.buttons.next, 1, 2)
	await tap_control(play.buttons.raid_set_guards, 1, 2)
	_expect("so does the button", run.day == tonight and not _asking())
	var guarded: RefCounted = Run.from_snapshot(run.snapshot())
	await tap_control(play.buttons.next, 1, 2)
	await tap_control(play.buttons.raid_end_day, 1, 2)
	_expect("the day can end anyway", run.day == tonight + 1 and not _asking() and not run.raid_report.is_empty())
	guarded.set_job(guarded.roster[0], "watch")
	main._play(guarded)
	await frames(3)
	play = main.screens.current
	await tap_control(play.buttons.next, 1, 2)
	_expect("with a guard it does not ask", guarded.day == tonight + 1)


func _asking() -> bool:
	return play.buttons.has("raid_end_day")


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		InputFeed.send(event)
		await frames(2)


func _expect(what: String, held: bool) -> void:
	print("%s: %s" % ["ok" if held else "FAILED", what])
	if not held:
		push_error(what)
		failed = true
