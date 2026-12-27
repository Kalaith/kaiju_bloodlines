extends "res://tools/capture_fight.gd"
## Every named boss and its company against three ordinary guards, before the
## first blow and in the fight, and with `--only=bodies` all of them side by side.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_bosses.gd [-GameArgs '--only=conductor']
const Boss = preload("res://scripts/rules/boss.gd")
const Portraits = preload("res://scripts/presentation/kaiju/portraits.gd")
const Battle = preload("res://scripts/rules/battle.gd")


func tour() -> void:
	var only: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	var main: Node = await open_scene("res://scenes/main.tscn")
	if only == "bodies":
		await _bodies()
		return
	main.run = Run.new_game(12)
	var guards: Array[RefCounted] = []
	for form: String in ["fortress", "wyvern", "behemoth"]:
		guards.append(Kaiju.make(Genome.wild(main.run.rng), 1.0).imagined(form))
	for id: String in Boss.data().bosses:
		if only != "" and id not in only.split(","):
			continue
		var foes: Array[RefCounted] = Boss.company(id)
		for one: RefCounted in guards:
			one.blood = foes[0].might() / one.Realm.might(one.realm) * 0.8
		main.run.raid_report = {"boss": id, "battle": Battle.between(guards, foes, 5), "guards": guards, "raiders": foes, "won": true, "element": foes[0].element(),
			"amount": 9, "lost": 0, "egg": false, "fallen": [], "beaten": "", "worth": 0.0}
		main.open_raid()
		await frames(3)
		play = main.screens.current
		await sculpted("", 0.2)
		await shot("boss_%s" % id)
		await seconds(4.5)
		await shot("boss_%s_fight" % id)


func _bodies() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	root.add_child(layer)
	var back := ColorRect.new()
	back.color = Color(0.25, 0.28, 0.35)
	back.size = Vector2(1920, 1080)
	layer.add_child(back)
	var maker := Portraits.new()
	layer.add_child(maker)
	var i: int = 0
	for id: String in Boss.data().bosses:
		var onto := TextureRect.new()
		onto.position = Vector2((i % 4) * 480, (i / 4) * 540)
		onto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		onto.size = Vector2(480, 540)
		onto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		layer.add_child(onto)
		maker.ask(Boss.make(id), onto, false)
		i += 1
	while maker.is_busy():
		await frames(2)
	await shot("boss_bodies")
