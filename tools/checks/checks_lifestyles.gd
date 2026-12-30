extends "res://addons/hatchery/testing/check_module.gd"
## U3 and U4. What ways of living make of a body: each by its real activity, a near
## miss, its place beside ordinary growth, and matched families living differently.
const Run = preload("res://scripts/rules/run.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Life = preload("res://scripts/rules/life.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const Inheritance = preload("res://tools/checks/checks_inheritance.gd")
const HardParts = preload("res://scripts/presentation/kaiju/hard_parts.gd")
const BodyPlan = preload("res://scripts/presentation/kaiju/body_plan.gd")
## routine -> what it may give.
const ROUTINES: Dictionary = {"foundry": "broad_claws", "harbour": "fluke", "watch": "lookout", "wilds": "weathered", "spa": "marbled", "garden": "ringed", "training": ""}
const DAYS: int = 40


## A grown kaiju born able to adapt in every way.
func _able(seed_value: int) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
	it.genome.slots.merge({"arms": ["claws", "claws"], "tail": ["whip", "whip"], "horns": ["brow", "brow"]}, true)
	it.genome.shape.arm_girth = 0.3
	return it


## The part of its body that way of life changed, "" for none.
func _adapted(one: RefCounted) -> Array:
	return one.parts().values().filter(func(part: String) -> bool: return part in Genes.data().acquired)


## Lives one way for a while, through the game's own days.
func _live(seed_value: int, routine: String) -> Array:
	var run: RefCounted = Run.new_game(seed_value + 1)
	run.raid_day = 99999
	run.funds = 9999
	run.machines.append_array(["spa", "garden"])
	for i in range(2):
		run._join(_able(seed_value + 500 * i))
	var one: RefCounted = run.roster[2]
	if routine == "wilds":
		# Come home alive, whatever the risk was.
		Wilds.send(run, one)
		run.wilds[0].risk = 0.0
	for day in range(DAYS):
		one.fatigue = 0
		if routine in ["foundry", "harbour"]:
			var at: int = run.offers().find_custom(func(offer: Dictionary) -> bool: return offer.id == routine)
			if at >= 0:
				run.choose_district(at)
				run.join_party(one)
		elif routine == "training":
			run.set_job(one, ["power", "guard", "reflex", "endurance"][day % 4])
		elif routine != "wilds":
			run.set_job(one, routine)
		run.next_day()
	return [run, one]


func check_each_life_leaves_its_mark():
	for row: Dictionary in Growth.data().adaptations:
		var one: RefCounted = _able(3)
		var what: String = row.life.keys()[0]
		one.life[what] = int(row.life[what]) - 1
		_check("one day short is not enough", Growth.adaptation_for(one).is_empty(), row.part)
		one.life[what] = int(row.life[what])
		_check("then it is", Growth.adaptation_for(one) == {"slot": row.slot, "part": row.part}, row.part)
		if row.has("from"):
			var other: RefCounted = Kaiju.from_snapshot(one.snapshot())
			other.genome.slots[row.slot] = [Genes.rolled_parts(row.slot).filter(func(part: String) -> bool: return part != row.from)[0], row.from]
			_check("only the part it was born with changes", Growth.adaptation_for(other).is_empty(), row.part)
			_check("it does what the part did", _effect(row.slot, row.part) == _effect(row.slot, row.from), row.part)
		else:
			_check("a hide does nothing", not Parts.data().has(row.slot), row.part)
		var young: RefCounted = Kaiju.from_snapshot(one.snapshot())
		young.growth = 0.9
		var again: RefCounted = Kaiju.from_snapshot(JSON.parse_string(JSON.stringify(one.snapshot())))
		var nights: int = 0
		for night in range(200):
			one.age += 1
			again.age += 1
			young.age += 1
			_check("never in a young one", Growth.adapt(young).is_empty())
			var part: Dictionary = Growth.adapt(one)
			_check("a reload keeps the night", part == Growth.adapt(again), row.part)
			nights += int(not part.is_empty())
		_check("once and no more", nights == 1 and one.parts()[row.slot] == row.part, "%s %d" % [row.part, nights])
		_check("passed on first", one.heritage().slots[row.slot][0] == row.part, row.part)
		_check("a sound save", Kaiju.problems(JSON.parse_string(JSON.stringify(one.snapshot()))).is_empty(), row.part)
		_check("a body for it", not HardParts.build(BodyPlan.of(one)).is_empty(), row.part)
	_check("six in all", Growth.data().adaptations.size() + 1 == 6)
	_check("two that only show", Growth.data().adaptations.filter(func(row: Dictionary) -> bool: return row.slot == "pattern").size() >= 2)
	return verdict()


func _effect(slot: String, part: String) -> Dictionary:
	return Parts.one(slot, part)


func check_adapting_takes_nothing_from_growing():
	# The same lives with and without a mark, by the same luck.
	for seed_value in range(60):
		var grown: Array = []
		for marked: bool in [false, true]:
			var one: RefCounted = _able(seed_value)
			one.life = {Life.DOWNS: 2, Life.DAY + "spa": 12 if marked else 0}
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var found: Array = []
			for night in range(40):
				one.age += 1
				found.append(Growth.night(one, rng))
				if marked:
					Growth.adapt(one)
			_check("one ordinary part a stage", found.filter(func(part: Dictionary) -> bool: return not part.is_empty()).size() <= 1)
			_check("one mark a stage", one.grown.filter(Growth.is_adaptation).size() <= 1)
			grown.append([found, rng.state, one.parts().organ, one.working().organ])
		_check("hearts still grow on the same nights", grown[0] == grown[1], str(seed_value))
	var run: RefCounted = Run.new_game(4)
	var one: RefCounted = _able(4)
	run._join(one)
	for row: Dictionary in [{"slot": "pattern", "part": "marbled"}, {"slot": "tail", "part": "fluke"}]:
		Growth.add(one, row)
	_check("a mark is no part grown for a legend", not Legends._holds(run, one, {"kind": "grown", "least": 1}))
	Growth.add(one, {"slot": "back", "part": "shell"})
	_check("an ordinary part is", Legends._holds(run, one, {"kind": "grown", "least": 1}))
	return verdict()


func check_ways_of_life_compared():
	var viable: int = 0
	for routine: String in ROUTINES:
		var first: int = 0
		var covered: int = 0
		var children: int = 0
		var grandchildren: int = 0
		var bred: int = 0
		var families: int = 12
		for seed_value in range(families):
			var lived: Array = _live(seed_value, routine)
			var one: RefCounted = lived[1]
			# A later form may cover what it grew; it still passes that on.
			var marks: Array = one.grown.map(func(part: Dictionary) -> String: return part.part).filter(func(part: String) -> bool: return part in Genes.data().acquired)
			covered += int(not marks.is_empty() and _adapted(one).is_empty())
			_check("a routine gives its own and nothing else", marks.all(func(part: String) -> bool: return part == ROUTINES[routine]), "%s %s" % [routine, marks])
			first += int(not marks.is_empty())
			if marks.is_empty():
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			for i in range(8):
				var child: RefCounted = Kaiju.make(Genome.breed(one.heritage(), _able(seed_value + 900).genome, 1.0, 1.0, rng), 1.0)
				var next: RefCounted = Kaiju.make(Genome.breed(child.heritage(), _able(seed_value + 901).genome, 1.0, 1.0, rng), 1.0)
				bred += 1
				children += int(not _adapted(child).is_empty())
				grandchildren += int(not _adapted(next).is_empty())
		print("    %-9s %-11s marked %2d of %d (%d covered by a form); children %d%%, grandchildren %d%% of %d" % [routine, ROUTINES[routine], first, families, covered, 100 * children / maxi(bred, 1), 100 * grandchildren / maxi(bred, 1), bred])
		if ROUTINES[routine] == "":
			_check("training alone leaves no mark", first == 0)
		else:
			viable += int(first >= 3)
			_check("a chance to pass it on, never a promise", bred == 0 or (children > 0 and children < bred and grandchildren <= children), routine)
	_check("several ways of life are worth trying", viable >= 5, str(viable))
	return verdict()


func check_plain_lines_defend_as_well():
	var plain: int = 0
	for i in range(40):
		var one: RefCounted = _able(i)
		for stat in Genes.STATS:
			one.raised[stat] = 0.45
			one.genome.potential[stat] = 60
		var marked: RefCounted = Kaiju.from_snapshot(one.snapshot())
		for row: Dictionary in Growth.data().adaptations:
			Growth.add(marked, {"slot": row.slot, "part": row.part})
		var run: RefCounted = Run.new_game(i)
		var fights: Array = [one, marked].map(func(guard: RefCounted) -> bool: return Battle.between([guard, guard], run.raiders(), i).won)
		_check("the same raid ends the same", fights[0] == fights[1], str(i))
		plain += int(fights[0])
	print("    first raids stopped by two plain guards: %d of 40" % plain)
	_check("two plain guards stop an early raid", plain >= 24, str(plain))
	return verdict()


func check_marks_stay_a_secret():
	var surfaces: RefCounted = Inheritance.new()
	for row: Dictionary in Growth.data().adaptations:
		var run: RefCounted = Run.new_game(9)
		run.raid_day = 9999
		run._join(_able(9))
		var one: RefCounted = run.roster[2]
		one.parents.assign([1, 2])
		var twin: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(run.snapshot())))
		one.genome.slots[row.slot][1] = row.part
		for tier: Array in [[], ["scales"], ["scales", "meter"]]:
			run.machines.assign(tier)
			twin.machines.assign(tier)
			_check("an unseen mark gives no clue", surfaces._surfaces(run, one.id) == surfaces._surfaces(twin, one.id), "%s %s" % [row.part, tier])
	return verdict()
