extends "res://addons/hatchery/testing/check_module.gd"
## Every part does something, none does clearly more than the rest, and what is
## drawn is what fights.
const Run = preload("res://scripts/rules/run.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const BodyPlan = preload("res://scripts/presentation/kaiju/body_plan.gd")


func _with(slot: String, part: String) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
	it.genome.element = ["fire", "fire"]
	for stat in Genes.STATS:
		it.genome.potential[stat] = 60
		it.raised[stat] = 0.5
	it.genome.slots[slot][0] = part
	return it


## One slot each, so that they can run at the same time.
func check_no_head_rules():
	return _against_each_other("head")


func check_no_horns_rule():
	return _against_each_other("horns")


func check_no_arms_rule():
	return _against_each_other("arms")


func check_no_back_rules():
	return _against_each_other("back")


func check_no_tail_rules():
	return _against_each_other("tail")


## Every pair of parts for a slot, on otherwise equal kaiju.
func _against_each_other(slot: String) -> String:
	var all: Array = Genes.parts(slot)
	var won: Dictionary = {}
	for part: String in all:
		won[part] = 0
	for a in range(all.size()):
		for b in range(a + 1, all.size()):
			for i in range(120):
				# From both sides, as the first side has a slight edge.
				var first: bool = Battle.between([_with(slot, all[a])], [_with(slot, all[b])], i * 13).won
				var second: bool = not Battle.between([_with(slot, all[b])], [_with(slot, all[a])], i * 13).won
				for ahead: bool in [first, second]:
					won[all[a] if ahead else all[b]] += 1
	var told: Array[String] = []
	for part: String in all:
		var share: float = float(won[part]) / ((all.size() - 1) * 240)
		told.append("%s %.2f" % [part, share])
		_check("%s %s against the others" % [slot, part], absf(share - 0.5) < 0.12, "%.2f" % share)
	print("    %s: %s" % [slot, ", ".join(told)])
	return verdict()


func check_drawn_as_it_fights():
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for id: String in Genes.data().forms:
		var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0).imagined(id)
		if Genes.forms_after(id).is_empty():
			it.enter_realm("fury")
			it.enter_realm("fury")
		var plan: RefCounted = BodyPlan.of(it)
		for slot: String in Genes.SLOTS + Genes.RARE:
			_check("%s %s" % [id, slot], plan.part(slot) == it.parts()[slot])
	return verdict()


func check_parts_count_outside_fights():
	var run: RefCounted = Run.new_game(6)
	var plain: RefCounted = run.roster[0]
	var sailed: RefCounted = run.roster[1]
	plain.genome.slots.back[0] = "spikes"
	sailed.genome.slots.back[0] = "sail"
	for one: RefCounted in [plain, sailed]:
		one.fatigue = 90
		run.set_job(one, "rest")
	run.next_day()
	_check("a sail rests faster", sailed.fatigue < plain.fatigue, "%d, %d" % [sailed.fatigue, plain.fatigue])
	_check("wings make a rampage lighter", Parts.worth({"back": "wings"}, "rampage") < 1.0)
	_check("crystals hurry a power", Parts.worth({"back": "crystals"}, "sooner") == 1.0)
	return verdict()
