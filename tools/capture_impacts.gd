extends "res://addons/hatchery/testing/capture_runner.gd"
## Every kind of blow in the arena: wind-up, contact and recovery beside each
## other, and how far the striking part is from the body it hits.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_impacts.gd
const ArenaStage = preload("res://scripts/presentation/kaiju/arena_stage.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const CASES: Array = [["claws", "", "swipe"], ["fists", "colossus", "slam"], ["scythes", "", "slash"], ["pincers", "", "thrust"], ["claws", "ravager", "bite"], ["claws", "strider", "tail"]]


func window_size() -> Vector2i:
	return Vector2i(1920, 1080)


func label() -> String:
	return "impacts"


func tour() -> void:
	var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
	for n in range(CASES.size()):
		var stage := ArenaStage.new()
		root.add_child(stage)
		stage.fighting = true
		stage.face_on()
		stage.tilt = 0.2
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + n
		var pair: Array = []
		for i in range(2):
			var one: RefCounted = Kaiju.make(Genome.wild(rng), 1.0)
			pair.append(one if CASES[n][1] == "" else one.imagined(CASES[n][1]))
		pair[0].genome.slots.arms[0] = CASES[n][0]
		stage.show_teams([pair[0]], [pair[1]], [0] as Array[int], [0] as Array[int])
		while stage.views.any(func(view: Node) -> bool: return view.plan == null):
			await frames(1)
		await seconds(0.8)
		var view: Node = stage.actors[0].view
		stage.strike(0, 1)
		view._move = CASES[n][2]
		for i in range(3):
			await seconds([0.24, 0.16, 0.45][i])
			if i == 1:
				var from: Vector3 = view.striking_point()
				var at: Vector3 = stage._skin(1, from)
				print("%s: %.2f from the body it hits" % [CASES[n][2], from.distance_to(at)])
				if from.distance_to(at) > 0.8:
					push_error("It hits the air")
					failed = true
				stage.struck(0, 1, true)
				await seconds(0.06)
			await RenderingServer.frame_post_draw
			var now: Image = root.get_texture().get_image()
			now.convert(Image.FORMAT_RGB8)
			now.resize(960, 540)
			sheet.blit_rect(now.get_region(Rect2i(320, 90, 320, 360)), Rect2i(0, 0, 320, 360), Vector2i(n % 2 * 960 + i * 320, n / 2 * 360))
		stage.queue_free()
		await frames(2)
	sheet.save_png(out_dir.path_join("impacts.png"))
