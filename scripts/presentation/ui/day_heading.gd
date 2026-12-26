extends VBoxContainer
## The top left of the paddock: the day, what is in store, a raid in sight and
## last night's news.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Run = preload("res://scripts/rules/run.gd")

const Icon = preload("res://scripts/presentation/ui/icon.gd")

const SMALL: int = 20
const NEWS_LINES: int = 6

var _title: Label
var _stores: Label
## Every essence in store: its sign and how much.
var _essence: HBoxContainer
## Who is about to raid, while they are in sight.
var _warning: Label
var _news: VBoxContainer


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
	_news = Style.ui.vbox(0)
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_title, _stores, _essence, _warning, _news]:
		add_child(part)
	sort_children.connect(queue_redraw)
	minimum_size_changed.connect(queue_redraw)


## A dim plate, so the words do not get lost among the buildings behind them.
func _draw() -> void:
	draw_style_box(Style.ui.panel_box(0.6), plate())


## What it covers, from its own corner.
func plate() -> Rect2:
	return Rect2(Vector2.ZERO, get_combined_minimum_size()).grow_individual(16, 4, 10, 10)


func fill(run: RefCounted) -> void:
	_title.text = Text.format("play_today", {"day": run.day})
	_fill_stores(run)
	_fill_warning(run)
	_fill_news(run)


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
		lines.append(Text.format("play_eggs", {"count": run.eggs.size(), "days": soonest}))
	for trip: Dictionary in run.wilds:
		lines.append(Text.format("wilds_away", {"name": trip.kaiju.genome.name, "days": trip.back - run.day}))
	if run.damaged != "" and run.raid_report.is_empty():
		lines.append(Text.format("city_repairs", {"name": Run.Rampage.district(run.damaged).name}))
	_stores.text = "\n".join(lines)


## A raid in sight: when, who leads it, and how strong each raider is.
func _fill_warning(run: RefCounted) -> void:
	_warning.visible = Raid.is_seen(run)
	if not _warning.visible:
		return
	var team: Array[RefCounted] = run.raiders()
	var who: Array = team.map(func(one: RefCounted) -> String:
		return Text.format("fight_line", {"name": one.genome.name, "species": one.species(), "strength": Style.short(one.strength())}))
	var days: int = run.raid_day - run.day
	var text: String = Text.label("raid_tonight") if days == 0 else Text.format("raid_soon", {"days": days})
	if run.raid_exile != 0:
		text += " " + Text.format("raid_exile", {"name": team[0].genome.name})
	var danger: String = Text.label("raid_exposed" if Raid.guards(run).is_empty() else "raid_stakes")
	_warning.text = text + "\n" + "\n".join(who) + "\n" + danger


## Only what is out of the ordinary; training floats over whoever did it.
func _fill_news(run: RefCounted) -> void:
	for child in _news.get_children():
		_news.remove_child(child)
		child.queue_free()
	# Keep the opening instructions available after a reload. The first job
	# appears when the starters reach the gate's minimum size.
	if run.day == 1 and run.news.is_empty():
		_add_news(Text.label("news_start"))
	elif run.party.is_empty() and not Raid.is_seen(run) and run.room() > 0 and run.is_all_kin():
		_add_news(Text.label("city_kin"))
	elif run.day > 1 and run.party.is_empty() and run.funds == 0:
		var threshold: float = float(Run.Rampage.data().from_growth)
		var growth: float = run.roster.map(func(one: RefCounted) -> float: return one.growth).max()
		if growth >= threshold and growth - Run.Balance.number("growth_per_day") < threshold:
			for kaiju: RefCounted in run.roster:
				if run.rampage_block(kaiju) == "":
					_add_news(Text.format("city_first_job", {"name": kaiju.genome.name}))
					break
	var lines: Array = run.news.filter(func(one: Dictionary) -> bool: return one.text not in Run.DAILY)
	for i in range(mini(lines.size(), NEWS_LINES)):
		_add_news(Text.format(lines[i].text, lines[i].args))
	if lines.size() > NEWS_LINES:
		_add_news(Text.format("news_more", {"count": lines.size() - NEWS_LINES}))


func _add_news(text: String) -> void:
	var line: Label = Style.shadowed(Style.ui.wrapped(text, SMALL, Style.palette.accent))
	line.custom_minimum_size.x = 480
	_news.add_child(line)
