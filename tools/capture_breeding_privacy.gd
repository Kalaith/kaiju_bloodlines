extends "res://tools/capture_game.gd"
## Two identical public families. The sealed egg differs, as does which side
## supplied a hidden back gene. Even the best scanner cannot inspect the egg.
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Body = preload("res://scripts/presentation/kaiju/kaiju_view.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var machines: Array[String] = []
	for tier: String in ["", "scanner", "scanner2", "scanner3"]:
		if tier != "":
			machines.append(tier)
		var plain: Dictionary = await _observe(main, machines, false)
		var secret: Dictionary = await _observe(main, machines, true)
		for surface: String in plain:
			if plain[surface] != secret[surface] or "Plated wings" in str(secret[surface]):
				push_error("Disclosure on %s with %s" % [surface, tier])
				failed = true
		print("Compared ", plain.keys(), " with ", machines)


func _observe(main: Node, machines: Array[String], secret: bool) -> Dictionary:
	var run: RefCounted = Run.new_game(12)
	run.machines.assign(machines)
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	a.growth = 1.0
	b.growth = 1.0
	a.genome.slots.back = ["wings", "wings"]
	b.genome.slots.back = ["plates", "plates"]
	var born: RefCounted = Genome.breed(a.genome, b.genome, 1.0, 1.0, run.rng)
	born.slots.back = ["wings", "wings"]
	born.hidden_origins.back = "A hidden" if secret else "B hidden"
	var child: RefCounted = Kaiju.make(born, 0.0)
	child.parents.assign([a.id, b.id])
	run._join(child)
	var egg: Dictionary = born.snapshot()
	egg.slots.back[1] = "plates" if secret else "wings"
	egg.origins.back = "A"
	egg.hidden_origins.back = "B"
	run.eggs.append({"genome": egg, "parents": [a.id, b.id], "days": 1})
	run._tell("news_grown", {"name": a.genome.name}, a.id)
	main._play(run)
	await frames(4)
	play = main.screens.current
	var observed: Dictionary = {}
	observed.body = hash(Body.sculpt(child, Body.QUICK).hard)
	observed.briefing = _visible(play._heading)
	await tap_control(play._heading._events, 1, 3)
	observed.events = _visible(play.get_child(-1))
	await press_key(KEY_ESCAPE, 1, 3)
	play.open_card(child.id)
	play.refresh()
	await frames(3)
	observed.card = _visible(play.card)
	await press("genes")
	if play.card.page != "genes" or observed.card.is_empty():
		push_error("Missing card or genes")
		failed = true
	observed.genes = _visible(play.card)
	play.close_card()
	play.open_card(a.id)
	play._on_mate(b)
	await frames(4)
	observed.pair = _visible(play.card)
	await tap_control(play._heading._why, 1, 3)
	observed.pip = _visible(play.get_child(-1))
	await press_key(KEY_ESCAPE, 1, 3)
	main.open_book(child.id)
	await frames(3)
	play = main.screens.current
	observed.family = _visible(play)
	await press("compare")
	observed.compare = _visible(play)
	await press("firsts")
	observed.firsts = _visible(play)
	return observed


func _visible(node: Node) -> Array:
	var result: Array = []
	if node is Control and not node.is_visible_in_tree():
		return result
	if node is Label or node is Button or node is RichTextLabel:
		result.append(node.text)
	if node is Button:
		result.append(node.disabled)
	if node is Control and node.tooltip_text != "":
		result.append(node.tooltip_text)
	for child: Node in node.get_children():
		result.append_array(_visible(child))
	return result
