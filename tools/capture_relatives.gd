extends "res://tools/capture_book.gd"


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	var a: RefCounted = run.roster[0]
	var b: RefCounted = run.roster[1]
	a.growth = 1.0
	b.growth = 1.0
	b.forms.assign(["ravager", "overlord"])
	for i in range(13):
		var child: RefCounted = Kaiju.make(Genome.breed(a.heritage(), b.heritage(), 1.0, 1.0, run.rng), 0.0 if i == 0 else 1.0)
		child.parents.assign([a.id, b.id] if i % 2 == 0 else [b.id, a.id])
		run._join(child)
		if i > 1:
			Leaving._go(run, child, "retired")
	var baby: int = run.roster[2].id
	Leaving._go(run, a, "fallen")
	main._play(run)
	await frames(3)
	main.open_book(baby)
	await frames(3)
	play = main.screens.current
	await drawn()
	await shot("relatives_family")
	await press("compare")
	await press("pin_%d" % a.id)
	await press("pin_%d" % b.id)
	await press("book_right")
	await seconds(1.0)
	await shot("relatives_compare")
	await press("book_reset")
	await press_key(KEY_ESCAPE, 1, 3)
	if play.tab != "family" or play.centre != baby:
		push_error("Lost the selected family")
		failed = true
	await press("siblings")
	await press("pin_%d" % (baby + 1))
	await press("page_1")
	await press("pin_%d" % (baby + 10))
	await press("pin_%d" % (baby + 12))
	await press("scale")
	await seconds(1.0)
	await shot("relatives_siblings")
	if play._pins.size() != 4 or not play.buttons["pin_%d" % (baby + 11)].disabled:
		push_error("Lost pins between pages")
		failed = true
	await press("back")
