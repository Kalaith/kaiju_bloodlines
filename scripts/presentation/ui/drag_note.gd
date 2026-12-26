extends Label
## One note follows the pointer. On rejection it stays briefly at the drop
## point, with the unchanged assignment, until the next interaction.
const Style = preload("res://scripts/presentation/ui/style.gd")
const Text = preload("res://scripts/core/text.gd")
var _remaining: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 22)
	add_theme_stylebox_override("normal", Style.ui.panel_box(0.95, 10))
	hide()


func carry(at: Vector2, who: String, reason: String, blocked: bool) -> void:
	_remaining = 0.0
	var message: String = who if reason.is_empty() else who + "\n" + reason
	_show_at(at, message, Style.palette.bad if blocked else Style.palette.accent)


func rejected(at: Vector2, reason: String, who: String, job: String) -> void:
	_remaining = 2.8
	_show_at(at, reason + "\n" + Text.format("drop_unchanged", {"name": who, "job": job}), Style.palette.warn)


func _show_at(at: Vector2, message: String, colour: Color) -> void:
	text = message
	add_theme_color_override("font_color", colour)
	reset_size()
	var x: float = clampf(at.x - size.x * 0.5, 12, 1908 - size.x)
	var y: float = at.y - size.y - 26
	position = Vector2(x, at.y + 34 if y < 12 else y).round()
	show()


func _input(event: InputEvent) -> void:
	if _remaining > 0 and event.is_pressed():
		_remaining = 0.0
		hide()


func _process(delta: float) -> void:
	if _remaining > 0:
		_remaining -= delta
		if _remaining <= 0:
			hide()
