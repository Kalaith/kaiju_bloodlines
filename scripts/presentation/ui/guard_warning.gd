extends ColorRect
## Asked over the paddock when the day is about to end in a raid with nobody on
## watch: go back and set guards, or end the day anyway. Going back is the safe
## choice, so it has the focus, and Esc or B does the same.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Confirm = preload("res://addons/hatchery/ui/confirm.gd")

const WIDE: float = 640.0

var _confirm := Confirm.new()


## Whether tonight's raid would find nobody on watch.
static func is_needed(run: RefCounted) -> bool:
	return run.day == run.raid_day and Raid.guards(run).is_empty()


func _init(screen: Control, go_ahead: Callable) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(Style.palette.background, 0.7)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var panel: PanelContainer = Style.ui.panel(0.98, 28)
	middle.add_child(panel)
	_confirm.add_theme_constant_override("separation", 18)
	panel.add_child(_confirm)
	var title: Label = Style.ui.heading(Text.label("raid_unguarded_title"), 48)
	title.add_theme_color_override("font_color", Style.palette.bad)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(title)
	var words: Label = Style.ui.wrapped(_question(screen.main.run), 24)
	words.custom_minimum_size.x = WIDE
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(words)
	var row: HBoxContainer = Style.ui.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var back: Button = Style.ui.button(Text.label("raid_set_guards"), Callable(), true)
	var anyway: Button = Style.ui.button(Text.label("raid_end_day"), Callable())
	for button: Button in [back, anyway]:
		button.custom_minimum_size.x = 260
		row.add_child(button)
	_confirm.add_child(row)
	_confirm.setup(words, anyway, back)
	# Keys and gamepad stay on these two, off the bar behind.
	for pair: Array in [[back, anyway], [anyway, back]]:
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			pair[0].set_focus_neighbor(side, pair[0].get_path_to(pair[1]))
		pair[0].focus_next = pair[0].get_path_to(pair[1])
		pair[0].focus_previous = pair[0].get_path_to(pair[1])
	screen.buttons.raid_set_guards = back
	screen.buttons.raid_end_day = anyway
	var leave: Callable = func() -> void:
		screen.buttons.erase("raid_set_guards")
		screen.buttons.erase("raid_end_day")
		queue_free()
	_confirm.kept.connect(leave)
	_confirm.confirmed.connect(func() -> void:
		leave.call()
		go_ahead.call())


static func _question(run: RefCounted) -> String:
	var boss: String = Boss.on(run, run.day)
	return Text.label("raid_unguarded") if boss == "" else Text.format("boss_unguarded", {"name": Boss.one(boss).name})


func ask(opener: Control) -> void:
	_confirm.ask(opener)
