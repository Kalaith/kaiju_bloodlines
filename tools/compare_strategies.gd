extends SceneTree
## Plays the campaign to day 250 with fixed seeds in three ways and compares them:
## a lab that trains all the time, one that never trains and works the city for the
## shop, one that does so for 100 days and then
## trains, and one that does both. Then whether a lab at zero confidence that lost
## its best kaiju gets back up. A bot is no player: it picks no matchups.
## Run: godot --headless --path . --script res://tools/compare_strategies.gd
const Trainer = preload("res://tools/checks/checks_realms.gd")
const Run = preload("res://scripts/rules/run.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const WAYS: Array[String] = ["training", "mixed", "lab rush", "late training", "recovery"]
const GAMES: int = 10
const LAST: int = 250

## One row of numbers for each game, by way.
var _rows: Array = []


func _init() -> void:
	_rows.resize(WAYS.size() * GAMES)
	# The first alone, so the data files are read once.
	_play(0)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: _play(i + 1), _rows.size() - 1))
	for w in range(WAYS.size()):
		var rows: Array = _rows.slice(w * GAMES, (w + 1) * GAMES)
		print("%s" % WAYS[w])
		for key: String in rows[0]:
			var some: Array = rows.map(func(row: Dictionary) -> float: return row[key])
			print("  %-22s mean %7.1f   %s" % [key, some.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / GAMES, " ".join(some.map(func(one: float) -> String: return "%d" % one))])
	quit()


func _play(at: int) -> void:
	var way: String = WAYS[at / GAMES]
	var bot: RefCounted = Trainer.new()
	var run: RefCounted = Run.new_game(at % GAMES + 700)
	var row: Dictionary = {"spent": 0.0, "earned": 0.0, "raids held": 0.0, "raids lost": 0.0, "fallen": 0.0, "lowest confidence": 100.0}
	for boss: String in ["boss 50", "boss 100", "boss 150", "boss 200", "boss 250"]:
		row[boss] = 0.0
	while run.day <= LAST:
		if way == "recovery" and run.day == 120:
			# Everything goes wrong at once.
			run.confidence = 0
			var best: Array = run.roster.duplicate()
			best.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.strength() > b.strength())
			Leaving.fall(run, best[0])
		if run.day == 170:
			row["confidence day 170"] = float(run.confidence)
		var had: int = run.funds
		if way != "training":
			_shop(run)
		row.spent += had - run.funds
		var workers: int = {"training": 0, "lab rush": 99}.get(way, 2)
		bot.trains = way != "lab rush" and (way != "late training" or run.day > 100)
		if way == "late training" and run.day <= 100:
			workers = 99
		var day: int = run.day
		bot.crew = _crew.bind(workers, bot.trains)
		had = run.funds
		bot._play_day(run)
		row.earned += run.funds - had
		if not run.raid_report.is_empty():
			row.fallen += run.raid_report.fallen.size()
			if run.raid_report.boss != "":
				row["boss %d" % day] = float(run.raid_report.won)
			else:
				row["raids held" if run.raid_report.won else "raids lost"] += 1.0
		row["lowest confidence"] = minf(row["lowest confidence"], run.confidence)
	row["World Eater beaten"] = float(run.saved_on)
	row.confidence = float(run.confidence)
	row.realm = float(run.roster.map(func(one: RefCounted) -> int: return one.realm).max())
	row["final forms"] = float(run.roster.filter(func(one: RefCounted) -> bool: return one.is_adult() and one.next_forms().is_empty()).size())
	row["best strength"] = float(run.roster.map(func(one: RefCounted) -> int: return one.strength()).max())
	_rows[at] = row


## Sends the weakest grown ones to work, unless an attack is near.
func _crew(run: RefCounted, most: int, trains: bool) -> void:
	if Raid.is_near(run):
		# Nobody is sent to die in a fight that cannot be won: they train instead.
		var total: Callable = func(some: Array) -> int: return some.reduce(func(sum: int, one: RefCounted) -> int: return sum + one.strength(), 0)
		var guards: Array[RefCounted] = Raid.guards(run)
		if trains and not guards.is_empty() and total.call(guards) < 0.5 * total.call(run.raiders()):
			for one: RefCounted in guards:
				run.set_job(one, "rest")
				for stat: String in Run.Genes.STATS:
					if one.fatigue <= 60 and one.raised[stat] < 1.0 and run.set_job(one, stat):
						break
		return
	var some: Array = run.roster.filter(func(one: RefCounted) -> bool: return one.fatigue <= 60 and run.rampage_block(one) == "")
	some.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.strength() < b.strength())
	for one: RefCounted in some.slice(0, most):
		run.join_party(one)
	if not run.party.is_empty():
		var one: RefCounted = run.find(run.party[0])
		var pays: Array = range(run.offers().size()).map(func(i: int) -> int: return run.pay_for(one, i))
		run.choose_district(pays.find(pays.max()))


## The cheapest thing there is that helps, over and over.
func _shop(run: RefCounted) -> void:
	for i in range(20):
		var before: int = run.funds
		for id: String in Machines.data().works:
			Machines.improve(run, id)
		for id: String in Machines.data().machines:
			Machines.buy(run, id)
		if run.funds == before:
			return
