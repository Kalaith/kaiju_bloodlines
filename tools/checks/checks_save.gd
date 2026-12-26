extends "res://addons/hatchery/testing/check_module.gd"
## The game is deterministic and survives the save, and damaged kaiju are
## refused rather than loaded.
const Expect = preload("res://addons/hatchery/testing/expect.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const Run = preload("res://scripts/rules/run.gd")


func _played(seed_value: int) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	run.roster[0].job = "power"
	run.roster[1].job = "guard"
	for i in range(12):
		run.join_party(run.roster[1])
		run.next_day()
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 0
	run.breed(run.roster[0], run.roster[1])
	run.roster[0].fatigue = 0
	run.join_party(run.roster[0])
	run.choose_district(2)
	return run


func check_same_seed_same_game():
	return Expect.deterministic(func(seed_value: int) -> Variant: return _played(seed_value).snapshot(), 7, "12 days from seed 7")


func check_save_round_trip():
	var path: String = Expect.scratch_path("save_round_trip.json")
	AtomicFile.remove_all(path)
	SaveGame.use_path(path)
	var run: RefCounted = _played(11)
	_check("an egg is waiting", run.eggs.size() == 1)
	_check("buy a baby before saving", run.buy_baby(1))
	run.damaged = "harbour"
	run.current().rename("Little Comet")
	run.machines.assign(Run.Machines.FACILITIES)
	run.machines.append("treatment_mixer")
	run.essence.water = 1
	run.essence.poison = 2
	_check("start treatment", run.set_job(run.current(), "treatment") and Run.Facilities.infuse(run, "treatment", "poison"))
	_check("mix Acid", Run.Facilities.infuse(run, "treatment", "water"))
	run.funds = 500
	_check("extend treatment", Run.Machines.upgrade(run, "treatment", "days"))
	_check("expand treatment", Run.Machines.upgrade(run, "treatment", "places"))
	_check("use second spot", run.set_job(run.roster[1], "treatment"))
	_check("the game saves", SaveGame.save_run(run), SaveGame.last_error())
	var loaded: RefCounted = SaveGame.load_run()
	_check("the game loads", loaded != null, SaveGame.last_error())
	if loaded != null:
		_check("infusion survives", loaded.machines == run.machines and loaded.current().job == "treatment" and loaded.infusions.treatment.element == "acid" and loaded.infusions.treatment.days == 4 and loaded.essence.poison == 1)
		_check("the chosen name survives", loaded.current().genome.name == "Little Comet")
		_check("the purchase and repairs survive", loaded.store_baby(1) == null and loaded.damaged == "harbour" and loaded.current().growth == 0.0)
		for one: RefCounted in [run, loaded]:
			for i in range(5):
				one.next_day()
			for kaiju: RefCounted in one.roster:
				kaiju.fatigue = 0
			_check("they breed again", one.breed(one.roster[0], one.roster[1]))
		# Loading may reorder keys and turn 0.0 into 0; neither may matter.
		_check("it carries on just the same", _same(loaded.snapshot(), run.snapshot()))
		_check("the egg hatched", loaded.roster.size() == run.roster.size() and loaded.eggs.size() == 1)
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


func check_damaged_save_refused():
	var good: Dictionary = Run.new_game(3).snapshot()
	good[SaveGame.KEY] = SaveGame.VERSION
	_check("a sound save is accepted", SaveGame.valid(good))
	for damage: Callable in [
			func(data: Dictionary) -> void: data.roster[0].genome.slots.head = ["teapot", "beak"],
			func(data: Dictionary) -> void: data.roster[0].erase("forms"),
			func(data: Dictionary) -> void: data.roster[1].job = "juggle",
			func(data: Dictionary) -> void: data.roster = [],
			func(data: Dictionary) -> void: data.selected = 99,
			func(data: Dictionary) -> void: data.damaged = "nowhere",
			func(data: Dictionary) -> void: data.erase("sold"),
			func(data: Dictionary) -> void: data.party = [99],
			func(data: Dictionary) -> void: data.district = 7,
			func(data: Dictionary) -> void: data.eggs = [{"days": 2}]]:
		var data: Dictionary = good.duplicate(true)
		damage.call(data)
		_check("a damaged save is refused", not SaveGame.valid(data), str(data).left(80))
	return verdict()


## Every mix of unusable files, .corrupt leftovers included, gives way to a new
## save, both when dropped at startup and when first met while saving.
func check_bad_saves_never_block():
	var path: String = Expect.scratch_path("save_bad.json")
	var newer: String = JSON.stringify({SaveGame.KEY: SaveGame.VERSION + 1})
	var old: String = JSON.stringify({SaveGame.KEY: 2, "current": {}, "parent_a": {}, "rng": {}})
	for text: String in [old, newer, "not json at all", ""]:
		for suffixes: Array in [[""], ["", ".corrupt"], [".bak"], ["", ".bak", ".corrupt", ".tmp", ".previous"]]:
			for at_startup: bool in [true, false]:
				var what: String = "%s in %s, startup %s" % [text.left(24), suffixes, at_startup]
				AtomicFile.remove_all(path)
				SaveGame.use_path(path)
				for suffix: String in suffixes:
					FileAccess.open(path + suffix, FileAccess.WRITE).store_string(text)
				if at_startup:
					SaveGame.drop_unusable()
					_check("Continue is not offered: " + what, not SaveGame.exists())
				else:
					_check("it does not load: " + what, SaveGame.load_run() == null)
				SaveGame.start_over()
				_check("a new game saves: " + what, SaveGame.save_run(Run.new_game(5)), SaveGame.last_error())
				_check("saves again: " + what, SaveGame.save_run(Run.new_game(6)), SaveGame.last_error())
				_check("and loads: " + what, SaveGame.load_run() != null, SaveGame.last_error())
	# A damaged file must not cost the good backup beside it.
	FileAccess.open(path, FileAccess.WRITE).store_string("broken")
	SaveGame.drop_unusable()
	_check("a good backup survives", SaveGame.load_run() != null, SaveGame.last_error())
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


## Fractions may move in their 16th digit on the way through JSON text.
func _same(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		return a.size() == b.size() and a.keys().all(func(key: Variant) -> bool: return b.has(key) and _same(a[key], b[key]))
	if a is Array and b is Array:
		return a.size() == b.size() and range(a.size()).all(func(i: int) -> bool: return _same(a[i], b[i]))
	if a is float or b is float:
		return absf(a - b) < 1e-9
	return a == b
