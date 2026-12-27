extends "res://tools/capture_game.gd"
## Pip's advice for a player who is stuck: an untried ground, drops turned down over
## and over, a first raid without a guard and money lying about, each until the
## player does the thing, and danger over all of them.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_hints.gd


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	run._join(Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0))
	for one: RefCounted in run.roster:
		one.known.assign(["power", "guard", "endurance"])
	run.day = 5
	run.raid_day = 60
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("", 0.6)
	_expect("looks at the untried ground", play._heading.hinted == "reflex" and play._labels.hinted == "reflex")
	await shot("hint_ground")
	await drag_to(1, "reflex")
	await frames(3)
	_expect("trying it retires that", play._heading.hinted == "")
	# A baby is too young for Watch, however often it is dropped there.
	for i in range(3):
		await drag_to(1, "watch")
	_expect("explains the refusals", play._heading._brief.text.contains("too young"))
	await shot("hint_drops")
	await drag_to(1, "power")
	await frames(3)
	_expect("a drop that works retires that", not play._heading._brief.text.contains("too young"))
	run.funds = 5000
	play.refresh()
	run.day += 2
	play.refresh()
	await frames(3)
	_expect("points at the Lab", play._heading._show.visible and play._heading._to_lab)
	await shot("hint_lab")
	await tap_control(play._heading._show, 1, 4)
	_expect("and opens it", play.machines.visible)
	play._on_buy(main.Hints.cheapest(run) if main.Hints.cheapest(run) in main.Machines.all() else "scales")
	await frames(4)
	play.close_machines()
	await frames(4)
	_expect("buying retires that", not play._heading._to_lab)
	run.raid_day = run.day + 2
	play.refresh()
	await frames(3)
	_expect("a first raid nobody is ready for", play._heading._brief.text.contains("held off"))
	_expect("the warning itself stays", play._heading._warning.visible)
	await shot("hint_raid")
	await drag_to(3, "watch")
	await frames(3)
	await drag_to(3, "rest")
	await frames(3)
	_expect("then only the plain warning", not play._heading._brief.text.contains("held off") and play._heading._warning.visible)
	await tap_control(play.buttons.next, 1, 3)
	_expect("the night still asks", play.buttons.has("raid_end_day") or run.raid_day - run.day > 0)
	await shot("hint_plain_warning")


func _expect(what: String, ok: bool) -> void:
	if not ok:
		push_error("Not so: " + what)
		failed = true
