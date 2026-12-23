extends Control
## The game: the chosen kaiju on the square, what it is like on the left, what
## it does today on the right, and everyone else along the bottom with Next
## day. Rules live in `run`; this only asks. Back (Esc, B) is handled by main.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const LabStage = preload("res://scripts/presentation/kaiju/lab_stage.gd")
const GenesList = preload("res://scripts/presentation/ui/genes_list.gd")

const SMALL: int = 20
const PER_PAGE: int = 6
const NEWS_LINES: int = 7

var main: Node
var stage: LabStage
## What the checks and captures press: "next", "breed", "genes" and the jobs.
var buttons: Dictionary = {}
var _title: Label
var _subtitle: Label
var _left: PanelContainer
var _about: VBoxContainer
var _right: PanelContainer
var _plan: VBoxContainer
var _row: HBoxContainer
var _show_genes: bool = false
var _choosing_mate: bool = false
var _page: int = 0
var _dragging: bool = false
## The body on the stage, so it is only sculpted again when it changed.
var _sculpted: String = ""


func _init(owner_main: Node) -> void:
	main = owner_main
	name = "PlayScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	stage = LabStage.new()
	stage.lift = 0.032
	add_child(stage)
	var heading: VBoxContainer = Style.ui.vbox(0)
	heading.position = Vector2(40, 22)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heading)
	_title = _shadowed(Style.ui.heading("", 52))
	_subtitle = _shadowed(Style.ui.label("", 24))
	heading.add_child(_title)
	heading.add_child(_subtitle)
	_left = Style.ui.panel(0.86, 20)
	_left.position = Vector2(40, 146)
	_left.custom_minimum_size.x = 400
	add_child(_left)
	_about = Style.ui.vbox(5)
	_left.add_child(_about)
	_right = Style.ui.panel(0.86, 20)
	_right.position = Vector2(1480, 40)
	_right.custom_minimum_size.x = 400
	add_child(_right)
	_plan = Style.ui.vbox(6)
	_right.add_child(_plan)
	var bar: PanelContainer = Style.ui.panel(0.9, 12)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 40
	bar.offset_right = -40
	bar.offset_top = -152
	bar.offset_bottom = -22
	add_child(bar)
	_row = Style.ui.hbox(10)
	bar.add_child(_row)
	refresh()


func _shadowed(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 0.85))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func refresh() -> void:
	buttons.clear()
	var kaiju: RefCounted = main.run.current()
	_title.text = kaiju.genome.name
	_subtitle.text = Text.format("play_subtitle", {"species": kaiju.species(), "generation": kaiju.genome.generation, "age": kaiju.age})
	_fill_about(kaiju)
	_fill_plan(kaiju)
	_fill_roster()
	_show_body(kaiju)


func _show_body(kaiju: RefCounted) -> void:
	var body: String = str([kaiju.growth, kaiju.raised, kaiju.forms, kaiju.fed])
	var who: String = str(kaiju.id)
	if _sculpted == who + body:
		return
	if _sculpted.begins_with(who + "[") and not stage.views.is_empty():
		stage.views[0].show_kaiju(kaiju)
	else:
		stage.present([kaiju])
	_sculpted = who + body
	stage.views[0].walking = kaiju.job in ["reflex", "endurance", "search"]


func _fill_news() -> void:
	var lines: Array = main.run.news
	if lines.is_empty():
		return
	_about.add_child(Style.ui.label(Text.label("play_news"), 28, Style.palette.accent))
	for i in range(mini(lines.size(), NEWS_LINES)):
		_note(_about, Text.format(lines[i].text, lines[i].args))
	if lines.size() > NEWS_LINES:
		_note(_about, Text.format("news_more", {"count": lines.size() - NEWS_LINES}))


# --- what it is like ---

func _fill_about(kaiju: RefCounted) -> void:
	_clear(_about)
	if _show_genes:
		GenesList.fill(_about, kaiju.genome)
	else:
		_about.add_child(Style.ui.label(Text.label("play_strengths"), 28, Style.palette.accent))
		for stat in Genes.STATS:
			_about.add_child(_stat_row(kaiju, stat))
		_about.add_child(_bar_row(Text.label("play_tired"), kaiju.fatigue, 100, "%d%%" % kaiju.fatigue,
			Style.palette.good if kaiju.fatigue < 50 else (Style.palette.warn if kaiju.fatigue < 75 else Style.palette.bad)))
		if not kaiju.is_adult():
			_about.add_child(_bar_row(Text.label("play_growing"), kaiju.growth * 100.0, 100, "%d%%" % roundi(kaiju.growth * 100.0), Style.palette.accent))
		else:
			_about.add_child(_bar_row(Text.label("play_training"), kaiju.training() * 100.0, kaiju.capacity() * 100.0,
				"%d%%" % roundi(kaiju.training() / kaiju.capacity() * 100.0), Style.palette.accent))
		_note(_about, Text.format("play_likes", {"loves": Genes.data().stats[kaiju.loves()], "dislikes": Genes.data().stats[kaiju.dislikes()]}))
		if kaiju.has_peaked():
			_note(_about, Text.label("play_peaked_final" if kaiju.next_forms().is_empty() else "play_peaked"), Style.palette.warn)
		var names: Array = kaiju.parents.map(func(id: int) -> String: return main.run.find(id).genome.name if main.run.find(id) != null else "?")
		if names.size() == 2:
			_note(_about, Text.format("play_child_of", {"a": names[0], "b": names[1]}))
	var swap: Button = Style.ui.button(Text.label("play_hide_genes" if _show_genes else "play_genes"), _toggle_genes, false, SMALL)
	swap.custom_minimum_size.y = 42
	_about.add_child(swap)
	buttons.genes = swap
	if not _show_genes:
		_fill_news()
	_left.reset_size()


func _note(into: Container, text: String, colour: Variant = null) -> void:
	var label: Label = Style.ui.wrapped(text, SMALL, Style.palette.muted if colour == null else colour)
	label.custom_minimum_size.x = 356
	into.add_child(label)


func _stat_row(kaiju: RefCounted, stat: String) -> Control:
	return _bar_row(Genes.data().stats[stat], kaiju.stat_value(stat), kaiju.ceiling(stat),
		"%d / %d" % [kaiju.stat_value(stat), kaiju.ceiling(stat)], Style.palette.accent)


func _bar_row(title: String, value: float, most: float, text: String, colour: Color) -> Control:
	var row: HBoxContainer = Style.ui.hbox(8)
	var label: Label = Style.ui.label(title, SMALL, Style.palette.muted)
	label.custom_minimum_size.x = 110
	row.add_child(label)
	var meter: ProgressBar = Style.ui.meter(value, most, 150, colour)
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(meter)
	row.add_child(Style.ui.label(text, SMALL))
	return row


func _toggle_genes() -> void:
	_show_genes = not _show_genes
	refresh.call_deferred()


# --- what it does ---

func _fill_plan(kaiju: RefCounted) -> void:
	_clear(_plan)
	if _choosing_mate:
		_fill_mates(kaiju)
		_right.reset_size()
		return
	_plan.add_child(Style.ui.label(Text.format("play_today", {"day": main.run.day}), 28, Style.palette.accent))
	for job in Kaiju.JOBS:
		var button: Button = Style.ui.button(_job_text(kaiju, job), _on_job.bind(job), kaiju.job == job, SMALL)
		button.custom_minimum_size.y = 42
		button.disabled = kaiju.too_young_for(job)
		_plan.add_child(button)
		buttons[job] = button
	if kaiju.too_tired_for(kaiju.job):
		_note(_plan, Text.label("play_will_rest"), Style.palette.warn)
	_plan.add_child(Style.ui.label(Text.label("play_feed"), 28, Style.palette.accent))
	var cost: int = Balance.integer("feed_cost")
	var grid := GridContainer.new()
	grid.columns = 2
	_plan.add_child(grid)
	for id: String in Genes.data().elements:
		var have: int = main.run.essence.get(id, 0)
		if have == 0:
			continue
		var button: Button = Style.ui.button(Text.format("play_essence", {"element": Genes.element(id).name, "have": have, "cost": cost}), _on_feed.bind(id), false, SMALL)
		button.custom_minimum_size = Vector2(176, 40)
		button.disabled = not main.run.can_feed(kaiju, id)
		grid.add_child(button)
		buttons["feed_" + id] = button
	if grid.get_child_count() == 0:
		_note(_plan, Text.format("play_no_essence", {"cost": cost}))
	_plan.add_child(Style.ui.label(Text.label("lab_evolve_title"), 28, Style.palette.accent))
	_fill_evolve(kaiju)
	_right.reset_size()


func _job_text(kaiju: RefCounted, job: String) -> String:
	var text: String
	if job in Genes.STATS:
		var more: int = roundi((kaiju.raised[job] + kaiju.gain(job)) * kaiju.ceiling(job)) - kaiju.stat_value(job)
		text = Text.format("job_train", {"stat": Genes.data().stats[job], "gain": more})
	else:
		text = Text.label("job_too_young" if kaiju.too_young_for(job) else "job_" + job)
	return "> %s <" % text if kaiju.job == job else text


func _fill_evolve(kaiju: RefCounted) -> void:
	var next: Array[String] = kaiju.next_forms()
	if next.is_empty():
		_note(_plan, Text.label("lab_final"))
		return
	if not kaiju.is_adult():
		_note(_plan, Text.label("lab_young"))
		return
	for id in next:
		var needs: Array = kaiju.missing(id).map(func(stat: String) -> String:
			return "%s %d" % [Genes.data().stats[stat], ceili(float(Genes.form(id).needs[stat]) * kaiju.ceiling(stat))])
		var text: String = Genes.form(id).name if needs.is_empty() else Text.format("lab_needs", {"form": Genes.form(id).name, "needs": ", ".join(needs)})
		var button: Button = Style.ui.button(text, _on_evolve.bind(id), needs.is_empty(), SMALL)
		button.custom_minimum_size.y = 40
		button.disabled = not kaiju.can_evolve(id)
		_plan.add_child(button)
		buttons["evolve_" + id] = button


func _fill_mates(kaiju: RefCounted) -> void:
	_plan.add_child(Style.ui.label(Text.format("breed_title", {"name": kaiju.genome.name}), 28, Style.palette.accent))
	var list: VBoxContainer = Style.ui.vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, minf((main.run.roster.size() - 1) * 62.0, 620.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	_plan.add_child(scroll)
	for other: RefCounted in main.run.roster:
		if other == kaiju:
			continue
		var block: String = main.run.breeding_block(kaiju, other)
		var button: Button = Style.ui.button("%s, %s" % [other.genome.name, other.species() if block == "" else Text.label(block)], _on_mate.bind(other), false, SMALL)
		button.disabled = block != ""
		list.add_child(button)
		buttons["mate_%d" % other.id] = button
	_plan.add_child(Style.ui.button(Text.label("breed_cancel"), _toggle_mates, false, SMALL))


# --- everyone ---

func _fill_roster() -> void:
	_clear(_row)
	var roster: Array[RefCounted] = main.run.roster
	var pages: int = ceili(float(roster.size()) / PER_PAGE)
	_page = clampi(_page, 0, pages - 1)
	if pages > 1:
		_row.add_child(_turner("<", -1, _page > 0))
	for kaiju: RefCounted in roster.slice(_page * PER_PAGE, (_page + 1) * PER_PAGE):
		var chosen: bool = kaiju.id == main.run.selected
		var state: String = Text.label("play_can_evolve") if kaiju.next_forms().any(kaiju.can_evolve) else Text.label("doing_" + ("rest" if kaiju.too_tired_for(kaiju.job) else kaiju.job))
		var card: Button = Style.ui.button("%s\n%s\n%s" % [kaiju.genome.name, kaiju.species(), state], _on_select.bind(kaiju.id), chosen, 18)
		card.custom_minimum_size = Vector2(192, 104)
		card.clip_text = true
		_row.add_child(card)
		buttons["kaiju_%d" % kaiju.id] = card
	if pages > 1:
		_row.add_child(_turner(">", 1, _page < pages - 1))
	_row.add_child(Style.ui.spacer())
	if not main.run.eggs.is_empty():
		var soonest: int = main.run.eggs.map(func(egg: Dictionary) -> int: return egg.days).min()
		var eggs: Label = Style.ui.label(Text.format("play_eggs", {"count": main.run.eggs.size(), "days": soonest}), SMALL)
		eggs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(eggs)
	var breed: Button = Style.ui.button(Text.label("lab_breed"), _toggle_mates, false, 22)
	breed.custom_minimum_size.x = 110
	breed.disabled = not main.run.current().is_adult()
	_row.add_child(breed)
	buttons.breed = breed
	var next: Button = Style.ui.button(Text.label("play_next_day"), _on_next_day, true, 26)
	next.custom_minimum_size.x = 170
	_row.add_child(next)
	buttons.next = next


func _turner(text: String, by: int, on: bool) -> Button:
	var button: Button = Style.ui.button(text, _turn_page.bind(by), false, 24)
	button.disabled = not on
	return button


func _turn_page(by: int) -> void:
	_page += by
	refresh.call_deferred()


# --- acting ---

## Refreshed after the pressed button has finished its own signal. `focus`
## names the button to keep hold of, for keys and gamepad.
func _done(focus: String) -> void:
	var saved: bool = main.save()
	_after.call_deferred(focus, "" if saved else Text.format("play_save_failed", {"reason": main.save_error()}))


func _after(focus: String, problem: String) -> void:
	refresh()
	if problem != "":
		_note(_about, problem, Style.palette.bad)
		_left.reset_size()
	if buttons.has(focus) and not buttons[focus].disabled:
		buttons[focus].grab_focus()
	else:
		buttons.next.grab_focus()


func _on_job(job: String) -> void:
	main.run.set_job(main.run.current(), job)
	stage.views[0].walking = job in ["reflex", "endurance", "search"]
	_done(job)


func _on_feed(element: String) -> void:
	if main.run.feed(main.run.current(), element):
		stage.views[0].sculpted.connect(stage.views[0].roar, CONNECT_ONE_SHOT)
	_done("feed_" + element)


func _on_evolve(form: String) -> void:
	if main.run.evolve(main.run.current(), form):
		stage.views[0].sculpted.connect(stage.views[0].roar, CONNECT_ONE_SHOT)
	_done("next")


func _on_select(id: int) -> void:
	main.run.selected = id
	_choosing_mate = false
	_done("kaiju_%d" % id)


func _toggle_mates() -> void:
	_choosing_mate = not _choosing_mate
	refresh()
	buttons.breed.grab_focus.call_deferred()


func _on_mate(other: RefCounted) -> void:
	main.run.breed(main.run.current(), other)
	_choosing_mate = false
	_done("next")


func _on_next_day() -> void:
	_choosing_mate = false
	var job: String = main.run.current().job
	main.run.next_day()
	if job == "power":
		stage.views[0].attack()
	elif job == "guard":
		stage.views[0].roar()
	_done("next")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			stage.scroll(1.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			stage.scroll(-1.0)
	elif event is InputEventMouseMotion and _dragging:
		stage.drag(event.relative)
