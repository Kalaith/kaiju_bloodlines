extends Control
## The one scene: it owns the settings, the save, the run being played, the
## screens (title and play, swapped by the toolkit's ScreenSwitcher) and the
## Hatchery Signals client. Screens ask main to act; main does it.
##
## Start (or F1) opens and closes the settings over any screen; Esc or B in
## play opens the toolkit's pause menu (resume, settings, save and quit to the
## title), never the title itself. Closing the window saves first.
const ScreenSwitcher = preload("res://addons/hatchery/ui/screen_switcher.gd")
const SettingsHost = preload("res://addons/hatchery/ui/settings_host.gd")
const PauseMenu = preload("res://addons/hatchery/ui/pause_menu.gd")
const SignalsClient = preload("res://addons/hatchery/telemetry/signals_client.gd")
const SignalsConfig = preload("res://addons/hatchery/telemetry/signals_config.gd")
const Text = preload("res://scripts/core/text.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Genes = preload("res://scripts/rules/genes.gd")
const Battle = preload("res://scripts/rules/battle.gd")
const Rampage = preload("res://scripts/rules/rampage.gd")
const Machines = preload("res://scripts/rules/machines.gd")
const Legends = preload("res://scripts/rules/legends.gd")
const Book = preload("res://scripts/rules/book.gd")
const Growth = preload("res://scripts/rules/growth.gd")
const Parts = preload("res://scripts/rules/parts.gd")
const Powers = preload("res://scripts/rules/powers.gd")
const Realm = preload("res://scripts/rules/realm.gd")
const Champions = preload("res://scripts/rules/champions.gd")
const Raid = preload("res://scripts/rules/raid.gd")
const Boss = preload("res://scripts/rules/boss.gd")
const CityHall = preload("res://scripts/rules/city_hall.gd")
const Favourites = preload("res://scripts/rules/favourites.gd")
const Wilds = preload("res://scripts/rules/wilds.gd")
const Run = preload("res://scripts/rules/run.gd")
const GameSettings = preload("res://scripts/presentation/game_settings.gd")
const Sound = preload("res://scripts/presentation/sound.gd")
const Hints = preload("res://scripts/rules/hints.gd")
const Portraits = preload("res://scripts/presentation/kaiju/portraits.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const TitleScreen = preload("res://scripts/presentation/ui/title_screen.gd")
const PlayScreen = preload("res://scripts/presentation/play_screen.gd")
const BookScreen = preload("res://scripts/presentation/book_screen.gd")
const FightScreen = preload("res://scripts/presentation/fight_screen.gd")
const DemolitionScreen = preload("res://scripts/presentation/demolition_screen.gd")
const LabScreen = preload("res://scripts/presentation/lab_screen.gd")
const Lab = preload("res://scripts/rules/lab.gd")

## Register the game on the Hatchery Signals portal's Games page and save
## its config here (see the toolkit's telemetry/signals_config.gd); until
## then nothing is reported.
const ANALYTICS_CONFIG: String = "res://data/analytics.json"

var settings: GameSettings
var settings_host: SettingsHost
var screens: ScreenSwitcher
var pause: PauseMenu
## Pictures of kaiju for any screen.
var portraits: Portraits
## What Pip has noticed since the game was opened.
var hints := Hints.new()
var analytics: SignalsClient
## The game being played, or null on the title.
var run: RefCounted = null
## The sandbox, while it is open. Never saved.
var lab: RefCounted = null
## Whether a raid, evolving, breaking through and hatching are shown in the morning.
## Checks and tours press on to the next day without them.
var shows_changes: bool = true
## Problems in the game's data; play stays shut while there are any.
var data_errors: Array[String] = []


func _ready() -> void:
	Style.apply(self)
	# First, so that there is something for the volume settings to set.
	add_child(Sound.new())
	settings = GameSettings.new(get_tree())
	settings.start()
	# Checks and capture tours never read or write the player's save.
	if GameSettings.is_scripted(get_tree()):
		SaveGame.enabled = false
		shows_changes = false
	SaveGame.drop_unusable()
	# Main keeps hearing Back and the settings key while play is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings_host = SettingsHost.new(self)
	screens = ScreenSwitcher.new(self)
	portraits = Portraits.new()
	add_child(portraits)
	pause = PauseMenu.new()
	pause.ui = Style.ui
	pause.text = settings.text
	pause.on_settings = open_settings
	pause.on_leave = _leave_from_pause
	add_child(pause)
	data_errors = validate_data()
	_start_analytics()
	show_title()


## Every problem in the game's data files. Add each catalog's validator here.
static func validate_data() -> Array[String]:
	var errors: Array[String] = []
	errors.append_array(Text.problems())
	errors.append_array(Genes.problems())
	errors.append_array(Battle.problems())
	errors.append_array(Rampage.problems())
	errors.append_array(Raid.problems())
	errors.append_array(CityHall.problems())
	errors.append_array(Favourites.problems())
	errors.append_array(Boss.problems(Battle.TRAITS.keys()))
	errors.append_array(Wilds.problems())
	errors.append_array(Champions.problems())
	errors.append_array(Realm.problems())
	errors.append_array(Machines.problems())
	errors.append_array(Powers.problems())
	errors.append_array(Growth.problems())
	errors.append_array(Book.problems())
	errors.append_array(Legends.problems(Battle.TRAITS.keys()))
	errors.append_array(Parts.problems(Battle.TRAITS.keys()))
	for key: String in ["growth_per_day", "egg_days", "train.gain", "train.capacity", "fatigue.train", "fatigue.rest", "fatigue.watch", "paddock.places", "insight_chance", "evolve_chance_most", "essence.step", "essence.from.raid", "evolve_chance", "form_bonus.needed", "pride"]:
		if not Balance.has(key):
			errors.append("balance.json: %s is missing" % key)
	return errors


func show_title() -> void:
	run = null
	lab = null
	Sound.song("paddock")
	screens.show(TitleScreen.new(self, data_errors))


func continue_game() -> void:
	var loaded: RefCounted = SaveGame.load_run()
	if loaded == null:
		push_warning(SaveGame.last_error())
		show_title()
		return
	_play(loaded)


func new_game() -> void:
	if SaveGame.exists() and not SaveGame.start_over():
		push_warning(SaveGame.last_error())
	_play(Run.new_game(randi()))
	save()


func open_lab() -> void:
	show_lab(Lab.new_game(randi()))


func show_lab(next: RefCounted) -> void:
	lab = next
	screens.show(LabScreen.new(self), show_title)


## Choosing a team and watching it fight; Back returns to the paddock.
func open_fight() -> void:
	var fight: Control = FightScreen.new(self)
	fight.process_mode = Node.PROCESS_MODE_PAUSABLE
	screens.show(fight, open_paddock)


## The bloodline book, at `id` or whoever is selected.
func open_book(id: int = run.selected) -> void:
	var screen := BookScreen.new(self, id)
	screens.show(screen, screen.back)


## Last night's raid, played back, and then what `next` opens.
func open_raid(next: Callable = open_paddock) -> void:
	var fight: Control = FightScreen.new(self, run.raid_report, next)
	fight.process_mode = Node.PROCESS_MODE_PAUSABLE
	screens.show(fight, next)


## Last night's demolition job, played back, and then its report again.
func open_demolition() -> void:
	var job: Control = DemolitionScreen.new(self, run.report, _play.bind(run, null, "report_watch"))
	job.process_mode = Node.PROCESS_MODE_PAUSABLE
	screens.show(job, job.leave)


## The paddock on the morning after a raid was watched, with the night's changes.
func open_morning(changes: Array[Dictionary]) -> void:
	_play(run, changes)


## Back in the paddock, on the button that led away from it.
func open_paddock() -> void:
	_play(run, null, {"BookScreen": "book", "FightScreen": "fight"}.get(str(screens.current.name), ""))


## `morning` is the night's changes still to be shown, or null; `focus` names the
## button to come back to.
func _play(next: RefCounted, morning: Variant = null, focus: String = "") -> void:
	run = next
	Sound.song("paddock")
	var play: Control = PlayScreen.new(self, morning)
	play.process_mode = Node.PROCESS_MODE_PAUSABLE
	screens.show(play, pause.open)
	if focus != "":
		# After the switcher has chosen the first button there is.
		play.take_focus.call_deferred(focus)
	# The menu sits above the new screen.
	move_child(pause, -1)
	if analytics != null:
		analytics.milestone_once("first_game_started")


func leave_to_title() -> void:
	save()
	show_title()


## Leaves play from the pause menu, which expects "" when it left.
func _leave_from_pause() -> String:
	leave_to_title()
	return ""


## Saves the run, if there is one. A failure goes to the log, never to the
## player; the next action saves again.
func save() -> void:
	if run != null and not SaveGame.save_run(run):
		push_warning(SaveGame.last_error())


func open_settings() -> void:
	if settings_host.is_open():
		settings_host.close()
	else:
		settings_host.open(settings.make_page.bind(Style.ui))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_settings"):
		get_viewport().set_input_as_handled()
		open_settings()
		return
	if not settings_host.is_open():
		screens.handle_back(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## Anonymous play stats for the whole launch. Active time counts while a run
## is on screen with nothing over it; the settings toggle follows the opt-out.
func _start_analytics() -> void:
	if not FileAccess.file_exists(ANALYTICS_CONFIG):
		return
	analytics = SignalsClient.new()
	add_child(analytics)
	analytics.is_playing = func() -> bool:
		return run != null and not settings_host.is_open() and not pause.is_open()
	# A tools/ script driving the game (a custom SceneTree) never reports.
	var allowed: bool = SignalsConfig.allowed() and not GameSettings.is_scripted(get_tree())
	analytics.start(ANALYTICS_CONFIG, allowed, settings.sharing(), false)
	settings.changed.connect(func(key: String) -> void:
		if key == SignalsClient.SETTING_KEY or key.is_empty():
			analytics.set_enabled(settings.sharing()))


## The settings store and its file point at each other; let both go.
func _exit_tree() -> void:
	if settings != null:
		settings.release()
