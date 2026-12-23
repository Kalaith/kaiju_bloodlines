extends "res://tools/capture.gd"
## Every compound of two elements on one kaiju, a few at a time.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_compounds.gd
const Genes = preload("res://scripts/rules/genes.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.show_lab(Lab.new_game(42))
	await frames(2)
	play = main.screens.current
	var all: Array = Genes.data().compounds.keys()
	for page in range(3):
		play._envision("elements", all.slice(page * 7, page * 7 + 7).map(func(id: String) -> RefCounted:
			var one: RefCounted = main.lab.current.from_snapshot(main.lab.current.snapshot())
			one.turned = id
			return one))
		await sculpted("compounds_%d" % (page + 1), 0.2)
