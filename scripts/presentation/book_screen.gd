extends Control
## The bloodline book: a family tree around one kaiju, the houses, mutations and
## firsts. Everyone on a page is a button that goes to their place in the tree.
const FateMark = preload("res://scripts/presentation/ui/fate_mark.gd")
const Portraits = preload("res://scripts/presentation/kaiju/portraits.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Life = preload("res://scripts/rules/life.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const MarketLetter = preload("res://scripts/presentation/ui/market_letter.gd")
const Book = preload("res://scripts/rules/book.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const Looks = preload("res://scripts/rules/looks.gd")
const Notes = preload("res://scripts/rules/notes.gd")
const NoteEditor = preload("res://scripts/presentation/ui/note_editor.gd")
const Variations = preload("res://scripts/rules/variations.gd")

const TABS: Array[String] = ["family", "houses", "mutations", "legends", "firsts"]
const SMALL: int = 20
const TOP: float = 112.0
## Generations above the one in the middle, nearest first: [width, height, step].
const ROWS: Array = [[360.0, 84.0, 640.0], [300.0, 84.0, 460.0], [222.0, 84.0, 234.0], [112.0, 46.0, 117.0]]
const LINE: Color = Color(0.91, 0.76, 0.44, 0.45)

const PAGE_SIZE: int = 10
const START_ANGLE: float = 0.55
var _choices: Array[int] = []
var _pins: Array[int] = []
var _portraits: Array[Node] = []
var _angle: float = START_ANGLE
var _offset: int = 0
var _siblings: bool = false
var _close: bool = false
var _replay_id: String = ""
var main: Node
var book: RefCounted
var tab: String = "family"
## Who is in the middle of the tree.
var centre: int = 0
## Who was in the middle before, to find the way back, or 0.
var _came_from: int = 0
var _counts: Dictionary = {}
var buttons: Dictionary = {}
var _page: Control
var _tabs: HBoxContainer
## Pairs of points to draw between, below the cards, and those that lead back.
var _lines: Array[PackedVector2Array] = []
var _way_back: Array[PackedVector2Array] = []


func _init(owner_main: Node, id: int) -> void:
	main = owner_main
	centre = id
	name = "BookScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	Style.ui.backdrop(self)
	book = Book.of(main.run)
	for page: Dictionary in book.pages.values():
		_counts[page.name] = _counts.get(page.name, 0) + 1
	var row: HBoxContainer = Style.ui.hbox(10)
	row.position = Vector2(40, 24)
	row.size.x = 1840
	add_child(row)
	row.add_child(Style.ui.label(Text.label("book_title"), 40, Style.palette.accent))
	row.add_child(Style.ui.spacer())
	_tabs = Style.ui.hbox(10)
	row.add_child(_tabs)
	open(tab)


## `focus` is the button to hold on to; the page's own tab without one.
func open(which: String, focus: String = "") -> void:
	tab = which
	_portraits.clear()
	buttons.clear()
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	for one: String in TABS:
		_register(one, _tabs, Style.ui.button(Text.label("book_" + one), open.bind(one), one == tab, 22))
	_register("back", _tabs, Style.ui.button(Text.label("book_back"), back, false, 22))
	if _page != null:
		remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_lines.clear()
	_way_back.clear()
	_page.draw.connect(_draw_lines)
	match tab:
		"family":
			_fill_family()
		"houses":
			_fill_houses()
		"mutations":
			_fill_mutations()
		"legends":
			_fill_legends()
		"compare":
			_fill_comparison()
		"replay":
			_fill_replay()
		"looks":
			_fill_looks()
		"firsts":
			_fill_firsts()
	# The button that was pressed is gone with the old page.
	buttons.get(focus, buttons.get(tab, buttons.back)).grab_focus()


func go_to(id: int, focus: String = "") -> void:
	if id != centre:
		_came_from = centre
	centre = id
	open("family", "go_%d" % id if focus == "" else focus)


func _register(key: String, into: Control, button: Button) -> Button:
	into.add_child(button)
	buttons[key] = button
	return button


func _draw_lines() -> void:
	for line in _lines:
		_page.draw_polyline(line, LINE, 3.0, true)
	for line in _way_back:
		_page.draw_polyline(line, Style.palette.accent, 5.0, true)


# --- family ---

func _display(one: Dictionary) -> String:
	return Style.numbered(one.id, one.name) if _counts[one.name] > 1 else one.name


## One of the family as a button in its element's colour, dim once it is gone.
func _card(id: int, size: Vector2, wordy: bool = true, selected: bool = false) -> Button:
	var one: Dictionary = book.pages[id]
	var font_size: int = (19 if size.x > 230.0 else 16) if wordy else 15
	if selected:
		font_size = 25
	var width: float = size.x - (size.y + 12 if size.y >= 64 else 18)
	var mark: String = FateMark.OF.get(one.how, "")
	var viewed: bool = id == _came_from and tab == "family" and not selected
	var text: String = Style.compact(_display(one), font_size, width - (22.0 if mark != "" else 0.0))
	if wordy:
		text += "\n" + (Text.label("book_viewed") if viewed else one.kaiju.species())
	var card: Button = Style.ui.button(text, go_to.bind(id), false, font_size)
	card.clip_text = true
	card.custom_minimum_size = size
	var colour := Color(Genes.element(one.kaiju.element()).glow)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box: StyleBoxFlat = Style.ui.button_box(state, false)
		box.border_color = colour if book.is_living(id) else Color(colour, 0.35)
		box.set_border_width_all(2)
		if viewed or state == "focus":
			box.border_color = Style.palette.accent
			box.set_border_width_all(4)
			box.bg_color = box.bg_color.lightened(0.08)
		box.border_width_left = 8
		box.set_content_margin_all(4)
		box.content_margin_left = 12.0 if size.y < 64.0 else size.y + 6.0
		if mark != "":
			box.content_margin_right = 24.0
		card.add_theme_stylebox_override(state, box)
	if not book.is_living(id):
		card.add_theme_color_override("font_color", Style.palette.muted)
	card.size = size
	if mark != "":
		var sign: Control = FateMark.of(mark, 18.0 if size.y >= 64.0 else 14.0)
		sign.position = Vector2(size.x - sign.size.x - 7.0, 6.0)
		card.add_child(sign)
	if size.y >= 64.0:
		var face := TextureRect.new()
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.position = Vector2(10, 3)
		face.size = Vector2.ONE * (size.y - 6.0)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not book.is_living(id):
			face.modulate = Color(1, 1, 1, 0.5)
		card.add_child(face)
		main.portraits.ask(one.kaiju, face)
	card.tooltip_text = "%s, %s. %s" % [_display(one), one.kaiju.species(), _fate(one)]
	buttons["go_%d" % id] = card
	return card


func _fill_family() -> void:
	# From the oldest generation down, only as many as there are.
	var above: Array = [[centre]]
	while above.size() <= ROWS.size():
		var next: Array = []
		for id: int in above[-1]:
			var pair: Array = [] if id == 0 else book.parents(id)
			next.append_array(pair if pair.size() == 2 else ([pair[0], 0] if pair.size() == 1 else [0, 0]))
		if next.all(func(id: int) -> bool: return id == 0):
			break
		above.append(next)
	var y: float = TOP
	var middles: Dictionary = {}
	for level in range(above.size() - 1, 0, -1):
		var row: Array = ROWS[level - 1]
		for i in range(above[level].size()):
			var x: float = 960.0 + (i - (above[level].size() - 1) * 0.5) * row[2]
			middles[[level, i]] = Vector2(x, y)
			if above[level][i] != 0:
				var card: Button = _card(above[level][i], Vector2(row[0], row[1]), level < 4)
				card.position = Vector2(x - row[0] * 0.5, y)
				_page.add_child(card)
		y += row[1] + 28.0
	middles[[0, 0]] = Vector2(960.0, y)
	for level in range(1, above.size()):
		for i in range(above[level].size()):
			if above[level][i] != 0:
				_join(middles[[level, i]] + Vector2(0, ROWS[level - 1][1]), middles[[level - 1, i / 2]], level == 1 and above[level][i] == _came_from)
	_fill_middle(y)


## A line from someone's lower edge to a child's upper one.
func _join(from: Vector2, to: Vector2, back: bool = false) -> void:
	var half: float = to.y - 14.0
	(_way_back if back else _lines).append(PackedVector2Array([from, Vector2(from.x, half), Vector2(to.x, half), to]))


func _fill_middle(y: float) -> void:
	var one: Dictionary = book.pages[centre]
	var card: Button = _card(centre, Vector2(440, 84), true, true)
	card.position = Vector2(740, y)
	card.add_theme_color_override("font_color", Style.palette.accent)
	_page.add_child(card)
	var living: Array = book.pages.keys().filter(func(id: int) -> bool: return book.pages[id].how == Book.HERE)
	var at: int = living.find(centre)
	for way: int in [-1, 1]:
		var turn: Button = _register("previous" if way < 0 else "next", _page, Style.ui.button("<" if way < 0 else ">", go_to.bind(living[posmod(at + way if at >= 0 else 0, living.size())], "previous" if way < 0 else "next"), false, 24))
		turn.position = Vector2(960.0 + way * 260.0 - 24.0, y + 14.0)
		turn.size = Vector2(48, 56)
		turn.tooltip_text = Text.label("book_living")
	if not book.parents(centre).is_empty() or not one.children.is_empty():
		var compare: Button = _register("compare", _page, Style.ui.button(Text.label("book_compare"), _compare, false, 22))
		compare.position = Vector2(1300, y + 14)
	if book.siblings(centre).size() > 1:
		var siblings: Button = _register("siblings", _page, Style.ui.button(Text.label("book_siblings"), _compare.bind(true), false, 22))
		siblings.position = Vector2(1580, y + 14)
	_note_button("note", Notes.of_kaiju(centre), Text.format("note_kaiju", {"name": _display(one)})).position = Vector2(230, y + 14)
	var looks: Button = _register("looks", _page, Style.ui.button(Text.label("book_looks"), _look_back, false, 22))
	looks.position = Vector2(430, y + 14)
	looks.size = Vector2(200, 56)
	_fill_life(one, y + 110.0)
	_fill_children(one, y + 84.0)
	_fill_key()


## What the signs on the cards mean, beside the title.
func _fill_key() -> void:
	var row: HBoxContainer = Style.ui.hbox(8)
	row.position = Vector2(520, 38)
	_page.add_child(row)
	for mark: String in ["died", "left", "meadow"]:
		row.add_child(FateMark.of(mark))
		row.add_child(Style.ui.label(Text.label("book_mark_" + mark) + "   ", SMALL, Style.palette.muted))


## The life of whoever is in the middle, in a panel on the left.
func _fill_life(one: Dictionary, y: float) -> void:
	var panel: PanelContainer = Style.ui.panel(0.92, 16)
	panel.position = Vector2(40, y)
	panel.custom_minimum_size.x = 560
	_page.add_child(panel)
	var box: VBoxContainer = Style.ui.vbox(5)
	panel.add_child(box)
	var kaiju: RefCounted = one.kaiju
	var title: String = Book.title(kaiju)
	var heading: Label = Style.ui.wrapped(_display(one) + ("" if title == "" else " " + title), 28, Style.palette.accent)
	heading.custom_minimum_size.x = 520
	box.add_child(heading)
	_words(box, Text.counted("book_life", {"generation": kaiju.genome.generation, "age": kaiju.age, "fate": _fate(one)}, "age"), Style.palette.text)
	var kept: String = MarketLetter.keepsakes(book.run, one.id)
	if kept != "":
		_words(box, kept, Style.palette.good)
	var roots: Array = book.blood(one.id).keys()
	roots.sort_custom(func(a: int, b: int) -> bool: return book.blood(one.id)[a] > book.blood(one.id)[b])
	if kaiju.parents.is_empty():
		_words(box, Text.label("book_founder") if kaiju.found == "" else Text.format("book_found_egg", {"place": Wilds.data().regions[kaiju.found].name}))
	else:
		_words(box, Text.format("book_blood", {"list": ", ".join(roots.slice(0, 5).map(func(id: int) -> String:
			return "%s %s" % [book.pages[id].name, Style.percent(book.blood(one.id)[id])]))}))
	var told: Array[String] = []
	for what: Array in [["trained", Life.all_of(kaiju, Life.DAY) - Life.of(kaiju, "day:rest") - Life.of(kaiju, "day:watch")], ["watched", Life.of(kaiju, "day:watch")],
			["rampaged", Life.all_of(kaiju, Life.RAMPAGE)], ["fought", [Life.of(kaiju, Life.FIGHTS_WON), Life.of(kaiju, Life.FIGHTS)]],
			["raided", [Life.of(kaiju, Life.RAIDS_WON), Life.of(kaiju, Life.RAIDS)]], ["bossed", Life.of(kaiju, Life.BOSSES_WON)], ["fell", Life.of(kaiju, Life.DOWNS) + Life.of(kaiju, Life.RAID_DOWNS)], ["blows", Life.of(kaiju, Life.BLOWS)]]:
		var some: int = what[1][1] if what[1] is Array else what[1]
		if some > 0:
			told.append(Text.counted("book_" + what[0], {"count": some, "won": what[1][0] if what[1] is Array else 0}))
	_words(box, Text.label("book_quiet_life") if told.is_empty() else "\n".join(told), Style.palette.text)
	for house: Dictionary in book.houses() if kaiju.parents.is_empty() or book.is_half_known(one.id) else []:
		if house.founder == one.id:
			_words(box, _house_state(house), Style.palette.good if house.living > 0 else Style.palette.muted)


func _fill_children(one: Dictionary, y: float) -> void:
	if one.children.is_empty():
		return
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(640, y + 34.0)
	scroll.size = Vector2(1250, 1060.0 - y - 34.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	for id: int in one.children:
		var card: Button = _card(id, Vector2(234, 64))
		grid.add_child(card)
		if id == _came_from:
			scroll.ensure_control_visible.call_deferred(card)
	for i in range(mini(one.children.size(), 5)):
		_join(Vector2(960, y), Vector2(757.0 + 246.0 * i, y + 34.0), one.children[i] == _came_from)


func _fate(one: Dictionary) -> String:
	return Text.format("book_" + one.how, {"day": one.day})


# --- the other pages ---

func _fill_houses() -> void:
	var list: VBoxContainer = _list(Text.label("book_houses_hint"))
	for house: Dictionary in book.houses():
		var row: HBoxContainer = _row(list)
		row.add_child(_card(house.founder, Vector2(320, 64)))
		var meter: ProgressBar = Style.ui.meter(house.share, 1.0, 420, Color(Genes.element(book.pages[house.founder].kaiju.element()).glow))
		meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(meter)
		row.add_child(FateMark.of("died" if Book.is_extinct(house) else ("egg" if house.living == 0 else ("few" if house.living == 1 else "found"))))
		row.add_child(Style.ui.label(_house_state(house), 22, Style.palette.muted if Book.is_extinct(house) else (Style.palette.warn if house.living <= 1 else Style.palette.text)))
		if Book.is_extinct(house) and house.last != house.founder:
			row.add_child(_card(house.last, Vector2(280, 64)))
		_note_button("note_house_%d" % house.founder, Notes.of_house(house.founder), Text.format("note_house", {"name": _display(book.pages[house.founder])}), row)


func _house_state(house: Dictionary) -> String:
	if house.living > 0:
		return Text.format("book_house_one" if house.living == 1 else "book_house", {"share": Style.percent(house.share), "count": house.living})
	return Text.label("book_house_egg") if house.waits else Text.format("book_extinct" if house.last == house.founder else "book_extinct_last", {"day": house.day})


func _fill_mutations() -> void:
	var all: Array[Dictionary] = book.mutations()
	var list: VBoxContainer = _list(Text.label("book_mutations_hint" if not all.is_empty() else "book_no_mutations"))
	for one: Dictionary in all:
		var row: HBoxContainer = _row(list)
		row.add_child(_card(one.first, Vector2(280, 64)))
		var title: Label = Style.ui.label(Text.format("book_mutation", {"name": book.pages[one.first].name, "what": one.name if one.slot not in ["pattern", "element"] else Text.format("book_" + one.slot, {"what": one.name})}), 24, Style.palette.accent)
		title.custom_minimum_size.x = 370
		row.add_child(title)
		var have: Array = one.shown + one.carried
		if have.is_empty():
			row.add_child(Style.ui.label(Text.label("book_unseen"), 22, Style.palette.muted))
		for id: int in have.slice(0, 5):
			var card: Button = _card(id, Vector2(180, 64), false)
			card.add_theme_font_size_override("font_size", 19)
			if id in one.carried:
				card.text += "\n" + Text.label("book_carried")
			row.add_child(card)
		if have.size() > 5:
			row.add_child(Style.ui.label(Text.format("news_more", {"count": have.size() - 5}), 22, Style.palette.muted))


## Every legend, as a dark outline until the first of it.
func _fill_legends() -> void:
	var found: Dictionary = book.discoveries()
	var row: HBoxContainer = Style.ui.hbox(14)
	row.position = Vector2(40, TOP)
	_page.add_child(row)
	for id: String in Legends.data().legends:
		var known: bool = id in found.legends
		var panel: PanelContainer = Style.ui.panel(0.92, 14)
		panel.custom_minimum_size = Vector2(356, 760)
		row.add_child(panel)
		var box: VBoxContainer = Style.ui.vbox(8)
		panel.add_child(box)
		# Something for a dark outline to stand out from.
		var ground := ColorRect.new()
		ground.color = Color(0.36, 0.34, 0.5)
		ground.custom_minimum_size = Vector2(328, 400)
		box.add_child(ground)
		var picture := TextureRect.new()
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		picture.modulate = Color.WHITE if known else Color(0.05, 0.04, 0.09)
		ground.add_child(picture)
		main.portraits.ask(Legends.picture(id), picture, false)
		var state: HBoxContainer = Style.ui.hbox(8)
		state.add_child(FateMark.of("found" if known else "unknown"))
		state.add_child(Style.ui.label(Text.label("book_found" if known else "book_not_found"), SMALL, Style.palette.good if known else Style.palette.muted))
		box.add_child(state)
		box.add_child(Style.ui.label(Legends.one(id).name if known else Text.label("book_unknown"), 28, Style.palette.accent if known else Style.palette.muted))
		_words(box, Legends.one(id).verse, Style.palette.text, 328)
		if known:
			_words(box, Text.format("book_legend_does", {"text": Legends.one(id).text}), Style.palette.good, 328)
		if id in found.species:
			_words(box, Text.format("book_species", {"species": Legends.one(id).species}), Style.palette.good, 328)


func _fill_firsts() -> void:
	var found: Dictionary = book.discoveries()
	var row: HBoxContainer = Style.ui.hbox(16)
	row.position = Vector2(40, TOP)
	_page.add_child(row)
	var elements: int = Genes.data().elements.size() + Genes.data().compounds.size()
	# The hidden ones are not even counted until they are found.
	var forms: Array = Genes.data().forms.keys().filter(func(id: String) -> bool: return found.forms.has(id) or not Genes.is_hidden(id))
	_found(row, "book_forms", found.forms.size(), forms.size(), forms.map(func(id: String) -> Array:
		return [Genes.form(id).name, Text.format("book_elements", {"count": found.forms[id], "of": elements})] if found.forms.has(id) else []))
	var compounds: Array = Genes.data().compounds.keys()
	_found(row, "book_compounds", found.compounds.size(), compounds.size(), compounds.map(func(id: String) -> Array:
		return [Genes.element(id).name, ""] if id in found.compounds else []))
	var powers: Array = Powers.data().powers.keys()
	var last: VBoxContainer = _found(row, "book_powers", found.powers.size(), powers.size(), powers.map(func(id: String) -> Array:
		return [Powers.data().powers[id].name, ", ".join(found.powers[id].map(func(one: String) -> String: return Genes.element(one).name))] if found.powers.has(id) else []))
	var hatches := GridContainer.new()
	hatches.columns = 2
	last.add_child(hatches)
	for first: Dictionary in Book.hatch_records(main.run):
		var see: Button = _register("replay_" + first.id, hatches, Style.ui.button(Text.format("book_replay", first), _replay.bind(first.id), false, 18))
		see.custom_minimum_size.x = 280
	last.add_child(Style.ui.label(Text.label("book_realms"), 26, Style.palette.accent))
	_words(last, Text.format("book_realm", {"realm": found.realm}) if found.realm > 0 else Text.label("book_unknown"), Style.palette.text if found.realm > 0 else Style.palette.muted)
	last.add_child(Style.ui.label(Text.label("book_worth"), 26, Style.palette.accent))
	_words(last, Text.format("book_worth_text", {"worth": Style.percent(main.run.bloodline - 1.0)}), Style.palette.text)


func back() -> void:
	if tab == "compare":
		open("family", "siblings" if _siblings else "compare")
	elif tab == "looks":
		open("family", "looks")
	elif tab == "replay":
		open("firsts", "replay_" + _replay_id)
	else:
		main.open_paddock()


func _replay(id: String) -> void:
	_replay_id = id
	open("replay")


func _fill_replay() -> void:
	var first: Dictionary = Book.first_hatch(main.run, _replay_id)
	var title: Label = Style.ui.label(first.trait, 42, Style.palette.accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, TOP)
	title.size.x = 1920
	_page.add_child(title)
	var note: Label = Style.ui.label(Text.format("book_hatch", first), 28)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.position = Vector2(0, 925)
	note.size.x = 1920
	_page.add_child(note)
	var rect := TextureRect.new()
	rect.position = Vector2(480, 180)
	rect.size = Vector2(960, 720)
	_page.add_child(rect)
	var portrait := Portraits.new()
	rect.add_child(portrait)
	portrait.exhibit(first.baby, rect)
	portrait._view.sculpted.connect(Portraits.arrange.bind([portrait], Variations.one(first.id).angle))


# --- the player's own notes ---

func _note_button(key: String, about: String, title: String, into: Control = _page) -> Button:
	var written: String = Notes.read(main.run, about)
	var button: Button = Style.ui.button(_note_words(about, written), Callable(), false, 22)
	button.pressed.connect(func() -> void: add_child(NoteEditor.new(self, button, about, title)))
	button.tooltip_text = written
	button.custom_minimum_size = Vector2(180, 56)
	button.set_meta("about", about)
	return _register(key, into, button)


static func _note_words(about: String, written: String) -> String:
	return Text.label(("note_add" if written == "" else "note_open") + ("_pair" if about.begins_with("pair") else ""))


## The button that was pressed may now say something else.
func note_saved() -> void:
	for button: Button in buttons.values():
		if button.has_meta("about"):
			button.tooltip_text = Notes.read(main.run, button.get_meta("about"))
			button.text = _note_words(button.get_meta("about"), button.tooltip_text)


# --- then and now ---

func _look_back() -> void:
	_close = false
	_angle = START_ANGLE
	open("looks", "back")


## The first, the last ones and today, all to one scale.
func _fill_looks() -> void:
	var one: Dictionary = book.pages[centre]
	var kept: Array = one.kaiju.looks.duplicate()
	if kept.size() > 5:
		kept = [kept[0]] + kept.slice(-4)
	_caption(Text.format("book_looks_title", {"name": _display(one)}), 0, TOP, 1920, true)
	var wide: float = 1840.0 / maxi(2, kept.size() + 1)
	for i in range(kept.size() + 1):
		var now: bool = i == kept.size()
		var kaiju: RefCounted = one.kaiju if now else Looks.body(one.kaiju, kept[i])
		var x: float = (1920 - wide * (kept.size() + 1)) / 2 + i * wide
		var rect := TextureRect.new()
		rect.position = Vector2(x + 5, 190)
		rect.size = Vector2(wide - 10, 620)
		_page.add_child(rect)
		var portrait := Portraits.new()
		rect.add_child(portrait)
		_portraits.append(portrait)
		portrait.exhibit(kaiju, rect)
		portrait._view.sculpted.connect(_arrange)
		_caption(Text.label("look_" + (kept[i].what if not now else ("now" if book.is_living(centre) else "last"))), x, 830, wide, true)
		_caption(kaiju.species(), x, 872, wide)
		if not now:
			_caption(Text.format("look_when", kept[i]), x, 902, wide)
		elif not book.is_living(centre):
			_caption(_fate(one), x, 902, wide)


## A column of what has been found, with a blank for each that has not.
func _found(into: Container, title: String, count: int, most: int, lines: Array) -> VBoxContainer:
	var panel: PanelContainer = Style.ui.panel(0.92, 18)
	panel.custom_minimum_size.x = 600
	into.add_child(panel)
	var box: VBoxContainer = Style.ui.vbox(6)
	panel.add_child(box)
	box.add_child(Style.ui.label("%s  %d / %d" % [Text.label(title), count, most], 26, Style.palette.accent))
	for line: Array in lines:
		var row: HBoxContainer = Style.ui.hbox(10)
		box.add_child(row)
		row.add_child(FateMark.of("unknown" if line.is_empty() else "found", 16.0))
		row.add_child(Style.ui.label(Text.label("book_unknown") if line.is_empty() else line[0], 22, Style.palette.muted if line.is_empty() else Style.palette.text))
		if not line.is_empty() and line[1] != "":
			var note: Label = Style.ui.wrapped(line[1], SMALL, Style.palette.muted)
			note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(note)
	return box


func _list(hint: String) -> VBoxContainer:
	var text: Label = Style.ui.label(hint, 22, Style.palette.muted)
	text.position = Vector2(44, TOP - 6.0)
	_page.add_child(text)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40, TOP + 34.0)
	scroll.size = Vector2(1840, 1060.0 - TOP - 34.0)
	scroll.follow_focus = true
	_page.add_child(scroll)
	var list: VBoxContainer = Style.ui.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list


func _row(into: Container) -> HBoxContainer:
	var row: HBoxContainer = Style.ui.hbox(18)
	into.add_child(row)
	return row


func _words(into: Container, text: String, colour: Variant = null, wide: float = 0.0) -> void:
	var label: Label = Style.ui.wrapped(text, SMALL, Style.palette.muted if colour == null else colour)
	label.custom_minimum_size.x = wide if wide > 0.0 else 520
	into.add_child(label)


func _compare(only_siblings: bool = false) -> void:
	_siblings = only_siblings
	_close = false
	_choices = book.siblings(centre) if _siblings else book.relatives(centre)
	_pins.assign([centre])
	_angle = START_ANGLE
	_offset = _choices.find(centre) / PAGE_SIZE * PAGE_SIZE
	open("compare", "pin_%d" % centre)


func _pin(id: int) -> void:
	if id in _pins:
		_pins.erase(id)
	elif _pins.size() < 4:
		_pins.append(id)
	open("compare", "pin_%d" % id)


func _turn(step: int) -> void:
	_angle = START_ANGLE if step == 0 else _angle + step * PI / 6.0
	_arrange()


func _toggle_scale() -> void:
	_close = not _close
	buttons.scale.text = Text.label("book_scale" if _close else "book_close")
	_arrange()


func _arrange() -> void:
	if _close:
		for portrait: Node in _portraits:
			Portraits.arrange([portrait], _angle)
	else:
		Portraits.arrange(_portraits, _angle)


func _page_by(step: int) -> void:
	_offset += step * PAGE_SIZE
	var focus: String = "book_reset"
	for id: int in _choices.slice(_offset, _offset + PAGE_SIZE):
		if _pins.size() < 4 or id in _pins:
			focus = "pin_%d" % id
			break
	open("compare", focus)


func _caption(words: String, x: float, y: float, wide: float, large: bool = false) -> void:
	var label: Label = Style.ui.label(words, 28 if large else 21, Style.palette.accent if large else Style.palette.muted)
	label.position = Vector2(x, y)
	label.size.x = wide
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(label)


func _fill_comparison() -> void:
	var heading: String = Text.label("book_pin")
	if _siblings:
		var pair: Array = book.parents(centre)
		heading = Text.format("book_pair_children", {"a": _display(book.pages[pair[0]]), "b": _display(book.pages[pair[1]])})
		heading += "    ·    " + Text.label("book_pin")
	_caption(heading, 0, TOP, 1920, true)
	var from: Array = book.parents(centre)
	if from.size() == 2 and from[0] != from[1]:
		_note_button("note_pair", Notes.of_pair(from[0], from[1]), Text.format("note_pair", {"a": _display(book.pages[from[0]]), "b": _display(book.pages[from[1]])})).position = Vector2(1580, 970)
	for i in range(_offset, mini(_offset + PAGE_SIZE, _choices.size())):
		var id: int = _choices[i]
		var one: Dictionary = book.pages[id]
		var pinned: bool = id in _pins
		var words: String = _display(one)
		if pinned:
			words = Text.format("book_pinned", {"name": words})
		var button: Button = _register("pin_%d" % id, _page, Style.ui.button(Style.compact(words, 20, 295), _pin.bind(id), pinned, 20))
		button.tooltip_text = "%s, %s. %s" % [_display(one), one.kaiju.species(), _fate(one)]
		button.position = Vector2(120 + i % 5 * 338, 170 + (i - _offset) / 5 * 66)
		button.size = Vector2(326, 56)
		button.disabled = not pinned and _pins.size() >= 4
	if _choices.size() > PAGE_SIZE:
		for step: int in [-1, 1]:
			var turn: Button = _register("page_%d" % step, _page, Style.ui.button("<" if step < 0 else ">", _page_by.bind(step), false, 24))
			turn.position = Vector2(932 + step * 892, 202)
			turn.size = Vector2(56, 56)
			turn.disabled = _offset + step * PAGE_SIZE < 0 or _offset + step * PAGE_SIZE >= _choices.size()
		_caption("%d / %d" % [1 + _offset / PAGE_SIZE, ceili(float(_choices.size()) / PAGE_SIZE)], 0, 301, 1920)
	var wide: int = 1840 / maxi(2, _pins.size())
	for i in range(_pins.size()):
		var one: Dictionary = book.pages[_pins[i]]
		var x: int = (1920 - wide * _pins.size()) / 2 + i * wide
		var rect := TextureRect.new()
		rect.position = Vector2(x + 5, 340)
		rect.size = Vector2(wide - 10, 500)
		_page.add_child(rect)
		var portrait := Portraits.new()
		rect.add_child(portrait)
		_portraits.append(portrait)
		portrait.exhibit(one.kaiju, rect)
		portrait._view.sculpted.connect(_arrange)
		_caption(Style.compact(_display(one), 28, wide - 24), x, 850, wide, true)
		_caption("%s   ·   %s" % [one.kaiju.species(), _fate(one)], x, 895, wide)
	for step: int in [-1, 0, 1]:
		var key: String = ["book_left", "book_reset", "book_right"][step + 1]
		var turn: Button = _register(key, _page, Style.ui.button(Text.label(key), _turn.bind(step), false, 22))
		turn.position = Vector2(730 + step * 240, 970)
		turn.size = Vector2(220, 56)
		turn.disabled = _pins.is_empty()
	var toggle: Button = _register("scale", _page, Style.ui.button(Text.label("book_scale" if _close else "book_close"), _toggle_scale, false, 22))
	toggle.position = Vector2(1210, 970)
	toggle.size = Vector2(220, 56)
	toggle.disabled = _pins.is_empty()
