extends "res://addons/hatchery/testing/check_module.gd"
## Journeys into the wilds: who may go, that many die, and that whoever comes
## home has evolved or nearly has.
const Run = preload("res://scripts/rules/run.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Book = preload("res://scripts/rules/book.gd")
const Mood = preload("res://scripts/rules/mood.gd")


## Grown kaiju, each trained evenly to `share`, with no raid in sight.
func _grown(seed_value: int, count: int, share: float = 0.2) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	while run.roster.size() < count:
		run._join(run.roster[0].from_snapshot(run.roster[0].snapshot()))
	for kaiju: RefCounted in run.roster:
		kaiju.growth = 1.0
		for stat in Genes.STATS:
			kaiju.raised[stat] = share
	run.raid_day = 999
	return run


## Sends the first one out with a risk of its own, and waits until it is due.
func _journey(run: RefCounted, risk: float) -> RefCounted:
	var kaiju: RefCounted = run.roster[0]
	Wilds.send(run, kaiju)
	run.wilds[0].risk = risk
	for i in range(int(Wilds.data().days)):
		run.next_day()
	return kaiju


func check_setting_out():
	var run: RefCounted = _grown(3, 5)
	var kaiju: RefCounted = run.roster[0]
	run.selected = kaiju.id
	run.join_party(kaiju)
	var room: int = run.room()
	kaiju.growth = 0.9
	_check("the young stay home", Wilds.block(run, kaiju) == "rampage_young" and not Wilds.send(run, kaiju))
	kaiju.growth = 1.0
	_check("a grown one goes", Wilds.send(run, kaiju))
	_check("it is not here", run.find(kaiju.id) == null and run.current() != null and run.party.is_empty())
	_check("but known, and its place kept", run.anyone(kaiju.id) == kaiju and run.room() == room and run.name_of(kaiju.id) == kaiju.genome.name)
	_check("the book says where", Book.of(run).pages[kaiju.id].how == Book.AWAY)
	_check("a second may go", Wilds.send(run, run.roster[0]))
	_check("not a third", Wilds.block(run, run.roster[0]) == "wilds_full")
	var few: RefCounted = _grown(3, 2)
	_check("the last two stay", Wilds.block(few, few.roster[0]) == "wilds_few")
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("the save holds them", Run.problems(run.snapshot()).is_empty() and loaded.snapshot() == run.snapshot())
	for i in range(int(Wilds.data().days) - 1):
		run.next_day()
	_check("days pass out there", run.wilds.size() == 2 and run.wilds_report.is_empty())
	run.next_day()
	_check("then it is settled", run.wilds.is_empty() and run.wilds_report.size() == 2)
	return verdict()


func check_risk_follows_its_state():
	var kaiju: RefCounted = _grown(3, 3, 0.0).roster[0]
	var raw: float = Wilds.risk(kaiju)
	_check("high for one untrained", raw >= 0.6, str(raw))
	kaiju.raised.power = 1.0
	var trained: float = Wilds.risk(kaiju)
	_check("less for one trained", trained < raw)
	kaiju.fatigue = 100
	_check("more for one tired", Wilds.risk(kaiju) > trained)
	kaiju.fatigue = 0
	kaiju.realm = 50
	_check("never safe", Wilds.risk(kaiju) >= 0.3)
	return verdict()


func check_some_never_return():
	var run: RefCounted = _grown(4, 4)
	run.roster[1].parents.assign([run.roster[0].id])
	run.roster[0].insight = 10.0
	var kaiju: RefCounted = _journey(run, 1.0)
	_check("it is lost", run.anyone(kaiju.id) == null and run.wilds_report[0].end == Wilds.LOST)
	_check("which frees its place", run.room() == run.places() - 3)
	_check("the book remembers", Book.of(run).pages[kaiju.id].how == "lost")
	_check("its child learns and grieves", run.roster[0].insight >= 5.0 and Mood._misses(run, run.roster[0]) == kaiju.genome.name)
	return verdict()


func check_survivors_change():
	var ends: Dictionary = {}
	for seed_value in range(1, 25):
		var run: RefCounted = _grown(seed_value, 3)
		var lacked: float = 0.4
		var kaiju: RefCounted = _journey(run, 0.0)
		var end: String = run.wilds_report[0].end
		ends[end] = ends.get(end, 0) + 1
		_check("it is home, once", run.roster.count(kaiju) == 1 and run.wilds.is_empty())
		_check("within its capacity", kaiju.training() <= kaiju.capacity() + 0.001)
		if end == Wilds.CHANGED:
			_check("it evolved", kaiju.forms.size() == 1 and run.news.any(func(one: Dictionary) -> bool: return one.text == "news_evolved" and one.id == kaiju.id))
		else:
			var best: float = 0.0
			for stat in Genes.STATS:
				best = maxf(best, kaiju.raised[stat])
			_check("or lacks far less", kaiju.forms.is_empty() and 0.6 - best < lacked * 0.3 and kaiju.insight >= 25.0, str(best))
	_check("both happen", ends.get(Wilds.CHANGED, 0) >= 5 and ends.get(Wilds.CLOSER, 0) >= 5, str(ends))
	return verdict()


func check_final_forms_break_through():
	var ends: Dictionary = {}
	for seed_value in range(1, 17):
		var run: RefCounted = _grown(seed_value, 3)
		run.roster[0].forms.assign(["bastion", "fortress"])
		var kaiju: RefCounted = _journey(run, 0.0)
		var end: String = run.wilds_report[0].end
		ends[end] = ends.get(end, 0) + 1
		_check("a realm further, or nearly", kaiju.realm == 1 if end == Wilds.CHANGED else (kaiju.realm == 0 and kaiju.insight > 0.0 and kaiju.training() > 2.0), end)
	_check("both happen", ends.size() == 2, str(ends))
	return verdict()
