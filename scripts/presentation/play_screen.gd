extends Control
## The game: every kaiju in the paddock, at the place it was given. Dragging
## one puts it somewhere else; clicking one opens its card. What can be done
## any day is along the bottom. Rules live in `run`; this only asks. Back (Esc,
## B) closes the card, and otherwise is handled by main.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Run = preload("res://scripts/rules/run.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const PaddockStage = preload("res://scripts/presentation/kaiju/paddock_stage.gd")
const RampagePanel = preload("res://scripts/presentation/ui/rampage_panel.gd")
const RaidPanel = preload("res://scripts/presentation/ui/raid_panel.gd")
const KaijuCard = preload("res://scripts/presentation/ui/kaiju_card.gd")
const FloatText = preload("res://addons/hatchery/fx/float_text.gd")

const SMALL: int = 20
const NEWS_LINES: int = 6
## Pixels the pointer moves before a click becomes a drag.
const DRAG: float = 10.0
const NOBODY: int = -1
const CITY: String = PaddockStage.Grounds.CITY
const REST: String = PaddockStage.Grounds.REST
const WATCH: String = PaddockStage.Grounds.WATCH

var main: Node
var stage: PaddockStage
var card: KaijuCard
## What the checks and captures press: "next", "pair", "genes".
var buttons: Dictionary = {}
var _title: Label
var _stores: Label
var _news: VBoxContainer
var _row: HBoxContainer
var _offer: PanelContainer
var _rampage: RampagePanel
var _raid: RaidPanel
## Who is about to raid, while they are in sight.
var _warning: Label
## The risk of standing watch for whoever is being carried, worked out once.
var _risk: float = -1.0
var _over: Control
var _hand: Label
var _floats := FloatText.new()
## id -> the label under that kaiju
var _tags: Dictionary = {}
## job -> the label on that ground
var _signs: Dictionary = {}
var _nest_sign: Label
## One for each egg: how long until it hatches.
var _egg_tags: Array[Label] = []
## Whether breeding was started from the bar, which keeps the card beside it.
var _pairing: bool = false
var _pressed: bool = false
var _dragged: float = 0.0
## The kaiju under the pointer when it was pressed, and whether it is moving.
var _held: int = NOBODY
var _carrying: bool = false
var _over_place: String = ""
## Whom the card was placed beside, so it stays put while they walk.
var _beside: int = NOBODY


func _init(owner_main: Node) -> void:
	main = owner_main
	name = "PlayScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	stage = PaddockStage.new()
	stage.lift = -0.03
	add_child(stage)
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(func() -> void: _floats.draw(_over))
	add_child(_over)
	_floats.font_size = 30
	_floats.outline_size = 10
	_floats.rise = 34.0
	_floats.life = 2.4
	_floats.fade = 0.8
	for job: String in Genes.STATS + [CITY, REST, WATCH]:
		var sign: Label = _shadowed(Style.ui.label("", 24))
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sign.size = Vector2(420, 34)
		_over.add_child(sign)
		_signs[job] = sign
	_nest_sign = _shadowed(Style.ui.label(Text.label("place_nest"), 24, Style.palette.muted))
	_nest_sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nest_sign.size = Vector2(420, 34)
	_over.add_child(_nest_sign)
	var heading: VBoxContainer = Style.ui.vbox(0)
	heading.position = Vector2(40, 16)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heading)
	_title = _shadowed(Style.ui.heading("", 52))
	_stores = _shadowed(Style.ui.label("", 22))
	_warning = _shadowed(Style.ui.wrapped("", 22, Style.palette.bad))
	_warning.custom_minimum_size.x = 480
	_news = Style.ui.vbox(0)
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_title, _stores, _warning, _news]:
		heading.add_child(part)
	_offer = Style.ui.panel(0.92, 14)
	_offer.custom_minimum_size.x = 828
	_rampage = RampagePanel.new(self)
	_raid = RaidPanel.new(self)
	var top: VBoxContainer = Style.ui.vbox(8)
	top.position = Vector2(546, 14)
	top.custom_minimum_size.x = 828
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_raid)
	top.add_child(_offer)
	top.add_child(_rampage)
	add_child(top)
	var bar: PanelContainer = Style.ui.panel(0.9, 10)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_right = -40
	bar.offset_bottom = -20
	add_child(bar)
	_row = Style.ui.hbox(8)
	bar.add_child(_row)
	card = KaijuCard.new(self)
	card.hide()
	add_child(card)
	_hand = _shadowed(Style.ui.label("", 26, Style.palette.accent))
	_hand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hand.size = Vector2(420, 40)
	_hand.hide()
	add_child(_hand)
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
	_title.text = Text.format("play_today", {"day": main.run.day})
	_fill_stores()
	_fill_news()
	_fill_bar()
	_fill_offer()
	_rampage.fill(main.run)
	_raid.fill(main.run.raid_report)
	_show_paddock()
	if card.visible:
		card.fill(main.run.current())
		_place_card()


func _fill_stores() -> void:
	var parts: Array[String] = []
	for id: String in Genes.data().elements:
		if main.run.essence.get(id, 0) > 0:
			parts.append("%s %d" % [Genes.element(id).name, main.run.essence[id]])
	var lines: Array[String] = []
	var held: int = Balance.integer("paddock.places")
	var paddock: String = Text.format("play_room", {"count": main.run.roster.size() + main.run.eggs.size(), "most": held})
	if main.run.bloodline > 1.0:
		paddock += "   " + Text.format("play_bloodline", {"worth": Style.percent(main.run.bloodline - 1.0)})
	lines.append(paddock)
	lines.append(Text.format("play_funds", {"funds": Style.short(main.run.funds)}))
	if not parts.is_empty():
		lines.append(Text.format("play_stores", {"list": ", ".join(parts)}))
	if not main.run.eggs.is_empty():
		var soonest: int = main.run.eggs.map(func(egg: Dictionary) -> int: return egg.days).min()
		lines.append(Text.format("play_eggs", {"count": main.run.eggs.size(), "days": soonest}))
	_stores.text = "\n".join(lines)
	_fill_warning()


## A raid in sight: when, who leads it, and how strong each raider is.
func _fill_warning() -> void:
	_warning.visible = Raid.is_seen(main.run)
	if not _warning.visible:
		return
	var team: Array[RefCounted] = main.run.raiders()
	var who: Array = team.map(func(one: RefCounted) -> String:
		return Text.format("fight_line", {"name": one.genome.name, "species": one.species(), "strength": Style.short(one.strength())}))
	var days: int = main.run.raid_day - main.run.day
	var text: String = Text.label("raid_tonight") if days == 0 else Text.format("raid_soon", {"days": days})
	if main.run.raid_exile != 0:
		text += " " + Text.format("raid_exile", {"name": team[0].genome.name})
	_warning.text = text + "\n" + "\n".join(who)


## Only what is out of the ordinary; training floats over whoever did it.
func _fill_news() -> void:
	_clear(_news)
	var lines: Array = main.run.news.filter(func(one: Dictionary) -> bool: return one.text not in Run.DAILY)
	for i in range(mini(lines.size(), NEWS_LINES)):
		_news.add_child(_news_line(Text.format(lines[i].text, lines[i].args)))
	if lines.size() > NEWS_LINES:
		_news.add_child(_news_line(Text.format("news_more", {"count": lines.size() - NEWS_LINES})))


func _news_line(text: String) -> Label:
	var line: Label = _shadowed(Style.ui.wrapped(text, SMALL, Style.palette.accent))
	line.custom_minimum_size.x = 480
	return line


func _float_gains() -> void:
	_floats.clear()
	for one: Dictionary in main.run.news:
		if one.text == "news_trained" and one.args.gain > 0:
			_floats.add(stage.head_point(one.id), "+%d" % one.args.gain, Style.palette.good)
		elif one.text == "news_exhausted":
			_floats.add(stage.head_point(one.id), Text.label("float_rested"), Style.palette.warn)
		elif one.text == "news_watched":
			_floats.add(stage.head_point(one.id), Text.label("float_insight"), Style.palette.accent)
		elif one.text in ["news_evolved", "news_realm", "news_turned"]:
			_roar_when_ready(one.id)


func _show_paddock() -> void:
	var here: Array = main.run.roster.duplicate()
	if main.run.visitor != null:
		here.append(main.run.visitor)
	stage.selected = main.run.selected if card.visible and card.page != "parents" else NOBODY
	stage.show_all(here, main.run.party, main.run.eggs)
	_tag_eggs()
	for tag: Label in _tags.values():
		tag.queue_free()
	_tags.clear()
	for kaiju: RefCounted in here:
		var state: String = _state(kaiju)
		var tag: Label = _shadowed(Style.ui.label(kaiju.genome.name + ("" if state == "" else "\n" + state), SMALL))
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.size = Vector2(240, 56)
		if card.visible and card.page in ["parents", "mates"] and kaiju.id != stage.selected:
			tag.add_theme_color_override("font_color", Style.palette.good if _may_breed(kaiju) else Style.palette.muted)
		elif kaiju.id == stage.selected:
			tag.add_theme_color_override("font_color", Style.palette.accent)
		elif kaiju.id != 0 and kaiju in main.run.idle():
			tag.add_theme_color_override("font_color", Style.palette.warn)
		_over.add_child(tag)
		_tags[kaiju.id] = tag
	_mark_places()


func _tag_eggs() -> void:
	for tag: Label in _egg_tags:
		tag.queue_free()
	_egg_tags.clear()
	for egg: Dictionary in main.run.eggs:
		var tag: Label = _shadowed(Style.ui.label(Text.format("egg_days", {"days": egg.days}), SMALL, Style.palette.accent if egg.days <= 1 else Style.palette.text))
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.size = Vector2(60, 28)
		_over.add_child(tag)
		_egg_tags.append(tag)


## Whether it can be picked on the breeding page that is open.
func _may_breed(kaiju: RefCounted) -> bool:
	if kaiju.id == 0:
		return false
	return (main.run.parent_block(kaiju) if card.page == "parents" else main.run.breeding_block(main.run.current(), kaiju)) == ""


## A word on what its place does not already show, or "".
func _state(kaiju: RefCounted) -> String:
	if kaiju.id == 0:
		return Text.label("play_wild")
	if kaiju.id in main.run.party:
		return ""
	if kaiju.is_idle():
		return Text.label("play_nothing")
	return Text.label("doing_rest") if kaiju.too_tired_for(kaiju.job) else ""


func _process(delta: float) -> void:
	_floats.step(delta)
	_over.queue_redraw()
	_over.visible = stage.focus == NOBODY
	for id: int in _tags:
		_tags[id].position = stage.label_point(id) - Vector2(120, 0)
	for job: String in _signs:
		_signs[job].position = stage.sign_point(job) - Vector2(210, 0)
	_nest_sign.position = stage.nest_point() - Vector2(210, 0)
	for i in range(_egg_tags.size()):
		_egg_tags[i].position = stage.egg_point(i) - Vector2(30, 28)


func _fill_offer() -> void:
	for child in _offer.get_children():
		_offer.remove_child(child)
		child.queue_free()
	var wild: RefCounted = main.run.visitor
	_offer.visible = wild != null
	if wild == null:
		return
	var row: HBoxContainer = Style.ui.hbox(12)
	_offer.add_child(row)
	var text: Label = Style.ui.wrapped(Text.format("visitor_offer", {"species": wild.species(), "name": wild.genome.name, "days": main.run.visitor_days}), SMALL)
	text.custom_minimum_size.x = 440
	row.add_child(text)
	buttons.welcome = Style.ui.button(Text.label("visitor_welcome"), _on_visitor.bind(true), true, SMALL)
	buttons.welcome.disabled = main.run.room() == 0
	if main.run.room() == 0:
		text.text += " " + Text.label("visitor_no_room")
	buttons.refuse = Style.ui.button(Text.label("visitor_refuse"), _on_visitor.bind(false), false, SMALL)
	row.add_child(buttons.welcome)
	row.add_child(buttons.refuse)
	_offer.reset_size()


func _fill_bar() -> void:
	_clear(_row)
	var idle: int = main.run.idle().size()
	if idle > 0:
		_bar_button("idle", Text.format("play_idle", {"count": idle}), _on_idle).add_theme_color_override("font_color", Style.palette.warn)
	_bar_button("card", Text.label("play_hide_card" if card.visible else "play_card"), _toggle_card)
	_bar_button("pair", Text.label("lab_breed"), _on_breed)
	_bar_button("fight", Text.label("play_fight"), main.open_fight)
	_bar_button("next", Text.label("play_next_day"), _on_next_day, true)


func _bar_button(key: String, text: String, action: Callable, primary: bool = false) -> Button:
	var button: Button = Style.ui.button(text, action, primary, 26 if primary else 22)
	button.custom_minimum_size = Vector2(170 if primary else 120, 60)
	_row.add_child(button)
	buttons[key] = button
	return button


# --- the card ---

## Beside its kaiju, on the side with more room. It stays there while that
## kaiju walks, so its buttons never move under the pointer.
func _place_card() -> void:
	var most: float = 1080.0 - 108.0 - card.size.y
	if _pairing:
		card.position = Vector2(1880.0 - card.size.x, maxf(most, 12.0))
		_beside = NOBODY
		return
	if stage.focus != NOBODY:
		card.position = Vector2(1880.0 - card.size.x, clampf(120.0, 12.0, maxf(most, 12.0)))
		_beside = NOBODY
		return
	if _beside != main.run.selected:
		_beside = main.run.selected
		var at: Vector2 = stage.label_point(_beside)
		card.position.x = clampf(at.x + 130.0 if at.x < 960.0 else at.x - 130.0 - card.size.x, 12.0, 1908.0 - card.size.x)
		card.position.y = at.y - card.size.y * 0.6
	card.position.y = clampf(card.position.y, 12.0, maxf(most, 12.0))
	# The districts and the card are used together, so neither may cover the other.
	var panel := Rect2(_rampage.get_parent().position, Vector2(828, 330))
	if _rampage.visible and panel.intersects(Rect2(card.position, card.size)):
		card.position.x = panel.end.x + 12.0 if card.position.x > 740.0 else panel.position.x - 12.0 - card.size.x


func open_card(id: int) -> void:
	_pairing = false
	main.run.selected = id
	card.page = "about"
	card.show()
	if stage.focus != NOBODY:
		stage.go_close(id)


func close_card() -> void:
	card.hide()
	_pairing = false
	_beside = NOBODY
	if stage.focus != NOBODY:
		stage.overview()
	_done("card")


func show_page(page: String) -> void:
	card.page = page
	_after.call_deferred({"mates": "cancel", "leave": "cancel", "genes": "genes", "essence": "essence", "about": "genes"}[page])


## The essence page stays open, to share essence out among several.
func step_choice(by: int) -> void:
	var page: String = card.page
	var roster: Array[RefCounted] = main.run.roster
	open_card(roster[posmod(roster.find(main.run.current()) + by, roster.size())].id)
	if page == "essence":
		card.page = page
	_done("previous" if by < 0 else "following")


# --- places ---

## "" when it can be sent there, or the label key that says why not.
func place_block(kaiju: RefCounted, place: String) -> String:
	return main.run.rampage_block(kaiju) if place == CITY else main.run.ground_block(kaiju, place)


func _place_name(place: String) -> String:
	return Genes.data().stats[place] if place in Genes.STATS else Text.label("place_" + place)


func _send(kaiju: RefCounted, place: String) -> void:
	if place == CITY:
		main.run.join_party(kaiju)
	else:
		main.run.set_job(kaiju, place)


## What a day there would add to it today, in points, company included.
func points(kaiju: RefCounted, stat: String) -> int:
	return roundi((kaiju.raised[stat] + kaiju.gain(stat, main.run.company(kaiju, stat).worth)) * kaiju.ceiling(stat)) - kaiju.stat_value(stat)


## Signs and light for every place: what each would do for the kaiju being
## carried, or just its name.
func _mark_places() -> void:
	var carried: RefCounted = main.run.find(_held) if _carrying else null
	for job: String in _signs:
		var sign: Label = _signs[job]
		var colour: Color = Style.palette.muted
		sign.text = _place_name(job)
		stage.grounds.glow(job)
		if carried != null:
			var block: String = place_block(carried, job)
			var here: bool = _over_place == job
			colour = Style.palette.bad if block != "" else (Style.palette.accent if here else Style.palette.text)
			sign.text = _promise(carried, job)
			stage.grounds.glow(job, colour if here else Color(colour, 1.0).darkened(0.45))
		sign.add_theme_color_override("font_color", colour)


## "+7 Power, sparring with Vulmora", or why it cannot go there.
func _promise(kaiju: RefCounted, job: String) -> String:
	var block: String = place_block(kaiju, job)
	if block != "":
		return "%s: %s" % [_place_name(job), Text.label(block)]
	if job == CITY:
		return Text.label("promise_city")
	if job == WATCH:
		return _promise_watch(kaiju)
	if job == REST:
		return Text.format("promise_rest", {"tired": mini(kaiju.fatigue, Balance.integer("fatigue.rest"))}) if kaiju.fatigue > 0 else Text.label("place_rest")
	if kaiju.too_tired_for(job):
		return "%s: %s" % [Genes.data().stats[job], Text.label("ground_tired")]
	var text: String = Text.format("float_gain", {"gain": points(kaiju, job), "stat": Genes.data().stats[job]})
	var together: Dictionary = main.run.company(kaiju, job)
	if together.kind == "":
		return text
	text += ", " + Text.format("promise_" + together.kind, {"name": together.partner.genome.name})
	var other: String = together.partner.element()
	return text if Attune.harm(kaiju, other) == 0.0 else text + ", " + Text.format("promise_harm", {"element": Genes.element(other).name})


## With a raid in sight, the real risk of dying in it.
func _promise_watch(kaiju: RefCounted) -> String:
	if kaiju.too_tired_for(WATCH):
		return "%s: %s" % [_place_name(WATCH), Text.label("ground_tired")]
	if not Raid.is_seen(main.run):
		return Text.label("promise_watch")
	if _risk < 0.0:
		_risk = Raid.risk(main.run, kaiju)
	return Text.format("promise_watch_risk", {"risk": Style.percent(_risk)})


func _carry(at: Vector2) -> void:
	_over_place = stage.place_at(at)
	_hand.text = main.run.find(_held).genome.name
	_hand.position = at - Vector2(210, 58)
	_hand.show()
	_mark_places()


func _drop(at: Vector2) -> void:
	var kaiju: RefCounted = main.run.find(_held)
	var place: String = stage.place_at(at)
	_let_go()
	if place == "":
		_mark_places()
		return
	var block: String = place_block(kaiju, place)
	if block != "":
		_floats.add(at, Text.label(block), Style.palette.bad)
	else:
		_send(kaiju, place)
	_done("next")


func _let_go() -> void:
	_held = NOBODY
	_risk = -1.0
	_carrying = false
	_over_place = ""
	_hand.hide()


# --- acting ---

## Refreshed after the pressed button has finished its own signal. `focus`
## names the button to keep hold of, for keys and gamepad.
func _done(focus: String) -> void:
	main.save()
	_after.call_deferred(focus)


func _after(focus: String) -> void:
	refresh()
	if buttons.has(focus) and not buttons[focus].disabled:
		buttons[focus].grab_focus()
	else:
		buttons.next.grab_focus()


func _on_feed(element: String) -> void:
	var kaiju: RefCounted = main.run.current()
	var harmed: bool = Attune.harm(kaiju, element) > 0.0
	var looked: String = kaiju.manifest()
	if main.run.feed(kaiju, element):
		_floats.clear()
		_floats.add(stage.head_point(kaiju.id), Text.format("float_hurt" if harmed else "float_absorbed", {"element": Genes.element(element).name}),
			Style.palette.bad if harmed else Style.palette.good)
		if kaiju.manifest() != looked:
			_roar_when_ready(kaiju.id)
	_done("feed_" + element)


func _roar_when_ready(id: int) -> void:
	var view: Node3D = stage.view_of(id)
	if not view.sculpted.is_connected(view.roar):
		view.sculpted.connect(view.roar, CONNECT_ONE_SHOT)


## Breeding from the bar: first one parent, then the other, from the list or by
## clicking on them. Pressed again, it stops.
func _on_breed() -> void:
	if _pairing:
		close_card()
		return
	if stage.focus != NOBODY:
		stage.overview()
	_pairing = true
	card.page = "parents"
	card.show()
	_done("cancel")


func _on_parent(kaiju: RefCounted) -> void:
	main.run.selected = kaiju.id
	card.page = "mates"
	_done("cancel")


## Back one step: to the first parent, to the card it was asked from, or out.
func cancel_breeding() -> void:
	if not _pairing:
		show_page("about")
	elif card.page == "mates":
		card.page = "parents"
		_done("cancel")
	else:
		close_card()


func _on_select(id: int) -> void:
	open_card(id)
	_done("following")


## Chooses the next kaiju with nothing to do.
func _on_idle() -> void:
	var idle: Array[RefCounted] = main.run.idle()
	var at: int = idle.find(main.run.current()) if card.visible else -1
	open_card(idle[(at + 1) % idle.size()].id)
	_done("idle")


func _toggle_card() -> void:
	if card.visible:
		close_card()
	else:
		open_card(main.run.selected)
		_done("following")


func _toggle_close() -> void:
	_beside = NOBODY
	if stage.focus == NOBODY:
		stage.go_close(main.run.selected)
	else:
		stage.overview()
	_done("look")


func _on_district(index: int) -> void:
	main.run.choose_district(index)
	_done("district_%d" % index)


func _on_leave(kaiju: RefCounted, honoured: bool) -> void:
	var name_was: String = kaiju.genome.name
	var worth: String = Style.percent(Leaving.worth(kaiju))
	if not (Leaving.retire(main.run, kaiju) if honoured else Leaving.exile(main.run, kaiju)):
		return
	main.run.news.push_front({"text": "news_retired" if honoured else "news_exiled", "args": {"name": name_was, "worth": worth}, "id": 0})
	card.page = "about"
	card.hide()
	_beside = NOBODY
	if stage.focus != NOBODY:
		stage.overview()
	_done("next")


func _on_raid_read() -> void:
	main.run.raid_report = {}
	_done("next")


func _on_report_read() -> void:
	main.run.report = {}
	_done("next")


func _on_visitor(welcome: bool) -> void:
	main.run.answer_visitor(welcome)
	_done("next")


## A click on the paddock: opens that kaiju's card, or picks the mate being
## asked for. Clicking the grass closes the card.
func _click(at: Vector2) -> void:
	var kaiju: RefCounted = main.run.find(stage.pick(at))
	if card.visible and card.page in ["parents", "mates"]:
		if kaiju != null and _may_breed(kaiju):
			if card.page == "parents":
				_on_parent(kaiju)
			else:
				_on_mate(kaiju)
	elif kaiju != null:
		_on_select(kaiju.id)
	elif card.visible:
		close_card()


func _on_mate(other: RefCounted) -> void:
	main.run.breed(main.run.current(), other)
	card.page = "about"
	if _pairing:
		_pairing = false
		card.hide()
	if stage.focus != NOBODY:
		stage.overview()
	_floats.add(stage.nest_point() + Vector2(190, -110), Text.label("egg_laid"), Style.palette.good)
	_done("next")


func _on_next_day() -> void:
	card.page = "about"
	if _pairing:
		_pairing = false
		card.hide()
	main.run.next_day()
	main.save()
	refresh()
	_float_gains()
	buttons.next.grab_focus.call_deferred()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event)
			else:
				_release(event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			stage.scroll(1.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			stage.scroll(-1.0)
	elif event is InputEventMouseMotion and _pressed:
		_dragged += event.relative.length()
		if _held == NOBODY:
			stage.drag(event.relative)
		elif _dragged >= DRAG:
			_carrying = true
			_carry(event.position)


func _press(event: InputEventMouseButton) -> void:
	_pressed = true
	_dragged = 0.0
	var id: int = stage.pick(event.position) if stage.focus == NOBODY else NOBODY
	if event.double_click and id == main.run.selected and card.visible and card.page == "about":
		_pressed = false
		_toggle_close()
	elif main.run.find(id) != null:
		_held = id


func _release(at: Vector2) -> void:
	var was: bool = _pressed
	_pressed = false
	if _carrying:
		_drop(at)
		return
	_let_go()
	if was and _dragged < DRAG and stage.focus == NOBODY:
		_click(at)


## Back closes the card first; then it is main's.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and card.visible:
		get_viewport().set_input_as_handled()
		close_card()
