extends RefCounted
## What two kaiju would pass on to a child, side by side, as far as is known.
## Where they agree on everything there is one line for both. No odds.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")
const Icon = preload("res://scripts/presentation/ui/icon.gd")
const SMALL: int = 18
const TITLE: float = 84.0
const COLUMN: float = 176.0


static func fill(into: VBoxContainer, run: RefCounted, a: RefCounted, b: RefCounted) -> void:
	var names: Dictionary = {a.id: Style.resident(a, run.living()), b.id: Style.resident(b, run.living())}
	var heading: Label = Style.ui.wrapped(Text.format("plan_title", {"a": names[a.id], "b": names[b.id]}), 22, Style.palette.accent)
	heading.custom_minimum_size.x = TITLE + 2.0 * COLUMN + 20.0
	into.add_child(heading)
	_note(into, Text.label("plan_hint"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	into.add_child(grid)
	grid.add_child(_cell("", TITLE))
	for one: RefCounted in [a, b]:
		grid.add_child(_cell(Style.compact(names[one.id], 22, COLUMN), COLUMN, Style.palette.accent, 22))
	var both: Array[Dictionary] = [Knowledge.passes_on(run, a), Knowledge.passes_on(run, b)]
	for slot: String in ["element"] + Genes.SLOTS + Genes.RARE:
		if slot in Genes.RARE and both.all(func(side: Dictionary) -> bool: return _is_plain(side[slot], slot)):
			continue
		grid.add_child(_cell(Text.label("lab_element") if slot == "element" else Genes.slot_name(slot), TITLE, Style.palette.muted))
		for side: Dictionary in both:
			grid.add_child(_genes(slot, side[slot], run))
	_note(into, Text.label("plan_potential"))
	var measured: bool = Knowledge.SCALES in run.machines
	var stats := GridContainer.new()
	stats.columns = 3 if not measured else 5
	stats.add_theme_constant_override("h_separation", 10)
	into.add_child(stats)
	stats.add_child(_cell("", TITLE - 30.0))
	if not measured:
		for one: RefCounted in [a, b]:
			stats.add_child(_cell(Text.label(Knowledge.word(Knowledge.overall(one.genome))), COLUMN))
		return
	for stat in Genes.STATS:
		stats.add_child(Icon.of(stat, 22.0))
	for one: RefCounted in [a, b]:
		stats.add_child(_cell(Style.compact(names[one.id], SMALL, TITLE + 10.0), TITLE + 10.0, Style.palette.muted))
		for stat in Genes.STATS:
			var better: bool = one.genome.potential[stat] >= (b if one == a else a).genome.potential[stat]
			stats.add_child(_cell(str(one.genome.potential[stat]), 60.0, Style.palette.good if better else Style.palette.text))


static func _note(into: VBoxContainer, text: String) -> void:
	var line: Label = Style.ui.wrapped(text, SMALL, Style.palette.muted)
	line.custom_minimum_size.x = TITLE + 2.0 * COLUMN + 20.0
	into.add_child(line)


static func _cell(text: String, wide: float, colour: Variant = null, size: int = SMALL) -> Label:
	var label: Label = Style.ui.label(text, size, colour)
	label.custom_minimum_size.x = wide
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return label


## Nothing rare, or nothing that can be told.
static func _is_plain(row: Dictionary, slot: String) -> bool:
	return (row.shown + row.hidden).all(func(id: String) -> bool: return id == "none") and (slot == "species" or not row.unknown or slot not in Genes.INNER)


static func _genes(slot: String, row: Dictionary, run: RefCounted) -> VBoxContainer:
	var box: VBoxContainer = Style.ui.vbox(0)
	box.custom_minimum_size.x = COLUMN
	var shown: Array = row.shown.filter(func(id: String) -> bool: return id != "none" or row.shown.size() == 1)
	for i in range(shown.size()):
		var line: HBoxContainer = Style.ui.hbox(6)
		if slot == "element":
			line.add_child(Icon.of(shown[i], 20.0))
		line.add_child(_cell(_title(slot, shown[i], run), 0.0, Style.palette.text if i == 0 else Style.palette.muted, 20 if i == 0 else SMALL))
		# A species that cannot be known is not hinted at.
		if i == 0 and row.unknown and slot not in Genes.RARE:
			line.add_child(_cell("?", 0.0, Style.palette.accent, 20))
		box.add_child(line)
	for id: String in row.hidden:
		if id not in row.shown and id != "none":
			box.add_child(_cell(Text.format("plan_carried", {"part": _title(slot, id, run)}), 0.0, Style.palette.good))
	return box


static func _title(slot: String, id: String, run: RefCounted) -> String:
	if slot == "element":
		return Genes.element(id).name
	if slot == Legends.SLOT and id != Legends.NONE:
		return Legends.one(id).species if "species:" + id in run.firsts else Text.label("genes_unknown_species")
	return Genes.part_name(slot, id)
