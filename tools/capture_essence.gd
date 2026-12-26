extends "res://tools/capture_game.gd"
## Infusing at Elemental Treatment: what it is made of, being hurt and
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
	run.day = 5
	run.raid_day = 60
	run.machines.assign(["treatment", "meter"])
	run.set_job(run.find(1), "treatment")
	main._play(run)
	await frames(2)
	play = main.screens.current
	await choose(1)
	await sculpted("essence_card")
	await press("essence")
	await press("visit_treatment")
	await press("infuse_fire")
	await sculpted("essence_treatment")
	await press("machines_close")
	for i in range(3):
		await press("next")
	await choose(1)
	await press("essence")
	await sculpted("essence_hurt")
	run.set_job(run.find(1), "rest")
	run.set_job(run.find(2), "treatment")
	play.refresh()
	await frames(4)
	await choose(2)
	await press("visit_treatment")
	await press("infuse_water")
	await press("machines_close")
	for i in range(3):
		await press("next")
	await choose(2)
	await press("essence")
	await sculpted("essence_changing")
	run.set_job(run.find(2), "rest")
	for i in range(40):
		if run.find(2).element() == "marsh":
			break
		await press("next")
	if run.find(2).element() != "marsh":
		push_error("It did not turn")
		failed = true
	if play.card.page != "essence":
		await press("essence")
	await sculpted("essence_turned", 0.8)
