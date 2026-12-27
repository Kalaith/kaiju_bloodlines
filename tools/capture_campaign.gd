extends "res://tools/capture_game.gd"
## The boss nights as the player meets them: the deadline on day one, a sighting,
## a raid in between, the night itself, another try at the World Eater and the win.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_campaign.gd [-GameArgs '--only=end']
const Boss = preload("res://scripts/rules/boss.gd")
const Raid = preload("res://scripts/rules/raid.gd")
var main: Node
var run: RefCounted


func tour() -> void:
	main = await open_scene("res://scenes/main.tscn")
	main.shows_changes = false
	if "--only=end" in OS.get_cmdline_user_args():
		await _end()
	else:
		await _coming()


func _coming() -> void:
	await _paddock(1, 18)
	await shot("campaign_day_1")
	await tap_control(play._heading._goal, 1, 6)
	_expect("the deadline opens", play.buttons.has("boss_done"))
	await shot("campaign_goal")
	await press_key(KEY_ESCAPE, 1, 4)
	_expect("Esc closes it", not play.buttons.has("boss_done"))
	await _paddock(35, 50)
	_expect("sighted on day 35", play._heading._boss.visible)
	await shot("campaign_day_35")
	await tap_control(play._heading._boss, 1, 4)
	await seconds(1.5)
	await shot("campaign_inspect")
	await press("boss_done")
	play._heading._boss.grab_focus()
	await press_key(KEY_ENTER, 1, 4)
	_expect("the keyboard opens it", play.buttons.has("boss_done") and play.buttons.boss_done.has_focus())
	await press_key(KEY_TAB, 1, 2)
	_expect("the focus stays inside", play.buttons.boss_done.has_focus())
	await press_key(KEY_ENTER, 1, 4)
	_expect("and closes it, back where it was", play._heading._boss.has_focus())
	await _paddock(43, 45)
	run.set_job(run.roster[1], "watch")
	play.refresh()
	await frames(4)
	_expect("both in sight", play._heading._boss.visible and play._heading._warning.visible)
	await shot("campaign_overlap")
	play._heading._toggle()
	await frames(4)
	_expect("folded, the boss stays", play._heading._boss.visible and play._heading._warning.visible)
	await shot("campaign_folded")
	play._heading._toggle()
	await _paddock(50, 50)
	await tap_control(play.buttons.next, 1, 3)
	_expect("asked first", play.buttons.has("raid_set_guards"))
	await shot("campaign_unguarded")
	await press("raid_set_guards")
	for i in range(1, 4):
		run.roster[i].blood = 6.0
		run.set_job(run.roster[i], "watch")
	play.refresh()
	await frames(4)
	await shot("campaign_night")
	await press("next")
	await seconds(1.0)
	await shot("campaign_report")


func _end() -> void:
	await _paddock(210, 217)
	run.boss_log.append({"id": "smokestack", "day": 50, "won": true})
	run.boss_log.append({"id": "world_eater", "day": 200, "won": false})
	_expect("another try is on offer", play._heading._boss.visible)
	await tap_control(play._heading._boss, 1, 4)
	await seconds(1.5)
	await shot("campaign_again")
	await press("boss_accept")
	_expect("taken", run.rematch == 225 and Boss.next_night(run) == 225)
	await shot("campaign_accepted")
	run.day = 225
	Raid.plan(run)
	run.raid_day = 225
	for i in range(1, 4):
		run.roster[i].blood = 60.0
		run.set_job(run.roster[i], "watch")
	play.refresh()
	await frames(4)
	await press("next")
	await seconds(1.0)
	_expect("won, the report first", run.saved_on == 225 and not play.buttons.has("end_done"))
	await press("raid_done")
	await frames(6)
	_expect("then the end", play.buttons.has("end_done") and play.buttons.end_done.has_focus())
	await shot("campaign_end")
	await press("end_done")
	_expect("once", run.cheered and not play.buttons.has("end_done"))
	main._play(Run.from_snapshot(run.snapshot()))
	await frames(4)
	play = main.screens.current
	_expect("not again after a reload", not play.buttons.has("end_done"))
	await sculpted("campaign_after", 0.4)


## A paddock of four grown kaiju on `day`, the next attack on `raid`.
func _paddock(day: int, raid: int) -> void:
	run = Run.new_game(12)
	if day > 1:
		for i in range(3):
			run._join(Run.Kaiju.make(Run.Genome.wild(run.rng), 1.0))
		for kaiju: RefCounted in run.roster:
			kaiju.growth = 1.0
	run.day = day
	run.raid_day = raid
	main._play(run)
	await frames(3)
	play = main.screens.current
	await sculpted("", 0.4)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		push_error("Expected: " + what)
		failed = true
