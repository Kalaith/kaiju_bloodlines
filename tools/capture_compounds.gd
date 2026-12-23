extends "res://tools/capture_fight.gd"
## The four forms only a compound with a power can take.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_compounds.gd
const FORMS: Array[String] = ["star_drake", "tempest", "night_warden", "gravewood"]


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for half in range(2):
		play.crowd = FORMS.slice(half * 2, half * 2 + 2).map(func(id: String) -> RefCounted: return Kaiju.make(Genome.wild(rng), 1.0).imagined(id))
		play.mode = "crowd"
		play.stage.present(play.crowd, 2, 0.05)
		play._refresh()
		await sculpted("compounds_%d" % (half + 1), 0.8)
