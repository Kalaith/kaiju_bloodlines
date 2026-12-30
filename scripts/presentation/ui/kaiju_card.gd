extends PanelContainer
## The right-hand card shows the selected kaiju and its actions.
## It registers its buttons with the play screen and asks it to act.
const Machines = preload("res://scripts/rules/machines.gd")
const Facilities = preload("res://scripts/rules/facilities.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Book = preload("res://scripts/rules/book.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const PairPlan = preload("res://scripts/presentation/ui/pair_plan.gd")
const Mood = preload("res://scripts/rules/mood.gd")
const GenesList = preload("res://scripts/presentation/ui/genes_list.gd")

const MarketLetter = preload("res://scripts/presentation/ui/market_letter.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")

const SMALL: int = 20
const WIDE: float = 372.0

var screen: Control
## "about", "genes", "essence", "mates", "plan" (what two would pass on), "leave", "wilds", or "parents": choosing who breeds, from the bar
var page: String = "about"
## Whom the chosen one would have a child with, on the page "plan".
var mate: int = 0
var _box: VBoxContainer
var _details: ScrollContainer
var _content: VBoxContainer


func _init(owner_screen: Control) -> void:
	screen = owner_screen
	add_theme_stylebox_override("panel", Style.ui.panel_box(0.93, 16))
	custom_minimum_size.x = WIDE + 32


func fill(kaiju: RefCounted) -> void:
	if _box != null:
		remove_child(_box)
		_box.queue_free()
	# Assemble off tree so each button enters once, after its parent is final.
	_box = Style.ui.vbox(5)
	_details = null
	_content = null
	if page == "rename":
		_fill_rename(kaiju)
	elif page == "genes":
		var run: RefCounted = screen.main.run
		GenesList.fill(_box, kaiju.genome, func(slot: String) -> bool: return not Knowledge.hidden_gene(run, kaiju, slot), Knowledge.SCALES in run.machines, Knowledge.organ(run, kaiju), kaiju.parts(), run.seen, run.firsts)
		var title: Label = _box.get_child(0)
		title.text += " · " + Style.resident(kaiju, run.living())
		title.tooltip_text = title.text
		title.mouse_filter = Control.MOUSE_FILTER_PASS
		title.clip_text = true
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_add("genes", Text.label("play_hide_genes"), screen.show_page.bind("about"))
	elif page == "essence":
		_fill_heading(kaiju)
		_fill_wound(kaiju)
		_fill_blend(kaiju)
		_fill_hardened(kaiju)
		_facility_link(kaiju)
		_add("essence", Text.label("play_hide_genes"), screen.show_page.bind("about"))
	elif page == "mates":
		_fill_mates(kaiju)
	elif page == "plan":
		PairPlan.fill(_box, screen.main.run, kaiju, screen.main.run.anyone(mate))
		_add("lay", Text.label("plan_lay"), screen._on_lay, true)
		_add("cancel", Text.label("breed_cancel"), screen.cancel_breeding)
	elif page == "leave":
		_fill_leave(kaiju)
	elif page == "wilds":
		_fill_wilds(kaiju)
	elif page == "parents":
		_fill_parents()
	else:
		_fill_heading(kaiju)
		_fill_about(kaiju)
		_fill_blend(kaiju)
		_fill_today(kaiju)
		_fill_actions(kaiju)
	if page in ["about", "genes", "essence"]:
		_frame_details(2 if page == "about" else 1)
	add_child(_box)
	_fit_details()
	reset_size()


## Keep the first row and actions fixed. Only the intervening details can scroll.
func _frame_details(actions: int) -> void:
	var rows: Array = _box.get_children()
	_details = ScrollContainer.new()
	_details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# A disappearing scrollbar changes line wraps and can cause a resize loop.
	_details.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_details.follow_focus = true
	_content = Style.ui.vbox(5)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.add_child(_content)
	for row: Control in rows.slice(1, rows.size() - actions):
		row.reparent(_content, false)
	_box.add_child(_details)
	_box.move_child(_details, 1)
	_content.minimum_size_changed.connect(_fit_details, CONNECT_DEFERRED)


func _fit_details() -> void:
	if _details == null:
		return
	var fixed: float = _box.get_theme_constant("separation") * (_box.get_child_count() - 1)
	for row: Control in _box.get_children():
		if row != _details:
			fixed += row.get_combined_minimum_size().y
	# Leave room above the action bar and for the panel margins.
	var available: float = 960.0 - 32.0 - fixed
	var height: float = minf(available, ceilf(_content.get_combined_minimum_size().y))
	if _details.custom_minimum_size.y != height:
		_details.custom_minimum_size.y = height
		reset_size()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _details == null or not _details.get_v_scroll_bar().visible:
		return
	var direction: int = int(event.is_action_pressed("ui_page_down", true)) - int(event.is_action_pressed("ui_page_up", true))
	if direction != 0:
		_details.scroll_vertical += direction * maxi(1, int(_details.size.y) - 32)
		get_viewport().set_input_as_handled()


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


## The same with a sign before it.
func _signed(sign: String, text: String, colour: Color) -> void:
	var row: HBoxContainer = Style.ui.hbox(8)
	row.add_child(Icon.of(sign, 26.0, Icon._own_colour(Genes.makeup(screen.main.run.current().element())[0])))
	var label: Label = Style.ui.wrapped(text, SMALL, colour)
	label.custom_minimum_size.x = WIDE - 34
	row.add_child(label)
	_box.add_child(row)


func _fill_heading(kaiju: RefCounted) -> void:
	var row: HBoxContainer = Style.ui.hbox(6)
	_box.add_child(row)
	_add("previous", "<", screen.step_choice.bind(-1), false, row)
	var full: String = Style.resident(kaiju, screen.main.run.living())
	var title: Label = Style.ui.label(full, 30, Style.palette.accent)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = full
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	_add("following", ">", screen.step_choice.bind(1), false, row)
	_note(Text.counted("play_subtitle", {"species": kaiju.species(), "generation": kaiju.genome.generation, "age": kaiju.age}, "age"), Style.palette.text)
	var sign: Control = Icon.of(kaiju.element(), 26.0)
	row.add_child(sign)
	row.move_child(sign, 1)
	if Book.title(kaiju) != "":
		_note("%s %s" % [kaiju.genome.name, Book.title(kaiju)], Style.palette.good)
	var kept: String = MarketLetter.keepsakes(screen.main.run, kaiju.id)
	if kept != "":
		_note(kept, Style.palette.good)
	var strength: HBoxContainer = Style.ui.hbox(6)
	_box.add_child(strength)
	strength.add_child(Style.ui.label(Text.format("fight_strength", {"strength": Style.short(kaiju.strength())}), SMALL, Style.palette.accent))
	strength.add_child(Style.ui.spacer())
	var rename_button: Button = _add("rename", Text.label("play_rename"), _begin_rename, false, strength)
	rename_button.custom_minimum_size.y = 32
	_fill_mood(kaiju)


func _begin_rename() -> void:
	page = "rename"
	screen._after.call_deferred("rename_field")


func _fill_rename(kaiju: RefCounted) -> void:
	_note(Text.format("rename_title", {"name": kaiju.genome.name}), Style.palette.accent)
	var field := LineEdit.new()
	field.max_length = Kaiju.NAME_LIMIT
	field.text = kaiju.genome.name
	field.custom_minimum_size = Vector2(WIDE, 54)
	field.add_theme_font_size_override("font_size", 24)
	field.add_theme_color_override("font_color", Style.palette.text)
	field.add_theme_stylebox_override("normal", Style.ui.box(Style.palette.button_fill, Style.palette.line, 8, 10))
	field.add_theme_stylebox_override("focus", Style.ui.box(Color.TRANSPARENT, Style.palette.accent, 8, 10))
	field.select_all_on_focus = true
	field.clear_button_enabled = true
	_box.add_child(field)
	screen.buttons.rename_field = field
	_note(Text.format("rename_hint", {"limit": Kaiju.NAME_LIMIT}))
	var actions: HBoxContainer = Style.ui.hbox(8)
	_box.add_child(actions)
	_add("cancel", Text.label("breed_cancel"), _cancel_rename, false, actions).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var save: Button = _add("save_name", Text.label("rename_save"), _save_name.bind(kaiju, field), true, actions)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(func(value: String) -> void: save.disabled = not Kaiju.valid_name(value))
	field.text_submitted.connect(func(_value: String) -> void: _save_name(kaiju, field))


func _save_name(kaiju: RefCounted, field: LineEdit) -> void:
	if page == "rename" and screen.main.run.rename_kaiju(kaiju, field.text):
		page = "about"
		screen._done("rename")


func _cancel_rename() -> void:
	page = "about"
	screen._after.call_deferred("rename")


func _input(event: InputEvent) -> void:
	# The settings may lie over it.
	if is_visible_in_tree() and page == "rename" and not screen.main.settings_host.is_open() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel_rename()


func _has(machine: String) -> bool:
	return machine in screen.main.run.machines


## What it is up to, when that is worth a word.
func _fill_mood(kaiju: RefCounted) -> void:
	var run: RefCounted = screen.main.run
	var now: Dictionary = Mood.of(run, kaiju)
	if now.mood != Mood.CALM:
		var other: String = run.name_of(now.with) if now.with != 0 else now.name
		_note(Text.format("mood_" + now.mood + ("_with" if now.with != 0 else ""), {"name": other}), Style.palette.warn if now.mood in [Mood.SULK, Mood.GRIEF] else Style.palette.text)


func _fill_about(kaiju: RefCounted) -> void:
	var measured: bool = _has(Knowledge.SCALES)
	if measured:
		for stat in Genes.STATS:
			_bar(Genes.data().stats[stat], kaiju.stat_value(stat), kaiju.ceiling(stat), "%d / %d" % [kaiju.stat_value(stat), kaiju.ceiling(stat)], Style.palette.accent, stat)
	else:
		var row: HBoxContainer = Style.ui.hbox(6)
		for stat in Genes.STATS:
			row.add_child(Icon.of(stat))
			var much: Label = Style.ui.label(str(kaiju.stat_value(stat)), 22)
			much.custom_minimum_size.x = 54
			row.add_child(much)
		_box.add_child(row)
		_note(Text.format("play_potential", {"word": Text.label(Knowledge.word(Knowledge.overall(kaiju.genome)))}))
	_bar(Text.label("play_tired"), kaiju.fatigue, 100, "%d%%" % kaiju.fatigue,
		Style.palette.good if kaiju.fatigue < 50 else (Style.palette.warn if kaiju.fatigue < 75 else Style.palette.bad))
	_fill_wound(kaiju)
	if not kaiju.is_adult():
		_bar(Text.label("play_growing"), kaiju.growth * 100.0, 100, "%d%%" % roundi(kaiju.growth * 100.0), Style.palette.accent)
	elif measured:
		_bar(Text.label("play_training"), kaiju.training(), kaiju.capacity(), "%d%%" % roundi(kaiju.training() / kaiju.capacity() * 100.0), Style.palette.accent)
	_fill_tastes(kaiju)
	for power: String in kaiju.powers():
		_signed(power, Text.format("play_power", {"power": Powers.title(power, kaiju.element()), "text": Powers.data().powers[power].text}), Style.palette.good)
	_fill_organs(kaiju)
	if not kaiju.is_adult() and Powers.is_power(kaiju.organ()) and Knowledge.organ(screen.main.run, kaiju):
		_note(Text.format("play_power_asleep", {"power": Powers.title(kaiju.organ(), kaiju.element())}), Style.palette.good)
	if kaiju.legend != "":
		_note("%s %s" % [Legends.one(kaiju.legend).name, Legends.one(kaiju.legend).text], Style.palette.accent)
	elif Legends.near(screen.main.run, kaiju) != "":
		_note(Legends.one(Legends.near(screen.main.run, kaiju)).hint, Style.palette.warn)
	if kaiju.is_near_rare_form():
		_note(Text.label("play_near_rare"), Style.palette.warn)
	if not kaiju.gifts.is_empty():
		_note(Text.format("play_gifts", {"gifts": Style.gifts(kaiju)}), Style.palette.good)
	if kaiju.has_peaked():
		var final: bool = kaiju.is_at_the_edge()
		_note(Text.label("play_edge" if kaiju.can_ascend() else ("play_held" if final else "play_peaked")), Style.palette.good if kaiju.can_ascend() else Style.palette.warn)
	var names: Array = kaiju.parents.map(func(id: int) -> String: return screen.main.run.name_of(id) if id > 0 else Text.label("play_wild_parent"))
	if kaiju.found != "":
		_note(Text.format("play_found", {"place": Wilds.data().regions[kaiju.found].name}))
	if names.size() == 2:
		_note(Text.format("play_child_of", {"a": names[0], "b": names[1]}))


## Organs that work quietly, and what they do for it.
func _fill_organs(kaiju: RefCounted) -> void:
	if not kaiju.is_adult():
		return
	var quiet: Array = [kaiju.organ(), kaiju.second_organ()].filter(func(id: String) -> bool: return id != "none" and not Powers.is_power(id))
	if quiet.is_empty():
		return
	var names: String = Genes.part_name(Powers.SLOT, quiet[0]) + (" x2" if quiet.count(quiet[0]) == 2 else "")
	if quiet.size() == 2 and quiet[0] != quiet[1]:
		names += ", " + Genes.part_name(Powers.SLOT, quiet[1])
	_note(Text.format("play_organs", {"organs": names, "text": Parts.one(Powers.SLOT, quiet[0]).text}), Style.palette.good)


## What it likes, as far as it has been tried.
func _fill_tastes(kaiju: RefCounted) -> void:
	var told: Array[String] = []
	if Knowledge.tried(kaiju, kaiju.loves()):
		told.append(Text.format("play_loves", {"stat": Genes.data().stats[kaiju.loves()]}))
	if Knowledge.tried(kaiju, kaiju.dislikes()):
		told.append(Text.format("play_dislikes", {"stat": Genes.data().stats[kaiju.dislikes()]}))
	if not told.is_empty():
		_note(" ".join(told))


func _fill_wound(kaiju: RefCounted) -> void:
	if kaiju.wound >= 1.0:
		_bar(Text.label("play_hurt"), kaiju.wound, 100, "%d%%" % roundi(kaiju.wound), Style.palette.bad)


## What it is made of, as one bar of its elements' colours, and what that does.
func _fill_blend(kaiju: RefCounted) -> void:
	if not _has(Knowledge.METER):
		_guess_blend(kaiju)
		return
	var bar: HBoxContainer = Style.ui.hbox(0)
	bar.custom_minimum_size = Vector2(WIDE, 12)
	var told: Array[String] = []
	for id: String in Attune.order(kaiju.blend):
		var share: int = roundi(kaiju.blend[id] * 100.0)
		if share < 2:
			continue
		var piece := ColorRect.new()
		piece.color = Color(Genes.element(id).glow)
		piece.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		piece.size_flags_stretch_ratio = share
		bar.add_child(piece)
		told.append(Text.format("play_blend_part", {"element": Genes.element(id).name, "share": share}))
	_box.add_child(bar)
	_note(", ".join(told), Style.palette.text)
	if Attune.is_changing(kaiju):
		_note(Text.label("play_changing"), Style.palette.warn)
	if kaiju.elemental() >= 1.01:
		_note(Text.format("play_strong", {"element": Genes.element(kaiju.element()).name, "worth": Style.percent(kaiju.elemental() - 1.0)}), Style.palette.good)


## The same without a meter: only what anyone could see.
func _guess_blend(kaiju: RefCounted) -> void:
	var main: String = Genes.element(Attune.order(kaiju.blend)[0]).name
	var stirs: bool = kaiju.blend.values().max() < 0.98
	_note(Text.format("play_blend_mixed" if stirs else "play_blend_pure", {"element": main}))
	if Attune.is_changing(kaiju):
		_note(Text.label("play_changing"), Style.palette.warn)
	if kaiju.manifest() != "" and kaiju.elemental() >= 1.01:
		_note(Text.format("play_strong_vague", {"element": Genes.element(kaiju.element()).name}), Style.palette.good)


func _fill_hardened(kaiju: RefCounted) -> void:
	if not _has(Knowledge.METER):
		return
	var hardened: Array[String] = []
	for id: String in kaiju.genome.resist:
		if kaiju.genome.resist[id] >= 0.01:
			hardened.append(Text.format("play_blend_part", {"element": Genes.element(id).name, "share": roundi(kaiju.genome.resist[id] * 100.0)}))
	if not hardened.is_empty():
		_note(Text.format("play_resist", {"list": ", ".join(hardened)}))


func _bar(title: String, value: float, most: float, text: String, colour: Color, sign: String = "") -> void:
	var row: HBoxContainer = Style.ui.hbox(8)
	if sign != "":
		row.add_child(Icon.of(sign, 20.0))
	var label: Label = Style.ui.label(title, SMALL, Style.palette.muted)
	label.custom_minimum_size.x = 110 if sign == "" else 82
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
	if kaiju.id == screen.main.run.guest:
		_note(Text.label("market_today"), Style.palette.good)
	elif kaiju.id in screen.main.run.party:
		_note(Text.label("play_going_out"), Style.palette.good)
	elif screen.main.run.too_tired(kaiju, kaiju.job):
		_note(Text.label("play_will_rest"), Style.palette.warn)
	elif kaiju.job in Machines.FACILITIES:
		if kaiju.job == "academy":
			var count: int = Facilities.students(screen.main.run, kaiju)
			_note(Text.format("facility_students", {"count": count}) if count else Text.label("facility_no_students"))
		if screen.main.run.infusions.has(kaiju.job):
			_note(Text.infusion(screen.main.run.infusions[kaiju.job]), Style.palette.accent)
		elif kaiju.job == "treatment":
			_note(Text.label("facility_needs_dose"), Style.palette.warn)
		_facility_link(kaiju)
	elif kaiju.job == "watch":
		_note(Text.label("play_watching"), Style.palette.good)
	else:
		var together: Dictionary = screen.main.run.company(kaiju, kaiju.job)
		if together.kind != "":
			_note(Text.format("company_" + together.kind, {"name": together.partner.genome.name}), Style.palette.good)


func _facility_link(kaiju: RefCounted) -> void:
	var place: String = kaiju.job
	if place in Machines.FACILITIES and not screen.main.run.is_out(kaiju.id):
		_add("visit_" + place, Text.format("facility_visit", {"name": Machines.one(place).name}), screen.open_machines.bind(place))
	elif page == "essence":
		_note(Text.label("facility_help"))
		_add("facilities", Text.label("machines_facilities"), screen.open_machines.bind("facilities"))


func _fill_actions(kaiju: RefCounted) -> void:
	var row: HBoxContainer = Style.ui.hbox(4)
	_box.add_child(row)
	_add("breed", Text.label("lab_breed"), screen.show_page.bind("mates"), false, row).disabled = not kaiju.is_adult()
	_add("genes", Text.label("lab_genes"), screen.show_page.bind("genes"), false, row)
	_add("look", Text.label("play_close" if screen.stage.focus == -1 else "play_paddock"), screen._toggle_close, false, row)
	for button: Button in row.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row = Style.ui.hbox(4)
	_box.add_child(row)
	_add("essence", Text.label("play_essence"), screen.show_page.bind("essence"), false, row).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add("family", Text.label("book_family"), screen.main.open_book, false, row).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add("leave", Text.label("play_leave"), screen.show_page.bind("leave"), false, row).size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Sending it away for good. The page itself is the confirmation.
func _fill_leave(kaiju: RefCounted) -> void:
	var run: RefCounted = screen.main.run
	_box.add_child(Style.ui.label(Text.format("leave_title", {"name": kaiju.genome.name}), 28, Style.palette.accent))
	var terms: Dictionary = {"name": kaiju.genome.name, "count": Balance.integer("meadow.eggs"), "worth": Style.percent(Leaving.worth(kaiju))}
	var departure: String = Leaving.block(run)
	if departure != "":
		_note(Text.label(departure), Style.palette.warn)
	var block: String = Leaving.retire_block(run, kaiju)
	_note(Text.format("leave_retire_text", terms), Style.palette.text)
	if block != "" and block != departure:
		_note(Text.label(block), Style.palette.warn)
	_add("retire", Text.label("leave_retire"), screen._on_leave.bind(kaiju, true)).disabled = block != ""
	_note(Text.format("leave_meadow_text", terms), Style.palette.text)
	if not Meadow.has_room(run):
		_note(Text.label("leave_meadow_full"), Style.palette.warn)
	_add("meadow", Text.label("leave_meadow"), screen._on_leave.bind(kaiju, true, true)).disabled = block != "" or not Meadow.has_room(run)
	_note(Text.format("leave_exile_text", terms), Style.palette.text)
	_add("exile", Text.label("leave_exile"), screen._on_leave.bind(kaiju, false)).disabled = departure != ""
	_add("cancel", Text.label("breed_cancel"), screen.show_page.bind("about"))


## Asked when it is dropped at the trail into the wilds, as many never return.
func _fill_wilds(kaiju: RefCounted) -> void:
	var title: Label = Style.ui.wrapped(Text.format("wilds_ask", {"name": kaiju.genome.name}), 28, Style.palette.accent)
	title.custom_minimum_size.x = WIDE
	_box.add_child(title)
	_note(Text.counted("wilds_text", {"days": int(Wilds.data().days), "name": kaiju.genome.name}, "days"), Style.palette.text)
	_note(Text.format("wilds_risk", {"risk": Style.percent(Wilds.risk(kaiju)), "name": kaiju.genome.name}), Style.palette.bad)
	_note(Text.label("wilds_prize"), Style.palette.good)
	_note(Text.label("wilds_where"), Style.palette.accent)
	for region: String in Wilds.data().regions:
		var place: Dictionary = Wilds.data().regions[region]
		_add("wilds_" + region, Text.format("wilds_to", {"place": place.name}), screen._on_wilds.bind(kaiju, region)).disabled = Wilds.block(screen.main.run, kaiju) != ""
		_note(place.tracks)
	_add("cancel", Text.label("breed_cancel"), screen.show_page.bind("about"))


func _fill_parents() -> void:
	var run: RefCounted = screen.main.run
	_fill_choice(Text.label("breed_first"), run.roster, "parent_", run.parent_block, screen._on_parent)


func _fill_mates(kaiju: RefCounted) -> void:
	var run: RefCounted = screen.main.run
	var others: Array = run.breeders().filter(func(other: RefCounted) -> bool: return other != kaiju)
	_fill_choice(Text.format("breed_title", {"name": Style.resident(kaiju, run.living())}), others, "mate_", run.breeding_block.bind(kaiju), screen._on_mate)


## A list of kaiju to choose one from; `block` says why one cannot be.
func _fill_choice(title: String, from: Array, key: String, block: Callable, chosen: Callable) -> void:
	var heading: Label = Style.ui.wrapped(title, 24, Style.palette.accent)
	heading.custom_minimum_size.x = 460
	_box.add_child(heading)
	var list: VBoxContainer = Style.ui.vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	_box.add_child(scroll)
	for other: RefCounted in from:
		var why: String = block.call(other)
		var full: String = Style.resident(other, screen.main.run.living())
		var state: String = other.species() if why == "" else Text.label(why)
		var caption: String = "%s, %s" % [Style.compact(full, SMALL, 208), state]
		var choice: Button = _add(key + str(other.id), caption, chosen.bind(other), false, list)
		choice.tooltip_text = "%s, %s" % [full, state]
		choice.disabled = why != ""
	scroll.custom_minimum_size = Vector2(WIDE, minf(list.get_combined_minimum_size().y, 620.0))
	_add("cancel", Text.label("breed_cancel"), screen.cancel_breeding)
