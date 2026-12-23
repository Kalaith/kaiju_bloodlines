extends PanelContainer
## The morning after a raid: how it went and what it cost. Hidden otherwise.
## It asks the play screen to act and registers its buttons there.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")

const SMALL: int = 20
const WIDE: float = 800.0

var screen: Control
var _box: VBoxContainer


func _init(owner_screen: Control) -> void:
	screen = owner_screen
	add_theme_stylebox_override("panel", Style.ui.panel_box(0.92, 14))
	_box = Style.ui.vbox(6)
	add_child(_box)


func fill(report: Dictionary) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	visible = not report.is_empty()
	if not visible:
		return
	var title: String = "raid_open" if report.battle == null else ("raid_won" if report.won else "raid_lost")
	_line(Text.label(title), Style.palette.accent if report.won else Style.palette.bad, 24)
	for fallen: String in report.fallen:
		_line(Text.format("raid_fallen", {"name": fallen}), Style.palette.bad)
	if report.battle != null and report.fallen.is_empty():
		_line(Text.label("raid_all_home"), Style.palette.text)
	if report.beaten != "":
		_line(Text.format("raid_beaten", {"name": report.beaten, "worth": Style.percent(report.worth)}), Style.palette.good)
	var row: HBoxContainer = Style.ui.hbox(12)
	_box.add_child(row)
	var loot: String = Text.format("raid_loot", {"amount": report.amount, "element": Genes.element(report.element).name})
	if not report.won:
		loot = Text.format("raid_taken", {"amount": report.lost}) if report.lost > 0 else Text.label("raid_nothing")
		if report.egg:
			loot += " " + Text.label("raid_egg")
	var words: Label = Style.ui.wrapped(loot, SMALL, Style.palette.good if report.won else Style.palette.warn)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	if report.battle != null:
		_button(row, "raid_watch", screen.main.open_raid)
	_button(row, "raid_done", screen._on_raid_read)


func _button(row: Container, key: String, action: Callable) -> void:
	var button: Button = Style.ui.button(Text.label(key), action, false, SMALL)
	button.custom_minimum_size = Vector2(120, 42)
	row.add_child(button)
	screen.buttons[key] = button


func _line(text: String, colour: Color, size: int = SMALL) -> void:
	var label: Label = Style.ui.wrapped(text, size, colour)
	label.custom_minimum_size.x = WIDE
	_box.add_child(label)
