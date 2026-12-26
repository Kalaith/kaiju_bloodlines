extends "res://tools/capture_game.gd"
## Pip's controls must leave the day, open reports and underlying card alone.
const Notes = preload("res://scripts/presentation/ui/pip_notes.gd")


func _expect(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	main._play(run)
	await frames(5)
	play = main.screens.current
	var head: Control = play._heading
	_expect(not head.is_ancestor_of(play.get_viewport().gui_get_focus_owner()), "Pip took focus")
	await tap_control(head._portrait, 1, 4)
	var notes: Notes = play.get_child(-1) as Notes
	_expect(notes != null and notes.body.get_child_count() == 1 and notes.done.has_focus(), "Empty log")
	await press_key(KEY_ESCAPE, 1, 3)
	_expect(head._portrait.has_focus(), "Portrait lost focus")
	await tap_control(head._fold, 1, 4)
	_expect(not head._hint_steps.visible, "Could not fold")
	await tap_control(head._fold, 1, 4)
	_expect(head._hint_steps.visible, "Could not expand")
	run.day = 4
	run.raid_day = 20
	run.funds = 999
	var one: RefCounted = run.roster[1]
	one.genome.name = "Moonlit Marshmallow"
	one.genome.slots.organ[-1] = "heart"
	one.genome.resist.water = 0.35
	one.growth = 1.0
	run._tell("news_grown", {"name": one.genome.name}, one.id)
	for i in range(25):
		run._tell("news_trained", {"name": one.genome.name, "stat": "Power", "gain": i}, one.id)
	play.refresh()
	await sculpted("assistant_briefing")
	await tap_control(head._events, 1, 4)
	notes = play.get_child(-1) as Notes
	_expect(notes != null and notes.body.get_child_count() == 27, "Missing events")
	await shot("assistant_events")
	await press_key(KEY_END, 1, 4)
	_expect(notes.scroll.scroll_vertical > 0, "Keyboard scrolling")
	await press_key(KEY_ESCAPE, 1, 4)
	_expect(head._events.has_focus() and run.day == 4, "Escape moved the day or focus")
	await press_key(KEY_ENTER, 1, 4)
	notes = play.get_child(-1) as Notes
	_expect(notes != null, "Reopening with keyboard")
	await tap_control(notes.done, 1, 4)
	await tap_control(head._show, 1, 4)
	_expect(play.card.visible and run.current() == one, "Show opened the wrong card")
	await press("machines")
	await press("machines_page_lab")
	await shot("assistant_instruments")
	for id: String in ["scales", "meter", "scanner", "scanner2"]:
		await press("buy_" + id)
	await press("machines_close")
	await tap_control(head._why, 1, 5)
	await shot("assistant_notes")
	await press_key(KEY_ESCAPE, 1, 4)
	_expect(head._why.has_focus(), "Notes lost focus")
	run = Run.from_snapshot(run.snapshot())
	main.run = run
	for resident: RefCounted in run.roster:
		resident.growth = 1.0
	play.open_card(run.roster[0].id)
	play._on_mate(run.roster[1])
	await frames(6)
	await tap_control(head._why, 1, 5)
	await shot("assistant_pair")
	await press_key(KEY_ESCAPE, 1, 4)
	_expect(play.card.visible and play.card.page == "plan", "Lost pair plan")
	await tap_control(head._events, 1, 4)
	notes = play.get_child(-1) as Notes
	_expect(notes.body.get_child(0).text.contains("loading"), "Reload log")
	await press_key(KEY_ESCAPE, 1, 4)
	play.close_card()
	await frames(4)
	run.machines.append("spa")
	run.set_job(run.current(), "spa")
	play.open_machines("spa")
	await frames(5)
	await press("pip_meter")
	await frames(4)
	notes = play.get_child(-1) as Notes
	_expect(notes != null and notes.body.get_child(0).text == run.current().genome.name, "Wrong guest")
	await press_key(KEY_ESCAPE, 1, 4)
	_expect(play.machines.visible and play.buttons.pip_meter.has_focus(), "Lost infusion menu")

	# Force a hatch after a defended raid. The log must only appear back in play.
	play.close_machines()
	await frames(4)
	main.shows_changes = true
	run.day = run.raid_day
	run.set_job(run.current(), "watch")
	var child: RefCounted = Run.Genome.breed(run.roster[0].heritage(), run.roster[1].heritage(), 1.0, 1.0, run.rng)
	# A lost raid can take one egg.
	for i in range(2):
		run.eggs.append({"genome": child.snapshot(), "parents": [1, 2], "days": 1})
	play.refresh()
	await frames(5)
	await press("next")
	play = main.screens.current
	_expect(play.name == "FightScreen" and not is_instance_valid(head), "Pip stayed over the raid")
	await sculpted("", 0.5)
	await press("skip")
	await seconds(0.6)
	await press("back")
	play = main.screens.current
	await frames(4)
	_expect(not play._heading.is_visible_in_tree(), "Pip appeared during a hatch")
	await sculpted("", 0.8)
	for scene: Node in play.get_children():
		if scene.has_method("_skip"):
			scene._skip(true)
	await seconds(0.8)
	_expect(play._heading.is_visible_in_tree() and play.buttons.raid_done.has_focus(), "Pip or report missing after hatch")
