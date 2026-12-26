extends "res://addons/hatchery/testing/title_capture.gd"
## Append -- --details for Settings, a disposable save, the paddock and Pause.
## Run: godot --path . --audio-driver Dummy --script res://tools/capture_title.gd


func window_size() -> Vector2i:
	return Vector2i(1920, 1080)


func label() -> String:
	return "title"


func details() -> void:
	const Save = preload("res://scripts/core/save_game.gd")
	const Style = preload("res://scripts/presentation/ui/style.gd")
	for safe: bool in [false, true]:
		for contrast: bool in [false, true]:
			Style.palette.set_accessibility(safe, contrast)
			assert(Style.palette.contrast_problems().is_empty())
	Style.palette.set_accessibility(false, false)
	main.open_settings()
	await seconds(0.4)
	await shot("settings")
	main.open_settings()
	await process_frame
	var scratch: String = "user://title_capture_%d.json" % Time.get_ticks_usec()
	Save.use_path(scratch)
	Save.enabled = true
	var run: RefCounted = Save.Run.new_game(21)
	if not Save.save_run(run):
		_failed = true
		return
	main.show_title()
	await seconds(1.8)
	await shot("title_saved")
	DirAccess.remove_absolute(scratch)
	Save.enabled = false
	Save.use_path()
	main._play(run)
	await seconds(1.6)
	await shot("game_first_day")
	main.pause.open()
	await seconds(0.4)
	await shot("pause")
