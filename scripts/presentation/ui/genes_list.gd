extends RefCounted
## A kaiju's genes, shown and hidden, with where each came from, and its
## growth potential.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Genes = preload("res://scripts/rules/genes.gd")

const SMALL: int = 20


static func fill(into: VBoxContainer, genome: RefCounted) -> void:
	for child in into.get_children():
		into.remove_child(child)
		child.queue_free()
	into.add_child(Style.ui.label(Text.label("lab_genes"), 28, Style.palette.accent))
	for slot: String in Genes.SLOTS + ["element"]:
		var pair: Array = genome.element if slot == "element" else genome.slots[slot]
		var names: Array = pair.map(func(id: String) -> String:
			return Genes.element(id).name if slot == "element" else Genes.part_name(slot, id))
		var row: HBoxContainer = Style.ui.hbox(8)
		var title: Label = Style.ui.label(Text.label("lab_element") if slot == "element" else Genes.slot_name(slot), SMALL, Style.palette.muted)
		title.custom_minimum_size.x = 92
		row.add_child(title)
		row.add_child(Style.ui.label(names[0], 22))
		row.add_child(Style.ui.spacer())
		var origin: String = genome.origins.get(slot, "")
		if origin == "mutation" or origin.ends_with("hidden"):
			row.add_child(Style.ui.label(Text.label("lab_mutation" if origin == "mutation" else "lab_throwback"), SMALL, Style.palette.good))
		elif origin.ends_with("acquired"):
			row.add_child(Style.ui.label(Text.label("lab_acquired"), SMALL, Style.palette.accent))
		into.add_child(row)
		if names[0] != names[1]:
			var hidden: Label = Style.ui.label(Text.format("lab_hidden", {"part": names[1]}), 18, Style.palette.muted)
			hidden.custom_minimum_size.x = 356
			hidden.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var indent := MarginContainer.new()
			indent.add_theme_constant_override("margin_left", 100)
			indent.add_child(hidden)
			hidden.custom_minimum_size.x = 250
			into.add_child(indent)
	into.add_child(Style.ui.label(Text.label("lab_potential"), 28, Style.palette.accent))
	for stat in Genes.STATS:
		var row: HBoxContainer = Style.ui.hbox(8)
		var title: Label = Style.ui.label(Genes.data().stats[stat], SMALL, Style.palette.muted)
		title.custom_minimum_size.x = 110
		row.add_child(title)
		var meter: ProgressBar = Style.ui.meter(genome.potential[stat], 100, 190, Style.palette.accent)
		meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(meter)
		row.add_child(Style.ui.label(str(genome.potential[stat]), SMALL))
		into.add_child(row)
