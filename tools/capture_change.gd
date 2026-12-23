extends "res://tools/capture_game.gd"
## The morning after: evolving, a hatchling, and the first of a legend.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_change.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Legends = preload("res://scripts/rules/legends.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.shows_changes = true
	var run: RefCounted = Run.new_game(12)
	main._play(run)
	await frames(2)
	play = main.screens.current
	var one: RefCounted = run.roster[0]
	one.growth = 1.0
	play.refresh()
	await sculpted("", 0.3)
	await _changed(one, func() -> void: one.forms.append("ravager"), "evolved")
	run.eggs.append({"genome": Genome.breed(one.heritage(), run.roster[1].heritage(), 1.0, 1.0, run.rng).snapshot(), "parents": [1, 2], "days": 1})
	await press("next")
	await _until(1.1)
	await shot("change_hatched")
	await _over()
	one.forms.append("overlord")
	one.realm = 1
	play.refresh()
	await sculpted("", 0.3)
	await _changed(one, func() -> void:
		Legends.become(one, "phoenix")
		run.news.push_front({"text": "news_legend_first", "args": {"name": one.genome.name, "was": "", "legend": "", "verse": ""}, "id": one.id}), "legend")


## Plays a change made by hand, with a picture of the light and of the end.
func _changed(one: RefCounted, change: Callable, picture: String) -> void:
	var before: Dictionary = {one.id: one.snapshot()}
	change.call()
	play._show_changes(play.ChangeScene.found(before, play.main.run))
	while _scene()._time < 1.75:
		await frames(1)
	await shot("change_%s_light" % picture)
	await _until(1.4)
	await shot("change_" + picture)
	await _over()


func _scene() -> Control:
	for child: Node in play.get_children():
		if child is Control and child.get_script() == play.ChangeScene:
			return child
	return null


func _until(after: float) -> void:
	while _scene()._after < after:
		await frames(1)


func _over() -> void:
	while _scene() != null:
		await frames(1)
	await seconds(0.3)
