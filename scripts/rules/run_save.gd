extends RefCounted
## A game as plain data for the save file, back again, and what is wrong with a
## damaged one. Anything new in run.gd belongs in all three.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Det = preload("res://addons/hatchery/core/det.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Champions = preload("res://scripts/rules/champions.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const CityHall = preload("res://scripts/rules/city_hall.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const WildEggs = preload("res://scripts/rules/wild_eggs.gd")
const Notes = preload("res://scripts/rules/notes.gd")
const Favourites = preload("res://scripts/rules/favourites.gd")
const Variations = preload("res://scripts/rules/variations.gd")


static func snapshot(run: RefCounted) -> Dictionary:
	return {"first_hatch": run.first_hatch.duplicate(true), "other_hatches": run.other_hatches.duplicate(true),
		"favourites": run.favourites.duplicate(true), "letters": run.letters.duplicate(true), "guest": run.guest, "notes": run.notes.duplicate(), "found_eggs": run.found_eggs.duplicate(true), "branch": run.branch.duplicate(),
		"infusions": run.infusions.duplicate(true),
		"day": run.day, "selected": run.selected, "next_id": run.next_id, "essence": run.essence.duplicate(), "funds": run.funds, "confidence": run.confidence, "machines": run.machines.duplicate(), "works": run.works.duplicate(), "seen": run.seen.duplicate(),
		"roster": run.roster.map(func(kaiju: RefCounted) -> Dictionary: return kaiju.snapshot()),
		"eggs": run.eggs.duplicate(true), "party": run.party.duplicate(), "district": run.district,
		"sold": run.sold.duplicate(), "damaged": run.damaged, "rank": run.rank, "champions": run.champions.duplicate(), "rng": Det.save_state(run.rng),
		"seed": run.seed_value, "bloodline": run.bloodline, "firsts": run.firsts.duplicate(), "gone": run.gone.duplicate(true), "raid_day": run.raid_day, "raid_rank": run.raid_rank, "raid_exile": run.raid_exile, "guard_order": run.guard_order.duplicate(),
		"boss_log": run.boss_log.duplicate(true), "rematch": run.rematch, "saved_on": run.saved_on, "cheered": run.cheered,
		"meadow": run.meadow.map(func(one: Dictionary) -> Dictionary: return {"kaiju": one.kaiju.snapshot(), "eggs": one.eggs, "rest": one.rest}),
		"wilds": run.wilds.map(func(one: Dictionary) -> Dictionary: return {"kaiju": one.kaiju.snapshot(), "region": one.region, "back": one.back, "risk": one.risk}),
		"exiles": run.exiles.map(func(one: Dictionary) -> Dictionary: return {"kaiju": one.kaiju.snapshot(), "back": one.back})}


static func from_snapshot(data: Dictionary) -> RefCounted:
	var run: RefCounted = load("res://scripts/rules/run.gd").new()
	run.loaded_today = true
	run.first_hatch = data.first_hatch.duplicate(true)
	run.other_hatches = data.other_hatches.duplicate(true)
	run.favourites = Favourites.restore(data.favourites)
	run.letters = data.letters.duplicate(true)
	for letter: Dictionary in run.letters:
		for key: String in ["id", "other", "day"]:
			letter[key] = int(letter[key])
	run.guest = int(data.guest)
	run.notes = data.notes.duplicate()
	run.found_eggs = WildEggs.restore_eggs(data.found_eggs)
	run.branch = WildEggs.restore_branch(data.branch)
	run.day = int(data.day)
	run.selected = int(data.selected)
	run.next_id = int(data.next_id)
	run.funds = int(data.funds)
	run.confidence = int(data.confidence)
	run.machines.assign(data.machines)
	run.infusions = data.infusions.duplicate(true)
	for id: String in data.works:
		run.works[id] = int(data.works[id])
	run.seen.assign(data.seen)
	for element: String in data.essence:
		run.essence[element] = int(data.essence[element])
	for one: Dictionary in data.roster:
		run.roster.append(Kaiju.from_snapshot(one))
	for egg: Dictionary in data.eggs:
		run.eggs.append({"genome": egg.genome.duplicate(true), "days": int(egg.days),
			"parents": egg.parents.map(func(id: Variant) -> int: return int(id))})
		if egg.has("kin"):
			run.eggs[-1].merge({"kin": WildEggs.whole(egg.kin), "found": egg.found})
	run.damaged = data.damaged
	for slot: Variant in data.sold:
		run.sold.append(int(slot))
	run.rank = int(data.get("rank", 0))
	run.champions.assign(data.champions)
	for id: Variant in data.party:
		run.party.append(int(id))
	run.district = int(data.district)
	run.seed_value = int(data.seed)
	run.bloodline = float(data.bloodline)
	run.firsts.assign(data.firsts)
	for one: Dictionary in data.gone:
		run.gone.append({"id": int(one.id), "name": one.name, "how": one.how, "day": int(one.day), "kaiju": Kaiju.from_snapshot(one.kaiju).snapshot()})
	for one: Dictionary in data.meadow:
		run.meadow.append({"kaiju": Kaiju.from_snapshot(one.kaiju), "eggs": int(one.eggs), "rest": int(one.rest)})
	for one: Dictionary in data.wilds:
		run.wilds.append({"kaiju": Kaiju.from_snapshot(one.kaiju), "region": one.region, "back": int(one.back), "risk": float(one.risk)})
	for one: Dictionary in data.exiles:
		run.exiles.append({"kaiju": Kaiju.from_snapshot(one.kaiju), "back": int(one.back)})
	run.raid_day = int(data.raid_day)
	run.raid_rank = int(data.raid_rank)
	run.raid_exile = int(data.raid_exile)
	for row: Dictionary in data.boss_log:
		run.boss_log.append({"id": row.id, "day": int(row.day), "won": row.won})
	run.rematch = int(data.rematch)
	run.saved_on = int(data.saved_on)
	run.cheered = data.cheered
	for id: Variant in data.guard_order:
		run.guard_order.append(int(id))
	Det.load_state(run.rng, data.rng)
	return run


static func problems(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key: String in ["day", "selected", "next_id", "seed", "bloodline", "raid_day", "raid_rank", "raid_exile", "funds", "rematch", "saved_on", "guest"]:
		if not Genome._number(data.get(key)):
			errors.append("save: %s is damaged" % key)
	if not Genome._number(data.get("rank", 0)) or data.get("rank", 0) < 0:
		errors.append("save: rank is damaged")
	elif data.has("funds") and Genome._number(data.funds) and data.funds < 0:
		errors.append("save: funds is damaged")
	if not data.get("roster") is Array or data.roster.is_empty() or not data.get("eggs") is Array or not data.get("essence") is Dictionary:
		errors.append("save: the roster, eggs or essence is damaged")
	if not data.get("rng") is Dictionary or not Det.load_state(RandomNumberGenerator.new(), data.rng):
		errors.append("save: rng must be a saved generator state")
	if not CityHall.is_valid(data.get("confidence")):
		errors.append("save: City Confidence is damaged")
	if not errors.is_empty():
		return errors
	if not _valid_hatch(data.get("first_hatch"), int(data.day)):
		errors.append("save: first hatch is damaged")
		return errors
	if not data.get("other_hatches") is Dictionary:
		errors.append("save: other hatches are damaged")
	else:
		for id: String in data.other_hatches:
			var record: Variant = data.other_hatches[id]
			if not _valid_hatch(record, int(data.day)) or record.is_empty() or data.first_hatch.is_empty() \
					or record.id != id:
				errors.append("save: another hatch is damaged")
			elif data.first_hatch.id == id:
				errors.append("save: duplicate hatch variation")
	var ids: Array[int] = []
	for one: Variant in data.roster:
		var found: Array[String] = Kaiju.problems(one)
		errors.append_array(found)
		if found.is_empty():
			ids.append(int(one.id))
	if int(data.selected) not in ids:
		errors.append("save: the selected kaiju is missing")
	if not data.get("party") is Array or data.party.size() > int(Rampage.data().team_size) \
			or not data.party.all(func(id: Variant) -> bool: return Genome._number(id) and int(id) in ids):
		errors.append("save: the party is damaged")
	if int(data.guest) != 0 and (int(data.guest) not in ids or (data.get("party") is Array and data.party.any(func(id: Variant) -> bool: return Genome._number(id) and int(id) == int(data.guest)))):
		errors.append("save: the festival guest is damaged")
	if not WildEggs.is_sound(data.get("found_eggs"), data.get("branch"), Genome.problems):
		errors.append("save: what came from the wilds is damaged")
	if not Notes.is_sound(data.get("notes")):
		errors.append("save: the notes are damaged")
	if not Favourites.is_sound(data.get("favourites"), data.get("letters")):
		errors.append("save: the local favourites are damaged")
	if not Genome._number(data.get("district")) or int(data.district) < 0 or int(data.district) >= int(Rampage.data().offers) + int(CityHall.has_premium(int(data.confidence))):
		errors.append("save: the district is damaged")
	for egg: Variant in data.eggs:
		if not egg is Dictionary or not Genome._number(egg.get("days")) or not egg.get("parents") is Array \
				or not egg.parents.all(Genome._number) or not WildEggs.is_kin(egg.get("kin", []), egg.get("found", "")):
			errors.append("save: an egg is damaged")
		else:
			errors.append_array(Genome.problems(egg.get("genome")))
	if not data.get("machines") is Array or not data.machines.all(func(one: Variant) -> bool: return Machines.data().machines.has(one)):
		errors.append("save: the machines are damaged")
	elif not _valid_works(data.get("works"), data.machines):
		errors.append("save: the works are damaged")
	elif errors.is_empty():
		for id: String in data.machines:
			if Machines.one(id).has("mixes") and Machines.one(id).mixes not in data.machines:
				errors.append("save: mixer without a facility")
		if not _valid_infusions(data.get("infusions"), data.machines, data.works):
			errors.append("save: the facility infusions are damaged")
		var used: Dictionary = {}
		for one: Dictionary in data.roster:
			var place: String = one.job
			if place in Machines.FACILITIES:
				used[place] = used.get(place, 0) + 1
				if place not in data.machines or used[place] > Machines.facility_value(data.works, place, "places"):
					errors.append("save: unavailable facility")
	if not data.get("seen") is Array or not data.seen.all(Knowledge.is_seen):
		errors.append("save: the forms seen are damaged")
	if not data.get("champions") is Array or not data.champions.all(Champions.exists):
		errors.append("save: the named rivals are damaged")
	if not data.get("firsts") is Array or not data.firsts.all(func(one: Variant) -> bool: return one is String):
		errors.append("save: the firsts are damaged")
	if not data.get("gone") is Array or not data.gone.all(func(one: Variant) -> bool:
			return one is Dictionary and Genome._number(one.get("id")) and Genome._number(one.get("day")) and one.get("name") is String and one.get("how") is String and Kaiju.problems(one.get("kaiju")).is_empty()):
		errors.append("save: those who left are damaged")
	if not data.get("meadow") is Array or not data.meadow.all(func(one: Variant) -> bool:
			return one is Dictionary and Genome._number(one.get("eggs")) and Genome._number(one.get("rest")) and Kaiju.problems(one.get("kaiju")).is_empty()):
		errors.append("save: the meadow is damaged")
	if not data.get("wilds") is Array or not data.wilds.all(func(one: Variant) -> bool:
			return one is Dictionary and Genome._number(one.get("back")) and Genome._number(one.get("risk")) and WildEggs.Populations.regions().has(one.get("region")) and Kaiju.problems(one.get("kaiju")).is_empty()):
		errors.append("save: those in the wilds are damaged")
	if not data.get("guard_order") is Array or not data.guard_order.all(Genome._number):
		errors.append("save: the order of the guards is damaged")
	if not Boss.is_sound(data.get("boss_log")) or not data.get("cheered") is bool:
		errors.append("save: the boss nights are damaged")
	if not data.get("exiles") is Array:
		errors.append("save: the exiles are damaged")
	else:
		for one: Variant in data.exiles:
			if not one is Dictionary or not Genome._number(one.get("back")):
				errors.append("save: an exile is damaged")
			else:
				errors.append_array(Kaiju.problems(one.get("kaiju")))
	if not data.get("damaged") is String or (data.damaged != "" and not Rampage.data().districts.has(data.damaged)):
		errors.append("save: unknown damaged district")
	if not data.get("sold") is Array:
		errors.append("save: missing store purchases")
	else:
		var slots: Array[int] = []
		for slot: Variant in data.sold:
			if not Genome._number(slot) or slot < 0 or slot >= Balance.integer("store.count") or int(slot) != slot or int(slot) in slots:
				errors.append("save: invalid store purchase")
				break
			slots.append(int(slot))
	for element: Variant in data.essence:
		if not Genes.data().elements.has(element) or not Genome._number(data.essence[element]):
			errors.append("save: the essence is damaged")
	return errors


static func _valid_works(levels: Variant, owned: Array) -> bool:
	if not levels is Dictionary:
		return false
	for key: Variant in levels:
		var step: Variant = levels[key]
		if not key is String or not Genome._number(step) or step < 0 or step != int(step):
			return false
		if key in Machines.works():
			continue
		var place: String = key.get_slice(":", 0)
		var kind: String = key.get_slice(":", 1)
		if key.count(":") != 1 or place not in Machines.FACILITIES or place not in owned:
			return false
		var prices: Array = Machines.data().facility_upgrades.get(kind, [])
		if step < 1 or step > prices.size():
			return false
	return true


static func _valid_infusions(active: Variant, owned: Array, levels: Dictionary) -> bool:
	if not active is Dictionary:
		return false
	for id: Variant in active:
		if id not in Machines.FACILITIES or id not in owned:
			return false
		var bath: Variant = active[id]
		if not bath is Dictionary or not bath.get("element") is String or not Genes.has_element(bath.element):
			return false
		if bath.element in Genes.data().compounds and Machines.mixer(id) not in owned:
			return false
		if not Genome._number(bath.get("days")) or bath.days < 1 or bath.days > Machines.facility_value(levels, id, "days") or bath.days != int(bath.days):
			return false
	return true


static func _valid_hatch(record: Variant, day: int) -> bool:
	if not record is Dictionary:
		return false
	if record.is_empty():
		return true
	if not Genome._number(record.get("day")) or record.day < 1 or record.day > day \
			or not record.get("parents") is Array or record.parents.size() != 2 \
			or not record.parents.all(func(value: Variant) -> bool: return value is String) \
			or not Kaiju.problems(record.get("child")).is_empty():
		return false
	var baby: RefCounted = Kaiju.from_snapshot(record.child)
	return baby.age == 0 and baby.growth == 0 and Variations.is_first_of(baby, record.get("id"))
