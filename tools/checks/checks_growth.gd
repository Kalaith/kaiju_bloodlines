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
		_check("nothing before %s" % one.part, Growth.called_for(kaiju).is_empty())
		for names: String in one.life:
			kaiju.life[names.split("|")[0].replace("*", "docks")] = int(one.life[names])
		_check("%s is called for" % one.part, Growth.called_for(kaiju) == {"slot": one.slot, "part": one.part}, str(Growth.called_for(kaiju)))
		_check("and has news of its own", Text.format("news_grew_" + one.part, {"name": "X"}).begins_with("news_") == false)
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
