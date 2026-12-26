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
const Champions = preload("res://scripts/rules/champions.gd")
const Rivals = preload("res://scripts/rules/rivals.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Facilities = preload("res://scripts/rules/facilities.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const RunSave = preload("res://scripts/rules/run_save.gd")
const Life = preload("res://scripts/rules/life.gd")
const Meadow = preload("res://scripts/rules/meadow.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
## News of an ordinary day, shown over the kaiju itself and not written out.
const DAILY: Array[String] = ["news_trained", "news_exhausted", "news_watched", "news_facility"]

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
## Facility id -> {element, days}, including today.
var infusions: Dictionary = {}
## work -> how often it was improved (see machines.gd).
var works: Dictionary = {}
## The forms seen in a fight, whose abilities are known since.
var seen: Array[String] = []
## {genome (a snapshot), parents, days (until it hatches)}
var eggs: Array[Dictionary] = []
## Who goes into the city today, and which of the day's districts to. They
## keep their jobs and are back at them tomorrow.
var party: Array[int] = []
var district: int = 0
## Last night's rampage: {district, element, amount, paid, thanks, tales: [{name, gained}],
## crew: [each kaiju as it was on the job]},
## or empty. Not saved, like the news.
var report: Dictionary = {}
## The district of last night's job, also once its report is closed. Not saved.
var worked: String = ""
## Today's store stock is seeded. Only purchases need saving.
var sold: Array[int] = []
## District under emergency repair until tomorrow, even after the report closes.
var damaged: String = ""
## How many times as strong everyone born here now is (see `Kaiju.blood`).
var bloodline: float = 1.0
## Every form, realm and form in a realm that was ever reached here.
var firsts: Array[String] = []
## Who has left: {id, name, how ("retired", "exiled", "fallen", "lost" or "beaten"), day}
var gone: Array[Dictionary] = []
## Out in the wild: {kaiju, back (the first day it may lead a raid)}
var exiles: Array[Dictionary] = []
## Retired kaiju that still breed (see meadow.gd).
var meadow: Array[Dictionary] = []
## On a journey into the wilds (see wilds.gd).
var wilds: Array[Dictionary] = []
## Whose journey ended last night: {name, end, species}. Not saved, like the news.
var wilds_report: Array[Dictionary] = []
## The night the next raid is fought, how many were beaten, and the id of the
## exile leading it, or 0.
var raid_day: int = 0
var raid_rank: int = 0
var raid_exile: int = 0
## Ids of guards in the order they meet the raiders, as the player chose.
var guard_order: Array[int] = []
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
## The named rivals met so far, in order (see champions.gd).
var champions: Array[String] = []
var _rivals: Array[RefCounted] = []
var _rivals_rank: int = -1
## Session only. The event list starts empty on Continue.
var loaded_today: bool = false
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


## The same, also in the meadow and out in the wilds.
func anyone(id: int) -> RefCounted:
	for kaiju in Meadow.kaiju_in(self) + Wilds.kaiju_in(self):
		if kaiju.id == id:
			return kaiju
	return find(id)


func current() -> RefCounted:
	return find(selected)


# --- choices ---

## Gives it a job, which for a stat means a place on that training ground.
## False when it cannot have it.
func set_job(kaiju: RefCounted, job: String) -> bool:
	if (job not in Kaiju.JOBS and job not in Machines.FACILITIES) or ground_block(kaiju, job) != "":
		return false
	kaiju.job = job
	party.erase(kaiju.id)
	return true


## "" when there is a place for it on that ground, or the label key that says
## why not. A kaiju keeps its place while it rests from being worn out.
func ground_block(kaiju: RefCounted, job: String) -> String:
	if job in Machines.FACILITIES:
		return Facilities.block(self, kaiju, job)
	if job == Raid.WATCH and not kaiju.is_adult():
		return "rampage_young"
	if job not in Genes.STATS and job != Raid.WATCH:
		return ""
	var taken: int = roster.filter(func(other: RefCounted) -> bool: return other != kaiju and other.job == job).size()
	return "ground_full" if taken >= (int(Raid.data().places) if job == Raid.WATCH else Balance.integer("ground.places") + int(Machines.worth(self, "places", job))) else ""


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
		var found: Dictionary = {"kind": "spar", "partner": other, "worth": Balance.number("ground.spar"), "tires": 0 if Machines.worth(self, "spar_free", job) > 0.0 else Balance.integer("ground.spar_fatigue")}
		if other.forms.size() > kaiju.forms.size():
			found = {"kind": "learn", "partner": other, "worth": Balance.number("ground.teach") + Machines.worth(self, "teach", job), "tires": 0}
		elif other.forms.size() < kaiju.forms.size():
			found = {"kind": "teach", "partner": other, "worth": 1.0, "tires": 0}
		if best.partner == null or found.worth > best.worth:
			best = found
	if Facilities.has_teacher(self, kaiju):
		best.worth *= 1.0 + float(Machines.one("academy").bonus)
	return best


func _expose(kaiju: RefCounted, element: String, much: float) -> void:
	for id in Attune.expose(kaiju, element, much):
		news.push_front({"text": "news_hardened", "args": {"name": kaiju.genome.name, "element": Genes.element(id).name}, "id": kaiju.id})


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
		var parent: RefCounted = anyone(id)
		if parent != null:
			for stat in Genes.STATS:
				parent.genome.potential[stat] = mini(parent.genome.potential[stat] + Balance.integer("pride"), 100)
	_first([kaiju.element(), form], float(Realm.data().first_form), kaiju.species())
	_first_power(kaiju)
	return true


## The first of each power in each element.
func _first_power(kaiju: RefCounted) -> void:
	for power: String in kaiju.powers():
		_first(["power", power, kaiju.element()], float(Realm.data().first_form), Powers.title(power, kaiju.element()))


## Something new makes the bloodline stronger, for everyone here and to come.
func _first(what: Array, share: float, title: String) -> void:
	var key: String = ":".join(what)
	if key in firsts:
		return
	firsts.append(key)
	bloodline *= 1.0 + share
	for kaiju in roster + Wilds.kaiju_in(self):
		kaiju.blood *= 1.0 + share
	_tell("news_first", {"what": title, "worth": "%d%%" % roundi(share * 100.0)})


## How many more kaiju or eggs the paddock can hold. Those in the wilds keep
## their places.
func room() -> int:
	return maxi(places() - roster.size() - wilds.size() - eggs.size(), 0)


## How many the paddock holds in all.
func places() -> int:
	return Balance.integer("paddock.places") + int(Machines.value(self, "pens"))


## How much tiredness a day in bed takes away.
func rest_worth(kaiju: RefCounted) -> int:
	return roundi((Balance.number("fatigue.rest") + Machines.value(self, "bed")) * Parts.worth(kaiju.working(), "rest"))


## Keep this morning's notices in sync, even when two kaiju share a name.
func rename_kaiju(kaiju: RefCounted, value: String) -> bool:
	if kaiju not in roster or not kaiju.rename(value):
		return false
	for one: Dictionary in news:
		if one.id == kaiju.id and one.args.has("name"):
			one.args.name = kaiju.genome.name
		if one.args.get("child_id") == kaiju.id:
			one.args.child = kaiju.genome.name
	for item: Dictionary in report.get("tales", []) + wilds_report:
		if item.get("id") == kaiju.id:
			item.name = kaiju.genome.name
	return true


## The name of anyone who ever lived here.
func name_of(id: int) -> String:
	var here: RefCounted = anyone(id)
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


## Whether every possible couple is related.
func is_all_kin() -> bool:
	for kaiju in roster:
		for other in breeders():
			if kaiju != other and kinship(kaiju, other) == "":
				return false
	return true


## Everyone who could be a parent, those in the meadow last.
func breeders() -> Array[RefCounted]:
	return roster + Meadow.kaiju_in(self)


## Everyone alive that belongs here, wherever they are.
func living() -> Array[RefCounted]:
	return breeders() + Wilds.kaiju_in(self)


## "" when these two can breed, or the label key that says why not.
func breeding_block(a: RefCounted, b: RefCounted) -> String:
	if a == b:
		return "breed_same"
	var kin: String = kinship(a, b)
	if kin != "":
		return kin
	if Meadow.block(self, a, b) != "":
		return Meadow.block(self, a, b)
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
	return "" if breeders().any(func(other: RefCounted) -> bool: return breeding_block(kaiju, other) == "") else "breed_nobody"


func breed(a: RefCounted, b: RefCounted) -> bool:
	if breeding_block(a, b) != "":
		return false
	var child: RefCounted = Genome.breed(a.heritage(), b.heritage(), a.raised_fully(), b.raised_fully(), rng)
	for parent: RefCounted in [a, b]:
		if not Meadow.place_of(self, parent).is_empty():
			Meadow.bless(parent, child)
	eggs.append({"genome": child.snapshot(), "parents": [a.id, b.id], "days": Balance.integer("egg_days")})
	for parent: RefCounted in [a, b]:
		if parent in roster:
			parent.fatigue += Balance.integer("fatigue.breed")
		else:
			Meadow.laid(Meadow.place_of(self, parent))
	return true


## Browsing the same babies never advances the simulation generator.
func store_baby(slot: int) -> RefCounted:
	if slot < 0 or slot >= Balance.integer("store.count") or slot in sold:
		return null
	var stock := RandomNumberGenerator.new()
	stock.seed = hash([seed_value, day, "store", slot])
	return Kaiju.make(Genome.wild(stock), 0.0)


func buy_baby(slot: int) -> bool:
	var price: int = Balance.integer("store.price")
	if funds < price or room() == 0:
		return false
	var baby: RefCounted = store_baby(slot)
	if baby == null:
		return false
	funds -= price
	sold.append(slot)
	_join(baby)
	selected = baby.id
	return true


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
		if Champions.of(self) != "":
			_rivals[0] = Champions.dress(_rivals[0], Champions.of(self))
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
		Life.after_battle(kaiju, battle, mine.find(kaiju), false)
	if not battle.won:
		news.push_front({"text": "news_lost", "args": {"rank": rank + 1}, "id": 0})
		return battle
	for kaiju: RefCounted in mine:
		for stat in Genes.STATS:
			kaiju.genome.potential[stat] = mini(kaiju.genome.potential[stat] + int(Battle.data().win_potential), 100)
	var prize: String = prize_element()
	var amount: int = prize_amount()
	var champion: String = Champions.of(self)
	essence[prize] = essence.get(prize, 0) + amount
	news.push_front({"text": "news_won", "args": {"rank": rank + 1, "amount": amount, "element": Genes.element(prize).name}, "id": 0})
	if champion != "":
		news.push_front({"text": "news_champion_beaten", "args": {"name": Champions.one(champion).name, "line": Champions.one(champion).beaten}, "id": 0})
	rank += 1
	champion = Champions.of(self)
	if champion != "":
		news.push_front({"text": "news_champion_back" if Champions.is_back(self) else "news_champion", "args": {"name": Champions.one(champion).name, "line": Champions.one(champion).line}, "id": 0})
	return battle


## The essence the next rivals give up when beaten.
func prize_element() -> String:
	return Genes.makeup(rivals()[0].element())[0]


## How much of it: more from a named rival.
func prize_amount() -> int:
	return int(Battle.data().win_essence) * (int(Champions.data().prize) if Champions.of(self) != "" else 1)


# --- the night ---

func next_day() -> void:
	loaded_today = false
	news.clear()
	# Fighting or breeding since it was picked may have worn one out.
	party = party.filter(func(id: int) -> bool: return rampage_block(find(id)) == "")
	# So is who watches tonight, and everyone's company, before anyone tires.
	var watching: Array[RefCounted] = Raid.guards(self)
	var together: Array = roster.map(func(kaiju: RefCounted) -> Dictionary: return company(kaiju, kaiju.job))
	Facilities.prepare_lessons(self, together)
	for i in range(roster.size()):
		if roster[i].id not in party:
			_spend_day(roster[i], together[i])
	Facilities.finish_day(self)
	_rampage()
	_raid(watching)
	for kaiju in roster:
		_grow_up(kaiju)
		_perhaps_turn(kaiju)
		_perhaps_grow(kaiju)
		_perhaps_evolve(kaiju)
	Wilds.night(self)
	Meadow.night(self)
	party.clear()
	district = 0
	day += 1
	var waiting: Array[Dictionary] = []
	for egg in eggs:
		egg.days -= 2 if rng.randf() * 100.0 < Machines.value(self, "nest") else 1
		if egg.days > 0:
			waiting.append(egg)
			continue
		var child: RefCounted = Kaiju.make(Genome.from_snapshot(egg.genome), 0.0)
		child.parents.assign(egg.parents)
		child.blood = bloodline
		_join(child)
		_tell("news_hatched", {"name": child.genome.name, "species": child.species()}, child.id)
		_read_child(child)
		var kin: String = Legends.species_of(child.genome)
		if kin != "":
			_first(["species", kin], float(Legends.data().species_first), Legends.one(kin).species)
	eggs = waiting
	sold.clear()


## What a child gives away about its parents, as news.
func _read_child(child: RefCounted) -> void:
	for one: Dictionary in Knowledge.read_child(self, child):
		_tell("news_carried", {"name": one.parent.genome.name, "child": child.genome.name, "child_id": child.id,
			"gene": Genes.element(one.gene).name if one.slot == "element" else "%s: %s" % [Genes.slot_name(one.slot), Genes.part_name(one.slot, one.gene)]}, one.parent.id)


func _spend_day(kaiju: RefCounted, beside: Dictionary) -> void:
	var job: String = kaiju.job
	if too_tired(kaiju, job):
		_tell("news_exhausted", {"name": kaiju.genome.name}, kaiju.id)
		job = "rest"
	Life.count(kaiju, Life.DAY + job)
	if kaiju.job in Machines.FACILITIES:
		Facilities.spend(self, kaiju, beside)
		return
	if beside.partner != null and job in Genes.STATS:
		Life.count(kaiju, Life.COMPANY)
	if job in Genes.STATS:
		var before: int = kaiju.stat_value(job)
		var peaked: bool = kaiju.has_peaked()
		kaiju.train(job, beside.worth)
		_tell("news_trained", {"name": kaiju.genome.name, "stat": Genes.data().stats[job], "gain": kaiju.stat_value(job) - before}, kaiju.id)
		var taste: String = Knowledge.try_out(kaiju, job)
		if taste != "":
			_tell("news_" + taste, {"name": kaiju.genome.name, "stat": Genes.data().stats[job]}, kaiju.id)
		if kaiju.has_peaked() and not peaked:
			_tell("news_peaked", {"name": kaiju.genome.name}, kaiju.id)
		if beside.partner != null:
			_expose(kaiju, beside.partner.element(), Balance.number("essence.from.spar"))
	if job == Raid.WATCH:
		# Watching tires nobody; a raid does.
		if day != raid_day:
			kaiju.learn(float(Raid.data().insight.watch))
			_tell("news_watched", {"name": kaiju.genome.name}, kaiju.id)
	elif job == "rest":
		kaiju.fatigue = maxi(kaiju.fatigue - rest_worth(kaiju), 0)
	else:
		kaiju.fatigue = mini(kaiju.fatigue + cost_of(kaiju, job) + int(beside.tires), 100)


func _grow_up(kaiju: RefCounted) -> void:
	kaiju.age += 1
	if not kaiju.is_adult():
		# Snapped, so ten tenths make exactly one.
		kaiju.growth = minf(snappedf(kaiju.growth + Balance.number("growth_per_day"), 0.001), 1.0)
		if kaiju.is_adult():
			_tell("news_grown", {"name": kaiju.genome.name}, kaiju.id)
			_read_child(kaiju)
			if kaiju.power() != "":
				news.push_front({"text": "news_power", "args": {"name": kaiju.genome.name, "power": Powers.title(kaiju.power(), kaiju.element())}, "id": kaiju.id})
				_first_power(kaiju)


## What it is made of may have moved far enough to make it something else.
func _perhaps_turn(kaiju: RefCounted) -> void:
	var was: String = Genes.element(kaiju.element()).name
	var what: String = Attune.night(kaiju, kaiju.id not in party and (kaiju.job in ["rest", "spa"] or Machines.worth(self, "heals", kaiju.job) > 0.0), rng)
	if what == "":
		return
	var now: String = kaiju.element()
	if what == "turned" and Genes.makeup(now).size() > 1:
		_first(["element", now], float(Realm.data().first_form), Genes.element(now).name)
	if what == "turned":
		_first_power(kaiju)
	news.push_front({"text": "news_" + what, "args": {"name": kaiju.genome.name, "species": kaiju.species(), "was": was, "element": Genes.element(now).name}, "id": kaiju.id})


## Its life may give it a part, or wake the organ that slept in it.
func _perhaps_grow(kaiju: RefCounted) -> void:
	var part: Dictionary = Growth.night(kaiju, rng)
	if not part.is_empty():
		news.push_front({"text": "news_grew_" + part.part, "args": {"name": kaiju.genome.name}, "id": kaiju.id})
	if Growth.wakes(kaiju, false, rng):
		_tell_woken(kaiju)


func _tell_woken(kaiju: RefCounted) -> void:
	news.push_front({"text": "news_woken", "args": {"name": kaiju.genome.name, "part": Genes.part_name(Powers.SLOT, kaiju.second_organ())}, "id": kaiju.id})
	_first_power(kaiju)


## Nobody decides when a kaiju evolves: any night that its training is enough,
## it may, into one of the forms open to it.
func _perhaps_evolve(kaiju: RefCounted) -> void:
	var open: Array[String] = kaiju.next_forms().filter(kaiju.can_evolve)
	if kaiju.can_ascend():
		_perhaps_ascend(kaiju)
		return
	if not open.is_empty() and rng.randf() < kaiju.evolve_chance():
		take_a_form(kaiju)


## Evolves it now, into one of the forms open to it.
func take_a_form(kaiju: RefCounted) -> void:
	var open: Array[String] = kaiju.next_forms().filter(kaiju.can_evolve)
	# A rare form never loses to a common one.
	var rare: Array[String] = open.filter(Genes.is_rare)
	if not rare.is_empty():
		open = rare
	# Nor one that asks for an element and a power to one that asks for less.
	var hidden: Array[String] = open.filter(Genes.is_hidden)
	if not hidden.is_empty():
		open = hidden
	evolve(kaiju, open[rng.randi_range(0, open.size() - 1)])
	news.push_front({"text": "news_evolved", "args": {"name": kaiju.genome.name, "species": kaiju.species()}, "id": kaiju.id})


func _perhaps_ascend(kaiju: RefCounted) -> void:
	if rng.randf() < kaiju.evolve_chance():
		break_through(kaiju)


## Into the next realm now, with all that comes of it.
func break_through(kaiju: RefCounted) -> void:
	var gift: String = Realm.random_gift(kaiju, rng)
	var called: Dictionary = Growth.called_for(kaiju)
	var before: int = kaiju.grown.size()
	var legend: String = Legends.ready(self, kaiju)
	kaiju.ascend(gift)
	for one: Dictionary in kaiju.grown.slice(before):
		var chosen: bool = one.part == called.get("part", "") and one.slot == called.slot
		news.push_front({"text": "news_grew_" + one.part if chosen else "news_grew_blind", "args": {"name": kaiju.genome.name, "slot": Genes.slot_name(one.slot), "part": Genes.part_name(one.slot, one.part)}, "id": kaiju.id})
	if Growth.wakes(kaiju, true, rng):
		_tell_woken(kaiju)
	if legend != "":
		_become_legend(kaiju, legend)
	_first(["realm", str(kaiju.realm)], float(Realm.data().first_realm), "Realm %d" % kaiju.realm)
	_first([kaiju.element(), kaiju.form(), str(kaiju.realm)], float(Realm.data().first_form), kaiju.species())
	news.push_front({"text": "news_realm", "args": {"name": kaiju.genome.name, "species": kaiju.species(), "gift": Realm.data().gifts[gift].name}, "id": kaiju.id})


func _become_legend(kaiju: RefCounted, legend: String) -> void:
	var is_first: bool = "legend:" + legend not in firsts
	var was: String = kaiju.species()
	Legends.become(kaiju, legend)
	_first(["legend", legend], float(Legends.data().first), Legends.one(legend).name)
	news.push_front({"text": "news_legend_first" if is_first else "news_legend", "args": {"name": kaiju.genome.name, "was": was, "legend": Legends.one(legend).name, "verse": Legends.one(legend).verse}, "id": kaiju.id})


## The party's day in the city: growth, essence and pay.
func _rampage() -> void:
	report = {}
	worked = ""
	if party.is_empty():
		return
	var where: Dictionary = offers()[district]
	worked = where.id
	var thanks: Array = Rampage.district(where.id).thanks
	report = {"district": where.id, "element": where.element, "amount": 0, "paid": 0, "thanks": thanks[day % thanks.size()], "tales": [],
		"crew": party.map(func(id: int) -> RefCounted: return Kaiju.from_snapshot(find(id).snapshot()))}
	for id in party:
		var kaiju: RefCounted = find(id)
		kaiju.learn(float(Raid.data().insight.rampage))
		Life.count(kaiju, Life.RAMPAGE + where.id)
		report.tales.append({"id": kaiju.id, "name": kaiju.genome.name, "gained": Rampage.grow(kaiju, where.id, rng)})
		report.paid += Rampage.pay(kaiju, where.id)
		_expose(kaiju, where.element, Balance.number("essence.from.rampage"))
		var finds: float = Parts.worth(kaiju.working(), "find")
		report.amount += 2 if rng.randf() < float(Rampage.data().extra_chance) + finds else 1
		kaiju.fatigue = mini(kaiju.fatigue + roundi(float(Rampage.district(where.id).fatigue) * Parts.worth(kaiju.working(), "rampage")), 100)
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
	damaged = ""
	if day != raid_day:
		return
	var against: Array[RefCounted] = raiders()
	raid_report = {"battle": null, "guards": guards, "raiders": against, "won": false, "element": Genes.makeup(against[0].element())[0], "amount": 0,
		"lost": 0, "egg": false, "fallen": [], "beaten": "", "worth": 0.0}
	if not guards.is_empty():
		var battle: RefCounted = Battle.between(guards, against, rng.randi(), Raid.held_up(self))
		raid_report.battle = battle
		Knowledge.watch(self, guards + against)
		raid_report.won = battle.won
		# As they went in, to watch it again.
		raid_report.guards = guards.map(func(kaiju: RefCounted) -> RefCounted: return kaiju.from_snapshot(kaiju.snapshot()))
		for i in range(guards.size()):
			_expose_to_foes(guards[i], battle, i, Balance.number("essence.from.raid"))
			Life.after_battle(guards[i], battle, i, true)
			_after_raid(guards[i], battle.fighters[i].health <= 0.0, battle.won)
	if raid_report.won:
		_win_raid(against[0])
	else:
		_plunder()
		# Survivors can still turn the raiders aside from the city.
		if raid_report.fallen.size() == guards.size():
			var districts: Array = Rampage.data().districts.keys()
			districts.erase(report.get("district", ""))
			damaged = districts[hash([seed_value, day, "damage"]) % districts.size()]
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
		raid_report.fallen.append(kaiju.id)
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


# --- the save (see run_save.gd) ---

func snapshot() -> Dictionary:
	return RunSave.snapshot(self)


static func from_snapshot(data: Dictionary) -> RefCounted:
	return RunSave.from_snapshot(data)


static func problems(data: Dictionary) -> Array[String]:
	return RunSave.problems(data)
