extends PanelContainer
## The day out: while someone stands at the gate, the districts to choose
## from; the morning after, what they brought home. Hidden otherwise. It asks
## the play screen to act and registers its buttons there.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Attune = preload("res://scripts/rules/attune.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")

const Icon = preload("res://scripts/presentation/ui/icon.gd")

const SMALL: int = 20
const WIDE: float = 800.0

var screen: Control
var _box: VBoxContainer


func _init(owner_screen: Control) -> void:
	screen = owner_screen
	add_theme_stylebox_override("panel", Style.ui.panel_box(0.92, 14))
	_box = Style.ui.vbox(6)
	add_child(_box)


func fill(run: RefCounted) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	visible = not run.party.is_empty() or not run.report.is_empty()
	if not run.party.is_empty():
		_fill_districts(run)
	elif visible:
		_fill_report(run)


func _fill_districts(run: RefCounted) -> void:
	var offers: Array[Dictionary] = run.offers()
	var names: Array = run.party.map(func(id: int) -> String: return run.find(id).genome.name)
	_line(Text.format("rampage_title", {"names": ", ".join(names)}), Style.palette.accent, 24)
	var row: HBoxContainer = Style.ui.hbox(8)
	_box.add_child(row)
	for i in range(offers.size()):
		var where: Dictionary = Rampage.district(offers[i].id)
		var hurt: Array = run.party.map(run.find).filter(func(one: RefCounted) -> bool: return Attune.harm(one, offers[i].element) > 0.0)
		var harm: String = "" if hurt.is_empty() else Text.format("rampage_harm", {"who": hurt[0].genome.name if hurt.size() == 1 else str(hurt.size())})
		var text: String = Text.format("rampage_district", {"name": where.name, "stat": Genes.data().stats[where.stat],
			"element": Genes.element(offers[i].element).name, "tires": int(where.fatigue), "harm": harm,
			"pay": run.party.reduce(func(sum: int, id: int) -> int: return sum + Rampage.pay(run.find(id), offers[i].id), 0)})
		var button: Button = Style.ui.button(text, screen._on_district.bind(i), i == run.district, SMALL)
		button.custom_minimum_size = Vector2((WIDE - 16) / 3.0, 100)
		Icon.onto(button, offers[i].element, 26.0, null, true)
		if i == run.district:
			var check: Control = Icon.of("assigned", 22.0, Style.palette.good)
			check.name = "Assigned"
			check.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(check)
			check.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			check.offset_left = -32
			check.offset_right = -10
			check.offset_top = 10
			check.offset_bottom = 32
		row.add_child(button)
		screen.buttons["district_%d" % i] = button
	var target: Dictionary = Rampage.district(offers[run.district].id)
	_line(Text.format("rampage_assigned", {"name": target.name, "target": target.text}), Style.palette.good)
	_line(Text.label("rampage_hint"), Style.palette.muted)


func _fill_report(run: RefCounted) -> void:
	var report: Dictionary = run.report
	_line(Text.format("rampage_over", {"name": Rampage.district(report.district).name}), Style.palette.accent, 24)
	for tale: Dictionary in report.tales:
		if tale.gained.is_empty():
			_line(Text.format("rampage_tale", {"name": tale.name, "gains": Text.label("rampage_no_room")}))
			continue
		var gains: HBoxContainer = Style.ui.hbox(6)
		var who: Label = Style.ui.label(tale.name, SMALL)
		who.custom_minimum_size.x = 150
		gains.add_child(who)
		for stat: String in tale.gained:
			gains.add_child(Icon.of(stat, 22.0))
			var much: Label = Style.ui.label("+%d" % tale.gained[stat], SMALL)
			much.custom_minimum_size.x = 56
			gains.add_child(much)
		_box.add_child(gains)
	_line(report.thanks, Style.palette.muted)
	var row: HBoxContainer = Style.ui.hbox(12)
	_box.add_child(row)
	var loot: Label = Style.ui.wrapped(Text.format("rampage_loot", {"amount": report.amount, "element": Genes.element(report.element).name}) + " " + Text.format("rampage_paid", {"paid": Style.short(report.paid)}), SMALL, Style.palette.good)
	loot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(loot)
	var watch: Button = Style.ui.button(Text.label("rampage_watch"), screen.main.open_demolition, false, SMALL)
	watch.custom_minimum_size = Vector2(120, 42)
	row.add_child(watch)
	screen.buttons.report_watch = watch
	var done: Button = Style.ui.button(Text.label("rampage_done"), screen._on_report_read, false, SMALL)
	done.custom_minimum_size = Vector2(120, 42)
	row.add_child(done)
	screen.buttons.report = done


func _line(text: String, colour: Variant = null, size: int = SMALL) -> void:
	var label: Label = Style.ui.wrapped(text, size, Style.palette.text if colour == null else colour)
	label.custom_minimum_size.x = WIDE
	_box.add_child(label)
