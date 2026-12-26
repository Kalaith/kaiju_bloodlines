extends PanelContainer
## The morning a journey into the wilds ends: who came home and as what, and who
## did not. Hidden otherwise. It registers its button with the play screen.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")

const SMALL: int = 20
const WIDE: float = 800.0

var screen: Control
var _box: VBoxContainer


func _init(owner_screen: Control) -> void:
	screen = owner_screen
	add_theme_stylebox_override("panel", Style.ui.panel_box(0.92, 14))
	_box = Style.ui.vbox(6)
	add_child(_box)


func fill(report: Array[Dictionary]) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	visible = not report.is_empty()
	if not visible:
		return
	var nobody: bool = report.all(func(one: Dictionary) -> bool: return one.end == Wilds.LOST)
	_box.add_child(Style.ui.label(Text.label("wilds_silent" if nobody else "wilds_home"), 24, Style.palette.bad if nobody else Style.palette.accent))
	for one: Dictionary in report:
		var line: Label = Style.ui.wrapped(Text.format("wilds_" + one.end, one), SMALL, Style.palette.bad if one.end == Wilds.LOST else Style.palette.good)
		line.custom_minimum_size.x = WIDE
		_box.add_child(line)
	var done: Button = Style.ui.button(Text.label("wilds_done"), _on_read, false, SMALL)
	done.custom_minimum_size = Vector2(120, 42)
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	_box.add_child(done)
	screen.buttons.wilds_done = done


func _on_read() -> void:
	screen.main.run.wilds_report.clear()
	screen._done("morning")
