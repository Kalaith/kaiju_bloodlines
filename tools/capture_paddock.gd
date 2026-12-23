extends "res://tools/capture_game.gd"
## A full paddock: ten kaiju of every kind and a wild visitor, chosen by
## clicking on them in the paddock.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_paddock.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["wyvern", "", "hydra", "fortress", "", "asura", "strider", ""]:
		var kaiju: RefCounted = Kaiju.make(Genome.wild(run.rng), 0.2 if form == "" else 1.0)
		run._join(kaiju if form == "" else kaiju.imagined(form))
	var jobs: Array[String] = ["power", "guard", "reflex", "endurance", "search", "rest"]
	for i in range(run.roster.size()):
		run.roster[i].job = jobs[i % 6]
	run.visitor = Kaiju.make(Genome.wild(run.rng), 0.3)
	run.visitor_days = 3
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("paddock_full", 2.0)
	for id: int in [3, 8]:
		var at: Vector2 = play.stage.label_point(id) - Vector2(0, 50)
		await click(at, 1, 2)
		await frames(3)
		if run.selected != id:
			push_error("Clicking kaiju %d chose %d" % [id, run.selected])
			failed = true
	await press("idle")
	if not run.current().is_idle():
		push_error("The idle button chose a busy kaiju")
		failed = true
	await press("welcome")
	if run.roster.size() != 11 or run.visitor != null:
		push_error("The visitor did not join")
		failed = true
	run.selected = 7
	run.breed(run.roster[2], run.roster[4])
	play.refresh()
	await frames(3)
	await press("look")
	if play.stage.focus != 7:
		push_error("The camera did not go close")
		failed = true
	await sculpted("paddock_close", 1.5)
