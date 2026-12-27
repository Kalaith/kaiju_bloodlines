extends "res://scripts/presentation/ui/notice.gd"
## The World Eater is beaten: what this bloodline did to get here. Shown once.
const Campaign = preload("res://scripts/rules/campaign.gd")
const WIDE: float = 860.0
## Names listed before the rest are only counted.
const MOST: int = 8


func _init(owner_screen: Control, source: Control) -> void:
	super(owner_screen, source)
	var run: RefCounted = screen.main.run
	var all: Dictionary = Campaign.summary(run)
	var title: Label = Style.ui.heading(Text.label("end_title"), 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	words(Text.format("end_words", {"day": all.day}), WIDE, 24)
	_row_of("end_houses", _names(all.houses), Text.format("end_houses_of", {"count": all.houses.size(), "all": all.founders}))
	_row_of("end_raised", Text.format("end_generation", {"generation": all.generation}), str(all.raised))
	_row_of("end_bosses", _names(all.bosses), str(all.bosses.size()))
	_row_of("end_legends", _names(all.legends), str(all.legends.size()))
	_row_of("end_fallen", _names(all.fallen), str(all.fallen.size()))
	words(Text.label("end_next"), WIDE, 22, Style.palette.muted)
	offer("end_done", _seen, true)


func _row_of(key: String, more: String, count: String) -> void:
	var row: HBoxContainer = Style.ui.hbox(16)
	body.add_child(row)
	words(Text.label(key), 270, 23, Style.palette.accent, row)
	words(count, 90, 23, Style.palette.good, row)
	words(more, WIDE - 392, 23, Style.palette.text, row)


static func _names(some: Array) -> String:
	if some.is_empty():
		return Text.label("end_none")
	var text: String = ", ".join(some.slice(0, MOST))
	return text if some.size() <= MOST else Text.format("end_more", {"list": text, "count": some.size() - MOST})


func _seen() -> void:
	screen.main.run.cheered = true
	screen.main.save()
	screen._done("next")
