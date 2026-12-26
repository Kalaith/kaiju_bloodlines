extends "res://tools/capture_game.gd"
## The paddock's own scenery and the city round it: the empty grounds, a crowd
## on every one of them, the gate and its crew, the bed and nest, all eight
## landmarks near and far, and work and raid damage told apart.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_scenery.gd [-GameArgs '--only=damage']
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const ArenaStage = preload("res://scripts/presentation/kaiju/arena_stage.gd")

var only: String = ""


func tour() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	if only in ["", "skyline"]:
		await _skyline()
	var main: Node = await open_scene("res://scenes/main.tscn")
	if only in ["", "grounds"]:
		await _grounds(main)
	if only in ["", "damage"]:
		await _damage(main)
	if only in ["", "calm"]:
		await _calm(main)


func _show(main: Node, run: RefCounted) -> void:
	main._play(run)
	await frames(2)
	play = main.screens.current


func _grounds(main: Node) -> void:
	var run: RefCounted = Run.new_game(12)
	await _show(main, run)
	await sculpted("", 0.6)
	await _zoomed(Vector3(0, 0.3, -2.0), 11.0, "scenery_gate_empty")
	await _zoomed(Vector3(-2.3, 0, 0), 14.0, "scenery_grounds_empty_left")
	await _zoomed(Vector3(2.3, 0, 0), 14.0, "scenery_grounds_empty_right")
	for i in range(7):
		run._join(Kaiju.make(Genome.wild(run.rng), 0.75))
	var jobs: Array[String] = ["power", "guard", "reflex", "endurance", "endurance", "rest", "rest", "rest", "rest"]
	for i in range(jobs.size()):
		run.roster[i].job = jobs[i]
		run.roster[i].fatigue = 60 if jobs[i] == "rest" and i % 2 == 0 else 0
	for i in range(3):
		run.eggs.append({"genome": Genome.wild(run.rng).snapshot(), "parents": [1, 2], "days": 2})
	play.refresh()
	await sculpted("", 2.0)
	await _zoomed(Vector3(-2.3, 0, 0), 14.0, "scenery_grounds_used_left")
	await _zoomed(Vector3(2.3, 0, 0), 14.0, "scenery_grounds_used_right")
	await _zoomed(Vector3(0, 0, 0.9), 11.0, "scenery_bed_and_nest")
	for i in range(3):
		run.join_party(run.roster[i])
	play.refresh()
	await seconds(3.0)
	await _zoomed(Vector3(0, 0.3, -2.0), 11.0, "scenery_gate_crew")


## A look from nearer by, in patches from the middle, with the words hidden.
func _zoomed(at: Vector3, away: float, label: String) -> void:
	var stage: Node3D = play.stage
	var panels: Array = play.get_children().filter(func(one: Node) -> bool: return one is Control and one.visible)
	if play._labels not in panels:
		panels.append(play._labels)
	for panel: Control in panels:
		panel.hide()
	var eye := Camera3D.new()
	eye.fov = 34.0
	stage.add_child(eye)
	var target: Vector3 = at * stage._patch
	eye.position = target + Vector3(0, sin(0.5), cos(0.5)) * away * stage._patch / 3.3
	eye.look_at(target)
	eye.make_current()
	await seconds(0.3)
	await shot(label)
	stage._camera.make_current()
	eye.queue_free()
	for panel: Control in panels:
		panel.show()


## Every landmark in its own arena, as a challenge there shows it.
func _skyline() -> void:
	for id: String in ArenaStage.City.LOOKS:
		var stage := ArenaStage.new()
		root.add_child(stage)
		stage.go_to(id)
		stage.fighting = true
		stage.face_on()
		stage.tilt = 0.3
		await frames(4)
		stage._camera.position = Vector3(-3.5, 4.5, 1.5)
		stage.set_process(false)
		stage._camera.look_at(Vector3(0, 3.2, -14))
		await seconds(0.2)
		await shot("scenery_landmark_" + id)
		stage.queue_free()
		await frames(2)


## A job and an unguarded raid on the same night, then every state after it.
func _damage(main: Node) -> void:
	var run: RefCounted = Run.new_game(12)
	for one: RefCounted in run.roster:
		one.growth = 1.0
	await _show(main, run)
	run.day = run.raid_day
	run.join_party(run.roster[0])
	var job: String = run.offers()[1].id
	run.district = 1
	play.refresh()
	await sculpted("", 0.3)
	await press("next")
	await seconds(1.0)
	var hurt: String = run.damaged
	if hurt == "" or run.worked != job or play.stage.city._plumes.size() != 2:
		push_error("Expected a job and a raid on one night")
		failed = true
	await _far("scenery_damage_morning")
	await press("raid_done")
	await press("report")
	await _far("scenery_damage_closed")
	# Leaving for another screen and coming back keeps both.
	await press("book")
	main.open_paddock()
	await frames(3)
	play = main.screens.current
	if play.stage.city._plumes.size() != 2:
		push_error("The dust was lost on the way back")
		failed = true
	await _show(main, Run.from_snapshot(run.snapshot()))
	await sculpted("", 0.5)
	if play.stage.city._damaged != hurt or play.stage.city._plumes.size() != 1:
		push_error("A reload lost the damage")
		failed = true
	await _far("scenery_damage_reloaded")
	await press("next")
	await seconds(0.5)
	var city: Node3D = play.stage.city
	if city._plumes.size() != 0 or city._damaged != "" or city._marks[hurt].get_child(0).mesh != city.Landmarks.mesh(hurt) or city._marks[hurt].rotation != Vector3.ZERO:
		push_error("The city did not recover cleanly")
		failed = true
	await _far("scenery_damage_repaired")


## Out over the gate at the row of landmarks.
func _far(label: String) -> void:
	await _zoomed(Vector3(0, 0.6, -7.6), 38.0, label)


## The same moving camera by day, by night and with a raid coming: two frames
## a tenth of a second apart, to compare for sparkle.
func _calm(main: Node) -> void:
	var run: RefCounted = Run.new_game(12)
	await _show(main, run)
	await sculpted("", 0.5)
	play.set_process(false)
	for child: Node in play.get_children():
		if child is Control:
			child.hide()
	for mood: String in ["morning", "evening", "danger"]:
		play.stage.daylight.show_mood(mood)
		play.stage.tilt = 0.3
		play.stage.turn = -0.1
		await seconds(0.6)
		await shot("scenery_calm_" + mood)
		var counted: float = 0.0
		var last: Image = null
		for i in range(6):
			play.stage.turn += 0.0008
			await frames(1)
			await RenderingServer.frame_post_draw
			var now: Image = root.get_texture().get_image()
			now.convert(Image.FORMAT_L8)
			if last != null:
				counted += _unlike(last, now)
			last = now
		print("%s: %.2f%% of the far city flickers from one frame to the next" % [mood, counted / 5.0])


## The share of the upper part of the picture that jumps by more than a fifth.
static func _unlike(a: Image, b: Image) -> float:
	var one: PackedByteArray = a.get_data()
	var two: PackedByteArray = b.get_data()
	var jumps: int = 0
	var seen: int = 0
	for y in range(120, 420, 3):
		for x in range(0, 1920, 3):
			var at: int = y * 1920 + x
			seen += 1
			jumps += int(absi(one[at] - two[at]) > 50)
	return jumps * 100.0 / seen
