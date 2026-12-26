extends "res://addons/hatchery/testing/check_module.gd"
## Every sound the game asks for exists, loops where it must, and suits its size.
const Sound = preload("res://scripts/presentation/sound.gd")
const Genes = preload("res://scripts/rules/genes.gd")


func check_every_sound_is_there():
	var wanted: Array = Sound.CUES.keys()
	for element: String in Genes.data().elements:
		wanted.append_array(["roar_" + element, "burst_" + element])
	var missing: Array = wanted.filter(func(id: String) -> bool: return not ResourceLoader.exists(Sound.FOLDER + id + ".wav"))
	_check("nothing is missing", missing.is_empty(), str(missing))
	for id: String in ["song_paddock", "song_fight", "wind"]:
		var loop: AudioStreamWAV = Sound._loop(id)
		_check("%s loops whole" % id, loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and absf(loop.loop_end / float(loop.mix_rate) - loop.get_length()) < 0.01)
	_check("the big are lower than the young", Sound.pitch_of(3.0) < 0.8 and Sound.pitch_of(0.3) > 1.5)
	_check("how it ended is heard over the last roars", Sound.CUES.won[0] > Sound.ROAR[0] + Sound.LAST_ROAR + 6.0 and Sound.CUES.lost[0] > Sound.ROAR[0] + Sound.LAST_ROAR + 6.0)
	# Without a Sound in the game, nothing happens and nothing breaks.
	Sound.on = null
	Sound.roar(Genes.data().compounds.keys()[0], 1.0)
	Sound.song("paddock")
	return verdict()


## Going to a fight and back to the title, silenced or not, leaves one limiter
## and the two volumes apart.
func check_volumes_stay_apart():
	const Levels = preload("res://addons/hatchery/audio/levels.gd")
	var tree: SceneTree = Engine.get_main_loop()
	for visit in range(3):
		var sound := Sound.new()
		tree.root.add_child(sound)
		Sound.song("fight")
		for i in range(12):
			Sound.burst(Genes.data().elements.keys(), 5.0)
			Sound.play("step")
		Sound.song("paddock")
		tree.root.remove_child(sound)
		sound.free()
	var effects: int = AudioServer.get_bus_index(Sound.EFFECTS)
	var music: int = AudioServer.get_bus_index(Sound.MUSIC)
	_check("one limiter, however often it starts", AudioServer.get_bus_effect_count(effects) == 1)
	_check("nothing is left playing", Sound.on == null)
	Levels.apply_buses({"music": 0.2, "effects": 0.0, "muted": true}, {"Music": "music", "Effects": "effects", "Master": "music"})
	_check("each has its own volume", AudioServer.is_bus_mute(effects) and not AudioServer.is_bus_mute(music) and AudioServer.get_bus_volume_db(music) < -10.0)
	_check("mute silences all", AudioServer.is_bus_mute(0))
	Levels.apply_buses({"music": 1.0, "effects": 1.0}, {"Music": "music", "Effects": "effects", "Master": "music"})
	return verdict()
