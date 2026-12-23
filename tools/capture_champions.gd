extends "res://tools/capture_fight.gd"
## Every named rival, once evolved, waiting for its challenge.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_champions.gd
const Champions = preload("res://scripts/rules/champions.gd")


func tour() -> void:
	var main: Node = await arrive(7)
	for id: String in Champions.data().champions:
		main.run.champions.assign([id, id])
		main.run._rivals_rank = -1
		main.open_fight()
		await frames(3)
		play = main.screens.current
		await sculpted("champion_" + id, 0.6)
		if Champions.one(id).name not in play._subtitle.text:
			push_error("%s is not announced" % id)
			failed = true
