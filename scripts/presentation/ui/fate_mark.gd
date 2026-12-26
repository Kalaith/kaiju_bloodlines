extends Control
## A small drawn sign for what became of someone or something in the book, so that
## it never depends on a colour alone. Drawn from shapes, so no image files.
const Style = preload("res://scripts/presentation/ui/style.gd")

## What each way of leaving the paddock looks like; living there has no sign.
const OF: Dictionary = {"fallen": "died", "lost": "died", "retired": "left", "exiled": "left", "wild": "left", "away": "left", "meadow": "meadow"}

## "died", "left", "meadow", "egg", "few", "found" or "unknown"
var kind: String


static func of(what: String, big: float = 20.0) -> Control:
	var it: Control = load("res://scripts/presentation/ui/fate_mark.gd").new()
	it.kind = what
	it.custom_minimum_size = Vector2.ONE * big
	it.size = it.custom_minimum_size
	it.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return it


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * custom_minimum_size.x / 20.0)
	var pale: Color = Style.palette.text
	var dim: Color = Style.palette.muted
	match kind:
		"died":
			# A headstone.
			draw_circle(Vector2(10, 8), 6.0, dim, true, -1, true)
			draw_rect(Rect2(4, 8, 12, 10), dim)
			draw_line(Vector2(10, 5), Vector2(10, 14), Style.palette.panel, 2.0)
			draw_line(Vector2(7, 8), Vector2(13, 8), Style.palette.panel, 2.0)
		"left":
			# An arrow out of a gate.
			draw_polyline(PackedVector2Array([Vector2(9, 3), Vector2(3, 3), Vector2(3, 17), Vector2(9, 17)]), dim, 2.2, true)
			draw_line(Vector2(7, 10), Vector2(17, 10), dim, 2.2, true)
			draw_polyline(PackedVector2Array([Vector2(13, 6), Vector2(17, 10), Vector2(13, 14)]), dim, 2.2, true)
		"meadow":
			for i in range(5):
				draw_circle(Vector2(10, 10) + Vector2.UP.rotated(i * TAU / 5.0) * 5.0, 3.4, pale, true, -1, true)
			draw_circle(Vector2(10, 10), 3.0, Style.palette.accent, true, -1, true)
		"egg":
			var shell: PackedVector2Array = []
			for i in range(24):
				var way := Vector2.UP.rotated(i * TAU / 24.0)
				shell.append(Vector2(10, 11) + Vector2(way.x * 6.0, way.y * (9.0 if way.y < 0.0 else 7.0)))
			draw_colored_polygon(shell, pale)
		"few":
			draw_polyline(PackedVector2Array([Vector2(10, 2), Vector2(18, 17), Vector2(2, 17), Vector2(10, 2)]), Style.palette.warn, 2.0, true)
			draw_line(Vector2(10, 7), Vector2(10, 12), Style.palette.warn, 2.2)
			draw_circle(Vector2(10, 14.6), 1.3, Style.palette.warn)
		"found":
			draw_polyline(PackedVector2Array([Vector2(3, 11), Vector2(8, 16), Vector2(17, 4)]), Style.palette.good, 3.0, true)
		"unknown":
			draw_arc(Vector2(10, 10), 5.0, 0.0, TAU, 20, dim, 1.8, true)
