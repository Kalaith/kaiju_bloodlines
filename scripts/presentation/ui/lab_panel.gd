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
		if Machines.one(id).has("mixes"):
			continue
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
	var title: String = Machines.one(id).name
	if id in Machines.FACILITIES and not owned:
		title += "   ·   " + _stats(run, id)
	words.add_child(Style.ui.label(title, 24, Style.palette.good if owned else Style.palette.text))
	_words(words, Machines.one(id).text, Style.palette.muted, WIDE - 172.0)
	if owned and id in Machines.FACILITIES:
		_upgrades(run, words, id)
		var actions: VBoxContainer = Style.ui.vbox(4)
		actions.custom_minimum_size.x = 160
		actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(actions)
		_button(actions, "visit_" + id, Text.label("facility_open"), screen.open_machines.bind(id))
		var mixer: String = Machines.mixer(id)
		if mixer in run.machines:
			_words(actions, Text.label("mixer_ready"), Style.palette.good, 160)
		else:
			var price: String = Text.format("mixer_buy", {"price": Style.short(Machines.one(mixer).price)})
			var buy: Button = _button(actions, "buy_" + mixer, price, screen._on_buy.bind(mixer))
			buy.tooltip_text = Machines.one(mixer).text
			buy.disabled = Machines.block(run, mixer) != ""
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


func _stats(run: RefCounted, place_id: String) -> String:
	var stats: Dictionary = {}
	for kind: String in ["places", "days"]:
		stats[kind] = Machines.facility_value(run.works, place_id, kind)
	return Text.counted("facility_stats", stats, "places")


func _upgrades(run: RefCounted, into: VBoxContainer, place_id: String) -> void:
	var row: HBoxContainer = Style.ui.hbox(8)
	into.add_child(row)
	for kind: String in ["places", "days"]:
		var now: int = Machines.facility_value(run.works, place_id, kind)
		var price: int = Machines.upgrade_price(run, place_id, kind)
		var slot: Control
		if price == 0:
			slot = Style.ui.label(Text.format("upgrade_" + kind + "_max", {"now": now}), SMALL, Style.palette.good)
			row.add_child(slot)
		else:
			var key: String = "upgrade_" + place_id + "_" + kind
			var caption: String = Text.format("upgrade_" + kind, {"now": now, "next": now + 1, "price": Style.short(price)})
			var buy: Button = _button(row, key, caption, _upgrade.bind(place_id, kind))
			buy.disabled = price > run.funds
			slot = buy
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _upgrade(place_id: String, kind: String) -> void:
	if Machines.upgrade(screen.main.run, place_id, kind):
		screen._done("visit_" + place_id)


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
	_words(_box, _stats(run, ground), Style.palette.text, WIDE)
	_words(_box, spec.text, Style.palette.muted, WIDE)
	if here.is_empty():
		_words(_box, Text.label("facility_empty"), Style.palette.warn, WIDE)
	else:
		_guests(run, here)
	_words(_box, Text.label("facility_strong" if ground == "treatment" else "facility_dose"), Style.palette.text, WIDE)
	_words(_box, Text.label("facility_mix"), Style.palette.muted, WIDE)
	if ground in run.infusions:
		var bath: Dictionary = run.infusions[ground]
		var status: HBoxContainer = Style.ui.hbox(10)
		_box.add_child(status)
		status.add_child(Icon.of(bath.element, 30))
		status.add_child(Style.ui.label(Text.infusion(bath), 26, Style.palette.accent))
		_mix_options(run, here, bath.element)
	else:
		_words(_box, Text.format("facility_cost", {"days": Machines.facility_value(run.works, ground, "days")}), Style.palette.accent, WIDE)
		_doses(run, here)
	var row: HBoxContainer = Style.ui.hbox(8)
	_box.add_child(row)
	if not here.is_empty() and Knowledge.METER in run.machines:
		_button(row, "pip_meter", Text.label("pip_why"), _explain)
	_button(row, "machines_page_facilities", Text.label("machines_facilities"), screen.open_machines.bind("facilities"))
	_button(row, "machines_close", Text.label("play_hide_card"), screen.close_machines)


func _explain() -> void:
	screen._heading._open(screen.buttons.pip_meter, true)


func _guests(run: RefCounted, here: Array[RefCounted]) -> void:
	var element: String = Facilities.active_element(run, ground)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(scroll)
	var list: VBoxContainer = Style.ui.vbox(2)
	scroll.add_child(list)
	for one: RefCounted in here:
		var current: String = Genes.element(one.element()).name
		var parts: Array = Genes.makeup(one.element())
		if parts.size() > 1:
			current += " (%s + %s)" % [Genes.element(parts[0]).name, Genes.element(parts[1]).name]
		var resident: String = Style.resident(one, run.living())
		var colour: Color = Style.palette.good
		if ground == "treatment" and element != "" and Facilities.wounds(one, element):
			var warning: String = Text.format("result_clash", {"element": Genes.element(element).name})
			current += " · " + (Text.label("result_too_hurt") if Facilities.too_hurt(one, element) else warning)
			colour = Style.palette.bad
		_words(list, resident + "  ·  " + current, colour, WIDE - 24)
		if Knowledge.METER in run.machines:
			var shares: Array[String] = []
			for part: String in Attune.order(one.blend):
				if one.blend[part] >= 0.005:
					shares.append("%s %d%%" % [Genes.element(part).name, roundi(100.0 * one.blend[part])])
			_words(list, "   ".join(shares), Style.palette.muted, WIDE - 24)
	scroll.custom_minimum_size.y = minf(220.0, list.get_combined_minimum_size().y)


func _mix_options(run: RefCounted, here: Array[RefCounted], base: String) -> void:
	var mixer: String = Machines.mixer(ground)
	if base in Genes.data().compounds:
		var parts: Array = Genes.makeup(base)
		var names: Dictionary = {"first": Genes.element(parts[0]).name, "second": Genes.element(parts[1]).name}
		_words(_box, Text.format("mixer_done", names), Style.palette.muted, WIDE)
		return
	if mixer not in run.machines:
		_fill_machine(run, mixer)
		return
	var available: bool = false
	for id: String in Genes.data().elements:
		if run.essence.get(id, 0) <= 0:
			continue
		var compound: String = Facilities.mixture(run, ground, id)
		if compound == "":
			continue
		if not available:
			_words(_box, Text.label("mixer_hint"), Style.palette.text, WIDE)
			available = true
		var recipe: String = Text.format("mixer_preview", {"ingredient": Genes.element(id).name, "count": run.essence[id], "compound": Genes.element(compound).name})
		var risk: bool = _risk(here, compound)
		if risk:
			recipe = Text.format("mixer_risk", {"recipe": recipe})
		var button: Button = _button(_box, "mix_" + id, recipe, _infuse.bind(id))
		Icon.onto(button, compound)
		if risk:
			button.add_theme_color_override("font_color", Style.palette.bad)
	if not available:
		_words(_box, Text.format("mixer_empty", {"element": Genes.element(base).name}), Style.palette.muted, WIDE)


func _risk(here: Array[RefCounted], element: String) -> bool:
	return ground == "treatment" and here.any(func(one: RefCounted) -> bool: return Facilities.wounds(one, element))


func _doses(run: RefCounted, here: Array[RefCounted]) -> void:
	var any: bool = false
	for id: String in Genes.data().elements:
		if run.essence.get(id, 0) <= 0:
			continue
		any = true
		var kind: String = "element"
		if _risk(here, id):
			kind = "harm"
		var matches: Array[String] = []
		for one: RefCounted in here:
			if id in Genes.makeup(one.element()):
				matches.append(Style.resident(one, run.living()))
		if kind != "harm" and not matches.is_empty():
			kind = "own" if matches.size() == here.size() else "match"
		if kind == "match" and matches.size() > 1:
			kind = "several"
		var caption: String = Text.format("infuse_" + kind, {"element": Genes.element(id).name, "count": run.essence[id], "name": ", ".join(matches), "count_matches": matches.size()})
		var button: Button = _button(_box, "infuse_" + id, caption, _infuse.bind(id))
		Icon.onto(button, id)
		if kind == "harm":
			button.add_theme_color_override("font_color", Style.palette.bad)
	if not any:
		_words(_box, Text.label("play_no_essence"), Style.palette.muted, WIDE)


func _infuse(element: String) -> void:
	if Facilities.infuse(screen.main.run, ground, element):
		screen._done("machines_close")
