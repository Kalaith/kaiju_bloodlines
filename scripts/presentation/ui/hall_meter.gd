extends VBoxContainer
## City Confidence as City Hall sees it: how much of the hundred is earned, what
## that is worth now and what comes next. The rewards are marked on the bar.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const CityHall = preload("res://scripts/rules/city_hall.gd")

const SMALL: int = 20

var confidence: int = 0


func _init(value: int, wide: float) -> void:
	confidence = value
	custom_minimum_size.x = wide
	add_theme_constant_override("separation", 4)
	var row: HBoxContainer = Style.ui.hbox(12)
	add_child(row)
	row.add_child(Style.ui.label(Text.label("hall_title"), SMALL, Style.palette.text))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(120, 22)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_draw_bar.bind(bar))
	row.add_child(bar)
	row.add_child(Style.ui.label(Text.format("hall_value", {"value": confidence, "most": int(CityHall.data().most)}), SMALL, colour_of(confidence)))
	var words: Label = Style.ui.wrapped(" ".join(benefits(confidence)), SMALL, Style.palette.muted)
	words.custom_minimum_size.x = wide
	add_child(words)


static func colour_of(value: int) -> Color:
	if CityHall.has_premium(value):
		return Style.palette.good
	return Style.palette.text if value >= int(CityHall.data().start) / 2 else Style.palette.warn


func _draw_bar(bar: Control) -> void:
	var most: float = float(CityHall.data().most)
	var whole := Rect2(Vector2(0, 5), Vector2(bar.size.x, 12))
	bar.draw_rect(whole, Style.palette.background)
	bar.draw_rect(Rect2(whole.position, Vector2(whole.size.x * confidence / most, 12)), colour_of(confidence))
	bar.draw_rect(whole, Style.palette.line, false, 1.5)
	for from: int in [int(CityHall.data().premium.from), int(CityHall.data().bonus.from)]:
		var x: float = whole.size.x * from / most
		bar.draw_line(Vector2(x, 0), Vector2(x, 22), Style.palette.accent if confidence >= from else Style.palette.muted, 3.0)


## What it brings now, and what the next reward asks for.
static func benefits(value: int) -> Array[String]:
	var words: Dictionary = {"from": int(CityHall.data().bonus.from), "share": Style.percent(float(CityHall.data().bonus.pay) - 1.0), "premium": Style.percent(float(CityHall.data().premium.pay) - 1.0)}
	var lines: Array[String] = []
	if CityHall.has_bonus(value):
		lines.append(Text.format("hall_all", words))
	elif CityHall.has_premium(value):
		lines.append(Text.format("hall_premium", words))
		lines.append(Text.format("hall_next_bonus", words))
	else:
		words.from = int(CityHall.data().premium.from)
		lines.append(Text.format("hall_next_premium", words))
	return lines


## Last night's change with its reasons in one line, or "" without one.
static func night_line(report: Dictionary) -> String:
	if report.is_empty():
		return ""
	var why: Array = report.changes.map(func(one: Dictionary) -> String: return Text.format("hall_" + one.why, {"by": ("+%d" if one.by > 0 else "−%d") % absi(one.by)}))
	return Text.format("hall_night", {"before": report.before, "after": report.after, "why": ", ".join(why)})
