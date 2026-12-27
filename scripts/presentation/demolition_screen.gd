extends Control
## Last night's demolition job, shown from the morning report. It only plays the
## finished report back, so watching, skipping or never looking changes nothing.
## A click, a key or the end of it returns to the report.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")
const CityHall = preload("res://scripts/rules/city_hall.gd")
const DemolitionStage = preload("res://scripts/presentation/kaiju/demolition/demolition_stage.gd")
const BAR: float = 96.0

var main: Node
var stage: DemolitionStage
var _after: Callable
var _open: float = 0.0
var _left: bool = false


func _init(owner_main: Node, report: Dictionary, after: Callable) -> void:
	main = owner_main
	_after = after
	name = "DemolitionScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = DemolitionStage.new(report.district, report.crew)
	stage.city.show_confidence(CityHall.look(main.run.confidence))
	stage.over.connect(leave)
	add_child(stage)
	for low: bool in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color(0.03, 0.025, 0.05)
		bar.size = Vector2(1920, BAR)
		bar.position.y = 1080.0 - BAR if low else 0.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
	var where: Dictionary = Rampage.district(report.district)
	_words(where.name, 44, 20.0, Style.palette.accent)
	_words(where.text, 28, 1080.0 - BAR + 12.0, Style.palette.text)
	_words(Text.label("job_skip"), 20, 1080.0 - 38.0, Style.palette.muted)


func _words(text: String, size_of: int, y: float, colour: Color) -> void:
	var label: Label = Style.shadowed(Style.ui.label(text, size_of, colour))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(160, y)
	label.size.x = 1600
	add_child(label)


func _process(delta: float) -> void:
	_open += delta


func leave() -> void:
	if not _left:
		_left = true
		_after.call_deferred()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		leave()


## Any key or pad button, but not the press that opened this.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventJoypadMotion or main.settings_host.is_open() or event.is_action("open_settings"):
		return
	if event.is_pressed() and not event.is_echo() and _open > 0.15:
		leave()
	get_viewport().set_input_as_handled()
