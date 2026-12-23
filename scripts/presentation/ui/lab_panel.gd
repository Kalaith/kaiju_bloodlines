extends PanelContainer
## What the lab can buy, all of it or for the training ground that was clicked:
## what each machine does, its price and whether it is here already. Hidden
## until asked for. It asks the play screen to act and registers its buttons there.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Machines = preload("res://scripts/rules/machines.gd")

const SMALL: int = 20
const WIDE: float = 780.0

var screen: Control
## The training ground it is about, or "" for everything.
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
	_box.add_child(Style.ui.label(Text.label("machines_title"), 28, Style.palette.accent))
	_words(_box, Text.format("play_funds", {"funds": Style.short(run.funds)}) + ". " + Text.label("machines_hint"), Style.palette.muted, WIDE)
	for id: String in Machines.offered(run, ground):
		_fill_machine(run, id)
	var row: HBoxContainer = Style.ui.hbox(8)
	_box.add_child(row)
	if ground != "":
		_button(row, "machines_all", Text.label("machines_all"), screen.open_machines.bind(""))
	_button(row, "machines_close", Text.label("play_hide_card"), screen.close_machines)
	reset_size()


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
