extends Button
## Pip is a little lab drone with a pair of kaiju horns and a luminous visor.
const Style = preload("res://scripts/presentation/ui/style.gd")
var mood: String = "calm"
## Whether it glances over at the paddock.
var looks: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(78, 72)
	flat = true
	focus_mode = Control.FOCUS_ALL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_stylebox_override("focus", Style.ui.button_box("focus", false))


func _draw() -> void:
	var p: RefCounted = Style.palette
	var glow: Color = p.good
	if mood == "worried":
		glow = p.bad
	elif mood == "happy":
		glow = p.accent
	draw_set_transform(size * 0.5)
	draw_circle(Vector2.ZERO, 34, Color(glow, 0.23 if is_hovered() else 0.1))
	draw_line(Vector2(0, -13), Vector2(6, -27), p.text, 3, true)
	draw_circle(Vector2(6, -27), 4, glow, true, -1, true)
	for side: int in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([Vector2(side * 29, -23), Vector2(side * 26, -2), Vector2(side * 10, -12)]), p.accent)
		draw_circle(Vector2(side * 26, 6), 7, p.line, true, -1, true)
		draw_circle(Vector2(side * 26, 6), 4, glow, true, -1, true)
	draw_style_box(Style.ui.box(p.text, p.line, 16, 0), Rect2(-26, -16, 52, 42))
	draw_style_box(Style.ui.box(p.background, p.panel_light, 12, 0), Rect2(-22, -10, 44, 30))
	for side: int in [-1, 1]:
		var eye := Vector2(side * 10, 3) + (Vector2(6, 4) if looks else Vector2.ZERO)
		if mood == "happy":
			draw_arc(eye + Vector2.DOWN * 3, 5, PI, TAU, 16, glow, 3, true)
		else:
			draw_line(eye + Vector2.UP * 3, eye + Vector2.DOWN * 4, glow, 5, true)
			if mood == "worried":
				draw_line(eye + Vector2(-side * 4, -10), eye + Vector2(side * 5, -6), glow, 2, true)
	var start: float = PI if mood == "worried" else 0.0
	draw_arc(Vector2(0, 13 if mood == "worried" else 9), 4, start, start + PI, 16, glow, 2, true)
