extends Node3D
## Sky, haze and lamps, in one of several moods. The surroundings stay cool and
## dark so that the kaiju, lit warm, stand out, and the haze only starts behind
## whoever the camera looks at.

const MOODS: Dictionary = {
	"morning": {"top": Color("2f5486"), "horizon": Color("d9b48c"), "below": Color("3a4a5c"), "ambient": Color("8fa3bd"), "soft": 0.5,
		"haze": Color("64788e"), "key": Color("fff0d2"), "strong": 1.45, "from": Vector3(-0.85, 0.7, 0), "rim": Color("8fb4ff"), "edge": 0.6},
	"evening": {"top": Color("141a3a"), "horizon": Color("c46a4a"), "below": Color("232c42"), "ambient": Color("6f80ad"), "soft": 0.42,
		"haze": Color("33405e"), "key": Color("ffd9a6"), "strong": 1.5, "from": Vector3(-0.7, 0.8, 0), "rim": Color("6f9bff"), "edge": 0.95},
	"legend": {"top": Color("04050d"), "horizon": Color("1b2342"), "below": Color("0a0c18"), "ambient": Color("55609a"), "soft": 0.3,
		"haze": Color("0f1428"), "key": Color("b8c6ff"), "strong": 0.7, "from": Vector3(-0.9, 0.5, 0), "rim": Color("a9b8ff"), "edge": 1.3},
	"danger": {"top": Color("0d0f22"), "horizon": Color("8c2f33"), "below": Color("1c1a2c"), "ambient": Color("66709c"), "soft": 0.42,
		"haze": Color("3a2c44"), "key": Color("ffc490"), "strong": 1.35, "from": Vector3(-0.62, 0.85, 0), "rim": Color("ff6f5c"), "edge": 0.8},
}

var mood: String = ""
var _sky := ProceduralSkyMaterial.new()
var _world := Environment.new()
var _key := DirectionalLight3D.new()
var _rim := DirectionalLight3D.new()


func _init() -> void:
	_sky.sky_curve = 0.1
	_sky.sun_angle_max = 0.0
	_world.background_mode = Environment.BG_SKY
	_world.sky = Sky.new()
	_world.sky.sky_material = _sky
	_world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_world.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_world.glow_enabled = true
	_world.glow_intensity = 0.5
	_world.fog_enabled = true
	_world.fog_mode = Environment.FOG_MODE_DEPTH
	_world.fog_density = 0.92
	_world.fog_depth_curve = 0.8
	_world.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = _world
	add_child(world)
	_key.shadow_enabled = true
	_key.directional_shadow_max_distance = 80.0
	add_child(_key)
	_rim.rotation = Vector3(-0.35, 3.7, 0.0)
	add_child(_rim)
	show_mood("evening")
	haze(10.0)


func show_mood(id: String) -> void:
	if id == mood:
		return
	mood = id
	var look: Dictionary = MOODS[id]
	_sky.sky_top_color = look.top
	_sky.sky_horizon_color = look.horizon
	_sky.ground_horizon_color = (look.horizon as Color).lerp(look.haze, 0.6)
	_sky.ground_bottom_color = look.below
	_world.ambient_light_color = look.ambient
	_world.ambient_light_energy = look.soft
	_world.fog_light_color = look.haze
	_key.light_color = look.key
	_key.light_energy = look.strong
	_key.rotation = look.from
	_rim.light_color = look.rim
	_rim.light_energy = look.edge


## Everything up to a bit behind a subject this far from the camera stays clear.
func haze(distance: float) -> void:
	_world.fog_depth_begin = distance * 1.25
	_world.fog_depth_end = distance * 1.25 + 60.0
