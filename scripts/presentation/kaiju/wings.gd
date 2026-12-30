extends RefCounted
## A pair of wings: an arm, four fingers and a skin that hangs in folds between
## them, with the pattern of its element. `on` is the HardParts building the body.
const Genes = preload("res://scripts/rules/genes.gd")
const ROWS: int = 13
const COLUMNS: int = 13
const TIPS: Array[Vector3] = [Vector3(1.55, 0.62, -0.5), Vector3(1.42, 0.0, -0.62), Vector3(0.98, -0.42, -0.66), Vector3(0.42, -0.5, -0.58)]


static func grow(on: RefCounted, grown: float) -> void:
	var plan: RefCounted = on.plan
	var bone: int = plan.bone("wingL")
	var root: Vector3 = plan.bones[bone].at
	var span: float = float(plan.form.get("wings", 1.0)) * (1.5 + 0.5 * plan.raised.reflex) * grown
	var wrist: Vector3 = root + Vector3(0.62, 0.72, -0.28) * span
	var arm: PackedVector3Array = [root, root.lerp(wrist, 0.3) + Vector3(0.02, 0.05, -0.04) * span, root.lerp(wrist, 0.62) + Vector3(0, 0.05, -0.05) * span, wrist]
	on.mesh.tube(arm, PackedFloat32Array([0.11 * grown, 0.125 * grown, 0.08 * grown, 0.065 * grown]), on.hide, on.hide, bone, true, 10)
	on.mesh.horn(wrist, Vector3(0.2, 1, 0.35).normalized(), 0.22 * span, 0.045 * grown, Vector3(0, 0, 0.2), on.horn_root, on.horn_tip, bone, true, 7)
	if plan.genome.variation("back").get("id") == "plated_wings":
		_armour(on, wrist, root + TIPS[0] * span, span, bone)
	var fingers: Array[PackedVector3Array] = []
	for tip: Vector3 in TIPS:
		var end: Vector3 = root + tip * span
		fingers.append(PackedVector3Array([wrist, wrist.lerp(end, 0.5) + Vector3(0, 0.1, 0.1) * span, end]))
		var path: PackedVector3Array = []
		var radii: PackedFloat32Array = []
		for i in range(8):
			path.append(_along(fingers[-1], i / 7.0))
			# Knuckles where a finger bends.
			radii.append(lerpf(0.05, 0.008, i / 7.0) * grown * (1.3 if i in [2, 5] else 1.0))
		on.mesh.tube(path, radii, on.hide.darkened(0.15), on.horn_tip, bone, true, 7)
	# The last panel runs down the back.
	fingers.append(PackedVector3Array([wrist, root.lerp(wrist, 0.35) + Vector3(0.06, -0.1, -0.05) * span, root + Vector3(0.05, -0.32, -0.12) * span]))
	var worn: Array = Genes.makeup(plan.element)
	for i in range(fingers.size() - 1):
		_panel(on, fingers[i], fingers[i + 1], worn[i % worn.size()], i, span, grown, bone)


static func _along(finger: PackedVector3Array, t: float) -> Vector3:
	return finger[0].lerp(finger[1], t).lerp(finger[1].lerp(finger[2], t), t)


static func _panel(on: RefCounted, from: PackedVector3Array, to: PackedVector3Array, element: String, number: int, span: float, grown: float, bone: int) -> void:
	var rows: Array[PackedVector3Array] = []
	var paint: Array[PackedColorArray] = []
	var skin: Color = on.hide.lerp(on.glow, 0.28)
	skin.a = 0.03
	var deep: Color = on.mark.lerp(on.hide, 0.6)
	deep.a = 0.0
	var bright: Color = on.hide.lerp(on.glow, 0.7)
	bright.a = 0.22
	var rim: PackedVector3Array = []
	for i in range(ROWS):
		var u: float = float(i) / (ROWS - 1)
		var row: PackedVector3Array = []
		var colours: PackedColorArray = []
		for j in range(COLUMNS):
			var v: float = float(j) / (COLUMNS - 1)
			var middle: float = sin(PI * v)
			var at: Vector3 = _along(from, u).lerp(_along(to, u), v)
			# Hollow at the edge, hanging back between the fingers, in folds.
			at = at.lerp(from[0], 0.2 * middle * u * u)
			at += Vector3(0.0, 0.0, -1.0) * span * (0.11 * middle * u + 0.022 * sin(v * PI * 5.0) * middle * smoothstep(0.1, 0.7, u))
			row.append(at)
			var fold: float = 0.5 + 0.5 * cos(v * PI * 5.0)
			var colour: Color = deep.lerp(skin, clampf(u * 1.25 + 0.15, 0.0, 1.0) * (0.72 + 0.28 * fold))
			colours.append(colour.lerp(bright, _weave(element, u, v, number)))
		rows.append(row)
		paint.append(colours)
		if i == ROWS - 1:
			rim = row
	on.mesh.sheet(rows, paint, bone, true)
	# A thick hem, so that the skin does not end like paper.
	var radii: PackedFloat32Array = []
	radii.resize(rim.size())
	radii.fill(0.018 * grown)
	on.mesh.tube(rim, radii, deep.lerp(skin, 0.4), deep.lerp(skin, 0.4), bone, true, 5)


## How much of an element's own colour a place in the skin has: `u` from the
## wrist to the edge, `v` from one finger to the next.
static func _weave(element: String, u: float, v: float, number: int) -> float:
	var middle: float = absf(v - 0.5) * 2.0
	match element:
		"fire":
			# Tongues of flame up from the edge.
			return smoothstep(0.0, 0.3, u - 0.62 - 0.26 * absf(sin(v * PI * 2.0 + number)))
		"water":
			return 0.75 * smoothstep(0.35, 0.95, sin(u * 24.0 + middle * 3.0)) * smoothstep(0.2, 0.5, u)
		"electric":
			# One bolt down each panel.
			return smoothstep(0.17, 0.05, absf(v - 0.5 - 0.2 * (absf(fposmod(u * 3.0, 1.0) * 2.0 - 1.0) * 2.0 - 1.0))) * smoothstep(0.08, 0.3, u)
		"nature":
			# A leaf: a rib and the veins off it.
			return 0.7 * maxf(smoothstep(0.16, 0.04, middle), smoothstep(0.75, 1.0, sin((u * 6.0 + middle * 1.6) * TAU))) * smoothstep(0.1, 0.35, u)
		"ice":
			return 0.65 * float(int(u * 6.0 + v * 3.0) % 2 == int(v * 4.0 - u * 3.0 + 9.0) % 2) * smoothstep(0.25, 0.7, u)
		"void":
			return 0.9 * float(posmod(int(u * 12.0) * 7 + int(v * 12.0) * 13 + number * 5, 19) == 0) + 0.4 * smoothstep(0.9, 1.0, u)
		"poison":
			return 0.8 * smoothstep(0.35, 0.6, sin(u * 13.0 + number * 2.0) * sin(v * 9.0 + u * 4.0)) * smoothstep(0.15, 0.4, u)
	return 0.0


## Overlapping scutes follow the bowed leading finger, on the same bone as the membrane.
static func _armour(on: RefCounted, wrist: Vector3, tip: Vector3, span: float, bone: int) -> void:
	var ridge: PackedVector3Array = [wrist, wrist.lerp(tip, 0.5) + Vector3(0, 0.1, 0.1) * span, tip]
	var outline: Array = [[-0.52, 0.05], [-0.24, 0.68], [0.48, 1.0], [0.42, 0.2], [0.25, -0.33], [-0.37, -0.22]]
	for i in range(5):
		var t: float = 0.1 + i * 0.19
		var along: Vector3 = (_along(ridge, t + 0.05) - _along(ridge, t - 0.05)).normalized()
		var tall: float = span * (0.32 - i * 0.03)
		on.mesh.plate(_along(ridge, t), along, Vector3.UP, outline, tall, tall * 0.27,
				on.horn_root.lerp(on.mark, 0.4), on.horn_tip, bone, true)
