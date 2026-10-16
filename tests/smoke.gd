extends SceneTree
## Loads every gameplay script and constructs each screen to catch UI parse errors.

var failed := false


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_load_scripts("res://scripts")
	for path: String in ["res://scenes/main.tscn", "res://scenes/home.tscn", "res://scenes/dive.tscn"]:
		var scene := load(path) as PackedScene
		if scene == null:
			failed = true
			continue
		var instance := scene.instantiate()
		if instance == null:
			failed = true
		else:
			instance.free()
	print("Script and scene smoke test: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)


func _load_scripts(path: String) -> void:
	var dir := DirAccess.open(path)
	for folder: String in dir.get_directories():
		_load_scripts(path.path_join(folder))
	for file: String in dir.get_files():
		if file.ends_with(".gd"):
			var script := load(path.path_join(file)) as GDScript
			if script == null or not script.can_instantiate():
				failed = true
				push_error("Smoke test could not load " + path.path_join(file))
