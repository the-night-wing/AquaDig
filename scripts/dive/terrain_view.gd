extends Node2D
## Draws only the visible window of tiles. Redraws when the camera's tile
## window shifts or a tile changes, not every frame.

const TS := 40.0
const MARGIN := 2

var world: WorldModel
var _window := Rect2i()


func setup(world_model: WorldModel) -> void:
	world = world_model
	world.tile_changed.connect(func(_x: int, _y: int) -> void: queue_redraw())


func update_window(view_rect: Rect2) -> void:
	var r := Rect2i(
		int(floor(view_rect.position.x / TS)) - MARGIN,
		int(floor(view_rect.position.y / TS)) - MARGIN,
		int(ceil(view_rect.size.x / TS)) + MARGIN * 2,
		int(ceil(view_rect.size.y / TS)) + MARGIN * 2)
	if r != _window:
		_window = r
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var x0 := maxi(0, _window.position.x)
	var y0 := maxi(WorldModel.SEABED - 1, _window.position.y)
	var x1 := mini(WorldModel.WIDTH, _window.end.x)
	var y1 := mini(WorldModel.HEIGHT, _window.end.y)
	for y in range(y0, y1):
		var shade := clampf(float(y) / 200.0, 0.0, 1.0) * 0.45
		for x in range(x0, x1):
			var m := world.get_tile(x, y)
			if m == WorldModel.Mat.WATER:
				continue
			_draw_tile(x, y, m, shade)


func _draw_tile(x: int, y: int, m: int, shade: float) -> void:
	var p := Vector2(x * TS, y * TS)
	var r := Rect2(p, Vector2(TS, TS))
	var v := world.get_variation(x, y) / 255.0
	var h := _hash(x, y)
	var c := Vector2(TS, TS) * 0.5 + p
	match m:
		WorldModel.Mat.SAND:
			var base := Color("c9aa73").lerp(Color("d6b986"), v * 0.5).darkened(shade)
			draw_rect(r, base)
			for i in 4:
				var dp := p + Vector2(fmod(h * (i + 3) * 13.0, TS - 6) + 3, fmod(h * (i + 5) * 7.0, TS - 6) + 3)
				draw_circle(dp, 1.6, base.darkened(0.18))
			if world.get_tile(x, y - 1) == WorldModel.Mat.WATER and y > WorldModel.SEABED and h > 0.55:
				_kelp(p + Vector2(TS * (0.2 + h * 0.6), 0), h)
		WorldModel.Mat.BASALT, WorldModel.Mat.SAPPHIRE:
			var bas := Color("3f4a5c").lerp(Color("47526a"), v)
			draw_rect(r, bas)
			for k in 3:
				var lx := p.x + 8 + k * 12 + h * 3
				draw_line(Vector2(lx, p.y + 2), Vector2(lx, p.y + TS - 2), bas.darkened(0.3), 2.0)
			if m == WorldModel.Mat.SAPPHIRE:
				_gem(c + Vector2(-6, -4), 8.0, Color("3d7bff"), 6)
				_gem(c + Vector2(8, 8), 6.0, Color("6fa8ff"), 6)
		WorldModel.Mat.OBSIDIAN, WorldModel.Mat.RUBY:
			var obs := Color("1d1626").lerp(Color("261c33"), v)
			draw_rect(r, obs)
			draw_line(p + Vector2(4, TS - 6), p + Vector2(TS - 8, 6 + h * 8), Color(0.6, 0.45, 0.9, 0.45), 2.0)
			if m == WorldModel.Mat.RUBY:
				draw_circle(c, 13.0, Color(1.0, 0.45, 0.2, 0.25))
				_gem(c, 9.0, Color("e0303f"), 5)
		WorldModel.Mat.BRICK, WorldModel.Mat.RELIC:
			var br := Color("5f7a62").lerp(Color("6b8a6e"), v)
			draw_rect(r, br)
			for row in 3:
				var by := p.y + row * 13.3
				draw_line(Vector2(p.x, by), Vector2(p.x + TS, by), br.darkened(0.35), 1.5)
				var off := 10.0 if row % 2 == 0 else 0.0
				for k in 2:
					var bx := p.x + off + k * 20
					draw_line(Vector2(bx, by), Vector2(bx, by + 13.3), br.darkened(0.35), 1.5)
			if m == WorldModel.Mat.RELIC:
				# A tiny golden crown.
				var cr := c + Vector2(0, 2)
				draw_colored_polygon(PackedVector2Array([cr + Vector2(-11, 7), cr + Vector2(11, 7), cr + Vector2(11, -5), cr + Vector2(5, 1), cr + Vector2(0, -9), cr + Vector2(-5, 1), cr + Vector2(-11, -5)]), Color("ffd34d"))
				draw_circle(cr + Vector2(0, 3), 2.5, Color("e0303f"))
		WorldModel.Mat.HADAL, WorldModel.Mat.STARMETAL:
			var hd := Color("101a2e").lerp(Color("16223a"), v)
			draw_rect(r, hd)
			for k in 5:
				draw_circle(p + Vector2(fmod(h * 97.0 * (k + 1), TS - 4) + 2, fmod(h * 53.0 * (k + 2), TS - 4) + 2), 1.3, Color(0.5, 0.6, 0.8, 0.5))
			if m == WorldModel.Mat.STARMETAL:
				_star(c + Vector2(-5, -3), 9.0, Color("e8f4ff"))
				_star(c + Vector2(9, 9), 5.0, Color("bcd8ff"))
		WorldModel.Mat.ABYSSITE, WorldModel.Mat.VOIDPEARL:
			var ab := Color("24123a").lerp(Color("2d1747"), v)
			draw_rect(r, ab)
			draw_arc(c + Vector2(h * 6 - 3, 0), 12.0, h * 3.0, h * 3.0 + 3.5, 10, Color(0.75, 0.5, 1.0, 0.45), 2.0)
			if m == WorldModel.Mat.VOIDPEARL:
				draw_circle(c, 10.0, Color("f2e8ff"))
				draw_circle(c + Vector2(-3, -3), 3.5, Color(1, 1, 1, 0.9))
				draw_arc(c, 10.0, 0.4, 2.2, 10, Color("ff9be4"), 2.0)
				draw_arc(c, 10.0, 3.5, 5.2, 10, Color("8fe9ff"), 2.0)
		WorldModel.Mat.ANCIENT:
			var plate := Color("23434a")
			draw_rect(r, plate)
			draw_rect(Rect2(p + Vector2(3, 3), Vector2(TS - 6, TS - 6)), plate.lightened(0.12), false, 2.0)
			for k in 4:
				draw_circle(p + Vector2(6 + (k % 2) * (TS - 12), 6 + (k / 2) * (TS - 12)), 2.0, Color("4f7d84"))
		WorldModel.Mat.DOOR:
			draw_rect(r, Color("1b3238"))
			Paint.ellipse(self, c, Vector2(TS * 0.46, TS * 0.46), Color("35636b"), 0.0, 3.0, Color("0f2226"))
			draw_line(c + Vector2(-TS * 0.3, 0), c + Vector2(TS * 0.3, 0), Color("0f2226"), 3.0)
		WorldModel.Mat.VALVE:
			draw_rect(r, Color("2c3d40"))
			var wheel := Color("c98a3a")
			draw_arc(c, 13.0, 0, TAU, 24, wheel, 4.0, true)
			for k in 4:
				var a := k * PI / 4.0 + h
				draw_line(c - Vector2(cos(a), sin(a)) * 13.0, c + Vector2(cos(a), sin(a)) * 13.0, wheel, 3.0)
			draw_circle(c, 4.0, wheel.darkened(0.3))
		WorldModel.Mat.CRYSTAL:
			# Dark grotto rock; the crystal cluster itself is drawn glowing in glow_view.
			draw_rect(r, Color("3d3f5c").darkened(shade * 0.5))
			draw_line(p + Vector2(5, 30), p + Vector2(18, 24), Color("2c2d45"), 2.0)
		WorldModel.Mat.ROCK, WorldModel.Mat.COPPER, WorldModel.Mat.GOLD, WorldModel.Mat.CURIO:
			var rock := Color("66817d").lerp(Color("5a7471"), v).darkened(shade)
			if m == WorldModel.Mat.GOLD:
				rock = Color("526d70").darkened(shade)
			if m == WorldModel.Mat.CURIO and y < 11:
				rock = Color("c9aa73").darkened(shade)
			draw_rect(r, rock)
			draw_line(p + Vector2(6, 6 + h * 10), p + Vector2(16 + h * 8, 18), rock.darkened(0.25), 2.0)
			draw_line(p + Vector2(16 + h * 8, 18), p + Vector2(TS - 8, 12 + h * 14), rock.darkened(0.25), 2.0)
			draw_line(p + Vector2(3, TS - 4), p + Vector2(TS - 3, TS - 4), rock.lightened(0.08), 2.0)
			if m == WorldModel.Mat.COPPER:
				_copper(p, h)
			elif m == WorldModel.Mat.GOLD:
				_gold(p, h)
			elif m == WorldModel.Mat.CURIO:
				_curio(c, h)
		WorldModel.Mat.WRECK:
			var wood := Color("7a5236").lerp(Color("5e3e28"), v).darkened(shade * 0.7)
			draw_rect(r, wood)
			for i in 3:
				var py := p.y + 4 + i * 13
				draw_line(Vector2(p.x, py + 11), Vector2(p.x + TS, py + 11), wood.darkened(0.35), 2.0)
				draw_circle(Vector2(p.x + 6 + h * 4, py + 5), 1.6, Color("2c2a28"))
				draw_circle(Vector2(p.x + TS - 6, py + 5), 1.6, Color("2c2a28"))
			# Barnacles and a little rust streak.
			draw_circle(p + Vector2(10 + h * 18, 30), 3.0, Color("d9d2c3"))
			draw_line(p + Vector2(TS - 10, 8), p + Vector2(TS - 12, TS - 4), Color(0.55, 0.3, 0.15, 0.6), 2.0)
		WorldModel.Mat.SCRAP:
			var rock2 := Color("5d6f6f").darkened(shade)
			draw_rect(r, rock2)
			# A gear and a bent pipe: grey metal, clearly different from ore.
			var g := c + Vector2(-5, -3)
			for i in 8:
				var a := TAU * i / 8.0 + h
				draw_rect(Rect2(g + Vector2(cos(a), sin(a)) * 9.0 - Vector2(2.5, 2.5), Vector2(5, 5)), Color("9aa5ab"))
			draw_circle(g, 8.5, Color("9aa5ab"))
			draw_circle(g, 3.5, rock2)
			draw_line(c + Vector2(4, 12), c + Vector2(16, 6), Color("7e8a90"), 5.0)
			draw_line(c + Vector2(16, 6), c + Vector2(16, -8), Color("7e8a90"), 5.0)
			draw_circle(c + Vector2(16, -8), 3.0, Color("b9692f"))
		WorldModel.Mat.BEDROCK:
			var bed := Color("344a53").darkened(shade * 0.6)
			draw_rect(r, bed)
			for o: float in [10.0, 20.0, 30.0, 40.0]:
				draw_line(p + Vector2(o, 0), p + Vector2(0, o), bed.darkened(0.3), 3.0)
			for o: float in [10.0, 20.0, 30.0]:
				draw_line(p + Vector2(TS, o), p + Vector2(o, TS), bed.darkened(0.3), 3.0)
			draw_rect(Rect2(p + Vector2(2, 2), Vector2(TS - 4, TS - 4)), bed.lightened(0.08), false, 2.0)
	# Soft edge where solid meets open water, so tunnels read clearly.
	var edge := Color(0, 0, 0, 0.28)
	if world.get_tile(x, y - 1) == WorldModel.Mat.WATER:
		draw_line(p, p + Vector2(TS, 0), Color(1, 1, 1, 0.18), 3.0)
	if world.get_tile(x, y + 1) == WorldModel.Mat.WATER:
		draw_line(p + Vector2(0, TS - 1), p + Vector2(TS, TS - 1), edge, 3.0)
	if world.get_tile(x - 1, y) == WorldModel.Mat.WATER:
		draw_line(p, p + Vector2(0, TS), edge, 3.0)
	if world.get_tile(x + 1, y) == WorldModel.Mat.WATER:
		draw_line(p + Vector2(TS - 1, 0), p + Vector2(TS - 1, TS), edge, 3.0)


## Copper: round orange nuggets.
func _copper(p: Vector2, h: float) -> void:
	var spots := [Vector2(11, 12), Vector2(27, 17), Vector2(15, 29), Vector2(29, 31)]
	for i in spots.size():
		var sp: Vector2 = p + spots[i] + Vector2(h * 4 - 2, 0)
		var rr := 5.0 + fmod(h * (i + 1) * 3.7, 2.5)
		draw_circle(sp, rr + 1.5, Color("6b3a1c"))
		draw_circle(sp, rr, Color("e07a3a"))
		draw_circle(sp + Vector2(-1.5, -1.5), rr * 0.4, Color("ffc08a"))


## Gold: faceted diamond shapes with a sparkle (different silhouette from copper).
func _gold(p: Vector2, h: float) -> void:
	for sp: Vector2 in [Vector2(13, 14), Vector2(28, 26)]:
		var q: Vector2 = p + sp + Vector2(0, h * 4)
		var s := 7.0
		var poly := PackedVector2Array([q + Vector2(0, -s), q + Vector2(s, 0), q + Vector2(0, s), q + Vector2(-s, 0)])
		draw_colored_polygon(poly, Color("ffd34d"))
		draw_colored_polygon(PackedVector2Array([q + Vector2(0, -s), q + Vector2(s, 0), q]), Color("fff0a8"))
		var closed := poly.duplicate()
		closed.append(poly[0])
		draw_polyline(closed, Color("8a6510"), 1.5)
	var sparkle := p + Vector2(32, 8)
	draw_line(sparkle + Vector2(-4, 0), sparkle + Vector2(4, 0), Color.WHITE, 1.5)
	draw_line(sparkle + Vector2(0, -4), sparkle + Vector2(0, 4), Color.WHITE, 1.5)


## Curio: a half-buried bottle with a question-mark glint.
func _curio(c: Vector2, h: float) -> void:
	var rot := -0.6 + h * 0.4
	Paint.ellipse(self, c + Vector2(0, 3), Vector2(13, 7), Color(0.35, 0.75, 0.55, 0.85), rot, 1.5, Color("1d4a36"))
	var neck := c + Vector2(13, 3).rotated(rot)
	draw_line(neck, neck + Vector2(7, 0).rotated(rot), Color("2f7a58"), 5.0)
	draw_circle(neck + Vector2(8, 0).rotated(rot), 3.0, Color("9b6b43"))
	draw_string(ThemeDB.fallback_font, c + Vector2(-5, -6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 0.8, 0.9))


func _kelp(base: Vector2, h: float) -> void:
	var pts := PackedVector2Array()
	var height := 18.0 + h * 22.0
	for i in 6:
		var t := i / 5.0
		pts.append(base + Vector2(sin(t * 5.0 + h * 9.0) * 4.0, -t * height))
	draw_polyline(pts, Color("3f8f5a"), 3.0, true)


static func _hash(x: int, y: int) -> float:
	var n := (x * 374761393 + y * 668265263) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float(n % 1000) / 1000.0


func _gem(c: Vector2, s: float, col: Color, sides: int) -> void:
	var pts := PackedVector2Array()
	for i in sides:
		var a := TAU * i / sides - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * s)
	draw_colored_polygon(pts, col)
	draw_colored_polygon(PackedVector2Array([pts[0], pts[1], c]), col.lightened(0.4))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, col.darkened(0.5), 1.5)


func _star(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * (s if i % 2 == 0 else s * 0.45))
	draw_colored_polygon(pts, col)
