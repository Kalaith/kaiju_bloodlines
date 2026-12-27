extends ColorRect
## Something to read over the paddock, with its buttons below: a boss, the end of
## the campaign. The paddock waits behind it. Esc or B presses the last button
## that changes nothing, and the focus stays on the notice's own buttons.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")

var screen: Control
## Gets the focus back; may be gone by then.
var opener: Control
var body: VBoxContainer = Style.ui.vbox(12)
var _row: HBoxContainer = Style.ui.hbox(14)
var _keys: Array[String] = []
var _safe: Button


func _init(owner_screen: Control, source: Control) -> void:
	screen = owner_screen
	opener = source
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(Style.palette.background, 0.74)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = Style.ui.panel(0.99, 28)
	center.add_child(panel)
	var stack: VBoxContainer = Style.ui.vbox(20)
	panel.add_child(stack)
	stack.add_child(body)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(_row)
	ready.connect(_ring)


func words(text: String, wide: float, size_now: int = 23, colour: Color = Style.palette.text, into: Container = body) -> Label:
	var label: Label = Style.ui.wrapped(text, size_now, colour)
	label.custom_minimum_size.x = wide
	into.add_child(label)
	return label


## A button that closes the notice and then does `action`. The last one marked
## `safe` is what Esc presses and where the focus starts.
func offer(key: String, action: Callable = Callable(), safe: bool = false) -> void:
	var press: Callable = func() -> void:
		close()
		if action.is_valid():
			action.call()
	var button: Button = Style.ui.button(Text.label(key), press, safe, 22)
	button.custom_minimum_size.x = 220
	_row.add_child(button)
	screen.buttons[key] = button
	_keys.append(key)
	if safe:
		_safe = button


func _ring() -> void:
	var all: Array[Node] = _row.get_children()
	for i in range(all.size()):
		var next: NodePath = all[i].get_path_to(all[(i + 1) % all.size()])
		var last: NodePath = all[i].get_path_to(all[i - 1])
		for side: Side in [SIDE_RIGHT, SIDE_BOTTOM]:
			all[i].set_focus_neighbor(side, next)
		for side: Side in [SIDE_LEFT, SIDE_TOP]:
			all[i].set_focus_neighbor(side, last)
		all[i].focus_next = next
		all[i].focus_previous = last
	_safe.grab_focus.call_deferred()


func close() -> void:
	for key: String in _keys:
		screen.buttons.erase(key)
	queue_free()
	if is_instance_valid(opener) and opener.is_visible_in_tree():
		opener.grab_focus()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_safe.pressed.emit()
