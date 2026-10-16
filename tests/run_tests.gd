extends SceneTree
## Headless regression tests for the pure game rules (no autoloads, no rendering).
## Run: godot --headless --path . -s res://tests/run_tests.gd

var _passed := 0
var _failed: Array[String] = []
var _current := ""


func _init() -> void:
	for t: String in [
		"test_world_deterministic", "test_world_bounds_and_starters", "test_dig_down_and_no_up",
		"test_bedrock_never_breaks", "test_oxygen_only_underwater", "test_rescue_on_empty_oxygen",
		"test_full_cargo_blocks_ore", "test_treasure_once", "test_frame_rate_independent_drilling",
		"test_crab_damage_cooldown", "test_upgrades", "test_sell_once", "test_goals",
		"test_net_offline_math", "test_net_clock_backwards", "test_save_roundtrip_and_backup",
		"test_humor_chain_and_gentle_effects", "test_curio_goes_to_cargo",
	]:
		_current = t
		call(t)
	print("\n%d checks passed, %d failed" % [_passed, _failed.size()])
	for f in _failed:
		print("  FAIL ", f)
	quit(1 if not _failed.is_empty() else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed.append("%s: %s" % [_current, what])


func _sim(world: WorldModel = null, p: Progress = null) -> DiveSim:
	return DiveSim.new(world if world != null else WorldModel.new(), p if p != null else Progress.new())


func _run(sim: DiveSim, dir: String, seconds: float, dt: float = 1.0 / 60.0) -> void:
	var t := 0.0
	while t < seconds:
		sim.update(dt, dir)
		t += dt


func test_world_deterministic() -> void:
	var a := WorldModel.new(7241)
	var b := WorldModel.new(7241)
	var c := WorldModel.new(99)
	check(a.tiles == b.tiles, "same seed gives same tiles")
	check(a.tiles != c.tiles, "different seed differs")


func test_world_bounds_and_starters() -> void:
	var w := WorldModel.new()
	var closed := true
	for y in WorldModel.HEIGHT:
		closed = closed and w.get_tile(0, y) == WorldModel.Mat.BEDROCK and w.get_tile(WorldModel.WIDTH - 1, y) == WorldModel.Mat.BEDROCK
	for x in WorldModel.WIDTH:
		closed = closed and w.get_tile(x, WorldModel.HEIGHT - 1) == WorldModel.Mat.BEDROCK
	check(closed, "world closed by bedrock")
	for x in [14, 15, 17, 18]:
		check(w.get_tile(x, 7) == WorldModel.Mat.COPPER, "starter copper at %d,7" % x)
	check(w.get_tile(WorldModel.TREASURE.x, WorldModel.TREASURE.y) == WorldModel.Mat.WATER, "treasure chamber open")
	check(w.get_tile(WorldModel.START.x, WorldModel.START.y + 1) == WorldModel.Mat.WATER, "water below the dock")
	check(w.get_tile(WorldModel.STARTER_CURIO.x, WorldModel.STARTER_CURIO.y) == WorldModel.Mat.CURIO, "starter curio placed")


func test_dig_down_and_no_up() -> void:
	var sim := _sim()
	_run(sim, "down", 0.5)
	check(sim.pos.y == 6, "swims down to seabed row 6 (got %d)" % sim.pos.y)
	_run(sim, "down", 0.5)
	check(sim.pos.y >= 7, "drills down into sand/ore")
	var w := sim.world
	var y := sim.pos.y
	# Fill above with sand and confirm upward drilling is refused.
	w.set_tile(sim.pos.x, y - 1, WorldModel.Mat.SAND)
	_run(sim, "up", 1.0)
	check(sim.pos.y == y, "cannot drill upward")
	w.set_tile(sim.pos.x, y - 1, WorldModel.Mat.WATER)
	_run(sim, "up", 0.3)
	check(sim.pos.y < y, "can swim up through open water")


func test_bedrock_never_breaks() -> void:
	var p := Progress.new()
	p.levels.drill = Progress.MAX_LEVEL
	var sim := _sim(null, p)
	sim.pos = Vector2i(1, 20)
	sim.world.set_tile(1, 20, WorldModel.Mat.WATER)
	_run(sim, "left", 5.0)
	check(sim.world.get_tile(0, 20) == WorldModel.Mat.BEDROCK and sim.pos.x == 1, "bedrock intact at max drill")


func test_oxygen_only_underwater() -> void:
	var sim := _sim()
	_run(sim, "", 5.0)
	check(is_equal_approx(sim.oxygen, sim.progress.oxygen_max()), "no drain at surface")
	sim.pos = Vector2i(16, 5)
	_run(sim, "", 10.0)
	check(absf(sim.oxygen - (sim.progress.oxygen_max() - 10.0)) < 0.1, "drains 1/s underwater (%.2f)" % sim.oxygen)


func test_rescue_on_empty_oxygen() -> void:
	var sim := _sim()
	sim.pos = Vector2i(16, 5)
	sim.cargo = [{"kind": "copper", "value": 18}]
	sim.oxygen = 0.5
	_run(sim, "", 1.0)
	check(sim.result == DiveSim.Result.RESCUED, "rescued when oxygen hits zero")


func test_full_cargo_blocks_ore() -> void:
	var sim := _sim()
	for i in sim.progress.cargo_max():
		sim.cargo.append({"kind": "copper", "value": 18})
	sim.pos = Vector2i(14, 6)
	_run(sim, "down", 3.0)
	check(sim.world.get_tile(14, 7) == WorldModel.Mat.COPPER and sim.pos == Vector2i(14, 6), "full cargo refuses ore")
	_run(sim, "right", 0.3)
	check(sim.pos == Vector2i(15, 6), "can still swim with full cargo")


func test_treasure_once() -> void:
	var p := Progress.new()
	var sim := _sim(null, p)
	sim.pos = WorldModel.TREASURE + Vector2i(-1, 0)
	sim.crab.phase = PI  # keep the crab away on the far side of its patrol
	_run(sim, "right", 0.2)
	check(p.shells == DiveSim.TREASURE_VALUE, "treasure banks %d" % DiveSim.TREASURE_VALUE)
	check(p.artifacts.has(DiveSim.ARTIFACT_ID), "compass artifact recorded")
	var restored := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	var sim2 := _sim(null, restored)
	sim2.pos = WorldModel.TREASURE + Vector2i(-1, 0)
	_run(sim2, "right", 0.2)
	check(restored.shells == DiveSim.TREASURE_VALUE, "treasure not paid twice after save/load")


func test_frame_rate_independent_drilling() -> void:
	var times: Array[float] = []
	for dt: float in [1.0 / 30.0, 1.0 / 144.0]:
		var sim := _sim()
		sim.pos = Vector2i(14, 6)
		var t := 0.0
		while sim.pos.y == 6 and t < 5.0:
			sim.update(dt, "down")
			t += dt
		times.append(t)
	check(absf(times[0] - times[1]) < 0.05, "drill time similar at 30 vs 144 fps (%s)" % str(times))


func test_crab_damage_cooldown() -> void:
	var sim := _sim()
	sim.pos = Vector2i(22, WorldModel.CRAB_ROW)
	sim.crab.phase = 0.0
	var before := sim.oxygen
	_run(sim, "", 0.5)
	var hits := 0
	for e: Dictionary in sim.events:
		if e.type == "crab_hit":
			hits += 1
	check(hits == 1, "one hit per cooldown (got %d)" % hits)
	check(sim.oxygen < before - 10.0 and sim.oxygen > before - 20.0, "single hit cost ~15s")


func test_upgrades() -> void:
	var p := Progress.new()
	check(p.upgrade_cost("drill") == 80 and p.upgrade_cost("oxygen") == 100 and p.upgrade_cost("cargo") == 65, "base costs match prototype")
	check(not p.buy_upgrade("drill"), "can't buy without shells")
	p.shells = 100000
	for i in 10:
		p.buy_upgrade("oxygen")
	check(p.levels.oxygen == Progress.MAX_LEVEL, "capped at level 4")
	check(p.oxygen_max() == 100.0 + 3 * 65.0, "oxygen formula")
	check(p.cargo_max() == 10, "cargo untouched")


func test_sell_once() -> void:
	var p := Progress.new()
	var cargo := [{"kind": "copper", "value": 18}, {"kind": "gold", "value": 55}]
	check(p.sell_cargo(cargo) == 73 and p.shells == 73, "sell pays 73")


func test_goals() -> void:
	var p := Progress.new()
	check(p.goal_state("lamp") == "active", "lamp active first")
	check(p.goal_state("computer") == "locked", "computer locked until lamp done")
	check(not p.complete_goal("lamp"), "can't complete unaffordable goal")
	p.shells = 150
	check(p.goal_state("lamp") == "ready", "lamp ready at 150")
	check(p.complete_goal("lamp") and p.shells == 0, "lamp bought")
	check(not p.complete_goal("lamp"), "no double completion")
	p.shells = 5000
	check(p.goal_state("computer") == "active", "computer needs a discovery")
	p.discoveries.append("rubber_duck")
	check(p.goal_state("computer") == "ready", "computer ready with discovery")
	# Delayed variant is cosmetic only: shells unchanged, goal still completable.
	var shown := ""
	for i in Progress.DELAY_VISITS:
		shown = p.note_dock_visit_for_goals()
	check(shown == "computer" and p.shells == 5000 and p.goal_state("computer") == "ready", "delay never penalizes")


func test_net_offline_math() -> void:
	var p := Progress.new()
	p.unlock_net(1000)
	p.net_advance(1000 + 20 * 60)
	check(p.net.stored == 1, "20 min -> 1 fish")
	var q := Progress.new()
	q.unlock_net(0)
	q.net_advance(2 * 3600)
	check(q.net.stored == 6, "2h fills 6 cap")
	var r := Progress.new()
	r.unlock_net(0)
	r.net_advance(8 * 3600)
	check(r.net.stored == 6, "8h never exceeds capacity")
	check(r.net_claim(8 * 3600) == 6 and r.shells == 36, "claim sells 6 fish")
	check(r.net_claim(8 * 3600) == 0, "repeat claim yields zero")
	var s := Progress.new()
	s.unlock_net(0)
	s.net_advance(30 * 60)
	check(s.net.stored == 1 and s.net.remainder == 600, "remainder kept between sessions")
	s.net_advance(40 * 60)
	check(s.net.stored == 2, "remainder completes next fish")


func test_net_clock_backwards() -> void:
	var p := Progress.new()
	p.unlock_net(10000)
	p.net_advance(10000 + 1200)
	p.net_advance(5000)
	check(p.net.stored == 1, "backward clock awards nothing")
	p.net_advance(10000 + 1200)
	check(p.net.stored == 1, "returning clock forward doesn't re-award")
	p.net_advance(10000 + 2400)
	check(p.net.stored == 2, "new time still accrues")


func test_save_roundtrip_and_backup() -> void:
	var path := "user://test_save.json"
	SaveService.delete_all(path)
	var p := Progress.new()
	p.shells = 321
	p.goals_done = ["lamp"]
	p.levels.drill = 3
	var w := WorldModel.new()
	w.set_tile(16, 7, WorldModel.Mat.WATER)
	var data := p.to_dict()
	data["modified_tiles"] = w.modified_to_array()
	check(SaveService.save(data, path), "save ok")
	var loaded := SaveService.load_data(path)
	var p2 := Progress.from_dict(loaded)
	var w2 := WorldModel.new(p2.world_seed)
	w2.apply_modified(loaded.modified_tiles)
	check(p2.shells == 321 and p2.goals_done == ["lamp"] and p2.levels.drill == 3, "progress round-trips")
	check(w2.get_tile(16, 7) == WorldModel.Mat.WATER, "excavated tile persists")
	p.shells = 999
	SaveService.save(p.to_dict(), path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ corrupted")
	f.close()
	var recovered := SaveService.load_data(path)
	check(int(recovered.get("shells", -1)) == 321, "corrupt primary falls back to backup")
	SaveService.delete_all(path)


func test_humor_chain_and_gentle_effects() -> void:
	var p := Progress.new()
	p.stats.dives = 10
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var start_shells := p.shells
	var ids: Array = []
	for i in 80:
		var news := Humor.pick_away_news(p, rng)
		if not news.is_empty():
			ids.append(news.id)
		check(p.shells >= start_shells, "humor never takes shells")
		start_shells = p.shells
	check(ids.has("wife_pregnant"), "pregnancy gag fires")
	check(ids.has("wife_pregnant_2") and ids.find("wife_pregnant_2") > ids.find("wife_pregnant"), "its follow-up comes later")
	check(ids.count("wife_pregnant") == 1, "one-off gag only once")
	check(p.has_flag("hamsters") == ids.has("daughter_pregnant"), "hamster flag set by its gag")


func test_curio_goes_to_cargo() -> void:
	var sim := _sim()
	var c := WorldModel.STARTER_CURIO
	sim.pos = c + Vector2i(0, -1)
	sim.world.set_tile(sim.pos.x, sim.pos.y, WorldModel.Mat.WATER)
	_run(sim, "down", 2.0)
	check(sim.cargo.size() == 1 and sim.cargo[0].kind == "curio", "curio collected into cargo")
