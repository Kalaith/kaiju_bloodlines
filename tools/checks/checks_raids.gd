extends "res://addons/hatchery/testing/check_module.gd"
## Leaving the paddock and defending it: the limit on places, retiring, exiles
## that come back, raids, and guards who may die where nobody else can.
const RaidPanel = preload("res://scripts/presentation/ui/raid_panel.gd")
const Run = preload("res://scripts/rules/run.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Genes = preload("res://scripts/rules/genes.gd")


## A game with `count` grown kaiju, each trained evenly to `share`.
func _grown(seed_value: int, count: int, share: float = 0.4) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	while run.roster.size() < count:
		run._join(run.roster[0].from_snapshot(run.roster[0].snapshot()))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
		for stat in Genes.STATS:
			kaiju.raised[stat] = share
	return run


func check_the_paddock_fills_up():
	var run: RefCounted = _grown(3, 9)
	_check("one place is left", run.room() == 1)
	_check("an egg takes it", run.breed(run.roster[0], run.roster[1]) and run.room() == 0)
	_check("then nobody breeds", not run.breed(run.roster[2], run.roster[3]) and run.breeding_block(run.roster[2], run.roster[3]) == "paddock_full"
		and run.parent_block(run.roster[2]) == "paddock_full")
	run.funds = 100
	_check("an egg reserves its place against a purchase", not run.buy_baby(0) and run.funds == 100)
	_check("exile makes room", Leaving.exile(run, run.roster[4]) and run.room() == 1)
	_check("for a new baby", run.buy_baby(0) and run.roster.size() == 9)
	return verdict()


func check_retiring_lifts_the_bloodline():
	var run: RefCounted = _grown(4, 4)
	var elder: RefCounted = run.roster[0]
	_check("only final forms retire", not Leaving.retire(run, elder) and Leaving.retire_block(run, elder) == "retire_early")
	elder.forms.assign(["bastion", "fortress"])
	run.selected = elder.id
	run.team.append(elder.id)
	run.breed(elder, run.roster[1])
	_check("it retires", Leaving.retire(run, elder) and run.find(elder.id) == null and run.name_of(elder.id) == elder.genome.name)
	_check("nothing points at it any more", run.current() != null and run.team.is_empty())
	for i in range(3):
		run.next_day()
	_check("its child is born stronger", run.roster[-1].blood > 1.0 and is_equal_approx(run.roster[-1].blood, run.bloodline))
	_check("the living are as they were", run.roster[0].blood == 1.0)
	var strong: float = run.roster[0].strength()
	run.roster[0].blood = 2.0
	_check("which counts", absf(run.roster[0].strength() - strong * 2.0) <= 1.0)
	Leaving.exile(run, run.roster[0])
	Leaving.exile(run, run.roster[0])
	_check("the last two cannot be sent away", run.roster.size() == 2 and not Leaving.exile(run, run.roster[0]))
	return verdict()


func check_exiles_come_back():
	var run: RefCounted = _grown(5, 5, 0.6)
	var sent: RefCounted = run.roster[2]
	Leaving.exile(run, sent)
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("an exile is saved", Run.problems(run.snapshot()).is_empty() and loaded.exiles[0].kaiju.genome.name == sent.genome.name)
	var waited: int = 0
	while run.raid_exile != sent.id and waited < 60:
		run.next_day()
		waited += 1
	_check("it leads a raid before long", waited < 40, "%d days" % waited)
	var back: RefCounted = run.raiders()[0]
	_check("grown and evolved", back.id == sent.id and back.is_adult() and back.forms.size() == 1 and back.strength() > sent.strength())
	# Lost, it stays out there and comes again.
	run.raid_report = {}
	while run.raid_exile == sent.id and run.raid_report.is_empty():
		run.next_day()
	_check("nobody on watch, it gets through", not run.raid_report.won and run.exiles.size() == 1 and run.raid_exile == sent.id)
	_check("stronger again", run.raiders()[0].forms.size() == 2)
	for i in range(3):
		var guard: RefCounted = run.roster[i]
		guard.blood = 20.0
		guard.fatigue = 0
		run.set_job(guard, "watch")
	run.raid_report = {}
	while run.raid_report.is_empty():
		run.next_day()
	_check("beaten, it is gone for good", run.raid_report.won and run.exiles.is_empty() and run.raid_report.beaten == sent.genome.name)
	_check("and is worth more than retiring", run.bloodline > 1.0 + Leaving.worth(sent), str(run.bloodline))
	_check("the next raid is harder", run.raid_rank == 1 and run.raid_day > run.day)
	return verdict()


func check_guards_meet_whom_they_are_told_to():
	var run: RefCounted = _grown(7, 6)
	for i in range(3):
		run.set_job(run.roster[i], "watch")
	var ids: Callable = func(some: Array) -> Array: return some.map(func(one: RefCounted) -> int: return one.id)
	var all: Array = ids.call(run.roster)
	_check("at first as they came", ids.call(Raid.guards(run)) == all.slice(0, 3))
	Raid.swap(run, all[0], all[2])
	var wanted: Array = [all[2], all[1], all[0]]
	_check("two trade places", ids.call(Raid.guards(run)) == wanted)
	Raid.swap(run, all[0], all[5])
	_check("only with another guard", ids.call(Raid.guards(run)) == wanted)
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("it is saved", Run.problems(run.snapshot()).is_empty() and ids.call(Raid.guards(loaded)) == wanted)
	var damaged: Dictionary = run.snapshot()
	damaged.guard_order = ["x"]
	_check("a damaged order is found", not Run.problems(damaged).is_empty())
	run.set_job(run.roster[1], "rest")
	run.set_job(run.roster[4], "watch")
	_check("a newcomer goes last", ids.call(Raid.guards(run)) == [all[2], all[0], all[4]])
	var risks: Array[float] = Raid.risks(run, Raid.guards(run))
	_check("the risk is of that order", is_equal_approx(Raid.risk(run, run.roster[0]), risks[1]))
	run.day = run.raid_day
	run.next_day()
	_check("and so they fight", ids.call(run.raid_report.guards) == [all[2], all[0], all[4]])
	return verdict()


func check_raid_messages_separate_guard_city_and_paddock_outcomes():
	var run: RefCounted = _grown(6, 4)
	run.day = run.raid_day
	run.RaidNight.pass_by(run, Raid.guards(run))
	var report: Dictionary = run.raid_report
	_check("unwatched", RaidPanel.guard_lines(report).is_empty() and run.damaged != "")
	_check("empty paddock", RaidPanel.loot_line(report).contains("Nothing was stolen"))
	report.egg = true
	_check("egg alone", RaidPanel.loot_line(report) == "An egg was stolen.")
	report.guards = run.roster.slice(0, 2)
	report.battle = {"fighters": [{"health": 0}, {"health": 0}]}
	report.fallen = [report.guards[0].id]
	var lines: Array[String] = RaidPanel.guard_lines(report)
	_check("one survived", lines.size() == 2 and lines[0].contains("died") and lines[1].contains("survived"))
	_check("city protected", RaidPanel.city_line("").contains("safe"))
	report.fallen.append(report.guards[1].id)
	_check("all died", RaidPanel.guard_lines(report).all(func(line: String) -> bool: return line.contains("died")))
	_check("district damaged", RaidPanel.city_line(run.damaged).contains("damage"))
	report.won = true
	report.amount = 17
	report.fallen.pop_back()
	report.battle.fighters[1].health = 1
	lines = RaidPanel.guard_lines(report)
	_check("costly win", lines.size() == 1 and lines[0].contains("died") and RaidPanel.loot_line(report).contains("17"))
	return verdict()


func check_an_open_paddock_is_plundered():
	var run: RefCounted = _grown(6, 4)
	run.day = run.raid_day
	run.essence = {"fire": 7}
	run.breed(run.roster[0], run.roster[1])
	run.eggs[0].days = 9
	run.next_day()
	_check("half the essence and an egg are gone", run.essence.fire == 3 and run.eggs.is_empty() and run.raid_report.lost == 4 and run.raid_report.egg, str(run.essence))
	_check("nobody is hurt", run.roster.size() == 4 and run.gone.is_empty())
	_check("raids get no harder for it", run.raid_rank == 0)
	_check("unguarded city hit", run.damaged != "")
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("damage survives a reload", loaded.damaged == run.damaged)
	loaded.next_day()
	_check("repairs finish tomorrow", loaded.damaged == "")
	return verdict()


func check_only_a_lost_watch_leaves_the_city_exposed():
	var deaths: int = 0
	var survivors: int = 0
	for i in range(48):
		var run: RefCounted = _grown(700 + i, 4, 0.05)
		run.day = run.raid_day
		run.raid_rank = 12
		run.set_job(run.roster[0], "watch")
		run.join_party(run.roster[1])
		run.next_day()
		_check("a real defense", run.raid_report.battle != null and not run.report.is_empty())
		if run.raid_report.won:
			_check("victory protects the city", run.damaged == "")
		elif run.raid_report.fallen.is_empty():
			survivors += 1
			_check("a knockout is not a death", run.damaged == "")
		else:
			deaths += 1
			_check("another district was hit", run.damaged != "" and run.damaged != run.report.district)
		_check("only planned demolition pays", run.funds == run.report.paid)
	_check("both outcomes exercised", deaths > 0 and survivors > 0)
	return verdict()


func check_guards_learn_and_may_die():
	var run: RefCounted = _grown(7, 10)
	for i in range(3):
		_check("three can stand watch", run.set_job(run.roster[i], "watch"))
	_check("not four", not run.set_job(run.roster[3], "watch"))
	run.roster[4].growth = 0.5
	run.set_job(run.roster[0], "rest")
	_check("nor the young", run.ground_block(run.roster[4], "watch") == "rampage_young")
	run.set_job(run.roster[0], "watch")
	var guard: RefCounted = run.roster[0]
	run.next_day()
	_check("a quiet night teaches a little and tires nobody", guard.insight == 1.0 and guard.fatigue == 0)
	_check("which makes evolving likelier", is_equal_approx(guard.evolve_chance(), 0.06))
	guard.insight = 1000.0
	_check("up to a point", is_equal_approx(guard.evolve_chance(), 0.5))
	var died: int = 0
	var fought: int = 0
	var expected: float = 0.0
	# Each game stands alone, so they are played side by side.
	var games: Array[Dictionary] = []
	for i in range(80):
		var game: RefCounted = _grown(100 + i, 6, 0.2)
		game.raid_rank = 9
		game.day = game.raid_day
		for k in range(3):
			game.set_job(game.roster[k], "watch")
		game.roster[5].parents.assign([game.roster[0].id, game.roster[1].id])
		games.append({"game": game, "child": game.roster[5], "first": game.roster[0].id, "second": game.roster[1].id, "risk": 0.0})
	var play: Callable = func(i: int) -> void:
		for k in range(3):
			games[i].risk += Raid.risk(games[i].game, games[i].game.roster[k])
		games[i].game.next_day()
	# The first alone: it loads the shared data, which two threads must not do at once.
	play.call(0)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: play.call(i + 1), games.size() - 1))
	for one: Dictionary in games:
		var game: RefCounted = one.game
		var child: RefCounted = one.child
		var first: int = one.first
		var second: int = one.second
		expected += one.risk
		fought += 3
		died += game.raid_report.fallen.size()
		_check("only guards die", game.roster.size() == 6 - game.raid_report.fallen.size() and game.find(child.id) == child)
		if game.find(first) == null or game.find(second) == null:
			_check("a child learns from it", child.insight > 0.0)
		_check("the news of it can be saved", Run.problems(game.snapshot()).is_empty())
	print("    weak guards against a hard raid: %d of %d died, %.0f foretold" % [died, fought, expected])
	_check("some die", died > 15)
	_check("about as many as foretold", absf(died - expected) < fought * 0.08, "%d, %.1f" % [died, expected])
	var last: RefCounted = _grown(9, 2, 0.05)
	last.raid_rank = 14
	last.day = last.raid_day
	for kaiju: RefCounted in last.roster:
		last.set_job(kaiju, "watch")
	_check("the last two are safe", Raid.risk(last, last.roster[0]) == 0.0)
	last.next_day()
	_check("even when beaten", last.roster.size() == 2 and not last.raid_report.won)
	return verdict()


## Someone who always keeps the best two on watch while a raid is in sight and
## trains otherwise wins some and loses few.
func check_raids_can_be_held():
	var told: Array[String] = []
	for seed_value in range(4):
		var run: RefCounted = Run.new_game(seed_value + 300)
		var won: int = 0
		var lost: int = 0
		var fallen: int = 0
		for i in range(100):
			for kaiju: RefCounted in run.roster:
				var job: String = Genes.STATS[kaiju.id % 4]
				if Raid.is_near(run) and run.set_job(kaiju, "watch"):
					continue
				if kaiju.fatigue > 60 or not run.set_job(kaiju, job):
					run.set_job(kaiju, "rest")
			if run.eggs.is_empty() and run.roster.size() < 8:
				for a: RefCounted in run.roster:
					var free: Array = run.roster.filter(func(b: RefCounted) -> bool: return run.breeding_block(a, b) == "")
					if not free.is_empty() and not Raid.is_near(run):
						run.breed(a, free[0])
						break
			run.next_day()
			if not run.raid_report.is_empty():
				won += int(run.raid_report.won)
				lost += int(not run.raid_report.won)
				fallen += run.raid_report.fallen.size()
		told.append("%d won, %d lost, %d died" % [won, lost, fallen])
		_check("some raids are beaten off", won >= 3, told[-1])
		_check("but it gets hard", lost >= 1 or fallen >= 1, told[-1])
	print("    100 days on watch: " + "; ".join(told))
	return verdict()


## The calendar keeps the raiders climbing for someone who only loses, and whoever
## wins faster than it still meets what was earned.
func check_the_calendar_keeps_raiders_climbing():
	var run: RefCounted = _grown(8, 6)
	_check("the first raid is still on day 18", run.raid_day >= 18 and Raid.least_level(18) == 0)
	var bands: Array = Raid.data().threat
	for i in range(1, bands.size()):
		var from: int = int(bands[i].from)
		_check("a new threat on day %d" % from, Raid.threat(from).name == bands[i].name and Raid.threat(from - 1).name == bands[i - 1].name)
		run.raid_day = from
		_check("raiders of day %d" % from, Raid.level(run) == int(bands[i].level))
		run.raid_day = from - 1
		_check("not a day sooner", Raid.level(run) <= int(bands[i].level) and Raid.level(run) >= int(bands[i - 1].level))
	var last: int = 0
	for day in range(1, 401):
		_check("never down, day %d" % day, Raid.least_level(day) >= last)
		last = Raid.least_level(day)
	_check("day 201 is no ceiling", Raid.least_level(400) > Raid.least_level(300) and Raid.least_level(300) > Raid.least_level(201))
	run.raid_day = 40
	run.raid_rank = 20
	_check("an earned rank counts for more", Raid.level(run) == 12)
	# Nobody ever stands watch.
	var losing: RefCounted = _grown(8, 6)
	var levels: Array[int] = []
	while losing.day <= 210:
		if losing.day == losing.raid_day:
			levels.append(Raid.level(losing))
		losing.next_day()
	_check("losses leave the rank alone", losing.raid_rank == 0)
	_check("but not the raiders", levels[0] == 0 and levels[-1] >= 12 and range(1, levels.size()).all(func(i: int) -> bool: return levels[i] >= levels[i - 1]), str(levels))
	return verdict()


func check_announced_raiders_do_not_change():
	var told: Callable = func(run: RefCounted) -> Array: return run.raiders().map(func(one: RefCounted) -> Dictionary: return one.snapshot())
	var run: RefCounted = _grown(12, 5)
	Leaving.exile(run, run.roster[4])
	for i in range(75):
		run.next_day()
		if not Raid.is_seen(run):
			continue
		var seen: Array = told.call(run)
		var loaded: RefCounted = Run.from_snapshot(run.snapshot())
		_check("the same after a reload, day %d" % run.day, told.call(loaded) == seen and loaded.raid_day == run.raid_day)
		run.funds += 500
		run.roster[0].blood += 1.0
		run._raiders_key = []
		_check("however rich or strong the lab, day %d" % run.day, told.call(run) == seen)
	return verdict()
