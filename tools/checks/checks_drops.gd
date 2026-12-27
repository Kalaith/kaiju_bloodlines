extends "res://addons/hatchery/testing/check_module.gd"
## Where a carried kaiju goes when it is let go.
const DropTarget = preload("res://scripts/presentation/ui/drop_target.gd")
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Machines = preload("res://scripts/rules/machines.gd")


func _found(direct: String = "", sign: String = "", near: String = "", grass: bool = false) -> Dictionary:
	return {"direct": direct, "sign": sign, "near": near, "grass": grass}


func check_drops_forgive_only_what_is_safe():
	var aim := DropTarget.new()
	var open := func(_place: String) -> bool: return true
	var full := func(_place: String) -> bool: return false
	_check("a direct target wins", aim.pick(_found("guard", "power", "reflex", true), 0, open) == "guard")
	_check("then a sign", aim.pick(_found("", "power", "reflex", true), 0, open) == "power")
	_check("then a border", aim.pick(_found("", "", "reflex", true), 0, open) == "reflex")
	_check("remembered over the grass", aim.pick(_found("", "", "", true), DropTarget.MEMORY, open) == "reflex" and aim.is_remembering())
	_check("but not for longer", aim.pick(_found("", "", "", true), DropTarget.MEMORY + 1, open) == "rest" and not aim.is_remembering())
	_check("nor again", aim.pick(_found(), DropTarget.MEMORY + 2, open) == "")
	aim.pick(_found("power"), 1000, open)
	_check("another place takes over at once", aim.pick(_found("guard"), 1010, open) == "guard")
	aim.pick(_found("power"), 2000, full)
	_check("a place that would refuse is not remembered", aim.pick(_found(), 2010, open) == "")
	aim.pick(_found("power"), 3000, open)
	aim.forget()
	_check("nor one from before", aim.pick(_found(), 3010, open) == "")
	for risky: String in ["watch", "wilds"]:
		aim.pick(_found("power"), 4000, open)
		_check(risky + " only itself", aim.pick(_found(risky), 4010, open) == risky)
		_check(risky + " leaves no memory, nor the one before it", aim.pick(_found(), 4020, open) == "")
		_check(risky + " has no border or sign", aim.pick(_found("", risky, risky), 9000, open) == "")
	for place: String in Genes.STATS + Machines.FACILITIES + [Grounds.REST, Grounds.CITY]:
		_check(place + " was thought of", place in DropTarget.SAFE or place in DropTarget.SIGNED)
	return verdict()


func check_borders_lie_round_the_places():
	var grounds := Grounds.new()
	grounds.arrange(3.3, 2)
	var out: float = Grounds.BORDER * 3.3
	for job: String in ["power", "guard", "reflex", "endurance", "city"]:
		var spot: Dictionary = grounds.spots[job]
		_check(job + " itself", grounds.target_at(spot.at).direct == job)
		# On the side away from the middle nothing else is near.
		var way := Vector3(signf(spot.at.x), 0, 0) if job != "city" else Vector3(0, 0, -1)
		var edge: Vector3 = spot.at + way * (spot.half.x if job != "city" else spot.half.y)
		var beside: Dictionary = grounds.target_at(edge + way * out * 0.9)
		_check(job + "'s border", beside.direct == "" and beside.near == job, str(beside))
		_check("not beyond " + job, grounds.target_at(edge + way * out * 1.1).near != job)
	var power: Dictionary = grounds.spots.power
	var bed: Dictionary = grounds.spots.rest
	var gap: float = (bed.at.x - bed.half.x) - (power.at.x + power.half.x)
	var from: float = power.at.x + power.half.x
	var level: float = maxf(bed.at.z - bed.half.y, power.at.z - power.half.y) + 0.05
	_check("between two the nearer one counts", grounds.target_at(Vector3(from + gap * 0.2, 0, level)).near == "power" and grounds.target_at(Vector3(from + gap * 0.8, 0, level)).near == "rest")
	grounds.free()
	return verdict()
