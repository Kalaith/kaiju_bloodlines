extends "res://tools/capture_game.gd"
## Buying the lab's machines: clicking a training ground, buying what it needs,
## then everything, and the paddock with all of them at work.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_machines.gd
const Machines = preload("res://scripts/rules/machines.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	run.funds = 150
	run.roster[0].job = "power"
	run.roster[1].job = "endurance"
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 0.5)
	await click(play.stage.sign_point("guard") - Vector2(0, 30), 1, 2)
	await frames(3)
	if not play.machines.visible or play.machines.ground != "guard":
		push_error("Clicking a ground did not open its machine")
		failed = true
	await press("buy_cannon")
	await seconds(0.4)
	await shot("machines_one")
	await press("machines_all")
	await press("buy_press")
	await press("buy_lasers")
	if run.machines.size() != 3 or run.funds != 30:
		push_error("Buying went wrong: %s, %d" % [run.machines, run.funds])
		failed = true
	run.funds = 40
	play.refresh()
	await frames(3)
	await press("buy_tank")
	await seconds(0.4)
	await shot("machines_panel")
	await press("machines_page_works")
	run.funds = 400
	play.refresh()
	await frames(3)
	for id: String in Machines.works():
		await press("improve_" + id)
	await press("improve_bed")
	await seconds(0.4)
	await shot("machines_works")
	if run.works != {"bed": 2, "nest": 1, "pens": 1, "walls": 1}:
		push_error("Improving went wrong: %s" % run.works)
		failed = true
	await press("machines_page_")
	run.funds = 480
	play.refresh()
	await frames(3)
	for id: String in ["press2", "cannon2", "lasers2", "tank2"]:
		await press("buy_" + id)
	await press("machines_close")
	await seconds(2.0)
	await shot("machines_paddock")
