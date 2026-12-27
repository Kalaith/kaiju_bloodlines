extends RefCounted
## The places a kaiju can be sent to: whether it may go, what the place is called
## and what a day there promises it.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const Grounds = preload("res://scripts/presentation/kaiju/training_grounds.gd")
const CITY: String = Grounds.CITY
const REST: String = Grounds.REST
const WATCH: String = Grounds.WATCH
const WILDS: String = Grounds.WILDS

var screen: Control
## The risk of standing watch for whoever is being carried, worked out once.
var risk: float = -1.0


func _init(owner_screen: Control) -> void:
	screen = owner_screen


## "" when it can be sent there, or the label key that says why not.
func block(kaiju: RefCounted, place: String) -> String:
	if place == WILDS:
		return Wilds.block(screen.main.run, kaiju)
	return screen.main.run.rampage_block(kaiju) if place == CITY else screen.main.run.ground_block(kaiju, place)


func name_of(place: String) -> String:
	if place in Machines.FACILITIES:
		return Machines.one(place).name
	return Genes.data().stats[place] if place in Genes.STATS else Text.label("place_" + place)


func send(kaiju: RefCounted, place: String) -> void:
	if place == CITY:
		screen.main.run.join_party(kaiju)
	else:
		screen.main.run.set_job(kaiju, place)


## What a day there would add to it today, in points, company included.
func points(kaiju: RefCounted, stat: String) -> int:
	return roundi((kaiju.raised[stat] + kaiju.gain(stat, screen.main.run.company(kaiju, stat).worth)) * kaiju.ceiling(stat)) - kaiju.stat_value(stat)


## "+7 Power, sparring with Vulmora", or why it cannot go there.
func promise(kaiju: RefCounted, job: String) -> String:
	var why: String = block(kaiju, job)
	if why != "":
		return "%s: %s" % [name_of(job), Text.label(why)]
	if job in Machines.FACILITIES:
		return screen._labels.facility_promise(kaiju, job)
	if job == CITY:
		return Text.label("promise_city")
	if job == WATCH:
		return _watch(kaiju)
	if job == WILDS:
		return Text.format("promise_wilds", {"risk": Style.percent(Wilds.risk(kaiju))})
	if job == REST:
		return Text.format("promise_rest", {"tired": mini(kaiju.fatigue, screen.main.run.rest_worth(kaiju))}) if kaiju.fatigue > 0 else Text.label("place_rest")
	if screen.main.run.too_tired(kaiju, job):
		return "%s: %s" % [Genes.data().stats[job], Text.label("ground_tired")]
	var text: String = Text.format("promise_untried", {"stat": Genes.data().stats[job]})
	if Knowledge.can_foretell(kaiju, job):
		text = Text.format("float_gain", {"gain": points(kaiju, job), "stat": Genes.data().stats[job]})
	var together: Dictionary = screen.main.run.company(kaiju, job)
	if together.kind == "":
		return text
	text += ", " + Text.format("promise_" + together.kind, {"name": together.partner.genome.name})
	var other: String = together.partner.element()
	return text if Attune.harm(kaiju, other) == 0.0 else text + ", " + Text.format("promise_harm", {"element": Genes.element(other).name})


## With a raid in sight, the real risk of dying in it.
func _watch(kaiju: RefCounted) -> String:
	if screen.main.run.too_tired(kaiju, WATCH):
		return "%s: %s" % [name_of(WATCH), Text.label("ground_tired")]
	if not Raid.is_seen(screen.main.run):
		return Text.label("promise_watch")
	if risk < 0.0:
		risk = Raid.risk(screen.main.run, kaiju)
	return Text.format("promise_watch_risk", {"risk": Style.percent(risk)})
