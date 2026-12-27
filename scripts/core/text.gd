extends RefCounted
## Player-facing text from data/text*.json through the toolkit's TextCatalog.
## An unknown key shows itself on screen and the data check reports it.
## `{key:<action>}` in a label shows the key bound to that action now, so a
## rebinding never leaves a hint naming the wrong key.
const Genes = preload("res://scripts/rules/genes.gd")
const TextCatalog = preload("res://addons/hatchery/core/text_catalog.gd")
const KeyBindings = preload("res://addons/hatchery/input/key_bindings.gd")

const FILES: Array[String] = ["res://data/text_ui.json"]

static var catalog: TextCatalog = TextCatalog.new(FILES)


static func has(key: String) -> bool:
	return catalog.has(key)


static func label(key: String) -> String:
	return KeyBindings.fill_hints(catalog.label(key))


static func format(key: String, args: Dictionary) -> String:
	return KeyBindings.fill_hints(catalog.format(key, args))


static func counted(key: String, args: Dictionary, unit: String = "count") -> String:
	return format(key + "_one" if args[unit] == 1 else key, args)


static func infusion(bath: Dictionary) -> String:
	return counted("facility_time", {"element": Genes.element(bath.element).name, "days": int(bath.days)}, "days")


static func due(days: int) -> String:
	if days <= 0:
		return label("today")
	if days == 1:
		return label("tomorrow")
	return format("due_in", {"days": days})


static func raid_warning(days: int) -> String:
	return label("raid_tonight") if days <= 0 else format("raid_soon", {"when": due(days)})


static func boss_warning(name: String, days: int) -> String:
	return format("boss_tonight", {"name": name}) if days <= 0 else format("boss_soon", {"name": name, "when": due(days)})


## Missing or malformed catalog files and keys defined twice.
static func problems() -> Array[String]:
	return catalog.problems()
