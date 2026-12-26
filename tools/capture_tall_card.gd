extends "res://tools/capture_game.gd"
## Late-game residents at opposite training grounds with every scanner.
const Parts = preload("res://scripts/rules/parts.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Realm = preload("res://scripts/rules/realm.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	run.machines.assign(["press", "scales", "meter", "scanner", "scanner2", "scanner3"])
	for slot: String in Parts.data():
		for part: String in Parts.data()[slot]:
			run.seen.append("part:%s:%s" % [slot, part])
	for job: String in ["power", "guard"]:
		var one: RefCounted = Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0).imagined("night_warden")
		one.job = job
		one.parents.assign([1, 2])
		one.life = {"raids_won": 12}
		one.genome.slots.species = ["phoenix", "none"]
		one.genome.slots.senses = ["antennae", "eye"]
		one.genome.slots.limbs = ["arms", "legs"]
		one.gifts.assign(Realm.data().gifts.keys())
		one.realm = one.gifts.size()
		one.wound = 36
		one.fatigue = 99
		one.insight = 52
		one.known.assign(Genes.STATS)
		one.blend.clear()
		for element: String in Genes.data().elements:
			run.essence[element] = 11
			one.genome.resist[element] = 0.12
			one.blend[element] = 1.0 / Genes.data().elements.size()
		run._join(one)
	main._play(run)
	await frames(4)
	play = main.screens.current
	await sculpted("", 0.6)
	for id: int in [3, 4]:
		await choose(id)
		for page: String in ["about", "genes", "essence"]:
			if page != "about":
				await press(page)
			await frames(8)
			var side: String = "left" if id == 3 else "right"
			var rect: Rect2 = play.card.get_global_rect()
			var footer: Button = play.buttons["leave" if page == "about" else page]
			var details: ScrollContainer = play.card._details
			if not Rect2(0, 0, 1920, 980).encloses(rect) or not rect.encloses(footer.get_global_rect()) or rect.has_point(play.stage.label_point(id)):
				push_error("Card covers its owner or clips actions on " + page + str(rect))
				failed = true
			var before: Vector2 = footer.global_position
			if details.get_v_scroll_bar().visible:
				if id == 3:
					await press_key(KEY_PAGEDOWN, 1, 4)
				else:
					var at: Vector2 = details.get_global_rect().get_center()
					InputFeed.send(InputFeed.mouse_motion(at))
					await InputFeed.click(self, at, 1, 4, MOUSE_BUTTON_WHEEL_DOWN)
				if details.scroll_vertical <= 0 or footer.global_position != before:
					push_error("Could not scroll details independently on " + page)
					failed = true
				details.scroll_vertical = 0 if id == 3 else int(details.get_v_scroll_bar().max_value)
				await frames(4)
			await shot("tall_" + side + "_" + page)
			if page != "about":
				await press(page)
				await frames(4)
		await press("card")
		if play.card.visible:
			failed = true
