extends RefCounted
## The game's look: one toolkit Palette and the UiKit's builders over it.
## Change the colours, sizes and fonts here; screens build their controls
## with `Style.ui` and never set colours of their own. `apply` makes the
## kit's theme the default for every control.
##
## There is one layout: 1920x1080. project.godot scales it uniformly to any
## window (`canvas_items`, aspect `keep`), with bars where the window is not
## 16:9, so every screen is laid out and captured at that one size.
const Palette = preload("res://addons/hatchery/ui/palette.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const UiKit = preload("res://addons/hatchery/ui/ui_kit.gd")
const BOLD = preload("res://assets/fonts/barlow/Barlow-Bold.ttf")

static var palette: Palette = _palette()
static var ui: UiKit = UiKit.new(palette)
static var _applied: bool = false


static func _palette() -> Palette:
	var result := Palette.new()
	# Harbour shadows and the warm light on the guardian's scales.
	result.background = Color("071421")
	result.panel = Color("0d2333")
	result.panel_light = Color("163647")
	result.line = Color("477782")
	result.text = Color("fff3da")
	result.muted = Color("b2ced2")
	result.accent = Color("ffbd58")
	result.good = Color("65e2bf")
	result.warn = Color("ff9f64")
	result.bad = Color("ff8079")
	result.shadow = Color("03111fcc")
	result.button_fill = Color("123747")
	result.button_primary = Color("145968")
	result.button_pressed = Color("216775")
	result.button_disabled = Color("102532")
	result.radius = 12
	result.panel_radius = 16
	result.body_font = preload("res://assets/fonts/barlow/Barlow-Medium.ttf")
	result.utility_font = result.body_font
	result.display_font = preload("res://assets/fonts/bangers/Bangers-Regular.ttf")
	result.body_size = 24
	result.heading_size = 64
	result.control_height = 56
	return result


## Once per launch, from the first screen.
static func apply(_node: Node) -> void:
	if _applied:
		return
	_applied = true
	var theme: Theme = ui.theme()
	theme.set_font("font", "Button", BOLD)
	theme.set_font("font", "TabBar", BOLD)
	theme.set_font("normal_font", "RichTextLabel", palette.body_font)
	theme.set_font("bold_font", "RichTextLabel", BOLD)
	ThemeDB.get_default_theme().merge_with(theme)


## A label over the 3D picture, outlined so it reads on anything.
static func shadowed(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color(palette.background, 0.85))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## A share as words: 0.04 is "4%".
static func percent(share: float) -> String:
	return short(share * 100.0) + "%"


## A number that may be of any size, in few characters: 950, 12.3K, 4.5M, then
## 1.2e15 and on.
static func short(number: float) -> String:
	if absf(number) < 10000.0:
		return str(roundi(number))
	for step: Array in [[1e12, "T"], [1e9, "B"], [1e6, "M"], [1e3, "K"]]:
		if number >= step[0] and number < 1e15:
			return "%.1f%s" % [number / step[0], step[1]]
	var power: int = floori(log(number) / log(10.0))
	return "%.1fe%d" % [number / pow(10.0, power), power]


## Its gifts by name, each once: "Fury x2, Dread".
static func gifts(kaiju: RefCounted) -> String:
	var names: Array[String] = []
	for id: String in Realm.data().gifts:
		var count: int = kaiju.gifts.count(id)
		if count > 0:
			names.append(Realm.data().gifts[id].name + ("" if count == 1 else " x%d" % count))
	return ", ".join(names)


## Only names shared by multiple residents need a visible ID. Never rename a genome.
static func resident(one: RefCounted, peers: Array) -> String:
	for other: RefCounted in peers:
		if one.id != other.id and one.genome.name == other.genome.name:
			return numbered(one.id, one.genome.name)
	return one.genome.name


static func numbered(id: int, full: String) -> String:
	return "#%d %s" % [id, full]


## Keep the ID and both ends of a long name. Measure with the game's own font.
static func compact(full: String, size: int, width: float) -> String:
	var font: Font = ThemeDB.get_default_theme().get_font("font", "Label")
	var result: String = full
	var keep: int = full.length()
	while keep > 0 and font.get_string_size(result, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		keep -= 1
		var tail: int = mini(3, floori(keep / 3.0))
		result = full.left(keep - tail) + "…" + full.right(tail)
	return result
