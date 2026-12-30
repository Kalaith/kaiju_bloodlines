extends "res://tools/capture_game.gd"
## Everyone doing what its place is for: the whole paddock twice, with one and with
## two or more at each ground, and a strip of six moments of every place up close.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_activities.gd [-GameArgs '--only=solo']
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Machines = preload("res://scripts/rules/machines.gd")
## Who goes where: [place, how grown].
const CASTS: Dictionary = {
	"solo": [["power", 1.0], ["guard", 1.0], ["reflex", 0.6], ["endurance", 1.0], ["spa", 1.0], ["garden", 1.0], ["academy", 1.0], ["treatment", 1.0], ["watch", 1.0], ["rest", 1.0]],
	"pairs": [["power", 1.0], ["power", 0.8], ["guard", 1.0], ["guard", 1.0], ["reflex", 1.0], ["reflex", 0.5], ["academy", 1.0], ["academy", 0.4], ["city", 1.0], ["spa", 0.3]],
	"close": [["spa", 1.0], ["garden", 1.0], ["endurance", 1.0]],
	"upright": [["power", 1.0], ["power", 1.0], ["power", 0.5], ["guard", 0.7], ["spa", 1.0], ["garden", 1.0], ["academy", 0.5], ["watch", 1.0], ["watch", 1.0], ["city", 1.0]],
}
const MOMENTS: int = 6


func tour() -> void:
	var only: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	for cast: String in CASTS:
		if only in ["", cast]:
			await _show(cast)


func _one(rng: RandomNumberGenerator, growth: float, upright: bool) -> RefCounted:
	var it: RefCounted = Kaiju.make(Genome.wild(rng), growth)
	while upright and it.genome.frame_name().to_lower() not in ["tyrant", "stalker"]:
		it = Kaiju.make(Genome.wild(rng), growth)
	return it


func _show(cast: String) -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	run.roster.clear()
	run.day = 5
	run.raid_day = 16
	run.machines.append_array(Machines.FACILITIES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for one: Array in CASTS[cast]:
		run._join(_one(rng, one[1], cast in ["upright", "close"]))
		var it: RefCounted = run.roster[-1]
		it.age = 12 if one[1] == 1.0 else 3
		if one[0] == "city":
			run.party.append(it.id)
		else:
			it.job = one[0]
	run.infusions = {"treatment": {"element": "electric", "days": 3}}
	if cast == "upright":
		run.works.pens = 1
	if cast in ["upright", "close"]:
		run._join(_one(rng, 1.0, cast == "close"))
		# One that is not dozing today.
		run.roster[-1].id = 32
		run.Meadow.enter(run, run.roster.pop_back())
	run.selected = run.roster[0].id
	main._play(run)
	await frames(2)
	play = main.screens.current
	var stage: Node3D = play.stage
	await sculpted("", 4.0)
	if cast == "close":
		for i in range(run.roster.size() + 1):
			var id: int = 32 if i == run.roster.size() else run.roster[i].id
			stage.go_close(id)
			play.show_paddock()
			await sculpted("activities_close_" + ("meadow" if id == 32 else CASTS[cast][i][0]), 2.0)
		return
	await shot("activities_" + cast)
	var places: Array = []
	for one: Array in CASTS[cast]:
		if one[0] not in places:
			places.append(one[0])
	if cast == "upright":
		places.append("meadow")
	var sheets: Dictionary = {}
	for place: String in places:
		sheets[place] = []
	for i in range(MOMENTS):
		await seconds(0.7)
		await RenderingServer.frame_post_draw
		var now: Image = root.get_texture().get_image()
		now.convert(Image.FORMAT_RGB8)
		for place: String in places:
			var middle: Vector2 = stage._camera.unproject_position((stage.grounds._meadow_at() if place == "meadow" else stage.grounds.spots[place].at) + Vector3(0, 0.2 * stage._patch, 0))
			var part := Rect2i(Vector2i(middle) - Vector2i(160, 135), Vector2i(320, 240))
			var cut := Image.create(320, 240, false, Image.FORMAT_RGB8)
			var inside: Rect2i = part.intersection(Rect2i(0, 0, 1920, 1080))
			cut.blit_rect(now, inside, inside.position - part.position)
			sheets[place].append(cut)
	# Four places to a sheet, a row each.
	for from in range(0, places.size(), 4):
		var sheet := Image.create(1920, 240 * mini(4, places.size() - from), false, Image.FORMAT_RGB8)
		for row in range(mini(4, places.size() - from)):
			for i in range(MOMENTS):
				sheet.blit_rect(sheets[places[from + row]][i], Rect2i(0, 0, 320, 240), Vector2i(i * 320, row * 240))
		sheet.save_png(out_dir.path_join("activities_%s_%d.png" % [cast, from / 4]))
	for one: RefCounted in run.roster:
		var place: String = stage._living[one.id].station
		if stage._living[one.id].view.activity == "":
			push_error("Nothing to do at " + place)
			failed = true
