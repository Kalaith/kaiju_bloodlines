extends "res://addons/hatchery/testing/capture_runner.gd"
## Show a real hatch and its grown body beside its parent.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_foundry_child.gd
const Stage = preload("res://scripts/presentation/kaiju/lab_stage.gd")
const Run = preload("res://scripts/rules/run.gd")
const Growth = preload("res://scripts/rules/growth.gd")


func tour() -> void:
	var run: RefCounted = Run.new_game(21)
	run.raid_day = 9999
	var parent: RefCounted = run.roster[0]
	var mate: RefCounted = run.roster[1]
	parent.growth = 1.0
	mate.growth = 1.0
	# An upright parent keeps both hands visible beside its child.
	parent.genome.shape.pitch = 62.0
	parent.genome.shape.plant = 0.0
	parent.genome.shape.arm = 0.85
	parent.genome.slots.arms = ["claws", "claws"]
	mate.genome.slots.arms = ["fists", "fists"]
	Growth.add(parent, {"slot": "arms", "part": "broad_claws"})
	var id: int = run.next_id
	for seed_value in range(100):
		run.rng.seed = seed_value
		parent.fatigue = 0
		mate.fatigue = 0
		if not run.breed(parent, mate):
			break
		if run.eggs[-1].genome.slots.arms[0] == "broad_claws":
			break
		run.eggs.pop_back()
	for i in range(4):
		if run.eggs.is_empty():
			break
		run.next_day()
	var child: RefCounted = run.find(id)
	if child == null or child.parts().arms != "broad_claws":
		push_error("The selected egg did not hatch with broad claws")
		failed = true
		return
	var stage: Stage = Stage.new()
	root.add_child(stage)
	stage.present([parent, child], 2)
	var waited: int = 0
	while stage.is_sculpting() and waited < 1500:
		await frames(1)
		waited += 1
	await seconds(0.6)
	await shot("foundry_child_hatch")
	child.growth = 1.0
	stage.present([parent, child], 2)
	waited = 0
	while stage.is_sculpting() and waited < 1500:
		await frames(1)
		waited += 1
	await seconds(0.6)
	await shot("foundry_child_grown")
