extends Node
## Everything heard. The sounds are files in assets/sound, made by
## tools/make_sounds.py. Anyone may ask for one by calling the static functions;
## without a Sound in the game, as in checks, nothing happens.
const CueBank = preload("res://addons/hatchery/audio/cue_bank.gd")
const MusicPlayer = preload("res://addons/hatchery/audio/music_player.gd")
const Ambience = preload("res://addons/hatchery/audio/ambience.gd")
const Levels = preload("res://addons/hatchery/audio/levels.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const FOLDER: String = "res://assets/sound/"
const EFFECTS: StringName = &"Effects"
const MUSIC: StringName = &"Music"
## Each sound's own level in decibels, and the seconds before it may start again.
const CUES: Dictionary = {
	"step": [-19.0, 0.09], "hit": [-10.0, 0.05], "hit_hard": [-6.0, 0.08], "swing": [-17.0, 0.08],
	"fall": [-5.0, 0.2], "hatch": [-9.0, 0.4], "change": [-11.0, 0.5], "legend": [-7.0, 1.0],
	"click": [-20.0, 0.04], "night": [-13.0, 0.3], "won": [-9.0, 0.5], "lost": [-9.0, 0.5],
	"siren": [-15.0, 8.0],
}
const ROAR: Array = [-9.0, 0.35]
const BURST: Array = [-13.0, 0.07]
const SONGS: Dictionary = {"paddock": -15.0, "fight": -15.0}
## How much quieter the winners roar, so that how it ended is heard over them.
const LAST_ROAR: float = -8.0
## The size a roar was recorded at: bigger kaiju sound lower, young ones higher.
const SIZE: float = 1.2

static var on: Node = null

var cues: CueBank
var music: MusicPlayer
var air: Ambience


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in [EFFECTS, MUSIC]:
		Levels.ensure_bus(bus)
	# Many powers at once are loud together, but never break up.
	var bus: int = AudioServer.get_bus_index(EFFECTS)
	if AudioServer.get_bus_effect_count(bus) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.0
		AudioServer.add_bus_effect(bus, limit)
	cues = CueBank.new()
	cues.bus = EFFECTS
	add_child(cues)
	music = MusicPlayer.new()
	music.bus = MUSIC
	music.fade_seconds = 2.0
	add_child(music)
	air = Ambience.new()
	air.bus = EFFECTS
	add_child(air)
	for id: String in CUES:
		cues.add(id, load(FOLDER + id + ".wav"), CUES[id][0], CUES[id][1])
	for element: String in Genes.data().elements:
		cues.add("roar_" + element, load(FOLDER + "roar_%s.wav" % element), ROAR[0], ROAR[1])
		cues.add("burst_" + element, load(FOLDER + "burst_%s.wav" % element), BURST[0], BURST[1])
	get_tree().node_added.connect(_on_node_added)
	on = self


func _exit_tree() -> void:
	if on == self:
		on = null


## Every button clicks.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(play.bind("click"))


static func play(id: String, db: float = 0.0, pitch: float = 1.0) -> void:
	if on != null:
		on.cues.cue(id, pitch * randf_range(0.95, 1.06), db)


## How much lower or higher someone of this size sounds.
static func pitch_of(scale: float) -> float:
	return clampf(pow(SIZE / maxf(scale, 0.05), 0.45), 0.5, 2.3)


## In the voice of its element; a compound has both.
static func roar(element: String, scale: float, db: float = 0.0) -> void:
	var makeup: Array = Genes.makeup(element)
	for i in range(makeup.size()):
		play("roar_" + makeup[i], db - 4.0 * i, pitch_of(scale))


static func burst(elements: Array, db: float = 0.0, scale: float = SIZE) -> void:
	for element: String in elements:
		play("burst_" + element, db, pitch_of(scale))


static func song(id: String) -> void:
	if on == null:
		return
	on.music.play(id, _loop("song_" + id), SONGS[id])
	on.air.play_bed("wind", [{"stream": _loop("wind"), "db": -24.0}])


static func _loop(id: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load(FOLDER + id + ".wav")
	if stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream
