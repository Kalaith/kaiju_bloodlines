extends RefCounted
## The night attackers come: whoever stands watch fights them and may die of it,
## and what winning or losing does to the paddock and the city. When they come
## and who they are is raid.gd's.
## Rules code: no scene tree, no Time and no global randomness.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Leaving = preload("res://scripts/rules/leaving.gd")
const Life = preload("res://scripts/rules/life.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const WildEggs = preload("res://scripts/rules/wild_eggs.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")


static func pass_by(run: RefCounted, guards: Array[RefCounted]) -> void:
	run.raid_report = {}
	run.damaged = ""
	if run.day != run.raid_day:
		return
	var against: Array[RefCounted] = run.raiders()
	var boss: String = Boss.on(run, run.day)
	var report: Dictionary = {"boss": boss, "battle": null, "guards": guards, "raiders": against, "won": false, "element": Genes.makeup(against[0].element())[0], "amount": 0,
		"lost": 0, "egg": false, "fallen": [], "beaten": "", "worth": 0.0}
	run.raid_report = report
	if not guards.is_empty():
		_fight(run, guards, against)
	if report.won:
		_win(run, against[0])
	else:
		_plunder(run)
		# Survivors can still turn the raiders aside from the city.
		if report.fallen.size() == guards.size():
			var districts: Array = Rampage.data().districts.keys()
			districts.erase(run.report.get("district", ""))
			run.damaged = districts[hash([run.seed_value, run.day, "damage"]) % districts.size()]
		for exile: Dictionary in run.exiles:
			if exile.kaiju.id == run.raid_exile:
				exile.back = run.day + 1
	if boss != "":
		Boss.settle(run, boss, report.won)
	Raid.plan(run)


static func _fight(run: RefCounted, guards: Array[RefCounted], against: Array[RefCounted]) -> void:
	var report: Dictionary = run.raid_report
	var battle: RefCounted = Battle.between(guards, against, run.rng.randi(), Raid.held_up(run))
	report.battle = battle
	Knowledge.watch(run, guards + against)
	report.won = battle.won
	# As they went in, to watch it again.
	report.guards = guards.map(func(kaiju: RefCounted) -> RefCounted: return kaiju.from_snapshot(kaiju.snapshot()))
	for i in range(guards.size()):
		run._expose_to_foes(guards[i], battle, i, Balance.number("essence.from.raid"))
		Life.after_battle(guards[i], battle, i, true)
		if report.boss != "" and battle.won:
			Life.count(guards[i], Life.BOSSES_WON)
		_after(run, guards[i], battle.fighters[i].health <= 0.0, battle.won)


static func _after(run: RefCounted, kaiju: RefCounted, down: bool, won: bool) -> void:
	var rules: Dictionary = Raid.data()
	kaiju.fatigue = mini(kaiju.fatigue + Balance.integer("fatigue.watch"), 100)
	kaiju.learn(float(rules.insight.raid))
	var dies: bool = run.rng.randf() < float(rules.death_won if won else rules.death_lost)
	if down and dies and Leaving.block(run) == "":
		run.raid_report.fallen.append(kaiju.id)
		Leaving.fall(run, kaiju)


static func _win(run: RefCounted, leader: RefCounted) -> void:
	var report: Dictionary = run.raid_report
	# The ladder of ordinary raids is climbed by them alone.
	if report.boss == "":
		run.raid_rank += 1
	report.amount = int(Raid.data().win_essence if report.boss == "" else Boss.data().essence)
	run.essence[report.element] = run.essence.get(report.element, 0) + report.amount
	for i in range(run.exiles.size()):
		if run.exiles[i].kaiju.id == run.raid_exile:
			run.exiles.remove_at(i)
			WildEggs.beaten(run, leader.id)
			report.beaten = leader.genome.name
			report.worth = float(Raid.data().exile.beaten) * (1 + leader.realm)
			run.bloodline *= 1.0 + report.worth
			break


## Nobody stopped them: part of all essence is gone, and an egg.
static func _plunder(run: RefCounted) -> void:
	for element: String in run.essence:
		var taken: int = ceili(run.essence[element] * float(Raid.data().loot))
		run.essence[element] -= taken
		run.raid_report.lost += taken
	if not run.eggs.is_empty():
		run.eggs.remove_at(run.rng.randi_range(0, run.eggs.size() - 1))
		run.raid_report.egg = true
