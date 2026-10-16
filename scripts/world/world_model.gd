class_name WorldModel
extends RefCounted
## The ocean: 32 tiles wide and ~8 km deep. The upper ocean (rows 0..149) is
## authored on top of the prototype's mulberry32 layout; everything below is
## generated per 64-row chunk on demand from the seed. Only player changes are
## stored (sparse overrides); never one node per tile.

signal tile_changed(x: int, y: int)

const WIDTH := 32
const HEIGHT := 4000
const LEGACY_ROWS := 150
const CHUNK := 64
const SEABED := 6
## Rows at or above this are "at the surface" (oxygen refills, docking allowed).
const SURFACE_Y := 4
const START := Vector2i(16, 4)

enum Mat {
	WATER, SAND, ROCK, COPPER, GOLD, BEDROCK, CURIO, WRECK, SCRAP, CRYSTAL, ANCIENT, VALVE, DOOR,
	BASALT, SAPPHIRE, OBSIDIAN, RUBY, BRICK, RELIC, HADAL, STARMETAL, ABYSSITE, VOIDPEARL,
}

## time = seconds to drill at speed 1; tier = minimum drill level; value = shells when sold.
const INFO := {
	Mat.WATER: {"name": "Open water", "time": 0.0, "value": 0},
	Mat.SAND: {"name": "Sand", "time": 0.24, "value": 0},
	Mat.ROCK: {"name": "Rock", "time": 0.78, "value": 0},
	Mat.COPPER: {"name": "Copper", "time": 0.65, "value": 18},
	Mat.GOLD: {"name": "Gold", "time": 1.1, "value": 55},
	Mat.BEDROCK: {"name": "Bedrock", "time": INF, "value": 0},
	Mat.CURIO: {"name": "Curious object", "time": 0.5, "value": 0},
	Mat.WRECK: {"name": "Old hull plank", "time": 0.45, "value": 0},
	Mat.SCRAP: {"name": "Scrap metal", "time": 0.5, "value": 0},
	Mat.CRYSTAL: {"name": "Lantern crystal", "time": 1.4, "value": 120},
	Mat.ANCIENT: {"name": "Ancient machine wall", "time": INF, "value": 0},
	Mat.VALVE: {"name": "Pressure valve", "time": 1.2, "value": 0},
	Mat.DOOR: {"name": "Sealed door", "time": INF, "value": 0},
	Mat.BASALT: {"name": "Basalt", "time": 1.3, "value": 0, "tier": 3},
	Mat.SAPPHIRE: {"name": "Sapphire", "time": 1.5, "value": 200, "tier": 3},
	Mat.OBSIDIAN: {"name": "Obsidian", "time": 1.8, "value": 0, "tier": 6},
	Mat.RUBY: {"name": "Ember ruby", "time": 2.0, "value": 320, "tier": 6},
	Mat.BRICK: {"name": "Sunken brick", "time": 1.1, "value": 0, "tier": 4},
	Mat.RELIC: {"name": "Royal relic", "time": 1.0, "value": 420, "tier": 4},
	Mat.HADAL: {"name": "Hadal rock", "time": 2.2, "value": 0, "tier": 9},
	Mat.STARMETAL: {"name": "Starmetal", "time": 2.4, "value": 700, "tier": 9},
	Mat.ABYSSITE: {"name": "Abyssite", "time": 2.6, "value": 0, "tier": 12},
	Mat.VOIDPEARL: {"name": "Void pearl", "time": 2.0, "value": 1200, "tier": 12},
}

## Materials that become a cargo item when drilled (and so need free cargo space).
const COLLECTIBLE := [
	Mat.COPPER, Mat.GOLD, Mat.CURIO, Mat.SCRAP, Mat.CRYSTAL,
	Mat.SAPPHIRE, Mat.RUBY, Mat.RELIC, Mat.STARMETAL, Mat.VOIDPEARL,
]
## Ores sold for shells (cargo kind = the material's key below).
const ORE_KIND := {
	Mat.COPPER: "copper", Mat.GOLD: "gold", Mat.CRYSTAL: "crystal", Mat.SAPPHIRE: "sapphire",
	Mat.RUBY: "ruby", Mat.RELIC: "relic", Mat.STARMETAL: "starmetal", Mat.VOIDPEARL: "voidpearl",
}
## Never breakable, not even by bombs.
const INDESTRUCTIBLE := [Mat.ANCIENT, Mat.DOOR]

## The Lantern Grotto: from here down the sea is dark.
const GROTTO_ROW := 78
const JELLY_COUNT := 9

## Regions, top to bottom. Deep ones carry generation parameters:
## rock = weighted base rock, ores = [material, chance], bedrock/scrap/curio chances,
## cave = noise threshold (lower = more open water), hot = drains extra oxygen.
const BIOMES := [
	{"name": "The Shallows", "row": 6, "tint": Color(1, 1, 1)},
	{"name": "Copper Gardens", "row": 14, "tint": Color(0.95, 0.98, 1)},
	{"name": "Old Shipping Lanes", "row": 40, "tint": Color(0.85, 0.9, 0.95)},
	{"name": "The Lantern Grotto", "row": 78, "tint": Color(0.75, 0.8, 0.95)},
	{"name": "The Deep Quiet", "row": 120, "tint": Color(0.7, 0.78, 0.9),
		"rock": [[Mat.ROCK, 0.6], [Mat.BASALT, 0.4]],
		"ores": [[Mat.GOLD, 0.05], [Mat.CRYSTAL, 0.03], [Mat.COPPER, 0.04]],
		"bedrock": 0.05, "scrap": 0.015, "curio": 0.008, "cave": 1.55},
	{"name": "The Abyssal Plain", "row": 200, "tint": Color(0.65, 0.72, 0.95),
		"rock": [[Mat.BASALT, 0.85], [Mat.ROCK, 0.15]],
		"ores": [[Mat.SAPPHIRE, 0.035], [Mat.GOLD, 0.05], [Mat.CRYSTAL, 0.015], [Mat.COPPER, 0.03]],
		"bedrock": 0.05, "scrap": 0.012, "curio": 0.006, "cave": 1.5},
	{"name": "The Magma Vents", "row": 600, "tint": Color(1.0, 0.72, 0.6), "hot": true,
		"rock": [[Mat.BASALT, 0.5], [Mat.OBSIDIAN, 0.5]],
		"ores": [[Mat.RUBY, 0.035], [Mat.GOLD, 0.04], [Mat.SAPPHIRE, 0.02]],
		"bedrock": 0.06, "scrap": 0.01, "curio": 0.005, "cave": 1.55},
	{"name": "The Sunken Kingdom", "row": 1200, "tint": Color(0.75, 0.95, 0.85),
		"rock": [[Mat.BRICK, 0.6], [Mat.BASALT, 0.25], [Mat.OBSIDIAN, 0.15]],
		"ores": [[Mat.RELIC, 0.02], [Mat.GOLD, 0.06], [Mat.RUBY, 0.02]],
		"bedrock": 0.04, "scrap": 0.02, "curio": 0.008, "cave": 1.35},
	{"name": "The Trench", "row": 2000, "tint": Color(0.55, 0.6, 0.85),
		"rock": [[Mat.HADAL, 0.7], [Mat.OBSIDIAN, 0.3]],
		"ores": [[Mat.STARMETAL, 0.03], [Mat.RUBY, 0.02], [Mat.SAPPHIRE, 0.03]],
		"bedrock": 0.07, "scrap": 0.008, "curio": 0.005, "cave": 1.5},
	{"name": "The Bottom of Everything", "row": 3000, "tint": Color(0.8, 0.6, 0.95),
		"rock": [[Mat.ABYSSITE, 0.6], [Mat.HADAL, 0.4]],
		"ores": [[Mat.VOIDPEARL, 0.02], [Mat.STARMETAL, 0.03]],
		"bedrock": 0.05, "scrap": 0.006, "curio": 0.006, "cave": 1.45},
]

## Solid bedrock floors spanning the whole width: only bombs get through.
const FLOORS := [
	{"row": 600, "thickness": 1},
	{"row": 1200, "thickness": 2},
	{"row": 2000, "thickness": 2},
	{"row": 3000, "thickness": 3},
]

## The very bottom: a chamber with the last thing anyone expected down here.
const PLUG_RECT := Rect2i(8, 3986, 16, 13)
const PLUG := Vector2i(16, 3996)

## The Deep Quiet: an ancient machine. Turning (drilling) all three pressure
## valves opens its door; the Heart waits inside.
const MACHINE_RECT := Rect2i(9, 139, 14, 9)
const MACHINE_DOOR := [Vector2i(15, 139), Vector2i(16, 139)]
const MACHINE_HEART := Vector2i(16, 144)
const VALVES := [Vector2i(4, 126), Vector2i(27, 131), Vector2i(20, 118)]

## The sunken ferry in the Old Shipping Lanes: hull rect, open interior, and its bell.
const WRECK_RECT := Rect2i(3, 42, 12, 6)
const WRECK_INTERIOR := Rect2i(4, 43, 10, 4)
const WRECK_BELL := Vector2i(12, 45)

## Authored creature homes in the upper ocean (open pockets/tunnels are carved for them).
const PUFFER_POCKETS := [
	{"row": 9, "x0": 3, "x1": 8},
	{"row": 16, "x0": 8, "x1": 13},
	{"row": 30, "x0": 21, "x1": 27},
	{"row": 66, "x0": 18, "x1": 24},
]
const EEL_TUNNELS := [
	{"row": 35, "x0": 4, "x1": 15},
	{"row": 57, "x0": 16, "x1": 29},
	{"row": 86, "x0": 3, "x1": 14},
]

## Territorial crab chamber and its one-time treasure (prototype positions).
const CHAMBER := Rect2i(19, 21, 8, 5)
const TREASURE := Vector2i(25, 24)
const CRAB_ROW := 24
## A guaranteed early curio so the first discovery is reachable quickly.
const STARTER_CURIO := Vector2i(11, 9)
## Top-soil rows where loose junk (scrap) replaces ore.
const SCRAP_SOIL_END := 14

var world_seed: int
## index -> material for every tile changed by the player (persisted).
var modified: Dictionary = {}
var jelly_spawns: Array = []
var deep_spawns: Array = []

var _legacy := PackedByteArray()
var _legacy_var := PackedByteArray()
var _chunks: Dictionary = {}
var _var_chunks: Dictionary = {}
var _mods_by_chunk: Dictionary = {}
## Authored deep set pieces: index -> material (applied when a chunk is generated).
var _authored: Dictionary = {}
var _state := 0


func _init(seed_value: int = 7241) -> void:
	world_seed = seed_value
	generate()


func generate() -> void:
	modified.clear()
	_mods_by_chunk.clear()
	_chunks.clear()
	_var_chunks.clear()
	_authored.clear()
	_generate_legacy()
	_plan_deep()


# --- Upper ocean (authored on the prototype layout) ----------------------------

func _generate_legacy() -> void:
	_legacy.resize(WIDTH * LEGACY_ROWS)
	_legacy_var.resize(WIDTH * LEGACY_ROWS)
	_state = world_seed & 0xFFFFFFFF
	for y in LEGACY_ROWS:
		for x in WIDTH:
			var v := _next()
			var m: int = Mat.WATER
			if y >= SEABED:
				var r := _next()
				m = Mat.SAND if y < 11 else Mat.ROCK
				if r < 0.17:
					m = Mat.COPPER
				if y > 13 and r > 0.9:
					m = Mat.GOLD
				if y > 9 and _next() < 0.065:
					m = Mat.BEDROCK
				if y > 12 and sin(x * 0.5 + y * 0.32) + cos(y * 0.58 - x * 0.36) > 1.6:
					m = Mat.WATER
			if x == 0 or x == WIDTH - 1:
				m = Mat.BEDROCK
			# The top soil holds junk, not ore: copper only starts a little deeper.
			if m == Mat.COPPER and y < SCRAP_SOIL_END:
				m = Mat.SCRAP
			_legacy[idx(x, y)] = m
			_legacy_var[idx(x, y)] = int(v * 255.0)
	for x in [14, 15, 17, 18]:
		_legacy[idx(x, 7)] = Mat.SCRAP
	for y in range(CHAMBER.position.y, CHAMBER.end.y):
		for x in range(CHAMBER.position.x, CHAMBER.end.x):
			_legacy[idx(x, y)] = Mat.WATER
	for x in range(CHAMBER.position.x, CHAMBER.end.x):
		_legacy[idx(x, CHAMBER.end.y)] = Mat.BEDROCK
	_add_extras()


## Content beyond the prototype, using a separate RNG so the base layout stays stable.
func _add_extras() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 7919 + 17
	for y in range(8, LEGACY_ROWS):
		for x in range(1, WIDTH - 1):
			var i := idx(x, y)
			var m := _legacy[i]
			if CHAMBER.grow(1).has_point(Vector2i(x, y)):
				continue
			if (m == Mat.SAND or m == Mat.ROCK) and rng.randf() < 0.014:
				_legacy[i] = Mat.CURIO
			elif m == Mat.ROCK and y >= 60 and rng.randf() < 0.05:
				_legacy[i] = Mat.GOLD
			elif m == Mat.ROCK and y >= GROTTO_ROW + 2 and rng.randf() < 0.025:
				_legacy[i] = Mat.CRYSTAL
			elif m == Mat.ROCK and y >= 36 and y < 110 and rng.randf() < 0.02:
				_legacy[i] = Mat.SCRAP
			elif (m == Mat.SAND or m == Mat.ROCK) and y < SCRAP_SOIL_END and rng.randf() < 0.06:
				_legacy[i] = Mat.SCRAP
	_legacy[idx(STARTER_CURIO.x, STARTER_CURIO.y)] = Mat.CURIO
	for p: Dictionary in PUFFER_POCKETS:
		_carve_row(p.row, p.x0, p.x1)
	for e: Dictionary in EEL_TUNNELS:
		_carve_row(e.row, e.x0, e.x1)
	_build_wreck()
	_build_machine()
	_place_jellies()


## Open a horizontal run of water with rock above/below so the space reads as a pocket.
func _carve_row(row: int, x0: int, x1: int) -> void:
	for x in range(x0, x1 + 1):
		_legacy[idx(x, row)] = Mat.WATER
		for dy in [-1, 1]:
			var m := _legacy[idx(x, row + dy)]
			if m == Mat.WATER or m == Mat.BEDROCK:
				_legacy[idx(x, row + dy)] = Mat.ROCK


func _build_wreck() -> void:
	var r := WRECK_RECT
	for y in range(r.position.y - 4, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			if _legacy[idx(x, y)] == Mat.BEDROCK and x > 0 and x < WIDTH - 1:
				_legacy[idx(x, y)] = Mat.ROCK
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_legacy[idx(x, y)] = Mat.WATER if WRECK_INTERIOR.has_point(Vector2i(x, y)) else Mat.WRECK
	# Mast sticking up from the deck, and salvage lying on the cabin floor.
	for y in range(r.position.y - 4, r.position.y):
		_legacy[idx(8, y)] = Mat.WRECK
	for p: Vector2i in [Vector2i(5, 46), Vector2i(7, 46), Vector2i(9, 46), Vector2i(10, 43), Vector2i(13, 46)]:
		_legacy[idx(p.x, p.y)] = Mat.SCRAP


func _build_machine() -> void:
	var r := MACHINE_RECT
	for y in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			if x <= 0 or x >= WIDTH - 1:
				continue
			var edge := x < r.position.x or x >= r.end.x or y < r.position.y or y >= r.end.y
			var wall := x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1
			if edge:
				_legacy[idx(x, y)] = Mat.ROCK
			elif wall:
				_legacy[idx(x, y)] = Mat.ANCIENT
			else:
				_legacy[idx(x, y)] = Mat.WATER
	for d: Vector2i in MACHINE_DOOR:
		_legacy[idx(d.x, d.y)] = Mat.DOOR
	for v: Vector2i in VALVES:
		_legacy[idx(v.x, v.y)] = Mat.VALVE
		# A ring of ancient plating with one open side marks each valve.
		for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			_legacy[idx(v.x + o.x, v.y + o.y)] = Mat.ANCIENT
		_legacy[idx(v.x, v.y - 1)] = Mat.ROCK


## Lantern jellyfish homes in the grotto: natural caves with vertical room to bob in.
func _place_jellies() -> void:
	jelly_spawns.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 31 + 5
	var candidates: Array = []
	for y in range(GROTTO_ROW + 3, LEGACY_ROWS - 4):
		for x in range(2, WIDTH - 2):
			if MACHINE_RECT.grow(2).has_point(Vector2i(x, y)):
				continue
			if _legacy[idx(x, y)] == Mat.WATER and _legacy[idx(x, y - 1)] == Mat.WATER and _legacy[idx(x, y + 1)] == Mat.WATER:
				candidates.append(Vector2i(x, y))
	while jelly_spawns.size() < JELLY_COUNT and not candidates.is_empty():
		var c: Vector2i = candidates.pop_at(rng.randi_range(0, candidates.size() - 1))
		var crowded := false
		for j: Dictionary in jelly_spawns:
			if absi(int(j.x) - c.x) + absi(int(j.y) - c.y) < 8:
				crowded = true
				break
		if crowded:
			continue
		var y0 := c.y
		var y1 := c.y
		while y0 > c.y - 3 and _legacy[idx(c.x, y0 - 1)] == Mat.WATER:
			y0 -= 1
		while y1 < c.y + 3 and _legacy[idx(c.x, y1 + 1)] == Mat.WATER:
			y1 += 1
		jelly_spawns.append({"type": "jelly", "x": c.x, "y": c.y, "y0": y0, "y1": y1})


# --- Deep ocean (procedural, per chunk) -------------------------------------------

## Precomputes deep set pieces (creature homes, the bottom chamber) as authored
## overrides, so they're stable no matter which chunks have been generated.
func _plan_deep() -> void:
	deep_spawns.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 104729 + 3
	var row := LEGACY_ROWS + 12
	while row < PLUG_RECT.position.y - 10:
		if not _near_floor(row, 4):
			var b := biome_at(row)
			var kinds: Array = ["jelly", "eel", "puffer"]
			if b.get("hot", false):
				kinds = ["eel", "puffer", "eel"]
			var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
			match kind:
				"puffer":
					var x0 := rng.randi_range(2, WIDTH - 9)
					_author_row(row, x0, x0 + 5)
					deep_spawns.append({"type": "puffer", "x": x0 + 2, "y": row, "x0": x0, "x1": x0 + 5})
				"eel":
					var x0 := rng.randi_range(2, WIDTH - 13)
					_author_row(row, x0, x0 + 10)
					deep_spawns.append({"type": "eel", "x": x0 + 5, "y": row, "x0": x0, "x1": x0 + 10})
				_:
					var x := rng.randi_range(3, WIDTH - 4)
					for dy in range(-2, 3):
						_authored[idx(x, row + dy)] = Mat.WATER
					deep_spawns.append({"type": "jelly", "x": x, "y": row, "y0": row - 2, "y1": row + 2})
		row += rng.randi_range(18, 30)
	# The bottom chamber: open water, ancient trim, and the Plug.
	var r := PLUG_RECT
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var wall := x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1
			_authored[idx(x, y)] = Mat.ANCIENT if wall else Mat.WATER
	# A gap in the roof: the way in.
	for x in range(r.position.x + 6, r.position.x + 10):
		_authored[idx(x, r.position.y)] = Mat.WATER
	# Authored landmarks sit in open, accessible pockets, independent of chunk order.
	for chapter: Dictionary in Content.deep_biomes():
		var landmark: Dictionary = chapter.landmark
		var center := Vector2i(int(landmark.x), int(landmark.y))
		if chapter.id == "bottom":
			continue  # The existing Plug chamber already supplies this landmark.
		for dy in range(-3, 4):
			for dx in range(-6, 7):
				_authored[idx(center.x + dx, center.y + dy)] = Mat.WATER
		var variant: Dictionary = chapter.creature
		var spawn := {"type": variant.type, "variant": variant.variant, "name": variant.name, "x": center.x + 3, "y": center.y, "x0": center.x, "x1": center.x + 5, "y0": center.y - 2, "y1": center.y + 2}
		deep_spawns.append(spawn)
	# Stillwater jelly guards the last chapter's route, clear of the Plug itself.
	for dy in range(-2, 3):
		_authored[idx(16, 3200 + dy)] = Mat.WATER
	deep_spawns.append({"type": "jelly", "variant": "still", "name": "Stillwater Jelly", "x": 16, "y": 3200, "y0": 3198, "y1": 3202})


func _author_row(row: int, x0: int, x1: int) -> void:
	for x in range(x0, x1 + 1):
		_authored[idx(x, row)] = Mat.WATER


static func _near_floor(row: int, margin: int) -> bool:
	for f: Dictionary in FLOORS:
		if row >= int(f.row) - margin and row < int(f.row) + int(f.thickness) + margin:
			return true
	return false


static func is_floor_row(row: int) -> bool:
	for f: Dictionary in FLOORS:
		if row >= int(f.row) and row < int(f.row) + int(f.thickness):
			return true
	return false


static func biome_index(row: int) -> int:
	var out := 0
	for i in BIOMES.size():
		if row >= int(BIOMES[i].row):
			out = i
	return out


static func biome_at(row: int) -> Dictionary:
	return BIOMES[biome_index(row)]


func _generate_chunk(ci: int) -> void:
	var tiles := PackedByteArray()
	var vars := PackedByteArray()
	tiles.resize(WIDTH * CHUNK)
	vars.resize(WIDTH * CHUNK)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, ci, 1])
	for ly in CHUNK:
		var y := ci * CHUNK + ly
		if y >= HEIGHT:
			break
		if y < LEGACY_ROWS:
			for x in WIDTH:
				tiles[ly * WIDTH + x] = _legacy[idx(x, y)]
				vars[ly * WIDTH + x] = _legacy_var[idx(x, y)]
			continue
		var b := biome_at(y)
		var floor_row := is_floor_row(y)
		var phase := float(biome_index(y)) * 1.7
		for x in WIDTH:
			var v := rng.randf()
			var r := rng.randf()
			var m: int = _pick(b.get("rock", [[Mat.ROCK, 1.0]]), rng.randf())
			var acc := 0.0
			for ore: Array in b.get("ores", []):
				acc += float(ore[1])
				if r < acc:
					m = int(ore[0])
					break
			if r >= acc:
				var r2 := rng.randf()
				if r2 < float(b.get("bedrock", 0.05)):
					m = Mat.BEDROCK
				elif r2 < float(b.get("bedrock", 0.05)) + float(b.get("scrap", 0.01)):
					m = Mat.SCRAP
				elif r2 < float(b.get("bedrock", 0.05)) + float(b.get("scrap", 0.01)) + float(b.get("curio", 0.005)):
					m = Mat.CURIO
			if sin(x * 0.5 + y * 0.27 + phase) + cos(y * 0.41 - x * 0.33) > float(b.get("cave", 1.5)):
				m = Mat.WATER
			if floor_row or x == 0 or x == WIDTH - 1 or y == HEIGHT - 1:
				m = Mat.BEDROCK
			tiles[ly * WIDTH + x] = m
			vars[ly * WIDTH + x] = int(v * 255.0)
	var base := ci * CHUNK * WIDTH
	for i: int in _authored:
		if i >= base and i < base + CHUNK * WIDTH:
			tiles[i - base] = _authored[i]
	for i: int in _mods_by_chunk.get(ci, {}):
		tiles[i - base] = _mods_by_chunk[ci][i]
	_chunks[ci] = tiles
	_var_chunks[ci] = vars


static func _pick(weights: Array, r: float) -> int:
	var acc := 0.0
	for w: Array in weights:
		acc += float(w[1])
		if r < acc:
			return int(w[0])
	return int(weights[weights.size() - 1][0])


func _chunk_for(y: int) -> PackedByteArray:
	var ci := y / CHUNK
	if not _chunks.has(ci):
		_generate_chunk(ci)
	return _chunks[ci]


# --- Queries ----------------------------------------------------------------------

## Creature spawn points: authored upper-ocean homes plus the deep ones.
func creature_spawns() -> Array:
	var out: Array = []
	for p: Dictionary in PUFFER_POCKETS:
		out.append({"type": "puffer", "x": (p.x0 + p.x1) / 2, "y": p.row, "x0": p.x0, "x1": p.x1})
	for e: Dictionary in EEL_TUNNELS:
		out.append({"type": "eel", "x": (e.x0 + e.x1) / 2, "y": e.row, "x0": e.x0, "x1": e.x1})
	for j: Dictionary in jelly_spawns:
		out.append(j.duplicate())
	for d: Dictionary in deep_spawns:
		out.append(d.duplicate())
	return out


## True when no solid tile lies strictly between a and b (Bresenham).
func line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var x0 := a.x
	var y0 := a.y
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var err := dx + dy
	while true:
		if Vector2i(x0, y0) == b:
			return true
		if Vector2i(x0, y0) != a and is_solid(get_tile(x0, y0)):
			return false
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy
	return true


func _next() -> float:
	_state = (_state + 0x6d2b79f5) & 0xFFFFFFFF
	var t := _imul(_state ^ (_state >> 15), 1 | _state)
	t = ((t + _imul(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF) ^ t
	return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0


## 32-bit integer multiply (JS Math.imul) without 64-bit overflow.
static func _imul(a: int, b: int) -> int:
	a &= 0xFFFFFFFF
	b &= 0xFFFFFFFF
	var a_hi := a >> 16
	var a_lo := a & 0xFFFF
	var b_hi := b >> 16
	var b_lo := b & 0xFFFF
	return (a_lo * b_lo + (((a_hi * b_lo + a_lo * b_hi) & 0xFFFF) << 16)) & 0xFFFFFFFF


static func idx(x: int, y: int) -> int:
	return y * WIDTH + x


static func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT


func get_tile(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return Mat.BEDROCK
	return _chunk_for(y)[(y % CHUNK) * WIDTH + x]


func set_tile(x: int, y: int, m: int) -> void:
	if not in_bounds(x, y):
		return
	var chunk := _chunk_for(y)
	chunk[(y % CHUNK) * WIDTH + x] = m
	_chunks[y / CHUNK] = chunk
	var i := idx(x, y)
	modified[i] = m
	if not _mods_by_chunk.has(y / CHUNK):
		_mods_by_chunk[y / CHUNK] = {}
	_mods_by_chunk[y / CHUNK][i] = m
	tile_changed.emit(x, y)


func get_variation(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return 0
	_chunk_for(y)
	return _var_chunks[y / CHUNK][(y % CHUNK) * WIDTH + x]


## Counts a material in rows [y0, y1) (generates those chunks).
func count(m: int, y0: int = 0, y1: int = HEIGHT) -> int:
	var n := 0
	for y in range(maxi(0, y0), mini(HEIGHT, y1)):
		var c := _chunk_for(y)
		var row := (y % CHUNK) * WIDTH
		for x in WIDTH:
			if c[row + x] == m:
				n += 1
	return n


func modified_to_array() -> Array:
	var out: Array = []
	for i: int in modified:
		out.append([i, modified[i]])
	return out


func apply_modified(entries: Array) -> void:
	for e: Variant in entries:
		if e is Array and e.size() == 2 and Progress._is_number(e[0]) and Progress._is_number(e[1]):
			var i := int(e[0])
			if i < 0 or i >= WIDTH * HEIGHT:
				continue
			var m := int(e[1])
			if not INFO.has(m):
				continue
			var ci := (i / WIDTH) / CHUNK
			modified[i] = m
			if not _mods_by_chunk.has(ci):
				_mods_by_chunk[ci] = {}
			_mods_by_chunk[ci][i] = m
			if _chunks.has(ci):
				var chunk: PackedByteArray = _chunks[ci]
				chunk[i - ci * CHUNK * WIDTH] = m
				_chunks[ci] = chunk


static func info(m: int) -> Dictionary:
	return INFO.get(m, INFO[Mat.WATER])


static func tier(m: int) -> int:
	return int(info(m).get("tier", 1))


static func is_solid(m: int) -> bool:
	return m != Mat.WATER


## Bombs break anything except the side walls, the bottom row and ancient machinery.
static func bombable(x: int, y: int, m: int) -> bool:
	return m != Mat.WATER and x > 0 and x < WIDTH - 1 and y < HEIGHT - 1 and not INDESTRUCTIBLE.has(m)


static func depth_m(y: int) -> int:
	return maxi(0, (y - SEABED + 1) * 2)


func open_machine_door() -> void:
	for d: Vector2i in MACHINE_DOOR:
		set_tile(d.x, d.y, Mat.WATER)
