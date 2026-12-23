extends "res://addons/hatchery/testing/check_module.gd"
## Powers: founded by an elemental evolution, inherited as a gene, asleep in the
## young, and used in battle in the element of whoever has them.
const Run = preload("res://scripts/rules/run.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")
const Rivals = preload("res://scripts/rules/rivals.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")


func _pure(element: String, seed_value: int = 5, organ: String = "none") -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
	it.genome.element = [element, element]
	it.genome.slots.organ = [organ, organ]
	it.blend = {element: 1.0}
	for stat in Genes.STATS:
		it.genome.potential[stat] = 60
		it.raised[stat] = 0.4
	return it


func check_elemental_forms_need_their_element():
	var kaiju: RefCounted = _pure("fire")
	kaiju.forms.assign(["ravager"])
	kaiju.raised = {"power": 0.7, "guard": 0.0, "reflex": 0.7, "endurance": 0.7}
	_check("fire in its blood is not enough", not kaiju.can_evolve("drake") and kaiju.can_evolve("asura"))
	_check("but something shows", kaiju.is_near_rare_form())
	kaiju.genome.attuned = 50.0
	_check("fire on its hide is", kaiju.can_evolve("drake"))
	kaiju.turned = "steam"
	_check("so is half of it", kaiju.can_evolve("drake"))
	kaiju.turned = "ice"
	_check("ice is not", not kaiju.can_evolve("drake"))
	kaiju.turned = ""
	var run: RefCounted = Run.new_game(3)
	for i in range(300):
		run._join(kaiju.from_snapshot(kaiju.snapshot()))
	run.next_day()
	var became: Array = run.roster.filter(func(one: RefCounted) -> bool: return one.forms.size() == 2).map(func(one: RefCounted) -> String: return one.form())
	_check("the rare form always wins", became.size() > 5 and became.all(func(form: String) -> bool: return form == "drake"), str(became))
	_check("the first breath is a First", "power:breath:fire" in run.firsts)
	var drake: RefCounted = kaiju.imagined("drake")
	Kaiju.Attune.turn(drake, "ice")
	_check("a Drake turned to ice is still one, and breathes ice", drake.species() == "Ice Drake" and drake.power() == "breath" and Powers.title(drake.power(), drake.element()) == "Ice Breath")
	for rank in range(6, 60):
		for rival in Rivals.team(77, rank):
			_check("rivals keep to it too", rival.forms_fit(), rival.species())
	return verdict()


func check_powers_are_inherited():
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var drake: RefCounted = _pure("fire").imagined("drake")
	var mate: RefCounted = _pure("poison", 6)
	var shows: int = 0
	var hides: int = 0
	var poison: int = 0
	var carrier: RefCounted = null
	var total: int = 1200
	for i in range(total):
		var child: RefCounted = Kaiju.make(Genome.breed(drake.heritage(), mate.heritage(), 1.0, 1.0, rng), 0.0)
		_check("a newborn's power sleeps", child.power() == "" and child.power_strength() == 0.0)
		child.growth = 1.0
		shows += int(child.power() == "breath")
		poison += int(child.power() == "breath" and child.element() == "poison")
		if child.power() == "" and child.genome.slots.organ[1] == "breath":
			hides += 1
			carrier = child
		if child.power() != "":
			_check("inherited, it is weaker", is_equal_approx(child.power_strength(), float(Powers.data().inherited)))
	_check("about a third breathe", absf(float(shows) / total - 0.35) < 0.05, str(shows))
	_check("about as many carry it", absf(float(hides) / total - 0.35) < 0.05, str(hides))
	_check("about a sixth breathe poison", absf(float(poison) / total - 0.17) < 0.04, str(poison))
	var again: int = 0
	var both: int = 0
	var wild: int = 0
	for i in range(400):
		again += int(Genome.breed(carrier.heritage(), mate.heritage(), 1.0, 1.0, rng).part("organ") == "breath")
		both += int(Genome.breed(drake.heritage(), drake.heritage(), 1.0, 1.0, rng).part("organ") == "breath")
		wild += int(Genome.breed(mate.heritage(), mate.heritage(), 1.0, 1.0, rng).slots.organ != ["none", "none"])
	print("    of %d children of a Drake and a poison kaiju: %d breathe, %d carry it, %d breathe poison; from a carrier %d of 400, from two Drakes %d" % [total, shows, hides, poison, again, both])
	_check("a grandchild can bring it back", again > 20, str(again))
	_check("two that breathe pass it on mostly", both > 240 and both < 320, str(both))
	_check("it never comes from nowhere", wild == 0)
	return verdict()


func check_growing_up_wakes_it():
	var run: RefCounted = Run.new_game(3)
	var young: RefCounted = _pure("poison", 9, "breath")
	young.growth = 0.95
	run._join(young)
	_check("nobody knows before", not Knowledge.organ(run, young))
	run.next_day()
	_check("it is news once grown", run.news.any(func(one: Dictionary) -> bool: return one.text == "news_power") and young.power() == "breath")
	_check("and a First", "power:breath:poison" in run.firsts)
	_check("known from then on", Knowledge.organ(run, young))
	_check("saved", Run.problems(run.snapshot()).is_empty())
	return verdict()


func check_breath_in_battle():
	var plain: RefCounted = _pure("ice", 7)
	var told: Dictionary = {}
	for element: String in Genes.data().elements:
		var won: int = 0
		var hurt: float = 0.0
		var healed: float = 0.0
		for i in range(150):
			# Against its own twin, so that only the power differs, on many bodies.
			var battle: RefCounted = Battle.between([_pure(element, i, "breath")], [_pure(element, i)], i * 31)
			won += int(battle.won)
			for entry in battle.log:
				hurt += entry.amount if entry.kind == "burn" else 0.0
				healed += entry.amount if entry.kind == "heal" else 0.0
				if entry.kind in ["burn", "effect"]:
					_check("it is its own element", entry.id == element)
		told[element] = float(won) / 150.0
		_check("%s breath helps without deciding all" % element, told[element] > 0.5 and told[element] < 0.9, "%.2f" % told[element])
		_check("only fire and poison burn", (hurt > 0.0) == (element in ["fire", "poison"]))
		_check("only nature heals", (healed > 0.0) == (element == "nature"))
	print("    inherited breath against none: %s" % [told])
	var three: RefCounted = Battle.between([_pure("fire", 5, "breath")], [plain, plain, plain], 4)
	var uses: Array = three.log.filter(func(entry: Dictionary) -> bool: return entry.kind == "power")
	_check("it hits everyone in the fight", not uses.is_empty() and uses[0].foes.size() == 3)
	var mixed: RefCounted = _pure("fire", 5, "breath")
	mixed.turned = Genes.compound("fire", "poison")
	var ids: Dictionary = {}
	for entry in Battle.between([mixed], [_pure("ice", 7)], 9).log:
		if entry.kind == "effect":
			ids[entry.id] = true
	_check("a compound leaves both", ids.has("fire") and ids.has("poison"), str(ids))
	return verdict()


## Each power, as born with, against a twin without: alone and among three.
func check_every_power_helps_without_deciding():
	var told: Array[String] = []
	for power: String in Powers.data().powers:
		var won: Array[int] = [0, 0]
		for i in range(70):
			var element: String = Genes.data().elements.keys()[i % 7]
			var plain: RefCounted = _pure(element, i)
			won[0] += int(Battle.between([_pure(element, i, power)], [plain], i * 31).won)
			var beside: Array = [_pure("ice", i + 1), _pure("fire", i + 2)]
			won[1] += int(Battle.between([_pure(element, i, power)] + beside, [plain] + beside, i * 31).won)
		told.append("%s %.2f and %.2f" % [power, won[0] / 70.0, won[1] / 70.0])
		_check("%s helps" % power, won[0] + won[1] > 77, told[-1])
		_check("%s does not decide all" % power, won[0] < 63 and won[1] < 63, told[-1])
	print("    inherited powers alone and among three: " + ", ".join(told))
	return verdict()


func check_what_each_power_does():
	var plain: RefCounted = _pure("ice", 7)
	var tough: RefCounted = _pure("ice", 7)
	tough.raised.endurance = 1.0
	for element: String in ["electric", "nature"]:
		var bolt: RefCounted = Battle.between([_pure(element, 5, "bolt"), plain], [plain, plain], 4)
		_check("a bolt leaps, also elsewhere", _uses(bolt)[0].foes.size() == 2 and bolt.fighters[_uses(bolt)[0].foes[0]].side == 1)
	_check("not alone", _uses(Battle.between([_pure("fire", 5, "bolt")], [plain], 4))[0].foes.size() == 1)
	_check("a wave hits all", _uses(Battle.between([_pure("fire", 5, "wave")], [plain, plain, plain], 4))[0].foes.size() == 3)
	_check("spit hits one", _uses(Battle.between([_pure("fire", 5, "spit")], [plain, plain, plain], 4))[0].foes.size() == 1)
	var healed: int = 0
	var pulled: int = 0
	var bursts: int = 0
	for i in range(12):
		for entry: Dictionary in Battle.between([_pure("fire", 5, "roots"), plain], [tough, tough], i).log:
			healed += int(entry.kind == "heal" and entry.to == 1)
		var pull: RefCounted = Battle.between([_pure("fire", 5, "pull"), plain], [tough, tough], i)
		for entry: Dictionary in pull.log:
			if entry.kind == "pulled":
				pulled += 1
				_check("only from another fight", entry.who == 3 or entry.t > 5.0)
		var shell: Array[Dictionary] = Battle.between([_pure("fire", 5, "armour")], [tough], i).log
		for k in range(shell.size()):
			if shell[k].kind == "burst":
				bursts += 1
	_check("roots heal an ally elsewhere", healed > 6, str(healed))
	_check("a pull drags someone over", pulled >= 12, str(pulled))
	_check("shells burst", bursts >= 12, str(bursts))
	return verdict()


func _uses(battle: RefCounted) -> Array:
	return battle.log.filter(func(entry: Dictionary) -> bool: return entry.kind == "power")


func check_every_element_founds_a_power():
	var founds: Dictionary = {}
	for id: String in Genes.data().forms:
		var form: Dictionary = Genes.form(id)
		if form.has("element") and not form.has("organs"):
			founds[form.element] = form.parts.organ
			var kaiju: RefCounted = _pure(form.element)
			kaiju.genome.attuned = 40.0
			kaiju.forms.assign([form.after])
			for stat: String in form.needs:
				kaiju.raised[stat] = 0.7
			_check("%s can be reached" % id, kaiju.can_evolve(id) and kaiju.imagined(id).power() == form.parts.organ)
			_check("%s sculpts" % id, KaijuView.sculpt(kaiju.imagined(id), 0.12).has("skin"))
	_check("seven elements, seven powers", founds.size() == 7 and founds.values().size() == Powers.data().powers.size(), str(founds))
	for power: String in founds.values():
		_check("%s shows on whoever inherits it" % power, KaijuView.sculpt(_pure("fire", 5, power), 0.12).has("skin"))
	return verdict()


func check_compound_forms_ask_for_both():
	var seen: int = 0
	for id: String in Genes.data().forms:
		var form: Dictionary = Genes.form(id)
		if not form.has("element") or not form.has("organs"):
			continue
		seen += 1
		var power: String = form.organs[0]
		var kaiju: RefCounted = _pure(Genes.makeup(form.element)[0], 5, power)
		kaiju.forms.assign([form.after])
		for stat: String in form.needs:
			kaiju.raised[stat] = 0.7
		kaiju.genome.attuned = 40.0
		_check("%s: half the compound is not enough" % id, not kaiju.can_evolve(id))
		kaiju.turned = form.element
		_check("%s: both are" % id, kaiju.can_evolve(id))
		kaiju.genome.slots.organ = ["none", power]
		_check("%s: a power asleep is not" % id, not kaiju.can_evolve(id))
		kaiju.genome.slots.organ = [power, "none"]
		var run: RefCounted = Run.new_game(3)
		run._join(kaiju)
		for i in range(400):
			if kaiju.form() == form.after:
				run._perhaps_evolve(kaiju)
		_check("%s: it always wins" % id, kaiju.form() == id, kaiju.form())
		_check("%s: its power is at its full strength" % id, kaiju.power_strength() == 1.0)
		_check("%s sculpts" % id, KaijuView.sculpt(kaiju, 0.12).has("skin"))
		_check("%s can be imagined" % id, Kaiju.problems(_pure("ice").imagined(id).snapshot()).is_empty())
	_check("four of them", seen == 4)
	return verdict()
