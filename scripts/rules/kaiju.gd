extends RefCounted
## One kaiju in the lab: its genome, and how it has been raised so far.
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")

var genome: RefCounted
## 0 newborn, 1 fully grown.
var growth: float = 1.0
## stat -> 0 to 1, how hard it was trained in each. Shapes the adult body.
var raised: Dictionary = {"power": 0.0, "guard": 0.0, "reflex": 0.0, "endurance": 0.0}
var evolved: bool = false


static func make(from: RefCounted, grown: float = 1.0) -> RefCounted:
	var it: RefCounted = load("res://scripts/rules/kaiju.gd").new()
	it.genome = from
	it.growth = grown
	return it


## The stat it was raised in most, or "" when it was not trained.
func calling() -> String:
	var best: String = ""
	for stat in Genes.STATS:
		if raised[stat] > (raised[best] if best else 0.05):
			best = stat
	return best


func can_evolve() -> bool:
	return growth >= 1.0 and calling() != ""


## The evolved form's stat, or "" while it is not evolved.
func form() -> String:
	return calling() if evolved and can_evolve() else ""


func title() -> String:
	var stat: String = form()
	return genome.name if stat == "" else "%s %s" % [Genes.data().forms[stat], genome.name]


func raised_fully() -> float:
	var best: float = 0.0
	for stat in Genes.STATS:
		best = maxf(best, raised[stat])
	return best * growth


func snapshot() -> Dictionary:
	return {"genome": genome.snapshot(), "growth": growth, "raised": raised.duplicate(), "evolved": evolved}


static func from_snapshot(data: Dictionary) -> RefCounted:
	var it: RefCounted = make(Genome.from_snapshot(data.genome), float(data.growth))
	for stat in Genes.STATS:
		it.raised[stat] = float(data.raised[stat])
	it.evolved = data.evolved
	return it


static func problems(data: Variant) -> Array[String]:
	if not data is Dictionary or not data.get("raised") is Dictionary or not data.get("evolved") is bool \
			or not Genome._number(data.get("growth")):
		return ["a kaiju's upbringing is damaged"]
	for stat in Genes.STATS:
		if not Genome._number(data.raised.get(stat)):
			return ["a kaiju's training is damaged"]
	return Genome.problems(data.get("genome"))
