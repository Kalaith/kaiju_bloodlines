extends HBoxContainer
## Along the bottom while a battle is watched: everyone's face, the parts that do
## most for them, and their power, if any, filling up until it is used. The battle
## is already over, so when each power comes is read from its log.
const Style = preload("res://scripts/presentation/ui/style.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")
const FACE: float = 84.0

## One for each fighter: {box, meter, times (when its power is used)}
var _tiles: Array[Dictionary] = []


func fill(fighters: Array, own: int, battle: RefCounted, portraits: Node) -> void:
	add_theme_constant_override("separation", 8)
	# With few there is room for a long name whole.
	var room: float = 190.0 if fighters.size() < 5 else 138.0
	for i in range(fighters.size()):
		var kaiju: RefCounted = fighters[i]
		if i == own:
			var gap := Control.new()
			gap.custom_minimum_size.x = 22
			add_child(gap)
		var row: HBoxContainer = Style.ui.hbox(8)
		row.custom_minimum_size.x = 232
		add_child(row)
		add_face(row, kaiju, portraits)
		var column: VBoxContainer = Style.ui.vbox(4)
		column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(column)
		var full: String = Style.resident(kaiju, fighters.slice(0, own)) if i < own else kaiju.genome.name
		var title: Label = Style.ui.label(Style.compact(full, 20, room), 20, Style.palette.text if i < own else Style.palette.warn)
		title.custom_minimum_size.x = 138.0
		title.tooltip_text = full
		title.mouse_filter = Control.MOUSE_FILTER_PASS
		column.add_child(title)
		var tile: Dictionary = {"box": row, "meter": null, "times": []}
		_tiles.append(tile)
		var parts: Array[String] = Battle.main_parts(kaiju, 2 if kaiju.powers().is_empty() else 1)
		if kaiju.powers().is_empty():
			_name_parts(column, parts)
			continue
		tile.times = battle.log.filter(func(one: Dictionary) -> bool: return one.kind == "power" and one.by == i).map(func(one: Dictionary) -> float: return one.t)
		var power: HBoxContainer = Style.ui.hbox(6)
		column.add_child(power)
		var glow := Color(Icon._own_colour(Powers.Genes.makeup(kaiju.element())[0]))
		power.add_child(Icon.of(kaiju.powers()[0], 24.0, glow))
		tile.meter = Style.ui.meter(0.0, 1.0, 92, glow)
		tile.meter.step = 0.0
		tile.meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		power.add_child(tile.meter)
		_name_parts(column, parts)


static func add_face(row: Container, kaiju: RefCounted, portraits: Node) -> void:
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2.ONE * FACE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	portraits.ask(kaiju, face)


static func _name_parts(column: Container, parts: Array[String]) -> void:
	for part: String in parts:
		column.add_child(Style.ui.label(part, 18, Style.palette.muted))


## `down` says who is out of it.
func show_at(clock: float, down: Array[bool]) -> void:
	for i in range(_tiles.size()):
		var tile: Dictionary = _tiles[i]
		tile.box.modulate = Color(1, 1, 1, 0.35) if down[i] else Color.WHITE
		if tile.meter != null:
			tile.meter.value = 0.0 if down[i] else filled(tile.times, clock)


## How full a power is, given when it is used. After the last time it fills as
## slowly as before, and never quite.
static func filled(times: Array, clock: float) -> float:
	var last: float = 0.0
	var usual: float = 8.0
	for time: float in times:
		if clock < time:
			return clampf((clock - last) / maxf(time - last, 0.01), 0.0, 1.0)
		usual = maxf(time - last, 1.0)
		last = time
	return minf((clock - last) / usual, 0.95)
