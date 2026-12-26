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
		if other != kaiju and other.workplace() == place:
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
	var place: String = kaiju.workplace()
	var spec: Dictionary = Machines.one(place)
	var result: String = place
	var element: String = ""
	if kaiju.job == "treatment":
		result = "needs_dose"
	elif place == "treatment":
		element = kaiju.job.get_slice(":", 1)
		Attune.treat(kaiju, element, float(spec.pull))
	elif place == "academy" and plan.students == 0:
		result = "no_students"
	else:
		if place == "spa":
			kaiju.fatigue = maxi(0, kaiju.fatigue - run.rest_worth(kaiju) - int(spec.recovery))
			kaiju.wound = maxf(0.0, kaiju.wound - float(spec.heal))
		kaiju.learn(float(spec.insight))
	run._tell("news_facility", {"result": result, "element": element}, kaiju.id)


static func occupants(run: RefCounted, place: String) -> Array[RefCounted]:
	var here: Array[RefCounted] = []
	if place in Machines.FACILITIES and place in run.machines:
		for one: RefCounted in run.roster:
			if one.workplace() == place and one.id not in run.party:
				here.append(one)
	return here


static func can_infuse(run: RefCounted, place: String, element: String) -> bool:
	if element not in Genes.data().elements or run.essence.get(element, 0) < 1:
		return false
	var here: Array[RefCounted] = occupants(run, place)
	if here.is_empty():
		return false
	if place == "treatment" and Attune.harm(here[0], element) > 0.0:
		return here[0].wound < Balance.number("essence.too_hurt")
	return true


## One dose shared by the whole room. Only the concentrated treatment can wound
## or harden a kaiju. Its chosen element lasts until reassignment.
static func infuse(run: RefCounted, place: String, element: String) -> bool:
	if not can_infuse(run, place, element):
		return false
	run.essence[element] -= 1
	var dose: float = Machines.one(place).dose
	for one: RefCounted in occupants(run, place):
		Life.count(one, Life.FED)
		if place == "treatment":
			one.job = "treatment:" + element
			run._expose(one, element, dose)
		else:
			Attune.expose(one, element, dose, true)
	return true
