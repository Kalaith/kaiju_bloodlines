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
	# Without a Sound in the game, nothing happens and nothing breaks.
	Sound.on = null
	Sound.roar(Genes.data().compounds.keys()[0], 1.0)
	Sound.song("paddock")
	return verdict()
