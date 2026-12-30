extends RefCounted
## What the player wrote about a kaiju, a house or a pair of parents. The game
## keeps it and never reads it: nothing else may depend on `run.notes`.
## Rules code: no scene tree, no Time and no global randomness.
const LIMIT: int = 600


static func of_kaiju(id: int) -> String:
	return "kaiju:%d" % id


static func of_house(founder: int) -> String:
	return "house:%d" % founder


## The same pair, whoever is named first.
static func of_pair(a: int, b: int) -> String:
	return "pair:%d:%d" % [mini(a, b), maxi(a, b)]


static func read(run: RefCounted, key: String) -> String:
	return run.notes.get(key, "")


## Blank text takes the note away. False when it is too long to keep.
static func write(run: RefCounted, key: String, text: String) -> bool:
	if text.length() > LIMIT:
		return false
	if text.strip_edges().is_empty():
		run.notes.erase(key)
	else:
		run.notes[key] = text
	return true


static func is_sound(saved: Variant) -> bool:
	return saved is Dictionary and saved.keys().all(func(key: Variant) -> bool:
		return key is String and _is_key(key.split(":")) and saved[key] is String and saved[key].length() <= LIMIT and not saved[key].strip_edges().is_empty())


static func _is_key(words: PackedStringArray) -> bool:
	for i in range(1, words.size()):
		if not words[i].is_valid_int() or int(words[i]) < 1:
			return false
	if words[0] == "pair":
		return words.size() == 3 and int(words[1]) < int(words[2])
	return words[0] in ["kaiju", "house"] and words.size() == 2
