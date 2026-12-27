extends ColorRect
## The morning log and the assistant's explanations share a read-only viewer.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Assistant = preload("res://scripts/rules/assistant.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const HallMeter = preload("res://scripts/presentation/ui/hall_meter.gd")
const Run = preload("res://scripts/rules/run.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Facilities = preload("res://scripts/rules/facilities.gd")

var opener: Button
var scroll := ScrollContainer.new()
var body: VBoxContainer = Style.ui.vbox(12)
var done: Button = Style.ui.button(Text.label("pip_done"), _close, true, 22)


func _init(screen: Control, source: Button, why: bool, target: int) -> void:
	opener = source
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(Style.palette.background, 0.72)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = Style.ui.panel(0.99, 28)
	center.add_child(panel)
	var stack: VBoxContainer = Style.ui.vbox(20)
	panel.add_child(stack)
	stack.add_child(Style.ui.heading(Text.label("pip_notes" if why else "pip_events"), 48))
	scroll.custom_minimum_size = Vector2(780, 480)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	stack.add_child(done)
	if why:
		_explain(screen, target)
	else:
		_events(screen.main.run)
	body.minimum_size_changed.connect(_fit)
	ready.connect(done.grab_focus)


func _fit() -> void:
	scroll.custom_minimum_size.y = clampf(body.get_combined_minimum_size().y + 8, 96, 480)


func _line(words: String, heading: bool = false) -> void:
	var label: Label = Style.ui.wrapped(words, 26 if heading else 23, Style.palette.accent if heading else Style.palette.text)
	if heading:
		label.add_theme_font_override("font", Style.BOLD)
	body.add_child(label)


func _events(run: RefCounted) -> void:
	if not run.hall_report.is_empty():
		_line(HallMeter.night_line(run.hall_report))
	elif run.news.is_empty():
		_line(Text.label("pip_loaded" if run.loaded_today else "pip_empty"))
	for daily: bool in [false, true]:
		var started: bool = false
		for item: Dictionary in run.news:
			if (item.text in Run.DAILY) != daily:
				continue
			if daily and not started:
				_line(Text.label("pip_daily"), true)
			started = true
			_line(Text.format(item.text, item.args))


func _explain(screen: Control, target: int) -> void:
	var run: RefCounted = screen.main.run
	if screen.card.visible and screen.card.page == "plan":
		_pair(run, [run.current(), run.anyone(screen.card.mate)])
		return
	if screen.machines.visible and screen.machines.ground in Machines.FACILITIES:
		for guest: RefCounted in Facilities.occupants(run, screen.machines.ground):
			_resident(run, guest)
		if body.get_child_count() > 0:
			return
	if not screen.card.visible:
		var brief: Dictionary = Assistant.briefing(run, screen.main.hints)
		match brief.text:
			"pip_unguarded", "pip_first_raid", "pip_no_guard", "pip_raid":
				_line(Text.format(brief.text, brief.args), true)
				_line(Text.label("pip_guard_reason" if brief.text != "pip_raid" else "pip_match"))
				return
			"pip_boss_seen", "pip_boss_days", "pip_boss_tomorrow", "pip_boss_night":
				var boss: Dictionary = Boss.one(Boss.on(run, Boss.next_night(run)))
				_line(Text.format(brief.text, brief.args), true)
				_line(boss.danger)
				_line(boss.weakness)
				return
			"pip_boss_again":
				_line(Text.label("boss_free"))
				return
			"pip_wound":
				_line(Text.label("pip_health"))
			"pip_tired", "pip_rested":
				_line(Text.label("pip_fatigue"))
	var one: RefCounted = run.find(target)
	if screen.card.visible or one == null:
		one = run.current()
	_resident(run, one)


func _resident(run: RefCounted, one: RefCounted) -> void:
	_line(Style.resident(one, run.living()), true)
	var advice: Dictionary = Assistant.training(run, one)
	if advice.likes != "":
		_line(Text.format("play_loves", {"stat": Genes.data().stats[advice.likes]}))
	if advice.dislikes != "":
		_line(Text.format("play_dislikes", {"stat": Genes.data().stats[advice.dislikes]}))
	if advice.rooms.is_empty():
		_line(Text.label("pip_basic"))
	else:
		var stats: Array[String] = []
		for stat: String in advice.rooms:
			stats.append(Text.format("pip_stat", {"stat": Genes.data().stats[stat], "room": advice.rooms[stat]}))
		_line(Text.format("pip_room", {"stats": ", ".join(stats)}))
		if advice.best != "":
			_line(Text.format("pip_ground", {"name": one.genome.name, "stat": Genes.data().stats[advice.best]}))
	var reading: Dictionary = Assistant.readings(run, one)
	if not reading.is_empty():
		_line(Text.format("pip_blend", {"list": _shares(reading.blend)}))
		if reading.changing:
			_line(Text.label("play_changing"))
		var resistance: String = _shares(reading.resist)
		_line(Text.label("pip_meter_help"))
		_line(Text.label("pip_soft") if resistance.is_empty() else Text.format("play_resist", {"list": resistance}))


func _shares(values: Dictionary) -> String:
	var parts: Array[String] = []
	for id: String in values:
		if values[id] >= 0.01:
			parts.append(Text.format("play_blend_part", {"element": Genes.element(id).name, "share": roundi(100 * values[id])}))
	return ", ".join(parts)


func _pair(run: RefCounted, parents: Array) -> void:
	for one: RefCounted in parents:
		var traits: Dictionary = Assistant.carried(run, one)
		if not traits.is_empty() and body.get_child_count() == 0:
			_line(Text.label("pip_pair"), true)
		for gene: Dictionary in traits.values():
			var title: String
			match gene.slot:
				"species":
					title = Text.label("genes_unknown_species") if gene.id == "unknown" else Legends.one(gene.id).species
				"element":
					title = Genes.element(gene.id).name
				_:
					title = Genes.part_name(gene.slot, gene.id)
			_line(Text.format("pip_inner" if gene.slot == "organ" else "pip_carry", {"name": Style.resident(one, run.living()), "trait": title}))
	if body.get_child_count() == 0:
		_line(Text.label("pip_none"))


func _close() -> void:
	queue_free()
	opener.grab_focus()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_up", true):
		scroll.scroll_vertical += 72 if event.is_action_pressed("ui_down", true) else -72
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END]:
		match event.keycode:
			KEY_PAGEUP: scroll.scroll_vertical -= 420
			KEY_PAGEDOWN: scroll.scroll_vertical += 420
			KEY_HOME: scroll.scroll_vertical = 0
			KEY_END: scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	elif not (event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		return
	get_viewport().set_input_as_handled()
