extends "res://tools/capture_fight.gd"
## What the graphics cost: frame times, draw calls and node counts in a full
## paddock, at the first opening of the store and in a fight of six evolved
## kaiju, and whether going back and forth leaves nodes behind. Run it alone:
## anything else running at the same time spoils the numbers.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_cost.gd


func tour() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["wyvern", "", "hydra", "fortress", "", "asura", "strider"]:
		var kaiju: RefCounted = Kaiju.make(Genome.wild(run.rng), 0.2 if form == "" else 1.0)
		run._join(kaiju if form == "" else kaiju.imagined(form))
	var jobs: Array[String] = ["power", "guard", "reflex", "endurance", "rest", "rest"]
	for i in range(run.roster.size()):
		run.roster[i].job = jobs[i % 6]
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("", 1.0)
	await _measure("paddock")
	var asked: int = Time.get_ticks_msec()
	await press("store")
	await frames(1)
	while main.portraits.is_busy():
		await frames(1)
	print("store: portraits ready after %d ms" % (Time.get_ticks_msec() - asked))
	await press_key(KEY_ESCAPE, 1, 4)
	var counts: Array[int] = []
	for i in range(4):
		await press("book")
		await frames(6)
		main.open_paddock()
		await frames(6)
		play = main.screens.current
		await sculpted("", 0.3)
		counts.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	print("nodes after each visit to the book: %s" % [counts])
	if counts[-1] > counts[1]:
		push_error("Nodes pile up over repeated visits")
		failed = true
	run.rank = 3
	run.team.assign([3, 5, 6])
	await press("fight")
	await frames(3)
	play = main.screens.current
	await sculpted("", 1.0)
	await press("start")
	await seconds(1.0)
	await _measure("fight")


func _measure(what: String) -> void:
	var times: Array[float] = []
	var gpu: Array[float] = []
	var calls: int = 0
	var last: int = Time.get_ticks_usec()
	for i in range(400):
		await frames(1)
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		calls = maxi(calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	times.sort()
	gpu.sort()
	print("%s: frame %.2f ms (slowest twentieth %.2f), gpu %.2f ms, at most %d draw calls, %d nodes" % [what, times[200], times[380], gpu[200], calls, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
