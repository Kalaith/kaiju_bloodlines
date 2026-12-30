extends RefCounted
## Eggs that come home from the wilds, and whose they are. A survivor may offer one,
## which waits in `run.found_eggs` ({genome, kin, region, by, day}) for that day only.
##
## `kaiju.kin` holds who really laid it: codes of the wild (see populations.gd) and
## perhaps an exile's id. The lab does not know it. All that ever shows is that close
## kin will not breed, without a reason, until the exile's line is proven: then
## `kin` becomes `parents`, as if it had been known all along.
##
## `run.branch` is the clutch one exile left: {exile, region, mate, day (it is laid),
## left}. It is laid while the exile lives and before it could come back, so nothing
## is ever born of a dead one. A newer exile takes over only while none was found.
## Rules code: no scene tree, no Time and no global randomness.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Populations = preload("res://scripts/rules/populations.gd")
const WILDS: String = "res://scripts/rules/wilds.gd"


static func rules() -> Dictionary:
	return load(WILDS).data().eggs


# --- found ---

## What one that just came home carries, by luck of its own.
static func look_for(run: RefCounted, kaiju: RefCounted, region: String) -> void:
	var rng: RandomNumberGenerator = Populations._luck([run.seed_value, "egg", kaiju.id, run.day])
	if rng.randf() >= float(rules().chance):
		return
	var egg: Dictionary = {}
	if run.branch.get("region", "") == region and run.branch.left > 0 and run.day >= run.branch.day and rng.randf() < float(rules().branch):
		egg = _of_the_branch(run)
	else:
		egg = Populations.egg(run.seed_value, region, rng)
	egg.merge({"region": region, "by": kaiju.id, "day": run.day + 1})
	run.found_eggs.append(egg)


## "" when there is a place for it, or the label key that says why not.
static func block(run: RefCounted) -> String:
	return "" if run.room() > 0 else "paddock_full"


static func take(run: RefCounted, egg: Dictionary) -> bool:
	if block(run) != "" or not run.found_eggs.has(egg):
		return false
	run.found_eggs.erase(egg)
	run.eggs.append({"genome": egg.genome, "parents": [], "kin": egg.kin, "found": egg.region, "days": Balance.integer("egg_days")})
	return true


static func leave(run: RefCounted, egg: Dictionary) -> void:
	run.found_eggs.erase(egg)


# --- the exile's branch ---

## Someone grown was sent away.
static func begin(run: RefCounted, exile: RefCounted) -> void:
	if not exile.is_adult() or run.branch.get("left", int(rules().clutch)) < int(rules().clutch):
		return
	var rng: RandomNumberGenerator = Populations._luck([run.seed_value, "branch", exile.id])
	var region: String = Populations.regions().keys()[rng.randi_range(0, Populations.regions().size() - 1)]
	run.branch = {"exile": exile.id, "region": region, "mate": rng.randi_range(0, int(Populations.regions()[region].founders) - 1), "day": run.day + int(rules().laid_after), "left": int(rules().clutch)}


static func _of_the_branch(run: RefCounted) -> Dictionary:
	var from: Dictionary = run.branch
	var exile: RefCounted = _as_it_left(run, from.exile)
	from.left -= 1
	var rng: RandomNumberGenerator = Populations._luck([run.seed_value, "clutch", from.exile, from.left])
	var child: RefCounted = Populations.hatchling(exile.heritage(), Populations.founder(run.seed_value, from.region, from.mate), rng)
	return {"genome": child.snapshot(), "kin": [from.exile, Populations.code(from.region, from.mate)]}


## From its page, whatever became of it since.
static func _as_it_left(run: RefCounted, id: int) -> RefCounted:
	for one: Dictionary in run.gone:
		if one.id == id:
			return run.roster[0].from_snapshot(one.kaiju)
	return null


## An exile beaten before its clutch was laid leaves none.
static func beaten(run: RefCounted, id: int) -> void:
	if run.branch.get("exile", 0) == id and run.day < run.branch.day:
		run.branch = {}


# --- who is related ---

## "" when these two are far enough apart to breed, or the label key that says how
## they are related. Sharing one parent is no bar, only sharing both.
static func kinship(a: RefCounted, b: RefCounted) -> String:
	var known: String = _relation(a, b, a.parents, b.parents)
	if known != "":
		return known
	# Who knows why.
	return "" if _relation(a, b, _truly(a), _truly(b)) == "" else "breed_unwilling"


static func _truly(kaiju: RefCounted) -> Array:
	return kaiju.parents if kaiju.kin.is_empty() else kaiju.kin


static func _relation(a: RefCounted, b: RefCounted, above_a: Array, above_b: Array) -> String:
	if a.id in above_b or b.id in above_a:
		return "breed_parent"
	# The wild have no known parents, which makes them nobody's siblings.
	if above_a.size() == 2 and above_b.size() == 2 and above_a.all(func(id: int) -> bool: return id in above_b):
		return "breed_siblings"
	return ""


# --- proof ---

## A line is proven once enough has been seen of one of it: parts it shares with the
## exile's page, and a gene it only carries, given away by its child or a scanner.
static func night(run: RefCounted) -> void:
	for kaiju: RefCounted in run.living():
		if kaiju.kin.is_empty() or not kaiju.is_adult() or kaiju.kin[0] <= 0:
			continue
		var exile: RefCounted = _as_it_left(run, kaiju.kin[0])
		if exile == null or not _is_shown(run, kaiju, exile):
			continue
		kaiju.parents.assign(kaiju.kin)
		kaiju.kin.clear()
		run.letters.append({"kind": "returned", "district": "", "id": kaiju.id, "other": exile.id, "slot": "", "day": run.day})


static func _is_shown(run: RefCounted, kaiju: RefCounted, exile: RefCounted) -> bool:
	var theirs: Dictionary = exile.heritage().slots
	var alike: int = 0
	var carried: int = 0
	for slot: String in Genes.SLOTS:
		var genes: Array = kaiju.genome.slots[slot]
		var told: bool = Knowledge.hidden_gene(run, kaiju, slot) and genes[1] in theirs[slot]
		carried += int(told)
		alike += int(told or genes[0] in theirs[slot])
	return carried >= int(rules().proof.carried) and alike >= int(rules().proof.alike)


# --- the save and the data ---

static func whole(some: Array) -> Array:
	return some.map(func(id: Variant) -> int: return int(id))


static func restore_eggs(saved: Array) -> Array:
	return saved.map(func(one: Dictionary) -> Dictionary: return {"genome": one.genome.duplicate(true), "kin": whole(one.kin), "region": one.region, "by": int(one.by), "day": int(one.day)})


static func restore_branch(saved: Dictionary) -> Dictionary:
	return {} if saved.is_empty() else {"exile": int(saved.exile), "region": saved.region, "mate": int(saved.mate), "day": int(saved.day), "left": int(saved.left)}


static func is_kin(kin: Variant, found: Variant) -> bool:
	return kin is Array and kin.size() in [0, 2] and kin.all(_is_number) and (found is String and (found == "" or Populations.regions().has(found)))


static func is_sound(eggs: Variant, branch: Variant, genome_problems: Callable) -> bool:
	if not eggs is Array or not branch is Dictionary:
		return false
	if not branch.is_empty() and not (Populations.regions().has(branch.get("region")) and ["exile", "mate", "day", "left"].all(func(key: String) -> bool: return _is_number(branch.get(key)) and branch[key] >= 0)):
		return false
	return eggs.all(func(one: Variant) -> bool:
		return one is Dictionary and one.get("region", "") != "" and is_kin(one.get("kin"), one.get("region")) and _is_number(one.get("by")) and _is_number(one.get("day")) and genome_problems.call(one.get("genome")).is_empty())


static func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and value == int(value)


static func problems(found: Variant) -> Array[String]:
	if not found is Dictionary or not found.has_all(["chance", "branch", "clutch", "laid_after", "proof"]) or not found.proof.has_all(["alike", "carried"]):
		return ["wilds.json: the eggs are damaged"]
	var soonest: int = int(JSON.parse_string(FileAccess.get_file_as_string("res://data/raids.json")).exile.away[0])
	return ["wilds.json: a clutch must be laid before its exile can return"] if int(found.laid_after) >= soonest else ([] as Array[String])
