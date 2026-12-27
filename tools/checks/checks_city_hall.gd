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
