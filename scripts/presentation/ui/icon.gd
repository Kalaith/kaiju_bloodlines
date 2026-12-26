extends Control
## A small drawn sign for an element, a stat or a power, in its own colour. Its
## name shows when the pointer rests on it. Drawn from shapes, so no image files.
const Genes = preload("res://scripts/rules/genes.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const STAT_COLOURS: Dictionary = {"power": Color("ff8a65"), "guard": Color("8fb4d9"), "reflex": Color("f2d45c"), "endurance": Color("e77b9b")}

var id: String
var colour: Color


## A compound's sign is both its elements'.
static func of(what: String, size_of: float = 24.0, tint: Variant = null) -> Control:
	if Genes.data().compounds.has(what):
		var both := HBoxContainer.new()
		both.add_theme_constant_override("separation", 0)
		both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		both.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for part: String in Genes.makeup(what):
			both.add_child(of(part, size_of, tint))
			both.get_child(-1).tooltip_text = Genes.element(what).name
		return both
	var it: Control = load("res://scripts/presentation/ui/icon.gd").new()
	it.id = what
	it.custom_minimum_size = Vector2.ONE * size_of
	it.size = it.custom_minimum_size
	it.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	it.mouse_filter = Control.MOUSE_FILTER_PASS
	it.colour = tint if tint != null else _own_colour(what)
	it.tooltip_text = _title(what)
	return it


## At the left end of a button, or in its top left corner when its text has
## several lines that need the width.
static func onto(button: Button, what: String, size_of: float = 24.0, tint: Variant = null, corner: bool = false) -> Button:
	var sign: Control = of(what, size_of, tint)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in sign.get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(sign)
	sign.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	sign.offset_left = 10.0
	sign.offset_right = 10.0 + size_of
	sign.offset_top = -size_of * 0.5
	sign.offset_bottom = size_of * 0.5
	if corner:
		sign.set_anchors_preset(Control.PRESET_TOP_LEFT)
		sign.position = Vector2(10, 10)
	return button


static func _own_colour(what: String) -> Color:
	if Genes.data().elements.has(what):
		return Color(Genes.element(what).glow).lerp(Color.WHITE, 0.15)
	return STAT_COLOURS.get(what, Color("e8c170"))


static func _title(what: String) -> String:
	if Genes.data().elements.has(what):
		return Genes.element(what).name
	if Genes.data().stats.has(what):
		return Genes.data().stats[what]
	return Powers.data().powers[what].name if Powers.is_power(what) else ""


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size)
	match id:
		"assigned":
			_line([0.1, 0.52, 0.39, 0.81, 0.92, 0.16], 0.15)
		"fire":
			_shape([0.5, 0.02, 0.62, 0.3, 0.76, 0.24, 0.9, 0.62, 0.78, 0.9, 0.5, 1.0, 0.22, 0.9, 0.1, 0.62, 0.24, 0.36, 0.36, 0.46])
			_shape([0.5, 0.5, 0.66, 0.74, 0.5, 0.94, 0.34, 0.74], colour.darkened(0.5))
		"water":
			_shape([0.5, 0.02, 0.72, 0.36, 0.84, 0.64, 0.74, 0.88, 0.5, 0.98, 0.26, 0.88, 0.16, 0.64, 0.28, 0.36])
			_line([0.32, 0.66, 0.38, 0.8, 0.5, 0.86], 0.07, Color.WHITE)
		"electric":
			_shape([0.6, 0.0, 0.18, 0.56, 0.46, 0.56, 0.34, 1.0, 0.84, 0.4, 0.54, 0.4])
		"nature":
			_shape([0.94, 0.06, 0.9, 0.5, 0.66, 0.84, 0.24, 0.84, 0.12, 0.6, 0.24, 0.3, 0.56, 0.12])
			_line([0.04, 0.98, 0.4, 0.62, 0.76, 0.24], 0.08, colour.darkened(0.55))
		"ice":
			for i in range(3):
				var way: Vector2 = Vector2.UP.rotated(PI * i / 3.0) * 0.48
				_line([0.5 - way.x, 0.5 - way.y, 0.5 + way.x, 0.5 + way.y], 0.09)
				for end: float in [-1.0, 1.0]:
					var at: Vector2 = Vector2(0.5, 0.5) + way * 0.62 * end
					for turn: float in [-0.9, 0.9]:
						var twig: Vector2 = at + (way * end * 0.45).rotated(turn)
						_line([at.x, at.y, twig.x, twig.y], 0.07)
		"void":
			draw_circle(Vector2(0.5, 0.5), 0.46, colour)
			draw_circle(Vector2(0.62, 0.42), 0.34, Color(0.07, 0.05, 0.1))
			draw_circle(Vector2(0.7, 0.36), 0.07, Color.WHITE)
		"poison":
			draw_circle(Vector2(0.5, 0.42), 0.38, colour)
			_shape([0.3, 0.68, 0.7, 0.68, 0.66, 0.98, 0.34, 0.98])
			for x: float in [0.35, 0.65]:
				draw_circle(Vector2(x, 0.44), 0.11, Color(0.08, 0.06, 0.1))
			_line([0.5, 0.8, 0.5, 0.98], 0.06, Color(0.08, 0.06, 0.1))
		"power":
			_line([0.16, 0.5, 0.84, 0.5], 0.13)
			for x: float in [0.1, 0.68]:
				_shape([x, 0.18, x + 0.22, 0.18, x + 0.22, 0.82, x, 0.82])
		"guard":
			_shape([0.5, 0.02, 0.9, 0.16, 0.86, 0.6, 0.5, 0.98, 0.14, 0.6, 0.1, 0.16])
			_line([0.5, 0.2, 0.5, 0.78], 0.08, colour.darkened(0.5))
		"reflex":
			for x: float in [0.08, 0.48]:
				_line([x, 0.12, x + 0.4, 0.5, x, 0.88], 0.16)
		"endurance":
			_shape([0.5, 0.3, 0.64, 0.1, 0.86, 0.1, 0.98, 0.32, 0.88, 0.58, 0.5, 0.96, 0.12, 0.58, 0.02, 0.32, 0.14, 0.1, 0.36, 0.1])
		"breath":
			_shape([0.02, 0.4, 0.3, 0.5, 0.02, 0.6])
			for i in range(3):
				draw_arc(Vector2(0.04, 0.5), 0.45 + 0.23 * i, -0.62, 0.62, 12, colour, 0.12)
		"wave":
			for y: float in [0.3, 0.7]:
				_line([0.0, y, 0.16, y - 0.16, 0.33, y, 0.5, y + 0.16, 0.67, y, 0.84, y - 0.16, 1.0, y], 0.13)
		"bolt":
			_shape([0.36, 0.0, 0.06, 0.52, 0.26, 0.52, 0.16, 0.94, 0.54, 0.38, 0.34, 0.38])
			_shape([0.82, 0.14, 0.56, 0.6, 0.72, 0.6, 0.62, 1.0, 0.98, 0.48, 0.78, 0.48])
		"roots":
			_line([0.5, 0.0, 0.5, 0.45], 0.15)
			for way: Array in [[0.5, 0.4, 0.2, 0.62, 0.08, 0.98], [0.5, 0.4, 0.42, 0.7, 0.38, 1.0], [0.5, 0.4, 0.68, 0.66, 0.66, 1.0], [0.5, 0.4, 0.84, 0.56, 0.96, 0.92]]:
				_line(way, 0.1)
		"armour":
			_shape([0.5, 0.0, 0.93, 0.25, 0.93, 0.75, 0.5, 1.0, 0.07, 0.75, 0.07, 0.25])
			_line([0.07, 0.25, 0.5, 0.5, 0.93, 0.25], 0.08, colour.darkened(0.5))
			_line([0.5, 0.5, 0.5, 1.0], 0.08, colour.darkened(0.5))
		"pull":
			draw_circle(Vector2(0.5, 0.5), 0.12, colour)
			for i in range(4):
				var way: Vector2 = Vector2.RIGHT.rotated(TAU * i / 4.0 + 0.4)
				var side: Vector2 = way.orthogonal() * 0.13
				var tip: Vector2 = Vector2(0.5, 0.5) + way * 0.2
				var tail: Vector2 = Vector2(0.5, 0.5) + way * 0.42
				_shape([tip.x, tip.y, tail.x + side.x, tail.y + side.y, tail.x - side.x, tail.y - side.y])
		"spit":
			_shape([0.02, 0.76, 0.3, 0.36, 0.5, 0.34, 0.6, 0.5, 0.5, 0.68])
			draw_circle(Vector2(0.72, 0.3), 0.12, colour)
			draw_circle(Vector2(0.86, 0.6), 0.1, colour)
			draw_circle(Vector2(0.94, 0.14), 0.06, colour)
		"idle":
			# Waiting to be told what to do.
			for pass_of: Array in [[0.17, Color(0.05, 0.04, 0.08, 0.85)], [0.11, colour]]:
				for x: float in [0.16, 0.5, 0.84]:
					draw_circle(Vector2(x, 0.55), pass_of[0], pass_of[1])
		"asleep":
			# Two sleepy letters.
			for pass_of: Array in [[0.3, Color(0.05, 0.04, 0.08, 0.85)], [0.12, colour]]:
				for z: Array in [[0.02, 0.44, 0.5], [0.58, 0.06, 0.36]]:
					_line([z[0], z[1], z[0] + z[2] * 0.8, z[1], z[0], z[1] + z[2], z[0] + z[2] * 0.8, z[1] + z[2]], pass_of[0], pass_of[1])


static func _points(flat: Array) -> PackedVector2Array:
	var found: PackedVector2Array = []
	for i in range(0, flat.size(), 2):
		found.append(Vector2(flat[i], flat[i + 1]))
	return found


func _shape(flat: Array, own: Variant = null) -> void:
	draw_colored_polygon(_points(flat), colour if own == null else own)


func _line(flat: Array, wide: float, own: Variant = null) -> void:
	draw_polyline(_points(flat), colour if own == null else own, wide)
