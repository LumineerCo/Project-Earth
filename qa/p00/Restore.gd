## Run after Replay in a fresh process. Only synthetic test profiles are used.
extends "res://tests/Journey.gd"

var out := OS.get_environment("PE_REPLAY")
var results := []
var lookup := {}
var restored := []

# Each disk image represents a separate stop. A is the prior checkpoint,
# B the next, X an incomplete file and C the other campaign.
const STOPS := [
	["primary", {"":"A"}, "A"],
	["torn write", {"":"A",".pending":"X"}, "A"],
	["pending closed", {"":"A",".pending":"B"}, "A"],
	["before rotation", {"":"A",".tmp":"B"}, "A"],
	["after rotation", {".tmp":"B",".bak":"A"}, "B"],
	["after commit", {"":"B",".bak":"A"}, "B"],
	["corrupt primary", {"":"X",".bak":"A"}, "A"],
	["wrong campaign", {"":"C",".bak":"A"}, "A"],
	["first verified stage", {".tmp":"B"}, "B"],
	["two bad copies", {"":"X",".tmp":"X",".bak":"A"}, "A"],
	["only pending", {".pending":"B"}, ""],
	["no valid copy", {"":"X",".tmp":"X",".bak":"X"}, ""]
]

func folder(label: String) -> void:
	SaveManager.directory = "user://p00-restore/"+label+"/"
	expect(DirAccess.make_dir_recursive_absolute(SaveManager.directory)==OK,"Sandbox "+label)

func copy_sample(name: String, target: String) -> void:
	expect(DirAccess.copy_absolute(out.path_join(name),target)==OK,"Stage "+name)

func matches(row: Dictionary) -> bool:
	var s: Dictionary = GameManager.player_data.life
	var expected: Dictionary = row.state
	var raw := SaveManager._candidate(int(row.slot),out.path_join(row.file))
	if raw.is_empty() or GameManager.player_data.name!="QA Player" or GameManager.world_seed!=215:
		return false
	if s.has("sector")!=(row.slot==1) or MoneySystem.cash!=expected.cash:
		return false
	if s.x!=raw.player_data.life.x or s.z!=raw.player_data.life.z or s.furniture!=raw.player_data.life.furniture:
		return false
	for key in ["job","step","region","driving","house","shifts","finished"]:
		if s[key]!=expected[key]:
			return false
	return (s.stamps.size()==expected.stamps and s.plus.active==expected.active and
			s.plus.stage==expected.stage and s.plus.branch==expected.choice and
			s.get("sector",{}).get("chapter",-1)==expected.chapter)

func read_sample(row: Dictionary) -> void:
	var slot := int(row.slot)
	var path := out.path_join(row.file)
	var dest := SaveManager._slot_path(slot)
	expect(FileAccess.get_sha256(path)==row.sha256,"File digest "+row.file)
	copy_sample(row.file,dest)
	expect(SaveManager._candidate(1-slot,dest).is_empty(),"Reject wrong slot "+row.file)
	var ok := SaveManager.load_game(slot) and not SaveManager.recovered and matches(row)
	expect(ok,"Load "+row.file)
	var committed := ok and SaveManager.save_game(slot) and SaveManager.load_game(slot) and matches(row)
	expect(committed,"Re-save "+row.file)
	restored.append({"file":row.file,"loaded":ok,"round_trip":committed})

func interruption(slot: int, index: int) -> void:
	var test: Array = STOPS[index]
	var files: Dictionary = test[1]
	var expected: String = test[2]
	var before := failed
	folder("slot%d-case%d" % [slot,index])
	var names := {
		"A":"noida-start.json" if slot else "islands-start.json",
		"B":"noida-market.json" if slot else "islands-taxi.json",
		"C":"islands-start.json" if slot else "noida-start.json"
	}
	var path := SaveManager._slot_path(slot)
	var other := SaveManager._slot_path(1-slot)
	copy_sample(names.C,other)
	var originals := {}
	for suffix in files:
		if files[suffix]=="X":
			var broken := FileAccess.open(path+suffix,FileAccess.WRITE)
			broken.store_string("{")
			broken.close()
		else:
			copy_sample(names[files[suffix]],path+suffix)
		originals[suffix] = FileAccess.get_sha256(path+suffix)
	var cash := MoneySystem.cash
	var player: Dictionary = GameManager.player_data.duplicate(true)
	var ok := SaveManager.load_game(slot)
	var recovery := ok and SaveManager.recovered
	var observed := ""
	if ok:
		for key in ["A","B"]:
			if matches(lookup[names[key]]):
				observed = key
	expect(ok==(expected!="") and observed==expected,"Valid generation "+test[0])
	expect(recovery==(expected!="" and files.get("","")!=expected),"Recovery flag "+test[0])
	for suffix in originals:
		expect(FileAccess.get_sha256(path+suffix)==originals[suffix],"Read preserves source "+test[0])
	var loaded_cash: Variant = MoneySystem.cash if ok else null
	if expected=="":
		expect(GameManager.player_data==player and MoneySystem.cash==cash,"Rejection keeps live session")
	elif ok:
		expect(SaveManager.save_game(slot) and SaveManager.load_game(slot) and not SaveManager.recovered
			and matches(lookup[names[expected]]),"Repair and reopen "+test[0])
	expect(FileAccess.get_sha256(other)==lookup[names.C].sha256,"Other campaign untouched")
	results.append({"slot":slot,"stop":test[0],"files":files,"expected":expected,"observed":observed,
		"loaded":ok,"recovered":recovery,"cash":loaded_cash,"pass":failed==before})

func run(controller: Node) -> void:
	game = controller
	life = game.life
	assert(OS.has_feature("editor") and not out.is_empty())
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("fixtures.json")))
	for row in rows:
		lookup[row.file] = row
		folder(row.file.get_basename())
		read_sample(row)
	for slot in 2:
		for index in STOPS.size():
			interruption(slot,index)
	var f := FileAccess.open(out.path_join("interruption.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify({"reloads":restored,"interruptions":results},"  ",true,true)+"\n")
	f.close()
	game.tone.stop()
	OS.delay_msec(300)
	print("P00 RESTORE COMPLETE • %d passed • %d failed • %d samples • %d cases" % [passed,failed,rows.size(),results.size()])
	get_tree().quit(1 if failed else 0)
