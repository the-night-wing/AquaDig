extends SceneTree
## Desktop proxy only: chunk CPU time, visible terrain traversal and sparse save size.
## Run with --headless --path . -s res://tests/benchmark.gd.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := WorldModel.new()
	var started := Time.get_ticks_usec()
	for row in range(150, WorldModel.HEIGHT, WorldModel.CHUNK):
		world.get_tile(16, row)
	var chunks_ms := (Time.get_ticks_usec() - started) / 1000.0
	var terrain = load("res://scripts/dive/terrain_view.gd").new()
	terrain.setup(world)
	root.add_child(terrain)
	var windows: Array = []
	for row: int in [250, 800, 1400, 2400, 3600]:
		started = Time.get_ticks_usec()
		for frame in 20:
			terrain.update_window(Rect2(320, (row + frame) * 40, 540, 960))
			await process_frame
		windows.append({"row": row, "wall_ms_per_frame": (Time.get_ticks_usec() - started) / 20000.0})
	for row in range(7, 3900):
		for x in range(10, 16):
			if WorldModel.bombable(x, row, world.get_tile(x, row)):
				world.set_tile(x, row, WorldModel.Mat.WATER)
	var save := Progress.new().to_dict()
	save["modified_tiles"] = world.modified_to_array()
	var bytes := JSON.stringify(save, "\t").to_utf8_buffer().size()
	print(JSON.stringify({"chunk_generation_ms": chunks_ms, "terrain_windows": windows, "modified_tiles": world.modified.size(), "save_bytes": bytes, "note": "Headless wall time includes engine scheduling; no GPU/phone claim."}))
	terrain.queue_free()
	quit(0 if chunks_ms < 5000 and bytes < 2000000 else 1)
