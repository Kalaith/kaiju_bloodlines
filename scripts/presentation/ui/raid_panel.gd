extends PanelContainer
## While a raid is in sight and someone stands watch: which guard meets which
## raider, to swap them. The morning after: how it went and what it cost. Hidden
## otherwise. It asks the play screen to act and registers its buttons there.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const HallMeter = preload("res://scripts/presentation/ui/hall_meter.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")

const SMALL: int = 20
const WIDE: float = 800.0

var screen: Control
var _box: VBoxContainer
## The guard picked to be swapped, or 0.
var _swapping: int = 0
## The guards' risks, and a mark of all they follow from: working them out takes
## many battles.
var _risks: Array[float] = []
var _risks_of: int = 0


func _init(owner_screen: Control) -> void:
	screen = owner_screen
	add_theme_stylebox_override("panel", Style.ui.panel_box(0.92, 14))
	_box = Style.ui.vbox(6)
	add_child(_box)


func fill(run: RefCounted) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var report: Dictionary = run.raid_report
	var guards: Array[RefCounted] = Raid.guards(run)
	var planning: bool = report.is_empty() and run.party.is_empty() and Raid.is_near(run) and not guards.is_empty()
	visible = planning or not report.is_empty()
	if planning:
		_fill_plan(run, guards)
	elif visible:
		_fill_report(report, run.damaged, run.hall_report)
	# It must not keep the height of what it showed before.
	reset_size()


## A column for each fight: the guards in it, and below them whom they meet.
func _fill_plan(run: RefCounted, guards: Array[RefCounted]) -> void:
	var raiders: Array[RefCounted] = run.raiders()
	var ours: Array[int] = Battle.lanes(guards.size(), raiders.size())
	var others: Array[int] = Battle.lanes(raiders.size(), guards.size())
	var count: int = mini(guards.size(), raiders.size())
	if not guards.any(func(one: RefCounted) -> bool: return one.id == _swapping):
		_swapping = 0
	_work_out(run, guards)
	var boss: String = Boss.on(run, run.raid_day)
	_line(Text.label("raid_plan") if boss == "" else Text.format("boss_plan", {"name": Boss.one(boss).name}), Style.palette.accent, 24)
	var row: HBoxContainer = Style.ui.hbox(10)
	_box.add_child(row)
	var wide: float = (WIDE - 10.0 * (count - 1)) / count
	for lane in range(count):
		var column: VBoxContainer = Style.ui.vbox(4)
		row.add_child(column)
		var edges: Dictionary = {}
		for i in range(guards.size()):
			if ours[i] != lane:
				continue
			var id: int = guards[i].id
			var full: String = Style.resident(guards[i], run.living())
			var button: Button = Style.ui.button(Text.format("raid_guard", {"name": Style.compact(full, SMALL, wide - 74), "risk": Style.percent(_risks[i])}), _on_guard.bind(id), id == _swapping, SMALL)
			button.tooltip_text = full
			button.custom_minimum_size = Vector2(wide, 66)
			# With one fight there is nothing to swap.
			button.disabled = count == 1
			Icon.onto(button, guards[i].element(), 22.0)
			column.add_child(button)
			screen.buttons["guard_%d" % id] = button
			for j in range(raiders.size()):
				var edge: int = Battle.advantage(guards[i], raiders[j])
				if others[j] == lane and edge != 0:
					edges[Text.format("fight_strong" if edge > 0 else "fight_weak", {"element": Genes.element(guards[i].element()).name, "other": Genes.element(raiders[j].element()).name})] = edge
		for j in range(raiders.size()):
			if others[j] == lane:
				var line: String = Text.format("fight_line", {"name": raiders[j].genome.name, "species": raiders[j].species(), "strength": Style.short(raiders[j].strength())})
				_words(column, Text.format("fight_against", {"line": line}), Style.palette.text, wide)
		for text: String in edges:
			_words(column, text, Style.palette.good if edges[text] > 0 else Style.palette.bad, wide)
	if count > 1:
		_line(Text.label("fight_swap" if _swapping == 0 else "fight_swap_with"), Style.palette.muted if _swapping == 0 else Style.palette.warn)


func _work_out(run: RefCounted, guards: Array[RefCounted]) -> void:
	var mark: int = hash([run.raid_day, run.saved_on, run.raid_rank, run.raid_exile, run.roster.size(), Raid.held_up(run), guards.map(func(one: RefCounted) -> Dictionary: return one.snapshot())])
	if mark != _risks_of:
		_risks_of = mark
		_risks = Raid.risks(run, guards)


## The first click picks a guard, the second whom it trades with.
func _on_guard(id: int) -> void:
	if _swapping == 0 or _swapping == id:
		_swapping = id if _swapping == 0 else 0
	else:
		Raid.swap(screen.main.run, _swapping, id)
		_swapping = 0
	screen._done("guard_%d" % id)


func _words(into: Container, text: String, colour: Color, wide: float) -> void:
	var label: Label = Style.ui.wrapped(text, SMALL, colour)
	label.custom_minimum_size.x = wide
	into.add_child(label)


func _fill_report(report: Dictionary, damaged: String, hall: Dictionary) -> void:
	_line(headline(report), Style.palette.accent if report.won else Style.palette.bad, 24)
	var guards: Array[String] = guard_lines(report)
	for i in range(guards.size()):
		_line(guards[i], Style.palette.bad if i < report.fallen.size() else Style.palette.text)
	if report.boss != "" and report.won:
		_line(Boss.one(report.boss).beaten, Style.palette.text)
	if not report.won:
		_line(city_line(damaged), Style.palette.bad if damaged != "" else Style.palette.good)
	if report.beaten != "":
		_line(Text.format("raid_beaten", {"name": report.beaten, "worth": Style.percent(report.worth)}), Style.palette.good)
	if not hall.is_empty():
		_line(HallMeter.night_line(hall), Style.palette.good if hall.after >= hall.before else Style.palette.bad)
	var row: HBoxContainer = Style.ui.hbox(12)
	_box.add_child(row)
	var words: Label = Style.ui.wrapped(loot_line(report), SMALL, Style.palette.good if report.won else Style.palette.warn)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Without a width it is laid out a letter wide at first, and the panel stays that tall.
	words.custom_minimum_size.x = 420
	row.add_child(words)
	if report.battle != null:
		_button(row, "raid_watch", screen.main.open_raid)
	_button(row, "raid_done", screen._on_raid_read)


## How the night went, in one line. A boss is named.
static func headline(report: Dictionary) -> String:
	var how: String = "open" if report.battle == null else ("won" if report.won else "lost")
	return Text.label("raid_" + how) if report.boss == "" else Text.format("boss_" + how, {"name": Boss.one(report.boss).name})


## Both views use the final battle state and the night's deaths by ID.
static func guard_lines(report: Dictionary) -> Array[String]:
	# List deaths first so only those lines receive the warning colour.
	var lines: Array[String] = []
	var survivors: Array[String] = []
	for i in range(report.guards.size()):
		var guard: RefCounted = report.guards[i]
		if guard.id in report.fallen:
			lines.append(Text.format("raid_fallen", {"name": Style.resident(guard, report.guards)}))
		elif report.battle.fighters[i].health <= 0.0:
			survivors.append(Text.format("raid_survived", {"name": Style.resident(guard, report.guards)}))
	lines.append_array(survivors)
	if lines.is_empty() and report.battle != null:
		lines.append(Text.label("raid_all_home"))
	return lines


static func city_line(damaged: String) -> String:
	if damaged == "":
		return Text.label("raid_spared")
	return Text.format("raid_damage", {"name": Rampage.district(damaged).name})


static func loot_line(report: Dictionary) -> String:
	if report.won:
		var loot: Dictionary = {"amount": report.amount, "element": Genes.element(report.element).name}
		return Text.format("raid_loot", loot) if report.boss == "" else Text.format("boss_loot", loot.merged({"name": Boss.one(report.boss).name}))
	var losses: Array[String] = []
	if report.lost > 0:
		losses.append(Text.format("raid_taken", {"amount": report.lost}))
	if report.egg:
		losses.append(Text.label("raid_egg"))
	return Text.label("raid_nothing") if losses.is_empty() else " ".join(losses)


func _button(row: Container, key: String, action: Callable) -> void:
	var button: Button = Style.ui.button(Text.label(key), action, false, SMALL)
	button.custom_minimum_size = Vector2(120, 42)
	row.add_child(button)
	screen.buttons[key] = button


func _line(text: String, colour: Color, size: int = SMALL) -> void:
	var label: Label = Style.ui.wrapped(text, size, colour)
	label.custom_minimum_size.x = WIDE
	_box.add_child(label)
