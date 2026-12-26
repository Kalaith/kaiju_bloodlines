extends RefCounted
## Finds room for a word or number that rises over a fighter: off every name and
## health bar on its way up, and off the words that are still in the air.
const FloatText = preload("res://addons/hatchery/fx/float_text.gd")
const HIGH: float = 38.0
## What a pixel covered costs, against one moved: names matter less than words.
const OVER_WORD: float = 0.5
const OVER_NAME: float = 0.2
## The heading and the call are above this.
const TOP: float = 175.0


## Where this text starts, as its baseline's middle.
static func place(floats: FloatText, tags: Array[VBoxContainer], own: Control, head: Vector2, text: String) -> Vector2:
	var wide: float = _wide(floats, text)
	var best := head + Vector2(0, -56)
	var least: float = INF
	for x: float in [0.0, -1.0, 1.0]:
		for y in range(4):
			var aside: float = x * (own.size.x * 0.5 + wide * 0.5 + 12.0)
			# Beside its name it may start lower.
			var at := head + Vector2(aside, -56.0 - y * HIGH + (34.0 if x != 0.0 else 0.0))
			var room := _room(at, wide)
			var cost: float = absf(aside) * 0.8 + y * HIGH * 0.6 + maxf(TOP - floats.rise - room.position.y, 0.0) * 20.0
			for item: Dictionary in floats.items:
				var there: Vector2 = item.at - Vector2(0, item.age * floats.rise)
				cost += room.intersection(_room(there, _wide(floats, item.text))).get_area() * OVER_WORD
			var way: Rect2 = room.grow_side(SIDE_TOP, floats.rise * 0.7)
			for tag in tags:
				if tag.visible:
					cost += way.intersection(tag.get_rect()).get_area() * OVER_NAME
			if cost < least:
				least = cost
				best = at
	return best


static func _wide(floats: FloatText, text: String) -> float:
	return floats.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, floats.font_size).x + 12.0


static func _room(at: Vector2, wide: float) -> Rect2:
	return Rect2(at.x - wide * 0.5, at.y - 30.0, wide, HIGH)
