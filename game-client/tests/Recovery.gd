## Two separate editor invocations share only the isolated verification profile.
extends Node

const CUTS := ["before_write","mid_delta","delta_verified","mid_snapshot",
	"snapshot_verified","rotation","published","before_cleanup"]
var failed := 0
var passed := 0
var life := IslandLife.new()
var root := "user://p01/"
var originals := []

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ",label)

func sandbox(id: String) -> void:
	SaveManager.directory = root.path_join(id)+"/"
	check(DirAccess.make_dir_recursive_absolute(SaveManager.directory)==OK,"sandbox "+id)

func put_file(path: String, value: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(value)
	file.close()

func seed_paths() -> void:
	for slot in 2:
		put_file(SaveManager._slot_path(slot),originals[slot])

func make_old() -> void:
	for slot in 2:
		life.begin(slot==1)
		var snapshot := SaveManager._snapshot().duplicate(true)
		snapshot.erase("progress")
		snapshot.game_version = "0.4.1-alpha"
		snapshot.save_version = 4
		originals.append(SaveManager._pack(snapshot))

func interrupt() -> void:
	make_old()
	for slot in 2:
		for point in CUTS:
			sandbox("%d-%s" % [slot,point])
			seed_paths()
			var other := FileAccess.get_sha256(SaveManager._slot_path(1-slot))
			check(SaveManager.load_game(slot),"seed read")
			MoneySystem.add_cash(17)
			GameManager.player_data.name = "New Player"
			SaveManager.test_stop = point
			check(not SaveManager.save_game(slot),"interruption "+point)
			SaveManager.test_stop = ""
			check(other==FileAccess.get_sha256(SaveManager._slot_path(1-slot)),"sibling unchanged")
			print("STAGED ",slot," ",point)

func restart() -> void:
	for slot in 2:
		for point in CUTS:
			sandbox("%d-%s" % [slot,point])
			var updated: bool = point in ["rotation","published","before_cleanup"]
			check(SaveManager.load_game(slot),"restart "+point)
			check(life.city==(slot==1) and MoneySystem.cash==(517 if updated else 500),"whole balance "+point)
			check(GameManager.player_data.name==("New Player" if updated else "Player"),"whole identity "+point)
			check(SaveManager.recovered==(point=="rotation"),"correct recovery indication")
			print("REOPEN ",slot," ",point," ",MoneySystem.cash," recovered=",SaveManager.recovered)
			check(SaveManager.save_game(slot) and SaveManager.load_game(slot),"repair "+point)
			check(not SaveManager.recovered,"primary valid after restart")
			check(SaveManager.load_game(1-slot) and MoneySystem.cash==500,"independent sibling")
			check(life.city==(slot==0),"sibling world")

func hazards(slot: int) -> void:
	sandbox("bad-%d" % slot)
	seed_paths()
	var path := SaveManager._slot_path(slot)
	var other := SaveManager._slot_path(1-slot)
	var other_hash := FileAccess.get_sha256(other)
	put_file(path+".bak",originals[slot])
	put_file(path,originals[1-slot])
	check(SaveManager.load_game(slot) and SaveManager.recovered and life.city==(slot==1),"QA01 wrong world")
	check(SaveManager.save_game(slot) and FileAccess.get_sha256(other)==other_hash,"QA01 repair")
	check(FileAccess.get_sha256(path+".rejected-"+other_hash)==other_hash,"rejected bytes retained")
	SaveManager.delete_save(slot)
	put_file(path+".tmp",originals[slot])
	check(SaveManager.load_game(slot),"QA02 staged only")
	GameManager.player_data.name = ""
	check(not SaveManager.save_game(slot) and SaveManager.has_save(slot),"QA02 reject invalid replacement")
	check(SaveManager.load_game(slot),"QA02 still readable")
	check(SaveManager.save_game(slot) and FileAccess.file_exists(path+".bak"),"staged copy secured")
	for suffix in ["",".bak",".pending",".tmp"]:
		var future := SaveManager._snapshot().duplicate(true)
		future.save_version = 6
		var record := SaveManager._pack(future)
		put_file(path+suffix,record)
		var token := SaveManager._token(slot)
		check(not SaveManager.has_save(slot) and not SaveManager.load_game(slot),"QA03 no fallback")
		check(not SaveManager.save_game(slot) and "Newer" in SaveManager.last_error,"QA03 useful warning")
		check(not SaveManager.start_replacement(slot) and not SaveManager.delete_save(slot),"QA03 other paths blocked")
		check(SaveManager.preview(slot,path).is_empty() and token==SaveManager._token(slot),"QA03 untouched")
		put_file(path+suffix,originals[slot])
	SaveManager.delete_save(slot)
	put_file(path,"{")
	check(not SaveManager.load_game(slot) and not SaveManager.save_game(slot),"unreadable slot requires explicit replacement")
	check(FileAccess.get_file_as_string(path)=="{","no silent reset")
	check(SaveManager.start_replacement(slot),"explicit replacement")
	var primary := FileAccess.get_sha256(path)
	for capacity in [0,4,128]:
		SaveManager.test_capacity = capacity
		check(not SaveManager.save_game(slot),"short write "+str(capacity))
		SaveManager.test_capacity = -1
		check(FileAccess.get_sha256(path)==primary and SaveManager.load_game(slot),"short write retains primary")
	check(SaveManager.save_game(slot),"retry after freeing space")
	var token_after_retry := SaveManager._token(slot)
	for suffix in [".regions",".pending"]:
		var blocked: String = path+suffix
		check(DirAccess.make_dir_absolute(blocked)==OK,"prepare unwritable path")
		check(not SaveManager.save_game(slot) and SaveManager._token(slot)==token_after_retry,"write failure preserves both generations")
		check(DirAccess.remove_absolute(blocked)==OK,"remove test obstruction")
	check(SaveManager.load_game(slot) and not SaveManager.recovered,"no fallback needed after write failure")
	check(FileAccess.get_sha256(other)==other_hash,"sibling retained after failure cases")

func transfer(slot: int) -> void:
	sandbox("preview-%d" % slot)
	seed_paths()
	var path := SaveManager._slot_path(slot)
	var source := root.path_join("export%d.json" % slot)
	var other := SaveManager._slot_path(1-slot)
	var token := SaveManager._token(slot)
	check(SaveManager.export_copy(slot,source),"export")
	check(not SaveManager.export_copy(slot,source),"existing file protected")
	check(not SaveManager.export_copy(slot,other),"private directory protected")
	check(SaveManager.preview(slot,other).is_empty(),"wrong-world preview rejected")
	check(not SaveManager.preview(slot,source).is_empty(),"preview")
	SaveManager.cancel_preview()
	check(not SaveManager.confirm_restore(slot) and token==SaveManager._token(slot),"cancel does not change slot")
	check(SaveManager.load_game(slot),"load before preview")
	SaveManager.preview(slot,source)
	MoneySystem.add_cash(31)
	check(SaveManager.save_game(slot) and not SaveManager.confirm_restore(slot),"stale preview prevented")
	check(not SaveManager.preview(slot,source).is_empty(),"repeat preview")
	put_file(source,"changed after preview")
	check(SaveManager.confirm_restore(slot) and SaveManager.load_game(slot) and MoneySystem.cash==500,"restore uses approved bytes")
	check(not SaveManager.confirm_restore(slot),"confirmation is one-shot")
	check(not SaveManager.preview(slot,path+".bak").is_empty() and SaveManager.confirm_restore(slot),"restore previous")
	check(SaveManager.load_game(slot) and MoneySystem.cash==531,"previous money")
	var bad := SaveManager._snapshot().duplicate(true)
	bad.progress.regions = {}
	put_file(source,SaveManager._pack(bad))
	check(SaveManager.preview(slot,source).is_empty(),"inconsistent region projection")
	bad = SaveManager._snapshot().duplicate(true)
	bad.progress.map_revision = 8
	put_file(source,SaveManager._pack(bad))
	check(SaveManager.preview(slot,source).is_empty() and "map" in SaveManager.last_error,"unknown revision")
	put_file(source,"0".repeat(SaveManager.MAX_BYTES+1))
	check(SaveManager.preview(slot,source).is_empty(),"size cap")

func fixtures(input: String) -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(input.path_join("fixtures.json")))
	check(rows.size()==10,"reference count")
	for row in rows:
		var slot := int(row.slot)
		sandbox(row.file.get_basename())
		var old := input.path_join(row.file)
		var path := SaveManager._slot_path(slot)
		check(FileAccess.get_sha256(old)==row.sha256,"P00 digest")
		check(DirAccess.copy_absolute(old,path)==OK,"copy reference")
		check(SaveManager._inspect(path).get("version")==4,"format 4")
		check(not SaveManager.preview(slot,old).is_empty() and SaveManager.preview(1-slot,old).is_empty(),"world check")
		check(SaveManager.load_game(slot) and life.city==(slot==1),"read legacy")
		check(FileAccess.get_sha256(path)==row.sha256,"read-only migration")
		var prior := SaveManager._read(path)
		check(SaveManager.save_game(slot) and SaveManager.load_game(slot),"persist version 5")
		var current := SaveManager._read(path)
		check(SaveManager._inspect(path).get("version")==5 and FileAccess.get_sha256(path+".bak")==row.sha256,"backup retained")
		check(current.progress.generation==1 and current.progress.regions==prior.progress.regions,"facts retained")
		check(MoneySystem.cash==row.state.cash and life.state.plus.branch==row.state.choice,"credits and choice")
		check(life.state.job==row.state.job and life.state.step==row.state.step and life.state.house==row.state.house,"work and home")
		if slot==1 and life.state.sector.chapter>=2:
			var facts: Dictionary = current.progress.regions.sector63.entities
			var moved: Dictionary = current.player_data.duplicate(true)
			moved.life.x = moved.life.x + 1.25
			moved.life.z = moved.life.z - 2.75
			check(facts["sector63.ev.bench"].repaired_by==moved.player_id and SaveManager.Facts.deltas(moved)==current.progress.regions,"bench progress independent of position")
			var placements := {"sector63.ev.bench":Vector2(-504,80)}
			placements["sector63.ev.bench"] += Vector2(32,16)
			check(placements.keys().all(func(k): return facts[k].repaired_by==moved.player_id),"moved bench keeps its player")
		print("MIGRATED ",row.file," cash=",MoneySystem.cash," generation=",current.progress.generation)

func _ready() -> void:
	if not OS.has_feature("editor") or OS.get_environment("PE_QA").is_empty():
		get_tree().quit(2)
		return
	await get_tree().process_frame
	if "--cut" in OS.get_cmdline_user_args():
		interrupt()
	else:
		restart()
		make_old()
		for slot in 2:
			hazards(slot)
			transfer(slot)
		if not OS.get_environment("PE_FIXTURES").is_empty():
			fixtures(OS.get_environment("PE_FIXTURES"))
	print("RECOVERY COMPLETE • %d passed • %d failed" % [passed,failed])
	get_tree().quit(1 if failed else 0)
