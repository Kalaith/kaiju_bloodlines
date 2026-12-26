extends "res://addons/hatchery/testing/check_module.gd"
## The game's data loads clean: the same validation the title runs before it
## lets anyone play.
const Text = preload("res://scripts/core/text.gd")
const Main = preload("res://scripts/presentation/main.gd")


func check_data_validates():
	var errors: Array[String] = Main.validate_data()
	_check("no data errors", errors.is_empty(), "\n".join(errors))
	return verdict()


## A key written twice in one file silently takes the last text.
func check_no_text_is_written_twice():
	var finder := RegEx.create_from_string("(?m)^\\s*\"([a-z0-9_]+)\":")
	for path: String in Text.FILES:
		var seen: Dictionary = {}
		for found: RegExMatch in finder.search_all(FileAccess.get_file_as_string(path)):
			_check(found.get_string(1) + " is there once", not seen.has(found.get_string(1)))
			seen[found.get_string(1)] = true
		_check("some were read", seen.size() > 100)
	return verdict()


func check_counts_and_short_timers():
	for n: int in [0, 1, 3]:
		var args: Dictionary = {"name": "Ash", "age": n, "count": n, "days": n, "generation": 2, "species": "Titan", "fate": "Here", "when": Text.due(n), "won": 0}
		var duration: String = "%d day" % n if n == 1 else "%d days" % n
		for key: String in ["play_subtitle", "book_life", "book_trained", "book_watched", "wilds_text"]:
			var unit: String = "age" if key in ["play_subtitle", "book_life"] else ("days" if key == "wilds_text" else "count")
			var line: String = Text.counted(key, args, unit)
			_check(key, line.contains(duration) and not line.contains("1 days") and not line.contains("{"), line)
		for key: String in ["book_fought", "book_raided", "book_blows", "book_fell", "book_rampaged"]:
			var line: String = Text.counted(key, args)
			_check(key, not line.contains("{") and not line.begins_with("book_"), line)
		var due: String = {0: "today", 1: "tomorrow", 3: "in 3 days"}[n]
		_check("egg", Text.counted("play_eggs", args) == ("%d egg · hatches " % n if n == 1 else "%d eggs · next " % n) + due)
		_check("wilds", Text.format("wilds_away", {"name": "Ash", "when": Text.due(n)}).ends_with("Ash due " + due))
		_check("raid", Text.raid_warning(n) == ("Raid tonight!" if n == 0 else "Raid " + due + "!"))
		if n > 0:
			_check("rest", Text.counted("meadow_rests", args, "days") == ("Ready tomorrow" if n == 1 else "Rests 3 more days"))
	return verdict()
