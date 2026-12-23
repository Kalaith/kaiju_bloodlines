extends "res://tools/capture_breath.gd"
## The six forms after the Drake with their powers: their bodies, those who only
## inherited one, and each power at work in a fight.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_powers.gd
const Genes = preload("res://scripts/rules/genes.gd")
const FORMS: Array[String] = ["leviathan", "thunderbird", "greatwood", "frostmaw", "maw", "basilisk"]


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var grown: Array = []
	var heirs: Array = []
	for id: String in FORMS:
		var it: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
		var element: String = Genes.form(id).element
		it.genome.element = [element, element]
		it.genome.attuned = 40.0
		it.blend = {element: 1.0}
		grown.append(it.imagined(id))
		var heir: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
		heir.genome.slots.organ = [Genes.form(id).parts.organ, "none"]
		heirs.append(heir)
	await _show("powers_forms_1", grown.slice(0, 3))
	await _show("powers_forms_2", grown.slice(3))
	await _show("powers_heirs", heirs)
	for i in range(FORMS.size()):
		await _fight(main, grown[i], Genes.form(FORMS[i]).parts.organ)


func _show(picture: String, crowd: Array) -> void:
	play.crowd = crowd
	play.mode = "crowd"
	play.stage.present(play.crowd, 3, 0.05)
	play._refresh()
	await sculpted(picture, 0.6)


## A fight of two against two, up to the first use of its power.
func _fight(main: Node, one: RefCounted, power: String) -> void:
	var run: RefCounted = Run.new_game(12)
	run._join(one)
	run._join(one.imagined("ravager").from_snapshot(run.roster[0].snapshot()))
	run.roster[-1].growth = 1.0
	for kaiju: RefCounted in run.roster.slice(2):
		for stat: String in Genes.STATS:
			kaiju.raised[stat] = 0.7
	run.rank = 3
	run.team.assign([run.roster[2].id, run.roster[3].id])
	main._play(run)
	await frames(2)
	play = main.screens.current
	await press("fight")
	await frames(2)
	play = main.screens.current
	await sculpted("", 0.2)
	await press("start")
	await until_power(0)
	await shot("power_" + power)
