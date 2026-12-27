extends Control
## A battle from start to finish: choose who goes and whom each one faces,
## watch it, and see how it ended. The battle is settled by the rules the
## moment it starts and saved; this plays its log back, so watching, skipping
## or leaving never changes the outcome. Back returns to the paddock.
const RaidPanel = preload("res://scripts/presentation/ui/raid_panel.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")
const Champions = preload("res://scripts/rules/champions.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const CityHall = preload("res://scripts/rules/city_hall.gd")
const ArenaStage = preload("res://scripts/presentation/kaiju/arena_stage.gd")
const Sound = preload("res://scripts/presentation/sound.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")
const FightMeters = preload("res://scripts/presentation/ui/fight_meters.gd")
const FightWords = preload("res://scripts/presentation/ui/fight_words.gd")
const FloatText = preload("res://addons/hatchery/fx/float_text.gd")

const SMALL: int = 20
const PER_PAGE: int = 6
## How long before a blow lands its swing starts.
const SWING: float = 0.4
## Seconds before a power lands when its owner starts it.
const BREATH: float = 0.65
const FAST: float = 2.5
## Seconds before the same word is called out again over the same kaiju.
const AGAIN: float = 8.0

var main: Node
var stage: ArenaStage
var buttons: Dictionary = {}
## "choose", "watch" or "done"
var phase: String = "choose"
var team: Array[int] = []
## Both teams as they went in; the run moves on to its next rivals at once.
var mine: Array = []
var theirs: Array = []
var battle: RefCounted
## A raid already fought (`run.raid_report`), played back; empty for a challenge.
var replay: Dictionary = {}
## Opens what comes after a replay.
var _after_replay: Callable
var _rank: int = 0
## Where in the city this is.
var _district: String = ""
var _prize: String = ""
var _amount: int = int(Battle.data().win_essence)
var _gained_potential: bool = false
var _clock: float = 0.0
var _told: int = 0
var _swung: int = 0
## The same for powers.
var _blown: int = 0
var _ending: float = 0.0
var _fast: bool = false
var _swapping: int = -1
var _page: int = 0
var _dragging: bool = false
var _dragged: float = 0.0
var _health: Array[float] = []
var _title: Label
var _subtitle: Label
var _left: PanelContainer
var _pairs: VBoxContainer
var _right: PanelContainer
var _notes: VBoxContainer
var _row: HBoxContainer
var _over: Control
var _tags: Array[VBoxContainer] = []
var _floats := FloatText.new()
## "who:trait" -> when it was last called out.
var _called: Dictionary = {}
var _call: Label
var _meters: FightMeters


func _init(owner_main: Node, raid: Dictionary = {}, after: Callable = owner_main.open_paddock) -> void:
	main = owner_main
	replay = raid
	_after_replay = after
	name = "FightScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	stage = ArenaStage.new()
	stage.city.show_confidence(CityHall.look(main.run.confidence))
	stage.lift = 0.03
	add_child(stage)
	stage.face_on()
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(func() -> void: _floats.draw(_over))
	add_child(_over)
	_floats.font = Style.BOLD
	_floats.font_size = 34
	_floats.outline_size = 10
	_floats.rise = 70.0
	_floats.life = 1.1
	_floats.fade = 0.4
	var heading: VBoxContainer = Style.ui.vbox(0)
	heading.position = Vector2(40, 22)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heading)
	_title = _shadowed(Style.ui.heading("", 52))
	_subtitle = _shadowed(Style.ui.label("", 24))
	heading.add_child(_title)
	heading.add_child(_subtitle)
	_left = Style.ui.panel(0.88, 18)
	_left.position = Vector2(40, 140)
	add_child(_left)
	_pairs = Style.ui.vbox(5)
	_left.add_child(_pairs)
	_right = Style.ui.panel(0.88, 18)
	_right.position = Vector2(1460, 40)
	add_child(_right)
	_notes = Style.ui.vbox(5)
	_right.add_child(_notes)
	_call = _shadowed(Style.ui.label("", 32, Style.palette.accent))
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call.position = Vector2(360, 100)
	_call.size = Vector2(1200, 50)
	add_child(_call)
	var bar: PanelContainer = Style.ui.panel(0.9, 12)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 40
	bar.offset_right = -40
	bar.offset_top = -152
	bar.offset_bottom = -22
	add_child(bar)
	_row = Style.ui.hbox(10)
	bar.add_child(_row)
	if not replay.is_empty():
		mine = replay.guards
		theirs = replay.raiders
		_title.text = Text.label("raid_title") if replay.boss == "" else theirs[0].genome.name
		stage.show_teams(mine, theirs, Battle.lanes(mine.size(), theirs.size()), Battle.lanes(theirs.size(), mine.size()))
		_watch(replay.battle)
		return
	team = main.run.suggested_team()
	theirs = main.run.rivals()
	_rank = main.run.rank + 1
	_prize = main.run.prize_element()
	_amount = main.run.prize_amount()
	_district = Rampage.data().districts.keys()[_rank % Rampage.data().districts.size()]
	stage.go_to(_district)
	_choose()


## The game's speed belongs to this screen only.
func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _shadowed(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 0.85))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


# --- choosing ---

func _choose(focus: String = "start") -> void:
	buttons.clear()
	mine = team.map(main.run.find)
	_title.text = Text.format("fight_title", {"rank": _rank, "place": Rampage.district(_district).name})
	_subtitle.text = Text.format("fight_choose", {"most": int(Battle.data().team_size)})
	# Whoever has a name is worth more than the instructions by then.
	var champion: String = Champions.of(main.run)
	if champion != "":
		_subtitle.text = Text.format("fight_champion", {"name": Champions.one(champion).name, "line": Champions.one(champion).line})
	stage.show_teams(mine, theirs, Battle.lanes(mine.size(), theirs.size()) if not mine.is_empty() else ([] as Array[int]),
		Battle.lanes(theirs.size(), maxi(mine.size(), 1)))
	_make_tags()
	_fill_pairs()
	_fill_notes()
	_fill_cards()
	var wanted: Button = buttons.get(focus)
	if wanted == null or wanted.disabled:
		wanted = buttons.leave if buttons.start.disabled else buttons.start
	wanted.grab_focus()


func _line(kaiju: RefCounted) -> String:
	var full: String = Style.resident(kaiju, main.run.living()) if kaiju in mine else kaiju.genome.name
	return Text.format("fight_line", {"name": Style.compact(full, SMALL, 142), "species": kaiju.species(), "strength": Style.short(kaiju.strength())})


func _note(into: Container, text: String, colour: Variant = null) -> void:
	var label: Label = Style.ui.wrapped(text, SMALL, Style.palette.muted if colour == null else colour)
	label.custom_minimum_size.x = 384
	into.add_child(label)


func _fill_pairs() -> void:
	_clear(_pairs)
	if mine.is_empty():
		_note(_pairs, Text.label("fight_nobody"), Style.palette.warn)
	var my_lanes: Array[int] = Battle.lanes(maxi(mine.size(), 1), theirs.size())
	var their_lanes: Array[int] = Battle.lanes(theirs.size(), maxi(mine.size(), 1))
	var count: int = mini(maxi(mine.size(), 1), theirs.size())
	for lane in range(count):
		_pairs.add_child(Style.ui.label(Text.format("fight_lane", {"number": lane + 1}), 26, Style.palette.accent))
		for i in range(mine.size()):
			if my_lanes[i] != lane:
				continue
			var button: Button = Style.ui.button(_line(mine[i]), _on_swap.bind(i), i == _swapping, SMALL)
			button.tooltip_text = Style.resident(mine[i], main.run.living())
			button.custom_minimum_size = Vector2(384, 42)
			button.clip_text = true
			Icon.onto(button, mine[i].element(), 22.0)
			_pairs.add_child(button)
			buttons["swap_%d" % i] = button
		for j in range(theirs.size()):
			if their_lanes[j] != lane:
				continue
			var row: HBoxContainer = Style.ui.hbox(8)
			row.add_child(Icon.of(theirs[j].element(), 22.0))
			var rival: Label = Style.ui.wrapped(Text.format("fight_against", {"line": _line(theirs[j])}), SMALL)
			rival.custom_minimum_size.x = 384 - 8 - 22 * Genes.makeup(theirs[j].element()).size()
			row.add_child(rival)
			_pairs.add_child(row)
			_note_edges(my_lanes, lane, theirs[j])
	if count > 1:
		_note(_pairs, Text.label("fight_swap" if _swapping == -1 else "fight_swap_with"), Style.palette.muted if _swapping == -1 else Style.palette.warn)
	_left.reset_size()


## Which of my elements in this fight are strong or weak against a rival's.
func _note_edges(my_lanes: Array[int], lane: int, foe: RefCounted) -> void:
	var rival: String = foe.element()
	var seen: Array[String] = []
	for i in range(mine.size()):
		var own: String = mine[i].element()
		var edge: int = Battle.advantage(mine[i], foe)
		if my_lanes[i] == lane and edge != 0 and own not in seen:
			seen.append(own)
			_note(_pairs, Text.format("fight_strong" if edge > 0 else "fight_weak", {"element": Genes.element(own).name, "other": Genes.element(rival).name}),
				Style.palette.good if edge > 0 else Style.palette.bad)


func _fill_notes() -> void:
	_clear(_notes)
	_notes.add_child(Style.ui.label(Text.label("fight_rules_title"), 26, Style.palette.accent))
	_note(_notes, Text.label("fight_rules"))
	_note(_notes, Text.format("fight_prize", {"amount": _amount, "element": Genes.element(_prize).name}))
	_notes.add_child(Style.ui.label(Text.label("fight_abilities"), 26, Style.palette.accent))
	var told: Array[String] = []
	for kaiju: RefCounted in mine + theirs:
		for form: String in kaiju.forms:
			if form not in told:
				told.append(form)
				_note(_notes, Text.format("fight_ability", {"name": Genes.form(form).name,
					"text": Battle.data().traits[form].text if form in main.run.seen else Text.label("fight_unseen")}))
	for kaiju: RefCounted in mine + theirs:
		if kaiju.legend != "" and kaiju.legend not in told:
			told.append(kaiju.legend)
			_note(_notes, Text.format("fight_ability", {"name": Legends.one(kaiju.legend).name,
				"text": Legends.one(kaiju.legend).text if "legend:" + kaiju.legend in main.run.seen else Text.label("fight_unseen")}))
	for kaiju: RefCounted in mine + theirs:
		for power: String in kaiju.powers():
			if power not in told:
				told.append(power)
				_note(_notes, Text.format("fight_ability", {"name": Powers.data().powers[power].name,
					"text": Powers.data().powers[power].text if "power:" + power in main.run.seen else Text.label("fight_unseen")}))
	for kaiju: RefCounted in mine + theirs:
		if not kaiju.gifts.is_empty():
			_note(_notes, Text.format("fight_gifts", {"name": kaiju.genome.name, "gifts": Style.gifts(kaiju)}))
	if told.is_empty():
		_note(_notes, Text.label("fight_no_abilities"))
	_right.reset_size()


func _fill_cards() -> void:
	_clear(_row)
	var roster: Array[RefCounted] = main.run.roster
	var pages: int = ceili(float(roster.size()) / PER_PAGE)
	if pages > 1:
		_row.add_child(_turner("<", -1, _page > 0))
	for kaiju: RefCounted in roster.slice(_page * PER_PAGE, (_page + 1) * PER_PAGE):
		var chosen: bool = kaiju.id in team
		var block: String = main.run.fight_block(kaiju)
		var state: String = Text.label("fight_in") if chosen else (Text.label(block) if block != "" else Text.format("fight_strength", {"strength": Style.short(kaiju.strength())}))
		var full: String = Style.resident(kaiju, main.run.living())
		var card: Button = Style.ui.button(Text.format("fight_card", {"name": Style.compact(full, 18, 150), "species": kaiju.species(), "state": state}), _on_card.bind(kaiju.id), chosen, 18)
		card.custom_minimum_size = Vector2(196, 104)
		card.clip_text = true
		card.tooltip_text = full + "\n" + state
		Icon.onto(card, kaiju.element(), 20.0)
		card.disabled = block != "" or (not chosen and team.size() >= int(Battle.data().team_size))
		_row.add_child(card)
		buttons["card_%d" % kaiju.id] = card
	if pages > 1:
		_row.add_child(_turner(">", 1, _page < pages - 1))
	_row.add_child(Style.ui.spacer())
	buttons.leave = _bar_button("fight_leave", main.open_paddock)
	buttons.start = _bar_button("fight_start", _on_start, true)
	buttons.start.disabled = team.is_empty()


func _bar_button(key: String, action: Callable, primary: bool = false) -> Button:
	var button: Button = Style.ui.button(Text.label(key), action, primary, 26 if primary else 22)
	button.custom_minimum_size.x = 150
	_row.add_child(button)
	return button


func _turner(text: String, by: int, on: bool) -> Button:
	var button: Button = Style.ui.button(text, _turn_page.bind(by), false, 24)
	button.disabled = not on
	return button


func _turn_page(by: int) -> void:
	_page += by
	_choose.call_deferred()


func _on_card(id: int) -> void:
	if id in team:
		team.erase(id)
	elif team.size() < int(Battle.data().team_size):
		team.append(id)
	_swapping = -1
	_choose.call_deferred("card_%d" % id)


func _on_swap(at: int) -> void:
	if _swapping == -1 or _swapping == at:
		_swapping = at if _swapping == -1 else -1
	else:
		var other: int = team[at]
		team[at] = team[_swapping]
		team[_swapping] = other
		_swapping = -1
	_choose.call_deferred("swap_%d" % at)


# --- watching ---

func _make_tags() -> void:
	for tag in _tags:
		tag.queue_free()
	_tags.clear()
	for kaiju: RefCounted in mine + theirs:
		var tag: VBoxContainer = Style.ui.vbox(2)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var own: bool = _tags.size() < mine.size()
		var full: String = Style.resident(kaiju, mine) if own else kaiju.genome.name
		var label: Label = _shadowed(Style.ui.label(Style.compact(full, SMALL, 180), SMALL, Style.palette.text if own else Style.palette.warn))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_child(label)
		var bar: ProgressBar = Style.ui.meter(100.0, 100.0, 130, Style.palette.good if own else Style.palette.bad)
		bar.visible = phase != "choose"
		tag.add_child(bar)
		_over.add_child(tag)
		_tags.append(tag)


func _on_start() -> void:
	if phase != "choose":
		return
	var before: Array[Dictionary] = []
	for kaiju: RefCounted in mine:
		before.append(kaiju.genome.potential.duplicate())
	var fought: RefCounted = main.run.fight(team)
	if fought == null:
		return
	for i in range(mine.size()):
		if mine[i].genome.potential != before[i]:
			_gained_potential = true
	main.save()
	_watch(fought)


func _watch(fought: RefCounted) -> void:
	battle = fought
	phase = "watch"
	Sound.song("fight")
	stage.fighting = true
	stage.roar_all()
	_left.hide()
	_right.hide()
	_subtitle.hide()
	_call.text = Text.label("fight_begins")
	_health.clear()
	for fighter: Dictionary in battle.fighters:
		_health.append(fighter.most)
	_make_tags()
	_fill_watch_bar.call_deferred()


func _fill_watch_bar() -> void:
	buttons.clear()
	_clear(_row)
	if phase == "done" and replay.is_empty():
		_challenge_results()
	elif phase == "done":
		var lines: Array[String] = RaidPanel.guard_lines(replay)
		if not replay.won:
			lines.append(RaidPanel.city_line(main.run.damaged))
		lines.append(RaidPanel.loot_line(replay))
		var words: Label = Style.ui.wrapped(" ".join(lines), 26, Style.palette.text)
		words.custom_minimum_size.x = 1300
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(words)
	if phase == "watch":
		_meters = FightMeters.new()
		_meters.fill(mine + theirs, mine.size(), battle, main.portraits)
		_row.add_child(_meters)
	_row.add_child(Style.ui.spacer())
	if phase == "watch":
		buttons.speed = _bar_button("fight_slower" if _fast else "fight_faster", _on_speed)
		buttons.skip = _bar_button("fight_skip", _on_skip)
		buttons.speed.grab_focus()
	else:
		buttons.back = _bar_button("fight_back", _after_replay, true)
		buttons.back.grab_focus()


## Challenges settle before playback. Read the team's current condition here,
## including fighters who went down. Raid replays have their own morning report.
func _challenge_results() -> void:
	var summary: VBoxContainer = Style.ui.vbox(4)
	summary.custom_minimum_size.x = 480
	summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(summary)
	var headline: HBoxContainer = Style.ui.hbox(8)
	summary.add_child(headline)
	if battle.won:
		headline.add_child(Icon.of(_prize, 32))
		var reward: String = Text.format("fight_won_text", {"amount": _amount, "element": Genes.element(_prize).name})
		headline.add_child(Style.ui.label(reward, 28, Style.palette.accent))
	else:
		headline.add_child(Style.ui.label(Text.label("fight_lost_text"), 25))
	summary.add_child(Style.ui.label(Text.label("fight_growth" if _gained_potential else "fight_learning"), SMALL, Style.palette.muted))
	for kaiju: RefCounted in mine:
		var row: HBoxContainer = Style.ui.hbox(10)
		row.custom_minimum_size.x = 312
		_row.add_child(row)
		FightMeters.add_face(row, kaiju, main.portraits)
		var details: VBoxContainer = Style.ui.vbox(0)
		details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(details)
		var full: String = Style.resident(kaiju, main.run.living())
		var fighter_name: Label = Style.ui.label(Style.compact(full, 22, 214), 22)
		fighter_name.tooltip_text = full
		fighter_name.mouse_filter = Control.MOUSE_FILTER_PASS
		details.add_child(fighter_name)
		var condition: HBoxContainer = Style.ui.hbox(12)
		details.add_child(condition)
		condition.add_child(Style.ui.label("%s %d%%" % [Text.label("play_tired"), kaiju.fatigue], SMALL, Style.palette.muted))
		if kaiju.wound >= 1.0:
			condition.add_child(Style.ui.label("%s %d%%" % [Text.label("play_hurt"), roundi(kaiju.wound)], SMALL, Style.palette.bad))
		var block: String = main.run.fight_block(kaiju)
		var ready: String = Text.label("fight_ready" if block == "" else block)
		details.add_child(Style.ui.label(ready, SMALL, Style.palette.good if block == "" else Style.palette.warn))


func _on_speed() -> void:
	_fast = not _fast
	Engine.time_scale = FAST if _fast else 1.0
	_fill_watch_bar.call_deferred()


## Everything still to come, at once.
func _on_skip() -> void:
	while _told < battle.log.size():
		_tell(battle.log[_told], true)
		_told += 1
	_finish()


func _process(delta: float) -> void:
	_floats.step(delta)
	_carry_words()
	_over.queue_redraw()
	for i in range(_tags.size()):
		var tag: VBoxContainer = _tags[i]
		tag.visible = i < stage.actors.size() and not stage.actors[i].down and stage.actors[i].view.plan != null
		if tag.visible:
			tag.position = stage.head_point(i) - Vector2(tag.size.x * 0.5, tag.size.y)
			# The tallest bosses reach above the screen.
			tag.position.y = maxf(tag.position.y, 12.0)
			for other in _tags.slice(0, i):
				if other.visible and other.get_rect().intersects(tag.get_rect()):
					tag.position.y = other.position.y - tag.size.y
			if phase != "choose":
				var bar: ProgressBar = tag.get_child(1)
				bar.value = lerpf(bar.value, _health[i] / battle.fighters[i].most * 100.0, minf(delta * 10.0, 1.0))
	if phase != "watch" or stage.actors.any(func(actor: Dictionary) -> bool: return actor.view.plan == null):
		return
	_clock += delta
	if is_instance_valid(_meters):
		var down: Array[bool] = []
		down.assign(stage.actors.map(func(actor: Dictionary) -> bool: return actor.down))
		_meters.show_at(_clock, down)
	while _swung < battle.log.size() and battle.log[_swung].t <= _clock + SWING:
		var next: Dictionary = battle.log[_swung]
		if next.kind in ["hit", "miss"] and not next.special:
			stage.strike(next.by, next.to, next.kind == "hit")
		_swung += 1
	# A breath takes longer to arrive than a blow.
	while _blown < battle.log.size() and battle.log[_blown].t <= _clock + BREATH:
		var next: Dictionary = battle.log[_blown]
		if next.kind == "power":
			stage.cast(next.by, next.foes, Genes.makeup(next.element), next.power)
			_call.text = Text.format("fight_uses", {"name": _name(next.by), "power": Powers.title(next.power, next.element)})
		_blown += 1
	while _told < battle.log.size() and battle.log[_told].t <= _clock:
		_tell(battle.log[_told], false)
		_told += 1
	if _told == battle.log.size():
		_ending += delta
		if _ending > 1.6:
			_finish()


## Words in the air go along with their fighter when the camera moves.
func _carry_words() -> void:
	for item: Dictionary in _floats.items:
		var head: Vector2 = stage.head_point(item.key)
		item.at += head - item.get("head", head)
		item.head = head
		if item.at.y - item.age * _floats.rise < 180.0:
			# Never up into the call at the top.
			item.age = _floats.life


func _tell(one: Dictionary, quiet: bool) -> void:
	if one.kind in ["hit", "thorns"]:
		_health[one.to] = one.left
		if not quiet:
			stage.struck(one.by, one.to, one.get("edge", 0) > 0)
			var colour: Color = [Style.palette.muted, Style.palette.text, Style.palette.accent][one.edge + 1]
			_float(one.to, Style.short(one.amount), colour)
			if one.kind == "thorns":
				_call_out(one.by, "thorns")
	elif one.kind == "trait" and not quiet:
		_call_out(one.by, one.trait)
	elif one.kind in ["burn", "heal"]:
		_health[one.to] = one.left
		if not quiet:
			_float(one.to, ("+" if one.kind == "heal" else "") + Style.short(one.amount), Style.palette.good if one.kind == "heal" else Color(Genes.element(one.id).glow))
	elif one.kind == "effect" and not quiet:
		stage.afflict(one.to, one.id, one.until - one.t)
	elif one.kind == "stunned" and not quiet:
		_float(one.who, Text.label("fight_stunned"), Color(Genes.element("electric").glow))
	elif one.kind == "survive" and not quiet:
		_float(one.who, Text.label("fight_survives"), Style.palette.accent)
	elif one.kind == "rise":
		_health[one.who] = one.left
		if not quiet:
			_float(one.who, Text.label("fight_rises"), Style.palette.accent)
			stage.rise(one.who)
	elif one.kind == "burst" and not quiet:
		stage.shatter(one.who, Genes.makeup(one.element))
	elif one.kind == "pulled":
		stage.join(one.who, one.lane)
		_call.text = Text.format("fight_pulled", {"name": _name(one.by), "other": _name(one.who)})
	elif one.kind == "miss" and not quiet:
		_float(one.to, Text.label("fight_miss"), Style.palette.muted)
	elif one.kind == "down":
		stage.fall(one.who)
		_call.text = Text.format("fight_falls", {"name": _name(one.who)})
	elif one.kind == "join":
		stage.join(one.who, one.lane)
		var foes: Array = range(stage.actors.size()).filter(func(i: int) -> bool:
			return stage.actors[i].lane == one.lane and stage.actors[i].side != stage.actors[one.who].side and not stage.actors[i].down).map(_name)
		_call.text = Text.format("fight_joins", {"name": _name(one.who), "others": ", ".join(foes)})


func _name(who: int) -> String:
	return Style.resident(mine[who], mine) if who < mine.size() else theirs[who - mine.size()].genome.name


## Names the part, form or gift that just made the difference, but not at every blow.
func _call_out(who: int, key: String) -> void:
	var what: String = "%d:%s" % [who, key]
	if _clock - _called.get(what, -AGAIN) < AGAIN:
		return
	_called[what] = _clock
	var source: String = Battle.source_of((mine + theirs)[who], key)
	if source != "":
		_float(who, Text.format("fight_called", {"what": source}), Style.palette.good if who < mine.size() else Style.palette.warn)


func _float(who: int, text: String, colour: Color) -> void:
	_floats.add(FightWords.place(_floats, _tags, _tags[who], stage.head_point(who), text), text, colour, who)


func _finish() -> void:
	if phase != "watch":
		return
	phase = "done"
	_floats.clear()
	Sound.play("won" if battle.won else "lost")
	Engine.time_scale = 1.0
	if replay.is_empty():
		# Battle health ends here. Lasting wounds are on the result bar.
		_over.hide()
		_call.text = Text.format("fight_won" if battle.won else "fight_lost", {"rank": _rank})
	else:
		_call.text = RaidPanel.headline(replay)
	_call.add_theme_font_size_override("font_size", 52)
	_call.add_theme_color_override("font_color", Style.palette.good if battle.won else Style.palette.warn)
	stage.settle()
	# Once they stand beside each other, one after another.
	var after: float = 0.55
	for actor: Dictionary in stage.actors:
		if not actor.down and actor.view.plan != null:
			get_tree().create_timer(after).timeout.connect(actor.view.roar)
			after += 0.4
	_fill_watch_bar.call_deferred()


## Clicking one of mine picks it for a swap; dragging looks around.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			if event.pressed:
				_dragged = 0.0
			elif _dragged < 10.0 and phase == "choose":
				var who: int = stage.pick(event.position)
				if who != -1 and who < mine.size():
					_on_swap(who)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			stage.scroll(1.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			stage.scroll(-1.0)
	elif event is InputEventMouseMotion and _dragging:
		_dragged += event.relative.length()
		stage.drag(event.relative)
