## SaveManager.gd
## Versioned local snapshots with validation, staging and one recovery generation.
## Stage 4.12
extends Node

signal save_completed(slot: int)
signal load_completed(slot: int)
signal save_failed(slot: int, reason: String)

const SAVE_DIR := "user://saves/"
const MAX_SLOTS := 10
const SAVE_VERSION := 2
const MAX_BYTES := 2097152
var recovered := false
var directory := SAVE_DIR

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(directory)

func _slot_path(slot: int) -> String:
	return directory.path_join("slot_%02d.json" % slot)

func _snapshot() -> Dictionary:
	return {
		"save_version": SAVE_VERSION, "game_version": GameManager.game_version,
		"timestamp": Time.get_unix_time_from_system(), "world_seed": GameManager.world_seed,
		"player_data": GameManager.player_data, "player_stats": PlayerStats.serialize(),
		"world_time": WorldTime.serialize(), "money_system": MoneySystem.serialize(),
		"inventory_system": InventorySystem.serialize(), "phone": PhoneSystem.serialize(),
		"shops": ShopManager.serialize()
	}

func _matches(obj: Variant, example: Variant) -> bool:
	if example is float or example is int:
		return (obj is float or obj is int) and is_finite(obj) and (example is float or obj == int(obj))
	if typeof(obj) != typeof(example):
		return false
	if example is Dictionary:
		for key in example:
			if not obj.has(key) or not _matches(obj[key],example[key]):
				return false
	return true

func _valid(data: Dictionary) -> bool:
	if data.get("save_version") != SAVE_VERSION:
		return false
	if not _matches(data, {
		"world_seed":0, "game_version":"", "timestamp":0.0,
		"player_data":{"life":IslandLife.INITIAL,"name":"","player_id":""},
		"money_system":{"cash":0,"bank_balance":0,"transaction_history":[]},
		"world_time":{"game_time_seconds":0.0,"time_scale":0.0},
		"inventory_system":{"slots":[],"max_slots":0,"max_weight":0.0},
		"phone":{"notifications":[],"active_app":""}, "shops":{"shops":{}},
		"player_stats":{"stats":PlayerStats.max_stats,"max_stats":PlayerStats.max_stats,
			"level":1,"skills":PlayerStats.skills,"skill_xp":PlayerStats.skill_xp,"current_xp":0,"total_xp":0}
	}):
		return false
	var s: Dictionary = data.player_data.life
	if s.region < 0 or s.region > 3 or absf(s.x)>60 or absf(s.z)>60 or s.fuel<0 or s.fuel>100:
		return false
	if s.paint < 0 or s.paint >= IslandLife.PAINT.size() or (s.driving and not s.car):
		return false
	var defs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(IslandLife.FILE))
	if s.pin != "" and not defs.regions[int(s.region)].points.has(s.pin):
		return false
	var lengths := {"":1,"taxi":2,"parcel":1,"survey":2,"repair":2}
	if not lengths.has(s.job) or s.step < 0 or s.step >= lengths[s.job]:
		return false
	for group in [s.visited,s.stamps]:
		var seen := {}
		for value in group:
			if not _matches(value,0) or value<0 or value>=4 or seen.has(int(value)):
				return false
			seen[int(value)] = true
	for friend in s.friends.values():
		if not _matches(friend,{"day":0,"visits":0}):
			return false
	var money: Dictionary = data.money_system
	if money.cash < 0 or money.cash > MoneySystem.MAX_CASH or money.bank_balance < 0 or money.bank_balance > MoneySystem.MAX_BANK:
		return false
	for row in money.transaction_history:
		if not _matches(row,{"description":"","amount":0}):
			return false
	for message in data.phone.notifications:
		if not _matches(message,{"title":"","message":""}):
			return false
	if data.world_time.time_scale != 120 or data.world_time.game_time_seconds < 0:
		return false
	if data.inventory_system.slots.size() != InventorySystem.DEFAULT_SLOTS or data.inventory_system.max_slots != InventorySystem.DEFAULT_SLOTS:
		return false
	for entry in data.inventory_system.slots:
		if not _matches(entry,{"item_id":"","count":0}):
			return false
		var item := ItemDatabase.get_item(entry.item_id)
		if entry.item_id == "" and entry.count == 0:
			continue
		if not item or entry.count < 1 or entry.count > item.max_stack:
			return false
	if not data.shops.shops.has(IslandLife.MARKET):
		return false
	for shop in data.shops.shops.values():
		if not _matches(shop,{"shop_id":"","position":[],"open_hours":[],"inventory":[],"money_reserve":0.0,"price_modifier":0.0}):
			return false
		if shop.position.size()!=3 or shop.open_hours.size()!=2:
			return false
		for entry in shop.inventory:
			if not _matches(entry,{"item_id":"","price":0.0,"base_price":0.0,"stock":0,"max_stock":0,"base_demand":0.0}):
				return false
			if entry.price <= 0 or entry.stock<0 or entry.stock>entry.max_stock:
				return false
	return true

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>MAX_BYTES:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not _matches(json.data,{"body":"","digest":""}):
		return {}
	var body: String = json.data.body
	if body.sha256_text() != json.data.digest or json.parse(body) != OK:
		return {}
	return json.data if json.data is Dictionary and _valid(json.data) else {}

func _best(slot: int) -> Dictionary:
	if slot < 0 or slot >= MAX_SLOTS:
		return {}
	var path := _slot_path(slot)
	var data := _read(path)
	if data.is_empty():
		data = _read(path+".bak")
	return data

func _fail(slot: int, reason: String) -> bool:
	save_failed.emit(slot,reason)
	return false

func save_game(slot: int = 0) -> bool:
	if slot<0 or slot>=MAX_SLOTS or not GameManager.player_data.has("life"):
		return _fail(slot,"No active campaign or invalid slot")
	var path := _slot_path(slot)
	var tmp := path+".tmp"
	var body := JSON.stringify(_snapshot(),"",true,true)
	var file := FileAccess.open(tmp,FileAccess.WRITE)
	if not file:
		return _fail(slot,"Cannot stage file")
	file.store_string(JSON.stringify({"body":body,"digest":body.sha256_text()}))
	file.close()
	if _read(tmp).is_empty():
		return _fail(slot,"Staged snapshot failed validation")
	if not _read(path).is_empty() and DirAccess.rename_absolute(path,path+".bak") != OK:
		return _fail(slot,"Cannot rotate backup")
	if DirAccess.rename_absolute(tmp,path) != OK:
		return _fail(slot,"Cannot commit snapshot")
	save_completed.emit(slot)
	return true

func load_game(slot: int = 0) -> bool:
	var data := _best(slot)
	if data.is_empty():
		return _fail(slot,"No readable checkpoint")
	recovered = _read(_slot_path(slot)).is_empty()
	GameManager.player_data = data.player_data
	GameManager.world_seed = int(data.world_seed)
	var state: Dictionary = GameManager.player_data.life
	for key in IslandLife.INITIAL:
		if IslandLife.INITIAL[key] is int:
			state[key] = int(state[key])
	for key in ["stamps","visited"]:
		state[key] = state[key].map(func(value: float) -> int: return int(value))
	WorldTime.deserialize(data.world_time)
	PlayerStats.deserialize(data.player_stats)
	MoneySystem.deserialize(data.money_system)
	InventorySystem.deserialize(data.inventory_system)
	PhoneSystem.deserialize(data.phone)
	ShopManager.deserialize(data.shops)
	load_completed.emit(slot)
	return true

func has_save(slot: int) -> bool:
	return not _best(slot).is_empty()

func get_save_info(slot: int) -> Dictionary:
	var data := _best(slot)
	if data.is_empty():
		return {}
	return {"slot":slot, "timestamp":data.timestamp,"player_name":data.player_data.name,
		"game_version":data.game_version,"save_version":SAVE_VERSION}

func list_saves() -> Array[Dictionary]:
	var saves: Array[Dictionary] = []
	for i in MAX_SLOTS:
		var info := get_save_info(i)
		if not info.is_empty():
			saves.append(info)
	return saves

func delete_save(slot: int) -> bool:
	if slot<0 or slot>=MAX_SLOTS:
		return false
	var removed := false
	for suffix in ["",".bak",".tmp"]:
		var path: String = _slot_path(slot)+suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)==OK:
			removed = true
	return removed
