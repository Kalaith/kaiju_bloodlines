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
	run.roster[1].job = "search"
	for i in range(12):
		run.next_day()
	for kaiju: RefCounted in run.roster:
		kaiju.fatigue = 0
	run.breed(run.roster[0], run.roster[1])
	return run


func check_same_seed_same_game():
	return Expect.deterministic(func(seed_value: int) -> Variant: return _played(seed_value).snapshot(), 7, "12 days from seed 7")


func check_save_round_trip():
	var path: String = Expect.scratch_path("save_round_trip.json")
	AtomicFile.remove_all(path)
	SaveGame.use_path(path)
	var run: RefCounted = _played(11)
	_check("an egg is waiting", run.eggs.size() == 1)
	_check("the game saves", SaveGame.save_run(run), SaveGame.last_error())
	var loaded: RefCounted = SaveGame.load_run()
	_check("the game loads", loaded != null, SaveGame.last_error())
	if loaded != null:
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
			func(data: Dictionary) -> void: data.eggs = [{"days": 2}]]:
		var data: Dictionary = good.duplicate(true)
		damage.call(data)
		_check("a damaged save is refused", not SaveGame.valid(data), str(data).left(80))
	return verdict()


## An old save is dropped, not fatal: it does not load, and a new game can
## still take its place.
func check_old_save_is_dropped():
	var path: String = Expect.scratch_path("save_old.json")
	AtomicFile.remove_all(path)
	SaveGame.use_path(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({SaveGame.KEY: 2, "current": {}, "parent_a": {}, "rng": {}}))
	file.close()
	_check("it does not load", SaveGame.load_run() == null)
	_check("a new game can start over it", not SaveGame.exists() or SaveGame.start_over(), SaveGame.last_error())
	_check("and saves", SaveGame.save_run(Run.new_game(5)), SaveGame.last_error())
	_check("and loads", SaveGame.load_run() != null, SaveGame.last_error())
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
