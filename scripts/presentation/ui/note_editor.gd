extends "res://scripts/presentation/ui/notice.gd"
## The player's own note on a kaiju, a house or a pair. Esc or Cancel leaves it as
## it was; saved blank, it is gone.
const Notes = preload("res://scripts/rules/notes.gd")
const WIDE: float = 760.0

var field := TextEdit.new()
var _count: Label


func _init(owner_screen: Control, source: Control, key: String, title: String) -> void:
	super(owner_screen, source)
	var run: RefCounted = screen.main.run
	words(title, WIDE, 32, Style.palette.accent)
	words(Text.label("note_hint"), WIDE, 21, Style.palette.muted)
	field.text = Notes.read(run, key)
	field.custom_minimum_size = Vector2(WIDE, 260)
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	field.add_theme_font_size_override("font_size", 23)
	field.add_theme_color_override("font_color", Style.palette.text)
	field.add_theme_stylebox_override("normal", Style.ui.box(Style.palette.button_fill, Style.palette.line, 8, 12))
	field.add_theme_stylebox_override("focus", Style.ui.box(Color.TRANSPARENT, Style.palette.accent, 8, 12))
	field.gui_input.connect(_leave_field)
	field.text_changed.connect(_measure)
	body.add_child(field)
	_count = words("", WIDE, 19, Style.palette.muted)
	offer("note_save", func() -> void:
		Notes.write(run, key, field.text)
		screen.main.save()
		screen.note_saved())
	offer("note_cancel", Callable(), true)
	_measure()
	ready.connect(func() -> void: _start.call_deferred())


func _start() -> void:
	field.grab_focus()
	field.set_caret_line(field.get_line_count() - 1)
	field.set_caret_column(field.get_line(field.get_line_count() - 1).length())


func _measure() -> void:
	var long: int = field.text.length()
	_count.text = "%d / %d" % [long, Notes.LIMIT]
	_count.add_theme_color_override("font_color", Style.palette.bad if long > Notes.LIMIT else Style.palette.muted)
	screen.buttons.note_save.disabled = long > Notes.LIMIT


## Tab goes on to the buttons instead of into the text.
func _leave_field(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		field.accept_event()
		(screen.buttons.note_cancel if screen.buttons.note_save.disabled else screen.buttons.note_save).grab_focus()
