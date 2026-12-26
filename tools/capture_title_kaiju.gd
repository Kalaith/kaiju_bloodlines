extends "res://tools/capture_game.gd"
## The title over disposable saves: a winged adult and a legend at both ends of
## their sway, the question before a save is replaced, and back from Settings.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_title_kaiju.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Save = preload("res://scripts/core/save_game.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var scratch: String = "user://title_kaiju_%d.json" % Time.get_ticks_usec()
	Save.use_path(scratch)
	Save.enabled = true
	for which: String in ["winged", "legend"]:
		var run: RefCounted = Run.new_game(12)
		var one: RefCounted = Kaiju.make(Genome.wild(run.rng), 1.0).imagined("wyvern")
		if which == "legend":
			one.legend = Legends.data().legends.keys()[0]
		run._join(one)
		if not Save.save_run(run):
			failed = true
			return
		main.show_title()
		await frames(3)
		var title: Node = main.screens.current
		var waited: float = 0.0
		while title.stage.views[0].plan == null and waited < 15.0:
			await seconds(0.2)
			waited += 0.2
		for turned: float in [-1.0, 1.0]:
			title._clock = asin(turned) / 0.16
			await seconds(0.6)
			await shot("title_%s_%d" % [which, 0 if turned < 0.0 else 1])
	var title: Node = main.screens.current
	for button: Button in title.find_children("*", "Button", true, false):
		if button.text == title.Text.label("title_new_game"):
			button.grab_focus()
			await press_key(KEY_ENTER, 1, 4)
			await shot("title_replace")
			break
	if main.screens.current != title:
		push_error("One press replaced the save")
		failed = true
	main.open_settings()
	await seconds(0.4)
	main.open_settings()
	await seconds(0.4)
	await shot("title_back")
	DirAccess.remove_absolute(scratch)
	Save.enabled = false
	Save.use_path()
