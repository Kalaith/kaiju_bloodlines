extends Control
## The title: Continue (when there is a save), New game (pressed twice when it
## would replace a save), Settings, Credits and Quit (not on the web). Broken
## game data is listed here and keeps play shut. The screen only asks; `main`
## does the work.
const Confirm = preload("res://addons/hatchery/ui/confirm.gd")
const CreditsPage = preload("res://addons/hatchery/ui/credits_page.gd")
const Display = preload("res://addons/hatchery/settings/display.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const LabStage = preload("res://scripts/presentation/kaiju/lab_stage.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")

## Lines for the credits page, before Godot's licence.
const CREDITS: Array[String] = ["Bangers and Barlow • SIL Open Font License 1.1"]

var main: Node
var errors: Array[String] = []
var stage: LabStage
var _wait: float = 2.5
var _clock: float = 0.0
var _framed: bool = false


func _init(owner_main: Node, data_errors: Array[String]) -> void:
	main = owner_main
	errors = data_errors
	name = "TitleScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var harbor := TextureRect.new()
	harbor.texture = preload("res://assets/title/harbor.png")
	harbor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	harbor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(harbor)
	if errors.is_empty():
		_show_kaiju()
	else:
		Style.ui.backdrop(self)
	var column: VBoxContainer = Style.ui.vbox(18)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if errors.is_empty():
		# Beside whoever stands there, on something that keeps the words readable.
		var shade := TextureRect.new()
		var fade := GradientTexture2D.new()
		fade.gradient = Gradient.new()
		fade.gradient.colors = [Color(Style.palette.background, 0.42), Color(Style.palette.background, 0.0)]
		fade.gradient.offsets = [0.45, 1.0]
		shade.texture = fade
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.offset_right = -760
		add_child(shade)
		column.offset_left = 0
		column.offset_right = -1080
	add_child(column)
	var title: Label = Style.shadowed(Style.ui.heading(Text.label("game_title"), 104))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var tagline: Label = Style.ui.label(Text.label("game_tagline"))
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tagline)
	var gap := Control.new()
	gap.custom_minimum_size.y = 48.0
	column.add_child(gap)
	var playable: bool = errors.is_empty()
	if not playable:
		var report: Label = Style.ui.wrapped(Text.label("title_data_errors") + "\n" + "\n".join(errors.slice(0, 12)), -1, Style.palette.bad)
		report.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(report)
	var can_continue: bool = playable and SaveGame.exists()
	var continue_button: Button = _button(column, "title_continue", main.continue_game)
	continue_button.disabled = not can_continue
	var new_button: Button = _button(column, "title_new_game", Callable())
	new_button.disabled = not playable
	if can_continue:
		Confirm.press_twice(new_button, Text.label("title_new_confirm"), main.new_game)
	else:
		new_button.pressed.connect(main.new_game)
	_button(column, "title_lab", main.open_lab).disabled = not playable
	_button(column, "title_settings", main.open_settings)
	_button(column, "title_credits", _credits)
	if Display.can_quit():
		_button(column, "title_quit", func() -> void: get_tree().quit())
	var version: Label = Style.ui.utility(Text.format("title_version", {"version": str(ProjectSettings.get_setting("application/config/version"))}))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(version)
	(continue_button if can_continue else new_button).grab_focus.call_deferred()


func _credits() -> void:
	var page: CreditsPage = CreditsPage.open(self, Style.ui, CREDITS)
	page.notices = [
		["Bangers", FileAccess.get_file_as_string("res://assets/fonts/bangers/OFL.txt")],
		["Barlow", FileAccess.get_file_as_string("res://assets/fonts/barlow/OFL.txt")],
	]
	page.licence_view.text = page.licence_text()


## The proudest of the player's own, with the painted guardian alone before the first game.
func _show_kaiju() -> void:
	var saved: RefCounted = SaveGame.load_run() if SaveGame.exists() else null
	var proud: RefCounted = null
	for one: RefCounted in saved.roster if saved != null else []:
		if proud == null or [int(one.legend != ""), one.strength()] > [int(proud.legend != ""), proud.strength()]:
			proud = one
	if proud == null:
		return

	# Render the player's kaiju on the grassy bank below the guardian.
	var portrait := SubViewportContainer.new()
	portrait.position = Vector2(880, 470)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1040, 610)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	portrait.add_child(viewport)
	stage = LabStage.new(false)
	stage.daylight.show_mood("evening")
	viewport.add_child(stage)
	stage.present([proud])


func _process(delta: float) -> void:
	if stage == null or stage.views.is_empty() or stage.views[0].plan == null:
		return
	if not _framed:
		_frame_kaiju()
	# Swaying to and fro, it never turns its face away.
	_clock += delta
	stage.turn = 0.5 + 0.32 * sin(_clock * 0.16)
	_wait -= delta
	if _wait <= 0.0:
		_wait = 11.0
		stage.views[0].roar()


## Far enough away that wings, horns and tail stay in the picture from every side
## it is seen from.
func _frame_kaiju() -> void:
	_framed = true
	stage._measure()
	var room: AABB = stage.views[0].room()
	var half: float = tan(deg_to_rad(stage._camera.fov * 0.5))
	var across: float = Vector2(room.size.x, room.size.z).length() * 0.5
	var needed: float = maxf(across * 0.95 / (half * 1040.0 / 610.0), room.size.y / (1.5 * half)) + across * 0.2
	stage.zoom = maxf((needed - 0.6 - stage._span * 0.3) / maxf(stage._span * 1.35, stage._height * 2.35), 0.8)
	# Its feet on the grass, however big it is.
	var away: float = maxf(stage._span * 1.35, stage._height * 2.35) * stage.zoom + 0.6 + stage._span * 0.3
	stage.lift = -(0.64 * half - 0.42 * stage._height / away)


func _button(column: VBoxContainer, key: String, action: Callable) -> Button:
	var button: Button = Style.ui.button(Text.label(key), action)
	button.custom_minimum_size.x = 380.0
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(button)
	return button
