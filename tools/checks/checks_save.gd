extends "res://addons/hatchery/testing/check_module.gd"
## The lab is deterministic and survives the save, and damaged kaiju are
## refused rather than loaded.
const Expect = preload("res://addons/hatchery/testing/expect.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const Run = preload("res://scripts/rules/run.gd")


func check_same_seed_same_bloodline():
	return Expect.deterministic(func(seed_value: int) -> Variant:
		var run: RefCounted = Run.new_game(seed_value)
		for i in range(12):
			run.breed()
			run.parent_a = run.current
		return run.snapshot(), 7, "12 generations from seed 7")


func check_save_round_trip():
	var path: String = Expect.scratch_path("save_round_trip.json")
	AtomicFile.remove_all(path)
	SaveGame.use_path(path)
	var run: RefCounted = Run.new_game(11)
	run.breed()
	run.current.raised.power = 0.4
	run.parent_b = run.current
	_check("the lab saves", SaveGame.save_run(run), SaveGame.last_error())
	var loaded: RefCounted = SaveGame.load_run()
	_check("the lab loads", loaded != null, SaveGame.last_error())
	if loaded != null:
		_check("a parent on the stage is still one kaiju", loaded.current == loaded.parent_b)
		_check("training is kept", is_equal_approx(loaded.current.raised.power, 0.4))
		_check("genes are kept", loaded.current.genome.slots == run.current.genome.slots)
		_check("it breeds the same child next", loaded.breed().genome.slots == run.breed().genome.slots)
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


func check_damaged_save_refused():
	var data: Dictionary = Run.new_game(3).snapshot()
	data[SaveGame.KEY] = SaveGame.VERSION
	_check("a sound save is accepted", SaveGame.valid(data))
	var old: Dictionary = data.duplicate(true)
	old.current.erase("forms")
	old.current["evolved"] = true
	_check("a save from before forms is refused", not SaveGame.valid(old))
	data.current.genome.slots.head = ["teapot", "beak"]
	_check("an unknown part is refused", not SaveGame.valid(data))
	data.erase("current")
	_check("a missing kaiju is refused", not SaveGame.valid(data))
	return verdict()


## An old save is dropped, not fatal: it does not load, and a new game can
## still take its place.
func check_old_save_is_dropped():
	var path: String = Expect.scratch_path("save_old.json")
	AtomicFile.remove_all(path)
	SaveGame.use_path(path)
	var old: Dictionary = Run.new_game(3).snapshot()
	old.current.erase("forms")
	old.current["evolved"] = true
	old[SaveGame.KEY] = 1
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	_check("it does not load", SaveGame.load_run() == null)
	_check("a new game can start over it", not SaveGame.exists() or SaveGame.start_over(), SaveGame.last_error())
	_check("and saves", SaveGame.save_run(Run.new_game(5)), SaveGame.last_error())
	_check("and loads", SaveGame.load_run() != null, SaveGame.last_error())
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()
