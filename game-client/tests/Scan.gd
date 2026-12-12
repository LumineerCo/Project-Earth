## Scan.gd
## Compile the whole repository and run the original suites inside a live tree.
## Stage 2.12
extends Node

var count := 0
var failed := 0

func _ready() -> void:
	scan("res://")
	for suite in [CoreSystemsTest, SaveSystemTest, WorldTimeTest]:
		var test: Node = suite.new()
		add_child(test)
		test.run_all()
		failed += int(test._results.failed)
	print("SCAN COMPLETE • %d resources • %d failures" % [count,failed])
	get_tree().quit(1 if failed else 0)

func scan(path: String) -> void:
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".tres"):
			count += 1
			var resource := load(path.path_join(f))
			if not resource or (resource is GDScript and not resource.can_instantiate()):
				failed += 1
				print("LOAD FAILED ",path,f)
	for f in DirAccess.get_directories_at(path):
		if not f.begins_with(".") and f != "exports":
			scan(path.path_join(f))
