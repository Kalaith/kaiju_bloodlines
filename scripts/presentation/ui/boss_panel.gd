extends "res://scripts/presentation/ui/notice.gd"
## A named boss before it attacks: how it looks, what makes it dangerous, how it
## can be beaten and how tonight's Watch would fare. The World Eater is on the
## calendar from the first day, but nothing is known of it until it is sighted.
## Also asks whether to call the World Eater back for another try.
const Boss = preload("res://scripts/rules/boss.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Portraits = preload("res://scripts/presentation/kaiju/portraits.gd")
const WIDE: float = 620.0
const PICTURE: float = 440.0


func _init(owner_screen: Control, source: Control, night: int) -> void:
	super(owner_screen, source)
	var run: RefCounted = screen.main.run
	var asks: bool = Boss.offer(run) == night
	var id: String = Boss.data().goal if asks else Boss.on(run, night)
	var how: Dictionary = Boss.one(id)
	var seen: bool = asks or (night == Boss.next_night(run) and Boss.is_seen(run))
	var row: HBoxContainer = Style.ui.hbox(26)
	body.add_child(row)
	if seen:
		_picture(row, id)
	var column: VBoxContainer = Style.ui.vbox(10)
	row.add_child(column)
	column.add_child(Style.ui.heading(how.name, 56))
	words("%s · %s" % [how.title, Text.format("boss_when", {"day": night, "when": Text.due(night - run.day)})], WIDE, 24, Style.palette.warn, column)
	if asks:
		words(Text.format("boss_again", {"day": night}), WIDE, 23, Style.palette.text, column)
	elif not seen:
		words(Text.format("boss_goal", {"name": how.name, "day": night}), WIDE, 23, Style.palette.text, column)
		words(Text.format("boss_unseen", {"days": int(Boss.data().warning)}), WIDE, 23, Style.palette.muted, column)
	else:
		words(how.sighting, WIDE, 23, Style.palette.text, column)
	if seen:
		_describe(column, run, how, night)
	if asks:
		offer("boss_accept", _answer.bind(true))
		offer("boss_decline", _answer.bind(false))
		offer("boss_later", Callable(), true)
	else:
		offer("boss_done", Callable(), true)


func _picture(row: Container, id: String) -> void:
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2.ONE * PICTURE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	var portraits := Portraits.new()
	add_child(portraits)
	portraits.ready.connect(portraits.ask.bind(Boss.make(id), face, false), CONNECT_DEFERRED)


func _describe(column: Container, run: RefCounted, how: Dictionary, night: int) -> void:
	var team: Array[RefCounted] = Boss.company(Boss.data().goal) if Boss.offer(run) == night else Boss.team(run, night)
	words(Text.format("boss_danger", {"text": how.danger}), WIDE, 23, Style.palette.bad, column)
	words(Text.format("boss_weakness", {"text": how.weakness}), WIDE, 23, Style.palette.good, column)
	var who: Array = team.map(func(one: RefCounted) -> String:
		return Text.format("boss_line", {"name": one.genome.name, "element": Genes.element(one.element()).name, "strength": Style.short(one.strength())}))
	words("\n".join(who), WIDE, 22, Style.palette.text, column)
	var guards: Array[RefCounted] = Raid.guards(run)
	if guards.is_empty():
		words(Text.label("boss_no_watch"), WIDE, 22, Style.palette.muted, column)
		return
	var risks: Array[float] = Raid.risks(run, guards, team)
	var lines: Array[String] = [Text.label("boss_watch")]
	for i in range(guards.size()):
		lines.append(Text.format("boss_risk", {"name": Style.resident(guards[i], run.living()), "strength": Style.short(guards[i].strength()), "risk": Style.percent(risks[i])}))
	words("\n".join(lines), WIDE, 22, Style.palette.warn, column)


func _answer(yes: bool) -> void:
	var run: RefCounted = screen.main.run
	if yes:
		Boss.accept(run)
	else:
		Boss.decline(run)
	screen.main.save()
	screen._done("next")
