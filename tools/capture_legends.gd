extends "res://tools/capture_fight.gd"
## The legends, their species from birth, and a species in a later form.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_legends.gd
const Legends = preload("res://scripts/rules/legends.gd")
const Attune = preload("res://scripts/rules/attune.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var elements: Dictionary = {"phoenix": "fire", "king": "water", "worldroot": "nature", "chimera": "poison", "heir": "void"}
	var legends: Array = []
	var born: Array = []
	for id: String in elements:
		var plain: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
		plain.genome.element = [elements[id], elements[id]]
		plain.genome.attuned = 60.0
		plain.blend = {elements[id]: 1.0}
		var legend: RefCounted = plain.imagined({"phoenix": "overlord", "king": "hydra", "worldroot": "fortress", "chimera": "behemoth", "heir": "asura"}[id])
		legend.realm = 1
		Legends.become(legend, id)
		legends.append(legend)
		plain.genome.slots.species = [id, id]
		plain.genome.attuned = 0.0
		born.append(plain)
	await _show("legends", legends)
	await _show("legends_species", born)
	await _show("legends_species_forms", [born[0].imagined("asura"), born[1].imagined("wyvern"), born[2].imagined("reaper")])


func _show(picture: String, crowd: Array) -> void:
	play.crowd = crowd
	play.mode = "crowd"
	play.stage.present(play.crowd, 5, 0.05)
	play._refresh()
	await sculpted(picture, 0.8)
