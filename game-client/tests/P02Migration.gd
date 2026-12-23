extends Node
func _ready() -> void:
	var baseline := "--seed-p01" in OS.get_cmdline_user_args()
	var life := IslandLife.new()
	var passed := 0
	for slot in [0,1]:
		if baseline:
			life.begin(slot==1)
			GameManager.player_data.name = "P01 fixture "+str(slot)
			life.pos = life.point("park")
			if not MoneySystem.add_cash(77+slot) or not SaveManager.start_replacement(slot) or not SaveManager.save_game(slot):
				push_error("P01 fixture could not be saved")
				get_tree().quit(1)
				return
		else:
			if not SaveManager.load_game(slot):
				push_error("Could not read real P01 checkpoint")
				get_tree().quit(1)
				return
			if GameManager.player_data.name!="P01 fixture "+str(slot) or life.city!=(slot==1) or MoneySystem.cash!=577+slot or not life.pos.is_equal_approx(life.point("park")):
				push_error("P01 checkpoint state changed")
				get_tree().quit(1)
				return
			if not SaveManager.save_game(slot) or not SaveManager.load_game(slot):
				push_error("P02 checkpoint could not be written and read")
				get_tree().quit(1)
				return
		passed += 1
	print("P01 TO P02 ", "SEED" if baseline else "MIGRATION", " COMPLETE • ",passed," slots")
	get_tree().quit(0)
