extends RefCounted
## Where a carried kaiju would go if it were let go now. What the pointer is right
## over always wins; then a sign, then the narrow border round a safe place, then a
## safe place it was over a moment ago, and last the grass, which is a rest. Places
## that can hurt are only ever themselves: no sign, border or memory adds to them.
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const SAFE: Array[String] = ["power", "guard", "reflex", "endurance", Grounds.REST, Grounds.CITY, "spa", "garden", "academy"]
## Its sign has always counted, though it can clash.
const SIGNED: Array[String] = ["treatment"]
## Milliseconds a safe place is remembered over empty ground.
const MEMORY: int = 100

var _kept: String = ""
var _kept_at: int = 0
## Whether the last answer was from memory.
var _past: bool = false


## `found` is {direct, sign, near, grass}: the place under the pointer, the one
## whose sign is, the one whose border is ("" for none) and whether it is grass.
## `is_open` says whether a place would take the kaiju.
func pick(found: Dictionary, now: int, is_open: Callable) -> String:
	var place: String = found.direct
	if place == "" and (found.sign in SAFE or found.sign in SIGNED):
		place = found.sign
	if place == "" and found.near in SAFE:
		place = found.near
	_past = false
	if place != "":
		_kept = place if place in SAFE and is_open.call(place) else ""
		_kept_at = now
		return place
	if _kept != "" and now - _kept_at <= MEMORY:
		_past = true
		return _kept
	_kept = ""
	return Grounds.REST if found.grass else ""


## Whether it holds on to a place the pointer has left.
func is_remembering() -> bool:
	return _past


func forget() -> void:
	_kept = ""
	_past = false
