extends "res://addons/hatchery/testing/check_module.gd"
## No tooth floats: each is rooted in its own jaw, whatever the head, age, form
## or build, and the skin round it moves with that jaw.
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const BodyPlan = preload("res://scripts/presentation/kaiju/body_plan.gd")
const Mouth = preload("res://scripts/presentation/kaiju/mouth.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")


func _with(head: String, growth: float, trained: float) -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var it: RefCounted = Kaiju.make(Genome.wild(rng), growth)
	it.genome.slots.head[0] = head
	for stat in Genes.STATS:
		it.raised[stat] = trained
	return it


func check_teeth_are_rooted():
	for head: String in Mouth.TEETH:
		for growth: float in [0.0, 0.5, 1.0]:
			_rooted("%s %.1f" % [head, growth], BodyPlan.of(_with(head, growth, 0.0)))
		for form: String in Genes.data().forms:
			_rooted("%s %s" % [head, form], BodyPlan.of(_with(head, 1.0, 0.9).imagined(form)))
	return verdict()


func _rooted(what: String, plan: RefCounted) -> void:
	if not Mouth.TEETH.has(plan.part("head")):
		return
	for upper: bool in [true, false]:
		var worst: float = -INF
		for tooth: Dictionary in Mouth.teeth(plan, upper).teeth:
			worst = maxf(worst, plan.distance_to("head" if upper else "jaw", tooth.at) / plan.head_size)
		_check("%s, %s teeth" % [what, "upper" if upper else "lower"], worst < 0.012, "%.3f head sizes off the jaw" % worst)


## Where a tooth stands, the skin next to it follows the same bone.
func check_lips_follow_their_jaw():
	for head: String in Mouth.TEETH:
		var body: Dictionary = KaijuView.sculpt(_with(head, 1.0, 0.5), 0.05)
		var plan: RefCounted = body.plan
		var points: PackedVector3Array = body.skin[Mesh.ARRAY_VERTEX]
		for upper: bool in [true, false]:
			var bone: int = plan.bone("head" if upper else "jaw")
			var least: float = 1.0
			for tooth: Dictionary in Mouth.teeth(plan, upper).teeth.slice(2):
				var near: int = 0
				for i in range(points.size()):
					if points[i].distance_squared_to(tooth.at) < points[near].distance_squared_to(tooth.at):
						near = i
				var held: float = 0.0
				for k in range(4):
					if body.skin[Mesh.ARRAY_BONES][near * 4 + k] == bone:
						held += body.skin[Mesh.ARRAY_WEIGHTS][near * 4 + k]
				least = minf(least, held)
			_check("%s, %s lip" % [head, "upper" if upper else "lower"], least > 0.8, "%.2f" % least)
	return verdict()
