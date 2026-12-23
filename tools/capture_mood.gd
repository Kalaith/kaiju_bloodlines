extends "res://tools/capture_game.gd"
## A paddock with character: a child asleep against its parent, two at play,
## one that sulks and one that is glad; then two of them up close.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_mood.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["behemoth", "asura", "wyvern"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	for i in range(2):
		run._join(Kaiju.make(Genome.wild(run.rng), 0.3))
	for id: int in [1, 2, 3, 4]:
		run.find(id).fatigue = 45
	run.find(1).parents.assign([3, 4])
	run.find(2).parents.assign([3, 4])
	for one: Array in [[4, "dislikes"], [5, "loves"]]:
		var kaiju: RefCounted = run.find(one[0])
		kaiju.job = kaiju.call(one[1])
		kaiju.known.append(kaiju.job)
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("mood_paddock", 4.0)
	for id: int in [3, 1, 4]:
		await choose(id)
		play.stage.go_close(id)
		await seconds(2.0)
		play.card.hide()
		await sculpted("mood_close_%d" % id, 1.0)
		play.stage.overview()
		await seconds(0.5)
