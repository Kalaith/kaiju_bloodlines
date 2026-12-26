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
	for guest: int in [1, 5, 4, 1]:
		await click(body_point(guest), 1, 4)
		await seconds(1.0)
		if run.selected != guest or not play.card.visible or play.card.get_global_rect().has_point(body_point(guest)):
			push_error("Cannot inspect facility guest %d" % guest)
			failed = true
	await shot("facilities_card")
	await press_key(KEY_ESCAPE, 1, 3)
	await seconds(1.3)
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
	await _upgrade_spa(run)


func _upgrade_spa(run: RefCounted) -> void:
	run.funds = 500
	run.essence.water = 2
	play.refresh()
	await frames(4)
	await press("machines")
	await press("machines_page_facilities")
	await press("visit_spa")
	await press("infuse_poison")
	await press("mix_water")
	await press("machines_page_facilities")
	await press("upgrade_spa_places")
	await press("upgrade_spa_days")
	await shot("facilities_upgrades")
	await press("upgrade_spa_places")
	await press("upgrade_spa_days")
	await frames(5)
	if run.infusions.spa.days != 5 or run.infusions.spa.element != "acid" or run.funds != 185:
		push_error("Active Acid Spa failed to upgrade")
		failed = true
	if play.buttons.has("upgrade_spa_places") or play.buttons.has("upgrade_spa_days"):
		push_error("An upgrade remained available at maximum")
		failed = true
	await shot("facilities_max")
	await press("machines_close")
	await drag_to(3, "spa")
	await seconds(1.0)
	await drag_to(4, "spa")
	await seconds(3.6)
	await click(play._labels.signs.spa.get_global_rect().get_center(), 1, 4)
	await seconds(0.3)
	if Run.Facilities.occupants(run, "spa").size() != 4 or not play.machines.visible:
		push_error("Upgraded spa did not take four guests")
		failed = true
	await shot("facilities_full_spa")
	run.machines.append("meter")
	run.infusions.clear()
	for element: String in Run.Genes.data().elements:
		run.essence[element] = 4
	play.refresh()
	await frames(6)
	var panel: Rect2 = play.machines.get_global_rect()
	if not Rect2(0, 0, 1920, 980).encloses(panel) or not panel.encloses(play.buttons.machines_close.get_global_rect()):
		push_error("Full facility menu overflowed " + str(panel))
		failed = true
	await shot("facilities_full_menu")
