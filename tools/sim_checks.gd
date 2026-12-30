extends "res://addons/hatchery/testing/check_runner.gd"
## Headless scenario checks for the data and rules code (kept out of the export).
## Run: godot --headless --path . --script res://tools/sim_checks.gd [-- --only=<text>]
## Check methods stay untyped: a runtime error then returns null and fails.


func modules() -> Array[String]:
	return [
		"res://tools/checks/checks_assistant.gd",
		"res://tools/checks/checks_data.gd",
		"res://tools/checks/checks_drops.gd",
		"res://tools/checks/checks_save.gd",
		"res://tools/checks/checks_kaiju.gd",
		"res://tools/checks/checks_mouths.gd",
		"res://tools/checks/checks_raising.gd",
		"res://tools/checks/checks_essence.gd",
		"res://tools/checks/checks_fights.gd",
		"res://tools/checks/checks_raids.gd",
		"res://tools/checks/checks_city_hall.gd",
		"res://tools/checks/checks_favourites.gd",
		"res://tools/checks/checks_bosses.gd",
		"res://tools/checks/checks_wilds.gd",
		"res://tools/checks/checks_regions.gd",
		"res://tools/checks/checks_realms.gd",
		"res://tools/checks/checks_knowledge.gd",
		"res://tools/checks/checks_book.gd",
		"res://tools/checks/checks_memory.gd",
		"res://tools/checks/checks_inheritance.gd",
		"res://tools/checks/checks_g5a.gd",
		"res://tools/checks/checks_variations.gd",
		"res://tools/checks/checks_growth.gd",
		"res://tools/checks/checks_lifestyles.gd",
		"res://tools/checks/checks_changes.gd",
		"res://tools/checks/checks_sound.gd",
		"res://tools/checks/checks_champions.gd",
		"res://tools/checks/checks_mood.gd",
		"res://tools/checks/checks_legends.gd",
		"res://tools/checks/checks_life.gd",
		"res://tools/checks/checks_meadow.gd",
		"res://tools/checks/checks_parts.gd",
		"res://tools/checks/checks_powers.gd",
		"res://tools/checks/checks_standards.gd",
	]
