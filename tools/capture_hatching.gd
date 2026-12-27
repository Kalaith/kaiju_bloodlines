extends "res://tools/capture_change.gd"
## What builds up before a change: eggs that rock and crack while their parents look
## in on them, one that flares up because its card says it is due, an egg breaking
## open, and everyone turning to a new legend that lights up the paddock.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_hatching.gd


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.shows_changes = true
	var run: RefCounted = Run.new_game(12)
	for i in range(2):
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	for one: RefCounted in run.roster:
		one.growth = 1.0
	run.find(4).job = "power"
	run.raid_day = 60
	run.day = 5
	for days: int in [3, 2, 1]:
		run.eggs.append({"genome": Genome.breed(run.find(1).heritage(), run.find(2).heritage(), 1.0, 1.0, run.rng).snapshot(), "parents": [1, 2] if days < 3 else [98, 99], "days": days})
	# Full, and told so on its card.
	for stat: String in Run.Genes.STATS:
		run.find(4).raised[stat] = 1.0
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 3.0)
	var near: bool = false
	for i in range(240):
		near = near or play.stage.view_of(1).position.distance_to(play.stage.grounds.nest_at()) < play.stage._patch * 1.1
		if near and play.stage._living[4].beat > 0.2 and play.stage._living[4].beat < 0.6:
			break
		await frames(2)
	if not near:
		push_error("No parent came to the nest")
		failed = true
	await shot("hatching_parents")
	play.stage.focus = -1
	play.stage.zoom = 0.5
	await seconds(1.5)
	await shot("hatching_nest")
	play.stage.zoom = 1.0
	# The last egg opens; the second skips a day and opens with it.
	run.eggs[1].days = 1
	await press("next")
	while _scene() != null and _scene()._time < 0.7:
		await frames(1)
	await shot("hatching_shakes")
	await _until(0.7)
	await shot("hatching_opens")
	var started: int = Time.get_ticks_msec()
	await press_key(KEY_ESCAPE, 1, 3)
	if _scene() != null or play.stage.nest._opening != null or run.roster.size() != 6 or Time.get_ticks_msec() - started > 1000:
		push_error("Skipping a busy morning did not end it cleanly")
		failed = true
	await seconds(1.0)
	if not play.stage.nest._eggs.values().all(func(egg: Dictionary) -> bool: return egg.node.visible):
		push_error("The eggs that still wait did not come back")
		failed = true
	var one: RefCounted = run.find(3)
	one.forms.append("ravager")
	one.forms.append("overlord")
	one.realm = 1
	play.refresh()
	await sculpted("", 0.3)
	var before: Dictionary = {3: one.snapshot()}
	Legends.become(one, "phoenix")
	run.news.push_front({"text": "news_legend_first", "args": {"name": one.genome.name, "was": "", "legend": "", "verse": ""}, "id": 3})
	play._show_changes(play.ChangeScene.found(before, run))
	await seconds(1.0)
	await press_key(KEY_ESCAPE, 1, 1)
	await seconds(0.9)
	await shot("hatching_legend_glow")
	await seconds(4.0)
	if play.stage.witnessed != -1 or play.stage._glory.light_energy > 0.01:
		push_error("The paddock did not go back to normal")
		failed = true
