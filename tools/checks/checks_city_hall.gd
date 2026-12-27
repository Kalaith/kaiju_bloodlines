extends "res://addons/hatchery/testing/check_module.gd"
## City Confidence: what moves it, its limits, and that it moves once a night.
const Run = preload("res://scripts/rules/run.gd")
const CityHall = preload("res://scripts/rules/city_hall.gd")
const Genes = preload("res://scripts/rules/genes.gd")


## Four grown kaiju, with a raid tonight or far off.
func _ready_run(raid: bool, confidence: int = 50) -> RefCounted:
	var run: RefCounted = Run.new_game(21)
	while run.roster.size() < 4:
		run._join(run.roster[0].from_snapshot(run.roster[0].snapshot()))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
	run.day = 20
	run.raid_day = 20 if raid else 40
	run.confidence = confidence
	return run


func _guard(run: RefCounted, wins: bool) -> void:
	run.roster[0].blood = 30.0 if wins else 0.05
	run.set_job(run.roster[0], "watch")


func check_what_moves_confidence():
	_check("it starts in the middle", Run.new_game(3).confidence == 50)
	var quiet: RefCounted = _ready_run(false)
	quiet.next_day()
	_check("a quiet night changes nothing", quiet.confidence == 50 and quiet.hall_report.is_empty())
	for crew: int in [1, 3]:
		var run: RefCounted = _ready_run(false)
		for i in range(crew):
			run.join_party(run.roster[i])
		run.next_day()
		_check("a contract is worth one, whoever went", run.confidence == 51, "%d went: %d" % [crew, run.confidence])
	for case: Array in [["won", 55], ["lost", 40], ["open", 35]]:
		var run: RefCounted = _ready_run(true)
		if case[0] != "open":
			_guard(run, case[0] == "won")
		run.next_day()
		_check("a raid " + case[0], run.confidence == case[1] and run.hall_report.changes == [{"why": "raid_" + case[0], "by": case[1] - 50}], str(run.hall_report))
	for case: Array in [["won", true, 75], ["lost", true, 20], ["open", false, 20]]:
		var run: RefCounted = _ready_run(false)
		run.raid_report = {"boss": "anyone", "battle": self if case[1] else null, "won": case[0] == "won"}
		CityHall.night(run)
		_check("a boss " + case[0], run.confidence == case[2], str(run.confidence))
	return verdict()


func check_a_night_is_summed_before_the_limits():
	for case: Array in [[96, true, 100], [94, true, 100], [98, false, 89], [100, false, 91], [5, false, 0], [9, false, 0], [10, false, 1], [0, true, 6]]:
		var run: RefCounted = _ready_run(true, case[0])
		_guard(run, case[1])
		run.join_party(run.roster[1])
		run.next_day()
		_check("contract and raid from %d" % case[0], run.confidence == case[2] and run.hall_report.changes.size() == 2, str(run.hall_report))
	return verdict()


func check_a_night_counts_once():
	var run: RefCounted = _ready_run(true)
	_guard(run, true)
	run.next_day()
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("saved", Run.problems(run.snapshot()).is_empty() and loaded.confidence == 55)
	_check("the loaded morning has nothing left to add", loaded.hall_report.is_empty())
	var again: RefCounted = Run.Battle.between(run.raid_report.guards, run.raid_report.raiders, 1)
	_check("a replay changes nothing", again != null and run.confidence == 55)
	loaded.next_day()
	_check("nor does the next night", loaded.confidence == 55)
	for bad: Variant in [-1, 101, 50.5, "high", null]:
		var data: Dictionary = run.snapshot()
		data.confidence = bad
		_check("refused: %s" % str(bad), not Run.problems(data).is_empty())
	var old: Dictionary = run.snapshot()
	old.erase("confidence")
	_check("an old save is refused", not Run.problems(old).is_empty())
	return verdict()


func check_rewards_for_trust():
	var regular: Array = Run.new_game(21).offers()
	for confidence: int in [0, 59, 60, 79, 80, 100]:
		var run: RefCounted = _ready_run(false, confidence)
		run.day = 1
		var offers: Array = run.offers()
		_check("the three regular jobs are always there, at %d" % confidence, offers.slice(0, 3) == regular)
		_check("the premium contract from 60, at %d" % confidence, offers.size() == (4 if confidence >= 60 else 3))
		var one: RefCounted = run.roster[0]
		for i in range(offers.size()):
			var usual: int = run.Rampage.pay(one, offers[i].id)
			var share: float = (1.6 if i == 3 else 1.0) * (1.25 if confidence >= 80 else 1.0)
			_check("its pay at %d" % confidence, run.pay_for(one, i) == roundi(usual * share) and run.pay_for(one, i) >= usual)
		if offers.size() == 4:
			var stats: Array = offers.map(func(offer: Dictionary) -> String: return run.Rampage.district(offer.id).stat)
			_check("a district for the stat left out", stats.all(func(stat: String) -> bool: return stats.count(stat) == 1))
	_check("what comes next", [0, 59, 60, 79, 80].map(CityHall.next_reward) == [60, 60, 80, 80, 0])
	return verdict()


## Crossing each threshold in either direction, on the night of a raid: what was
## quoted is paid, and only tomorrow's offers follow the new confidence.
func check_quotes_hold_on_raid_nights():
	for case: Array in [[57, true, 63, 3, 4], [62, false, 53, 4, 3], [76, true, 82, 4, 4], [84, false, 75, 4, 4]]:
		var run: RefCounted = _ready_run(true, case[0])
		_guard(run, case[1])
		run.join_party(run.roster[1])
		run.join_party(run.roster[2])
		run.choose_district(3)
		_check("no choice past the last, at %d" % case[0], run.district == case[3] - 1)
		var saved: Dictionary = run.snapshot()
		_check("the choice is saved", Run.problems(saved).is_empty() and Run.from_snapshot(saved).district == run.district)
		var quoted: int = run.pay_for(run.roster[1], run.district) + run.pay_for(run.roster[2], run.district)
		run.next_day()
		_check("paid as quoted from %d" % case[0], run.funds == quoted and run.report.paid == quoted and run.report.premium == (case[3] == 4), str(run.report.paid))
		_check("then the new confidence counts", run.confidence == case[2] and run.offers().size() == case[4], str(run.confidence))
	var low: Dictionary = _ready_run(false, 59).snapshot()
	low.district = 3
	_check("no premium contract in a save without the trust", not Run.problems(low).is_empty())
	return verdict()


## A lab City Hall has given up on works its way back.
func check_a_lab_can_rebuild_from_nothing():
	var run: RefCounted = _ready_run(false, 0)
	for i in range(60):
		run.raid_day = 999
		run.roster[0].fatigue = 0
		_check("a job for it on day %d" % run.day, run.join_party(run.roster[0]))
		run.next_day()
	_check("trust and money come back", run.confidence == 60 and run.funds > 300 and run.offers().size() == 4, "%d, %d" % [run.confidence, run.funds])
	return verdict()


func check_the_city_wears_its_confidence():
	var run: RefCounted = Run.new_game(9)
	_check("a new city has an ordinary day", CityHall.look(run.confidence) == 2)
	var seen: Array = range(0, 101).map(func(value: int) -> int: return CityHall.look(value))
	_check("five looks, never back down on the way up", seen[0] == 0 and seen[100] == 4 and range(1, 101).all(func(i: int) -> bool: return seen[i] - seen[i - 1] in [0, 1]), str(seen))
	_check("cranes come with premium work, the party with the bonus", CityHall.look(int(CityHall.data().premium.from)) == 3 and CityHall.look(int(CityHall.data().bonus.from)) == 4)
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 0.4
	_check("no baby on the billboard", CityHall.star(run) == null)
	run.roster[0].growth = 1.0
	run.roster[1].growth = 1.0
	run.roster[0].raised.power = 0.2
	run.roster[1].raised.power = 0.9
	run.roster[1].blood = 9.0
	_check("the strongest is", CityHall.star(run) == run.roster[1])
	return verdict()
