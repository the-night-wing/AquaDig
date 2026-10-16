class_name WorldModel
extends RefCounted
## Seabed tile grid. Stores the seed plus sparse overrides for mined tiles;
## never one node per tile. Generation ports the TypeScript prototype's
## mulberry32 sequence so seed 7241 produces the same base layout.

signal tile_changed(x: int, y: int)

const WIDTH := 32
const HEIGHT := 150
const SEABED := 6
## Rows at or above this are "at the surface" (oxygen refills, docking allowed).
const SURFACE_Y := 4
const START := Vector2i(16, 4)

enum Mat { WATER, SAND, ROCK, COPPER, GOLD, BEDROCK, CURIO, WRECK, SCRAP, CRYSTAL, ANCIENT, VALVE, DOOR }

const INFO := {
	Mat.WATER: {"name": "Open water", "time": 0.0, "value": 0},
	Mat.SAND: {"name": "Sand", "time": 0.24, "value": 0},
	Mat.ROCK: {"name": "Rock", "time": 0.78, "value": 0},
	Mat.COPPER: {"name": "Copper", "time": 0.65, "value": 18},
	Mat.GOLD: {"name": "Gold", "time": 1.1, "value": 55},
	Mat.BEDROCK: {"name": "Bedrock", "time": INF, "value": 0},
	Mat.CURIO: {"name": "Curious object", "time": 0.5, "value": 0},
	Mat.WRECK: {"name": "Old hull plank", "time": 0.45, "value": 0},
	Mat.SCRAP: {"name": "Scrap metal", "time": 0.7, "value": 0},
	Mat.CRYSTAL: {"name": "Lantern crystal", "time": 1.4, "value": 120},
	Mat.ANCIENT: {"name": "Ancient machine wall", "time": INF, "value": 0},
	Mat.VALVE: {"name": "Pressure valve", "time": 1.2, "value": 0},
	Mat.DOOR: {"name": "Sealed door", "time": INF, "value": 0},
}

## Materials that become a cargo item when drilled (and so need free cargo space).
const COLLECTIBLE := [Mat.COPPER, Mat.GOLD, Mat.CURIO, Mat.SCRAP, Mat.CRYSTAL]

## The Lantern Grotto: dark caves below this row (darkness fades in over a few rows).
const GROTTO_ROW := 78
const JELLY_COUNT := 9

## The Deep Quiet: an ancient machine sealed at the bottom of the sea. Turning
## (drilling) all three pressure valves opens its door; the Heart waits inside.
const MACHINE_RECT := Rect2i(9, 139, 14, 9)
const MACHINE_DOOR := [Vector2i(15, 139), Vector2i(16, 139)]
const MACHINE_HEART := Vector2i(16, 144)
const VALVES := [Vector2i(4, 126), Vector2i(27, 131), Vector2i(20, 118)]

## The sunken ferry in the Old Shipping Lanes: hull rect, open interior, and its bell.
const WRECK_RECT := Rect2i(3, 42, 12, 6)
const WRECK_INTERIOR := Rect2i(4, 43, 10, 4)
const WRECK_BELL := Vector2i(12, 45)

## Authored creature homes (open pockets/tunnels are carved for them).
## Pufferfish drift inside a short pocket; eels guard a long horizontal tunnel.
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

var world_seed: int
var tiles := PackedByteArray()
var variation := PackedByteArray()
## index -> material for every tile changed since generation (persisted).
var modified: Dictionary = {}
var jelly_spawns: Array = []

var _state := 0


func _init(seed_value: int = 7241) -> void:
	world_seed = seed_value
	generate()


func generate() -> void:
	tiles.resize(WIDTH * HEIGHT)
	variation.resize(WIDTH * HEIGHT)
	modified.clear()
	_state = world_seed & 0xFFFFFFFF
	for y in HEIGHT:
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
			if x == 0 or x == WIDTH - 1 or y == HEIGHT - 1:
				m = Mat.BEDROCK
			tiles[idx(x, y)] = m
			variation[idx(x, y)] = int(v * 255.0)
	for x in [14, 15, 17, 18]:
		tiles[idx(x, 7)] = Mat.COPPER
	for y in range(CHAMBER.position.y, CHAMBER.end.y):
		for x in range(CHAMBER.position.x, CHAMBER.end.x):
			tiles[idx(x, y)] = Mat.WATER
	for x in range(CHAMBER.position.x, CHAMBER.end.x):
		tiles[idx(x, CHAMBER.end.y)] = Mat.BEDROCK
	_add_extras()


## Content beyond the prototype, using a separate RNG so the base layout stays at parity.
func _add_extras() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 7919 + 17
	for y in range(8, HEIGHT - 1):
		for x in range(1, WIDTH - 1):
			var i := idx(x, y)
			var m := tiles[i]
			if CHAMBER.grow(1).has_point(Vector2i(x, y)):
				continue
			if (m == Mat.SAND or m == Mat.ROCK) and rng.randf() < 0.014:
				tiles[i] = Mat.CURIO
			elif m == Mat.ROCK and y >= 60 and rng.randf() < 0.05:
				tiles[i] = Mat.GOLD
			elif m == Mat.ROCK and y >= GROTTO_ROW + 2 and rng.randf() < 0.025:
				tiles[i] = Mat.CRYSTAL
			elif m == Mat.ROCK and y >= 36 and y < 110 and rng.randf() < 0.02:
				tiles[i] = Mat.SCRAP
	tiles[idx(STARTER_CURIO.x, STARTER_CURIO.y)] = Mat.CURIO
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
		tiles[idx(x, row)] = Mat.WATER
		for dy in [-1, 1]:
			var m := tiles[idx(x, row + dy)]
			if m == Mat.WATER or m == Mat.BEDROCK:
				tiles[idx(x, row + dy)] = Mat.ROCK


func _build_wreck() -> void:
	var r := WRECK_RECT
	for y in range(r.position.y - 4, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			if tiles[idx(x, y)] == Mat.BEDROCK and x > 0 and x < WIDTH - 1:
				tiles[idx(x, y)] = Mat.ROCK
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			tiles[idx(x, y)] = Mat.WATER if WRECK_INTERIOR.has_point(Vector2i(x, y)) else Mat.WRECK
	# Mast sticking up from the deck, and salvage lying on the cabin floor.
	for y in range(r.position.y - 4, r.position.y):
		tiles[idx(8, y)] = Mat.WRECK
	for p: Vector2i in [Vector2i(5, 46), Vector2i(7, 46), Vector2i(9, 46), Vector2i(10, 43), Vector2i(13, 46)]:
		tiles[idx(p.x, p.y)] = Mat.SCRAP


## Creature spawn points derived from the authored pockets/tunnels.
func creature_spawns() -> Array:
	var out: Array = []
	for p: Dictionary in PUFFER_POCKETS:
		out.append({"type": "puffer", "x": (p.x0 + p.x1) / 2, "y": p.row, "x0": p.x0, "x1": p.x1})
	for e: Dictionary in EEL_TUNNELS:
		out.append({"type": "eel", "x": (e.x0 + e.x1) / 2, "y": e.row, "x0": e.x0, "x1": e.x1})
	for j: Dictionary in jelly_spawns:
		out.append(j.duplicate())
	return out


## Lantern jellyfish homes: natural grotto caves with vertical room to bob in.
## Computed once from the generated layout so digging never moves them.
func _place_jellies() -> void:
	jelly_spawns.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 31 + 5
	var candidates: Array = []
	for y in range(GROTTO_ROW + 3, HEIGHT - 4):
		for x in range(2, WIDTH - 2):
			if MACHINE_RECT.grow(2).has_point(Vector2i(x, y)):
				continue
			if tiles[idx(x, y)] == Mat.WATER and tiles[idx(x, y - 1)] == Mat.WATER and tiles[idx(x, y + 1)] == Mat.WATER:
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
		while y0 > c.y - 3 and tiles[idx(c.x, y0 - 1)] == Mat.WATER:
			y0 -= 1
		while y1 < c.y + 3 and tiles[idx(c.x, y1 + 1)] == Mat.WATER:
			y1 += 1
		jelly_spawns.append({"type": "jelly", "x": c.x, "y": c.y, "y0": y0, "y1": y1})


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
	return tiles[idx(x, y)]


func set_tile(x: int, y: int, m: int) -> void:
	if not in_bounds(x, y):
		return
	var i := idx(x, y)
	tiles[i] = m
	modified[i] = m
	tile_changed.emit(x, y)


func get_variation(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return 0
	return variation[idx(x, y)]


func modified_to_array() -> Array:
	var out: Array = []
	for i: int in modified:
		out.append([i, modified[i]])
	return out


func apply_modified(entries: Array) -> void:
	for e: Variant in entries:
		if e is Array and e.size() == 2:
			var i := int(e[0])
			if i >= 0 and i < tiles.size():
				tiles[i] = int(e[1])
				modified[i] = int(e[1])


static func info(m: int) -> Dictionary:
	return INFO.get(m, INFO[Mat.WATER])


static func is_solid(m: int) -> bool:
	return m != Mat.WATER


static func depth_m(y: int) -> int:
	return maxi(0, (y - SEABED + 1) * 2)


func _build_machine() -> void:
	var r := MACHINE_RECT
	for y in range(r.position.y - 1, r.end.y):
		for x in range(r.position.x - 1, r.end.x + 1):
			if y >= HEIGHT - 1 or x <= 0 or x >= WIDTH - 1:
				continue
			var edge := x < r.position.x or x >= r.end.x or y < r.position.y
			var wall := x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1
			if edge:
				tiles[idx(x, y)] = Mat.ROCK
			elif wall:
				tiles[idx(x, y)] = Mat.ANCIENT
			else:
				tiles[idx(x, y)] = Mat.WATER
	for d: Vector2i in MACHINE_DOOR:
		tiles[idx(d.x, d.y)] = Mat.DOOR
	for v: Vector2i in VALVES:
		tiles[idx(v.x, v.y)] = Mat.VALVE
		# A ring of ancient plating with one open side marks each valve.
		for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			tiles[idx(v.x + o.x, v.y + o.y)] = Mat.ANCIENT
		tiles[idx(v.x, v.y - 1)] = Mat.ROCK


func open_machine_door() -> void:
	for d: Vector2i in MACHINE_DOOR:
		set_tile(d.x, d.y, Mat.WATER)
