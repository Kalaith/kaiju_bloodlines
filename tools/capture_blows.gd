extends "res://tools/capture_fight.gd"
## Every kind of blow, drawn back and landing, on four kaiju that differ only in
## their arms, then with tail and jaws.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_blows.gd


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var plain: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
	plain.raised.power = 0.5
	play.crowd = ["claws", "fists", "scythes", "pincers"].map(func(arms: String) -> RefCounted:
		var one: RefCounted = plain.from_snapshot(plain.snapshot())
		one.genome.slots.arms[0] = arms
		return one)
	play.mode = "crowd"
	play.stage.present(play.crowd, 4, 0.05)
	play._refresh()
	await sculpted("", 0.5)
	for blow: Array in [["blows_drawn", 0, 0.25], ["blows_landing", 0, 0.45], ["blows_bite", 2, 0.42], ["blows_tail", 5, 0.4]]:
		for view: Node3D in play.stage.views:
			view._blows = blow[1]
			view.attack()
		await seconds(blow[2])
		await shot(blow[0])
		await seconds(1.0)
