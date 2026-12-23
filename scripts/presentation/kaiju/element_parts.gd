extends RefCounted
## What grows on a kaiju its element shows on, seated on its skin like the
## rest. A compound grows what both its elements do, in its own colours.
## `on` is the HardParts building the body.
const Genes = preload("res://scripts/rules/genes.gd")


static func grow(on: RefCounted) -> void:
	if on.plan.shown != "":
		for id: String in Genes.makeup(on.plan.shown):
			_grow(on, id)


static func _grow(on: RefCounted, element: String) -> void:
	var plan: RefCounted = on.plan
	var size: float = on.size
	var mesh: RefCounted = on.mesh
	var shoulder: int = plan.bone("armL")
	match element:
		"fire":
			# A mane of flame down the neck, over charcoal horns.
			for i in range(7):
				var place: Dictionary = plan.dorsal(0.03 + 0.045 * i)
				for side: float in [0.0, 0.55]:
					var way: Vector3 = (place.up + Vector3(side, 0, 0) + place.along * 0.7).normalized()
					var tall: float = (0.42 - 0.035 * i) * size * (1.0 - side * 0.35)
					mesh.horn(plan.skin(place.at, way), way, tall, tall * 0.24, Vector3(0, 0.4, 0), on.toned(Color(0.75, 0.07, 0.02, 0.5)), on.toned(Color(1.0, 0.72, 0.12, 1.0)), place.bone, side > 0.0, 6)
		"water":
			# Ear fins and webbing behind the arms.
			for i in range(3):
				var way := Vector3(0.85, 0.35 - 0.35 * i, -0.5).normalized()
				mesh.plate(plan.skin(plan.head_point(0, 0, -0.04), way), way, Vector3(0, 1, -0.3).normalized(), on.FIN, 0.5 * size * plan.head_size, 0.012, on.hide, on.toned(Color(0.45, 0.9, 0.95, 0.1)), plan.bone("head"), true)
			var back: Vector3 = plan.skin(plan.elbow_at, Vector3(0.3, 0, -1))
			mesh.plate(back, Vector3(0.2, 0.2, -1).normalized(), Vector3(0.1, 1, -0.1).normalized(), on.FIN, 0.55 * size, 0.012, on.hide, on.toned(Color(0.45, 0.9, 0.95, 0.1)), plan.bone("foreL"), true)
		"electric":
			# Paired prongs, like the ends of a coil.
			for i in range(5):
				var place: Dictionary = plan.dorsal(0.2 + 0.09 * i)
				var way: Vector3 = (place.up + Vector3(0.45, 0, 0)).normalized()
				var at: Vector3 = plan.skin(place.at, way)
				var tall: float = (0.5 - 0.05 * i) * size
				mesh.horn(at, way, tall, 0.045 * size, Vector3(-0.35, 0.1, 0), on.horn_root, on.horn_root, place.bone, true, 7)
				mesh.ball(at + way * tall + Vector3(-0.35, 0.1, 0) * tall, Vector3.ONE * 0.05 * size, on.toned(Color(1.0, 0.95, 0.45, 1.0)), place.bone, true)
		"nature":
			# Toadstools and leaves on the back and shoulders.
			for i in range(5):
				var place: Dictionary = plan.dorsal(0.2 + 0.085 * i)
				var way: Vector3 = (place.up + Vector3(0.5 + 0.35 * (i % 2), 0, 0)).normalized()
				var at: Vector3 = plan.skin(place.at, way)
				var tall: float = (0.16 + 0.07 * ((i * 2) % 3)) * size
				var top: Vector3 = at + way * tall * 0.4 + Vector3(0, tall * 0.7, 0)
				mesh.tube(PackedVector3Array([at - way * 0.03, at + way * tall * 0.4, top]), PackedFloat32Array([0.035 * size, 0.03 * size, 0.026 * size]), on.toned(Color(0.85, 0.78, 0.6, 0.0)), on.toned(Color(0.9, 0.85, 0.7, 0.0)), place.bone, true, 7)
				mesh.ball(top, Vector3(0.62, 0.34, 0.62) * tall, on.toned(Color(0.72, 0.2, 0.12, 0.0)), place.bone, true)
			for i in range(3):
				var way := Vector3(0.8 - 0.2 * i, 0.6 + 0.2 * i, -0.3).normalized()
				mesh.plate(plan.skin(plan.shoulder_at, way), way, Vector3(0, 0.35, 1).normalized(), [[0.0, 0.0], [0.35, 0.24], [0.75, 0.2], [1.1, 0.0], [0.75, -0.2], [0.35, -0.24]], 0.42 * size, 0.012, on.toned(Color(0.2, 0.42, 0.1, 0.0)), on.toned(Color(0.5, 0.72, 0.2, 0.0)), shoulder, true)
		"ice":
			for i in range(5):
				var way := Vector3(0.9 - 0.2 * i, 0.45 + 0.2 * i, -0.35 + 0.15 * (i % 3)).normalized()
				mesh.crystal(plan.skin(plan.shoulder_at, way), way, (0.5 - 0.06 * absf(i - 2.0)) * size, 0.08 * size, on.toned(Color(0.45, 0.7, 0.9, 0.0)), on.toned(Color(0.92, 0.99, 1.0, 0.15)), shoulder, true)
			# Icicles under the jaw.
			for i in range(3):
				var at: Vector3 = plan.skin(plan.head_point(0, -0.2, 0.08 + 0.08 * i), Vector3(0.35, -1, 0))
				mesh.crystal(at, Vector3.DOWN, (0.2 - 0.03 * i) * plan.head_size * size, 0.03 * plan.head_size, on.toned(Color(0.6, 0.82, 0.95, 0.0)), on.toned(Color(0.95, 1.0, 1.0, 0.1)), plan.bone("jaw"), true)
		"void":
			# Shards that hang just off the body.
			for i in range(6):
				var place: Dictionary = plan.dorsal(0.05 + 0.11 * i)
				var way: Vector3 = (place.up + Vector3(0.55 if i % 2 == 0 else 1.1, 0, 0)).normalized()
				mesh.crystal(plan.skin(place.at, way) + way * 0.24 * size, way, 0.26 * size, 0.055 * size, on.toned(Color(0.03, 0.01, 0.06, 0.0)), on.toned(Color(0.62, 0.25, 0.95, 0.6)), place.bone, true)
		"poison":
			# Swollen sacs along the back, and a stinger.
			for i in range(6):
				var place: Dictionary = plan.dorsal(0.17 + 0.08 * i)
				var way: Vector3 = (place.up + Vector3(0.35 + 0.45 * (i % 2), 0, 0)).normalized()
				var wide: float = (0.09 + 0.045 * ((i * 2) % 3)) * size
				mesh.ball(plan.skin(place.at, way), Vector3.ONE * wide, on.toned(Color(0.62, 0.85, 0.16, 0.3)), place.bone, true)
			var tip: Dictionary = plan.dorsal(1.0)
			mesh.horn(tip.at, (tip.along + tip.up * 0.8).normalized(), 0.6 * size, 0.07 * size, Vector3(0, 0.5, 0.1), on.horn_root, on.toned(Color(0.75, 1.0, 0.2, 0.5)), tip.bone, false, 8)
