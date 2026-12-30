extends "res://tools/capture_game.gd"
## City Confidence: City Hall at the gate, a night with a paid crew and an open
## city, and the way back up to both rewards.
## Then the Night Market and its favourite: taken to, asked to the festival,
## mourned, and known again in a grandchild, with an ordinary day in between.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_city_hall.gd [-GameArgs '--only=market']
## `--only` takes hall, market or family.
const Favourites = preload("res://scripts/rules/favourites.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")


func tour() -> void:
	var only: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	var main: Node = await open_scene("res://scenes/main.tscn")
	if only in ["", "hall"]:
		await _hall(main)
	if only in ["", "market"]:
		await _market(main)
	if only in ["", "family"]:
		await _family(main)


func _hall(main: Node) -> void:
	var run: RefCounted = Run.new_game(12)
	for i in range(3):
		run._join(Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	run.day = run.raid_day
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("", 0.6)
	await click(play.stage.sign_point("city") - Vector2(0, 40), 1, 4)
	_expect("the gate opens City Hall", play.buttons.has("hall_close"))
	await shot("hall_gate")
	await press_key(KEY_ESCAPE, 1, 4)
	_expect("Esc closes it", not play.buttons.has("hall_close"))
	play._heading._hall.grab_focus()
	await press_key(KEY_ENTER, 1, 4)
	_expect("the keyboard opens it", play.buttons.has("hall_close") and play.buttons.hall_close.has_focus())
	await press("hall_close")
	await drag_to(1, "city")
	await drag_to(2, "city")
	await press("next")
	await seconds(1.0)
	_expect("contract and open city are summed", run.confidence == 36 and run.hall_report.changes.size() == 2)
	await shot("hall_bad_night")
	await tap_control(play._heading._events, 1, 4)
	await shot("hall_events")
	await press_key(KEY_ESCAPE, 1, 4)
	await press("raid_done")
	await press("report")
	# Good work and a held watch bring the trust back.
	run.confidence = 58
	run.raid_day = run.day
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 0
	run.roster[3].blood = 40.0
	run.set_job(run.roster[3], "watch")
	play.refresh()
	await frames(3)
	await drag_to(1, "city")
	await press("next")
	await seconds(1.0)
	_expect("recovered past the first reward", run.confidence == 64)
	await shot("hall_recovered")
	await press("raid_done")
	await press("report")
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 0
	run.confidence = 80
	play.refresh()
	await frames(3)
	await drag_to(1, "city")
	await press("district_3")
	await seconds(0.4)
	_expect("the premium contract is taken", run.district == 3)
	await shot("hall_premium")


func _expect(what: String, ok: bool) -> void:
	if not ok:
		push_error("Expected: " + what)
		failed = true


## Sends this one to the market on the next day it has work.
func _work(id: int) -> void:
	var run: RefCounted = play.main.run
	while not run.offers().any(func(one: Dictionary) -> bool: return one.id == "night_market"):
		run.day += 1
	for one: RefCounted in run.roster:
		one.fatigue = 0
	run.choose_district(run.offers().find_custom(func(one: Dictionary) -> bool: return one.id == "night_market"))
	run.join_party(run.find(id))
	play.refresh()
	await frames(2)
	await press("next")
	await press("report")
	await frames(3)


func _letter(kind: String, name_now: String) -> void:
	_expect("a letter: " + kind, play.buttons.has("market_done") or play.buttons.has("market_stay"))
	while play.main.portraits.is_busy():
		await frames(2)
	await seconds(0.4)
	await shot(name_now)


func _look(name_now: String) -> void:
	await sculpted("", 0.3)
	while play.main.portraits.is_busy():
		await frames(2)
	await seconds(1.0)
	await shot(name_now)


func _open_market(main: Node) -> RefCounted:
	var run: RefCounted = Run.new_game(12)
	for i in range(3):
		run._join(Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	run.raid_day = 99999
	main._play(run)
	await frames(3)
	play = main.screens.current
	var hero: RefCounted = run.roster[2]
	run.rename_kaiju(hero, "Noodles")
	return hero


func _market(main: Node) -> void:
	var hero: RefCounted = await _open_market(main)
	var run: RefCounted = main.run
	for i in range(3):
		await _work(hero.id)
	await _letter("adopted", "market_adopted")
	_expect("its button has the focus", play.buttons.market_done.has_focus())
	await press_key(KEY_ESCAPE, 1, 4)
	_expect("Esc reads it, back to the paddock", run.letters.is_empty() and play.buttons.next.has_focus())
	run.damaged = "harbour"
	run.confidence = 90
	play.refresh()
	await _look("market_banner")
	run.confidence = 50
	run.damaged = ""
	run.set_job(hero, "watch")
	for i in range(3):
		await press("next")
	await frames(3)
	run.raid_day = run.day
	play.refresh()
	for one: Node in play.get_children():
		if one.has_method("offer"):
			one.queue_free()
	await frames(2)
	play.MarketLetter.open_next(play)
	await frames(3)
	await _letter("invite", "market_invite")
	_expect("staying home is the safe answer", play.buttons.market_stay.has_focus())
	run.raid_day = 99999
	await press("market_go")
	_expect("it is going", run.guest == hero.id and run.letters.is_empty())
	await choose(hero.id)
	await _look("market_going")
	await press("next")
	await frames(3)
	await _letter("festival", "market_festival")
	await press("market_done")
	await press("card")
	await _look("market_lanterns")


func _family(main: Node) -> void:
	var hero: RefCounted = await _open_market(main)
	var run: RefCounted = main.run
	run.favourites.night_market = Favourites.nobody().merged({"id": hero.id, "day": 1, "gift": "tail", "lantern": true}, true)
	run.breed(hero, run.roster[1])
	for i in range(3):
		await press("next")
	await frames(3)
	await _letter("child", "market_child")
	await press("market_done")
	var child: RefCounted = run.roster[-1]
	Leaving.fall(run, hero)
	await press("next")
	await frames(3)
	await _letter("farewell", "market_farewell")
	await press("market_done")
	await _look("market_memorial")
	child.growth = 1.0
	child.genome.slots = hero.genome.slots.duplicate(true)
	child.fatigue = 0
	run.roster[2].fatigue = 0
	_expect("a grandchild is on the way", run.breed(child, run.roster[2]))
	for i in range(3):
		await press("next")
	var late: RefCounted = run.roster[-1]
	late.growth = 1.0
	late.genome.slots = hero.genome.slots.duplicate(true)
	await _work(late.id)
	await _letter("family", "market_family")
	await press("market_done")
	await _work(late.id)
	await _work(late.id)
	await press("market_done")
	await _look("market_new_favourite")
	main.open_book(hero.id)
	await seconds(1.5)
	await shot("market_book")
