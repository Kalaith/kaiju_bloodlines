extends "res://scripts/presentation/ui/notice.gd"
## News from a district about its favourite, one letter at a time, each shown until
## it is read. An invitation says what the day would cost before it is answered.
const Favourites = preload("res://scripts/rules/favourites.gd")
const Notice = preload("res://scripts/presentation/ui/notice.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const WIDE: float = 620.0
const PICTURE: float = 300.0

var letter: Dictionary


## Opens the next unread one, unless reports or anything else come first.
static func open_next(over: Control) -> void:
	var run: RefCounted = over.main.run
	if run.letters.is_empty() or over._morning_focus() != "next" or over.get_children().any(func(one: Node) -> bool: return one is Notice and not one.is_queued_for_deletion()):
		return
	over.add_child(load("res://scripts/presentation/ui/market_letter.gd").new(over, run.letters[0]))


func _init(owner_screen: Control, news: Dictionary) -> void:
	super(owner_screen, owner_screen.buttons.next)
	letter = news
	var run: RefCounted = screen.main.run
	var terms: Dictionary = {"name": run.name_of(letter.id), "other": run.name_of(letter.other), "place": place_name(letter.district) if letter.district != "" else ""}
	var row: HBoxContainer = Style.ui.hbox(26)
	body.add_child(row)
	_picture(row, Favourites._body(run, letter.id))
	var column: VBoxContainer = Style.ui.vbox(12)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	var key: String = "market_" + letter.kind
	if letter.kind == "farewell":
		key += "_" + ("lost" if Favourites.how_it_left(run, letter.id) in ["fallen", "lost"] else Favourites.how_it_left(run, letter.id))
	var title: Label = Style.ui.wrapped(Text.format("market_%s_title" % letter.kind, terms), 38, Style.palette.accent)
	title.add_theme_font_override("font", Style.BOLD)
	title.custom_minimum_size.x = WIDE
	column.add_child(title)
	if letter.kind == "family":
		terms.like = Text.label("market_like_" + letter.slot)
	words(Text.format(key, terms), WIDE, 24, Style.palette.text, column)
	match letter.kind:
		"adopted":
			terms.gift = Text.format("market_gift_" + Favourites.of(run, letter.district).gift, terms) if Favourites.of(run, letter.district).id == letter.id else ""
			if terms.gift != "":
				words(Text.format("market_present", terms), WIDE, 24, Style.palette.good, column)
		"festival":
			words(Text.format("market_keepsake", terms), WIDE, 24, Style.palette.good, column)
		"invite":
			_price(run, terms, column)
			offer("market_go", _answer.bind(true))
			offer("market_stay", _answer.bind(false), true)
			return
	offer("market_done", _answer.bind(false), true)


static func place_name(district: String) -> String:
	return Rampage.district(district).name


func _picture(row: Container, kaiju: RefCounted) -> void:
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2.ONE * PICTURE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	if kaiju != null:
		screen.main.portraits.ask(kaiju, face)


## Everything the day would cost, plainly, before the answer.
func _price(run: RefCounted, terms: Dictionary, column: Container) -> void:
	var kaiju: RefCounted = run.find(letter.id)
	words(Text.format("market_cost", terms), WIDE, 23, Style.palette.warn, column)
	if kaiju.id in run.party:
		words(Text.format("market_miss_crew", terms), WIDE, 23, Style.palette.warn, column)
	elif not kaiju.is_idle() and kaiju.job != Raid.WATCH:
		terms.job = screen.places.name_of(kaiju.job)
		words(Text.format("market_miss_job", terms), WIDE, 23, Style.palette.warn, column)
	var guards: Array[RefCounted] = Raid.guards(run)
	if kaiju in guards:
		words(Text.format("market_miss_watch", terms), WIDE, 23, Style.palette.bad, column)
	if run.day == run.raid_day:
		terms.who = Text.label("market_raiders") if Boss.on(run, run.day) == "" else Boss.one(Boss.on(run, run.day)).name
		words(Text.format("market_raid", terms), WIDE, 23, Style.palette.bad, column)
		if guards.all(func(one: RefCounted) -> bool: return one == kaiju):
			words(Text.label("market_nobody_else"), WIDE, 23, Style.palette.bad, column)
	words(Text.label("market_free"), WIDE, 22, Style.palette.muted, column)


func _answer(goes: bool) -> void:
	var run: RefCounted = screen.main.run
	if goes:
		Favourites.accept(run, letter)
	run.letters.erase(letter)
	screen.main.save()
	screen._done("next")
	open_next.call_deferred(screen)


## What a favourite was given, for its card and its page in the book, or "".
static func keepsakes(run: RefCounted, id: int) -> String:
	for district: String in run.favourites:
		for hero: Dictionary in [run.favourites[district]] + run.favourites[district].past:
			if hero.id == id:
				return Text.format("market_owner_lantern" if hero.lantern else "market_owner", {"place": place_name(district), "gift": Text.label("market_short_" + hero.gift)})
	return ""
