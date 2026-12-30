extends "res://tools/capture_change.gd"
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
	a.slots.back = ["wings", "wings"]
	b.slots.back = ["plates", "plates"]
	var born: RefCounted = Genome.breed(a, b, 1.0, 1.0, run.rng)
	while born.variation("back").is_empty():
		born = Genome.breed(a, b, 1.0, 1.0, run.rng)
	for age in range(2):
		var row: Array = []
		for i in range(4):
			var child: RefCounted = Kaiju.make(Genome.from_snapshot(born.snapshot()), float(age))
			if i % 2 == 0:
				child.genome.slots.back[1] = "wings"
			if age == 1:
				child.forms.assign(["ravager", "overlord"])
			var rect := TextureRect.new()
			rect.position = Vector2(480 * i, 540 * age)
			rect.size = Vector2(480, 540)
			backdrop.add_child(rect)
			var portrait := Portraits.new()
			rect.add_child(portrait)
			portrait.exhibit(child, rect)
			portrait._view.walking = i < 2
			portrait._view.mood = "asleep" if i >= 2 else ""
			row.append(portrait)
		for portrait: Node in row:
			if portrait._view.plan == null:
				await portrait._view.sculpted
		Portraits.arrange(row, 2.85)
	await seconds(2.0)
	await shot("wings")
