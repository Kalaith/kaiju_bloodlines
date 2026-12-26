extends ColorRect
## The player sees the same babies all day, even after leaving or reloading.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")

var screen: Control
var price: int
var _first: Button


func _init(owner_screen: Control) -> void:
	screen = owner_screen
	price = Balance.integer("store.price")
	color = Color(Style.palette.panel, 0.74)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var run: RefCounted = screen.main.run
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel: PanelContainer = Style.ui.panel(0.98, 32)
	center.add_child(panel)
	var box: VBoxContainer = Style.ui.vbox(16)
	panel.add_child(box)
	var heading: HBoxContainer = Style.ui.hbox(20)
	box.add_child(heading)
	heading.add_child(Style.ui.heading(Text.label("store_title"), 44))
	heading.add_child(Style.ui.spacer())
	heading.add_child(Style.ui.label(Text.format("store_funds", {"funds": Style.short(run.funds), "room": run.room()}), 24))
	box.add_child(Style.ui.label(Text.label("store_help"), 22, Style.palette.muted))
	var offers: HBoxContainer = Style.ui.hbox(18)
	box.add_child(offers)
	for slot in range(Balance.integer("store.count")):
		_offer(run, offers, slot)
	var footer: HBoxContainer = Style.ui.hbox(16)
	box.add_child(footer)
	if run.room() == 0 or run.funds < price:
		footer.add_child(Style.ui.label(Text.label("store_full" if run.room() == 0 else "store_short"), 22, Style.palette.warn))
	footer.add_child(Style.ui.spacer())
	var back: Button = Style.ui.button(Text.label("store_close"), screen.close_store)
	footer.add_child(back)
	screen.buttons.store_close = back
	(back if _first == null else _first).grab_focus()


func _offer(run: RefCounted, offers: HBoxContainer, slot: int) -> void:
	var tile: PanelContainer = Style.ui.panel(1.0, 18)
	tile.custom_minimum_size = Vector2(340, 430)
	offers.add_child(tile)
	var box: VBoxContainer = Style.ui.vbox(8)
	tile.add_child(box)
	var baby: RefCounted = run.store_baby(slot)
	if baby == null:
		var sold: Label = Style.ui.label(Text.label("store_sold"), 26, Style.palette.muted)
		sold.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sold.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(sold)
		return
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(256, 256)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.name = "Portrait%d" % slot
	image.draw.connect(_draw_waiting.bind(image))
	box.add_child(image)
	screen.main.portraits.ask(baby, image, false)
	var title: Label = Style.ui.label(baby.genome.name, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var kind: HBoxContainer = Style.ui.hbox(8)
	kind.alignment = BoxContainer.ALIGNMENT_CENTER
	kind.add_child(Icon.of(baby.element()))
	kind.add_child(Style.ui.label(baby.species(), 22))
	box.add_child(kind)
	var buy: Button = Style.ui.button(Text.format("store_buy", {"price": price}), _buy.bind(slot), true)
	buy.disabled = run.room() == 0 or run.funds < price
	box.add_child(buy)
	screen.buttons["buy_%d" % slot] = buy
	if not buy.disabled and _first == null:
		_first = buy


## A texture assignment redraws the same rect, replacing the tracks in one frame.
func _draw_waiting(image: TextureRect) -> void:
	if image.texture != null:
		return
	var middle: Vector2 = image.size * 0.5
	for step in range(3):
		var ink := Color(Style.palette.accent, 0.35 + step * 0.28)
		var pad := middle + Vector2((step - 1) * 55, -12 if step != 1 else -40)
		image.draw_circle(pad, 14, ink, true, -1, true)
		for toe in range(-1, 2):
			var tip: Vector2 = pad + Vector2.UP.rotated(toe * 0.74 + 0.45) * 22
			image.draw_circle(tip, 6, ink, true, -1, true)
	image.draw_string(image.get_theme_default_font(), Vector2(0, middle.y + 48),
		Text.label("store_loading"), HORIZONTAL_ALIGNMENT_CENTER, image.size.x, 22, Style.palette.muted)


func _buy(slot: int) -> void:
	if screen.main.run.buy_baby(slot):
		screen.close_store(true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		screen.close_store()
