class_name DiveSim
extends RefCounted
## Frame-rate independent dive rules (movement, drilling, oxygen, cargo, crab,
## treasure). Ported from the TypeScript prototype. Rendering reads its state
## and drains `events`; nothing here touches nodes.

enum Result { NONE, RESCUED }

const VECTORS := {
	"up": Vector2i(0, -1), "down": Vector2i(0, 1),
	"left": Vector2i(-1, 0), "right": Vector2i(1, 0),
}
const MOVE_COOLDOWN := 0.14
const BREAK_COOLDOWN := 0.08
const CRAB_DAMAGE := 15.0
const CRAB_COOLDOWN := 2.0
const CRAB_ALERT_RANGE := 3.5
const TREASURE_VALUE := 250
const TREASURE_ID := "sunken_cache"
const ARTIFACT_ID := "brass_compass"

var world: WorldModel
var progress: Progress
var rng := RandomNumberGenerator.new()

var pos := WorldModel.START
var facing := "right"
var oxygen := 100.0
var cargo: Array = []
var dig_target := Vector2i(-1, -1)
var dig_progress := 0.0
var drilling := false
var cooldown := 0.0
var crab := {"x": 22.5, "y": WorldModel.CRAB_ROW, "phase": 0.0, "cooldown": 0.0, "alert": false}
var crab_hit_this_dive := false
var left_surface := false
var max_depth := 0
var elapsed := 0.0
var result := Result.NONE
var message := ""
var message_time := 0.0
var events: Array = []

var _low_warned := 0


func _init(world_model: WorldModel, prog: Progress) -> void:
	world = world_model
	progress = prog
	oxygen = progress.oxygen_max()
	rng.randomize()


func at_surface() -> bool:
	return pos.y <= WorldModel.SURFACE_Y


func depth() -> int:
	return WorldModel.depth_m(pos.y)


func cargo_value() -> int:
	var total := 0
	for item: Dictionary in cargo:
		total += int(item.get("value", 0))
	return total


func oxygen_ratio() -> float:
	return clampf(oxygen / progress.oxygen_max(), 0.0, 1.0)


func treasure_collected() -> bool:
	return progress.treasures.has(TREASURE_ID)


func say(text: String, seconds: float = 3.5) -> void:
	message = text
	message_time = seconds


func update(dt: float, direction: String) -> void:
	if result != Result.NONE:
		return
	elapsed += dt
	message_time = maxf(0.0, message_time - dt)
	cooldown = maxf(0.0, cooldown - dt)
	drilling = false

	if at_surface():
		oxygen = progress.oxygen_max()
		_low_warned = 0
	else:
		oxygen = maxf(0.0, oxygen - dt)
		_check_low_oxygen()
		if oxygen <= 0.0:
			_rescue()
			return

	_update_crab(dt)
	if result != Result.NONE:
		return

	if direction == "":
		dig_target = Vector2i(-1, -1)
		dig_progress = 0.0
		return
	facing = direction
	var target: Vector2i = pos + VECTORS[direction]
	if not WorldModel.in_bounds(target.x, target.y):
		return
	var m := world.get_tile(target.x, target.y)

	if m == WorldModel.Mat.WATER:
		dig_target = Vector2i(-1, -1)
		if cooldown > 0.0:
			return
		var was_surface := at_surface()
		pos = target
		cooldown = MOVE_COOLDOWN
		events.append({"type": "move"})
		if was_surface and not at_surface() and not left_surface:
			left_surface = true
			events.append({"type": "dive_started"})
		if not was_surface and at_surface():
			say("Fresh air! Dock to sell your haul, or dive again.")
			events.append({"type": "surfaced"})
		_after_move()
		return

	if direction == "up":
		dig_target = Vector2i(-1, -1)
		_blocked("No upward drilling. Follow your tunnel back to open water.")
		return
	if m == WorldModel.Mat.BEDROCK:
		dig_target = Vector2i(-1, -1)
		_blocked("Solid bedrock. Even the round drill just bounces. Find a way around.")
		return
	var value: int = WorldModel.info(m).value
	if (value > 0 or m == WorldModel.Mat.CURIO) and cargo.size() >= progress.cargo_max():
		dig_target = Vector2i(-1, -1)
		_blocked("Cargo full. Head home and sell your haul.")
		return
	if cooldown > 0.0:
		return

	if dig_target != target:
		dig_target = target
		dig_progress = 0.0
	drilling = true
	dig_progress += dt * progress.drill_speed() / float(WorldModel.info(m).time)
	if dig_progress >= 1.0:
		_break_tile(target, m)


func _break_tile(target: Vector2i, m: int) -> void:
	var item := {}
	if m == WorldModel.Mat.CURIO:
		var curio := Humor.random_curio(progress, rng, _cargo_curio_ids())
		item = {"kind": "curio", "id": curio.id, "name": curio.name, "value": int(curio.value), "text": curio.get("text", "")}
		say("Found: %s! %s" % [curio.name, curio.get("text", "")], 4.5)
	elif int(WorldModel.info(m).value) > 0:
		item = {"kind": "copper" if m == WorldModel.Mat.COPPER else "gold", "value": int(WorldModel.info(m).value)}
	if not item.is_empty():
		cargo.append(item)
	world.set_tile(target.x, target.y, WorldModel.Mat.WATER)
	pos = target
	events.append({"type": "break", "x": target.x, "y": target.y, "mat": m, "item": item})
	progress.stats.tiles_broken += 1
	if m == WorldModel.Mat.COPPER or m == WorldModel.Mat.GOLD:
		progress.stats.ore_mined += 1
	dig_target = Vector2i(-1, -1)
	dig_progress = 0.0
	cooldown = BREAK_COOLDOWN
	_after_move()


func _after_move() -> void:
	var d := depth()
	if d > max_depth:
		max_depth = d
		if d > int(progress.stats.deepest_m):
			progress.stats.deepest_m = d
			if d % 20 == 0:
				events.append({"type": "depth_record", "depth": d})
	_check_treasure()


func _check_treasure() -> void:
	if treasure_collected() or pos != WorldModel.TREASURE:
		return
	progress.treasures.append(TREASURE_ID)
	if not progress.artifacts.has(ARTIFACT_ID):
		progress.artifacts.append(ARTIFACT_ID)
	if not progress.discoveries.has(ARTIFACT_ID):
		progress.discoveries.append(ARTIFACT_ID)
	progress.shells += TREASURE_VALUE
	progress.stats.earned_dive += TREASURE_VALUE
	events.append({"type": "treasure", "amount": TREASURE_VALUE, "no_damage": not crab_hit_this_dive})
	say("The Sunken Cache! %d shells banked, plus Grandpa's brass compass!" % TREASURE_VALUE, 5.0)


func _update_crab(dt: float) -> void:
	crab.phase += dt * 0.7
	crab.x = 22.5 + sin(crab.phase) * 2.8
	crab.cooldown = maxf(0.0, crab.cooldown - dt)
	var dx := absf(pos.x - float(crab.x))
	var dy := absf(pos.y - float(crab.y))
	crab.alert = dy < 1.5 and dx < CRAB_ALERT_RANGE
	if dx < 1.15 and dy < 0.8 and crab.cooldown == 0.0:
		oxygen = maxf(0.0, oxygen - CRAB_DAMAGE)
		crab.cooldown = CRAB_COOLDOWN
		crab_hit_this_dive = true
		progress.stats.crab_hits += 1
		events.append({"type": "crab_hit"})
		say("Pinched! The crab took %d seconds of oxygen. Wait for it to wander off." % int(CRAB_DAMAGE))
		if oxygen <= 0.0:
			_rescue()


func _check_low_oxygen() -> void:
	var r := oxygen_ratio()
	if r <= 0.3 and _low_warned < 1:
		_low_warned = 1
		say("Oxygen at 30%. Start thinking about the way home.")
		events.append({"type": "low_oxygen", "level": 1})
	elif r <= 0.15 and _low_warned < 2:
		_low_warned = 2
		say("Oxygen low! Swim up through your tunnels!")
		events.append({"type": "low_oxygen", "level": 2})


func _blocked(text: String) -> void:
	if message != text or message_time < 1.0:
		say(text, 2.5)
		events.append({"type": "blocked"})


func _rescue() -> void:
	result = Result.RESCUED
	events.append({"type": "rescue"})


func _cargo_curio_ids() -> Array:
	var ids: Array = []
	for item: Dictionary in cargo:
		if item.get("kind", "") == "curio":
			ids.append(item.get("id", ""))
	return ids


func to_dict() -> Dictionary:
	return {
		"x": pos.x, "y": pos.y, "facing": facing, "oxygen": oxygen,
		"cargo": cargo.duplicate(true), "crab_phase": crab.phase,
		"crab_hit": crab_hit_this_dive, "left_surface": left_surface,
		"max_depth": max_depth, "elapsed": elapsed,
	}


func load_dict(d: Dictionary) -> void:
	var p := Vector2i(int(d.get("x", pos.x)), int(d.get("y", pos.y)))
	if WorldModel.in_bounds(p.x, p.y) and world.get_tile(p.x, p.y) == WorldModel.Mat.WATER:
		pos = p
	facing = str(d.get("facing", facing))
	oxygen = clampf(float(d.get("oxygen", oxygen)), 1.0, progress.oxygen_max())
	var c: Variant = d.get("cargo", [])
	if c is Array:
		cargo = c.duplicate(true)
	crab.phase = float(d.get("crab_phase", 0.0))
	crab_hit_this_dive = bool(d.get("crab_hit", false))
	left_surface = bool(d.get("left_surface", false))
	max_depth = int(d.get("max_depth", 0))
	elapsed = float(d.get("elapsed", 0.0))
