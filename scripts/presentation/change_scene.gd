extends Control
## What the night did, shown the next morning over the paddock: the camera goes
## close, light breaks through the old body, and the new one stands there. One
## after another; a click or key goes on to the next, Back ends them all. The
## first of a legend is slower, in the dark, with its verse.
const Book = preload("res://scripts/rules/book.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const SHAFT = preload("res://shaders/shaft.gdshader")
const Sound = preload("res://scripts/presentation/sound.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")
const ElementFx = preload("res://scripts/presentation/kaiju/element_fx.gd")
## The grandest first. A night with more than this many just roars for the rest.
const KINDS: Array[String] = ["legend", "realm", "evolved", "turned", "hatched"]
const MOST: int = 3
## Seconds: walking up, light growing, and looking at the result.
const APPROACH: float = 0.7
const RISE: float = 1.7
const LOOK: float = 2.9
## It is seen standing there first, and roars this long after.
const ROAR: float = 0.75
const HATCH: float = 1.85
## Seconds that the egg shakes first.
const SHAKE: float = 0.9
const BAR: float = 96.0

signal finished

var play: Control
var stage: Node3D
var changes: Array[Dictionary] = []
var _at: int = -1
var _now: Dictionary = {}
var _time: float = 0.0
## Seconds since the new body appeared, or below 0 before that.
var _after: float = -1.0
var _slow: float = 1.0
var _roared: bool = false
var _ready_body: bool = false
var _sculptor: KaijuView
var _light: OmniLight3D
var _pillar: MeshInstance3D
var _bars: Array[ColorRect] = []
var _title: Label
var _line: Label
var _verse: Label


## What is unlike last night, from everyone's snapshots by id: {kind, id, before
## (a kaiju, or null), first (whether it is the first of its legend), text}.
static func found(before: Dictionary, run: RefCounted) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for kaiju: RefCounted in run.roster:
		var one: Dictionary = {"id": kaiju.id, "kind": "", "before": null, "first": false, "text": ""}
		if not before.has(kaiju.id):
			one.kind = "hatched" if (not kaiju.parents.is_empty() or kaiju.found != "") and kaiju.age == 0 else ""
		else:
			var was: RefCounted = kaiju.from_snapshot(before[kaiju.id])
			one.before = was
			if kaiju.legend != was.legend:
				one.kind = "legend"
			elif kaiju.realm > was.realm:
				one.kind = "realm"
			elif kaiju.forms.size() > was.forms.size():
				one.kind = "evolved"
			elif kaiju.element() != was.element():
				one.kind = "turned"
		if one.kind == "":
			continue
		for told: Dictionary in run.news:
			if told.id == kaiju.id and told.text.trim_suffix("_first") == "news_" + one.kind:
				one.text = Text.format(told.text, told.args)
				one.first = told.text == "news_legend_first"
		all.append(one)
	var special: Dictionary = {}
	for one: Dictionary in all:
		if one.kind == "hatched":
			for first: Dictionary in Book.hatch_records(run):
				if first.baby.id == one.id:
					# One child can be the first of two.
					first.trait = first.trait if not one.has("discovery") else one.discovery + " · " + first.trait
					one.discovery = first.trait
					one.text = Text.format("book_hatch", first)
					if special.is_empty():
						special = one
	if not special.is_empty():
		all.erase(special)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return KINDS.find(a.kind) < KINDS.find(b.kind) if a.kind != b.kind else a.id < b.id)
	if not special.is_empty():
		all.push_front(special)
	return all.slice(0, MOST)


func _init(owner_play: Control, list: Array[Dictionary]) -> void:
	play = owner_play
	stage = play.stage
	changes = list
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for one: Dictionary in changes:
		if one.before != null:
			stage.before[one.id] = one.before


func _ready() -> void:
	for low: bool in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color(0.03, 0.025, 0.05)
		bar.size = Vector2(1920, BAR)
		bar.position.y = 1080.0 if low else -BAR
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		_bars.append(bar)
		create_tween().tween_property(bar, "position:y", 1080.0 - BAR if low else 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_title = _words(64, 806.0, Style.palette.accent)
	_line = _words(26, 896.0, Style.palette.text)
	_verse = _words(30, 126.0, Style.palette.text)
	var hint: Label = _words(20, 1016.0, Style.palette.muted)
	hint.text = Text.label("change_skip")
	hint.modulate.a = 1.0
	_light = OmniLight3D.new()
	_light.light_energy = 0.0
	stage.add_child(_light)
	_next()


func _words(size_of: int, y: float, colour: Color) -> Label:
	var label: Label = Style.shadowed(Style.ui.label("", size_of, colour))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(160, y)
	label.size = Vector2(1600, size_of * 1.5)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate.a = 0.0
	add_child(label)
	return label


func _next() -> void:
	_at += 1
	_title.modulate.a = 0.0
	_line.modulate.a = 0.0
	_verse.modulate.a = 0.0
	if _pillar != null:
		_pillar.queue_free()
		_pillar = null
	if _at >= changes.size():
		_end()
		return
	_now = changes[_at]
	_time = 0.0
	_after = -1.0
	_slow = 1.7 if _now.first else 1.0
	_ready_body = false
	var kaiju: RefCounted = play.main.run.find(_now.id)
	_title.text = kaiju.genome.name if _now.kind == "hatched" else kaiju.species()
	if _now.has("discovery"):
		_title.text = _now.discovery
	_line.text = _now.text
	if _now.kind != "hatched":
		Sound.play("change", 0.0, 1.0 / _slow)
	_light.light_color = Color(Genes.element(kaiju.element()).glow)
	stage.go_close(_now.id)
	stage.stare_at(_now.id, 0.0)
	if _now.first:
		# It turns round to the side while the camera does.
		stage.turn = 0.3
	if _now.kind == "hatched":
		# Over the rim of the nest.
		stage.tilt = 0.8
		stage.zoom = 1.25
		stage.nest.cleared = true
		stage.nest.start_opening(kaiju.genome.snapshot())
	stage.daylight.show_mood("legend" if _now.first else "morning")
	if _now.first:
		_title.text = Legends.one(kaiju.legend).name
		_line.text = kaiju.genome.name
		_verse.text = Legends.one(kaiju.legend).verse
		_raise_pillar()
	# The new body is made out of sight, so that it can be there at once.
	_sculptor = KaijuView.new()
	_sculptor.visible = false
	_sculptor.sculpted.connect(func() -> void: _ready_body = true)
	stage.add_child(_sculptor)
	stage.coming = _sculptor
	_sculptor.show_kaiju(kaiju, KaijuView.FINE)


## A shaft of light it stands in.
func _raise_pillar() -> void:
	_pillar = MeshInstance3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = 1.0
	shaft.bottom_radius = 1.0
	shaft.height = 60.0
	shaft.cap_top = false
	shaft.cap_bottom = false
	var glow := ShaderMaterial.new()
	glow.shader = SHAFT
	glow.set_shader_parameter("colour", _light.light_color)
	shaft.material = glow
	_pillar.mesh = shaft
	_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(_pillar)


func _process(delta: float) -> void:
	if _now.is_empty():
		return
	var view: KaijuView = stage.view_of(_now.id)
	if view == null or view.plan == null:
		return
	_time += delta / _slow
	if _now.first:
		stage.turn += delta * 0.09
	if _after < 0.0:
		_grow_light(view)
		if _ready_body and _time >= (SHAKE if _now.kind == "hatched" else APPROACH + RISE):
			_give_way(view)
	else:
		_after += delta / _slow
		_settle(view)
		if _after > (HATCH if _now.kind == "hatched" else LOOK):
			_leave(view)
			_next()


func _grow_light(view: KaijuView) -> void:
	if _now.kind == "hatched":
		view.scale = Vector3.ONE * 0.01
		return
	var much: float = clampf((_time - APPROACH) / RISE, 0.0, 1.0)
	view.burn(much)
	# Straining against its own skin.
	view.scale = Vector3.ONE * (1.0 + 0.05 * much * much + 0.012 * much * sin(_time * 38.0))
	_shine(view, much * much)
	_verse.modulate.a = clampf((_time - 0.3) * 1.5, 0.0, 1.0) if _now.first else 0.0


func _shine(view: KaijuView, much: float) -> void:
	_light.position = view.position + Vector3(0, view.top * view.plan.scale * 0.55, 0) + Vector3(0.6, 0.2, 1.2) * view.plan.scale
	_light.omni_range = 9.0 * view.plan.scale + 3.0
	_light.light_energy = much * 5.0
	if _pillar != null:
		_pillar.position = view.position + Vector3(0, 30, 0)
		_pillar.scale = Vector3(1, 1, 1) * Vector3(view.plan.scale * (0.6 + 1.3 * much), 1, view.plan.scale * (0.6 + 1.3 * much))
		_pillar.mesh.material.set_shader_parameter("strength", 0.4 * much)


## The old body is gone and the new one stands in its light.
func _give_way(view: KaijuView) -> void:
	_after = 0.0
	stage.before.erase(_now.id)
	stage.nest.finish_opening()
	play.show_paddock()
	var kaiju: RefCounted = play.main.run.find(_now.id)
	if _now.first:
		stage.daylight.show_mood("legend")
	view.burn(1.0)
	Sound.burst(Genes.makeup(kaiju.element()), 2.0)
	if _now.kind == "legend":
		Sound.play("legend", 0.0 if _now.first else -6.0)
	elif _now.kind == "hatched":
		Sound.play("hatch")
	var size_of: float = view.top * view.plan.scale
	for element: String in Genes.makeup(kaiju.element()):
		for i in range(1 if _now.kind == "hatched" else 3):
			ElementFx.burst(stage, view.position + Vector3((i - 1) * 0.5 * size_of, size_of * (0.35 + 0.25 * i), 0.3 * size_of), element, _now.kind != "hatched", size_of * 0.5)
	_roared = false


func _settle(view: KaijuView) -> void:
	if not _roared and _after >= (0.0 if _now.kind == "hatched" else ROAR):
		_roared = true
		view.roar()
	view.burn(1.0 - smoothstep(0.05, 0.9, _after))
	_shine(view, 1.0 - smoothstep(0.0, 1.6, _after) * (0.55 if _now.first else 1.0))
	var grown: float = smoothstep(0.0, 0.5, _after)
	view.scale = Vector3.ONE * (lerpf(0.15, 1.0, grown) + 0.12 * sin(grown * PI) if _now.kind == "hatched" else lerpf(0.92, 1.0, grown) + 0.04 * sin(grown * PI))
	_title.modulate.a = smoothstep(0.25, 0.7, _after)
	_line.modulate.a = smoothstep(0.5, 1.0, _after)


## Whatever stage it is in, as if it had never been looked at.
func _leave(view: KaijuView) -> void:
	stage.nest.finish_opening()
	stage.nest.cleared = false
	stage.stare_at(-1, 0.0)
	if stage.before.erase(_now.id):
		play.show_paddock()
	if view != null:
		view.burn(0.0)
		view.scale = Vector3.ONE
	_light.light_energy = 0.0
	stage.coming = null
	if _sculptor != null:
		_sculptor.queue_free()
		_sculptor = null


func _end() -> void:
	stage.stare_at(changes[-1].id, 3.0)
	for one: Dictionary in changes:
		if one.kind == "legend":
			stage.light_up(one.id, Color(Genes.element(play.main.run.find(one.id).element()).glow))
	_now = {}
	stage.before.clear()
	_light.queue_free()
	stage.overview()
	finished.emit()
	queue_free()


func _skip(all: bool) -> void:
	if _now.is_empty() or _time < 0.2:
		return
	_leave(stage.view_of(_now.id))
	if all:
		_at = changes.size()
	_next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_skip(false)


## Keys and gamepad: nothing under the scene hears them.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventJoypadMotion:
		return
	if event.is_action_pressed("ui_cancel"):
		_skip(true)
	elif event.is_pressed() and not event.is_echo():
		_skip(false)
	get_viewport().set_input_as_handled()
