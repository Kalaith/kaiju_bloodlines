extends PanelContainer
## The small card beside the chosen kaiju: what it is like, and feeding
## and breeding it. Where it goes is decided by dragging it. It asks the play screen to act and registers its buttons there.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const GenesList = preload("res://scripts/presentation/ui/genes_list.gd")

const SMALL: int = 20
const WIDE: float = 372.0

var screen: Control
## "about", "genes", "mates", "leave", or "parents": choosing who breeds, from the bar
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
	elif page == "leave":
		_fill_leave(kaiju)
	elif page == "parents":
		_fill_parents()
	else:
		_fill_heading(kaiju)
		_fill_about(kaiju)
		_fill_today(kaiju)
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
	_note(Text.format("fight_strength", {"strength": Style.short(kaiju.strength())}), Style.palette.accent)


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
	if not kaiju.gifts.is_empty():
		_note(Text.format("play_gifts", {"gifts": Style.gifts(kaiju)}), Style.palette.good)
	if kaiju.has_peaked():
		var final: bool = kaiju.is_at_the_edge()
		_note(Text.label("play_edge" if kaiju.can_ascend() else ("play_held" if final else "play_peaked")), Style.palette.good if kaiju.can_ascend() else Style.palette.warn)
	var names: Array = kaiju.parents.map(screen.main.run.name_of)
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


## What its place means for it today, where that is worth a word.
func _fill_today(kaiju: RefCounted) -> void:
	if kaiju.insight >= 1.0:
		_note(Text.format("play_insight", {"insight": floori(kaiju.insight)}))
	if kaiju.id in screen.main.run.party:
		_note(Text.label("play_going_out"), Style.palette.good)
	elif kaiju.too_tired_for(kaiju.job):
		_note(Text.label("play_will_rest"), Style.palette.warn)
	elif kaiju.job == "watch":
		_note(Text.label("play_watching"), Style.palette.good)
	else:
		var together: Dictionary = screen.main.run.company(kaiju, kaiju.job)
		if together.kind != "":
			_note(Text.format("company_" + together.kind, {"name": together.partner.genome.name}), Style.palette.good)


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
	_add("leave", Text.label("play_leave"), screen.show_page.bind("leave"))


## Sending it away for good. The page itself is the confirmation.
func _fill_leave(kaiju: RefCounted) -> void:
	var run: RefCounted = screen.main.run
	_box.add_child(Style.ui.label(Text.format("leave_title", {"name": kaiju.genome.name}), 28, Style.palette.accent))
	var block: String = Leaving.retire_block(run, kaiju)
	_note(Text.format("leave_retire_text", {"worth": Style.percent(Leaving.worth(kaiju))}), Style.palette.text)
	if block != "":
		_note(Text.label(block), Style.palette.warn)
	_add("retire", Text.label("leave_retire"), screen._on_leave.bind(kaiju, true)).disabled = block != ""
	_note(Text.label("leave_exile_text"), Style.palette.text)
	block = Leaving.block(run)
	if block != "":
		_note(Text.label(block), Style.palette.warn)
	_add("exile", Text.label("leave_exile"), screen._on_leave.bind(kaiju, false)).disabled = block != ""
	_add("cancel", Text.label("breed_cancel"), screen.show_page.bind("about"))


func _fill_parents() -> void:
	var run: RefCounted = screen.main.run
	_fill_choice(Text.label("breed_first"), run.roster, "parent_", run.parent_block, screen._on_parent)


func _fill_mates(kaiju: RefCounted) -> void:
	var run: RefCounted = screen.main.run
	var others: Array = run.roster.filter(func(other: RefCounted) -> bool: return other != kaiju)
	_fill_choice(Text.format("breed_title", {"name": kaiju.genome.name}), others, "mate_", run.breeding_block.bind(kaiju), screen._on_mate)


## A list of kaiju to choose one from; `block` says why one cannot be.
func _fill_choice(title: String, from: Array, key: String, block: Callable, chosen: Callable) -> void:
	_box.add_child(Style.ui.label(title, 28, Style.palette.accent))
	var list: VBoxContainer = Style.ui.vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDE, minf(from.size() * 48.0, 620.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	_box.add_child(scroll)
	for other: RefCounted in from:
		var why: String = block.call(other)
		_add(key + str(other.id), "%s, %s" % [other.genome.name, other.species() if why == "" else Text.label(why)], chosen.bind(other), false, list).disabled = why != ""
	_add("cancel", Text.label("breed_cancel"), screen.cancel_breeding)
