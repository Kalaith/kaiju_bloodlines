extends "res://tools/capture_raid.gd"
## Kaiju of far realms side by side, one breaking through, and its card.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_realms.gd
const Realm = preload("res://scripts/rules/realm.gd")
const Genes = preload("res://scripts/rules/genes.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	run.roster.clear()
	run.next_id = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	# The same kaiju in one realm after another, and two others far along.
	var first: RefCounted = Kaiju.make(Genome.wild(rng), 1.0).imagined("asura")
	for realm: int in [0, 1, 3, 8]:
		run._join(_of(first.from_snapshot(first.snapshot()), realm, rng))
	run._join(_of(Kaiju.make(Genome.wild(rng), 1.0).imagined("wyvern"), 5, rng))
	run._join(_of(Kaiju.make(Genome.wild(rng), 1.0).imagined("fortress"), 12, rng))
	var jobs: Array[String] = ["reflex", "reflex", "endurance", "endurance", "power", "guard"]
	for i in range(run.roster.size()):
		run.roster[i].job = jobs[i]
	run.selected = 1
	main._play(run)
	await frames(2)
	play = main.screens.current
	await sculpted("realms_side_by_side", 1.5)
	var ready: RefCounted = run.roster[1]
	run.set_job(ready, "rest")
	ready.insight = 5000.0
	for i in range(30):
		if ready.realm == 2:
			break
		await press("next")
	await seconds(0.8)
	await sculpted("realms_breakthrough", 0.6)
	if ready.realm != 2:
		push_error("It did not break through")
		failed = true
	await choose(6)
	await press("look")
	await sculpted("realms_card", 1.5)


func _of(kaiju: RefCounted, realm: int, rng: RandomNumberGenerator) -> RefCounted:
	for i in range(realm):
		kaiju.realm += 1
		kaiju.gifts.append(Realm.random_gift(rng))
	for stat in Genes.STATS:
		kaiju.raised[stat] = 0.6
	return kaiju
