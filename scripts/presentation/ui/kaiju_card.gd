extends PanelContainer
## The small card beside the chosen kaiju: what it is like and all that can be
## done with it. Its row of places does what dragging it does, for keys, pads
## and touch. It asks the play screen to act and registers its buttons there.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const GenesList = preload("res://scripts/presentation/ui/genes_list.gd")

const SMALL: int = 20
const WIDE: float = 372.0

var screen: Control
## "about", "genes" or "mates"
var page: String = "about"
var _box: VBoxContainer


func _init(owner_screen: Control) -> void:
	screen = owner_screen
	add_theme_stylebox_override("panel", Style.ui.panel_box(0.93, 16))
	custom_minimum_size.x = WIDE + 32
	_box = Style.ui.vbox(5)
	add_child(_box)


func fill(kaiju: RefCounted) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	if page == "genes":
		GenesList.fill(_box, kaiju.genome)
		_add("genes", Text.label("play_hide_genes"), screen.show_page.bind("about"))
	elif page == "mates":
		_fill_mates(kaiju)
	else:
		_fill_heading(kaiju)
		_fill_about(kaiju)
		_fill_places(kaiju)
		_fill_evolve(kaiju)
		_fill_feed(kaiju)
		_fill_actions(kaiju)
	reset_size()


func _add(key: String, text: String, action: Callable, primary: bool = false, into: Container = _box) -> Button:
	var button: Button = Style.ui.button(text, action, primary, SMALL)
	button.custom_minimum_size.y = 42
	into.add_child(button)
	screen.buttons[key] = button
	return button


func _note(text: String, colour: Variant = null) -> void:
	var label: Label = Style.ui.wrapped(text, SMALL, Style.palette.muted if colour == null else colour)
	label.custom_minimum_size.x = WIDE
	_box.add_child(label)


func _fill_heading(kaiju: RefCounted) -> void:
	var row: HBoxContainer = Style.ui.hbox(6)
	_box.add_child(row)
	_add("previous", "<", screen.step_choice.bind(-1), false, row)
	var title: Label = Style.ui.label(kaiju.genome.name, 30, Style.palette.accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	_add("following", ">", screen.step_choice.bind(1), false, row)
	_note(Text.format("play_subtitle", {"species": kaiju.species(), "generation": kaiju.genome.generation, "age": kaiju.age}), Style.palette.text)


func _fill_about(kaiju: RefCounted) -> void:
	for stat in Genes.STATS:
		_bar(Genes.data().stats[stat], kaiju.stat_value(stat), kaiju.ceiling(stat), "%d / %d" % [kaiju.stat_value(stat), kaiju.ceiling(stat)], Style.palette.accent)
	_bar(Text.label("play_tired"), kaiju.fatigue, 100, "%d%%" % kaiju.fatigue,
		Style.palette.good if kaiju.fatigue < 50 else (Style.palette.warn if kaiju.fatigue < 75 else Style.palette.bad))
	if not kaiju.is_adult():
		_bar(Text.label("play_growing"), kaiju.growth * 100.0, 100, "%d%%" % roundi(kaiju.growth * 100.0), Style.palette.accent)
	else:
		_bar(Text.label("play_training"), kaiju.training(), kaiju.capacity(), "%d%%" % roundi(kaiju.training() / kaiju.capacity() * 100.0), Style.palette.accent)
	_note(Text.format("play_likes", {"loves": Genes.data().stats[kaiju.loves()], "dislikes": Genes.data().stats[kaiju.dislikes()]}))
	if kaiju.has_peaked():
		_note(Text.label("play_peaked_final" if kaiju.next_forms().is_empty() else "play_peaked"), Style.palette.warn)
	var names: Array = kaiju.parents.map(func(id: int) -> String: return screen.main.run.find(id).genome.name if screen.main.run.find(id) != null else "?")
	if names.size() == 2:
		_note(Text.format("play_child_of", {"a": names[0], "b": names[1]}))


func _bar(title: String, value: float, most: float, text: String, colour: Color) -> void:
	var row: HBoxContainer = Style.ui.hbox(8)
	var label: Label = Style.ui.label(title, SMALL, Style.palette.muted)
	label.custom_minimum_size.x = 110
	row.add_child(label)
	var meter: ProgressBar = Style.ui.meter(value, most, 160, colour)
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(meter)
	row.add_child(Style.ui.label(text, SMALL))
	_box.add_child(row)


## Every place it can be sent, the present one lit.
func _fill_places(kaiju: RefCounted) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	_box.add_child(grid)
	var out: bool = kaiju.id in screen.main.run.party
	for job: String in Kaiju.JOBS + ["city"]:
		var block: String = screen.place_block(kaiju, job)
		var text: String
		if job == "city":
			text = Text.label("job_city") if block == "" else Text.format("job_city_not", {"why": Text.label(block)})
		elif job == "rest":
			text = Text.label("job_rest")
		else:
			text = Genes.data().stats[job]
			text += " (%s)" % Text.label("ground_full") if block != "" else " +%d" % screen.points(kaiju, job)
		var button: Button = _add(job, text, screen._on_job.bind(job), out if job == "city" else not out and kaiju.job == job, grid)
		button.custom_minimum_size = Vector2(WIDE * 0.5 - 2, 40)
		button.disabled = block != ""
	if out:
		_note(Text.label("play_going_out"), Style.palette.good)
	elif kaiju.too_tired_for(kaiju.job):
		_note(Text.label("play_will_rest"), Style.palette.warn)
	else:
		var together: Dictionary = screen.main.run.company(kaiju, kaiju.job)
		if together.kind != "":
			_note(Text.format("company_" + together.kind, {"name": together.partner.genome.name}), Style.palette.good)


## A button for each form it can take now, and a line on what the rest need.
func _fill_evolve(kaiju: RefCounted) -> void:
	var needs: Array[String] = []
	for id in kaiju.next_forms():
		if kaiju.can_evolve(id):
			_add("evolve_" + id, Text.format("play_evolve", {"form": Genes.form(id).name}), screen._on_evolve.bind(id), true)
			continue
		var short: Array = kaiju.missing(id).map(func(stat: String) -> String:
			return "%s %d" % [Genes.data().stats[stat], ceili(float(Genes.form(id).needs[stat]) * kaiju.ceiling(stat))])
		if short.is_empty():
			short.append(Text.label("play_grown_up"))
		needs.append(Text.format("play_form_needs", {"form": Genes.form(id).name, "needs": ", ".join(short)}))
	if not needs.is_empty():
		_note(Text.format("play_evolves", {"forms": "; ".join(needs)}))


func _fill_feed(kaiju: RefCounted) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	for id: String in Genes.data().elements:
		if screen.main.run.can_feed(kaiju, id):
			var button: Button = _add("feed_" + id, Text.format("play_feed_element", {"element": Genes.element(id).name, "cost": Balance.integer("feed_cost")}), screen._on_feed.bind(id), false, grid)
			button.custom_minimum_size = Vector2(WIDE * 0.5 - 2, 40)
	if grid.get_child_count() > 0:
		_box.add_child(grid)
	else:
		grid.free()


func _fill_actions(kaiju: RefCounted) -> void:
	var row: HBoxContainer = Style.ui.hbox(4)
	_box.add_child(row)
	_add("breed", Text.label("lab_breed"), screen.show_page.bind("mates"), false, row).disabled = not kaiju.is_adult()
	_add("genes", Text.label("lab_genes"), screen.show_page.bind("genes"), false, row)
	_add("look", Text.label("play_close" if screen.stage.focus == -1 else "play_paddock"), screen._toggle_close, false, row)
	for button: Button in row.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _fill_mates(kaiju: RefCounted) -> void:
	var run: RefCounted = screen.main.run
	_box.add_child(Style.ui.label(Text.format("breed_title", {"name": kaiju.genome.name}), 28, Style.palette.accent))
	var list: VBoxContainer = Style.ui.vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDE, minf((run.roster.size() - 1) * 48.0, 620.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	_box.add_child(scroll)
	for other: RefCounted in run.roster:
		if other == kaiju:
			continue
		var block: String = run.breeding_block(kaiju, other)
		_add("mate_%d" % other.id, "%s, %s" % [other.genome.name, other.species() if block == "" else Text.label(block)], screen._on_mate.bind(other), false, list).disabled = block != ""
	_add("cancel", Text.label("breed_cancel"), screen.show_page.bind("about"))
