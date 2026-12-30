extends "res://tools/capture_change.gd"
## Every variation only breeding gives, beside the same body without it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_variations.gd [-GameArgs '--only=forked_tail']
const Genes = preload("res://scripts/rules/genes.gd")
const Portraits = preload("res://scripts/presentation/kaiju/portraits.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var backdrop := ColorRect.new()
	backdrop.color = Color("192337")
	main.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var only: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	for row: Dictionary in Genes.data().variations:
		if only != "" and row.id not in only.split(","):
			continue
		var born: RefCounted = _born([row])
		await _picture(backdrop, [_grown(born, row, false), _grown(born, row, true)], row.angle, "variation_" + row.id)
	if only == "" or "two" in only:
		var both: RefCounted = _born([Genes.data().variations[2], Genes.data().variations[3]])
		await _picture(backdrop, [Kaiju.make(both, 0.0), Kaiju.make(both, 1.0)], 2.2, "variation_two")


## A child with these variations, from two pure parents.
func _born(rows: Array) -> RefCounted:
	var run: RefCounted = Run.new_game(12)
	var a: RefCounted = run.roster[0].genome
	var b: RefCounted = run.roster[1].genome
	for row: Dictionary in rows:
		a.slots[row.slot] = [row.shown, row.shown]
		b.slots[row.slot] = [row.hidden, row.hidden]
	for attempt in range(1000):
		var born: RefCounted = Genome.breed(a, b, 1.0, 1.0, run.rng)
		if rows.all(func(row: Dictionary) -> bool: return not born.variation(row.slot).is_empty()):
			return born
	return null


func _grown(born: RefCounted, row: Dictionary, varied: bool) -> RefCounted:
	var one: RefCounted = Kaiju.make(Genome.from_snapshot(born.snapshot()), 1.0)
	if not varied:
		one.genome.slots[row.slot] = [row.shown, row.shown]
	return one


func _picture(backdrop: Control, kaiju: Array, angle: float, called: String) -> void:
	var row: Array = []
	for i in range(kaiju.size()):
		var rect := TextureRect.new()
		rect.position = Vector2(960 * i, 0)
		rect.size = Vector2(960, 1080)
		backdrop.add_child(rect)
		var portrait := Portraits.new()
		rect.add_child(portrait)
		portrait.exhibit(kaiju[i], rect)
		row.append(portrait)
	for portrait: Node in row:
		if portrait._view.plan == null:
			await portrait._view.sculpted
	Portraits.arrange(row, angle)
	await seconds(1.0)
	await shot(called)
	for portrait: Node in row:
		portrait.get_parent().queue_free()
	await frames(3)
