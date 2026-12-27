extends "res://tools/capture_game.gd"
## What bodies ask for: a weary one eyes the bed, the hurt spare a limb, and two who
## could breed look at each other; then one carried over what it loves, what it
## dislikes, what it never tried and off again.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_needs.gd
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	for form: String in ["behemoth", "asura"]:
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0).imagined(form))
	for i in range(2):
		run._join(Kaiju.make(Genome.wild(run.rng), 1.0))
	var jobs: Array = ["rest", "rest", "guard", "power", "reflex", "endurance"]
	for one: RefCounted in run.roster:
		one.growth = 1.0
		one.job = jobs[one.id - 1]
	run.find(3).wound = 60.0
	run.find(4).wound = 60.0
	run.find(5).fatigue = 70
	run.find(6).fatigue = 70
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("needs_paddock", 3.0)
	# Healthy and hurt, one that stands upright and one on all fours, none of them busy.
	for id: int in [1, 3]:
		var life: Dictionary = play.stage._living[id]
		life.job = "rest"
		play.stage.go_close(id)
		for hurt: bool in [false, true]:
			play.stage.needs[id].hurt = 0.6 * float(hurt)
			await seconds(2.5)
			await shot("needs_%s_%d" % ["hurt" if hurt else "well", id])
		play.stage.needs[id].hurt = 0.6 * float(id == 3)
	play.stage.overview()
	await seconds(1.5)
	var one: RefCounted = run.find(1)
	one.known.assign([one.loves(), one.dislikes()])
	var untried: String = Run.Genes.STATS.filter(func(stat: String) -> bool: return stat not in one.known)[0]
	var before: String = str(run.snapshot())
	await _hold(one.loves(), 1, "needs_loves")
	await _hold(one.dislikes(), -1, "needs_dislikes")
	await _hold(untried, 0, "needs_untried")
	if str(run.snapshot()) != before:
		push_error("Carrying about changed the lab")
		failed = true


## Held over a place, then taken to nowhere and let go there.
func _hold(place: String, how: int, label: String) -> void:
	var from: Vector2 = body_point(1)
	var to: Vector2 = play.stage.sign_point(place) - Vector2(0, 40)
	var out := Vector2(120, 420)
	InputFeed.send(InputFeed.mouse_button(from, true))
	await frames(1)
	for i in range(1, 6):
		InputFeed.send(InputFeed.mouse_motion(from.lerp(to, i / 5.0), (to - from) / 5.0, MOUSE_BUTTON_LEFT))
		await frames(1)
	await seconds(0.8)
	_expect(how, label)
	await shot(label)
	InputFeed.send(InputFeed.mouse_motion(out, out - to, MOUSE_BUTTON_LEFT))
	await frames(2)
	_expect(0, label + " and away")
	InputFeed.send(InputFeed.mouse_button(out, false))
	await frames(3)
	_expect(0, label + " and let go")


func _expect(how: int, when: String) -> void:
	if play.stage.view_of(1).stirred != how:
		push_error("Stirred wrongly: " + when)
		failed = true
