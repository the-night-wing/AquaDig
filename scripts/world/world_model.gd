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

enum Mat { WATER, SAND, ROCK, COPPER, GOLD, BEDROCK, CURIO }

const INFO := {
	Mat.WATER: {"name": "Open water", "time": 0.0, "value": 0},
	Mat.SAND: {"name": "Sand", "time": 0.24, "value": 0},
	Mat.ROCK: {"name": "Rock", "time": 0.78, "value": 0},
	Mat.COPPER: {"name": "Copper", "time": 0.65, "value": 18},
	Mat.GOLD: {"name": "Gold", "time": 1.1, "value": 55},
	Mat.BEDROCK: {"name": "Bedrock", "time": INF, "value": 0},
	Mat.CURIO: {"name": "Curious object", "time": 0.5, "value": 0},
}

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
	tiles[idx(STARTER_CURIO.x, STARTER_CURIO.y)] = Mat.CURIO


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
