extends "res://addons/hatchery/testing/capture_runner.gd"
## Matched ordinary and Foundry claws, framed from the same angle.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_foundry.gd
const Stage = preload("res://scripts/presentation/kaiju/lab_stage.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Growth = preload("res://scripts/rules/growth.gd")


func tour() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var plain: RefCounted = Kaiju.make(Genome.wild(rng))
	plain.genome.slots.arms[0] = "claws"
	plain.genome.shape.arm_girth = 0.25
	var changed: RefCounted = Kaiju.from_snapshot(plain.snapshot())
	Growth.add(changed, {"slot": "arms", "part": "broad_claws"})
	var stage: Stage = Stage.new()
	root.add_child(stage)
	for pair: Array in [[plain, "foundry_ordinary"], [changed, "foundry_claws"]]:
		stage.present([pair[0]])
		var waited: int = 0
		while stage.is_sculpting() and waited < 1500:
			await frames(1)
			waited += 1
		var view: Node3D = stage.views[0]
		view._look = 0.0
		var plan: RefCounted = view.plan
		stage.set_process(false)
		var at: Vector3 = view.global_transform * (plan.hand_at * plan.scale)
		var way: Vector3 = view.global_basis * Vector3(1, 0.55, 1).normalized()
		stage._camera.position = at + way * 3.0 * plan.scale
		stage._camera.look_at(at)
		await seconds(0.6)
		await shot(pair[1])
		stage.set_process(true)
