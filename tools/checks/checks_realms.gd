extends "res://addons/hatchery/testing/check_module.gd"
## Past the final forms: breakthroughs need more than training, change body and
## strength, make the bloodline stronger, and never run out.
const Run = preload("res://scripts/rules/run.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")


func _final(seed_value: int, form: String = "hydra") -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0).imagined(form)
	for stat in Genes.STATS:
		it.raised[stat] = 0.6
	return it


func check_a_breakthrough_needs_more_than_training():
	var kaiju: RefCounted = _final(3)
	_check("fully trained, it is held back", kaiju.is_at_the_edge() and not kaiju.can_ascend())
	kaiju.insight = Realm.needed(0)
	_check("with insight, it is not", kaiju.can_ascend())
	_check("needed insight is no luck", is_equal_approx(kaiju.evolve_chance(), 0.05))
	kaiju.raised.power = 0.2
	_check("nor with training missing", not kaiju.can_ascend())
	kaiju.raised.power = 0.6
	var before: float = kaiju.might()
	_check("it breaks through", kaiju.ascend("fury") and kaiju.realm == 1 and kaiju.gifts == (["fury"] as Array[String]))
	_check("stronger", is_equal_approx(kaiju.might(), before * 1.25) and kaiju.species().begins_with("Realm 1 "))
	_check("with training and insight to earn again", is_equal_approx(kaiju.raised.guard, 0.3) and kaiju.insight == 0.0)
	_check("and more of it", Realm.needed(1) > Realm.needed(0))
	_check("saved whole", Kaiju.problems(kaiju.snapshot()).is_empty() and str(kaiju.from_snapshot(kaiju.snapshot()).snapshot()) == str(kaiju.snapshot()))
	var young: RefCounted = _final(3, "bastion")
	young.insight = 500.0
	_check("only final forms go beyond", not young.can_ascend())
	return verdict()


func check_a_realm_apart_is_felt():
	var won: Array[int] = [0, 0, 0]
	for i in range(60):
		var plain: RefCounted = _final(i)
		for k in range(3):
			var higher: RefCounted = plain.from_snapshot(plain.snapshot())
			higher.realm = [1, 1, 4][k]
			won[k] += int(Battle.between([higher], [plain] if k == 0 else [plain, plain], i).won)
	print("    of 60 fights, one realm up beats one %d times and two %d times; four realms up beat two %d times" % won)
	_check("one realm is an advantage", won[0] > 40)
	_check("which numbers make up for", won[1] < 25)
	_check("but not for ever", won[2] > 40)
	var far: RefCounted = _final(1)
	far.realm = 2000
	for i in range(2000):
		far.gifts.append(Realm.data().gifts.keys()[i % Realm.data().gifts.size()])
	var battle: RefCounted = Battle.between([far], [far.from_snapshot(far.snapshot())], 1)
	_check("the farthest realms still fight", battle.fighters.all(func(one: Dictionary) -> bool: return is_finite(one.health) and one.most > 0.0) and far.strength() > 0)
	return verdict()


func check_bodies_keep_changing():
	var seen: Dictionary = {}
	for realm in range(1, 9):
		var forms: Array = ["asura", "juggernaut", "fortress", "behemoth", "wyvern", "reaper", "hydra", "overlord"]
		var kaiju: RefCounted = _final(realm * 7, forms[realm - 1])
		for i in range(realm * 2):
			kaiju.enter_realm("fury")
		var body: Dictionary = KaijuView.sculpt(kaiju, 0.11)
		_check("%s of realm %d sculpts" % [forms[realm - 1], kaiju.realm], body.has("skin") and body.has("hard") and body.plan.scale > 0.0)
	var one: RefCounted = _final(5)
	var last: String = ""
	for realm in range(1, 30):
		one.enter_realm("fury")
		var parts: String = str([one.parts(), Realm.stretch(one.genome, realm)])
		_check("realm %d changes something" % realm, parts != last)
		last = parts
		seen[str(one.parts())] = true
	_check("into many bodies", seen.size() > 20, str(seen.size()))
	var slot: String = one.grown[-1].slot
	_check("what changed is passed on", one.heritage().slots[slot][0] == one.grown[-1].part)
	_check("and saved", one.from_snapshot(JSON.parse_string(JSON.stringify(one.snapshot()))).parts() == one.parts())
	return verdict()


func check_gifts_fit_who_gets_them():
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var fitting: int = 0
	for form: String in ["drake", "hydra", "wyvern", "fortress", "asura"]:
		for element: String in ["fire", "poison", "steam"]:
			var kaiju: RefCounted = _final(1, form)
			kaiju.genome.slots.organ = ["none", "none"]
			kaiju.turned = element
			for i in range(40):
				var gift: String = Realm.random_gift(kaiju, rng)
				var whom: Dictionary = Realm.data().gifts[gift].get("for", {})
				fitting += int(not whom.is_empty())
				_check("%s for a %s %s" % [gift, element, form], (not whom.has("forms") or form in whom.forms) and (not whom.has("powers") or form == "drake")
					and (not whom.has("elements") or Genes.makeup(element).any(func(one: String) -> bool: return one in whom.elements)))
	_check("a good share fit", fitting > 180 and fitting < 420, str(fitting))
	return verdict()


## Every gift helps whoever it is for, and none is worth nearly a realm.
func check_every_gift_helps():
	var told: Array[String] = []
	for gift: String in Realm.data().gifts:
		var whom: Dictionary = Realm.data().gifts[gift].get("for", {})
		var won: int = 0
		for i in range(120):
			var plain: RefCounted = _final(i, whom.get("forms", ["drake"])[0])
			plain.turned = whom.get("elements", ["fire"])[0]
			var gifted: RefCounted = plain.from_snapshot(plain.snapshot())
			gifted.gifts.append(gift)
			var friend: RefCounted = _final(i + 500, "asura")
			won += int(Battle.between([gifted, friend], [plain, friend], i * 7).won)
		told.append("%s %.2f" % [gift, won / 120.0])
		_check("%s helps a little" % gift, won > 54 and won < 102, told[-1])
	print("    each gift against none: " + ", ".join(told))
	return verdict()


func check_firsts_strengthen_everyone():
	var run: RefCounted = Run.new_game(4)
	var kaiju: RefCounted = _final(9, "bastion")
	kaiju.raised.guard = 0.9
	kaiju.raised.power = 0.9
	run._join(kaiju)
	_check("a first form counts", run.evolve(kaiju, "behemoth") and is_equal_approx(run.bloodline, 1.02) and is_equal_approx(run.roster[0].blood, 1.02))
	var again: RefCounted = _final(9, "bastion")
	again.raised = kaiju.raised.duplicate()
	run._join(again)
	run.evolve(again, "behemoth")
	_check("once", is_equal_approx(run.bloodline, 1.02))
	kaiju.insight = 5000.0
	kaiju.raised = {"power": 0.6, "guard": 0.6, "reflex": 0.6, "endurance": 0.6}
	var nights: int = 0
	while kaiju.realm == 0 and nights < 60:
		run.next_day()
		nights += 1
	_check("a first realm counts for more", kaiju.realm == 1 and is_equal_approx(run.bloodline, 1.02 * 1.05 * 1.02), str(run.bloodline))
	_check("and is saved", Run.problems(run.snapshot()).is_empty() and Run.from_snapshot(run.snapshot()).firsts == run.firsts)
	return verdict()


## Someone who keeps at it for 600 days: trains, watches when raids come, breeds,
## and retires the old for the young. It must never stop going up.
func check_there_is_always_more():
	var told: Array[String] = []
	for seed_value in range(3):
		var run: RefCounted = Run.new_game(seed_value + 500)
		var marks: Array[float] = []
		var realms: Array[int] = []
		for i in range(600):
			_play_day(run)
			if i % 150 == 149:
				marks.append(run.roster.map(func(one: RefCounted) -> float: return one.might()).max())
				realms.append(run.roster.map(func(one: RefCounted) -> int: return one.realm).max())
		told.append("seed %d: might %s, realms %s, rivals %d, raids %d, %d gone" % [seed_value + 500, marks.map(func(one: float) -> String: return "%.1f" % one), realms, run.rank, run.raid_rank, run.gone.size()])
		_check("someone breaks through, again and again", realms[-1] > realms[1] and realms[1] >= 1, told[-1])
		_check("later is stronger", marks[-1] > marks[1] and marks[1] > marks[0], told[-1])
		_check("the save stays sound", Run.problems(run.snapshot()).is_empty())
	print("    every 150 days: " + "\n    ".join(told))
	return verdict()


## Called before the day ends, to send some to work instead (see compare_strategies.gd).
var crew: Callable = Callable()
## Whether those with nothing better to do train, or only rest.
var trains: bool = true


func _play_day(run: RefCounted) -> void:
	var strongest: Array[RefCounted] = run.roster.duplicate()
	strongest.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.strength() > b.strength())
	for kaiju in strongest:
		run.set_job(kaiju, "rest")
	var free: Array[RefCounted] = []
	for kaiju in strongest:
		# The edge is crossed by living, not by training.
		var waits: bool = kaiju.is_at_the_edge() and not kaiju.can_ascend()
		if kaiju.fatigue > 60 or not ((Raid.is_near(run) or waits) and run.set_job(kaiju, "watch")):
			free.append(kaiju)
	for kaiju in free:
		if kaiju.fatigue <= 60:
			var goals: Array[String] = kaiju.next_forms().filter(kaiju.fits)
			var missing: Array[String] = kaiju.missing(goals[kaiju.id % goals.size()]) if not goals.is_empty() else ([] as Array[String])
			for stat: String in missing + Genes.STATS if trains else []:
				if kaiju.raised[stat] < 1.0 and run.set_job(kaiju, stat):
					break
	if run.day % 4 == 0 and not Raid.is_near(run):
		var team: Array[int] = run.suggested_team()
		if not team.is_empty():
			run.fight(team)
	if run.room() == 0:
		# The three furthest on are kept for good.
		var ranked: Array = strongest.duplicate()
		ranked.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.realm > b.realm or (a.realm == b.realm and a.id < b.id))
		var old: Array = ranked.slice(3).filter(func(one: RefCounted) -> bool: return Leaving.retire_block(run, one) == "")
		if not old.is_empty():
			Leaving.retire(run, old[-1])
	if run.room() > 0 and run.eggs.is_empty():
		for a in strongest:
			var mates: Array = strongest.filter(func(b: RefCounted) -> bool: return run.breeding_block(a, b) == "")
			if not mates.is_empty():
				run.breed(a, mates[0])
				break
	if crew.is_valid():
		crew.call(run)
	run.next_day()
