extends "res://scripts/presentation/kaiju/demolition/wreck.gd"
## The Harbour: the abandoned pier is taken apart from its far end. The deck
## breaks in sections, and its pilings are pulled out of the water by the quay.
const SEA: float = 0.32
const DECK: float = 0.92
const SECTIONS: int = 6
const LONG: float = 1.2
const FROM: float = -3.0
const DEEP: float = 1.3


func build() -> void:
	for x: float in [3.0, 0.6, -1.8]:
		places.append({"at": Vector3(x, 0, -0.75), "way": Vector3(0, 0, 1)})
	room = AABB(Vector3(-4.4, 0, -1.4), Vector3(9.0, 2.0, 4.4))
	tilt = 0.38
	ground = SEA - 0.03
	clearing = Vector2(17.5, 11.5)
	square = true
	landmark_at = Vector3(-8.6, 0, -11.0)
	landmark_size = 1.8
	dust = Color(0.75, 0.88, 0.94)
	water(Vector3(6.0, SEA * 0.5, -0.5), Vector3(19.4, SEA, 19.0))
	_quay()
	var board: ShaderMaterial = paint(Color("8c7a66"), PLANK, Color("40362b"))
	var post: ShaderMaterial = paint(Color("6a5442"), PLANK, Color("2f251c"))
	var rope: ShaderMaterial = paint(Color("c9b58a"))
	for i in range(SECTIONS):
		var x: float = FROM + (i + 0.5) * LONG
		var blow: int = [2, 2, 1, 1, 0, 0][i]
		var late: float = 0.05 + 0.22 * (1 - i % 2)
		for n in range(5):
			var plank: Dictionary = loose("box", Vector3(x + (n - 2) * LONG / 5.0, DECK, 0), Vector3(LONG / 5.0 - 0.025, 0.07, DEEP * rng.randf_range(0.97, 1.05)), board)
			if n == 2 and i % 2 == 0:
				# Snapped in the middle: one end stays up on its beam for a moment.
				fold(plank, blow, late, plank.at + Vector3(0, -0.2, 0.15), Quaternion(Vector3.RIGHT, 0.5), 0.25)
			throw(plank, blow, late + rng.randf_range(0.02, 0.3), Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.6, 2.2), rng.randf_range(-0.2, 2.2)))
		for z: float in [-0.5, 0.5]:
			var beam: Dictionary = loose("box", Vector3(x, DECK - 0.09, z), Vector3(LONG, 0.1, 0.12), post)
			throw(beam, blow, late + 0.15, Vector3(rng.randf_range(-0.5, 0.7), 0.7, z * rng.randf_range(1.5, 2.8)))
			_piling(x + LONG * 0.5, z, blow, late, post, rope)


## Drawn up out of the mud, then let go to float.
func _piling(x: float, z: float, blow: int, late: float, post: ShaderMaterial, rope: ShaderMaterial) -> void:
	var pile: Dictionary = loose("tube", Vector3(x, 0.5, z), Vector3(0.2, 1.3, 0.2), post)
	var ring: Dictionary = loose("tube", Vector3(x, 1.0, z), Vector3(0.24, 0.12, 0.24), rope)
	var lean := Quaternion.from_euler(Vector3(rng.randf_range(0.1, 0.35), 0, rng.randf_range(-0.3, 0.3)))
	var up := Vector3(0, rng.randf_range(0.55, 0.85), 0.1)
	fold(pile, blow, late + 0.35, pile.at + up, lean, 0.4)
	fold(ring, blow, late + 0.35, pile.at + up + lean * Vector3(0, 0.5, 0), lean, 0.4)
	var push := Vector3(rng.randf_range(-0.6, 0.6), 0.3, rng.randf_range(0.6, 1.6) * (1.0 if z > 0.0 else 0.5))
	throw(pile, blow, late + 0.8, push)
	throw(ring, blow, late + 0.8, push + Vector3(rng.randf_range(-0.4, 0.4), 0.4, 0.3))


func on_blow(blow: int) -> void:
	# Rings run out over the water from where it was struck.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	var foam := StandardMaterial3D.new()
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.albedo_color = Color(0.85, 0.96, 1.0, 0.55)
	torus.material = foam
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = places[blow].at * Vector3(1, 0, 0) + Vector3(0, SEA, 0)
	ring.scale = Vector3(0.4, 0.05, 0.4)
	add_child(ring)
	var spread: Tween = ring.create_tween().set_parallel()
	spread.tween_property(ring, "scale", Vector3(3.0, 0.05, 3.0), 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	spread.tween_property(foam, "albedo_color:a", 0.0, 1.6)
	spread.chain().tween_callback(ring.queue_free)


func _quay() -> void:
	var stone: ShaderMaterial = paint(Color("7f8488"), BRICK, Color("4d5257"), 1.8)
	fixed("box", Vector3(-6.3, 0.42, 0), Vector3(6.4, 0.84, 18.0), stone)
	fixed("box", Vector3(-3.3, 0.88, 0), Vector3(0.5, 0.1, 18.0), paint(Color("9aa0a2"), CONCRETE, Color("6b7072")))
	var iron: ShaderMaterial = paint(Color("33393f"))
	for z: float in [-3.4, 1.7, 3.2]:
		fixed("tube", Vector3(-3.35, 1.02, z), Vector3(0.2, 0.26, 0.2), iron)
		fixed("tube", Vector3(-3.35, 1.16, z), Vector3(0.3, 0.07, 0.3), iron)
	var crate: ShaderMaterial = paint(Color("a07a4a"), PLANK, Color("4c361f"))
	for one: Array in [[Vector3(-4.3, 1.1, 1.0), 0.5], [Vector3(-4.35, 1.55, 1.05), 0.38], [Vector3(-4.7, 1.06, 0.5), 0.42]]:
		fixed("box", one[0], Vector3.ONE * one[1], crate, Quaternion(Vector3.UP, one[1] * 3.0))
	# The far bank.
	fixed("box", Vector3(6.0, 0.3, -10.1), Vector3(19.4, 0.6, 0.5), stone)
	fixed("box", Vector3(15.8, 0.3, -0.5), Vector3(0.5, 0.6, 19.0), stone)
