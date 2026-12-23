extends Control
## Every word over the paddock: a name under each kaiju, a sign on each place and
## a number over each egg, kept from covering each other. Names keep to their
## owners' feet; signs give way to names and to bodies.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const Mood = preload("res://scripts/rules/mood.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")
const SMALL: int = 20
## Seconds between looking for better places.
const PAUSE: float = 0.25
const TRIES: Array[Vector2] = [Vector2.ZERO, Vector2(0, 30), Vector2(0, -30), Vector2(-90, 0), Vector2(90, 0), Vector2(0, 60), Vector2(0, -60), Vector2(-150, 20), Vector2(150, 20), Vector2(-90, 50), Vector2(90, 50)]

var stage: Node3D
var run: RefCounted
## Of a place that must be read now, as while something is carried there: it
## stays where it is.
var urgent: String = ""
## id -> label, job -> label
var tags: Dictionary = {}
var signs: Dictionary = {}
var _nest: Label
var _eggs: Array[Label] = []
## Label -> how far it has moved out of the way, and how far it should.
var _off: Dictionary = {}
var _goal: Dictionary = {}
var _wait: float = 0.0


func _init(owner_stage: Node3D, places: Array) -> void:
	stage = owner_stage
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for job: String in places:
		signs[job] = _word(24)
	_nest = _word(24, Style.palette.muted)
	_nest.text = Text.label("place_nest")


func _word(size_of: int, colour: Variant = null) -> Label:
	var label: Label = Style.shadowed(Style.ui.label("", size_of, colour))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label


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
		tag.text = kaiju.genome.name + ("" if state == "" else "\n" + state)
		var sleeps: bool = Mood.of(run, kaiju).mood == Mood.ASLEEP
		if sleeps or (kaiju.id != 0 and kaiju in run.idle()):
			var sign: Control = Icon.of("asleep" if sleeps else "idle", 26.0, Style.palette.text if sleeps else Style.palette.warn)
			sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.add_child(sign)
		tags[kaiju.id] = tag
	for egg: Dictionary in run.eggs:
		var tag: Label = _word(SMALL, Style.palette.accent if egg.days <= 1 else Style.palette.text)
		tag.text = Text.format("egg_days", {"days": egg.days})
		_eggs.append(tag)
	_wait = 0.0


## A word on what its place does not already show, or "". Having nothing to do
## is a sign beside its name.
func _state(kaiju: RefCounted) -> String:
	if kaiju.id == 0:
		return Text.label("play_wild")
	if kaiju.id in run.party:
		return ""
	var place: Dictionary = Meadow.place_of(run, kaiju)
	if not place.is_empty():
		return Text.format("meadow_rests", {"days": place.rest}) if place.rest > 0 else Text.format("meadow_eggs", {"count": place.eggs})
	return Text.label("doing_rest") if not kaiju.is_idle() and run.too_tired(kaiju, kaiju.job) else ""


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var wanted: Dictionary = {}
	for id: int in tags:
		wanted[tags[id]] = stage.label_point(id)
	for job: String in signs:
		wanted[signs[job]] = stage.sign_place(job)
	wanted[_nest] = stage.nest_point()
	for i in range(_eggs.size()):
		wanted[_eggs[i]] = stage.egg_point(i) - Vector2(0, 28)
	_wait -= delta
	if _wait <= 0.0:
		_wait = PAUSE
		_make_room(wanted)
	for label: Label in wanted:
		var size_of: Vector2 = label.get_minimum_size()
		label.size = size_of
		var goal: Vector2 = _goal.get(label, Vector2.ZERO)
		_off[label] = _off[label].lerp(goal, minf(delta * 6.0, 1.0)) if _off.has(label) else goal
		label.position = (wanted[label] + _off[label] - Vector2(size_of.x * 0.5, 0)).round()
	for id: int in tags:
		if tags[id].get_child_count() > 0:
			tags[id].get_child(0).position = Vector2(tags[id].size.x + 5.0, 0.0)


func _room(label: Label, at: Vector2) -> Rect2:
	var size_of: Vector2 = label.get_minimum_size()
	return Rect2(at - Vector2(size_of.x * 0.5, 0), size_of).grow(2.0)


## Names first, from the back of the paddock forward, each down past those before
## it; then the signs, each wherever it covers least.
func _make_room(wanted: Dictionary) -> void:
	_goal.clear()
	var taken: Array[Rect2] = []
	for egg: Label in _eggs:
		taken.append(_room(egg, wanted[egg]))
	var names: Array = tags.values()
	names.sort_custom(func(a: Label, b: Label) -> bool: return wanted[a].y < wanted[b].y)
	for tag: Label in names:
		var room: Rect2 = _room(tag, wanted[tag])
		var from: float = room.position.y
		for i in range(4):
			for other: Rect2 in taken:
				if room.intersects(other):
					room.position.y = other.end.y
		if room.position.y - from > 70.0:
			room.position.y = from
		_goal[tag] = Vector2(0, room.position.y - from)
		taken.append(room)
	var bodies: Array[Rect2] = []
	for id: int in tags:
		var foot: Vector2 = stage.label_point(id)
		var head: Vector2 = stage.head_point(id)
		var tall: float = maxf(foot.y - head.y, 20.0)
		bodies.append(Rect2(minf(head.x, foot.x) - tall * 0.28, head.y, absf(head.x - foot.x) + tall * 0.56, tall))
	var all: Dictionary = signs.duplicate()
	all["nest"] = _nest
	for job: String in all:
		var sign: Label = all[job]
		if job == urgent:
			taken.append(_room(sign, wanted[sign]))
			continue
		var best: Vector2 = Vector2.ZERO
		var least: float = INF
		for step: Vector2 in TRIES:
			var room: Rect2 = _room(sign, wanted[sign] + step)
			var covered: float = step.length() * 4.0
			for other: Rect2 in taken:
				covered += room.intersection(other).get_area() * 25.0
			for other: Rect2 in bodies:
				covered += room.intersection(other).get_area()
			if covered < least:
				least = covered
				best = step
		_goal[sign] = best
		taken.append(_room(sign, wanted[sign] + best))
