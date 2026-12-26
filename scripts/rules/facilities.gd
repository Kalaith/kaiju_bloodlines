extends RefCounted
## A place is reserved even when its occupant takes a one-day city job.
const Machines = preload("res://scripts/rules/machines.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Life = preload("res://scripts/rules/life.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Attune = preload("res://scripts/rules/attune.gd")


static func block(run: RefCounted, kaiju: RefCounted, place: String) -> String:
	if place not in run.machines:
		return "facility_locked"
	if place == "academy" and not kaiju.is_adult():
		return "academy_young"
	var taken: int = 0
	for other: RefCounted in run.roster:
		if other != kaiju and other.job == place:
			taken += 1
	return "ground_full" if taken >= int(Machines.one(place).places) else ""


static func can_teach(mentor: RefCounted, pupil: RefCounted) -> bool:
	return mentor != pupil and mentor.is_adult() and pupil.age < mentor.age and not pupil.has_peaked()


static func has_teacher(run: RefCounted, pupil: RefCounted) -> bool:
	if "academy" not in run.machines:
		return false
	for mentor: RefCounted in run.roster:
		if mentor.job == "academy" and mentor.id not in run.party and can_teach(mentor, pupil):
			return true
	return false


## Count before anyone tires or reaches their peak. Roster order cannot change the lesson.
static func students(run: RefCounted, mentor: RefCounted) -> int:
	var count: int = 0
	for pupil: RefCounted in run.roster:
		if pupil.job in Genes.STATS and pupil.id not in run.party and not run.too_tired(pupil, pupil.job) and can_teach(mentor, pupil):
			count += 1
	return count


static func prepare_lessons(run: RefCounted, together: Array) -> void:
	for i in range(run.roster.size()):
		var mentor: RefCounted = run.roster[i]
		if mentor.job == "academy":
			together[i].students = students(run, mentor)


static func spend(run: RefCounted, kaiju: RefCounted, plan: Dictionary) -> void:
	var place: String = kaiju.job
	var spec: Dictionary = Machines.one(place)
	var result: String = place
	var element: String = active_element(run, place)
	if place == "treatment":
		if element == "":
			result = "needs_dose"
		elif too_hurt(kaiju, element):
			result = "too_hurt"
		elif Attune.harm(kaiju, element) > 0.0:
			result = "clash"
	elif place == "academy" and plan.students == 0:
		result = "no_students"
	else:
		if place == "spa":
			kaiju.fatigue = maxi(0, kaiju.fatigue - run.rest_worth(kaiju) - int(spec.recovery))
			kaiju.wound = maxf(0.0, kaiju.wound - float(spec.heal))
		kaiju.learn(float(spec.insight))
	if element != "" and result != "too_hurt":
		Life.count(kaiju, Life.FED)
		if place == "treatment":
			run._expose(kaiju, element, float(spec.dose))
		else:
			Attune.expose(kaiju, element, float(spec.dose), true)
	run._tell("news_facility", {"result": result, "element": element}, kaiju.id)


static func occupants(run: RefCounted, place: String) -> Array[RefCounted]:
	var here: Array[RefCounted] = []
	if place in Machines.FACILITIES and place in run.machines:
		for one: RefCounted in run.roster:
			if one.job == place and one.id not in run.party:
				here.append(one)
	return here


static func active_element(run: RefCounted, place: String) -> String:
	return run.infusions.get(place, {}).get("element", "")


static func too_hurt(kaiju: RefCounted, element: String) -> bool:
	return kaiju.wound >= Balance.number("essence.too_hurt") and Attune.harm(kaiju, element) > 0.0


## A dose belongs to the facility even when nobody is here.
static func infuse(run: RefCounted, place: String, element: String) -> bool:
	if place not in Machines.FACILITIES or place not in run.machines or place in run.infusions:
		return false
	if element not in Genes.data().elements or run.essence.get(element, 0) < 1:
		return false
	run.essence[element] -= 1
	run.infusions[place] = {"element": element, "days": int(Machines.data().infusion_days)}
	return true


## Tick after all guests have had the same day's dose, once per room.
static func finish_day(run: RefCounted) -> void:
	for place: String in run.infusions.keys():
		var bath: Dictionary = run.infusions[place]
		bath.days -= 1
		if bath.days <= 0:
			run.infusions.erase(place)
