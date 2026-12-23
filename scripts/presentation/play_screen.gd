extends Control
## The kaiju lab: one kaiju on the square with its genes on the left and its
## upbringing on the right, eight wild ones to choose from, or two parents
## with their newborn. Back (Esc, B) is handled by main.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const LabStage = preload("res://scripts/presentation/kaiju/lab_stage.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")
const Focus = preload("res://addons/hatchery/ui/focus.gd")

const CROWD: int = 8
const SMALL: int = 20

var main: Node
var stage: LabStage
## "one", "crowd", "forms", "finals", "elements" or "family"
var mode: String = "one"
var crowd: Array = []
## The current kaiju as it could be: other forms, or fed other elements.
var visions: Array = []
var buttons: Dictionary = {}
var _genes: VBoxContainer
var _raise: VBoxContainer
var _left: PanelContainer
var _right: PanelContainer
var _names: Array[Label] = []
var _notice: Label
var _pair: Label
var _title: Label
var _subtitle: Label
var _evolve: VBoxContainer
var _feed: OptionButton
var _sliders: Dictionary = {}
var _dragging: bool = false
var _moved: float = 0.0
## Seconds until a dragged slider's quick body is sculpted finely.
var _settle: float = 0.0


func _init(owner_main: Node) -> void:
	main = owner_main
	name = "PlayScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	stage = LabStage.new()
	add_child(stage)
	_build_heading()
	_build_genes()
	_build_raise()
	_build_bar()
	show_one(main.run.current)


func _build_heading() -> void:
	var column: VBoxContainer = Style.ui.vbox(0)
	column.position = Vector2(40, 26)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = Style.ui.heading("", 56)
	_subtitle = Style.ui.label("", 24, Style.palette.text)
	for line: Label in [_title, _subtitle]:
		line.add_theme_constant_override("outline_size", 10)
		line.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 0.8))
		column.add_child(line)


func _build_genes() -> void:
	_left = Style.ui.panel(0.84, 22)
	_left.position = Vector2(40, 150)
	_left.custom_minimum_size.x = 400
	add_child(_left)
	_genes = Style.ui.vbox(5)
	_left.add_child(_genes)


func _build_raise() -> void:
	_right = Style.ui.panel(0.84, 22)
	_right.custom_minimum_size.x = 380
	_right.position = Vector2(1920 - 40 - 380, 40)
	add_child(_right)
	_raise = Style.ui.vbox(4)
	_right.add_child(_raise)
	_raise.add_child(Style.ui.label(Text.label("lab_raise"), 28, Style.palette.accent))
	_add_slider("growth", Text.label("lab_growth"))
	for stat in Genes.STATS:
		_add_slider(stat, Text.format("lab_train", {"stat": Genes.data().stats[stat]}))
	_raise.add_child(Style.ui.label(Text.label("lab_feed"), SMALL))
	_feed = OptionButton.new()
	_feed.custom_minimum_size.y = 46
	_feed.item_selected.connect(_on_feed)
	_raise.add_child(_feed)
	_raise.add_child(Style.ui.label(Text.label("lab_evolve_title"), 28, Style.palette.accent))
	_evolve = Style.ui.vbox(6)
	_raise.add_child(_evolve)
	var acts: HBoxContainer = Style.ui.hbox(8)
	_raise.add_child(acts)
	for act: Array in [["roar", func() -> void: stage.views[0].roar()], ["attack", func() -> void: stage.views[0].attack()],
			["walk", func() -> void: stage.views[0].walking = not stage.views[0].walking]]:
		var button: Button = Style.ui.button(Text.label("lab_" + act[0]), act[1], false, SMALL)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(button)
		buttons[act[0]] = button


func _add_slider(key: String, label: String) -> void:
	_raise.add_child(Style.ui.label(label, SMALL))
	var slider: HSlider = Style.ui.slider(_on_slider.bind(key), 330)
	slider.custom_minimum_size.y = 34
	_raise.add_child(slider)
	_sliders[key] = slider


func _build_bar() -> void:
	var bar: PanelContainer = Style.ui.panel(0.88, 14)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 40
	bar.offset_right = -40
	bar.offset_top = -116
	bar.offset_bottom = -26
	add_child(bar)
	var row: HBoxContainer = Style.ui.hbox(12)
	bar.add_child(row)
	_add_button(row, "new", _new_kaiju)
	_add_button(row, "crowd", _new_crowd)
	_add_button(row, "forms", show_forms)
	_add_button(row, "finals", show_finals)
	_add_button(row, "elements", show_elements)
	row.add_child(Style.ui.spacer())
	_pair = Style.ui.label("", SMALL, Style.palette.muted)
	_pair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_pair)
	_add_button(row, "parent_a", func() -> void: _choose_parent("parent_a"))
	_add_button(row, "parent_b", func() -> void: _choose_parent("parent_b"))
	_add_button(row, "family", show_family)
	_add_button(row, "breed", _breed, true)
	_notice = Style.ui.label("", SMALL, Style.palette.bad)
	_notice.position = Vector2(48, 928)
	add_child(_notice)


func _add_button(row: HBoxContainer, key: String, action: Callable, primary: bool = false) -> void:
	var button: Button = Style.ui.button(Text.label("lab_" + key), action, primary, 22)
	row.add_child(button)
	buttons[key] = button


func _save() -> void:
	_notice.text = "" if main.save() else Text.format("play_save_failed", {"reason": main.save_error()})


# --- views ---

func show_one(kaiju: RefCounted) -> void:
	mode = "one"
	main.run.current = kaiju
	stage.shift = 0.0
	stage.present([kaiju])
	_refresh()


func _new_kaiju() -> void:
	show_one(main.run.discover())
	_save()


func _new_crowd() -> void:
	crowd.clear()
	for i in range(CROWD):
		crowd.append(main.run.discover())
	mode = "crowd"
	stage.present(crowd, 4, KaijuView.QUICK)
	_refresh()
	_save()


func show_forms() -> void:
	var kaiju: RefCounted = main.run.current
	_envision("forms", kaiju.next_forms().map(func(id: String) -> RefCounted: return kaiju.imagined(id)))


func show_finals() -> void:
	var ends: Array = Genes.data().forms.keys().filter(func(id: String) -> bool: return Genes.forms_after(id).is_empty())
	_envision("finals", ends.map(func(id: String) -> RefCounted: return main.run.current.imagined(id)))


func show_elements() -> void:
	_envision("elements", Genes.data().elements.keys().map(func(id: String) -> RefCounted:
		var one: RefCounted = main.run.current.from_snapshot(main.run.current.snapshot())
		one.fed = id
		return one))


func _envision(view: String, kaiju: Array) -> void:
	visions = kaiju
	mode = view
	stage.present(visions, 4, 0.05 if kaiju.size() <= 4 else 0.06)
	_refresh()


func show_family() -> void:
	mode = "family"
	var run: RefCounted = main.run
	stage.present([run.parent_a, run.current, run.parent_b] if _has_child() else [run.parent_a, run.parent_b], 3, 0.05)
	_refresh()


func _has_child() -> bool:
	return main.run.current != main.run.parent_a and main.run.current != main.run.parent_b


func _breed() -> void:
	main.run.breed()
	show_family()
	_save()


func _choose_parent(key: String) -> void:
	main.run.set(key, main.run.current)
	_refresh()
	_save()


func _shown() -> Array:
	match mode:
		"crowd":
			return crowd
		"forms", "finals", "elements":
			return visions
		"family":
			var run: RefCounted = main.run
			return [run.parent_a, run.current, run.parent_b] if _has_child() else [run.parent_a, run.parent_b]
	return [main.run.current]


# --- panels ---

func _refresh() -> void:
	var run: RefCounted = main.run
	var kaiju: RefCounted = run.current
	var alone: bool = mode == "one"
	_left.visible = alone
	_right.visible = alone
	_title.text = kaiju.genome.name if alone else Text.label("lab_%s_title" % mode)
	_subtitle.text = Text.format("lab_subtitle", {"generation": kaiju.genome.generation,
		"species": kaiju.species()}) if alone else Text.label("lab_%s_hint" % mode)
	_pair.text = Text.format("lab_pair", {"a": run.parent_a.genome.name, "b": run.parent_b.genome.name})
	buttons.parent_a.disabled = not alone or run.current == run.parent_a or run.current == run.parent_b
	buttons.parent_b.disabled = buttons.parent_a.disabled
	buttons.forms.disabled = kaiju.next_forms().is_empty()
	buttons.breed.disabled = run.parent_a == run.parent_b
	for label in _names:
		label.queue_free()
	_names.clear()
	if alone:
		_fill_genes(kaiju)
		_fill_raise(kaiju)
	else:
		for one: RefCounted in _shown():
			var label: Label = Style.ui.label(one.species() if mode in ["forms", "finals", "elements"] else one.genome.name, 24)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.size = Vector2(300, 34)
			label.add_theme_constant_override("outline_size", 10)
			label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 0.9))
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(label)
			_names.append(label)


func _fill_genes(kaiju: RefCounted) -> void:
	for child in _genes.get_children():
		_genes.remove_child(child)
		child.queue_free()
	var genome: RefCounted = kaiju.genome
	_genes.add_child(Style.ui.label(Text.label("lab_genes"), 28, Style.palette.accent))
	for slot: String in Genes.SLOTS + ["element"]:
		var pair: Array = genome.element if slot == "element" else genome.slots[slot]
		var names: Array = pair.map(func(id: String) -> String:
			return Genes.element(id).name if slot == "element" else Genes.part_name(slot, id))
		var row: HBoxContainer = Style.ui.hbox(8)
		var title: Label = Style.ui.label(Text.label("lab_element") if slot == "element" else Genes.slot_name(slot), SMALL, Style.palette.muted)
		title.custom_minimum_size.x = 92
		row.add_child(title)
		row.add_child(Style.ui.label(names[0], 22))
		row.add_child(Style.ui.spacer())
		var origin: String = genome.origins.get(slot, "")
		if origin == "mutation" or origin.ends_with("hidden"):
			row.add_child(Style.ui.label(Text.label("lab_mutation" if origin == "mutation" else "lab_throwback"), SMALL, Style.palette.good))
		elif origin.ends_with("acquired"):
			row.add_child(Style.ui.label(Text.label("lab_acquired"), SMALL, Style.palette.accent))
		_genes.add_child(row)
		if names[0] != names[1]:
			var hidden: Label = Style.ui.label(Text.format("lab_hidden", {"part": names[1]}), 18, Style.palette.muted)
			hidden.custom_minimum_size.x = 356
			hidden.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var indent := MarginContainer.new()
			indent.add_theme_constant_override("margin_left", 100)
			indent.add_child(hidden)
			hidden.custom_minimum_size.x = 250
			_genes.add_child(indent)
	_genes.add_child(Style.ui.label(Text.label("lab_potential"), 28, Style.palette.accent))
	for stat in Genes.STATS:
		var row: HBoxContainer = Style.ui.hbox(8)
		var title: Label = Style.ui.label(Genes.data().stats[stat], SMALL, Style.palette.muted)
		title.custom_minimum_size.x = 110
		row.add_child(title)
		var meter: ProgressBar = Style.ui.meter(genome.potential[stat], 100, 190, Style.palette.accent)
		meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(meter)
		row.add_child(Style.ui.label(str(genome.potential[stat]), SMALL))
		_genes.add_child(row)
	_left.reset_size()


func _fill_raise(kaiju: RefCounted) -> void:
	_sliders.growth.set_value_no_signal(kaiju.growth * 100.0)
	for stat in Genes.STATS:
		_sliders[stat].set_value_no_signal(kaiju.raised[stat] * 100.0)
	_feed.clear()
	_feed.add_item(Text.format("lab_feed_none", {"element": Genes.element(kaiju.genome.element[0]).name}))
	for id: String in Genes.data().elements:
		_feed.add_item(Genes.element(id).name)
	_feed.select(Genes.data().elements.keys().find(kaiju.fed) + 1)
	_refresh_evolve(kaiju)


## One button per form it could take next, saying what is still missing.
func _refresh_evolve(kaiju: RefCounted) -> void:
	for child in _evolve.get_children():
		_evolve.remove_child(child)
		child.queue_free()
	var next: Array[String] = kaiju.next_forms()
	for id in next:
		var missing: Array[String] = kaiju.missing(id)
		var needs: String = ", ".join(missing.map(func(stat: String) -> String: return Genes.data().stats[stat]))
		var label: String = Text.format("lab_evolve_into", {"form": Genes.form(id).name}) if missing.is_empty() \
			else Text.format("lab_needs", {"form": Genes.form(id).name, "needs": needs})
		var button: Button = Style.ui.button(label, _on_evolve.bind(id), missing.is_empty(), SMALL)
		button.custom_minimum_size.y = 42
		button.disabled = not kaiju.can_evolve(id)
		button.name = id
		_evolve.add_child(button)
	if next.is_empty():
		_evolve.add_child(Style.ui.label(Text.label("lab_final"), SMALL, Style.palette.muted))
	elif kaiju.growth < 1.0:
		_evolve.add_child(Style.ui.label(Text.label("lab_young"), SMALL, Style.palette.muted))
	if kaiju.form() != "":
		var undo: Button = Style.ui.button(Text.label("lab_devolve"), _on_devolve, false, SMALL)
		undo.custom_minimum_size.y = 42
		_evolve.add_child(undo)
	_right.reset_size()


func _on_slider(value: float, key: String) -> void:
	var kaiju: RefCounted = main.run.current
	if key == "growth":
		kaiju.growth = value
	else:
		kaiju.raised[key] = value
	_refresh_evolve(kaiju)
	stage.views[0].show_kaiju(kaiju, KaijuView.QUICK)
	_settle = 0.35


func _on_evolve(id: String) -> void:
	if main.run.current.evolve(id):
		_reshape()
		stage.views[0].sculpted.connect(stage.views[0].roar, CONNECT_ONE_SHOT)


func _on_devolve() -> void:
	main.run.current.forms.pop_back()
	_reshape()


func _on_feed(index: int) -> void:
	main.run.current.fed = "" if index == 0 else Genes.data().elements.keys()[index - 1]
	_reshape()


func _reshape() -> void:
	# Rebuilt after the pressed button has finished its own signal.
	_refresh.call_deferred()
	stage.views[0].show_kaiju(main.run.current)
	_save()


func _process(delta: float) -> void:
	if _settle > 0.0:
		_settle -= delta
		if _settle <= 0.0 and mode == "one":
			stage.views[0].show_kaiju(main.run.current)
			_save()
	for i in range(mini(_names.size(), stage.views.size())):
		_names[i].position = stage.label_point(i) - Vector2(150, 0)


## Drag turns the stage, the wheel zooms, and a click on one of several
## kaiju brings it forward.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			stage.scroll(1.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			stage.scroll(-1.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_moved = 0.0
			elif _dragging:
				_dragging = false
				if _moved < 12.0 and mode != "one":
					var index: int = stage.pick(event.position)
					if index >= 0:
						show_one(_shown()[index])
						_save()
	elif event is InputEventMouseMotion and _dragging:
		_moved += event.relative.length()
		stage.drag(event.relative)
