extends "res://tools/capture_game.gd"
## Every layer over the paddock and the title, opened and closed with Esc and
## with a controller's B: focus has to come back to what opened it, visibly, and
## nothing else may happen underneath.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_focus.gd
const SaveGame = preload("res://scripts/core/save_game.gd")

var main: Node
var steps: int = 0


func tour() -> void:
	var scratch: String = "user://focus_%d.json" % Time.get_ticks_usec()
	main = await open_scene("res://scenes/main.tscn")
	SaveGame.use_path(scratch)
	SaveGame.enabled = true
	var run: RefCounted = Run.new_game(12)
	run.funds = 300
	run.essence.fire = 5
	for one: RefCounted in run.roster:
		one.growth = 1.0
	main._play(run)
	await frames(8)
	await sculpted_paddock()
	for pad: bool in [false, true]:
		await _paddock(run, pad)
	for pad: bool in [false, true]:
		await _title(pad)
	SaveGame.enabled = false
	DirAccess.remove_absolute(scratch)
	SaveGame.use_path()
	print("%d steps checked" % steps)


func sculpted_paddock() -> void:
	play = main.screens.current
	await sculpted("", 0.2)


func _back(pad: bool) -> void:
	if pad:
		await press_pad(JOY_BUTTON_B, 1, 6)
	else:
		await press_key(KEY_ESCAPE, 1, 6)
	if main.screens.current.name == "PlayScreen":
		play = main.screens.current


func _enter(key: String, pad: bool) -> void:
	if not play.buttons.has(key):
		push_error("There is no button " + key)
		failed = true
		return
	play.buttons[key].grab_focus()
	await frames(1)
	if pad:
		await press_pad(JOY_BUTTON_A, 1, 6)
	else:
		await press_key(KEY_ENTER, 1, 6)
	play = main.screens.current


## The focus has to be on this button of the screen shown now.
func _on(key: String, what: String, open_pause: bool = false) -> void:
	steps += 1
	var owner: Control = root.gui_get_focus_owner()
	var name: String = "nothing"
	for one: String in play.buttons:
		if is_instance_valid(play.buttons[one]) and play.buttons[one] == owner:
			name = one
	if key == "*" and owner != null and owner.is_visible_in_tree():
		return
	if name != key or main.pause.is_open() != open_pause:
		push_error("%s: focus is on %s (%s), not %s; pause %s" % [what, name, owner, key, main.pause.is_open()])
		failed = true


func _paddock(run: RefCounted, pad: bool) -> void:
	var before: Array = [run.day, run.funds, run.roster.size()]
	var how: String = " with B" if pad else " with Esc"
	await _enter("store", pad)
	_on("buy_0", "store open" + how)
	await _back(pad)
	_on("store", "store closed" + how)
	await _enter("card", pad)
	await _enter("rename", pad)
	_on("rename_field", "rename open" + how)
	await _back(pad)
	_on("rename", "rename closed" + how)
	for page: String in ["genes", "essence", "leave"] if play.buttons.has("essence") else ["genes", "leave"]:
		await _enter(page, pad)
		_on("*", page + " open" + how)
		await _back(pad)
		_on(page, page + " closed" + how)
	await _back(pad)
	_on("card", "card closed" + how)
	await _enter("pair", pad)
	_on("cancel", "breeding open" + how)
	await _enter("parent_1", pad)
	_on("cancel", "mates open" + how)
	await _enter("mate_2", pad)
	_on("lay", "plan open" + how)
	await _back(pad)
	_on("cancel", "plan closed" + how)
	await _back(pad)
	_on("cancel", "mates closed" + how)
	await _back(pad)
	_on("pair", "breeding closed" + how)
	await _enter("book", pad)
	_on("*", "book open" + how)
	for tab: String in ["houses", "firsts", "legends"]:
		await _enter(tab, pad)
		_on(tab, "book tab" + how)
	await _enter("family", pad)
	await _enter("next", pad)
	_on("*", "book next" + how)
	await _back(pad)
	_on("book", "book closed" + how)
	await _enter("fight", pad)
	_on("*", "fight open" + how)
	await _back(pad)
	_on("fight", "fight closed" + how)
	await _enter("machines", pad)
	_on("*", "lab open" + how)
	for page: String in ["lab", "works", "facilities"]:
		await _enter("machines_page_" + page, pad)
		_on("*", "lab page" + how)
	await _back(pad)
	_on("machines", "lab closed" + how)
	# Paused, with the settings over it.
	play.buttons.book.grab_focus()
	await _back(pad)
	if not main.pause.is_open() or not main.pause.resume_button.has_focus():
		push_error("Pause did not open" + how)
		failed = true
	main.open_settings()
	await frames(4)
	await _back(pad)
	if not main.pause.is_open() or main.settings_host.is_open() or not main.pause.resume_button.has_focus():
		push_error("Settings did not close back to Pause" + how)
		failed = true
	await _back(pad)
	_on("book", "pause closed" + how)
	main.open_settings()
	await frames(4)
	await _back(pad)
	_on("book", "settings closed" + how)
	await _enter("card", pad)
	await _enter("rename", pad)
	main.open_settings()
	await frames(4)
	await _back(pad)
	_on("rename_field", "settings over a text field" + how)
	await _back(pad)
	await _back(pad)
	if [run.day, run.funds, run.roster.size()] != before:
		push_error("Something was done underneath" + how)
		failed = true
	if not pad:
		await shot("focus_paddock")


func _title(pad: bool) -> void:
	main.leave_to_title()
	await frames(6)
	var how: String = " with B" if pad else " with Esc"
	for key: String in ["settings", "credits"]:
		var button: Button = _titled("title_" + key)
		button.grab_focus()
		await frames(1)
		if pad:
			await press_pad(JOY_BUTTON_A, 1, 6)
		else:
			await press_key(KEY_ENTER, 1, 6)
		steps += 1
		if button.has_focus():
			push_error(key + " did not open from the title" + how)
			failed = true
		await _back(pad)
		if not button.has_focus():
			push_error("%s closed to %s%s" % [key, root.gui_get_focus_owner(), how])
			failed = true


func _titled(key: String) -> Button:
	var words: String = main.Text.label(key)
	return main.screens.current.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.text == words)[0]
