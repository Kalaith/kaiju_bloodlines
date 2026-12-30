extends Control
## The game: every kaiju in the paddock, at the place it was given. Dragging
## one puts it somewhere else; clicking one opens its card. What can be done
## any day is along the bottom. Rules live in `run`; this only asks. Back (Esc,
## B) closes the card, and otherwise is handled by main.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const PaddockStage = preload("res://scripts/presentation/kaiju/paddock_stage.gd")
const RampagePanel = preload("res://scripts/presentation/ui/rampage_panel.gd")
const Campaign = preload("res://scripts/rules/campaign.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const CityHall = preload("res://scripts/rules/city_hall.gd")
const CampaignEnd = preload("res://scripts/presentation/ui/campaign_end.gd")
const RaidPanel = preload("res://scripts/presentation/ui/raid_panel.gd")
const GuardWarning = preload("res://scripts/presentation/ui/guard_warning.gd")
const WildsPanel = preload("res://scripts/presentation/ui/wilds_panel.gd")
const KaijuCard = preload("res://scripts/presentation/ui/kaiju_card.gd")
const ChangeScene = preload("res://scripts/presentation/change_scene.gd")
const DayHeading = preload("res://scripts/presentation/ui/day_heading.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const Store = preload("res://scripts/presentation/ui/kaiju_store.gd")
const LabPanel = preload("res://scripts/presentation/ui/lab_panel.gd")
const Mood = preload("res://scripts/rules/mood.gd")
const Sound = preload("res://scripts/presentation/sound.gd")
const Places = preload("res://scripts/presentation/ui/places.gd")
const MarketLetter = preload("res://scripts/presentation/ui/market_letter.gd")
const DropTarget = preload("res://scripts/presentation/ui/drop_target.gd")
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
var places := Places.new(self)
var _row: HBoxContainer
var _store: Store
var _rampage: RampagePanel
var _raid: RaidPanel
var _wilds: WildsPanel
var _over: Control
var _top: VBoxContainer
var _bar: PanelContainer
var _hand := preload("res://scripts/presentation/ui/drag_note.gd").new()
var _floats := FloatText.new()
var _labels: PaddockLabels
## Whether breeding was started from the bar.
var _pairing: bool = false
var _pressed: bool = false
var _dragged: float = 0.0
## The kaiju under the pointer when it was pressed, and whether it is moving.
var _held: int = NOBODY
var _carrying: bool = false
var _over_place: String = ""
var _carried_to: Vector2
var _aim := DropTarget.new()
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
	_floats.font = Style.BOLD
	_floats.font_size = 30
	_floats.outline_size = 10
	_floats.rise = 34.0
	_floats.life = 2.4
	_floats.fade = 0.8
	_labels = PaddockLabels.new(stage, Genes.STATS + [CITY, REST, WATCH, WILDS])
	_over.add_child(_labels)
	_heading = DayHeading.new()
	_rampage = RampagePanel.new(self)
	_raid = RaidPanel.new(self)
	_wilds = WildsPanel.new(self)
	var top: VBoxContainer = Style.ui.vbox(8)
	top.position = Vector2(546, 14)
	top.custom_minimum_size.x = 828
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_raid)
	top.add_child(_wilds)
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
	# Keep the first focusable control on the paddock bar.
	add_child(_heading)
	card = KaijuCard.new(self)
	card.hide()
	add_child(card)
	# Keep the controls in one corner as names, details and pages change size.
	card.resized.connect(_dock_card)
	_dock_card()
	machines = LabPanel.new(self)
	add_child(machines)
	add_child(_hand)
	if _morning == null:
		refresh()
		_celebrate()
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
	_rampage.fill(main.run)
	_raid.fill(main.run)
	_wilds.fill(main.run)
	show_paddock()
	stage.card_open = card.visible
	if card.visible:
		card.fill(main.run.current())
	if machines.visible:
		machines.fill(main.run)
		machines.place(stage)


func _float_gains() -> void:
	_floats.clear()
	_labels.show_results(main.run.news)
	for one: Dictionary in main.run.news:
		if one.text in ["news_evolved", "news_realm", "news_turned"]:
			_roar_when_ready(one.id)


func show_paddock() -> void:
	var elders: Array[RefCounted] = Meadow.kaiju_in(main.run)
	var here: Array = main.run.roster + elders
	stage.selected = main.run.selected if card.visible and card.page != "parents" else NOBODY
	var worn: Array[int] = []
	worn.assign(main.run.roster.filter(func(one: RefCounted) -> bool: return main.run.too_tired(one, one.job)).map(func(one: RefCounted) -> int: return one.id))
	# A raid is in the air; else the days take turns.
	stage.daylight.show_mood("danger" if main.run.raid_day - main.run.day <= 1 else ("morning" if main.run.day % 2 == 1 else "evening"))
	# Dust hangs there until the next morning, also once its report is put away.
	stage.city.smoke_over(main.run.worked, main.run.damaged)
	stage.city.show_confidence(CityHall.look(main.run.confidence))
	stage.skyline.show_look(CityHall.look(main.run.confidence), CityHall.star(main.run), main.portraits)
	stage.skyline.show_banners(MarketLetter.Favourites.banners(main.run, "night_market"), main.portraits)
	stage.show_boss(Boss.nearing(main.run))
	stage.moods = Mood.all(main.run)
	stage.needs = Mood.needs(main.run)
	var built: Array = Machines.works().filter(func(id: String) -> bool: return id in main.run.works)
	var out: Array[int] = main.run.party.duplicate()
	if main.run.guest != 0:
		out.append(main.run.guest)
	stage.show_all(here, out, main.run.eggs, worn, main.run.machines, elders, built)
	stage.grounds.tint_facilities(main.run.infusions)
	var colours: Dictionary = {}
	for kaiju: RefCounted in here:
		if card.visible and card.page in ["parents", "mates", "plan"] and kaiju.id != stage.selected:
			colours[kaiju.id] = Style.palette.good if _may_breed(kaiju) else Style.palette.muted
		elif kaiju.id == stage.selected:
			colours[kaiju.id] = Style.palette.accent
		elif kaiju.id != 0 and kaiju in main.run.idle():
			colours[kaiju.id] = Style.palette.warn
	_labels.run = main.run
	_labels.hinted = _heading.hinted
	_labels.show_facilities(main.run.machines)
	_labels.name_all(here, colours)
	_mark_places()


## Whether it can be picked on the breeding page that is open.
func _may_breed(kaiju: RefCounted) -> bool:
	if kaiju.id == 0:
		return false
	return (main.run.parent_block(kaiju) if card.page == "parents" else main.run.breeding_block(main.run.current(), kaiju)) == ""


func _process(delta: float) -> void:
	_floats.step(delta)
	if _carrying and _aim.is_remembering():
		# It may have run out while the pointer rests.
		_carry(_carried_to)
	_keep_words_clear()
	_over.queue_redraw()
	_over.visible = stage.focus == NOBODY and _store == null


## Tells the labels what lies over the paddock now.
func _keep_words_clear() -> void:
	_labels.blocked.clear()
	_labels.blocked.append(Rect2(_heading.position + _heading.plate().position, _heading.plate().size))
	for panel: Control in [_raid, _wilds, _rampage, _bar, _hand, card]:
		if panel.is_visible_in_tree():
			_labels.blocked.append(panel.get_global_rect())
	_labels.rising.clear()
	for item: Dictionary in _floats.items:
		var room: Rect2 = _float_room(item.at, item.text)
		_labels.rising.append(room.grow_side(SIDE_TOP, _floats.rise * _floats.life))


## What a rising word covers at the spot it starts from.
func _float_room(at: Vector2, text: String) -> Rect2:
	var wide: float = _floats.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _floats.font_size).x + 12.0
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


func _open_store() -> void:
	_store = Store.new(self)
	for panel: Control in [_bar, _top, _heading, _over, card, machines]:
		panel.hide()
	add_child(_store)


func close_store(bought: bool = false) -> void:
	_store.queue_free()
	_store = null
	_bar.show()
	_top.show()
	_heading.show()
	if stage.focus != NOBODY:
		stage.overview()
	if bought:
		open_card(main.run.selected)
		_done("following")
	else:
		_after.call_deferred("store")


func _fill_bar() -> void:
	_clear(_row)
	var idle: int = main.run.idle().size()
	if idle > 0:
		_bar_button("idle", Text.format("play_idle", {"count": idle}), _on_idle).add_theme_color_override("font_color", Style.palette.warn)
	_bar_button("card", Text.label("play_hide_card" if card.visible else "play_card"), _toggle_card)
	_bar_button("pair", Text.label("lab_breed"), _on_breed)
	_bar_button("book", Text.label("book_open"), main.open_book)
	_bar_button("store", Text.label("store_open"), _open_store)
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

func _dock_card() -> void:
	card.position = Vector2(1896.0 - card.size.x, 16.0)


func open_card(id: int) -> void:
	machines.hide()
	_rampage.open = false
	_pairing = false
	main.run.selected = id
	card.page = "about"
	card.show()
	if stage.focus != NOBODY:
		stage.go_close(id)


## One page back in the card, and from its first page out of it.
func _step_back() -> void:
	if card.page in ["parents", "mates", "plan"]:
		cancel_breeding()
	elif card.page != "about":
		show_page("about")
	else:
		close_card()


func close_card() -> void:
	card.hide()
	var opener: String = "pair" if _pairing else "card"
	_pairing = false
	if stage.focus != NOBODY:
		stage.overview()
	_done(opener)


## What the lab can buy, for one training ground or altogether.
func open_machines(ground: String) -> void:
	if card.visible:
		close_card()
	machines.ground = ground
	machines.show()
	_rampage.open = false
	_done("machines_close")


func close_machines() -> void:
	machines.hide()
	_done("machines")


## What City Hall thinks of the lab and has on offer, from the gate or the heading.
func toggle_hall() -> void:
	if _rampage.open:
		close_hall()
		return
	machines.hide()
	card.hide()
	if stage.focus != NOBODY:
		stage.overview()
	_rampage.open = true
	_done("hall_close")


func close_hall() -> void:
	_rampage.open = false
	_done("next")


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
	# Closing a page leads back to the button that opened it.
	var opener: String = {"mates": "breed", "wilds": "following"}.get(card.page, card.page)
	card.page = page
	_after.call_deferred(opener if page == "about" else {"mates": "cancel", "leave": "cancel", "genes": "genes", "essence": "essence"}[page])


## The essence page stays open, to share essence out among several.
func step_choice(by: int) -> void:
	var page: String = card.page
	var roster: Array[RefCounted] = main.run.roster
	open_card(roster[posmod(roster.find(main.run.current()) + by, roster.size())].id)
	if page == "essence":
		card.page = page
	_done("previous" if by < 0 else "following")


# --- carrying ---

func _mark_places() -> void:
	var carried: RefCounted = main.run.find(_held) if _carrying else null
	_labels.mark_places(self, carried, _over_place)


func _carry(at: Vector2) -> void:
	var one: RefCounted = main.run.find(_held)
	_carried_to = at
	_over_place = _target_at(at, one)
	stage.carry(_held, _over_place, Mood.over(one, _over_place))
	var blocked: bool = _over_place != "" and places.block(one, _over_place) != ""
	_hand.carry(at, Style.resident(one, main.run.living()), places.promise(one, _over_place) if blocked or _over_place == WILDS else "", blocked)
	_mark_places()


## Where it would go now, the same for the light under it and for letting go.
func _target_at(at: Vector2, one: RefCounted) -> String:
	var found: Dictionary = stage.target_at(at).merged({"sign": _labels.sign_at(at)})
	return _aim.pick(found, Time.get_ticks_msec(), func(place: String) -> bool: return places.block(one, place) == "")


func _drop(at: Vector2) -> void:
	var kaiju: RefCounted = main.run.find(_held)
	# Let go where it was last held, it goes to what was lit.
	var place: String = _over_place if at == _carried_to else _target_at(at, kaiju)
	_let_go()
	_labels.hinted = _heading.hinted
	if place == "":
		_mark_places()
		return
	var block: String = places.block(kaiju, place)
	if block != "":
		var prior: String = CITY if kaiju.id in main.run.party else ("festival" if kaiju.id == main.run.guest else kaiju.job)
		main.hints.turned_down(Style.resident(kaiju, main.run.living()), places.name_of(place), block)
		_heading.fill(main.run)
		_hand.rejected(at, places.promise(kaiju, place), Style.resident(kaiju, main.run.living()), places.name_of(prior))
		_mark_places()
		return
	elif place == WILDS:
		# Too grave for a slip of the hand: its card asks first.
		open_card(kaiju.id)
		card.page = "wilds"
		_done("cancel")
		return
	else:
		places.send(kaiju, place)
		main.hints.dropped()
		if place == "treatment" and place not in main.run.infusions:
			open_machines(place)
			return
	_done("next")


func _let_go() -> void:
	_held = NOBODY
	places.risk = -1.0
	_carrying = false
	_aim.forget()
	_over_place = ""
	stage.carry(NOBODY, "", 0)
	_hand.hide()


# --- acting ---

## Refreshed after the pressed button has finished its own signal. `focus`
## names the button to keep hold of, for keys and gamepad.
func _done(focus: String) -> void:
	main.save()
	_after.call_deferred(focus)


func _after(focus: String) -> void:
	refresh()
	take_focus(focus)


func take_focus(focus: String) -> void:
	if focus == "morning":
		focus = _morning_focus()
	if buttons.has(focus) and (buttons[focus] is LineEdit or not buttons[focus].disabled):
		buttons[focus].grab_focus()
	else:
		buttons.next.grab_focus()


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


func _on_wilds(kaiju: RefCounted, region: String) -> void:
	if Wilds.send(main.run, kaiju, region):
		main.run.news.push_front({"text": "news_wilds", "args": {"name": kaiju.genome.name}, "id": 0})
		_see_off()


## It is gone: its card closes and the camera steps back.
func _see_off() -> void:
	card.page = "about"
	card.hide()
	if stage.focus != NOBODY:
		stage.overview()
	_done("next")


func _on_raid_read() -> void:
	main.run.raid_report = {}
	_done("morning")
	# After the refresh, which would take the focus.
	_celebrate.call_deferred()


func _on_report_read() -> void:
	main.run.report = {}
	_done("morning")
	# After the refresh, which would take the focus.
	_celebrate.call_deferred()


## The World Eater is beaten: once, when the morning's reports are read.
func _celebrate() -> void:
	if Campaign.is_due(main.run):
		add_child(CampaignEnd.new(self, buttons.next))
	MarketLetter.open_next.call_deferred(self)


## A click on the paddock: opens that kaiju's card, or picks the mate being
## asked for. A training ground opens what can be bought for it, and the grass
## closes whatever is open.
func _click(at: Vector2) -> void:
	var kaiju: RefCounted = main.run.anyone(stage.pick(at))
	var facility: String = _labels.facility_at(at)
	if facility != "":
		open_machines(facility)
	elif card.visible and kaiju == null:
		close_card()
	elif card.visible and card.page in ["parents", "mates", "plan"]:
		if _may_breed(kaiju):
			if card.page == "parents":
				_on_parent(kaiju)
			else:
				_on_mate(kaiju)
	elif kaiju != null and kaiju not in main.run.roster:
		main.open_book(kaiju.id)
	elif kaiju != null:
		_on_select(kaiju.id)
	elif stage.place_at(at) in Genes.STATS or stage.place_at(at) in Machines.FACILITIES:
		open_machines(stage.place_at(at))
	elif stage.place_at(at) == CITY:
		toggle_hall()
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
	if GuardWarning.is_needed(main.run):
		var warning := GuardWarning.new(self, _end_day)
		add_child(warning)
		warning.ask(buttons.next)
		return
	_end_day()


func _end_day() -> void:
	_rampage.open = false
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
	buttons[_morning_focus()].grab_focus.call_deferred()
	MarketLetter.open_next.call_deferred(self)


func _morning_focus() -> String:
	for key: String in ["raid_done", "wilds_done", "egg_leave_0", "report"]:
		if buttons.has(key):
			return key
	return "next"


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
	if not was or _dragged >= DRAG:
		return
	if stage.focus == NOBODY:
		_click(at)
	elif card.visible:
		close_card()


## Back closes the card or the machines first; then it is main's.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _store != null:
		get_viewport().set_input_as_handled()
		close_store()
	elif event.is_action_pressed("ui_cancel") and card.visible:
		get_viewport().set_input_as_handled()
		_step_back()
	elif event.is_action_pressed("ui_cancel") and machines.visible:
		get_viewport().set_input_as_handled()
		close_machines()
	elif event.is_action_pressed("ui_cancel") and _rampage.open:
		get_viewport().set_input_as_handled()
		close_hall()
