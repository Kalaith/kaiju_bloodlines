extends "res://tools/capture_game.gd"
## The trail into the wilds: carried there, asked about, away, and both ways home.
## Then a line lost and found again.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_wilds.gd [-GameArgs '--only=line']
## `--only` takes trail or line.
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const WildEggs = preload("res://scripts/rules/wild_eggs.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")


func tour() -> void:
	var only: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	if only in ["", "trail"]:
		await _trail()
	if only in ["", "line"]:
		await _line()


func _trail() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["ravager", "hydra", "wyvern"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	run.raid_day = 99
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 1.0)
	await drag_to(1, "wilds", "wilds_drag")
	if play.card.page != "wilds" or not run.wilds.is_empty():
		push_error("Dropping it on the trail did not ask")
		failed = true
	await seconds(0.3)
	await shot("wilds_ask")
	await press("wilds_coast")
	await drag_to(3, "wilds")
	await press("wilds_forest")
	if run.wilds.size() != 2:
		push_error("They did not set out")
		failed = true
		return
	await seconds(0.5)
	await shot("wilds_away")
	run.wilds[0].risk = 0.0
	run.wilds[1].risk = 1.0
	main.shows_changes = false
	for i in range(int(Wilds.data().days)):
		await press("next")
	await sculpted("wilds_home", 0.6)
	await press("wilds_done")
	# Once more, and this time it comes home evolved.
	main.shows_changes = true
	Wilds.data().changed = 1.0
	await drag_to(1, "wilds")
	await press("wilds_coast")
	run.wilds[0].risk = 0.0
	for i in range(int(Wilds.data().days)):
		await press("next")
	if run.find(1).forms.is_empty():
		push_error("It did not come home evolved")
		failed = true
	await sculpted("", 3.4)
	await shot("wilds_changed")


func _expect(what: String, ok: bool) -> void:
	if not ok:
		push_error("Expected: " + what)
		failed = true


## From an exile to its grandchild at the market: the egg, the hatchling, the proof,
## the book before and after, and a Continue between.
func _line() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for i in range(7):
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	run.raid_day = 99999
	var exile: RefCounted = run.roster[2]
	run.rename_kaiju(exile, "Pepper")
	Wilds.Leaving.exile(run, exile)
	run.day += 5
	for egg: Dictionary in [WildEggs._of_the_branch(run), WildEggs.Populations.egg(12, "coast", WildEggs.Populations._luck([3]))]:
		run.found_eggs.append(egg.merged({"region": run.branch.region if run.found_eggs.is_empty() else "coast", "by": 1, "day": run.day}))
	run = Run.from_snapshot(run.snapshot())
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("wilds_eggs", 0.6)
	await press("egg_take_0")
	run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	play.refresh()
	await frames(2)
	_expect("a full paddock refuses", play.buttons.egg_take_0.disabled)
	await shot("wilds_eggs_full")
	await press("egg_leave_0")
	_expect("both answered", run.found_eggs.is_empty() and run.eggs.size() == 1)
	for i in range(4):
		await press("next")
		if run.eggs.is_empty():
			break
	var child: RefCounted = run.roster[-1]
	_expect("it hatched", child.found != "")
	child.growth = 1.0
	child.genome.slots = exile.genome.slots.duplicate(true)
	run.rename_kaiju(child, "Pickle")
	play.refresh()
	await choose(child.id)
	await sculpted("wilds_found_card", 0.5)
	await _book(main, child.id, "wilds_book_before")
	child.known.append("gene:tail")
	await press("next")
	await frames(3)
	while main.portraits.is_busy():
		await frames(2)
	_expect("the line is proven", play.buttons.has("market_done"))
	await shot("wilds_proven")
	await press("market_done")
	run = Run.from_snapshot(run.snapshot())
	main._play(run)
	await frames(3)
	play = main.screens.current
	await _book(main, child.id, "wilds_book_after")


func _book(main: Node, id: int, name_now: String) -> void:
	main.open_book(id)
	await frames(3)
	while main.portraits.is_busy():
		await frames(2)
	await shot(name_now)
	main.screens.current.back()
	await frames(3)
	play = main.screens.current
