extends "res://tools/capture_change.gd"
## G5a. Compare the same body with an ordinary sail and a crested sail.
const Portraits = preload("res://scripts/presentation/kaiju/portraits.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var backdrop := ColorRect.new()
	backdrop.color = Color("192337")
	main.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var run: RefCounted = Run.new_game(12)
	var a: RefCounted = run.roster[0].genome
	var b: RefCounted = run.roster[1].genome
	a.slots.back = ["sail", "sail"]
	b.slots.back = ["spikes", "spikes"]
	var born: RefCounted = Genome.breed(a, b, 1.0, 1.0, run.rng)
	while born.variation("back").is_empty():
		born = Genome.breed(a, b, 1.0, 1.0, run.rng)
	for variant in [true, false]:
		var row: Array = []
		for i in range(2):
			var child: RefCounted = Kaiju.make(Genome.from_snapshot(born.snapshot()), 1.0)
			if not variant:
				child.genome.slots.back = ["sail", "sail"]
			var rect := TextureRect.new()
			rect.position = Vector2(960 * i, 0)
			rect.size = Vector2(960, 1080)
			backdrop.add_child(rect)
			var portrait := Portraits.new()
			rect.add_child(portrait)
			portrait.exhibit(child, rect)
			row.append(portrait)
		for portrait: Node in row:
			if portrait._view.plan == null:
				await portrait._view.sculpted
		Portraits.arrange(row, 1.65)
		await seconds(2.0)
		await shot("g5a_crest" if variant else "g5a_ordinary")
		for portrait: Node in row:
			portrait.get_parent().queue_free()
		await frames(3)
