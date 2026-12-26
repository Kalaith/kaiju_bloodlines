extends PanelContainer
## What the lab can buy, all of it or for the training ground that was clicked:
## what each machine does, its price and whether it is here already. Hidden
## until asked for. It asks the play screen to act and registers its buttons there.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Facilities = preload("res://scripts/rules/facilities.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")
const Machines = preload("res://scripts/rules/machines.gd")

## Its pages when no single ground was clicked: the training machines, what the
## lab reads kaiju with, and what is made better step by step.
const PAGES: Dictionary = {"": "machines_training", "lab": "machines_lab", "works": "machines_works", "facilities": "machines_facilities"}
const SMALL: int = 20
const WIDE: float = 780.0

var screen: Control
## The training ground it is about, or one of its pages.
var ground: String = ""
var _box: VBoxContainer


func _init(owner_screen: Control) -> void:
	screen = owner_screen
	add_theme_stylebox_override("panel", Style.ui.panel_box(0.93, 16))
	_box = Style.ui.vbox(8)
	add_child(_box)
	hide()


func fill(run: RefCounted) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	if ground in Machines.FACILITIES:
		_fill_infusion(run)
		reset_size()
		return
	_box.add_child(Style.ui.label(Text.label("machines_title"), 28, Style.palette.accent))
	_words(_box, Text.format("play_funds", {"funds": Style.short(run.funds)}) + ". " + Text.label("facilities_hint" if ground == "facilities" else "machines_hint"), Style.palette.muted, WIDE)
	if ground in PAGES:
		var pages: HBoxContainer = Style.ui.hbox(8)
		_box.add_child(pages)
		for page: String in PAGES:
			_button(pages, "machines_page_" + page, Text.label(PAGES[page]), screen.open_machines.bind(page)).disabled = page == ground
	if ground == "works":
		for id: String in Machines.works():
			_fill_work(run, id)
	for id: String in Machines.offered(run, "" if ground in PAGES else ground):
		if id in Machines.FACILITIES:
			if ground == "facilities":
				_fill_machine(run, id)
		elif ground not in PAGES or (ground == "lab" and not Machines.one(id).has("ground")) or (ground == "" and Machines.one(id).has("ground")):
			_fill_machine(run, id)
	var row: HBoxContainer = Style.ui.hbox(8)
	_box.add_child(row)
	if ground not in PAGES:
		_button(row, "machines_all", Text.label("machines_all"), screen.open_machines.bind(""))
	_button(row, "machines_close", Text.label("play_hide_card"), screen.close_machines)
	reset_size()


## Keep the occupants in view while an infusion is applied.
func place(stage: Node3D) -> void:
	var left: bool = ground in Machines.FACILITIES and stage.sign_point(ground).x > 960
	position = Vector2(40.0 if left else 1880.0 - size.x, maxf(972.0 - size.y, 12.0))


func _fill_machine(run: RefCounted, id: String) -> void:
	var row: HBoxContainer = Style.ui.hbox(12)
	_box.add_child(row)
	var words: VBoxContainer = Style.ui.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var block: String = Machines.block(run, id)
	var owned: bool = id in run.machines
	words.add_child(Style.ui.label(Machines.one(id).name, 24, Style.palette.good if owned else Style.palette.text))
	_words(words, Machines.one(id).text, Style.palette.muted, WIDE - 172.0)
	if owned and id in Machines.FACILITIES:
		var visit: Button = _button(row, "visit_" + id, Text.label("facility_open"), screen.open_machines.bind(id))
		visit.custom_minimum_size.x = 160
		visit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return
	if owned:
		var here: Label = Style.ui.label(Text.label(block), SMALL, Style.palette.good)
		here.custom_minimum_size.x = 160
		here.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(here)
		return
	var button: Button = _button(row, "buy_" + id, Text.format("machine_buy", {"price": Style.short(Machines.one(id).price)}), screen._on_buy.bind(id))
	button.disabled = block != ""
	button.custom_minimum_size.x = 160
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## What it does now and would do next, and what that costs.
func _fill_work(run: RefCounted, id: String) -> void:
	var row: HBoxContainer = Style.ui.hbox(12)
	_box.add_child(row)
	var words: VBoxContainer = Style.ui.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var level: int = Machines.level(run, id)
	words.add_child(Style.ui.label(Machines.work(id).name if level == 0 else "%s %d" % [Machines.work(id).name, level], 24, Style.palette.good if level > 0 else Style.palette.text))
	_words(words, Machines.work(id).text.format({"now": roundi(Machines.value(run, id)), "next": roundi(Machines.value(run, id, 1))}), Style.palette.muted, WIDE - 172.0)
	var price: int = Machines.work_price(run, id)
	var button: Button = _button(row, "improve_" + id, Text.format("machine_buy", {"price": Style.short(price)}), screen._on_improve.bind(id))
	button.disabled = run.funds < price
	button.custom_minimum_size.x = 160
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _button(row: Container, key: String, text: String, action: Callable) -> Button:
	var button: Button = Style.ui.button(text, action, false, SMALL)
	button.custom_minimum_size = Vector2(120, 42)
	row.add_child(button)
	screen.buttons[key] = button
	return button


func _words(into: Container, text: String, colour: Color, wide: float) -> void:
	var label: Label = Style.ui.wrapped(text, SMALL, colour)
	label.custom_minimum_size.x = wide
	into.add_child(label)


func _fill_infusion(run: RefCounted) -> void:
	var spec: Dictionary = Machines.one(ground)
	var here: Array[RefCounted] = Facilities.occupants(run, ground)
	_box.add_child(Style.ui.label(spec.name, 30, Style.palette.accent))
	_words(_box, spec.text, Style.palette.muted, WIDE)
	if here.is_empty():
		_words(_box, Text.label("facility_empty"), Style.palette.warn, WIDE)
	else:
		for one: RefCounted in here:
			var current: String = Genes.element(one.element()).name
			var parts: Array = Genes.makeup(one.element())
			if parts.size() > 1:
				current += " (%s + %s)" % [Genes.element(parts[0]).name, Genes.element(parts[1]).name]
			_words(_box, Style.resident(one, run.living()) + "  ·  " + current, Style.palette.good, WIDE)
			if Knowledge.METER in run.machines:
				var shares: Array[String] = []
				for part: String in Attune.order(one.blend):
					if one.blend[part] >= 0.005:
						shares.append("%s %d%%" % [Genes.element(part).name, roundi(100.0 * one.blend[part])])
				_words(_box, "   ".join(shares), Style.palette.muted, WIDE)
			if one.job.begins_with("treatment:"):
				_words(_box, Text.format("facility_target", {"element": Genes.element(one.job.get_slice(":", 1)).name}), Style.palette.accent, WIDE)
		_words(_box, Text.label("facility_strong" if ground == "treatment" else "facility_dose"), Style.palette.text, WIDE)
		_words(_box, Text.label("facility_mix"), Style.palette.muted, WIDE)
		_doses(run, here)
	var row: HBoxContainer = Style.ui.hbox(8)
	_box.add_child(row)
	_button(row, "machines_page_facilities", Text.label("machines_facilities"), screen.open_machines.bind("facilities"))
	_button(row, "machines_close", Text.label("play_hide_card"), screen.close_machines)


func _doses(run: RefCounted, here: Array[RefCounted]) -> void:
	var any: bool = false
	var blocked: bool = false
	for id: String in Genes.data().elements:
		if run.essence.get(id, 0) <= 0:
			continue
		any = true
		var kind: String = "element"
		if ground == "treatment" and Attune.harm(here[0], id) > 0.0:
			kind = "harm"
		var matches: Array[String] = []
		for one: RefCounted in here:
			if id in Genes.makeup(one.element()):
				matches.append(Style.resident(one, run.living()))
		if kind != "harm" and not matches.is_empty():
			kind = "own" if matches.size() == here.size() else "match"
		var caption: String = Text.format("infuse_" + kind, {"element": Genes.element(id).name, "count": run.essence[id], "name": ", ".join(matches)})
		var button: Button = _button(_box, "infuse_" + id, caption, _infuse.bind(id))
		Icon.onto(button, id)
		if kind == "harm":
			button.add_theme_color_override("font_color", Style.palette.bad)
		button.disabled = not Facilities.can_infuse(run, ground, id)
		blocked = blocked or button.disabled
	if not any:
		_words(_box, Text.label("play_no_essence"), Style.palette.muted, WIDE)
	if blocked:
		_words(_box, Text.label("play_too_hurt"), Style.palette.warn, WIDE)


func _infuse(element: String) -> void:
	var run: RefCounted = screen.main.run
	var here: Array[RefCounted] = Facilities.occupants(run, ground)
	var before: Array = here.map(func(one: RefCounted) -> String: return one.manifest())
	if not Facilities.infuse(run, ground, element):
		return
	screen._floats.clear()
	for i in range(here.size()):
		var one: RefCounted = here[i]
		var harmed: bool = ground == "treatment" and Attune.harm(one, element) > 0.0
		var text: String = Text.format("float_hurt" if harmed else "float_absorbed", {"element": Genes.element(element).name})
		screen._rise(screen.stage.head_point(one.id), text, Style.palette.bad if harmed else Style.palette.good)
		if one.manifest() != before[i]:
			screen._roar_when_ready(one.id)
	screen._done("infuse_" + element if run.essence[element] > 0 else "machines_close")
