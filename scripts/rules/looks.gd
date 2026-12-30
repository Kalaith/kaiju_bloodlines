extends RefCounted
## How a kaiju looked at the turns of its life: when it came, full grown, and after
## each form, realm or change of element. `kaiju.looks` keeps only what a life
## changes in a body, {what, day, age, and KEYS}; its genes are kept once, by itself.
## How it looks now, or on its last day, is the kaiju itself.
## Rules code: no scene tree, no Time and no global randomness.
const Genes = preload("res://scripts/rules/genes.gd")
const WHAT: Array[String] = ["hatched", "arrived", "grown", "form", "realm", "turned"]
const KEYS: Array[String] = ["growth", "raised", "forms", "turned", "blend", "realm", "grown", "woken", "legend"]


## Kept once for each morning it has changed; the greatest change names it.
static func night(run: RefCounted) -> void:
	for kaiju: RefCounted in run.living():
		var last: Dictionary = {} if kaiju.looks.is_empty() else kaiju.looks[-1]
		var what: String = ""
		if last.is_empty():
			what = "arrived"
		elif kaiju.realm > last.realm:
			what = "realm"
		elif kaiju.forms.size() > last.forms.size():
			what = "form"
		elif last.growth < 1.0 and kaiju.is_adult():
			what = "grown"
		elif kaiju.turned != last.turned:
			what = "turned"
		if what != "":
			keep(kaiju, what, run.day)


static func keep(kaiju: RefCounted, what: String, day: int) -> void:
	var look: Dictionary = {"what": what, "day": day, "age": kaiju.age}
	var now: Dictionary = kaiju.snapshot()
	for key: String in KEYS:
		look[key] = now[key]
	for key: String in ["raised", "blend"]:
		for part: String in look[key]:
			look[key][part] = snappedf(look[key][part], 0.001)
	kaiju.looks.append(look)


## The body as it was then, with nothing it had yet to grow.
static func body(kaiju: RefCounted, look: Dictionary) -> RefCounted:
	var then: Dictionary = kaiju.snapshot()
	then.looks = []
	then.age = look.age
	for key: String in KEYS:
		then[key] = look[key]
	return kaiju.from_snapshot(then)


static func restore(saved: Array) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for one: Dictionary in saved:
		var look: Dictionary = one.duplicate(true)
		for key: String in ["day", "age", "realm"]:
			look[key] = int(look[key])
		look.growth = float(look.growth)
		for key: String in ["raised", "blend"]:
			for part: String in look[key]:
				look[key][part] = float(look[key][part])
		for part: Dictionary in look.grown:
			part.stage = int(part.stage)
			part.realm = int(part.realm)
		found.append(look)
	return found


static func is_sound(saved: Variant, checks_grown: Callable) -> bool:
	return saved is Array and saved.all(func(one: Variant) -> bool:
		return one is Dictionary and one.has_all(KEYS) and one.get("what") in WHAT \
			and ["day", "age", "realm", "growth"].all(func(key: String) -> bool: return _is_number(one.get(key)) and one[key] >= 0) \
			and one.raised is Dictionary and Genes.STATS.all(func(stat: String) -> bool: return _is_number(one.raised.get(stat))) \
			and one.forms is Array and one.forms.all(func(id: Variant) -> bool: return id is String and Genes.data().forms.has(id)) \
			and one.turned is String and (one.turned == "" or Genes.has_element(one.turned)) \
			and one.blend is Dictionary and one.blend.keys().all(Genes.has_element) and one.blend.values().all(_is_number) \
			and checks_grown.call(one.grown) and one.woken is bool and one.legend is String)


static func _is_number(value: Variant) -> bool:
	return value is int or value is float
