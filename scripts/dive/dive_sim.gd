class_name DiveSim
extends RefCounted
## Frame-rate independent dive rules (movement, drilling, oxygen, cargo, crab,
## treasure). Ported from the TypeScript prototype. Rendering reads its state
## and drains `events`; nothing here touches nodes.

enum Result { NONE, RESCUED, LIFTED, CABLE }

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
const BELL_ID := "ferry_bell"
const BELL_VALUE := 80
const HEART_ID := "sea_heart"
const HEART_VALUE := 1000
const PLUG_ID := "the_plug"
const PLUG_VALUE := 25000

const PUFFER_TRIGGER := 2
const PUFFER_INFLATE_TIME := 0.5
const PUFFER_CALM_TIME := 1.5
const PUFFER_DAMAGE := 6.0
const EEL_REST := 2.6
const EEL_CHARGE := 1.2
const EEL_ZAP := 0.35
const EEL_RANGE := 3.2
const EEL_DAMAGE := 12.0
const JELLY_DAMAGE := 8.0
const SONAR_COOLDOWN := 8.0
const SONAR_TIME := 3.0
const SONAR_RADIUS := 8.0
const BOMB_FUSE := 2.0
const BOMB_DAMAGE := 20.0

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
## Pufferfish and electric eels (plain dictionaries, simple state machines).
var creatures: Array = []
## Oxygen ratio at the moment of the last surfacing (before the refill).
var surface_oxygen_ratio := 1.0
var wreck_found := false
var sonar_cooldown := 0.0
## Seconds the last sonar ping keeps revealing things (0 = not active).
var sonar_time := 0.0
var lift_used := false
var bombs: Array = []
var left_surface := false
var max_depth := 0
var elapsed := 0.0
var result := Result.NONE
var message := ""
var message_time := 0.0
var events: Array = []

var _low_warned := 0
var _drill_noise := 0.0


func _init(world_model: WorldModel, prog: Progress) -> void:
	world = world_model
	progress = prog
	oxygen = progress.oxygen_max()
	rng.randomize()
	for s: Dictionary in world.creature_spawns():
		var c := s.duplicate()
		c["fx"] = float(s.x)
		c["fy"] = float(s.y)
		c["state"] = {"puffer": "idle", "eel": "rest"}.get(s.type, "drift")
		c["t"] = rng.randf_range(0.0, 2.0)
		c["phase"] = rng.randf_range(0.0, TAU)
		c["cooldown"] = 0.0
		c["calm"] = 0.0
		c["zapped"] = false
		c["passed"] = false
		c["side"] = 0
		c["hit"] = false
		creatures.append(c)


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
	sonar_cooldown = maxf(0.0, sonar_cooldown - dt)
	sonar_time = maxf(0.0, sonar_time - dt)
	_drill_noise = maxf(0.0, _drill_noise - dt)
	drilling = false

	if at_surface():
		oxygen = progress.oxygen_max()
		_low_warned = 0
	else:
		oxygen = maxf(0.0, oxygen - dt * heat_factor())
		_check_low_oxygen()
		if oxygen <= 0.0:
			_rescue()
			return

	_update_bombs(dt)
	if result != Result.NONE:
		return
	_update_crab(dt)
	if result != Result.NONE:
		return
	_update_creatures(dt)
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

	if blocking_puffer(target) != null:
		dig_target = Vector2i(-1, -1)
		_blocked("A very round, very spiky pufferfish is in the way. Back off and let it calm down.")
		return

	if m == WorldModel.Mat.WATER:
		dig_target = Vector2i(-1, -1)
		if cooldown > 0.0:
			return
		var was_surface := at_surface()
		if not was_surface and target.y <= WorldModel.SURFACE_Y:
			surface_oxygen_ratio = oxygen_ratio()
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
		_blocked("Solid bedrock. The round drill just bounces. Bombs (B) can crack it, or find a way around." if not WorldModel.is_floor_row(target.y) else "A bedrock FLOOR across the whole sea. Only a bomb (B) gets you through. Drop one and swim back!")
		return
	if m == WorldModel.Mat.ANCIENT:
		dig_target = Vector2i(-1, -1)
		_blocked("Ancient plating. Not a scratch. Something inside is humming, very quietly.")
		return
	if m == WorldModel.Mat.DOOR:
		dig_target = Vector2i(-1, -1)
		_blocked("A sealed round door. Three valve symbols, %d lit. The rest must be out there in the Deep Quiet." % progress.valves.size())
		return
	if WorldModel.tier(m) > int(progress.levels.drill):
		dig_target = Vector2i(-1, -1)
		_blocked("The drill skids off %s. It needs drill level %d. Old Brine's store can fix that." % [WorldModel.info(m).name.to_lower(), WorldModel.tier(m)])
		return
	if WorldModel.COLLECTIBLE.has(m) and cargo.size() >= progress.cargo_max():
		dig_target = Vector2i(-1, -1)
		_blocked("Cargo full. Head home and sell your haul.")
		return
	if cooldown > 0.0:
		return

	if dig_target != target:
		dig_target = target
		dig_progress = 0.0
	drilling = true
	_drill_noise = 0.2
	dig_progress += dt * progress.drill_speed() / float(WorldModel.info(m).time)
	if dig_progress >= 1.0:
		_break_tile(target, m)


func _break_tile(target: Vector2i, m: int) -> void:
	var item := _collect(target, m)
	world.set_tile(target.x, target.y, WorldModel.Mat.WATER)
	pos = target
	events.append({"type": "break", "x": target.x, "y": target.y, "mat": m, "item": item})
	dig_target = Vector2i(-1, -1)
	dig_progress = 0.0
	cooldown = BREAK_COOLDOWN
	_after_move()


## Side effects of removing one tile (drill or bomb): pickups, valves, stats.
## Returns the cargo item added ({} if none, or if the hold was full).
func _collect(target: Vector2i, m: int) -> Dictionary:
	var item := {}
	if m == WorldModel.Mat.CURIO:
		var curio := Humor.random_curio(progress, rng, _cargo_curio_ids())
		item = {"kind": "curio", "id": curio.id, "name": curio.name, "value": int(curio.value), "text": curio.get("text", "")}
		say("Found: %s! %s" % [curio.name, curio.get("text", "")], 4.5)
	elif m == WorldModel.Mat.VALVE:
		var vi := WorldModel.VALVES.find(target)
		if vi >= 0 and not progress.valves.has(vi):
			progress.valves.append(vi)
		events.append({"type": "valve", "count": progress.valves.size()})
		if progress.valves.size() >= WorldModel.VALVES.size():
			world.open_machine_door()
			events.append({"type": "door_open"})
			say("All three valves turned. Far below, something enormous goes CLUNK. A door is open.", 5.0)
		else:
			say("The valve turns with a deep groan. %d of 3. The whole seabed shivered." % progress.valves.size(), 4.0)
	elif m == WorldModel.Mat.SCRAP:
		item = {"kind": "scrap", "value": 0}
		if not progress.has_flag("seen_scrap"):
			progress.set_flag("seen_scrap")
			say("Scrap metal! Old Brine buys it, and builds upgrades out of it. He says it's all 'roof-grade'.", 3.5)
	elif int(WorldModel.info(m).value) > 0:
		item = {"kind": WorldModel.ORE_KIND.get(m, "ore"), "value": int(WorldModel.info(m).value)}
		progress.stats.ore_mined += 1
		match m:
			WorldModel.Mat.COPPER:
				progress.stats.copper_mined += 1
			WorldModel.Mat.GOLD:
				progress.stats.gold_mined += 1
			WorldModel.Mat.CRYSTAL:
				progress.stats.crystal_mined += 1
				say("A lantern crystal! It hums. Pip is going to want to lick it. Do not let Pip lick it.", 3.5)
			_:
				var key: String = item.kind + "_mined"
				progress.stats[key] = int(progress.stats.get(key, 0)) + 1
				if int(progress.stats[key]) == 1:
					say("First %s! Worth %d shells. The deep pays, if you're stubborn." % [WorldModel.info(m).name.to_lower(), int(item.value)], 4.0)
	progress.stats.tiles_broken += 1
	if not item.is_empty():
		if cargo.size() >= progress.cargo_max():
			return {}
		cargo.append(item)
	return item


# --- Supplies: bombs, beacons, air -------------------------------------------------

func heat_factor() -> float:
	if not WorldModel.biome_at(pos.y).get("hot", false) or progress.gadgets.get("coolant", false):
		return 1.0
	return 1.0 + 0.75 * progress.damage_factor()


func is_hot() -> bool:
	return heat_factor() > 1.0


## B: drop a bomb here. 2 s fuse, then a 3x3 blast that breaks almost anything.
func drop_bomb() -> bool:
	if at_surface() or result != Result.NONE:
		return false
	for b: Dictionary in bombs:
		if b.x == pos.x and b.y == pos.y:
			return false
	if not progress.use_item("bomb"):
		say("No bombs left. Old Brine sells them. Cheerfully. Too cheerfully.", 2.5)
		return false
	bombs.append({"x": pos.x, "y": pos.y, "fuse": BOMB_FUSE})
	events.append({"type": "bomb_drop"})
	return true


func _update_bombs(dt: float) -> void:
	for b: Dictionary in bombs.duplicate():
		b.fuse = float(b.fuse) - dt
		if float(b.fuse) > 0.0:
			continue
		bombs.erase(b)
		var c := Vector2i(int(b.x), int(b.y))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var t := c + Vector2i(dx, dy)
				var m := world.get_tile(t.x, t.y)
				if not WorldModel.bombable(t.x, t.y, m):
					continue
				_collect(t, m)
				world.set_tile(t.x, t.y, WorldModel.Mat.WATER)
		events.append({"type": "bomb", "x": c.x, "y": c.y})
		var d := (pos - c).abs()
		if maxi(d.x, d.y) <= 1:
			_hurt(BOMB_DAMAGE, "KABOOM! You were a bit too close. Swim away from the fuse next time!")
		if result != Result.NONE:
			return


## V: anchor a cable beacon here. Ride it home with cargo (and, with the Winch, start dives here).
func place_beacon() -> bool:
	if at_surface() or result != Result.NONE or depth() < 20:
		return false
	if progress.has_beacon(pos):
		return false
	if not progress.use_item("beacon"):
		say("No cable beacons left. Old Brine has more. Old Brine always has more.", 2.5)
		return false
	progress.add_beacon(pos)
	events.append({"type": "beacon_placed", "depth": depth()})
	say("Cable beacon anchored at %d m. Come back here any time to ride the cable home." % depth(), 4.0)
	return true


func at_beacon() -> bool:
	return not at_surface() and progress.has_beacon(pos)


## Ride a beacon's cable home, cargo and all.
func ride_cable() -> bool:
	if not at_beacon() or result != Result.NONE:
		return false
	result = Result.CABLE
	events.append({"type": "cable"})
	return true


## C: pop an air canister for +40% oxygen.
func use_air() -> bool:
	if at_surface() or result != Result.NONE or oxygen >= progress.oxygen_max() - 1.0:
		return false
	if not progress.use_item("air"):
		return false
	oxygen = minf(progress.oxygen_max(), oxygen + progress.oxygen_max() * 0.4)
	_low_warned = 0
	events.append({"type": "air"})
	say("Psssht. Fresh canned air. Tastes faintly of tin and optimism.", 2.5)
	return true


## Starts this dive at a placed beacon instead of the dock (Cable Winch).
func start_at(beacon: Vector2i) -> void:
	if world.get_tile(beacon.x, beacon.y) != WorldModel.Mat.WATER:
		world.set_tile(beacon.x, beacon.y, WorldModel.Mat.WATER)
	pos = beacon
	left_surface = true
	max_depth = depth()
	events.append({"type": "dive_started"})


func _after_move() -> void:
	var d := depth()
	if d > max_depth:
		max_depth = d
		if d > int(progress.stats.deepest_m):
			progress.stats.deepest_m = d
			if d % 20 == 0:
				events.append({"type": "depth_record", "depth": d})
	_check_treasure()
	_check_deep_content()


## Discoveries are durable once-only flags; scenes and objectives consume events.
func _check_deep_content() -> void:
	for chapter: Dictionary in Content.deep_biomes():
		if pos.y < int(chapter.row):
			continue
		var arrival_flag := "biome_" + str(chapter.id)
		if not progress.has_flag(arrival_flag):
			progress.set_flag(arrival_flag)
			progress.add_journal(arrival_flag, chapter.name, chapter.journal)
			events.append({"type": "biome_arrival", "key": chapter.id})
		var landmark: Dictionary = chapter.landmark
		var flag := "landmark_" + str(landmark.id)
		if pos.distance_to(Vector2i(int(landmark.x), int(landmark.y))) <= 2.0 and not progress.has_flag(flag):
			progress.set_flag(flag)
			progress.add_journal(flag, landmark.name, chapter.journal)
			if not progress.discoveries.has(landmark.id):
				progress.discoveries.append(landmark.id)
			events.append({"type": "landmark", "key": landmark.id})
			say("Found: %s. %s" % [landmark.name, chapter.creature.counterplay], 6.0)


func _check_treasure() -> void:
	if not wreck_found and WorldModel.WRECK_INTERIOR.has_point(pos):
		wreck_found = true
		events.append({"type": "wreck_found"})
		say("The old Shellhaven ferry! Sank in a storm, or so they say. Probably a crab.", 4.5)
	if pos == WorldModel.WRECK_BELL and not progress.treasures.has(BELL_ID):
		progress.treasures.append(BELL_ID)
		if not progress.discoveries.has(BELL_ID):
			progress.discoveries.append(BELL_ID)
		progress.shells += BELL_VALUE
		progress.stats.earned_dive += BELL_VALUE
		events.append({"type": "bell", "amount": BELL_VALUE})
		say("The ferry's brass bell! %d shells banked. It still rings. Mostly in B flat." % BELL_VALUE, 4.5)
	if pos == WorldModel.PLUG and not progress.treasures.has(PLUG_ID):
		progress.treasures.append(PLUG_ID)
		for list: Array in [progress.artifacts, progress.discoveries]:
			if not list.has(PLUG_ID):
				list.append(PLUG_ID)
		progress.shells += PLUG_VALUE
		progress.stats.earned_dive += PLUG_VALUE
		events.append({"type": "plug", "amount": PLUG_VALUE})
		say("The bottom of the sea is... a bath plug. A giant brass bath plug. Labelled DO NOT PULL. You did not pull it. Probably. +%d shells." % PLUG_VALUE, 7.0)
	if pos == WorldModel.MACHINE_HEART and not progress.treasures.has(HEART_ID):
		progress.treasures.append(HEART_ID)
		for list: Array in [progress.artifacts, progress.discoveries]:
			if not list.has(HEART_ID):
				list.append(HEART_ID)
		progress.shells += HEART_VALUE
		progress.stats.earned_dive += HEART_VALUE
		events.append({"type": "heart", "amount": HEART_VALUE})
		say("The Heart of the Sea. It's warm. It's beating, slowly. %d shells' worth of 'what on earth'." % HEART_VALUE, 6.0)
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
		oxygen = maxf(0.0, oxygen - CRAB_DAMAGE * progress.damage_factor())
		crab.cooldown = CRAB_COOLDOWN
		crab_hit_this_dive = true
		progress.stats.crab_hits += 1
		events.append({"type": "crab_hit"})
		say("Pinched! The crab took %d seconds of oxygen. Wait for it to wander off." % int(CRAB_DAMAGE))
		if oxygen <= 0.0:
			_rescue()


func puffer_tile(c: Dictionary) -> Vector2i:
	return Vector2i(roundi(float(c.fx)), int(c.y))


## An inflated (or inflating) pufferfish fills the tiles around it.
func blocking_puffer(target: Vector2i) -> Variant:
	for c: Dictionary in creatures:
		if c.type != "puffer" or not (c.state in ["inflating", "inflated"]):
			continue
		var d := (target - puffer_tile(c)).abs()
		if maxi(d.x, d.y) <= 1:
			return c
	return null


func _update_creatures(dt: float) -> void:
	for c: Dictionary in creatures:
		c.cooldown = maxf(0.0, float(c.cooldown) - dt)
		match c.type:
			"puffer":
				_update_puffer(c, dt)
			"eel":
				_update_eel(c, dt)
			"jelly":
				_update_jelly(c, dt)
		if result != Result.NONE:
			return


## Lantern jellyfish: bob slowly up and down their cave; touching one stings.
## Their glow is the telegraph: they're the only bright things in the dark.
func _update_jelly(c: Dictionary, dt: float) -> void:
	c.phase = float(c.phase) + dt * 0.55
	var mid := (int(c.y0) + int(c.y1)) * 0.5
	var half := (int(c.y1) - int(c.y0)) * 0.5
	c.fy = mid + sin(float(c.phase)) * half
	var d := Vector2(pos).distance_to(Vector2(float(c.fx), float(c.fy)))
	if c.get("variant", "") == "lullaby" and sonar_time > 0.0:
		return
	if c.get("variant", "") == "still" and _drill_noise <= 0.0:
		return
	if d < 0.85 and float(c.cooldown) == 0.0:
		c.cooldown = 2.0
		events.append({"type": "jelly_sting"})
		_hurt(JELLY_DAMAGE, "Zzap-wobble! A lantern jellyfish stung you for %d seconds of air. Pretty, but rude." % int(JELLY_DAMAGE))


## Sonar Ping gadget: reveals ore, curios and creatures nearby for a few seconds.
func ping() -> bool:
	if not progress.gadgets.get("sonar", false) or sonar_cooldown > 0.0 or result != Result.NONE:
		return false
	sonar_cooldown = SONAR_COOLDOWN
	sonar_time = SONAR_TIME
	events.append({"type": "sonar"})
	return true


## IDLE drift -> INFLATING (telegraph) -> INFLATED (blocks, spiky) -> DEFLATING once left alone.
func _update_puffer(c: Dictionary, dt: float) -> void:
	if c.get("variant", "") == "steam" and sonar_time > 0.0:
		c.state = "deflating"
		c.t = 0.0
		return
	var tile := puffer_tile(c)
	var d := (pos - tile).abs()
	var dist := maxi(d.x, d.y)
	c.t = float(c.t) + dt
	match c.state:
		"idle":
			c.phase = float(c.phase) + dt * 0.7
			var mid := (int(c.x0) + int(c.x1)) * 0.5
			var half := (int(c.x1) - int(c.x0)) * 0.5 - 0.5
			c.fx = mid + sin(float(c.phase)) * half
			if dist <= PUFFER_TRIGGER:
				c.state = "inflating"
				c.t = 0.0
				events.append({"type": "puffer_inflate"})
				say("A pufferfish noticed you. It is taking this VERY personally.", 3.0)
		"inflating":
			if float(c.t) >= PUFFER_INFLATE_TIME:
				c.state = "inflated"
				c.t = 0.0
				c.calm = 0.0
		"inflated":
			if dist <= 1 and float(c.cooldown) == 0.0:
				c.cooldown = 2.0
				_hurt(PUFFER_DAMAGE, "Ow, spines! The pufferfish poked a hole worth %d seconds of air." % int(PUFFER_DAMAGE))
			if dist >= 3:
				c.calm = float(c.calm) + dt
				if float(c.calm) >= PUFFER_CALM_TIME:
					c.state = "deflating"
					c.t = 0.0
			else:
				c.calm = 0.0
		"deflating":
			if float(c.t) >= 0.6:
				c.state = "idle"


## REST -> CHARGE (sparks, telegraph) -> ZAP (hits within range if not hidden behind rock).
func _update_eel(c: Dictionary, dt: float) -> void:
	if c.get("variant", "") == "royal" and sonar_time > 0.0:
		c.state = "rest"
		c.t = 0.0
		return
	if c.get("variant", "") == "echo" and c.state == "rest" and _drill_noise <= 0.0:
		c.t = 0.0
		return
	var home := Vector2i(int(c.x), int(c.y))
	c.t = float(c.t) + dt
	match c.state:
		"rest":
			if float(c.t) >= EEL_REST:
				c.state = "charge"
				c.t = 0.0
		"charge":
			if float(c.t) >= EEL_CHARGE:
				c.state = "zap"
				c.t = 0.0
				c.hit = false
				var dist := Vector2(pos - home).length()
				if dist <= EEL_RANGE and world.line_of_sight(home, pos):
					c.hit = true
					c.zapped = true
					events.append({"type": "eel_zap"})
					_hurt(EEL_DAMAGE, "BZZT! The eel zapped %d seconds of air out of you. Hide behind rock while it sparks!" % int(EEL_DAMAGE))
		"zap":
			if float(c.t) >= EEL_ZAP:
				c.state = "rest"
				c.t = 0.0
	# Sneaking past: crossing from one side of the eel to the other near its tunnel, unzapped.
	if absi(pos.y - home.y) <= 2 and absi(pos.x - home.x) <= 7:
		var side := signi(pos.x - home.x)
		if side != 0:
			if int(c.side) != 0 and side != int(c.side) and not c.zapped and not c.passed:
				c.passed = true
				events.append({"type": "eel_passed"})
				say("Slipped past the eel without a single zap. Smooth.", 3.0)
			c.side = side
	else:
		c.side = 0


func _hurt(amount: float, text: String) -> void:
	oxygen = maxf(0.0, oxygen - amount * progress.damage_factor())
	events.append({"type": "creature_hit"})
	say(text, 3.5)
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


## Lift Bag gadget: once per dive, float straight home KEEPING the cargo.
func can_lift() -> bool:
	return progress.gadgets.get("lift_bag", false) and not lift_used and not at_surface() and result == Result.NONE


func lift() -> bool:
	if not can_lift():
		return false
	lift_used = true
	result = Result.LIFTED
	events.append({"type": "lift"})
	return true
