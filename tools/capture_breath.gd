extends "res://tools/capture_fight.gd"
## A Drake and its children: the body, asleep and awake, then fire and poison
## breath in a fight.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_breath.gd


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	var drake: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0)
	drake = drake.imagined("drake")
	var child: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0)
	child.genome.element = ["poison", "poison"]
	child.genome.slots.organ = ["breath", "none"]
	child.raised.power = 0.6
	var plain: RefCounted = child.from_snapshot(child.snapshot())
	plain.genome.slots.organ = ["none", "breath"]
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	play.crowd = [drake, child, plain]
	play.mode = "crowd"
	play.stage.present(play.crowd, 3, 0.05)
	play._refresh()
	await sculpted("breath_bodies", 0.5)
	play.show_one(drake)
	await sculpted("breath_drake", 0.5)
	for one: RefCounted in [drake, child]:
		run._join(one)
		for stat: String in ["endurance", "guard"]:
			one.raised[stat] = 0.7
	run.rank = 7
	run.team.assign([3, 4])
	main._play(run)
	await frames(3)
	play = main.screens.current
	await press("fight")
	await frames(3)
	play = main.screens.current
	await sculpted("", 0.5)
	await press("start")
	for wanted: int in [0, 1]:
		await until_power(wanted)
		await shot("breath_%d" % wanted)
		await seconds(0.5)
		await shot("breath_%d_after" % wanted)


## Waits until fighter `who` is in the middle of using its power.
func until_power(who: int) -> void:
	while play.phase == "watch" and play._clock < 40.0:
		if play.battle.log.any(func(one: Dictionary) -> bool:
				return one.kind == "power" and one.by == who and play._clock > one.t and play._clock - one.t < 0.5):
			return
		await frames(1)
	push_error("Fighter %d never used its power: %s at %.1f of %.1f" % [who, play.phase, play._clock, play.battle.time])
	failed = true
