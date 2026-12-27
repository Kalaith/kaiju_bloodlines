extends Control
## Every word over the paddock: a name under each kaiju, a sign on each place and
## a number over each egg, kept from covering each other. Names keep to their
## owners' feet; signs give way to names and to bodies.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Facilities = preload("res://scripts/rules/facilities.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const Mood = preload("res://scripts/rules/mood.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")
const SMALL: int = 20
## Seconds between looking for better places.
const PAUSE: float = 0.1
## How far right of a name its sign reaches.
const BESIDE: float = 33.0
## How much worse a label's own place may be before it moves to another.
const KEEP: float = 60.0
## How much worse covering a word is than covering as much of a body.
const WORD: float = 200.0
const SCREEN := Rect2(0, 0, 1920, 1080)

var stage: Node3D
var run: RefCounted
## Of a place that must be read now, as while something is carried there: the
## others give way to it.
var urgent: String = ""
## The training ground Pip points out, or "".
var hinted: String = ""
## id -> label, job -> label
var tags: Dictionary = {}
var signs: Dictionary = {}
## Morning results follow their owners until they fade.
var results: Dictionary[int, PanelContainer] = {}
var _elapsed: float = 0.0
const LIFE: float = 2.4
const FADE: float = 0.8
var _nest: Label
var _eggs: Array[Label] = []
## Label -> how far it has moved out of the way, and how far it should.
var _off: Dictionary = {}
var _goal: Dictionary = {}
var _wait: float = 0.0
## Where a label may move to, nearest first.
var _tries: Array[Vector2] = []
## What no word may lie under: the panels and the heading.
var blocked: Array[Rect2] = []
## Where gains are rising, which the signs keep clear of.
var rising: Array[Rect2] = []


func _init(owner_stage: Node3D, places: Array) -> void:
	stage = owner_stage
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for job: String in places:
		signs[job] = _word(24)
	_nest = _word(24, Style.palette.muted)
	_nest.text = Text.label("place_nest")
	for x: float in [0.0, -45.0, 45.0, -90.0, 90.0, -150.0, 150.0]:
		for y in range(-120, 121, 15):
			_tries.append(Vector2(x, y))
	_tries.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())


func show_facilities(owned: Array) -> void:
	for id: String in Machines.FACILITIES:
		if id in owned and not signs.has(id):
			signs[id] = _word(24)


func facility_at(at: Vector2) -> String:
	for id: String in Machines.FACILITIES:
		if signs.has(id) and signs[id].visible and signs[id].get_global_rect().has_point(at):
			return id
	return ""


## The place whose sign is there, or "". Also one that hides behind the pointer's own
## note, or it would come and go under it.
func sign_at(at: Vector2) -> String:
	for id: String in signs:
		if signs[id].get_global_rect().has_point(at):
			return id
	return ""


func facility_promise(kaiju: RefCounted, place: String) -> String:
	var element: String = Facilities.active_element(run, place)
	if element == "":
		return Text.label("facility_" + place)
	if place == "treatment" and Facilities.wounds(kaiju, element):
		return Text.label("result_too_hurt") if Facilities.too_hurt(kaiju, element) else Text.format("result_clash", {"element": Genes.element(element).name})
	return Machines.one(place).name


## Signs and light for every place while carrying a kaiju.
func mark_places(screen: Control, carried: RefCounted, over: String) -> void:
	urgent = over if carried != null else ""
	for job: String in signs:
		var sign: Label = signs[job]
		var colour: Color = Style.palette.muted
		var words: String = screen.places.name_of(job)
		stage.grounds.glow(job)
		sign.show()
		if carried != null:
			var blocked_here: bool = screen.places.block(carried, job) != ""
			var here: bool = over == job
			colour = Style.palette.bad if blocked_here else (Style.palette.accent if here else Style.palette.text)
			words = screen.places.promise(carried, job)
			stage.grounds.glow(job, colour if here else colour.darkened(0.45))
			sign.visible = not (here and (job == screen.WILDS or blocked_here))
		if carried == null and job == hinted:
			colour = Style.palette.accent
			stage.grounds.glow(job, colour)
		if job == screen.CITY and carried == null:
			words += "\n" + Text.format("hall_open", {"value": run.confidence})
		if run.infusions.has(job):
			words += "\n" + Text.infusion(run.infusions[job])
			if carried == null:
				colour = Style.palette.accent
			elif job == "treatment" and Facilities.wounds(carried, run.infusions[job].element):
				colour = Style.palette.bad
		say(job, words)
		sign.add_theme_color_override("font_color", colour)


func _word(size_of: int, colour: Variant = null) -> Label:
	var label: Label = Style.shadowed(Style.ui.label("", size_of, colour))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label


## New words on a sign: it finds its place at once, as it may be far wider now.
func say(job: String, text: String) -> void:
	if signs[job].text == text:
		return
	signs[job].text = text
	_off.erase(signs[job])
	_wait = 0.0


## Names for everyone here; `colours` (id -> colour) for those that stand out.
func name_all(here: Array, colours: Dictionary) -> void:
	for tag: Label in tags.values() + _eggs:
		_off.erase(tag)
		_goal.erase(tag)
		tag.queue_free()
	tags.clear()
	_eggs.clear()
	for kaiju: RefCounted in here:
		var tag: Label = _word(SMALL, colours.get(kaiju.id))
		var state: String = _state(kaiju)
		tag.text = Style.compact(Style.resident(kaiju, here), SMALL, 174) + ("" if state == "" else "\n" + state)
		var sleeps: bool = Mood.of(run, kaiju).mood == Mood.ASLEEP
		if sleeps or (kaiju.id != 0 and kaiju in run.idle()):
			var sign: Control = Icon.of("asleep" if sleeps else "idle", 26.0, Style.palette.text if sleeps else Style.palette.warn)
			sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.add_child(sign)
		tags[kaiju.id] = tag
	for egg: Dictionary in run.eggs:
		var tag: Label = _word(SMALL, Style.palette.accent if egg.days <= 1 else Style.palette.text)
		tag.text = Text.due(egg.days)
		_eggs.append(tag)
	_wait = 0.0


## A word on what its place does not already show, or "". Having nothing to do
## is a sign beside its name.
func _state(kaiju: RefCounted) -> String:
	if kaiju.id in run.party:
		return ""
	var place: Dictionary = Meadow.place_of(run, kaiju)
	if not place.is_empty():
		return Text.counted("meadow_rests", {"days": place.rest}, "days") if place.rest > 0 else Text.format("meadow_eggs", {"count": place.eggs})
	return Text.label("doing_rest") if not kaiju.is_idle() and run.too_tired(kaiju, kaiju.job) else ""


func show_results(news: Array) -> void:
	_clear_results()
	for one: Dictionary in news:
		if not tags.has(one.id):
			continue
		match one.text:
			"news_trained":
				if one.args.gain > 0:
					var stat: String = Genes.data().stats.find_key(one.args.stat)
					_result(one.id, "+%d" % one.args.gain, Style.palette.good, stat)
			"news_exhausted":
				_result(one.id, Text.label("float_rested"), Style.palette.warn)
			"news_facility":
				var element: String = one.args.element
				var result: String = Text.format("result_" + one.args.result, {"element": Genes.element(element).name if element != "" else ""})
				if element != "" and one.args.result not in ["treatment", "clash", "too_hurt"]:
					result += " · " + Genes.element(element).name
				_result(one.id, result, Style.palette.bad if one.args.result in ["clash", "too_hurt"] else Style.palette.accent)
			"news_watched":
				_result(one.id, Text.label("float_insight"), Style.palette.accent)
	_elapsed = 0.0
	_wait = 0.0


func _result(id: int, text: String, colour: Color, stat: String = "") -> void:
	var plate: PanelContainer = Style.ui.panel(0.93, 8)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = Style.ui.hbox(5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if stat != "":
		var icon: Control = Icon.of(stat, 26.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	row.add_child(Style.ui.label(text, 24, colour))
	plate.add_child(row)
	add_child(plate)
	results[id] = plate


func _clear_results() -> void:
	for plate: PanelContainer in results.values():
		_off.erase(plate)
		_goal.erase(plate)
		plate.queue_free()
	results.clear()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var wanted: Dictionary = {}
	if not results.is_empty():
		_elapsed += delta
		if _elapsed >= LIFE:
			_clear_results()
		for id: int in results:
			var plate: PanelContainer = results[id]
			plate.visible = tags.has(id)
			if plate.visible:
				plate.modulate.a = clampf((LIFE - _elapsed) / FADE, 0.0, 1.0)
				wanted[plate] = stage.head_point(id) - Vector2(0, plate.get_minimum_size().y + 6 + 12 * _elapsed)
	for id: int in tags:
		wanted[tags[id]] = stage.name_point(id)
	for job: String in signs:
		wanted[signs[job]] = stage.sign_place(job)
	wanted[_nest] = stage.nest_point()
	for i in range(_eggs.size()):
		wanted[_eggs[i]] = stage.egg_point(i) - Vector2(0, 28)
	_wait -= delta
	if _wait <= 0.0:
		_wait = PAUSE
		_make_room(wanted)
	for label: Control in wanted:
		var size_of: Vector2 = label.get_minimum_size()
		label.size = size_of
		var goal: Vector2 = _goal.get(label, Vector2.ZERO)
		_off[label] = _off[label].lerp(goal, minf(delta * 14.0, 1.0)) if _off.has(label) else goal
		label.position = (wanted[label] + _off[label] - Vector2(size_of.x * 0.5, 0)).round()
	for id: int in tags:
		if tags[id].get_child_count() > 0:
			tags[id].get_child(0).position = Vector2(tags[id].size.x + 5.0, 0.0)


## What the names cover at their owners' feet.
func name_rooms() -> Array[Rect2]:
	var rooms: Array[Rect2] = []
	for id: int in tags:
		rooms.append(_room(tags[id], stage.label_point(id)))
	return rooms


## What a label covers when it hangs at `at`, with the sign beside a name.
func _room(label: Control, at: Vector2) -> Rect2:
	var size_of: Vector2 = label.get_minimum_size()
	var room := Rect2(at - Vector2(size_of.x * 0.5, 0), size_of).grow(2.0)
	if label is PanelContainer:
		# It rises, and names move, before room is made again.
		return room.grow(8.0)
	return room.grow_side(SIDE_RIGHT, BESIDE) if label is Label and label.get_child_count() > 0 else room


## What must be read now first, then names from the back of the paddock forward,
## then the signs, each wherever it covers least.
func _make_room(wanted: Dictionary) -> void:
	var before: Dictionary = _goal.duplicate()
	_goal.clear()
	var taken: Array[Rect2] = []
	taken.append_array(blocked)
	if signs.has(urgent):
		_settle(signs[urgent], wanted, before, taken, [])
	for egg: Label in _eggs:
		taken.append(_room(egg, wanted[egg]))
	var names: Array = tags.values()
	names.sort_custom(func(a: Label, b: Label) -> bool: return wanted[a].y < wanted[b].y)
	for tag: Label in names:
		_settle(tag, wanted, before, taken, [])
	taken.append_array(rising)
	var bodies: Array[Rect2] = []
	for id: int in tags:
		var foot: Vector2 = stage.label_point(id)
		var head: Vector2 = stage.head_point(id)
		var tall: float = maxf(foot.y - head.y, 20.0)
		bodies.append(Rect2(minf(head.x, foot.x) - tall * 0.28, head.y, absf(head.x - foot.x) + tall * 0.56, tall))
	for plate: PanelContainer in results.values():
		if wanted.has(plate):
			_settle(plate, wanted, before, taken, bodies)
	for sign: Label in signs.values() + [_nest]:
		if not _goal.has(sign):
			_settle(sign, wanted, before, taken, bodies)


## Finds the nearest place for one label that covers no other word, and as little
## of the `bodies` as can be. Where it already hangs is preferred, so it does not
## hop about while its neighbours walk.
func _settle(label: Control, wanted: Dictionary, before: Dictionary, taken: Array[Rect2], bodies: Array[Rect2]) -> void:
	var best: Vector2 = Vector2.ZERO
	var least: float = INF
	var tries: Array[Vector2] = _tries
	if before.has(label):
		tries = [before[label]]
		tries.append_array(_tries)
	for i in range(tries.size()):
		var step: Vector2 = tries[i]
		var covered: float = step.length() * 4.0
		if i == 0 and before.has(label):
			covered = maxf(covered - KEEP, 0.0)
		elif covered >= least:
			# They go outward: nothing further can be better.
			break
		var room: Rect2 = _room(label, wanted[label] + step)
		covered += (room.get_area() - room.intersection(SCREEN).get_area()) * WORD
		for other: Rect2 in taken:
			covered += room.intersection(other).get_area() * WORD
		for other: Rect2 in bodies:
			covered += room.intersection(other).get_area()
		if covered < least:
			least = covered
			best = step
	_goal[label] = best
	taken.append(_room(label, wanted[label] + best))
