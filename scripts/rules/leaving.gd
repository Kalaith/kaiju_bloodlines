extends RefCounted
## How a kaiju leaves the paddock for good: it retires and strengthens the
## bloodline, is exiled and comes back with a raid, falls on watch or is lost in
## the wilds.
## Rules code: no scene tree, no Time and no global randomness.
const Life = preload("res://scripts/rules/life.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const WildEggs = preload("res://scripts/rules/wild_eggs.gd")
const Raid = preload("res://scripts/rules/raid.gd")


## "" when it can go at all, or the label key that says why not.
static func block(run: RefCounted) -> String:
	return "leave_few" if run.roster.size() <= int(Raid.data().never_below) else ""


## Retiring is an honour: only a final form has earned it.
static func retire_block(run: RefCounted, kaiju: RefCounted) -> String:
	if not kaiju.next_forms().is_empty():
		return "retire_early"
	return block(run)


## What retiring it would add to the bloodline, as a share.
static func worth(kaiju: RefCounted) -> float:
	return float(Raid.data().retire) * (1 + kaiju.realm)


## Either way the bloodline gains; from the meadow it can still have children.
static func retire(run: RefCounted, kaiju: RefCounted, to_meadow: bool = false) -> bool:
	if retire_block(run, kaiju) != "" or (to_meadow and not Meadow.has_room(run)):
		return false
	run.bloodline *= 1.0 + worth(kaiju)
	take_out(run, kaiju)
	if to_meadow:
		Meadow.enter(run, kaiju)
	else:
		run.gone.append(Life.page(kaiju, "retired", run.day))
	return true


static func exile(run: RefCounted, kaiju: RefCounted) -> bool:
	if block(run) != "":
		return false
	_go(run, kaiju, "exiled")
	WildEggs.begin(run, kaiju)
	var away: Array = Raid.data().exile.away
	run.exiles.append({"kaiju": kaiju, "back": run.day + run.rng.randi_range(int(away[0]), int(away[1]))})
	return true


## It died, on watch or as `how` says. Its children learn from that.
static func fall(run: RefCounted, kaiju: RefCounted, how: String = "fallen") -> void:
	_go(run, kaiju, how)
	var grief: Dictionary = Raid.data().grief
	for child: RefCounted in run.roster:
		if kaiju.id in child.parents:
			child.insight += kaiju.insight * float(grief.share) + float(grief.per_step) * (kaiju.forms.size() + kaiju.realm)


static func _go(run: RefCounted, kaiju: RefCounted, how: String) -> void:
	run.gone.append(Life.page(kaiju, how, run.day))
	take_out(run, kaiju)


## Off the roster, and out of everything planned for today.
static func take_out(run: RefCounted, kaiju: RefCounted) -> void:
	run.roster.erase(kaiju)
	run.party.erase(kaiju.id)
	run._excuse(kaiju.id)
	run.team.erase(kaiju.id)
	if run.selected == kaiju.id:
		run.selected = run.roster[0].id
