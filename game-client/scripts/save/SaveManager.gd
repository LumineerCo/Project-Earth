## SaveManager.gd
## Versioned local snapshots with validation, staging and one recovery generation.
## Stage 4.12 · P01 migration and backup recovery
extends Node

signal save_completed(slot: int)
signal load_completed(slot: int)
signal save_failed(slot: int, reason: String)

const SAVE_DIR := "user://saves/"
const MAX_SLOTS := 10
const SAVE_VERSION := 5
const Facts := preload("res://scripts/save/SaveFacts.gd")
var test_stop := ""
var test_capacity := -1
var last_error := ""
var _preview := {}
const MAX_BYTES := 2097152
var recovered := false
var directory := SAVE_DIR

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(directory)

func _slot_path(slot: int) -> String:
	return directory.path_join("slot_%02d.json" % slot)

func _snapshot() -> Dictionary:
	var data := {
		"save_version": SAVE_VERSION, "game_version": GameManager.game_version,
		"timestamp": Time.get_unix_time_from_system(), "world_seed": GameManager.world_seed,
		"player_data": GameManager.player_data, "player_stats": PlayerStats.serialize(),
		"world_time": WorldTime.serialize(), "money_system": MoneySystem.serialize(),
		"inventory_system": InventorySystem.serialize(), "phone": PhoneSystem.serialize(),
		"shops": ShopManager.serialize()
	}

	if _valid_core(data):
		data.progress = Facts.record(data.player_data,0,Crypto.new().generate_random_bytes(16).hex_encode())
	return data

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
	return _valid_core(data) and Facts.valid(data)

func _valid_core(data: Dictionary) -> bool:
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
	if data.timestamp < 0 or data.world_seed < 0 or data.world_seed > 4294967295 or data.player_data.player_id.is_empty():
		return false
	if IslandExtras.clean_name(data.player_data.name) == "" or not IslandExtras.valid(s) or not IslandCheckout.valid(data.player_data):
		return false
	for key in ["rides","harvests","shifts","miles"]:
		if s[key] < 0 or s[key] > 1000000000:
			return false
	var seconds: float = data.world_time.game_time_seconds
	if seconds < 0 or seconds > 86400000000.0:
		return false
	var day := floori(seconds/86400.0)
	var metro := s.has("sector")
	if metro:
		if not _matches(s.sector,Noida.DEFAULT) or not Noida.valid(s.sector,day):
			return false
		if s.visited.size()!=1 or s.harvests!=0 or s.crop!=-1 or s.rides!=0:
			return false
		if s.region!=0 or not Noida.AREA.has_point(Vector2(s.x,s.z)) or s.finished or not s.stamps.is_empty():
			return false
		if (s.sector.chapter>=1 and s.shifts<1) or (s.sector.chapter>=3 and not s.house):
			return false
		if (s.sector.chapter>=4 and s.birds.is_empty()) or (s.sector.chapter>=5 and s.plus.completed<1):
			return false
	elif absf(s.x)>60 or absf(s.z)>60:
		return false
	if s.region < 0 or s.region > 3 or s.fuel<0 or s.fuel>100:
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
	var visited: Array = s.visited.map(func(i: float) -> int: return int(i))
	if int(s.region) not in visited or 0 not in visited or (s.finished and s.stamps.size()!=4):
		return false
	if s.furniture and not s.house or s.job=="taxi" and not s.car or s.driving and s.fuel<=0:
		return false
	if (s.crop<0 and s.crop!=-1) or s.crop>seconds or s.last_shift>s.shifts or s.paid>day:
		return false
	if not s.cafe and (s.paid!=-1 or s.last_shift!=-1):
		return false
	if s.cafe and (s.paid<0 or s.last_shift<0):
		return false
	for stamp in s.stamps:
		if int(stamp) not in visited or s.shifts<1:
			return false
	var found := {}
	for bird in s.birds:
		if not bird is String or found.has(bird):
			return false
		for island in s.visited:
			if bird in defs.wildlife[int(island)]:
				found[bird] = true
		if not found.has(bird):
			return false
	var stats: Dictionary = data.player_stats
	if stats.level<1 or stats.level>1000000 or stats.current_xp<0 or stats.current_xp>=stats.level*500 or stats.total_xp<stats.current_xp:
		return false
	# XP thresholds are 500, 1000, 1500... The lifetime total must match.
	if stats.total_xp!=250*int(stats.level)*int(stats.level-1)+stats.current_xp:
		return false
	for key in ["stats","max_stats","skills","skill_xp"]:
		if stats[key].size()!=PlayerStats.get(key).size():
			return false
	for k in PlayerStats.max_stats:
		var cap: float = 100.0 + (5.0*(stats.level-1) if k in ["health","stamina"] else 0.0)
		if stats.max_stats[k]!=cap or stats.stats[k]<0 or stats.stats[k]>cap:
			return false
	for k in PlayerStats.skills:
		if stats.skills[k]<1 or stats.skills[k]>1000000 or stats.skill_xp[k]<0 or stats.skill_xp[k]>=100*stats.skills[k]:
			return false
	for friend in s.friends.values():
		if not _matches(friend,{"day":0,"visits":0}) or friend.visits < 1 or friend.day < 0 or friend.day>day:
			return false
	var money: Dictionary = data.money_system
	if money.cash < 0 or money.cash > MoneySystem.MAX_CASH or money.bank_balance < 0 or money.bank_balance > MoneySystem.MAX_BANK:
		return false
	if money.transaction_history.size()>64:
		return false
	for row in money.transaction_history:
		if not _matches(row,{"description":"","amount":0}):
			return false
	for message in data.phone.notifications:
		if not _matches(message,{"title":"","message":""}):
			return false
	if data.world_time.time_scale != (1 if metro else 120) or data.world_time.game_time_seconds < 0:
		return false
	if data.inventory_system.slots.size() != InventorySystem.DEFAULT_SLOTS or data.inventory_system.max_slots != InventorySystem.DEFAULT_SLOTS:
		return false
	var weight := 0.0
	var capacity: float = 50.0+(stats.skills.strength-1)*0.5
	if data.inventory_system.max_weight != capacity:
		return false
	for entry in data.inventory_system.slots:
		if not _matches(entry,{"item_id":"","count":0}):
			return false
		var item := ItemDatabase.get_item(entry.item_id)
		if entry.item_id == "" and entry.count == 0:
			continue
		if not item or entry.count < 1 or entry.count > item.max_stack:
			return false
		weight += item.weight * entry.count
	if weight>capacity+0.00001 or not data.shops.shops.has(IslandLife.MARKET):
		return false
	var templates: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ShopManager.SHOPS_DATA_PATH))
	var ids := {}
	for template in templates.shops:
		ids[template.shop_id] = template.inventory.map(func(row: Dictionary) -> String: return row.item_id)
	if data.shops.shops.size()!=ids.size():
		return false
	for code in data.shops.shops:
		var shop = data.shops.shops[code]
		if not _matches(shop,{"shop_id":"","position":[],"open_hours":[],"inventory":[],"money_reserve":0.0,"price_modifier":0.0}):
			return false
		if not ids.has(code) or shop.shop_id != code or shop.money_reserve < 0 or shop.price_modifier<=0 or shop.price_modifier>100:
			return false
		for field in ["shop_name","shop_type","district_id","building_id"]:
			if not shop.get(field,"") is String:
				return false
		for coords in ["position","open_hours"]:
			for number in shop[coords]:
				if not _matches(number,0.0):
					return false
		if shop.position.size()!=3 or shop.open_hours.size()!=2:
			return false
		for entry in shop.inventory:
			if not _matches(entry,{"item_id":"","price":0.0,"base_price":0.0,"stock":0,"max_stock":0,"base_demand":0.0}):
				return false
			if entry.item_id not in ids[code] or entry.max_stock<1 or entry.base_price<=0 or entry.base_demand<0:
				return false
			ids[code].erase(entry.item_id)
			if entry.price <= 0 or entry.price>1000000 or entry.stock<0 or entry.stock>entry.max_stock:
				return false
		if not ids[code].is_empty():
			return false
	return true

func _pack(data: Dictionary) -> String:
	var body := JSON.stringify(data,"",true,true)
	return JSON.stringify({"body":body,"digest":body.sha256_text()})

# The save envelope is untrusted, including files selected through the OS picker.
# Parsing and migration operate on a local value. No autoload is restored here.
func _inspect(path: String) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return {"lock":"Cannot read this file. Check access and retry."}
	var size := file.get_length()
	if size > MAX_BYTES:
		return {"lock":"Save exceeds 2 MiB. Kept without changes."}
	var bytes := file.get_buffer(MAX_BYTES+1 if size<=0 else size)
	file.close()
	if bytes.size()>MAX_BYTES or (size>0 and bytes.size()!=size):
		return {"lock":"Cannot read the complete file. Keep your original."}
	var json := JSON.new()
	if bytes.is_empty() or json.parse(bytes.get_string_from_utf8())!=OK:
		return {}
	if not _matches(json.data,{"body":"","digest":""}):
		return {}
	var body: String = json.data.body
	if body.sha256_text()!=json.data.digest or json.parse(body)!=OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	var version = data.get("save_version")
	if not _matches(version,0):
		return {}
	if version>SAVE_VERSION:
		return {"lock":"Newer save. Update the game to open it."}
	if version<2:
		return {"lock":"Unsupported save format. Original kept."}
	if not _matches(data,{"player_data":{"life":{}}}):
		return {}
	var s: Dictionary = data.player_data.life
	if version in [2,3] and s.has("sector"):
		return {}
	if version==2:
		s.plus = IslandExtras.DEFAULT.duplicate(true)
	if version < SAVE_VERSION:
		data.save_version = SAVE_VERSION
		if not _valid_core(data):
			return {}
		data.progress = Facts.record(data.player_data,0,body.sha256_text().left(32))
	elif data.get("progress") is Dictionary:
		var revision = data.progress.get("map_revision")
		if _matches(revision,0) and revision>Facts.REVISION:
			return {"lock":"Newer map data. Update the game to open it."}
	if not _valid(data):
		return {}
	return {"data":data,"version":int(version)}

func _read(path: String) -> Dictionary:
	return _inspect(path).get("data",{})

func _fits(slot: int, data: Dictionary) -> bool:
	return not data.is_empty() and (slot>1 or data.progress.world_id==Facts.world(slot))

func _candidate(slot: int,path: String) -> Dictionary:
	var data := _read(path)
	return data if _fits(slot,data) else {}

func _scan(slot: int) -> Dictionary:
	var result := {"data":{},"suffix":"","lock":"","files":false,"bad":[],"generation":0}
	if slot<0 or slot>=MAX_SLOTS:
		result.lock = "Invalid save slot."
		return result
	for suffix in ["",".tmp",".bak",".pending"]:
		var path: String = _slot_path(slot)+suffix
		if not FileAccess.file_exists(path):
			continue
		result.files = true
		var row := _inspect(path)
		if row.has("lock"):
			result.lock = row.lock
			result.data = {}
			return result
		# Pending writes are never committed, even when they parse.
		if suffix==".pending":
			if result.data.is_empty():
				result.bad.append(suffix)
			continue
		var data: Dictionary = row.get("data",{})
		if not _fits(slot,data):
			result.bad.append(suffix)
			continue
		var number := int(data.progress.generation)
		result.generation = maxi(result.generation,number)
		# A verified stage may win only when the primary disappeared.
		# Between committed copies, prefer a strictly newer generation.
		if result.data.is_empty() or (suffix==".bak" and number>result.data.progress.generation):
			result.data = data
			result.suffix = suffix
	return result

func _best(slot: int) -> Dictionary:
	return _scan(slot).data

func has_files(slot: int) -> bool:
	for suffix in ["",".tmp",".bak",".pending"]:
		if FileAccess.file_exists(_slot_path(slot)+suffix):
			return true
	return false

func _fail(slot: int, reason: String) -> bool:
	last_error = reason
	save_failed.emit(slot,reason)
	return false

func _write(path: String, text: String, midway := "") -> bool:
	var bytes := text.to_utf8_buffer()
	if bytes.size()>MAX_BYTES or bytes.is_empty():
		return false
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		return false
	var partial := midway!="" and _stop(midway)
	var limit := bytes.size()/2 if partial else bytes.size()
	if OS.has_feature("editor") and test_capacity>=0:
		limit = mini(limit,test_capacity)
	var ok := file.store_buffer(bytes.slice(0,limit))
	file.flush()
	ok = ok and file.get_error()==OK
	file.close()
	if partial or not ok:
		return false
	var check := FileAccess.open(path,FileAccess.READ)
	if not check or check.get_length()>MAX_BYTES:
		return false
	var actual := check.get_buffer(bytes.size()+1)
	check.close()
	return actual==bytes

func _stop(point: String) -> bool:
	return OS.has_feature("editor") and test_stop==point

func _archive_bad(path: String, bad: Array) -> bool:
	for suffix in bad:
		var source: String = path+suffix
		var fingerprint := FileAccess.get_sha256(source)
		if fingerprint=="":
			return false
		var archive := path+".rejected-"+fingerprint
		if FileAccess.file_exists(archive) and FileAccess.get_sha256(archive)==fingerprint:
			continue
		if DirAccess.copy_absolute(source,archive)!=OK or FileAccess.get_sha256(archive)!=fingerprint:
			return false
	return true

func save_game(slot: int = 0) -> bool:
	if slot<0 or slot>=MAX_SLOTS or not GameManager.player_data.has("life"):
		return _fail(slot,"No active journey.")
	return _commit(slot,_snapshot())

func _commit(slot: int, source: Dictionary, replace := false) -> bool:
	last_error = ""
	var scan := _scan(slot)
	if scan.lock!="":
		return _fail(slot,scan.lock)
	if scan.files and scan.data.is_empty() and not replace:
		return _fail(slot,"No readable save. Review it under Backups first.")
	if not _valid(source) or not _fits(slot,source):
		return _fail(slot,"Invalid data or wrong campaign. Original kept.")
	var draft := source.duplicate(true)
	draft.progress = Facts.record(draft.player_data,scan.generation+1,Crypto.new().generate_random_bytes(16).hex_encode())
	var payload := _pack(draft)
	if payload.to_utf8_buffer().size()>MAX_BYTES or not _valid(draft):
		return _fail(slot,"Cannot store this checkpoint. Original kept.")
	var path := _slot_path(slot)
	var delta := path+".regions"
	var pending := path+".pending"
	var tmp := path+".tmp"
	var backup := path+".bak"
	if _stop("before_write") or not _archive_bad(path,scan.bad):
		return _fail(slot,"Cannot keep the prior copy. Check free space.")
	# Each region is inside one self-contained generation. No live snapshot
	# ever references this scratch file, so partial regions cannot leak.
	var regions := JSON.stringify(draft.progress.regions,"",true,true)
	if not _write(delta,regions,"mid_delta") or _stop("delta_verified"):
		return _fail(slot,"Cannot stage region data. Check free space.")
	if not _write(pending,payload,"mid_snapshot"):
		return _fail(slot,"Cannot write the save. Check free space.")
	var verified := _candidate(slot,pending)
	if verified.is_empty() or verified.progress.checkpoint_id!=draft.progress.checkpoint_id or _stop("snapshot_verified"):
		return _fail(slot,"Checkpoint verification failed. Original kept.")
	if scan.suffix==".tmp" and DirAccess.rename_absolute(tmp,backup)!=OK:
		return _fail(slot,"Cannot protect the staged checkpoint.")
	if DirAccess.rename_absolute(pending,tmp)!=OK:
		return _fail(slot,"Cannot stage checkpoint.")
	if scan.suffix=="" and not scan.data.is_empty() and DirAccess.rename_absolute(path,backup)!=OK:
		return _fail(slot,"Cannot rotate backup.")
	if _stop("rotation") or DirAccess.rename_absolute(tmp,path)!=OK:
		return _fail(slot,"Cannot publish checkpoint. Review the available copies.")
	if _stop("published"):
		return _fail(slot,"Interrupted after publish.")
	var check := _candidate(slot,path)
	if check.is_empty() or check.progress.checkpoint_id!=draft.progress.checkpoint_id or _stop("before_cleanup"):
		return _fail(slot,"Check the published copy before leaving.")
	DirAccess.remove_absolute(delta)
	save_completed.emit(slot)
	return true

func _summary(data: Dictionary) -> String:
	var s: Dictionary = data.player_data.life
	var label := "Noida" if s.has("sector") else "Islands"
	var step := "Chapter %d/7" % s.sector.chapter if s.has("sector") else "%d/4 stamps" % s.stamps.size()
	var shifts := "1 shift" if s.shifts==1 else "%d shifts" % s.shifts
	return "%s • %s\n%s • %d credits • %s" % [label,data.player_data.name,step,data.money_system.cash,shifts]

func describe(slot: int) -> Dictionary:
	var result := _scan(slot)
	var info := {"lock":result.lock,"saved":not result.data.is_empty(),"files":result.files,"summary":"","backup":false,"recover":false}
	if result.lock!="":
		info.summary = result.lock
	elif info.saved:
		info.summary = _summary(result.data)
		info.recover = result.suffix!=""
		info.backup = result.suffix!=".bak" and not _candidate(slot,_slot_path(slot)+".bak").is_empty()
		if info.recover:
			info.summary += "\nRecovery copy available."
	else:
		info.summary = "No readable save. Restore a file or confirm a new start." if info.files else "No journey saved yet."
	return info

func export_copy(slot: int, path: String) -> bool:
	var scan := _scan(slot)
	if scan.lock!="" or scan.data.is_empty():
		return _fail(slot,scan.lock if scan.lock!="" else "No readable checkpoint.")
	# The picker may have created a new zero-byte document. Never overwrite
	# an existing backup or a private save path.
	var full := ProjectSettings.globalize_path(path).simplify_path()
	var root := ProjectSettings.globalize_path(directory).simplify_path().trim_suffix("/")+"/"
	if path=="" or full.begins_with(root) or path.begins_with("res://"):
		return _fail(slot,"Choose a new file outside game storage.")
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()!=0 or f.get_buffer(1).size()!=0:
			return _fail(slot,"Choose a new filename. Existing file kept.")
		f.close()
	if not _write(path,_pack(scan.data)) or _candidate(slot,path).is_empty():
		return _fail(slot,"Export failed. Check folder access and space.")
	last_error = ""
	return true

func _token(slot: int) -> String:
	var hashes := PackedStringArray()
	for suffix in ["",".tmp",".bak",".pending"]:
		var file: String = _slot_path(slot)+suffix
		hashes.append(FileAccess.get_sha256(file) if FileAccess.file_exists(file) else "-")
	return "|".join(hashes)

func preview(slot: int, source: String) -> Dictionary:
	cancel_preview()
	var scan := _scan(slot)
	if scan.lock!="":
		_fail(slot,scan.lock)
		return {}
	var row := _inspect(source)
	if row.has("lock") or not row.has("data"):
		_fail(slot,row.get("lock","Damaged or incomplete file. Original kept."))
		return {}
	if not _fits(slot,row.data):
		_fail(slot,"Wrong world. Choose a matching backup.")
		return {}
	_preview = {"slot":slot,"token":_token(slot),"data":row.data}
	last_error = ""
	return {"summary":_summary(row.data),"version":row.version}

func cancel_preview() -> void:
	_preview.clear()

func confirm_restore(slot: int) -> bool:
	if _preview.is_empty() or _preview.slot!=slot or _preview.token!=_token(slot):
		cancel_preview()
		return _fail(slot,"Save changed. Preview the file again.")
	var data: Dictionary = _preview.data
	cancel_preview()
	return _commit(slot,data,true)

func start_replacement(slot: int) -> bool:
	return _commit(slot,_snapshot(),true)


func load_game(slot: int = 0) -> bool:
	last_error = ""
	recovered = false
	var scan := _scan(slot)
	var data: Dictionary = scan.data
	if data.is_empty():
		return _fail(slot,scan.lock if scan.lock!="" else "No readable checkpoint.")
	recovered = scan.suffix!=""
	GameManager.player_data = data.player_data
	GameManager.world_seed = int(data.world_seed)
	var state: Dictionary = GameManager.player_data.life
	if state.has("sector"):
		for key in Noida.DEFAULT:
			if Noida.DEFAULT[key] is int:
				state.sector[key] = int(state.sector[key])
		for n in state.sector.neighbors:
			for k in ["balance","due","mood","goal"]:
				n[k] = int(n[k])
			n.memory = n.memory.map(func(m: float) -> int: return int(m))
	for key in IslandLife.INITIAL:
		if IslandLife.INITIAL[key] is int:
			state[key] = int(state[key])
	# Older clients could leave the passenger aboard a parked car.
	if state.job=="taxi" and state.step==1 and not state.driving:
		state.step = 0
		state.pin = ""
	for key in IslandExtras.DEFAULT:
		if IslandExtras.DEFAULT[key] is int:
			state.plus[key] = int(state.plus[key])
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
	if _scan(slot).lock!="":
		return false
	var removed := false
	for suffix in ["",".bak",".tmp",".pending",".regions"]:
		var path: String = _slot_path(slot)+suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)==OK:
			removed = true
	return removed
