extends "res://addons/hatchery/testing/check_module.gd"
## Parts that grow from a life, organs that sleep and wake, senses and limbs,
## and the Titan that two hearts make.
const Run = preload("res://scripts/rules/run.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Life = preload("res://scripts/rules/life.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Text = preload("res://scripts/core/text.gd")
const BodyPlan = preload("res://scripts/presentation/kaiju/body_plan.gd")
const HardParts = preload("res://scripts/presentation/kaiju/hard_parts.gd")


func _plain(seed_value: int = 5) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
	it.genome.element = ["fire", "fire"]
	it.genome.slots.back = ["spikes", "spikes"]
	it.blend = {"fire": 1.0}
	for stat in Genes.STATS:
		it.genome.potential[stat] = 60
		it.raised[stat] = 0.4
	return it


func _with(slot: String, part: String, seed_value: int = 5) -> RefCounted:
	var it: RefCounted = _plain(seed_value)
	it.genome.slots[slot] = [part, "none"]
	return it


func check_a_life_calls_for_its_part():
	for one: Dictionary in Growth.data().calls:
		var kaiju: RefCounted = _plain()
		if one.get("suits", "") == "born_claws":
			kaiju.genome.slots.arms[0] = "claws"
			kaiju.genome.shape.arm_girth = 0.25
		_check("nothing before %s" % one.part, Growth.called_for(kaiju).is_empty())
		for names: String in one.life:
			kaiju.life[names.split("|")[0].replace("*", "docks")] = int(one.life[names])
		_check("%s is called for" % one.part, Growth.called_for(kaiju) == {"slot": one.slot, "part": one.part}, str(Growth.called_for(kaiju)))
		_check("and has news of its own", Text.format("news_grew_" + one.part, {"name": "X"}).begins_with("news_") == false)
	return verdict()


func check_foundry_upbringing():
	var starter: RefCounted = _plain()
	starter.genome.slots.arms[0] = "claws"
	starter.genome.shape.arm_girth = 0.25
	var found: int = 0
	var elsewhere: int = 0
	var unsuitable: int = 0
	var early: int = 0
	for seed_value in range(100):
		for kind in range(3):
			var one: RefCounted = Kaiju.from_snapshot(starter.snapshot())
			if kind == 2:
				one.genome.slots.arms[0] = "fists"
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			for day in range(24):
				Life.count(one, Life.RAMPAGE + ("towers" if kind == 1 else "foundry"))
				Growth.night(one, rng)
				if day < 5 and one.parts().arms == "broad_claws":
					early += 1
			var adapted: int = int(one.parts().arms == "broad_claws")
			if kind == 0:
				found += adapted
			elif kind == 1:
				elsewhere += adapted
			else:
				unsuitable += adapted
	_check("foundry offers a chance, never a promise", found > 65 and found < 100, str(found))
	_check("other districts and unsuitable workers do not grow them", elsewhere == 0 and unsuitable == 0 and early == 0)
	var thin: RefCounted = Kaiju.from_snapshot(starter.snapshot())
	thin.genome.shape.arm_girth = 0.19
	thin.life[Life.RAMPAGE + "foundry"] = 40
	_check("thin claws are a near miss", Growth.called_for(thin).get("part", "") != "broad_claws")
	var changed: RefCounted = Kaiju.from_snapshot(starter.snapshot())
	changed.forms.assign(["ravager", "juggernaut"])
	changed.life[Life.RAMPAGE + "foundry"] = 40
	_check("an earlier form's fists cannot become claws", Growth.called_for(changed).get("part", "") != "broad_claws")
	var run: RefCounted = Run.new_game(12)
	var worker: RefCounted = Kaiju.from_snapshot(starter.snapshot())
	run._join(worker)
	worker.life[Life.RAMPAGE + "foundry"] = 5
	_check("five completed jobs are a near miss", Growth.called_for(worker).is_empty())
	var restored: RefCounted = Kaiju.from_snapshot(JSON.parse_string(JSON.stringify(worker.snapshot())))
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 42
	b.seed = 42
	Life.count(worker, Life.RAMPAGE + "foundry")
	Life.count(restored, Life.RAMPAGE + "foundry")
	for i in range(100):
		_check("reload keeps growth rolls", Growth.night(worker, a) == Growth.night(restored, b))
	_check("adaptation survives reload", worker.parts().arms == "broad_claws" and restored.parts() == worker.parts())
	var acquired: RefCounted = Kaiju.from_snapshot(JSON.parse_string(JSON.stringify(worker.snapshot())))
	_check("acquired claws survive a save", acquired.parts().arms == "broad_claws" and acquired.grown == worker.grown)
	_check("foundry wear can be inherited", acquired.heritage().slots.arms[0] == "broad_claws")
	_check("ordinary claws retain their combat effect", Battle.TRAITS.has("again") and
			preload("res://scripts/rules/parts.gd").one("arms", "broad_claws").again == 0.08)
	_check("ordinary rolls cannot produce the adaptation", "broad_claws" not in Genes.rolled_parts("arms"))
	return verdict()


func check_foundry_jobs_are_completed_work():
	var run: RefCounted = Run.new_game(12)
	var worker: RefCounted = _plain()
	worker.genome.slots.arms[0] = "claws"
	worker.genome.shape.arm_girth = 0.25
	run._join(worker)
	var completed: int = 0
	var cancelled: bool = false
	for day in range(80):
		var index: int = run.offers().find_custom(func(offer: Dictionary) -> bool: return offer.id == "foundry")
		if index >= 0:
			worker.fatigue = 0
			run.join_party(worker)
			run.choose_district(index)
			# An assignment alone does not count as a completed job.
			_check("assignment does not count", Life.of(worker, Life.RAMPAGE + "foundry") == completed)
			if not cancelled:
				run.party.clear()
				run.next_day()
				_check("cancelled job does not count", Life.of(worker, Life.RAMPAGE + "foundry") == 0)
				cancelled = true
				continue
			run.next_day()
			completed += 1
		else:
			run.next_day()
		if completed >= 6:
			break
	_check("six jobs reached the existing growth call", completed == 6 and Life.of(worker, Life.RAMPAGE + "foundry") == 6)
	return verdict()


func check_growing_is_an_event():
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var kaiju: RefCounted = _plain()
	kaiju.life = {Life.BLOWS: 100, Life.DOWNS: 5, Life.RAIDS: 5}
	for i in range(300):
		Growth.night(kaiju, rng)
	_check("once before it evolves", kaiju.grown.size() == 1, str(kaiju.grown))
	kaiju.forms.assign(["bastion"])
	for i in range(300):
		var part: Dictionary = Growth.night(kaiju, rng)
		_check("never where its form just put something", part.get("slot", "") not in ["back", "tail"])
	_check("once more in its form", kaiju.grown.size() == 2, str(kaiju.grown))
	_check("a form's part covers an older one", kaiju.parts().back == "shell")
	var again: RefCounted = Kaiju.from_snapshot(JSON.parse_string(JSON.stringify(kaiju.snapshot())))
	_check("saved", again.parts() == kaiju.parts() and Kaiju.problems(again.snapshot()).is_empty())
	var slot: String = kaiju.grown[0].slot
	_check("passed on first", kaiju.heritage().slots[slot][0] == kaiju.parts()[slot] and kaiju.heritage().slots[slot].size() <= 3)
	var other: RefCounted = _plain()
	other.life = {Life.DOWNS: 5}
	other.enter_realm("fury")
	_check("a realm answers its life", other.grown[0].slot == "organ" and other.parts().organ == "heart", str(other.grown))
	return verdict()


func check_rare_parts_are_bred_not_found():
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var none: int = 0
	var shown: int = 0
	for i in range(400):
		var child: RefCounted = Genome.breed(_plain(i).heritage(), _plain(i + 900).heritage(), 1.0, 1.0, rng)
		none += int(Genes.RARE.all(func(slot: String) -> bool: return child.slots[slot] == ["none", "none"]))
		shown += int(Genome.breed(_plain(i).imagined("asura").heritage(), _plain(i + 900).heritage(), 1.0, 1.0, rng).part("limbs") == "arms")
	_check("never from nowhere", none == 400, str(none))
	_check("an Asura's arms run in the family", shown > 90 and shown < 200, str(shown))
	_check("a form's own limbs do not count twice", _plain().imagined("asura").working().limbs == "none" and _with("limbs", "arms").working().limbs == "arms")
	return verdict()


func check_rare_parts_help_a_little():
	var told: Array[String] = []
	for one: Array in [["limbs", "arms"], ["limbs", "heads"], ["limbs", "legs"], ["organ", "heart"], ["senses", "eye"]]:
		var won: int = 0
		for i in range(300):
			var with: RefCounted = _with(one[0], one[1], i)
			var without: RefCounted = _plain(i)
			won += int(Battle.between([with], [without], i * 7).won) + int(not Battle.between([without], [with], i * 7).won)
		told.append("%s %.2f" % [one[1], won / 600.0])
		_check("%s help, not too much" % one[1], won / 600.0 > 0.5 and won / 600.0 < 0.68, "%.2f" % (won / 600.0))
	print("    rare parts against none: %s" % ", ".join(told))
	return verdict()


func check_senses_at_work():
	var run: RefCounted = Run.new_game(6)
	var guard: RefCounted = _with("senses", "antennae")
	run._join(guard)
	var usual: int = Raid.warning(run)
	run.set_job(guard, Raid.WATCH)
	_check("antennae on watch feel raids sooner", Raid.warning(run) == usual + 2, "%d, %d" % [usual, Raid.warning(run)])
	var found: Array[int] = [0, 0]
	for way in range(2):
		var there: RefCounted = Run.new_game(8)
		var goer: RefCounted = _with("senses", ["none", "pits"][way])
		there._join(goer)
		for i in range(150):
			goer.fatigue = 0
			# Or it would grow heat pits by itself.
			goer.life.clear()
			there.raid_day = 9999
			there.join_party(goer)
			there.next_day()
			found[way] += int(there.report.amount)
	_check("heat pits find more", found[1] > found[0] + 15, str(found))
	var plain: RefCounted = _plain()
	var ember: RefCounted = _with("organ", "ember")
	Attune.expose(plain, "ice", 1.0)
	Attune.expose(ember, "ice", 1.0)
	_check("an ember gland makes more of essence", ember.blend.ice > plain.blend.ice * 1.2, "%s, %s" % [ember.blend, plain.blend])
	return verdict()


func check_a_second_organ_wakes():
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var kaiju: RefCounted = _with("organ", "breath")
	kaiju.genome.slots.organ[1] = "heart"
	kaiju.life = {Life.DOWNS: 1}
	_check("not before it evolves", not Growth.wakes(kaiju, false, rng) and kaiju.second_organ() == "none" and not kaiju.working().has("organ2"))
	kaiju.forms.assign(["ravager"])
	kaiju.life = {}
	_check("nor in an easy life", range(200).all(func(_i: int) -> bool: return not Growth.wakes(kaiju, false, rng)))
	kaiju.life = {Life.DOWNS: 1}
	var nights: int = 1
	while not Growth.wakes(kaiju, false, rng) and nights < 300:
		nights += 1
	_check("a hard one wakes it", kaiju.woken and nights < 100, str(nights))
	var battle: RefCounted = Battle.between([kaiju], [_plain(8)], 4)
	_check("both work", battle.log.any(func(one: Dictionary) -> bool: return one.kind == "power") and battle.fighters[0].traits.mend > 0.0)
	_check("the power a little slower", battle.fighters[0].power_of.sooner == -1)
	_check("a child still gets one gene from each", kaiju.heritage().slots.organ == ["breath", "heart"])
	var twin: RefCounted = _with("organ", "breath")
	twin.genome.slots.organ[1] = "breath"
	_check("two of one power are no use", twin.sleeping_organ() == "none")
	return verdict()


func check_two_hearts_make_a_titan():
	var kaiju: RefCounted = _plain()
	kaiju.forms.assign(["colossus"])
	kaiju.raised = {"power": 0.7, "guard": 0.7, "reflex": 0.0, "endurance": 0.7}
	_check("not without hearts", not kaiju.can_evolve("titan") and "titan" not in kaiju.forms_in_reach())
	kaiju.genome.slots.organ = ["heart", "heart"]
	_check("a sleeping one shows it is near", not kaiju.can_evolve("titan") and kaiju.is_near_rare_form())
	kaiju.woken = true
	_check("two that beat are enough", kaiju.can_evolve("titan"))
	var run: RefCounted = Run.new_game(3)
	for i in range(200):
		run._join(kaiju.from_snapshot(kaiju.snapshot()))
	run.next_day()
	var became: Array = run.roster.filter(func(one: RefCounted) -> bool: return one.forms.size() == 2).map(func(one: RefCounted) -> String: return one.form())
	_check("and always make a Titan", became.size() > 2 and became.all(func(form: String) -> bool: return form == "titan"), str(became))
	var titan: RefCounted = _plain().imagined("titan")
	var saved: int = 0
	for i in range(40):
		var battle: RefCounted = Battle.between([titan], [_plain(i).imagined("hydra"), _plain(i + 50).imagined("asura")], i)
		var times: int = battle.log.filter(func(one: Dictionary) -> bool: return one.kind == "survive").size()
		_check("at most once a fight", times <= 1)
		saved += times
	_check("it refuses to fall", saved > 25, str(saved))
	return verdict()


func check_every_head_can_carry_every_sense():
	for head: String in Genes.parts("head"):
		for sense: String in Genes.parts("senses"):
			var kaiju: RefCounted = _with("senses", sense)
			kaiju.genome.slots.head[0] = head
			kaiju.genome.slots.organ = ["heart", "ember"]
			kaiju.woken = true
			_check("%s with %s" % [head, sense], not HardParts.build(BodyPlan.of(kaiju)).is_empty())
	return verdict()
