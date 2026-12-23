extends RefCounted
## A kaiju's genes, shown and hidden, with where each came from, and its
## growth potential: as much of it as is known. The lab at the title knows all.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")

const Legends = preload("res://scripts/rules/legends.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Knowledge = preload("res://scripts/rules/knowledge.gd")

const Icon = preload("res://scripts/presentation/ui/icon.gd")

const SMALL: int = 20


## `hides` says of a slot whether its hidden gene is unknown; `measured` whether
## potential is known in numbers, `awake` whether what is inside it is known.
## `now` is what it has in each slot today, and `seen` what has been seen in a
## fight, without which nobody knows what a part does (null: everything).
## `firsts` names the species that were ever seen (null: all).
static func fill(into: VBoxContainer, genome: RefCounted, hides: Callable = Callable(), measured: bool = true, awake: bool = true,
		now: Dictionary = {}, seen: Variant = null, firsts: Variant = null) -> void:
	for child in into.get_children():
		into.remove_child(child)
		child.queue_free()
	into.add_child(Style.ui.label(Text.label("lab_genes"), 28, Style.palette.accent))
	# With nothing known at all, once is enough to say so.
	var blank: bool = hides.is_valid() and (Genes.SLOTS + ["element"]).all(hides)
	for slot: String in Genes.SLOTS + Genes.RARE + ["element"]:
		if slot == Legends.SLOT:
			_tell_species(into, genome, hides, firsts)
			continue
		var pair: Array = genome.element if slot == "element" else genome.slots[slot]
		if slot in Genes.RARE and slot not in Genes.INNER and _is_plain(slot, pair, hides, now):
			continue
		var names: Array = pair.map(func(id: String) -> String:
			return Genes.element(id).name if slot == "element" else Genes.part_name(slot, id))
		var row: HBoxContainer = Style.ui.hbox(8)
		var title: Label = Style.ui.label(Text.label("lab_element") if slot == "element" else Genes.slot_name(slot), SMALL, Style.palette.muted)
		title.custom_minimum_size.x = 92
		row.add_child(title)
		if slot in Genes.INNER and not awake:
			row.add_child(Style.ui.label(Text.label("genes_asleep"), SMALL, Style.palette.muted))
			into.add_child(row)
			continue
		if slot == "element":
			row.add_child(Icon.of(pair[0], 22.0))
		row.add_child(Style.ui.label(names[0], 22))
		row.add_child(Style.ui.spacer())
		var origin: String = genome.origins.get(slot, "")
		if origin == "mutation" or origin.ends_with("hidden"):
			row.add_child(Style.ui.label(Text.label("lab_mutation" if origin == "mutation" else "lab_throwback"), SMALL, Style.palette.good))
		elif origin.ends_with("acquired"):
			row.add_child(Style.ui.label(Text.label("lab_acquired"), SMALL, Style.palette.accent))
		into.add_child(row)
		_tell_effect(into, slot, genome, now, seen)
		var unknown: bool = hides.is_valid() and hides.call(slot)
		if (unknown and not blank) or (not unknown and names[0] != names[1]):
			var hidden: Label = Style.ui.label(Text.label("genes_unknown") if unknown else Text.format("lab_hidden", {"part": names[1]}), 18, Style.palette.muted)
			hidden.custom_minimum_size.x = 356
			hidden.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var indent := MarginContainer.new()
			indent.add_theme_constant_override("margin_left", 100)
			indent.add_child(hidden)
			hidden.custom_minimum_size.x = 250
			into.add_child(indent)
	if blank:
		var note: Label = Style.ui.wrapped(Text.label("genes_all_unknown"), SMALL, Style.palette.muted)
		note.custom_minimum_size.x = 356
		into.add_child(note)
	into.add_child(Style.ui.label(Text.label("lab_potential"), 28, Style.palette.accent))
	for stat in Genes.STATS:
		var row: HBoxContainer = Style.ui.hbox(8)
		var title: Label = Style.ui.label(Genes.data().stats[stat], SMALL, Style.palette.muted)
		title.custom_minimum_size.x = 96
		row.add_child(Icon.of(stat, 20.0))
		row.add_child(title)
		if not measured:
			row.add_child(Style.ui.label(Text.label(Knowledge.word(genome.potential[stat])), SMALL))
			into.add_child(row)
			continue
		var meter: ProgressBar = Style.ui.meter(genome.potential[stat], 100, 190, Style.palette.accent)
		meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(meter)
		row.add_child(Style.ui.label(str(genome.potential[stat]), SMALL))
		into.add_child(row)


## Its species, or one it only carries, if that can be known at all.
static func _tell_species(into: VBoxContainer, genome: RefCounted, hides: Callable, firsts: Variant) -> void:
	var kin: String = Legends.species_of(genome)
	var carried: Array = genome.slots[Legends.SLOT].filter(func(id: String) -> bool: return id != Legends.NONE)
	if carried.is_empty() or (kin == "" and hides.is_valid() and hides.call(Legends.SLOT)):
		return
	var named: bool = kin != "" or firsts == null or "species:" + carried[0] in firsts
	var row: HBoxContainer = Style.ui.hbox(8)
	var title: Label = Style.ui.label(Genes.slot_name(Legends.SLOT), SMALL, Style.palette.muted)
	title.custom_minimum_size.x = 92
	row.add_child(title)
	var what: String = Legends.one(carried[0]).species if named else Text.label("genes_unknown_species")
	row.add_child(Style.ui.label(what if kin != "" else Text.format("genes_carries", {"species": what}), 22 if kin != "" else SMALL, Style.palette.accent))
	into.add_child(row)


## Nothing rare to tell of, which is so for most: then the row is left out.
static func _is_plain(slot: String, pair: Array, hides: Callable, now: Dictionary) -> bool:
	var unknown: bool = hides.is_valid() and hides.call(slot)
	return pair[0] == "none" and now.get(slot, "none") == "none" and (unknown or pair[1] == "none")


## What the part in a slot does, or the one that has taken its place since.
static func _tell_effect(into: VBoxContainer, slot: String, genome: RefCounted, now: Dictionary, seen: Variant) -> void:
	if not Parts.data().has(slot):
		return
	var part: String = now.get(slot, genome.part(slot))
	var known: bool = seen == null or Knowledge.part_key(slot, part) in seen
	var told: String = Parts.one(slot, part).text if known else ""
	if part != genome.part(slot):
		told = Text.format("genes_now", {"part": Genes.part_name(slot, part), "text": told}).strip_edges()
	if told == "":
		return
	var line: Label = Style.ui.wrapped(told, 18, Style.palette.text)
	# Wide enough for one line, as the page is as tall as the screen allows.
	line.custom_minimum_size.x = 500
	into.add_child(line)
