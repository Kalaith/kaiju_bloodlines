extends VBoxContainer
## The top left of the paddock: the day, what is in store, a raid in sight and
## Pip’s briefing.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const BossPanel = preload("res://scripts/presentation/ui/boss_panel.gd")
const Run = preload("res://scripts/rules/run.gd")

const Icon = preload("res://scripts/presentation/ui/icon.gd")

const Assistant = preload("res://scripts/rules/assistant.gd")
const Portrait = preload("res://scripts/presentation/ui/pip_portrait.gd")
const Notes = preload("res://scripts/presentation/ui/pip_notes.gd")

var _title: Label
var _stores: Label
## Every essence in store: its sign and how much.
var _essence: HBoxContainer
## Who is about to raid, while they are in sight.
var _warning: Label
## City Confidence; opens City Hall.
var _hall: Button
## The day the World Eater comes; opens what is known of it.
var _goal: Button
## A boss on its way, or another try at the World Eater on offer.
var _boss: Button
var _hint_title: Label
var _hint_steps: Label
var _portrait := Portrait.new()
var _events: Button
var _why: Button
var _show: Button
var _fold: Button
var _brief: Label
var _target: int
var _collapsed: bool = false
## The training ground Pip is looking at, or "", and whether the Lab is the advice.
var hinted: String = ""
var _to_lab: bool = false


func _init() -> void:
	add_theme_constant_override("separation", 0)
	position = Vector2(40, 16)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = Style.shadowed(Style.ui.heading("", 52))
	_stores = Style.shadowed(Style.ui.label("", 22))
	_essence = Style.ui.hbox(6)
	_essence.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warning = Style.shadowed(Style.ui.wrapped("", 22, Style.palette.bad))
	_warning.custom_minimum_size.x = 480
	_hint_title = Style.ui.wrapped("", 24, Style.palette.accent)
	_hint_title.add_theme_font_override("font", Style.BOLD)
	_hint_title.custom_minimum_size.x = 480
	_hint_steps = Style.ui.wrapped("", 23, Style.palette.text)
	_hint_steps.custom_minimum_size.x = 480
	_hint_steps.add_theme_constant_override("line_spacing", 5)
	_hall = Style.ui.button("", func() -> void: get_parent().toggle_hall(), false, 19)
	_hall.custom_minimum_size.y = 40
	_hall.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_goal = Style.ui.button("", func() -> void: _tell_of(_goal, Boss.goal_night(get_parent().main.run)), false, 19)
	_boss = Style.ui.button("", func() -> void: _tell_of(_boss, _boss_night(get_parent().main.run)), true, 20)
	for button: Button in [_goal, _boss]:
		button.custom_minimum_size.y = 40
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var campaign: HBoxContainer = Style.ui.hbox(8)
	campaign.add_child(_hall)
	campaign.add_child(_goal)
	for part: Control in [_title, _stores, _essence, campaign, _boss, _warning]:
		add_child(part)
	var row: HBoxContainer = Style.ui.hbox(6)
	row.custom_minimum_size.x = 480
	add_child(row)
	row.add_child(_portrait)
	_portrait.tooltip_text = Text.label("pip_events")
	_portrait.pressed.connect(_open.bind(_portrait, false))
	row.add_child(Style.ui.heading(Text.label("pip_title"), 32))
	_events = Style.ui.button("", Callable(), false, 19)
	_events.pressed.connect(_open.bind(_events, false))
	_events.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_why = Style.ui.button(Text.label("pip_why"), Callable(), false, 19)
	_why.pressed.connect(_open.bind(_why, true))
	_fold = Style.ui.button("", _toggle, false, 19)
	for button: Button in [_events, _why, _fold]:
		button.custom_minimum_size.y = 42
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(button)
	_brief = Style.ui.wrapped("", 22, Style.palette.text)
	_brief.custom_minimum_size.x = 480
	_show = Style.ui.button("", _show_target, false, 20)
	_show.custom_minimum_size.y = 42
	_show.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for part: Control in [_brief, _hint_title, _hint_steps, _show]:
		add_child(part)
	sort_children.connect(queue_redraw)
	minimum_size_changed.connect(queue_redraw)


## A dim plate, so the words do not get lost among the buildings behind them.
func _draw() -> void:
	draw_style_box(Style.ui.panel_box(0.9), plate())


## What it covers, from its own corner.
func plate() -> Rect2:
	return Rect2(Vector2.ZERO, get_combined_minimum_size()).grow_individual(16, 4, 10, 10)


func fill(run: RefCounted) -> void:
	_title.text = Text.format("play_today", {"day": run.day})
	_fill_stores(run)
	_hall.text = Text.format("hall_open", {"value": run.confidence})
	_fill_bosses(run)
	_fill_warning(run)
	_fill_briefing(run)


func _fill_stores(run: RefCounted) -> void:
	for child in _essence.get_children():
		_essence.remove_child(child)
		child.queue_free()
	for id: String in Genes.data().elements:
		if run.essence.get(id, 0) > 0:
			_essence.add_child(Icon.of(id))
			_essence.add_child(Style.shadowed(Style.ui.label("%d " % run.essence[id], 22)))
	_essence.visible = _essence.get_child_count() > 0
	var lines: Array[String] = []
	var held: int = run.places()
	var paddock: String = Text.format("play_room", {"count": run.roster.size() + run.wilds.size() + run.eggs.size(), "most": held})
	if run.bloodline > 1.0:
		paddock += "   " + Text.format("play_bloodline", {"worth": Style.percent(run.bloodline - 1.0)})
	lines.append(paddock)
	lines.append(Text.format("play_funds", {"funds": Style.short(run.funds)}))
	if not run.eggs.is_empty():
		var soonest: int = run.eggs.map(func(egg: Dictionary) -> int: return egg.days).min()
		lines.append(Text.counted("play_eggs", {"count": run.eggs.size(), "when": Text.due(soonest)}))
	for trip: Dictionary in run.wilds:
		lines.append(Text.format("wilds_away", {"place": Run.Wilds.data().regions[trip.region].name, "name": trip.kaiju.genome.name, "when": Text.due(trip.back - run.day)}))
	if run.damaged != "" and run.raid_report.is_empty():
		lines.append(Text.format("city_repairs", {"name": Run.Rampage.district(run.damaged).name}))
	_stores.text = "\n".join(lines)


## The World Eater's day from the start, and whoever else is on the way.
func _fill_bosses(run: RefCounted) -> void:
	var goal: int = Boss.goal_night(run)
	_goal.visible = goal != 0
	if _goal.visible:
		_goal.text = Text.format("boss_deadline", {"name": Boss.one(Boss.data().goal).name, "day": goal, "when": Text.due(goal - run.day)})
	_goal.add_theme_color_override("font_color", Style.palette.bad if goal != 0 and goal - run.day <= int(Boss.data().warning) else Style.palette.text)
	var night: int = _boss_night(run)
	_boss.visible = night != 0
	if not _boss.visible:
		return
	if Boss.offer(run) == night:
		_boss.text = Text.format("boss_offer", {"day": night})
	else:
		_boss.text = Text.format("boss_coming", {"name": Boss.one(Boss.on(run, night)).name, "day": night, "when": Text.due(night - run.day)})


## The night behind the boss button, or 0 when there is nothing to tell. The World
## Eater has its own.
static func _boss_night(run: RefCounted) -> int:
	if Boss.offer(run) != 0:
		return Boss.offer(run)
	var night: int = Boss.next_night(run)
	return night if Boss.is_seen(run) and night != Boss.goal_night(run) else 0


func _tell_of(source: Button, night: int) -> void:
	get_parent().add_child(BossPanel.new(get_parent(), source, night))


## A raid in sight: when, who leads it, and how strong each raider is.
func _fill_warning(run: RefCounted) -> void:
	_warning.visible = Raid.is_near(run)
	if not _warning.visible:
		return
	var team: Array[RefCounted] = run.raiders()
	var who: Array = team.map(func(one: RefCounted) -> String:
		return Text.format("fight_line", {"name": one.genome.name, "species": one.species(), "strength": Style.short(one.strength())}))
	var days: int = run.raid_day - run.day
	var boss: String = Boss.on(run, run.raid_day)
	var text: String = Text.raid_warning(days) if boss == "" else Text.boss_warning(Boss.one(boss).name, days)
	if run.raid_exile != 0:
		text += " " + Text.format("raid_exile", {"name": team[0].genome.name})
	var danger: String = Text.label("raid_exposed" if Raid.guards(run).is_empty() else "raid_stakes")
	_warning.text = text + "\n" + "\n".join(who) + "\n" + danger


func _fill_briefing(run: RefCounted) -> void:
	var hints: RefCounted = get_parent().main.hints
	hints.look(run)
	var item: Dictionary = Assistant.briefing(run, hints)
	hinted = item.get("ground", "")
	_to_lab = item.get("lab", false)
	var guide: Dictionary = Assistant.lesson(run)
	_target = item.id
	_portrait.mood = item.mood
	_portrait.looks = hinted != ""
	_portrait.queue_redraw()
	_events.text = Text.format("pip_count", {"count": run.news.size() + int(not run.hall_report.is_empty())})
	_fold.text = "+" if _collapsed else "−"
	_fold.tooltip_text = Text.label("pip_more" if _collapsed else "pip_less")
	_brief.visible = not _collapsed and item.text != guide.get("text", "")
	_brief.text = Text.format(item.text, item.args)
	_hint_title.visible = not _collapsed and not guide.is_empty()
	_hint_steps.visible = _hint_title.visible
	if not guide.is_empty():
		_hint_title.text = Text.format(guide.text, guide.args)
		_hint_steps.text = Text.format("play_training_steps" if run.day == 1 else "city_job_steps", guide.args)
	var one: RefCounted = run.find(_target)
	_show.visible = not _collapsed and (one != null or _to_lab)
	if _to_lab:
		_show.text = Text.label("pip_open_lab")
	elif _show.visible:
		_show.text = Text.format("pip_show", {"name": Style.compact(Style.resident(one, run.living()), 20, 340)})
	reset_size()


func _open(source: Button, why: bool) -> void:
	var screen: Control = get_parent()
	screen.add_child(Notes.new(screen, source, why, _target))


func _show_target() -> void:
	var screen: Control = get_parent()
	if _to_lab:
		screen.open_machines("")
	elif screen.main.run.find(_target) != null:
		screen._on_select(_target)


func _toggle() -> void:
	_collapsed = not _collapsed
	_fill_briefing(get_parent().main.run)
