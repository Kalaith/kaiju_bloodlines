extends "res://tools/capture_game.gd"
## Buy all four facilities, put a student and mentor to work and share one dose.
const Machines = preload("res://scripts/rules/machines.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(12)
	run.funds = 400
	for slot in range(3):
		run.buy_baby(slot)
	run.sold.clear()
	run.day += 1
	run.buy_baby(0)
	run.day = 5
	run.raid_day = 16
	run.essence = {"poison": 4, "fire": 3, "water": 2}
	for one: RefCounted in run.roster:
		one.growth = 1.0
		one.age = 12
	run.roster[-1].age = 1
	run.roster[-1].growth = 0.35
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("", 0.7)
	await press("machines")
	await press("machines_page_facilities")
	await seconds(0.3)
	await shot("facilities_lab")
	for id: String in Machines.FACILITIES:
		await press("buy_" + id)
	await shot("facilities_mixers")
	await press("buy_spa_mixer")
	await press("machines_close")
	await seconds(1.3)
	await click(play._labels.signs.spa.get_global_rect().get_center(), 1, 4)
	await press("infuse_poison")
	await press("machines_close")
	await seconds(0.5)
	await shot("facilities_poison_spa")
	await drag_to(1, "spa")
	await drag_to(2, "spa")
	await drag_to(3, "garden")
	await drag_to(4, "academy")
	await seconds(1.5)
	await drag_to(6, "power")
	await seconds(1.5)
	await drag_to(5, "treatment")
	await press("infuse_water")
	await press("machines_close")
	await seconds(3.2)
	await shot("facilities_paddock")
	await click(play._labels.signs.spa.get_global_rect().get_center(), 1, 4)
	await seconds(0.3)
	await shot("facilities_infusion")
	if not play.buttons.has("mix_water") or not play.buttons.mix_water.text.contains("Acid"):
		push_error("Missing Acid recipe")
		failed = true
	await press("mix_water")
	await seconds(0.4)
	await shot("facilities_acid_spa")
	if run.infusions.spa.element != "acid" or play.buttons.has("mix_fire") or not play.stage.grounds.spots.spa.material.get_shader_parameter("mixed_bath"):
		push_error("The Spa did not stop at Acid")
		failed = true
	await press("machines_close")
	if run.essence.poison != 3 or run.essence.water != 0 or run.roster.map(func(one: RefCounted) -> String: return one.job) != ["spa", "spa", "garden", "academy", "treatment", "power"]:
		push_error("Facility assignments or dose failed " + str(run.snapshot().roster.map(func(one: Dictionary) -> String: return one.job)))
		failed = true
	await press("next")
	await seconds(0.6)
	await shot("facilities_morning")
	if run.find(4).insight <= 0.0 or run.find(6).training() <= 0.0:
		push_error("Lesson was missed")
		failed = true
	await press("next")
	await seconds(0.5)
	await shot("facilities_last_day")
	await press("next")
	await seconds(0.5)
	if not run.infusions.is_empty() or play.stage.grounds.spots.spa.colour != play.stage.grounds.SURFACES.spa or play.stage.grounds.spots.spa.material.get_shader_parameter("mixed_bath"):
		push_error("Facility tint survived its final day")
		failed = true
	await shot("facilities_expired")
