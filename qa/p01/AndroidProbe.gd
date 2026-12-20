## Injected only into the disposable Android upgrade drill.
extends Node

const DATA := ["__TAXI__", "__MARKET__"]

func _ready() -> void:
	await get_tree().process_frame
	var version := SaveManager.SAVE_VERSION
	print("P01_ANDROID_BEGIN v",version)
	for slot in [0,1]:
		var path := SaveManager._slot_path(slot)
		if version==4:
			var file := FileAccess.open(path,FileAccess.WRITE)
			if not file or not file.store_buffer(Marshalls.base64_to_raw(DATA[slot])):
				print("P01_ANDROID_FAIL seed ",slot)
				return
			file.close()
		if not SaveManager.load_game(slot):
			print("P01_ANDROID_FAIL read ",slot)
			return
		var s: Dictionary = GameManager.player_data.life
		var valid: bool = (s.has("sector") and s.sector.chapter==1 and MoneySystem.cash==620) if slot else (not s.has("sector") and s.step==1 and s.job=="taxi" and MoneySystem.cash==275)
		if not valid or not SaveManager.save_game(slot) or not SaveManager.load_game(slot):
			print("P01_ANDROID_FAIL round trip ",slot)
			return
		print("P01_ANDROID_SLOT ",slot," credits=",MoneySystem.cash," version=",SaveManager._read(path).save_version)
	print("P01_ANDROID_PASS v",version)
