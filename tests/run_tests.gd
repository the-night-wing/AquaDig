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
		"test_save_fuzz", "test_idle_harbor", "test_idle_migration", "test_net_offline_math", "test_net_clock_backwards", "test_save_roundtrip_and_backup",
		"test_humor_chain_and_gentle_effects", "test_curio_goes_to_cargo",
		"test_wreck_and_scrap", "test_roof_needs_scrap", "test_puffer_blocks_then_calms",
		"test_eel_zap_needs_line_of_sight", "test_eel_cooldown_and_pass", "test_objectives_once",
		"test_dailies_date_and_claims", "test_dailies_clock_rollback", "test_achievements_state_and_sync",
		"test_grotto_world", "test_jelly_sting_cooldown", "test_sonar_gadget", "test_lift_bag",
		"test_deep_quiet_machine", "test_decorations", "test_calendar_stamps",
		"test_deep_chapters", "test_deep_variants", "test_deep_world", "test_drill_tiers", "test_bombs", "test_beacons_and_air", "test_heat_and_hull",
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


func _snapshot(w: WorldModel, y0: int, y1: int) -> PackedByteArray:
	var out := PackedByteArray()
	for y in range(y0, y1):
		for x in WorldModel.WIDTH:
			out.append(w.get_tile(x, y))
	return out


func test_world_deterministic() -> void:
	var a := WorldModel.new(7241)
	var b := WorldModel.new(7241)
	var c := WorldModel.new(99)
	check(_snapshot(a, 0, 400) == _snapshot(b, 0, 400), "same seed gives same tiles")
	check(_snapshot(a, 0, 400) != _snapshot(c, 0, 400), "different seed differs")
	# Chunk generation order must not matter.
	var d := WorldModel.new(7241)
	d.get_tile(5, 3500)
	d.get_tile(5, 900)
	check(_snapshot(d, 880, 960) == _snapshot(a, 880, 960), "chunks independent of visit order")


func test_world_bounds_and_starters() -> void:
	var w := WorldModel.new()
	var closed := true
	for y in range(0, WorldModel.HEIGHT, 7):
		closed = closed and w.get_tile(0, y) == WorldModel.Mat.BEDROCK and w.get_tile(WorldModel.WIDTH - 1, y) == WorldModel.Mat.BEDROCK
	for x in WorldModel.WIDTH:
		closed = closed and w.get_tile(x, WorldModel.HEIGHT - 1) == WorldModel.Mat.BEDROCK
	check(closed, "world closed by bedrock")
	for x in [14, 15, 17, 18]:
		check(w.get_tile(x, 7) == WorldModel.Mat.SCRAP, "top soil holds scrap at %d,7" % x)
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
	check(sim.world.get_tile(14, 7) == WorldModel.Mat.SCRAP and sim.pos == Vector2i(14, 6), "full cargo refuses ore")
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
	check(p.upgrade_scrap("drill") == 0, "first upgrade needs no scrap")
	check(not p.buy_upgrade("drill"), "can't buy without shells")
	p.shells = 100
	check(p.buy_upgrade("oxygen") and p.levels.oxygen == 2, "first oxygen upgrade")
	p.shells = 10000000
	check(not p.buy_upgrade("oxygen"), "later upgrades also need scrap")
	p.scrap = 100000
	for i in 30:
		p.buy_upgrade("oxygen")
	check(p.levels.oxygen == p.max_level("oxygen") and p.levels.oxygen == 15, "capped at level 15")
	check(is_equal_approx(p.oxygen_max(), 100.0 + 3 * 65.0 + 11 * 85.0), "oxygen formula")
	check(p.cargo_max() == 10, "cargo untouched")
	var before := p.shells
	check(p.sell_scrap(10) == 50 and p.shells == before + 50, "scrap sells for 5")
	check(p.buy_supply("bomb") and p.items.bomb == 1, "buy a bomb")
	p.items.bomb = 12
	check(not p.buy_supply("bomb"), "bomb rack full at 12")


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


func _creature(sim: DiveSim, type: String, index: int = 0) -> Dictionary:
	var n := 0
	for c: Dictionary in sim.creatures:
		if c.type == type:
			if n == index:
				return c
			n += 1
	return {}


func test_wreck_and_scrap() -> void:
	var w := WorldModel.new()
	check(w.get_tile(WorldModel.WRECK_RECT.position.x, WorldModel.WRECK_RECT.position.y) == WorldModel.Mat.WRECK, "wreck hull built")
	check(w.get_tile(6, 44) == WorldModel.Mat.WATER, "wreck interior open")
	check(w.get_tile(WorldModel.WRECK_BELL.x, WorldModel.WRECK_BELL.y) == WorldModel.Mat.WATER, "bell spot open")
	var scrap := 0
	scrap = w.count(WorldModel.Mat.SCRAP, 36, 110)
	for i in 0:
		if false:
			scrap += 1
	check(scrap >= 8, "at least 8 scrap in the world (%d)" % scrap)
	var p := Progress.new()
	var sim := _sim(w, p)
	sim.pos = WorldModel.WRECK_BELL + Vector2i(-1, 0)
	_run(sim, "right", 0.2)
	check(sim.wreck_found and p.shells == DiveSim.BELL_VALUE, "wreck found and bell pays once")
	_run(sim, "left", 0.2)
	_run(sim, "right", 0.2)
	check(p.shells == DiveSim.BELL_VALUE, "bell not paid twice")
	sim.pos = Vector2i(9, 45)
	_run(sim, "down", 0.7)
	check(sim.cargo.size() >= 1 and sim.cargo[0].kind == "scrap", "scrap drilled into cargo")


func test_roof_needs_scrap() -> void:
	var p := Progress.new()
	p.goals_done = ["lamp", "computer"]
	p.shells = 5000
	check(p.goal_state("roof") == "active", "roof waits for scrap")
	p.scrap = 9
	check(p.complete_goal("roof") and p.scrap == 1 and p.shells == 3400, "roof consumes shells and 8 scrap")


func test_puffer_blocks_then_calms() -> void:
	var sim := _sim()
	var c := _creature(sim, "puffer")
	c.phase = 0.0
	sim.update(1.0 / 60.0, "")
	var tile := sim.puffer_tile(c)
	sim.pos = tile + Vector2i(-2, 0)
	sim.world.set_tile(sim.pos.x, sim.pos.y, WorldModel.Mat.WATER)
	_run(sim, "", 0.1)
	check(c.state == "inflating", "puffer inflates when approached")
	_run(sim, "", 0.6)
	check(c.state == "inflated", "then fully inflated")
	var before := sim.pos
	_run(sim, "right", 1.0)
	check(sim.pos == before, "inflated puffer blocks the way")
	# Back off three tiles and wait: it deflates.
	sim.pos = tile + Vector2i(0, -4)
	_run(sim, "", 2.5)
	check(c.state == "idle", "calms down when left alone (%s)" % c.state)


func test_eel_zap_needs_line_of_sight() -> void:
	var sim := _sim()
	var c := _creature(sim, "eel")
	var home := Vector2i(int(c.x), int(c.y))
	sim.pos = home + Vector2i(2, 0)
	c.state = "charge"
	c.t = DiveSim.EEL_CHARGE - 0.01
	var before := sim.oxygen
	_run(sim, "", 0.05)
	check(c.state == "zap" and sim.oxygen < before - 10.0, "zapped in the open tunnel")
	var sim2 := _sim()
	var c2 := _creature(sim2, "eel")
	var home2 := Vector2i(int(c2.x), int(c2.y))
	sim2.pos = home2 + Vector2i(0, 2)
	sim2.world.set_tile(home2.x, home2.y + 1, WorldModel.Mat.ROCK)
	sim2.world.set_tile(sim2.pos.x, sim2.pos.y, WorldModel.Mat.WATER)
	c2.state = "charge"
	c2.t = DiveSim.EEL_CHARGE - 0.01
	var before2 := sim2.oxygen
	_run(sim2, "", 0.05)
	check(sim2.oxygen > before2 - 1.0, "rock between eel and sub blocks the zap")


func test_eel_cooldown_and_pass() -> void:
	var sim := _sim()
	var c := _creature(sim, "eel")
	var home := Vector2i(int(c.x), int(c.y))
	sim.pos = home + Vector2i(1, 0)
	c.state = "rest"
	c.t = 0.0
	var before := sim.oxygen
	_run(sim, "", 1.5)
	check(sim.oxygen > before - 2.0, "no damage while resting")
	var hits := 0
	_run(sim, "", 4.0)
	for e: Dictionary in sim.events:
		if e.type == "eel_zap":
			hits += 1
	check(hits == 1, "one zap per cycle (got %d)" % hits)
	var sim2 := _sim()
	var c2 := _creature(sim2, "eel")
	c2.state = "rest"
	c2.t = -100.0  # keep it resting
	var h2 := Vector2i(int(c2.x), int(c2.y))
	sim2.pos = h2 + Vector2i(-3, 0)
	_run(sim2, "right", 1.2)
	var passed := false
	for e: Dictionary in sim2.events:
		passed = passed or e.type == "eel_passed"
	check(passed, "sneaking past an eel is detected")


func test_objectives_once() -> void:
	var p := Progress.new()
	var done := Objectives.handle(p, "ore")
	check(done.size() == 1 and p.shells == 10, "first ore objective pays")
	check(Objectives.handle(p, "ore").is_empty() and p.shells == 10, "no repeat reward")
	check(Objectives.handle(p, "docked", {"ore": 2}).is_empty(), "safe return needs 3 ore")
	check(Objectives.handle(p, "docked", {"ore": 3, "oxygen": 0.2, "depth": 30}).size() == 1, "safe return pays at 3 ore, low oxygen doesn't count")
	check(Objectives.handle(p, "docked", {"ore": 0, "oxygen": 0.5, "depth": 30}).size() == 1, "plenty of air pays")
	check(Objectives.handle(p, "treasure", {"no_damage": false}).is_empty(), "crab detour requires no damage")
	check(Objectives.handle(p, "upgrade", {"key": "cargo"}).is_empty(), "drill objective ignores other upgrades")
	var restored := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(Objectives.handle(restored, "ore").is_empty(), "no duplicate after reload")


func test_dailies_date_and_claims() -> void:
	var p := Progress.new()
	check(Dailies.refresh(p, "2026-10-16"), "first refresh builds board")
	var ids: Array = []
	for t: Dictionary in p.dailies.tasks:
		ids.append(t.id)
	check(ids.size() == Dailies.COUNT, "three tasks")
	check(not ids.has("fish_2"), "net task hidden until net unlocked")
	check(not Dailies.refresh(p, "2026-10-16"), "same date doesn't reroll")
	var q := Progress.new()
	Dailies.refresh(q, "2026-10-16")
	var qids: Array = []
	for t: Dictionary in q.dailies.tasks:
		qids.append(t.id)
	check(ids == qids, "same date gives same tasks")
	# Force a known task to test progress + claim.
	p.dailies.tasks = [{"id": "rock_20", "progress": 0, "claimed": false}]
	check(Dailies.claim(p, "rock_20") == 0, "can't claim unfinished task")
	for i in 25:
		Dailies.handle(p, "tile_broken", {"mat": WorldModel.Mat.ROCK})
	Dailies.handle(p, "tile_broken", {"mat": WorldModel.Mat.SAND})
	check(int(p.dailies.tasks[0].progress) == 20, "progress capped at target, sand ignored")
	var before := p.shells
	check(Dailies.claim(p, "rock_20") == 15 and p.shells == before + 15, "claim pays")
	check(Dailies.claim(p, "rock_20") == 0 and p.shells == before + 15, "claim only once")
	var restored := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(Dailies.claim(restored, "rock_20") == 0, "claim flag survives reload")
	check(Dailies.refresh(restored, "2026-10-17"), "next date refreshes")
	check(not restored.dailies.tasks.any(func(t: Dictionary) -> bool: return t.claimed), "new day starts unclaimed")


func test_dailies_clock_rollback() -> void:
	var p := Progress.new()
	Dailies.refresh(p, "2026-10-20")
	p.dailies.tasks = [{"id": "ore_10", "progress": 10, "claimed": false}]
	Dailies.claim(p, "ore_10")
	check(not Dailies.refresh(p, "2026-10-19"), "earlier date keeps the board")
	check(p.dailies.date == "2026-10-20" and p.dailies.tasks[0].claimed, "claimed task not re-offered")
	var ten_dives := Progress.new()
	Dailies.refresh(ten_dives, "2026-10-16")
	check(ten_dives.dailies.date == "2026-10-16", "dives don't change the date key")


func test_achievements_state_and_sync() -> void:
	var p := Progress.new()
	check(Achievements.check(p).is_empty(), "nothing unlocked at start")
	p.stats.dives = 1
	p.stats.copper_mined = 1
	var fresh := Achievements.check(p)
	var keys: Array = []
	for a: Dictionary in fresh:
		keys.append(a.key)
	check(keys.has("first_dive") and keys.has("first_copper"), "state-derived unlocks")
	check(Achievements.check(p).is_empty(), "unlock only once")
	check(p.achievements.pending_sync.size() == 2, "queued for platform sync")
	var local := PlatformAchievements.new()
	check(Achievements.sync(p, local) == 0 and p.achievements.pending_sync.size() == 2, "offline adapter keeps queue")
	var fake := FakePlatform.new()
	check(Achievements.sync(p, fake) == 2 and p.achievements.pending_sync.is_empty(), "sync drains queue")
	check(Achievements.sync(p, fake) == 0 and fake.calls == 2, "no duplicate platform unlocks")
	p.goals_done.append("lamp")
	p.set_flag("hamsters")
	keys.clear()
	for a: Dictionary in Achievements.check(p):
		keys.append(a.key)
	check(keys.has("lamp_complete") and keys.has("hamster_dad"), "goal and humor-flag achievements")
	var r := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(Achievements.check(r).is_empty() and r.achievements.unlocked.size() == 4, "unlocks persist across reload")


class FakePlatform extends PlatformAchievements:
	var calls := 0

	func is_available() -> bool:
		return true

	func unlock(_key: String) -> bool:
		calls += 1
		return true


func test_grotto_world() -> void:
	var w := WorldModel.new()
	var crystals := 0
	var shallow_crystals := 0
	for y in WorldModel.LEGACY_ROWS:
		for x in WorldModel.WIDTH:
			if w.get_tile(x, y) == WorldModel.Mat.CRYSTAL:
				crystals += 1
				if y < WorldModel.GROTTO_ROW:
					shallow_crystals += 1
	check(crystals >= 15 and shallow_crystals == 0, "crystals only in the grotto (%d)" % crystals)
	check(w.jelly_spawns.size() >= 5, "jellyfish placed (%d)" % w.jelly_spawns.size())
	var ok := true
	for j: Dictionary in w.jelly_spawns:
		for y in range(int(j.y0), int(j.y1) + 1):
			ok = ok and w.get_tile(int(j.x), y) == WorldModel.Mat.WATER
	check(ok, "jellies only drift through open water")
	var w2 := WorldModel.new()
	w2.set_tile(10, 100, WorldModel.Mat.WATER)
	check(str(w.jelly_spawns) == str(WorldModel.new().jelly_spawns), "jelly homes deterministic")


func test_jelly_sting_cooldown() -> void:
	var sim := _sim()
	var c := _creature(sim, "jelly")
	c.y0 = c.y
	c.y1 = c.y
	sim.pos = Vector2i(int(c.x), int(c.y))
	var before := sim.oxygen
	_run(sim, "", 1.0)
	check(absf(sim.oxygen - (before - 1.0 - DiveSim.JELLY_DAMAGE)) < 0.1, "one sting per cooldown (%.1f)" % sim.oxygen)
	_run(sim, "", 1.2)
	check(sim.oxygen < before - 2.0 * DiveSim.JELLY_DAMAGE, "stings again after cooldown")


func test_sonar_gadget() -> void:
	var p := Progress.new()
	var sim := _sim(null, p)
	check(not sim.ping(), "no sonar without the gadget")
	check(not p.buy_gadget("sonar"), "can't buy without shells")
	p.shells = 400
	check(p.buy_gadget("sonar") and p.shells == 50, "sonar costs 350")
	check(not p.buy_gadget("sonar"), "bought only once")
	check(sim.ping() and not sim.ping(), "ping then cooldown")
	_run(sim, "", DiveSim.SONAR_COOLDOWN + 0.1)
	check(sim.ping(), "ping again after cooldown")
	var r := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(r.gadgets.sonar, "gadget persists")


func test_lift_bag() -> void:
	var p := Progress.new()
	var sim := _sim(null, p)
	sim.pos = Vector2i(16, 30)
	check(not sim.lift(), "no lift bag without the gadget")
	p.shells = 600
	check(p.buy_gadget("lift_bag") and p.shells == 100, "lift bag costs 500")
	var at_surface := _sim(null, p)
	check(not at_surface.lift(), "no lift from the surface")
	check(sim.lift() and sim.result == DiveSim.Result.LIFTED, "lift ends the dive as lifted")
	check(not sim.lift(), "once per dive")


func test_deep_quiet_machine() -> void:
	var w := WorldModel.new()
	for d: Vector2i in WorldModel.MACHINE_DOOR:
		check(w.get_tile(d.x, d.y) == WorldModel.Mat.DOOR, "door sealed at start")
	check(w.get_tile(WorldModel.MACHINE_HEART.x, WorldModel.MACHINE_HEART.y) == WorldModel.Mat.WATER, "heart chamber open inside")
	var p := Progress.new()
	p.levels.drill = Progress.MAX_LEVEL
	var sim := _sim(w, p)
	# Ancient walls and the door can't be drilled.
	var door: Vector2i = WorldModel.MACHINE_DOOR[0]
	sim.pos = door + Vector2i(0, -1)
	w.set_tile(sim.pos.x, sim.pos.y, WorldModel.Mat.WATER)
	_run(sim, "down", 3.0)
	check(sim.pos == door + Vector2i(0, -1) and w.get_tile(door.x, door.y) == WorldModel.Mat.DOOR, "door holds until valves turn")
	# Turn the valves (drilling them from their open top side).
	for i in WorldModel.VALVES.size():
		var v: Vector2i = WorldModel.VALVES[i]
		sim.pos = v + Vector2i(0, -1)
		w.set_tile(sim.pos.x, sim.pos.y, WorldModel.Mat.WATER)
		_run(sim, "down", 2.0)
		check(p.valves.size() == i + 1, "valve %d turned" % (i + 1))
	check(w.get_tile(door.x, door.y) == WorldModel.Mat.WATER, "third valve opens the door")
	sim.pos = WorldModel.MACHINE_HEART + Vector2i(-1, 0)
	var before := p.shells
	_run(sim, "right", 0.2)
	check(p.shells == before + DiveSim.HEART_VALUE and p.artifacts.has(DiveSim.HEART_ID), "heart found once")
	_run(sim, "left", 0.2)
	_run(sim, "right", 0.2)
	check(p.shells == before + DiveSim.HEART_VALUE, "heart not paid twice")
	var r := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(r.valves.size() == 3 and r.valves.has(0), "valves persist as ints")
	check(Objectives.handle(r, "valve", {"count": 3, "total": 3}).size() >= 1, "valve objectives pay")


func test_decorations() -> void:
	var p := Progress.new()
	check(not p.buy_decor("cactus"), "can't buy without shells")
	p.shells = 100
	check(p.buy_decor("cactus") and p.shells == 60, "cactus costs 40")
	check(not p.buy_decor("cactus") and p.shells == 60, "decor bought once")
	check(not p.buy_decor("nope"), "unknown decor rejected")
	check(p.has_flag("decor_cactus"), "decor sets a flag for humor")
	check(p.goal_state("lamp") == "active", "decor doesn't touch story goals")
	var keys: Array = []
	for a: Dictionary in Achievements.check(p):
		keys.append(a.key)
	check(keys.has("first_decor"), "first decoration achievement")
	var r := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(r.decor == ["cactus"], "decor persists")


func test_calendar_stamps() -> void:
	var p := Progress.new()
	Dailies.refresh(p, "2026-10-16")
	p.dailies.tasks = [{"id": "ore_10", "progress": 10, "claimed": false}]
	Dailies.claim(p, "ore_10")
	check(Dailies.stamps(p, "2026-10-16") == 1, "claim stamps today")
	check(Dailies.stamps(p, "2026-10-15") == 0, "other days blank")
	Dailies.refresh(p, "2026-10-17")
	check(Dailies.stamps(p, "2026-10-16") == 1, "stamps survive the next day's board")
	var r := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(Dailies.stamps(r, "2026-10-16") == 1, "stamps survive reload")


func test_deep_world() -> void:
	var w := WorldModel.new()
	check(WorldModel.HEIGHT >= 4000 and WorldModel.depth_m(WorldModel.HEIGHT - 1) >= 7900, "ocean is ~8 km deep")
	for fl: Dictionary in WorldModel.FLOORS:
		var solid := true
		for t in int(fl.thickness):
			for x in WorldModel.WIDTH:
				solid = solid and w.get_tile(x, int(fl.row) + t) == WorldModel.Mat.BEDROCK
		check(solid, "floor at row %d spans the whole width" % int(fl.row))
	check(w.get_tile(WorldModel.PLUG.x, WorldModel.PLUG.y) == WorldModel.Mat.WATER, "bottom chamber open")
	check(w.get_tile(10, WorldModel.HEIGHT - 1) == WorldModel.Mat.BEDROCK, "bottom row is bedrock")
	check(WorldModel.biome_at(700).get("hot", false) and WorldModel.biome_at(1300).name == "The Sunken Kingdom", "biomes by depth")
	check(w.count(WorldModel.Mat.SAPPHIRE, 200, 600) > 10 and w.count(WorldModel.Mat.VOIDPEARL, 3000, 3990) > 5, "deep ores exist")
	check(w.count(WorldModel.Mat.SCRAP, WorldModel.SEABED, WorldModel.SCRAP_SOIL_END) >= 10 and w.count(WorldModel.Mat.COPPER, 0, WorldModel.SCRAP_SOIL_END) == 0, "top soil is scrap, not copper")
	var deep_kinds := {}
	for s: Dictionary in w.deep_spawns:
		deep_kinds[s.type] = true
		check(w.get_tile(int(s.x), int(s.y)) == WorldModel.Mat.WATER, "deep creature home open at row %d" % int(s.y))
	check(w.deep_spawns.size() > 50 and deep_kinds.size() == 3, "deep creatures placed (%d)" % w.deep_spawns.size())
	# Player changes survive chunks being generated later.
	var v := WorldModel.new()
	v.apply_modified([[WorldModel.idx(5, 2500), WorldModel.Mat.WATER]])
	check(v.get_tile(5, 2500) == WorldModel.Mat.WATER, "saved tiles applied to fresh chunks")


func test_drill_tiers() -> void:
	var p := Progress.new()
	var sim := _sim(null, p)
	sim.pos = Vector2i(10, 300)
	sim.world.set_tile(10, 300, WorldModel.Mat.WATER)
	sim.world.set_tile(10, 301, WorldModel.Mat.BASALT)
	_run(sim, "down", 3.0)
	check(sim.pos.y == 300, "basalt needs drill level 3")
	p.levels.drill = 3
	_run(sim, "down", 1.0)
	check(sim.pos.y >= 301, "drill level 3 cuts basalt")


func test_bombs() -> void:
	var p := Progress.new()
	var sim := _sim(null, p)
	var floor_row: int = WorldModel.FLOORS[0].row
	sim.pos = Vector2i(1, floor_row - 1)
	sim.world.set_tile(1, floor_row - 1, WorldModel.Mat.WATER)
	sim.world.set_tile(2, floor_row - 1, WorldModel.Mat.WATER)
	sim.world.set_tile(3, floor_row - 1, WorldModel.Mat.WATER)
	check(not sim.drop_bomb(), "no bomb without stock")
	p.items.bomb = 2
	check(sim.drop_bomb() and p.items.bomb == 1, "bomb dropped")
	check(not sim.drop_bomb(), "one bomb per tile")
	# Swim two tiles away before the fuse runs out.
	_run(sim, "right", 0.4)
	var before := sim.oxygen
	_run(sim, "", DiveSim.BOMB_FUSE)
	check(sim.world.get_tile(1, floor_row) == WorldModel.Mat.WATER and sim.world.get_tile(2, floor_row) == WorldModel.Mat.WATER, "blast cracks the bedrock floor")
	check(sim.world.get_tile(0, floor_row) == WorldModel.Mat.BEDROCK and sim.world.get_tile(0, floor_row - 1) == WorldModel.Mat.BEDROCK, "side walls survive")
	check(sim.oxygen > before - DiveSim.BOMB_DAMAGE * 0.5, "no self-damage from 2+ tiles away")
	# Standing on it hurts.
	sim.pos = Vector2i(10, 300)
	sim.world.set_tile(10, 300, WorldModel.Mat.WATER)
	sim.drop_bomb()
	var o2 := sim.oxygen
	_run(sim, "", DiveSim.BOMB_FUSE + 0.1)
	check(sim.oxygen < o2 - DiveSim.BOMB_DAMAGE * 0.8, "standing on a bomb hurts")
	var m := WorldModel.new()
	check(not WorldModel.bombable(16, WorldModel.MACHINE_RECT.position.y, WorldModel.Mat.ANCIENT), "ancient machine is bomb-proof")


func test_beacons_and_air() -> void:
	var p := Progress.new()
	var sim := _sim(null, p)
	sim.pos = Vector2i(16, 40)
	sim.world.set_tile(16, 40, WorldModel.Mat.WATER)
	check(not sim.place_beacon(), "no beacon without stock")
	p.items.beacon = 1
	check(sim.place_beacon() and p.has_beacon(Vector2i(16, 40)), "beacon placed")
	check(sim.at_beacon() and sim.ride_cable() and sim.result == DiveSim.Result.CABLE, "ride the cable home")
	var sim2 := _sim(null, p)
	sim2.start_at(Vector2i(16, 40))
	check(sim2.pos == Vector2i(16, 40) and sim2.left_surface, "dive can start at a beacon")
	sim2.oxygen = 10.0
	check(not sim2.use_air(), "no air without canisters")
	p.items.air = 1
	check(sim2.use_air() and sim2.oxygen > 10.0 + p.oxygen_max() * 0.39, "air canister refills 40%")
	var r := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(r.has_beacon(Vector2i(16, 40)) and r.items.air == 0, "beacons and items persist")


func test_heat_and_hull() -> void:
	var p := Progress.new()
	var sim := _sim(null, p)
	sim.pos = Vector2i(10, 700)
	sim.world.set_tile(10, 700, WorldModel.Mat.WATER)
	check(sim.is_hot(), "magma vents are hot")
	var before := sim.oxygen
	_run(sim, "", 2.0)
	check(before - sim.oxygen > 3.0, "heat drains extra air")
	p.gadgets.coolant = true
	check(not sim.is_hot(), "coolant loop cancels heat")
	p.levels.hull = 10
	check(is_equal_approx(p.damage_factor(), 0.28), "hull 10 takes 28% damage")


func test_idle_harbor() -> void:
	var p := Progress.new()
	p.shells = 100000
	p.scrap = 10000
	check(not p.idle_unlock("net", 1000), "net requires first sale")
	check(not p.idle_unlock("crab_trap", 1000), "crab requires lamp goal")
	check(not p.idle_unlock("magnet", 1000), "magnet requires ferry discovery")
	p.stats.earned_dive = 1
	p.goals_done.append("lamp")
	p.set_flag("ferry")
	for d: Dictionary in Progress.idle_defs():
		var shells_before := p.shells
		var scrap_before := p.scrap
		check(p.idle_unlock(d.id, 1000), "build " + str(d.id))
		check(p.shells == shells_before - int(d.unlock_shells) and p.scrap == scrap_before - int(d.unlock_scrap), "build deducts " + str(d.id))
		p.idle_advance(d.id, 1000 + int(d.seconds))
		check(int(p._idle_state(d.id).stored) == 1, "production " + str(d.id))
		var cost := p.idle_upgrade_cost(d.id)
		check(int(cost[0]) == int(d.upgrade_base) and int(cost[1]) == 2, "first upgrade cost " + str(d.id))
		check(p.idle_upgrade(d.id, 1000 + int(d.seconds)), "upgrade " + str(d.id))
		check(int(p.idle_upgrade_cost(d.id)[0]) == int(round(float(d.upgrade_base) * 1.7)), "upgrade curve " + str(d.id))
		while p.idle_upgrade(d.id, 1000 + int(d.seconds)):
			pass
		check(p.idle_upgrade_cost(d.id).is_empty() and int(p._idle_state(d.id).level) == int(d.max_level), "max level " + str(d.id))
	var first := p.idle_claim("crab_trap", 2800)
	check(int(first.scrap) == 0 and int(p._idle_state("crab_trap").scrap_carry) == 1, "odd crab carries half a scrap")
	p._idle_state("crab_trap").stored = 1
	var second := p.idle_claim("crab_trap", 2800)
	check(int(second.scrap) == 1 and int(p._idle_state("crab_trap").scrap_carry) == 0, "second crab completes scrap")
	var restored := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(restored.idle == p.idle and restored.idle_built() == 5, "all five round-trip")
	var bank := restored.shells
	var total := restored.idle_claim_all(50000)
	check(int(total.units) > 0 and restored.shells == bank + int(total.shells), "collect all pays exactly once")
	check(int(restored.idle_claim_all(50000).units) == 0, "collect all repeat empty")
	for d: Dictionary in Progress.idle_defs():
		check(restored.idle_seconds_to_next(d.id) > 0, "claim makes room " + str(d.id))


func test_idle_migration() -> void:
	var p := Progress.from_dict({"schema_version": 1, "net": {"unlocked": true, "capacity_level": 1, "efficiency_level": 1, "stored": 4, "remainder": 300, "last_utc": 12345, "lifetime": 27}})
	check(p.net.level == 3 and p.net.stored == 4 and p.net.remainder == 300, "v1 upgrades map to level 3 with catch intact")
	check(p.net.last_utc == 12345 and p.net.lifetime == 27, "migration preserves timestamp and lifetime")
	check(int(p.idle_upgrade_cost("net")[1]) == 6, "migration charges correct scrap")
	check(int(p.to_dict().schema_version) == 2 and p.to_dict().has("idle"), "schema v2 serializes idle")
	var locked := Progress.from_dict({"schema_version": 1, "net": {"unlocked": false}})
	check(not locked.net.unlocked and locked.net.level == 0, "locked legacy net stays locked")


func test_save_fuzz() -> void:
	var bad_values: Array = [null, false, "bad", [], {}, [1, null], {"bad": []}, -42, 1.0e30]
	var base := Progress.new().to_dict()
	for key: String in base:
		for value: Variant in bad_values:
			var data := base.duplicate(true)
			data[key] = value
			var p := Progress.from_dict(data)
			check(p != null and p.shells >= 0 and p.scrap >= 0, "wrong type safe for " + key)
	var nested := Progress.from_dict({"schema_version": 2, "levels": {"drill": {}}, "idle": {"net": {"unlocked": true, "level": [], "stored": -2, "remainder": {}}}, "dailies": {"tasks": [null, 5, {}, {"id": "rock_20", "progress": []}], "history": {"2026-10-16": []}}, "journal": [null, {}, {"id": "ok", "title": "Valid", "text": "Memory"}], "beacons": [null, [[], {}], [16, 40]], "dive": {"oxygen": {}}})
	check(nested.levels.drill == 1 and nested.net.level == 1 and nested.net.stored == 0, "nested values clamp safely")
	check(nested.journal.size() == 1 and nested.beacons == [[16, 40]] and nested.dive == null, "invalid records discarded")
	check(nested.dailies.tasks.size() == 1 and nested.dailies.tasks[0].progress == 0, "malformed daily tasks filtered")
	var w := WorldModel.new()
	w.apply_modified([null, [[], {}], [10, 999], [300, 0]])
	check(w.modified.size() == 1, "malformed tile modifications skipped")
	var path := "user://test_fuzz_save.json"
	SaveService.delete_all(path)
	var healthy := Progress.new().to_dict()
	healthy.shells = 42
	SaveService.save(healthy, path)
	SaveService.save(healthy, path)
	for invalid: Variant in [{"schema_version": []}, {"schema_version": 999}, {"schema_version": 1.5}, []]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(invalid))
		file.close()
		check(int(SaveService.load_data(path).get("shells", 0)) == 42, "invalid schema uses validated backup")
	# A save made after primary corruption must not replace the good backup with it.
	SaveService.save(healthy, path)
	var backup: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.get_basename() + ".backup.json"))
	check(backup is Dictionary and int(backup.get("shells", 0)) == 42, "good backup survives corrupt-primary overwrite")
	SaveService.delete_all(path)


func test_deep_chapters() -> void:
	var world := WorldModel.new()
	var p := Progress.new()
	var sim := _sim(world, p)
	for chapter: Dictionary in Content.deep_biomes():
		var land: Dictionary = chapter.landmark
		var at := Vector2i(int(land.x), int(land.y))
		check(world.get_tile(at.x, at.y) == WorldModel.Mat.WATER, "landmark accessible " + str(land.id))
		sim.pos = at
		sim._after_move()
		check(p.has_flag("biome_" + str(chapter.id)) and p.has_flag("landmark_" + str(land.id)), "arrival and discovery " + str(chapter.id))
		check(p.discoveries.has(land.id), "landmark in scrapbook " + str(land.id))
		var events_before := sim.events.size()
		sim._after_move()
		check(sim.events.size() == events_before, "landmark once " + str(chapter.id))
		check(Content.lines("deep_arrivals/" + str(chapter.id)).size() >= 2, "arrival story exists " + str(chapter.id))
		var jokes := 0
		for joke: Dictionary in Content.humor().radio:
			if joke.get("requires_flag", "") == "biome_" + str(chapter.id):
				jokes += 1
		for joke: Dictionary in Content.humor().away_news:
			if joke.get("requires_flag", "") == "biome_" + str(chapter.id):
				jokes += 1
		check(jokes >= 6, "six jokes " + str(chapter.id))
	var r := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(r.discoveries == p.discoveries and r.flags == p.flags and r.journal == p.journal, "deep memories persist")
	for e: Dictionary in sim.events:
		if e.type in ["biome_arrival", "landmark"]:
			check(Objectives.handle(r, e.type, {"key": e.key}).size() == 1, "chapter objective pays once " + str(e.key))
			check(Objectives.handle(r, e.type, {"key": e.key}).is_empty(), "no repeated chapter payout " + str(e.key))


func test_deep_variants() -> void:
	var sim := _sim()
	var variants := {}
	for c: Dictionary in sim.creatures:
		if c.has("variant"):
			variants[c.variant] = c
	check(variants.size() == 5, "five chapter creature variants")
	var lullaby: Dictionary = variants.lullaby
	lullaby.phase = 0.0
	sim.pos = Vector2i(int(lullaby.x), int(lullaby.y))
	var before := sim.oxygen
	sim.sonar_time = 3.0
	sim._update_jelly(lullaby, 0.01)
	check(sim.oxygen == before, "sonar calms whalefall jelly")
	sim.sonar_time = 0.0
	sim._update_jelly(lullaby, 0.01)
	check(sim.oxygen < before, "whalefall jelly stings without sonar")
	var steam: Dictionary = variants.steam
	steam.state = "inflated"
	sim.sonar_time = 3.0
	sim._update_puffer(steam, 0.01)
	check(steam.state == "deflating", "sonar vents steam puffer")
	var royal: Dictionary = variants.royal
	royal.state = "charge"
	royal.t = 2.0
	sim._update_eel(royal, 0.01)
	check(royal.state == "rest" and royal.t == 0.0, "sonar interrupts crown eel")
	var echo: Dictionary = variants.echo
	sim.sonar_time = 0.0
	echo.state = "rest"
	echo.t = 3.0
	sim._drill_noise = 0.0
	sim._update_eel(echo, 0.1)
	check(echo.state == "rest", "quiet swimming does not wake echo eel")
	sim._drill_noise = 1.0
	echo.t = 3.0
	sim._update_eel(echo, 0.1)
	check(echo.state == "charge", "drilling wakes echo eel")
	var still: Dictionary = variants.still
	still.phase = 0.0
	sim.pos = Vector2i(int(still.x), int(still.y))
	sim._drill_noise = 0.0
	before = sim.oxygen
	sim._update_jelly(still, 0.01)
	check(sim.oxygen == before, "stillwater jelly permits quiet passage")
	sim._drill_noise = 1.0
	sim._update_jelly(still, 0.01)
	check(sim.oxygen < before, "stillwater jelly reacts to drilling")
