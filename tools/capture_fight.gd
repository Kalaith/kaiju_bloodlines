extends "res://tools/capture_game.gd"
## Battles, played by clicking: three against two, swapping who meets whom,
## the fight, a winner walking over to help, and the result. The other half
## is capture_fight_three.gd; the two can run at the same time.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_fight.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")


func tour() -> void:
	var main: Node = await arrive(3)
	await sculpted("fight_choose", 1.5)
	await press("swap_0")
	await press("swap_1")
	if play.team != [4, 3, 5]:
		push_error("Swapping did nothing: %s" % [play.team])
		failed = true
	await press("card_5")
	await press("card_6")
	if play.team != [4, 3, 6]:
		push_error("The cards did not change the team: %s" % [play.team])
		failed = true
	await sculpted("fight_swapped", 1.5)
	var whole: int = play.stage.city.standing()
	await press("start")
	await seconds(3.4)
	await shot("fight_early")
	var waited: float = 0.0
	while play.phase == "watch" and waited < 40.0 and not play.battle.log.slice(0, play._told).any(func(one: Dictionary) -> bool: return one.kind == "join"):
		await seconds(0.2)
		waited += 0.2
	await seconds(0.7)
	await shot("fight_joining")
	await press("speed")
	while play.phase == "watch" and waited < 60.0:
		await seconds(0.2)
		waited += 0.2
	await seconds(1.2)
	_check_results()
	await shot("fight_over")
	print("Buildings standing: %d before, %d after" % [whole, play.stage.city.standing()])
	if play.stage.city.standing() >= whole:
		push_error("The fight broke nothing")
		failed = true
	await press("back")
	await frames(3)
	play = main.screens.current
	await sculpted("fight_paddock", 1.0)


## The main scene, with a game of evolved kaiju at this rank and its fight
## screen open.
func arrive(rank: int, tired: int = 0) -> Node:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["strider", "hydra", "fortress", "asura"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	run.find(3).fatigue = tired
	run.rank = rank
	run.team.assign([3, 4, 5])
	main._play(run)
	await frames(3)
	play = main.screens.current
	await press("fight")
	await frames(3)
	play = main.screens.current
	return main


func _check_results() -> void:
	if play._over.visible or play.buttons.back.get_global_rect().end.x > 1920:
		push_error("Challenge results did not fit or battle health remained visible")
		failed = true
	for i in range(play.mine.size()):
		var kaiju: RefCounted = play.mine[i]
		var details: VBoxContainer = play._row.get_child(i + 1).get_child(1)
		var condition: HBoxContainer = details.get_child(1)
		var block: String = play.main.run.fight_block(kaiju)
		var expected: String = play.Text.label("fight_ready" if block == "" else block)
		if details.get_child(0).text != kaiju.genome.name or details.get_child(2).text != expected:
			push_error("Wrong fighter or readiness after battle")
			failed = true
		if not condition.get_child(0).text.ends_with("%d%%" % kaiju.fatigue) or (condition.get_child_count() == 2) != (kaiju.wound >= 1.0):
			push_error("Result does not match the fighter's condition")
			failed = true
