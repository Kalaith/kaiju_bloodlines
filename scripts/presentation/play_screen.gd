extends Control
## The game: every kaiju in the paddock, at the place it was given. Dragging
## one puts it somewhere else; clicking one opens its card. What can be done
## any day is along the bottom. Rules live in `run`; this only asks. Back (Esc,
## B) closes the card, and otherwise is handled by main.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const PaddockStage = preload("res://scripts/presentation/kaiju/paddock_stage.gd")
const RampagePanel = preload("res://scripts/presentation/ui/rampage_panel.gd")
const RaidPanel = preload("res://scripts/presentation/ui/raid_panel.gd")
const WildsPanel = preload("res://scripts/presentation/ui/wilds_panel.gd")
const KaijuCard = preload("res://scripts/presentation/ui/kaiju_card.gd")
const ChangeScene = preload("res://scripts/presentation/change_scene.gd")
const DayHeading = preload("res://scripts/presentation/ui/day_heading.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const LabPanel = preload("res://scripts/presentation/ui/lab_panel.gd")
const Mood = preload("res://scripts/rules/mood.gd")
const Sound = preload("res://scripts/presentation/sound.gd")
const PaddockLabels = preload("res://scripts/presentation/ui/paddock_labels.gd")
const FloatText = preload("res://addons/hatchery/fx/float_text.gd")

const SMALL: int = 20
## Pixels the pointer moves before a click becomes a drag.
const DRAG: float = 10.0
const NOBODY: int = -1
const CITY: String = PaddockStage.Grounds.CITY
const REST: String = PaddockStage.Grounds.REST
const WATCH: String = PaddockStage.Grounds.WATCH
const WILDS: String = PaddockStage.Grounds.WILDS

var main: Node
var stage: PaddockStage
var card: KaijuCard
## What the checks and captures press: "next", "pair", "genes".
var buttons: Dictionary = {}
var _heading: DayHeading
var machines: LabPanel
var _row: HBoxContainer
var _offer: PanelContainer
var _rampage: RampagePanel
var _raid: RaidPanel
var _wilds: WildsPanel
## The district last night's rampage was in: {day, district}.
var _smoking: Dictionary = {}
## The risk of standing watch for whoever is being carried, worked out once.
var _risk: float = -1.0
var _over: Control
var _top: VBoxContainer
var _bar: PanelContainer
var _hand: Label
var _floats := FloatText.new()
var _labels: PaddockLabels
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
## The night's changes still to be shown when this opens after a raid, or null.
var _morning: Variant


func _init(owner_main: Node, morning: Variant = null) -> void:
	main = owner_main
	_morning = morning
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
	_labels = PaddockLabels.new(stage, Genes.STATS + [CITY, REST, WATCH, WILDS])
	_over.add_child(_labels)
	_heading = DayHeading.new()
	add_child(_heading)
	_offer = Style.ui.panel(0.92, 14)
	_offer.custom_minimum_size.x = 828
	_rampage = RampagePanel.new(self)
	_raid = RaidPanel.new(self)
	_wilds = WildsPanel.new(self)
	var top: VBoxContainer = Style.ui.vbox(8)
	top.position = Vector2(546, 14)
	top.custom_minimum_size.x = 828
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_raid)
	top.add_child(_wilds)
	top.add_child(_offer)
	top.add_child(_rampage)
	_top = top
	add_child(top)
	var bar: PanelContainer = Style.ui.panel(0.9, 10)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_right = -40
	bar.offset_bottom = -20
	_bar = bar
	add_child(bar)
	_row = Style.ui.hbox(8)
	bar.add_child(_row)
	card = KaijuCard.new(self)
	card.hide()
	add_child(card)
	machines = LabPanel.new(self)
	add_child(machines)
	_hand = Style.shadowed(Style.ui.label("", 26, Style.palette.accent))
	_hand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hand.size = Vector2(420, 40)
	_hand.hide()
	add_child(_hand)
	if _morning == null:
		refresh()
		return
	stage.opened = true
	if not _morning.is_empty():
		_show_changes(_morning)
		return
	refresh()
	# Once the camera has found its place.
	create_tween().tween_callback(_wake).set_delay(0.3)


static func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func refresh() -> void:
	buttons.clear()
	_heading.fill(main.run)
	_fill_bar()
	_fill_offer()
	_rampage.fill(main.run)
	_raid.fill(main.run.raid_report)
	_wilds.fill(main.run.wilds_report)
	show_paddock()
	if card.visible:
		card.fill(main.run.current())
		_place_card()
	if machines.visible:
		machines.fill(main.run)
		machines.position = Vector2(1880.0 - machines.size.x, maxf(1080.0 - 108.0 - machines.size.y, 12.0))


func _float_gains() -> void:
	_floats.clear()
	for one: Dictionary in main.run.news:
		if one.text == "news_trained" and one.args.gain > 0:
			_rise(stage.head_point(one.id), "+%d" % one.args.gain, Style.palette.good)
		elif one.text == "news_exhausted":
			_rise(stage.head_point(one.id), Text.label("float_rested"), Style.palette.warn)
		elif one.text == "news_watched":
			_rise(stage.head_point(one.id), Text.label("float_insight"), Style.palette.accent)
		elif one.text in ["news_evolved", "news_realm", "news_turned"]:
			_roar_when_ready(one.id)


func show_paddock() -> void:
	var elders: Array[RefCounted] = Meadow.kaiju_in(main.run)
	var here: Array = main.run.roster + elders
	if main.run.visitor != null:
		here.append(main.run.visitor)
	stage.selected = main.run.selected if card.visible and card.page != "parents" else NOBODY
	var worn: Array[int] = []
	worn.assign(main.run.roster.filter(func(one: RefCounted) -> bool: return main.run.too_tired(one, one.job)).map(func(one: RefCounted) -> int: return one.id))
	# A raid is in the air; else the days take turns.
	stage.daylight.show_mood("danger" if main.run.raid_day - main.run.day <= 1 else ("morning" if main.run.day % 2 == 1 else "evening"))
	# It smokes until the next morning, also once its report is put away.
	if _smoking.get("day", 0) != main.run.day or not main.run.report.is_empty():
		_smoking = {"day": main.run.day, "district": main.run.report.get("district", "")}
	stage.city.smoke_over(_smoking.district)
	stage.moods = Mood.all(main.run)
	stage.show_all(here, main.run.party, main.run.eggs, worn, main.run.machines, elders, main.run.works.keys())
	var colours: Dictionary = {}
	for kaiju: RefCounted in here:
		if card.visible and card.page in ["parents", "mates", "plan"] and kaiju.id != stage.selected:
			colours[kaiju.id] = Style.palette.good if _may_breed(kaiju) else Style.palette.muted
		elif kaiju.id == stage.selected:
			colours[kaiju.id] = Style.palette.accent
		elif kaiju.id != 0 and kaiju in main.run.idle():
			colours[kaiju.id] = Style.palette.warn
	_labels.run = main.run
	_labels.name_all(here, colours)
	_mark_places()


## Whether it can be picked on the breeding page that is open.
func _may_breed(kaiju: RefCounted) -> bool:
	if kaiju.id == 0:
		return false
	return (main.run.parent_block(kaiju) if card.page == "parents" else main.run.breeding_block(main.run.current(), kaiju)) == ""


func _process(delta: float) -> void:
	_floats.step(delta)
	_keep_words_clear()
	_over.queue_redraw()
	_over.visible = stage.focus == NOBODY


## Tells the labels what lies over the paddock now.
func _keep_words_clear() -> void:
	_labels.blocked.clear()
	_labels.blocked.append(Rect2(_heading.position + _heading.plate().position, _heading.plate().size))
	for panel: Control in [_raid, _wilds, _offer, _rampage, _bar]:
		if panel.is_visible_in_tree():
			_labels.blocked.append(panel.get_global_rect())
	_labels.rising.clear()
	for item: Dictionary in _floats.items:
		var room: Rect2 = _float_room(item.at, item.text)
		_labels.rising.append(room.grow_side(SIDE_TOP, _floats.rise * _floats.life))


## What a rising word covers at the spot it starts from.
func _float_room(at: Vector2, text: String) -> Rect2:
	var wide: float = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _floats.font_size).x + 12.0
	return Rect2(at.x - wide * 0.5, at.y - _floats.font_size, wide, _floats.font_size + 8.0)


## A rising word, started beside any name it would cross and above any other rising
## word it would cover. All rise alike, so they stay apart.
func _rise(at: Vector2, text: String, colour: Color) -> void:
	for name_room: Rect2 in _labels.name_rooms():
		var way: Rect2 = _float_room(at, text).grow_side(SIDE_TOP, _floats.rise * _floats.life)
		if way.intersects(name_room):
			var left: bool = at.x < name_room.get_center().x
			at.x = name_room.position.x - way.size.x * 0.5 if left else name_room.end.x + way.size.x * 0.5
	for i in range(_floats.items.size()):
		for item: Dictionary in _floats.items:
			var other: Rect2 = _float_room(item.at - Vector2(0, item.age * _floats.rise), item.text)
			if _float_room(at, text).intersects(other):
				at.y = other.position.y - 10.0
	_floats.add(at, text, colour)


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
	_bar_button("book", Text.label("book_open"), main.open_book)
	_bar_button("machines", Text.label("play_machines"), _toggle_machines)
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
	var panel := Rect2(_top.position, Vector2(_top.get_combined_minimum_size().x, 330))
	if _rampage.visible and panel.intersects(Rect2(card.position, card.size)):
		card.position.x = panel.end.x + 12.0 if card.position.x > 740.0 else panel.position.x - 12.0 - card.size.x


func open_card(id: int) -> void:
	machines.hide()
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


## What the lab can buy, for one training ground or altogether.
func open_machines(ground: String) -> void:
	if card.visible:
		close_card()
	machines.ground = ground
	machines.show()
	_done("machines_close")


func close_machines() -> void:
	machines.hide()
	_done("machines")


func _toggle_machines() -> void:
	if machines.visible:
		close_machines()
	else:
		open_machines("")


func _on_buy(id: String) -> void:
	if Machines.buy(main.run, id) and Machines.one(id).has("ground"):
		_rise(stage.sign_point(Machines.one(id).ground) - Vector2(0, 120), Machines.one(id).name, Style.palette.good)
	_done("machines_close")


func _on_improve(id: String) -> void:
	if Machines.improve(main.run, id):
		_done("improve_" + id)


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
	if place == WILDS:
		return Wilds.block(main.run, kaiju)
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
	_labels.urgent = _over_place if carried != null else ""
	for job: String in _labels.signs:
		var sign: Label = _labels.signs[job]
		var colour: Color = Style.palette.muted
		var words: String = _place_name(job)
		stage.grounds.glow(job)
		if carried != null:
			var block: String = place_block(carried, job)
			var here: bool = _over_place == job
			colour = Style.palette.bad if block != "" else (Style.palette.accent if here else Style.palette.text)
			words = _promise(carried, job)
			stage.grounds.glow(job, colour if here else Color(colour, 1.0).darkened(0.45))
		_labels.say(job, words)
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
	if job == WILDS:
		return Text.format("promise_wilds", {"risk": Style.percent(Wilds.risk(kaiju))})
	if job == REST:
		return Text.format("promise_rest", {"tired": mini(kaiju.fatigue, main.run.rest_worth(kaiju))}) if kaiju.fatigue > 0 else Text.label("place_rest")
	if main.run.too_tired(kaiju, job):
		return "%s: %s" % [Genes.data().stats[job], Text.label("ground_tired")]
	var text: String = Text.format("promise_untried", {"stat": Genes.data().stats[job]})
	if Knowledge.can_foretell(kaiju, job):
		text = Text.format("float_gain", {"gain": points(kaiju, job), "stat": Genes.data().stats[job]})
	var together: Dictionary = main.run.company(kaiju, job)
	if together.kind == "":
		return text
	text += ", " + Text.format("promise_" + together.kind, {"name": together.partner.genome.name})
	var other: String = together.partner.element()
	return text if Attune.harm(kaiju, other) == 0.0 else text + ", " + Text.format("promise_harm", {"element": Genes.element(other).name})


## With a raid in sight, the real risk of dying in it.
func _promise_watch(kaiju: RefCounted) -> String:
	if main.run.too_tired(kaiju, WATCH):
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
		_rise(at, Text.label(block), Style.palette.bad)
	elif place == WILDS:
		# Too grave for a slip of the hand: its card asks first.
		open_card(kaiju.id)
		card.page = "wilds"
		_done("cancel")
		return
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
		_rise(stage.head_point(kaiju.id), Text.format("float_hurt" if harmed else "float_absorbed", {"element": Genes.element(element).name}),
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
	machines.hide()
	card.page = "parents"
	card.show()
	_done("cancel")


func _on_parent(kaiju: RefCounted) -> void:
	main.run.selected = kaiju.id
	card.page = "mates"
	_done("cancel")


## Back one step: to the first parent, to the card it was asked from, or out.
func cancel_breeding() -> void:
	if card.page == "plan":
		card.page = "mates"
		_done("cancel")
	elif not _pairing:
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


func _on_leave(kaiju: RefCounted, honoured: bool, to_meadow: bool = false) -> void:
	var name_was: String = kaiju.genome.name
	var worth: String = Style.percent(Leaving.worth(kaiju))
	if not (Leaving.retire(main.run, kaiju, to_meadow) if honoured else Leaving.exile(main.run, kaiju)):
		return
	main.run.news.push_front({"text": ("news_meadow" if to_meadow else "news_retired") if honoured else "news_exiled", "args": {"name": name_was, "worth": worth}, "id": 0})
	_see_off()


func _on_wilds(kaiju: RefCounted) -> void:
	if Wilds.send(main.run, kaiju):
		main.run.news.push_front({"text": "news_wilds", "args": {"name": kaiju.genome.name}, "id": 0})
		_see_off()


## It is gone: its card closes and the camera steps back.
func _see_off() -> void:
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
## asked for. A training ground opens what can be bought for it, and the grass
## closes whatever is open.
func _click(at: Vector2) -> void:
	var kaiju: RefCounted = main.run.anyone(stage.pick(at))
	if card.visible and card.page in ["parents", "mates", "plan"]:
		if kaiju != null and _may_breed(kaiju):
			if card.page == "parents":
				_on_parent(kaiju)
			else:
				_on_mate(kaiju)
	elif kaiju != null and kaiju not in main.run.roster:
		main.open_book(kaiju.id)
	elif kaiju != null:
		_on_select(kaiju.id)
	elif card.visible:
		close_card()
	elif stage.place_at(at) in Genes.STATS:
		open_machines(stage.place_at(at))
	elif machines.visible:
		close_machines()


## Shows what these two would pass on; the egg is laid from there.
func _on_mate(other: RefCounted) -> void:
	card.mate = other.id
	card.page = "plan"
	_done("lay")


func _on_lay() -> void:
	main.run.breed(main.run.current(), main.run.anyone(card.mate))
	card.page = "about"
	if _pairing:
		_pairing = false
		card.hide()
	if stage.focus != NOBODY:
		stage.overview()
	_rise(stage.nest_point() + Vector2(190, -110), Text.label("egg_laid"), Style.palette.good)
	_done("next")


func _on_next_day() -> void:
	card.page = "about"
	if _pairing:
		_pairing = false
		card.hide()
	var before: Dictionary = {}
	for one: RefCounted in main.run.living():
		before[one.id] = one.snapshot()
	main.run.next_day()
	Sound.play("night")
	main.save()
	var changes: Array[Dictionary] = ChangeScene.found(before, main.run) if main.shows_changes else ([] as Array[Dictionary])
	if main.shows_changes and main.run.raid_report.get("battle") != null:
		main.open_raid(main.open_morning.bind(changes))
		return
	if not changes.is_empty():
		_show_changes(changes)
		return
	refresh()
	_wake()


func _wake() -> void:
	_float_gains()
	buttons.next.grab_focus.call_deferred()


## The night's changes one by one, with nothing else on the screen.
func _show_changes(changes: Array[Dictionary]) -> void:
	var scene := ChangeScene.new(self, changes)
	var seen: Array = [_heading, _top, _bar, card, machines].filter(func(one: Control) -> bool: return one.visible)
	refresh()
	for one: Control in seen:
		one.hide()
	scene.finished.connect(func() -> void:
		for one: Control in seen:
			one.show()
		refresh()
		_wake())
	add_child(scene)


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


## Back closes the card or the machines first; then it is main's.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and card.visible:
		get_viewport().set_input_as_handled()
		close_card()
	elif event.is_action_pressed("ui_cancel") and machines.visible:
		get_viewport().set_input_as_handled()
		close_machines()
