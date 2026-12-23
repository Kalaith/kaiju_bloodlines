extends RefCounted
## The game being played: the days, every kaiju ever raised here, the eggs
## and the element essence found, the raids to come and the bloodline.
## Rules code: no scene tree, no Time and no global randomness.
const Det = preload("res://addons/hatchery/core/det.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Genome = preload("res://scripts/rules/genome.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Kaiju = preload("res://scripts/rules/kaiju.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Rivals = preload("res://scripts/rules/rivals.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
## News of an ordinary day, shown over the kaiju itself and not written out.
const DAILY: Array[String] = ["news_trained", "news_exhausted", "news_watched"]

var day: int = 1
## What rivals, districts and raiders follow from.
var seed_value: int = 0
var roster: Array[RefCounted] = []
var selected: int = 0
var next_id: int = 1
## element -> how much essence is in store
var essence: Dictionary = {}
## Money from the city, for the lab. Only rampages bring it.
var funds: int = 0
## What it bought so far (see machines.gd).
var machines: Array[String] = []
## The forms seen in a fight, whose abilities are known since.
var seen: Array[String] = []
## {genome (a snapshot), parents, days (until it hatches)}
var eggs: Array[Dictionary] = []
## Who goes into the city today, and which of the day's districts to. They
## keep their jobs and are back at them tomorrow.
var party: Array[int] = []
var district: int = 0
## Last night's rampage: {district, element, amount, paid, thanks, tales: [{name, gained}]},
## or empty. Not saved, like the news.
var report: Dictionary = {}
## A wild youngster that followed a rampage home and waits to be asked in,
## or null; and how many more days it will wait.
var visitor: RefCounted = null
var visitor_days: int = 0
## How many times as strong everyone born here now is (see `Kaiju.blood`).
var bloodline: float = 1.0
## Every form, realm and form in a realm that was ever reached here.
var firsts: Array[String] = []
## Who has left: {id, name, how ("retired", "exiled", "fallen" or "beaten"), day}
var gone: Array[Dictionary] = []
## Out in the wild: {kaiju, back (the first day it may lead a raid)}
var exiles: Array[Dictionary] = []
## The night the next raid is fought, how many were beaten, and the id of the
## exile leading it, or 0.
var raid_day: int = 0
var raid_rank: int = 0
var raid_exile: int = 0
## Last night's raid: {battle (null when nobody stood watch), guards, raiders,
## won, element, amount, lost (essence), egg (taken), fallen (names), beaten
## (an exile's name or ""), worth}, or empty. Not saved, like the news.
var raid_report: Dictionary = {}
var _raiders: Array[RefCounted] = []
var _raiders_key: Array = []
## How many rival teams have been beaten; the next one is `rivals()`.
var rank: int = 0
## Who was last sent to fight, in order. Not saved: only a suggestion.
var team: Array[int] = []
var _rivals: Array[RefCounted] = []
var _rivals_rank: int = -1
## What happened last night: {text (a label key), args, id (whom it is about,
## or 0)}
var news: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()


static func new_game(seed_value: int) -> RefCounted:
	var run: RefCounted = load("res://scripts/rules/run.gd").new()
	run.rng.seed = seed_value
	for i in range(2):
		run._join(Kaiju.make(Genome.wild(run.rng), 0.3))
	run.selected = run.roster[0].id
	run.seed_value = run.roster[0].genome.seed_value
	Raid.plan(run)
	run._tell("news_start", {})
	return run


func _join(kaiju: RefCounted) -> void:
	kaiju.id = next_id
	next_id += 1
	roster.append(kaiju)


func _tell(text: String, args: Dictionary, id: int = 0) -> void:
	news.append({"text": text, "args": args, "id": id})


func find(id: int) -> RefCounted:
	for kaiju in roster:
		if kaiju.id == id:
			return kaiju
	return null


func current() -> RefCounted:
	return find(selected)


# --- choices ---

## Gives it a job, which for a stat means a place on that training ground.
## False when it cannot have it.
func set_job(kaiju: RefCounted, job: String) -> bool:
	if job not in Kaiju.JOBS or ground_block(kaiju, job) != "":
		return false
	kaiju.job = job
	party.erase(kaiju.id)
	return true


## "" when there is a place for it on that ground, or the label key that says
## why not. A kaiju keeps its place while it rests from being worn out.
func ground_block(kaiju: RefCounted, job: String) -> String:
	if job == Raid.WATCH and not kaiju.is_adult():
		return "rampage_young"
	if job not in Genes.STATS and job != Raid.WATCH:
		return ""
	var taken: int = roster.filter(func(other: RefCounted) -> bool: return other != kaiju and other.job == job).size()
	return "ground_full" if taken >= (int(Raid.data().places) if job == Raid.WATCH else Balance.integer("ground.places")) else ""


## What a day of it tires a kaiju here, with the lab's machines helping.
func cost_of(kaiju: RefCounted, job: String) -> int:
	var cost: int = kaiju.cost_of(job)
	return roundi(cost * float(Machines.data().tiring)) if job in Genes.STATS and Machines.eases(self, job) else cost


func too_tired(kaiju: RefCounted, job: String) -> bool:
	return kaiju.fatigue + cost_of(kaiju, job) > 100


## Whom it would work beside on a ground today, and what that does:
## {kind ("", "spar", "learn" or "teach"), partner, worth, tires}. A partner
## too tired to work today, or off to the city, is no company.
func company(kaiju: RefCounted, job: String) -> Dictionary:
	var best: Dictionary = {"kind": "", "partner": null, "worth": 1.0, "tires": 0}
	if job not in Genes.STATS or too_tired(kaiju, job):
		return best
	for other in roster:
		if other == kaiju or other.job != job or too_tired(other, job) or other.id in party:
			continue
		var found: Dictionary = {"kind": "spar", "partner": other, "worth": Balance.number("ground.spar"), "tires": Balance.integer("ground.spar_fatigue")}
		if other.forms.size() > kaiju.forms.size():
			found = {"kind": "learn", "partner": other, "worth": Balance.number("ground.teach"), "tires": 0}
		elif other.forms.size() < kaiju.forms.size():
			found = {"kind": "teach", "partner": other, "worth": 1.0, "tires": 0}
		if best.partner == null or found.worth > best.worth:
			best = found
	return best


## Whether there is essence for it, and it is not too hurt to be hurt more.
func can_feed(kaiju: RefCounted, element: String) -> bool:
	return essence.get(element, 0) > 0 and (kaiju.wound < Balance.number("essence.too_hurt") or Attune.harm(kaiju, element) == 0.0)


## One essence, absorbed at once. What it makes of it shows in time.
func feed(kaiju: RefCounted, element: String) -> bool:
	if not can_feed(kaiju, element):
		return false
	essence[element] -= 1
	_expose(kaiju, element, 1.0)
	return true


func _expose(kaiju: RefCounted, element: String, much: float) -> void:
	for id in Attune.expose(kaiju, element, much):
		news.push_front({"text": "news_hardened", "args": {"name": kaiju.genome.name, "element": Genes.element(id).name}, "id": 0})


## Everyone that struck it in a battle leaves some of its element behind.
func _expose_to_foes(kaiju: RefCounted, battle: RefCounted, index: int, much: float) -> void:
	for foe: int in battle.attackers(index):
		_expose(kaiju, battle.fighters[foe].element, much)


## Evolving also stirs its parents, whose potential rises: an old kaiju that
## has peaked can grow again through its children.
func evolve(kaiju: RefCounted, form: String) -> bool:
	if not kaiju.evolve(form):
		return false
	for id: int in kaiju.parents:
		var parent: RefCounted = find(id)
		if parent != null:
			for stat in Genes.STATS:
				parent.genome.potential[stat] = mini(parent.genome.potential[stat] + Balance.integer("pride"), 100)
	_first([kaiju.element(), form], float(Realm.data().first_form), kaiju.species())
	_first_power(kaiju)
	return true


## The first of each power in each element.
func _first_power(kaiju: RefCounted) -> void:
	if kaiju.power() != "":
		_first(["power", kaiju.power(), kaiju.element()], float(Realm.data().first_form), Powers.title(kaiju.power(), kaiju.element()))


## Something new makes the bloodline stronger, for everyone here and to come.
func _first(what: Array, share: float, title: String) -> void:
	var key: String = ":".join(what)
	if key in firsts:
		return
	firsts.append(key)
	bloodline *= 1.0 + share
	for kaiju in roster:
		kaiju.blood *= 1.0 + share
	_tell("news_first", {"what": title, "worth": "%d%%" % roundi(share * 100.0)})


## How many more kaiju or eggs the paddock can hold.
func room() -> int:
	return maxi(Balance.integer("paddock.places") - roster.size() - eggs.size(), 0)


## The name of anyone who ever lived here.
func name_of(id: int) -> String:
	var here: RefCounted = find(id)
	if here != null:
		return here.genome.name
	for one in gone:
		if one.id == id:
			return one.name
	return "?"


## "" when these two are far enough apart to breed, or the label key that says
## how they are related. Sharing one parent is no bar, only sharing both.
func kinship(a: RefCounted, b: RefCounted) -> String:
	if a.id in b.parents or b.id in a.parents:
		return "breed_parent"
	# The wild have no known parents, which makes them nobody's siblings.
	if a.parents.size() == 2 and b.parents.size() == 2 and a.parents.all(func(id: int) -> bool: return id in b.parents):
		return "breed_siblings"
	return ""


## Whether no two here could ever breed, however grown and rested. Then the
## next rampage is sure to meet a wild kaiju.
func is_all_kin() -> bool:
	for i in range(roster.size()):
		for k in range(i):
			if kinship(roster[i], roster[k]) == "":
				return false
	return true


## "" when these two can breed, or the label key that says why not.
func breeding_block(a: RefCounted, b: RefCounted) -> String:
	if a == b:
		return "breed_same"
	var kin: String = kinship(a, b)
	if kin != "":
		return kin
	if not a.is_adult() or not b.is_adult():
		return "breed_young"
	if maxi(a.fatigue, b.fatigue) + Balance.integer("fatigue.breed") > 100:
		return "breed_tired"
	return "" if room() > 0 else "paddock_full"


## "" when it could breed today with someone here, or why not.
func parent_block(kaiju: RefCounted) -> String:
	if not kaiju.is_adult():
		return "breed_young"
	if kaiju.fatigue + Balance.integer("fatigue.breed") > 100:
		return "breed_worn"
	if room() == 0:
		return "paddock_full"
	return "" if roster.any(func(other: RefCounted) -> bool: return breeding_block(kaiju, other) == "") else "breed_nobody"


func breed(a: RefCounted, b: RefCounted) -> bool:
	if breeding_block(a, b) != "":
		return false
	var child: RefCounted = Genome.breed(a.heritage(), b.heritage(), a.raised_fully(), b.raised_fully(), rng)
	eggs.append({"genome": child.snapshot(), "parents": [a.id, b.id], "days": Balance.integer("egg_days")})
	for parent: RefCounted in [a, b]:
		parent.fatigue += Balance.integer("fatigue.breed")
	return true


## Asks the waiting wild kaiju in, if there is room, or sends it on its way.
func answer_visitor(welcome: bool) -> void:
	if welcome and room() == 0:
		return
	if visitor != null and welcome:
		_join(visitor)
		selected = visitor.id
	visitor = null


func idle() -> Array[RefCounted]:
	return roster.filter(func(kaiju: RefCounted) -> bool: return kaiju.is_idle() and kaiju.id not in party)


# --- rampages ---

## Today's districts: {id, element} each.
func offers() -> Array[Dictionary]:
	return Rampage.offers(seed_value, day)


## "" when it can go into the city today, or the label key that says why not.
func rampage_block(kaiju: RefCounted) -> String:
	if kaiju.growth < float(Rampage.data().from_growth):
		return "rampage_young"
	if kaiju.fatigue + Rampage.most_fatigue() > 100:
		return "rampage_tired"
	return "rampage_full" if kaiju.id not in party and party.size() >= int(Rampage.data().team_size) else ""


func join_party(kaiju: RefCounted) -> bool:
	if rampage_block(kaiju) != "":
		return false
	if kaiju.id not in party:
		party.append(kaiju.id)
	return true


func choose_district(index: int) -> void:
	district = clampi(index, 0, offers().size() - 1)


# --- fighting ---

func rivals() -> Array[RefCounted]:
	if _rivals_rank != rank:
		_rivals = Rivals.team(seed_value, rank)
		_rivals_rank = rank
	return _rivals


## "" when it can fight, or the label key that says why not.
func fight_block(kaiju: RefCounted) -> String:
	if not kaiju.is_adult():
		return "fight_young"
	return "fight_tired" if kaiju.fatigue + int(Battle.data().fatigue) > 100 else ""


## The last team as far as it can fight again, filled up with the strongest.
func suggested_team() -> Array[int]:
	var able: Array[RefCounted] = roster.filter(func(kaiju: RefCounted) -> bool: return fight_block(kaiju) == "")
	able.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.strength() > b.strength())
	var ids: Array[int] = team.filter(func(id: int) -> bool: return find(id) in able)
	for kaiju in able:
		if kaiju.id not in ids and ids.size() < int(Battle.data().team_size):
			ids.append(kaiju.id)
	return ids


## Fights the next rivals. It is settled at once, and the battle returned to be
## watched; null when this team cannot fight. Nobody is lost by losing.
func fight(ids: Array[int]) -> RefCounted:
	var mine: Array = ids.map(find)
	if mine.is_empty() or mine.size() > int(Battle.data().team_size) \
			or not mine.all(func(kaiju: RefCounted) -> bool: return kaiju != null and mine.count(kaiju) == 1 and fight_block(kaiju) == ""):
		return null
	team = ids.duplicate()
	var battle: RefCounted = Battle.between(mine, rivals(), rng.randi())
	Knowledge.watch(self, mine + rivals())
	for kaiju: RefCounted in mine:
		kaiju.fatigue += int(Battle.data().fatigue)
		kaiju.learn(float(Raid.data().insight.fight))
		_expose_to_foes(kaiju, battle, mine.find(kaiju), Balance.number("essence.from.fight"))
	if not battle.won:
		news.push_front({"text": "news_lost", "args": {"rank": rank + 1}, "id": 0})
		return battle
	for kaiju: RefCounted in mine:
		for stat in Genes.STATS:
			kaiju.genome.potential[stat] = mini(kaiju.genome.potential[stat] + int(Battle.data().win_potential), 100)
	var prize: String = prize_element()
	essence[prize] = essence.get(prize, 0) + int(Battle.data().win_essence)
	news.push_front({"text": "news_won", "args": {"rank": rank + 1, "amount": int(Battle.data().win_essence), "element": Genes.element(prize).name}, "id": 0})
	rank += 1
	return battle


## The essence the next rivals give up when beaten.
func prize_element() -> String:
	return Genes.makeup(rivals()[0].element())[0]


# --- the night ---

func next_day() -> void:
	news.clear()
	# Fighting or breeding since it was picked may have worn one out.
	party = party.filter(func(id: int) -> bool: return rampage_block(find(id)) == "")
	# So is who watches tonight, and everyone's company, before anyone tires.
	var watching: Array[RefCounted] = Raid.guards(self)
	var together: Array = roster.map(func(kaiju: RefCounted) -> Dictionary: return company(kaiju, kaiju.job))
	for i in range(roster.size()):
		if roster[i].id not in party:
			_spend_day(roster[i], together[i])
	_rampage()
	_raid(watching)
	for kaiju in roster:
		_grow_up(kaiju)
		_perhaps_turn(kaiju)
		_perhaps_evolve(kaiju)
	party.clear()
	district = 0
	day += 1
	var waiting: Array[Dictionary] = []
	for egg in eggs:
		egg.days -= 1
		if egg.days > 0:
			waiting.append(egg)
			continue
		var child: RefCounted = Kaiju.make(Genome.from_snapshot(egg.genome), 0.0)
		child.parents.assign(egg.parents)
		child.blood = bloodline
		_join(child)
		_tell("news_hatched", {"name": child.genome.name, "species": child.species()})
		_read_child(child)
	eggs = waiting
	if visitor != null:
		visitor_days -= 1
		if visitor_days <= 0:
			_tell("news_left", {"name": visitor.genome.name})
			visitor = null


## What a child gives away about its parents, as news.
func _read_child(child: RefCounted) -> void:
	for one: Dictionary in Knowledge.read_child(self, child):
		_tell("news_carried", {"name": one.parent.genome.name, "child": child.genome.name,
			"gene": Genes.element(one.gene).name if one.slot == "element" else "%s: %s" % [Genes.slot_name(one.slot), Genes.part_name(one.slot, one.gene)]})


func _spend_day(kaiju: RefCounted, beside: Dictionary) -> void:
	var job: String = kaiju.job
	if too_tired(kaiju, job):
		_tell("news_exhausted", {"name": kaiju.genome.name}, kaiju.id)
		job = "rest"
	if job in Genes.STATS:
		var before: int = kaiju.stat_value(job)
		var peaked: bool = kaiju.has_peaked()
		kaiju.train(job, beside.worth)
		_tell("news_trained", {"name": kaiju.genome.name, "stat": Genes.data().stats[job], "gain": kaiju.stat_value(job) - before}, kaiju.id)
		var taste: String = Knowledge.try_out(kaiju, job)
		if taste != "":
			_tell("news_" + taste, {"name": kaiju.genome.name, "stat": Genes.data().stats[job]})
		if kaiju.has_peaked() and not peaked:
			_tell("news_peaked", {"name": kaiju.genome.name})
		if beside.partner != null:
			_expose(kaiju, beside.partner.element(), Balance.number("essence.from.spar"))
	if job == Raid.WATCH:
		# Watching tires nobody; a raid does.
		if day != raid_day:
			kaiju.learn(float(Raid.data().insight.watch))
			_tell("news_watched", {"name": kaiju.genome.name}, kaiju.id)
	elif job == "rest":
		kaiju.fatigue = maxi(kaiju.fatigue - roundi(Balance.number("fatigue.rest") * Parts.worth(kaiju.parts(), "rest")), 0)
	else:
		kaiju.fatigue = mini(kaiju.fatigue + cost_of(kaiju, job) + int(beside.tires), 100)


func _grow_up(kaiju: RefCounted) -> void:
	kaiju.age += 1
	if not kaiju.is_adult():
		# Snapped, so ten tenths make exactly one.
		kaiju.growth = minf(snappedf(kaiju.growth + Balance.number("growth_per_day"), 0.001), 1.0)
		if kaiju.is_adult():
			_tell("news_grown", {"name": kaiju.genome.name})
			_read_child(kaiju)
			if kaiju.power() != "":
				news.push_front({"text": "news_power", "args": {"name": kaiju.genome.name, "power": Powers.title(kaiju.power(), kaiju.element())}, "id": kaiju.id})
				_first_power(kaiju)


## What it is made of may have moved far enough to make it something else.
func _perhaps_turn(kaiju: RefCounted) -> void:
	var was: String = Genes.element(kaiju.element()).name
	var what: String = Attune.night(kaiju, kaiju.job == "rest" and kaiju.id not in party, rng)
	if what == "":
		return
	var now: String = kaiju.element()
	if what == "turned" and Genes.makeup(now).size() > 1:
		_first(["element", now], float(Realm.data().first_form), Genes.element(now).name)
	if what == "turned":
		_first_power(kaiju)
	news.push_front({"text": "news_" + what, "args": {"name": kaiju.genome.name, "species": kaiju.species(), "was": was, "element": Genes.element(now).name}, "id": kaiju.id})


## Nobody decides when a kaiju evolves: any night that its training is enough,
## it may, into one of the forms open to it.
func _perhaps_evolve(kaiju: RefCounted) -> void:
	var open: Array[String] = kaiju.next_forms().filter(kaiju.can_evolve)
	if kaiju.can_ascend():
		_perhaps_ascend(kaiju)
		return
	if open.is_empty() or rng.randf() >= kaiju.evolve_chance():
		return
	# A rare form never loses to a common one.
	var rare: Array[String] = open.filter(func(id: String) -> bool: return Genes.form(id).has("element"))
	if not rare.is_empty():
		open = rare
	evolve(kaiju, open[rng.randi_range(0, open.size() - 1)])
	news.push_front({"text": "news_evolved", "args": {"name": kaiju.genome.name, "species": kaiju.species()}, "id": kaiju.id})


func _perhaps_ascend(kaiju: RefCounted) -> void:
	if rng.randf() >= kaiju.evolve_chance():
		return
	var gift: String = Realm.random_gift(rng)
	kaiju.ascend(gift)
	_first(["realm", str(kaiju.realm)], float(Realm.data().first_realm), "Realm %d" % kaiju.realm)
	_first([kaiju.element(), kaiju.form(), str(kaiju.realm)], float(Realm.data().first_form), kaiju.species())
	news.push_front({"text": "news_realm", "args": {"name": kaiju.genome.name, "species": kaiju.species(), "gift": Realm.data().gifts[gift].name}, "id": kaiju.id})


## The party's day in the city: growth, essence and perhaps a follower.
func _rampage() -> void:
	report = {}
	if party.is_empty():
		return
	var where: Dictionary = offers()[district]
	var thanks: Array = Rampage.district(where.id).thanks
	report = {"district": where.id, "element": where.element, "amount": 0, "paid": 0, "thanks": thanks[day % thanks.size()], "tales": []}
	for id in party:
		var kaiju: RefCounted = find(id)
		kaiju.learn(float(Raid.data().insight.rampage))
		report.tales.append({"name": kaiju.genome.name, "gained": Rampage.grow(kaiju, where.id, rng)})
		report.paid += Rampage.pay(kaiju, where.id)
		_expose(kaiju, where.element, Balance.number("essence.from.rampage"))
		report.amount += 2 if rng.randf() < float(Rampage.data().extra_chance) else 1
		kaiju.fatigue = mini(kaiju.fatigue + roundi(float(Rampage.district(where.id).fatigue) * Parts.worth(kaiju.parts(), "rampage")), 100)
		if visitor == null and (rng.randf() < float(Rampage.data().meet_chance) or is_all_kin()):
			visitor = Kaiju.make(Genome.wild(rng), 0.3)
			# One more, as tonight counts too.
			visitor_days = Balance.integer("visitor_days") + 1
			_tell("news_met", {"name": kaiju.genome.name, "species": visitor.species()})
	essence[where.element] = essence.get(where.element, 0) + report.amount
	funds += report.paid


# --- raids ---

func raiders() -> Array[RefCounted]:
	var key: Array = [raid_rank, raid_exile, raid_day]
	if _raiders_key != key:
		_raiders = Raid.raiders(self)
		_raiders_key = key
	return _raiders


## The night of a raid: whoever stands watch fights it, and may die of it.
func _raid(guards: Array[RefCounted]) -> void:
	raid_report = {}
	if day != raid_day:
		return
	var against: Array[RefCounted] = raiders()
	raid_report = {"battle": null, "guards": guards, "raiders": against, "won": false, "element": Genes.makeup(against[0].element())[0], "amount": 0,
		"lost": 0, "egg": false, "fallen": [], "beaten": "", "worth": 0.0}
	if not guards.is_empty():
		var battle: RefCounted = Battle.between(guards, against, rng.randi())
		raid_report.battle = battle
		Knowledge.watch(self, guards + against)
		raid_report.won = battle.won
		# As they went in, to watch it again.
		raid_report.guards = guards.map(func(kaiju: RefCounted) -> RefCounted: return kaiju.from_snapshot(kaiju.snapshot()))
		for i in range(guards.size()):
			_expose_to_foes(guards[i], battle, i, Balance.number("essence.from.raid"))
			_after_raid(guards[i], battle.fighters[i].health <= 0.0, battle.won)
	if raid_report.won:
		_win_raid(against[0])
	else:
		_plunder()
		for exile in exiles:
			if exile.kaiju.id == raid_exile:
				exile.back = day + 1
	Raid.plan(self)


func _after_raid(kaiju: RefCounted, down: bool, won: bool) -> void:
	var rules: Dictionary = Raid.data()
	kaiju.fatigue = mini(kaiju.fatigue + Balance.integer("fatigue.watch"), 100)
	kaiju.learn(float(rules.insight.raid))
	var dies: bool = rng.randf() < float(rules.death_won if won else rules.death_lost)
	if down and dies and Leaving.block(self) == "":
		raid_report.fallen.append(kaiju.genome.name)
		Leaving.fall(self, kaiju)


func _win_raid(leader: RefCounted) -> void:
	raid_rank += 1
	raid_report.amount = int(Raid.data().win_essence)
	essence[raid_report.element] = essence.get(raid_report.element, 0) + raid_report.amount
	for i in range(exiles.size()):
		if exiles[i].kaiju.id == raid_exile:
			exiles.remove_at(i)
			raid_report.beaten = leader.genome.name
			raid_report.worth = float(Raid.data().exile.beaten) * (1 + leader.realm)
			bloodline *= 1.0 + raid_report.worth
			break


## Nobody stopped them: part of all essence is gone, and an egg.
func _plunder() -> void:
	for element: String in essence:
		var taken: int = ceili(essence[element] * float(Raid.data().loot))
		essence[element] -= taken
		raid_report.lost += taken
	if not eggs.is_empty():
		eggs.remove_at(rng.randi_range(0, eggs.size() - 1))
		raid_report.egg = true


# --- the save ---

func snapshot() -> Dictionary:
	return {"day": day, "selected": selected, "next_id": next_id, "essence": essence.duplicate(), "funds": funds, "machines": machines.duplicate(), "seen": seen.duplicate(),
		"roster": roster.map(func(kaiju: RefCounted) -> Dictionary: return kaiju.snapshot()),
		"eggs": eggs.duplicate(true), "party": party.duplicate(), "district": district,
		"visitor": {} if visitor == null else visitor.snapshot(), "visitor_days": visitor_days, "rank": rank, "rng": Det.save_state(rng),
		"seed": seed_value, "bloodline": bloodline, "firsts": firsts.duplicate(), "gone": gone.duplicate(true), "raid_day": raid_day, "raid_rank": raid_rank, "raid_exile": raid_exile,
		"exiles": exiles.map(func(one: Dictionary) -> Dictionary: return {"kaiju": one.kaiju.snapshot(), "back": one.back})}


static func from_snapshot(data: Dictionary) -> RefCounted:
	var run: RefCounted = load("res://scripts/rules/run.gd").new()
	run.day = int(data.day)
	run.selected = int(data.selected)
	run.next_id = int(data.next_id)
	run.funds = int(data.funds)
	run.machines.assign(data.machines)
	run.seen.assign(data.seen)
	for element: String in data.essence:
		run.essence[element] = int(data.essence[element])
	for one: Dictionary in data.roster:
		run.roster.append(Kaiju.from_snapshot(one))
	for egg: Dictionary in data.eggs:
		run.eggs.append({"genome": egg.genome.duplicate(true), "days": int(egg.days),
			"parents": egg.parents.map(func(id: Variant) -> int: return int(id))})
	if not data.get("visitor", {}).is_empty():
		run.visitor = Kaiju.from_snapshot(data.visitor)
		run.visitor_days = int(data.visitor_days)
	run.rank = int(data.get("rank", 0))
	for id: Variant in data.party:
		run.party.append(int(id))
	run.district = int(data.district)
	run.seed_value = int(data.seed)
	run.bloodline = float(data.bloodline)
	run.firsts.assign(data.firsts)
	for one: Dictionary in data.gone:
		run.gone.append({"id": int(one.id), "name": one.name, "how": one.how, "day": int(one.day)})
	for one: Dictionary in data.exiles:
		run.exiles.append({"kaiju": Kaiju.from_snapshot(one.kaiju), "back": int(one.back)})
	run.raid_day = int(data.raid_day)
	run.raid_rank = int(data.raid_rank)
	run.raid_exile = int(data.raid_exile)
	Det.load_state(run.rng, data.rng)
	return run


static func problems(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key: String in ["day", "selected", "next_id", "seed", "bloodline", "raid_day", "raid_rank", "raid_exile", "funds"]:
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
	if not errors.is_empty():
		return errors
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
	if not Genome._number(data.get("district")) or int(data.district) < 0 or int(data.district) >= int(Rampage.data().offers):
		errors.append("save: the district is damaged")
	for egg: Variant in data.eggs:
		if not egg is Dictionary or not Genome._number(egg.get("days")) or not egg.get("parents") is Array \
				or not egg.parents.all(Genome._number):
			errors.append("save: an egg is damaged")
		else:
			errors.append_array(Genome.problems(egg.get("genome")))
	if not data.get("machines") is Array or not data.machines.all(func(one: Variant) -> bool: return Machines.data().machines.has(one)):
		errors.append("save: the machines are damaged")
	if not data.get("seen") is Array or not data.seen.all(Knowledge.is_seen):
		errors.append("save: the forms seen are damaged")
	if not data.get("firsts") is Array or not data.firsts.all(func(one: Variant) -> bool: return one is String):
		errors.append("save: the firsts are damaged")
	if not data.get("gone") is Array or not data.gone.all(func(one: Variant) -> bool:
			return one is Dictionary and Genome._number(one.get("id")) and Genome._number(one.get("day")) and one.get("name") is String and one.get("how") is String):
		errors.append("save: those who left are damaged")
	if not data.get("exiles") is Array:
		errors.append("save: the exiles are damaged")
	else:
		for one: Variant in data.exiles:
			if not one is Dictionary or not Genome._number(one.get("back")):
				errors.append("save: an exile is damaged")
			else:
				errors.append_array(Kaiju.problems(one.get("kaiju")))
	var wild: Variant = data.get("visitor", {})
	if not wild is Dictionary or (not wild.is_empty() and not Genome._number(data.get("visitor_days"))):
		errors.append("save: the visitor is damaged")
	elif not wild.is_empty():
		errors.append_array(Kaiju.problems(wild))
	for element: Variant in data.essence:
		if not Genes.data().elements.has(element) or not Genome._number(data.essence[element]):
			errors.append("save: the essence is damaged")
	return errors
