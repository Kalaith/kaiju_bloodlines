extends RefCounted
## The one save file, through the toolkit's JsonSave: validated before and
## after writing, staged, the previous file kept as .bak.
##
## A save this version cannot use is deleted, never kept and never reported:
## the player just starts a new game. When the snapshot changes shape, raise
## VERSION; there are no migrations.
const JsonSave = preload("res://addons/hatchery/storage/json_save.gd")
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const Run = preload("res://scripts/rules/run.gd")

const PATH: String = "user://save.json"
const VERSION: int = 17
const KEY: String = "schema_version"

## Checks and captures set this false: nothing is read or written.
static var enabled: bool = true
static var _store: JsonSave = null
static var _path: String = PATH


## Points the store at another file (checks use a scratch file). Without an
## argument it goes back to the real one.
static func use_path(path: String = PATH) -> void:
	_path = path
	_store = null


static func store() -> JsonSave:
	if _store == null:
		_store = JsonSave.new(_path, VERSION, valid)
		_store.schema_key = KEY
		_store.noun = "the saved game"
	_store.enabled = enabled
	return _store


static func exists() -> bool:
	return enabled and store().exists()


## The saved run, or null when there is none or it cannot be used (then
## `last_error` says why, if anything went wrong).
static func load_run() -> RefCounted:
	var data: Dictionary = store().load_data()
	if data.is_empty():
		return null
	return Run.from_snapshot(JsonIO.whole_numbers(data))


## Deletes every save file this version cannot use. Good ones stay.
static func drop_unusable() -> void:
	if not enabled:
		return
	for suffix: String in ["", AtomicFile.BAK]:
		if FileAccess.file_exists(_path + suffix) and not store().accepts(JsonIO.read(_path + suffix)):
			DirAccess.remove_absolute(_path + suffix)
	for suffix: String in [AtomicFile.CORRUPT, AtomicFile.TMP]:
		if FileAccess.file_exists(_path + suffix):
			DirAccess.remove_absolute(_path + suffix)
	# A fresh store forgets that it was guarding a bad file.
	_store = null


## True when the run was written. A bad file in the way is deleted and the
## save tried again; after that `last_error` says why, for the log.
static func save_run(run: RefCounted) -> bool:
	var data: Dictionary = run.snapshot()
	data[KEY] = VERSION
	if store().save_data(data):
		return true
	drop_unusable()
	return store().save_data(data)


static func last_error() -> String:
	return store().last_error


## Before a new game replaces the save, the old one is kept as .previous.
static func start_over() -> bool:
	return store().keep_previous()


static func valid(data: Dictionary) -> bool:
	return Run.problems(JsonIO.whole_numbers(data)).is_empty()

