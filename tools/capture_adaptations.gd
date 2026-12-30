extends "res://tools/capture_variations.gd"
## What a way of living makes of a body, beside the same body without it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_adaptations.gd
const Growth = preload("res://scripts/rules/growth.gd")
const ANGLES: Dictionary = {"tail": 2.5, "horns": 0.5, "pattern": 0.9}


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var backdrop := ColorRect.new()
	backdrop.color = Color("192337")
	main.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for row: Dictionary in Growth.data().adaptations:
		var plain: RefCounted = Kaiju.make(Run.new_game(12).roster[0].genome, 1.0)
		plain.genome.slots.head = ["saurian", "saurian"]
		if row.has("from"):
			plain.genome.slots[row.slot] = [row.from, row.from]
		var adapted: RefCounted = Kaiju.from_snapshot(plain.snapshot())
		Growth.add(adapted, {"slot": row.slot, "part": row.part})
		await _picture(backdrop, [plain, adapted], ANGLES[row.slot], "adapted_" + row.part)
