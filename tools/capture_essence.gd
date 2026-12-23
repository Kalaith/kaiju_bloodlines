extends "res://tools/capture_game.gd"
## Absorbing essence from the card: what it is made of, being hurt and
## hardened by fire, and turning into a compound overnight.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_essence.gd
const Attune = preload("res://scripts/rules/attune.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for one: RefCounted in run.roster:
		one.growth = 1.0
		one.genome.element = ["nature", "water"]
		one.blend = Attune.birth(one.genome)
	run.roster[0].genome.attuned = 9.0
	run.essence = {"fire": 5, "water": 6, "nature": 4, "ice": 2, "void": 1}
	main._play(run)
	await frames(2)
	play = main.screens.current
	await choose(1)
	await sculpted("essence_card")
	await press("essence")
	await press("feed_nature")
	await press("feed_fire")
	await press("feed_fire")
	await sculpted("essence_hurt")
	await choose(2)
	for i in range(6):
		if not Attune.is_changing(run.current()):
			await press("feed_water")
	await sculpted("essence_changing")
	for i in range(40):
		if run.find(2).element() == "marsh":
			break
		await press("next")
	if run.find(2).element() != "marsh":
		push_error("It did not turn")
		failed = true
	await press("essence")
	await sculpted("essence_turned", 0.8)
