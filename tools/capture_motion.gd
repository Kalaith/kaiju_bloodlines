extends "res://tools/capture_game.gd"
## How bodies carry themselves: pictures of faces and whole bodies as the menus
## show them, the same body in every mood, asleep in and out of company, and feet
## that have to stay where they are put.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_motion.gd [-GameArgs '--only=walk']
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const LabStage = preload("res://scripts/presentation/kaiju/lab_stage.gd")
const KaijuView = preload("res://scripts/presentation/kaiju/kaiju_view.gd")
const Portraits = preload("res://scripts/presentation/kaiju/portraits.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const MOODS: Array[String] = ["calm", "glad", "play", "sulk", "grief"]


func tour() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			await call("_" + argument.trim_prefix("--only="))
			return
	await _faces()
	await _moods()
	await _walk()
	await _strides()


## A walk in pictures, a fifth of a second apart, with the prints it leaves.
func _strides() -> void:
	var bodies: Array = [_one(21, "stalker", 0.35), _one(22, "brute", 1.0), _one(24, "crawler", 1.0, "strider")]
	for n in range(bodies.size()):
		var stage: LabStage = await _stand([bodies[n]], PI * 0.5)
		stage.set_process(false)
		var view: KaijuView = stage.views[0]
		view.position.x = -1.6 * view.plan.scale
		view.walking = true
		stage.tracks.follow(view)
		var sheet := Image.create(1920, 540, false, Image.FORMAT_RGB8)
		var eye: Camera3D = stage._camera
		eye.position = Vector3(0, 2.4, 11.5) * maxf(view.plan.scale, 0.6)
		eye.look_at(Vector3(0, 1.3 * view.plan.scale, 0))
		view.set_process(false)
		for shot_at in range(8):
			for i in range(12):
				view._process(1.0 / 60.0)
				view.position.x += (0.5 + 0.7 * view.plan.scale) / 60.0
			await frames(1)
			await RenderingServer.frame_post_draw
			var now: Image = root.get_texture().get_image()
			now.convert(Image.FORMAT_RGB8)
			now.resize(960, 540)
			sheet.blit_rect(now.get_region(Rect2i(240, 135, 480, 270)), Rect2i(0, 0, 480, 270), Vector2i(shot_at % 4 * 480, shot_at / 4 * 270))
		sheet.save_png(out_dir.path_join("walk_%s.png" % ["youngster", "adult", "six_legs"][n]))
		stage.queue_free()
		await frames(2)


func _one(seed: int, body: String, growth: float, form: String = "", element: String = "") -> RefCounted:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var it: RefCounted
	while it == null or it.genome.frame_name().to_lower() != body or (element != "" and it.element() != element):
		it = Kaiju.make(Genome.wild(rng), growth)
	return it if form == "" else it.imagined(form)


func _faces() -> void:
	Style.apply(null)
	var pictures := Portraits.new()
	root.add_child(pictures)
	var back := ColorRect.new()
	back.color = Style.palette.panel
	back.size = Vector2(1920, 1080)
	root.add_child(back)
	var crowd: Array = [_one(1, "crawler", 1.0), _one(3, "crawler", 1.0, "", "void"), _one(2, "brute", 1.0, "", "fire"), _one(4, "tyrant", 0.0), _one(5, "stalker", 0.2),
		_one(6, "tyrant", 1.0, "hydra"), _one(7, "brute", 1.0, "wyvern"), _one(8, "crawler", 1.0, "fortress")]
	for i in range(crowd.size()):
		for row in range(4):
			var big: float = [236.0, 78.0, 78.0, 236.0][row]
			var frame := Panel.new()
			frame.add_theme_stylebox_override("panel", Style.ui.button_box("normal", false))
			frame.position = Vector2(20 + i * 236, [20.0, 280.0, 380.0, 500.0][row])
			frame.size = Vector2.ONE * (big - 6.0)
			back.add_child(frame)
			var face := TextureRect.new()
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.size = frame.size
			# Dimmed as the book shows those who are gone.
			face.modulate.a = 0.5 if row == 2 else 1.0
			frame.add_child(face)
			pictures.ask(crowd[i], face, row < 3)
	while pictures.is_busy():
		await frames(1)
	await frames(3)
	await shot("portraits")
	back.queue_free()
	pictures.queue_free()


func _stand(crowd: Array, turned: float) -> LabStage:
	var stage := LabStage.new()
	root.add_child(stage)
	stage.present(crowd, crowd.size(), KaijuView.QUICK)
	for view in stage.views:
		view.rotation.y = turned
	while stage.is_sculpting():
		await frames(1)
	return stage


func _moods() -> void:
	for one: Array in [["tyrant", ""], ["crawler", ""], ["brute", "wyvern"]]:
		var kaiju: RefCounted = _one(11, one[0], 1.0, one[1])
		var stage: LabStage = await _stand(MOODS.map(func(_m: String) -> RefCounted: return kaiju), 0.75)
		for i in range(MOODS.size()):
			stage.views[i].mood = MOODS[i]
			stage.views[i].start_at(3.0)
		var eye: Camera3D = stage._camera
		stage.set_process(false)
		var far: float = 17.0 if one[1] == "" else 24.0
		eye.position = Vector3(0, 3.0, far)
		eye.look_at(Vector3(0, 1.2, 0))
		for i in range(MOODS.size()):
			stage.views[i].position.x = (i - 2) * (2.7 if one[1] == "" else 3.4)
		for part in range(2):
			await seconds(2.1 if part == 0 else 0.55)
			await shot("mood_poses_%s_%d" % [one[0], part])
		stage.queue_free()
		await frames(2)


## Everyone walks as the paddock makes it, and the lowest foot is watched: while it
## stands it may not travel over the ground.
func _walk() -> void:
	var stage := LabStage.new(false)
	root.add_child(stage)
	for one: Array in [["youngster", _one(21, "stalker", 0.35)], ["adult", _one(22, "brute", 1.0)], ["crawler", _one(23, "crawler", 1.0)], ["six_legs", _one(24, "crawler", 1.0, "strider")]]:
		var view := KaijuView.new()
		stage.add_child(view)
		view.show_kaiju(one[1], KaijuView.QUICK)
		while view.plan == null:
			await frames(1)
		view.walking = true
		var speed: float = 0.5 + 0.7 * view.plan.scale
		var slid: float = 0.0
		var gone: float = 0.0
		var lowest: float = INF
		var highest: float = -INF
		var steps: Array[int] = [0]
		view.stepped.connect(func(_at: Vector3, front: bool) -> void: steps[0] += int(not front))
		var last: Dictionary = {}
		var hips: float = view.plan.bones[view.plan.bone("thighL")].at.y
		for i in range(240):
			view._process(1.0 / 60.0)
			view.position.z += speed / 60.0
			if i < 60:
				continue
			gone += speed / 60.0
			for foot: String in ["footL", "footR"]:
				var side: float = 0.0 if foot == "footL" else 0.5
				var at: Vector3 = view._skeleton.global_transform * view._skeleton.get_bone_global_pose(view.plan.bone(foot)).origin
				# Not the frame it lands in, which it still spends mostly in the air.
				var stands: bool = fposmod(view._gait.phase + side, 1.0) < view.Gait.STANDS
				if stands and last.has(foot):
					slid += absf(at.z - last[foot].z)
					lowest = minf(lowest, at.y)
					highest = maxf(highest, at.y)
				if stands:
					last[foot] = at
				else:
					last.erase(foot)
		print("%s: scale %.2f, hip %.2f, a standing foot slides %.1f%% of the way and moves %.3f up and down, %d hind steps in 4 s" % [one[0], view.plan.scale, hips, slid / gone * 100.0, highest - lowest, steps[0]])
		if slid / gone > 0.12 or highest - lowest > 0.06 * view.plan.scale:
			push_error("Its feet slide or float")
			failed = true
		view.queue_free()
	stage.queue_free()
