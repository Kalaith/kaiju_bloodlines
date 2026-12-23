extends "res://tools/capture_fight.gd"
## Senses on different heads, quiet organs, limbs without a form, and the Titan.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_growth.gd


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var plain: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
	plain.genome.slots.horns = ["none", "none"]
	await _show("growth_senses", [["saurian", "eye"], ["hammer", "antennae"], ["maw", "pits"], ["mandible", "eye"]].map(func(one: Array) -> RefCounted:
		var it: RefCounted = plain.from_snapshot(plain.snapshot())
		it.genome.slots.head[0] = one[0]
		it.genome.slots.senses[0] = one[1]
		return it))
	await _show("growth_organs", [["heart", "none", "none"], ["ember", "none", "legs"], ["none", "none", "arms"], ["none", "none", "heads"]].map(func(one: Array) -> RefCounted:
		var it: RefCounted = plain.from_snapshot(plain.snapshot())
		it.genome.slots.organ = [one[0], one[1]]
		it.genome.slots.limbs[0] = one[2]
		return it))
	await _show("growth_titan", ["wyvern", "reaper", "juggernaut", "strider"].map(func(form: String) -> RefCounted: return plain.imagined(form)))


func _show(picture: String, crowd: Array) -> void:
	play.crowd = crowd
	play.mode = "crowd"
	play.stage.present(play.crowd, 4, 0.05)
	play._refresh()
	await sculpted(picture, 0.8)
