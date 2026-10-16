extends Node2D
## Things that glow above the grotto darkness: lantern crystals, glowing coral,
## lantern jellyfish, and the sonar ping's ring plus its highlights.
## Lives in a CanvasLayer that follows the camera.

const TS := 40.0

var sim: DiveSim
var view_rect := Rect2()
var darkness := 0.0
var _t := 0.0
var _ping_origin := Vector2.ZERO
const GEM_GLOW := {
	WorldModel.Mat.SAPPHIRE: Color(0.3, 0.55, 1.0),
	WorldModel.Mat.RUBY: Color(1.0, 0.35, 0.25),
	WorldModel.Mat.RELIC: Color(1.0, 0.85, 0.3),
	WorldModel.Mat.STARMETAL: Color(0.85, 0.92, 1.0),
	WorldModel.Mat.VOIDPEARL: Color(0.95, 0.6, 1.0),
}


func ping_at(world_pos: Vector2) -> void:
	_ping_origin = world_pos


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var world := sim.world
	var x0 := maxi(0, int(view_rect.position.x / TS) - 1)
	var x1 := mini(WorldModel.WIDTH, int(view_rect.end.x / TS) + 2)
	var y0 := maxi(WorldModel.GROTTO_ROW - 2, int(view_rect.position.y / TS) - 1)
	var y1 := mini(WorldModel.HEIGHT, int(view_rect.end.y / TS) + 2)
	for y in range(y0, y1):
		for x in range(x0, x1):
			var m := world.get_tile(x, y)
			var c := Vector2(x, y) * TS + Vector2(TS, TS) * 0.5
			if m == WorldModel.Mat.CRYSTAL:
				var pulse := 0.5 + 0.5 * sin(_t * 2.0 + x * 1.7 + y)
				draw_circle(c, TS * (0.75 + 0.1 * pulse), Color(0.55, 0.45, 1.0, 0.10 + 0.08 * pulse))
				draw_circle(c, TS * 0.42, Color(0.7, 0.6, 1.0, 0.16 + 0.1 * pulse))
				_crystal(c)
			elif GEM_GLOW.has(m):
				var gc: Color = GEM_GLOW[m]
				var gp := 0.5 + 0.5 * sin(_t * 1.8 + x * 1.3 + y * 0.7)
				draw_circle(c, TS * 0.62, Color(gc, 0.10 + 0.07 * gp))
			elif m == WorldModel.Mat.ANCIENT:
				if (x * 7 + y * 3) % 4 == 0:
					var glow2 := 0.35 + 0.25 * sin(_t * 0.8 + x + y)
					draw_line(c + Vector2(-10, -6), c + Vector2(0, 4), Color(0.4, 0.95, 1.0, glow2), 2.0)
					draw_line(c + Vector2(0, 4), c + Vector2(10, -6), Color(0.4, 0.95, 1.0, glow2), 2.0)
					draw_circle(c + Vector2(0, -8), 2.0, Color(0.4, 0.95, 1.0, glow2))
			elif m == WorldModel.Mat.DOOR:
				var lit := sim.progress.valves.size()
				for k in 3:
					var sp := c + Vector2((k - 1) * 9.0, -9.0)
					var on := k < lit
					draw_circle(sp, 3.5, Color(1.0, 0.75, 0.3, 0.95) if on else Color(0.3, 0.45, 0.5, 0.8))
					if on:
						draw_circle(sp, 7.0, Color(1.0, 0.75, 0.3, 0.2))
			elif m == WorldModel.Mat.VALVE:
				draw_circle(c, TS * 0.6, Color(1.0, 0.7, 0.3, 0.08 + 0.05 * sin(_t * 2.0)))
			elif m != WorldModel.Mat.WATER and m != WorldModel.Mat.BEDROCK and world.get_tile(x, y - 1) == WorldModel.Mat.WATER:
				var h := fmod(float(x * 73 + y * 37) * 0.618, 1.0)
				if h > 0.62:
					var cp := Vector2(x * TS + TS * (0.2 + h * 0.6), y * TS + 2)
					var glow := 0.45 + 0.35 * sin(_t * 1.5 + h * 10.0)
					draw_circle(cp, 7.0, Color(0.3, 1.0, 0.85, 0.12 * glow))
					for k in 3:
						draw_line(cp, cp + Vector2((k - 1) * 4.0, -7.0 - k % 2 * 3.0), Color(0.45, 1.0, 0.9, 0.8 * glow), 2.0)
	for c: Dictionary in sim.creatures:
		if c.type == "jelly":
			var p := Vector2(float(c.fx), float(c.fy)) * TS + Vector2(TS, TS) * 0.5
			if view_rect.grow(TS * 3).has_point(p):
				_jelly(p, float(c.phase), float(c.cooldown) > 0.0)
	if not sim.progress.treasures.has(DiveSim.HEART_ID):
		var hp := Vector2(WorldModel.MACHINE_HEART) * TS + Vector2(TS, TS) * 0.5
		if view_rect.grow(TS * 4).has_point(hp):
			var beat := pow(maxf(0.0, sin(_t * 2.4)), 6.0)
			draw_circle(hp, 46.0 + beat * 10.0, Color(1.0, 0.35, 0.5, 0.08 + beat * 0.08))
			draw_circle(hp, 26.0, Color(1.0, 0.45, 0.6, 0.18 + beat * 0.1))
			draw_circle(hp, 13.0 + beat * 2.0, Color("ff7aa2"))
			draw_circle(hp + Vector2(-4, -4), 4.0, Color(1, 1, 1, 0.7))
	_draw_beacons()
	_draw_bombs()
	_draw_plug()
	if sim.sonar_time > 0.0:
		_sonar()


func _draw_beacons() -> void:
	for b: Array in sim.progress.beacons:
		var p := Vector2(int(b[0]), int(b[1])) * TS + Vector2(TS * 0.5, TS * 0.5)
		if p.y < view_rect.position.y - 900 or p.y > view_rect.end.y + 80:
			continue
		# The cable runs up toward the surface, fading into the dark.
		for k in 12:
			var a := p + Vector2(sin(_t + k) * 1.5, -k * 70.0)
			var b2 := p + Vector2(sin(_t + k + 1) * 1.5, -(k + 1) * 70.0)
			draw_line(a, b2, Color(0.9, 0.85, 0.6, 0.55 * (1.0 - k / 12.0)), 2.0)
		var blink := 0.5 + 0.5 * sin(_t * 4.0)
		draw_circle(p, 26.0, Color(1.0, 0.85, 0.3, 0.10 + 0.08 * blink))
		Paint.ellipse(self, p + Vector2(0, -2), Vector2(9, 11), Color("ffb347"), 0.0, 2.0)
		draw_circle(p + Vector2(0, -6), 3.0, Color(1, 1, 0.8, 0.6 + 0.4 * blink))
		draw_line(p + Vector2(-7, 4), p + Vector2(7, 4), Color("6b4128"), 2.0)


func _draw_bombs() -> void:
	for b: Dictionary in sim.bombs:
		var p := Vector2(int(b.x), int(b.y)) * TS + Vector2(TS * 0.5, TS * 0.6)
		var fuse := float(b.fuse)
		var urgent := fuse < 0.8
		var flash := fmod(_t * (12.0 if urgent else 5.0), 1.0) < 0.5
		draw_circle(p, 26.0 + (1.0 - fuse / DiveSim.BOMB_FUSE) * 20.0, Color(1.0, 0.4, 0.2, 0.08 if not flash else 0.16))
		draw_circle(p, 11.0, Color("2b2b33"))
		draw_circle(p + Vector2(-3, -3), 3.5, Color(1, 1, 1, 0.35))
		draw_line(p + Vector2(4, -9), p + Vector2(9, -16), Color("c9a77c"), 2.0)
		draw_circle(p + Vector2(9, -16), 3.0 if flash else 2.0, Color("ffef8a") if flash else Color("ff7a3d"))
		# Warning ring: the 3x3 blast area.
		draw_rect(Rect2(Vector2(int(b.x) - 1, int(b.y) - 1) * TS, Vector2(TS * 3, TS * 3)), Color(1.0, 0.45, 0.25, 0.5 if flash else 0.25), false, 2.0)


## The very bottom: a giant brass bath plug on a chain. Obviously.
func _draw_plug() -> void:
	if sim.progress.treasures.has(DiveSim.PLUG_ID):
		return
	var p := Vector2(WorldModel.PLUG) * TS + Vector2(TS * 0.5, TS * 0.5)
	if not view_rect.grow(TS * 6).has_point(p):
		return
	var pulse := 0.5 + 0.5 * sin(_t * 1.5)
	draw_circle(p, 70.0, Color(1.0, 0.85, 0.4, 0.06 + 0.04 * pulse))
	Paint.ellipse(self, p + Vector2(0, 8), Vector2(26, 9), Color("b8892a"), 0.0, 2.0)
	Paint.ellipse(self, p, Vector2(22, 12), Color("f2c14e"), 0.0, 2.0)
	draw_arc(p + Vector2(0, -16), 8.0, PI, TAU, 10, Color("b8892a"), 4.0)
	for k in 6:
		draw_circle(p + Vector2(0, -26 - k * 9), 4.0, Color(0.8, 0.7, 0.4, 0.9 - k * 0.12))
	draw_string(ThemeDB.fallback_font, p + Vector2(-30, 34), "DO NOT PULL", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.85, 0.6, 0.9))


func _crystal(c: Vector2) -> void:
	var cols := [Color("b9a4ff"), Color("8fe9ff"), Color("d6b8ff")]
	var shards := [[Vector2(-9, 12), Vector2(-4, -10), Vector2(1, 12)], [Vector2(-2, 12), Vector2(5, -14), Vector2(11, 12)], [Vector2(6, 12), Vector2(13, 0), Vector2(15, 12)]]
	for i in shards.size():
		var pts := PackedVector2Array()
		for v: Vector2 in shards[i]:
			pts.append(c + v)
		draw_colored_polygon(pts, cols[i])
		draw_line(pts[0].lerp(pts[1], 0.3), pts[1], Color(1, 1, 1, 0.75), 1.5)


func _jelly(p: Vector2, phase: float, stung: bool) -> void:
	var pulse := 0.5 + 0.5 * sin(phase * 4.0)
	var col := Color(1.0, 0.55, 0.85) if not stung else Color(1.0, 0.95, 0.6)
	draw_circle(p, 34.0, Color(col, 0.07 + 0.05 * pulse))
	draw_circle(p, 20.0, Color(col, 0.1 + 0.06 * pulse))
	for k in 5:
		var tx := -10.0 + k * 5.0
		var pts := PackedVector2Array()
		for s in 6:
			var t := s / 5.0
			pts.append(p + Vector2(tx + sin(phase * 3.0 + k + t * 4.0) * 3.0, 4.0 + t * (20.0 + pulse * 6.0)))
		draw_polyline(pts, Color(col, 0.75), 1.5, true)
	var dome := PackedVector2Array()
	var w := 14.0 + pulse * 2.0
	for s in 13:
		var a := PI + PI * s / 12.0
		dome.append(p + Vector2(cos(a) * w, sin(a) * (12.0 - pulse * 2.0) + 4.0))
	draw_colored_polygon(dome, Color(col, 0.65))
	draw_polyline(dome, Color(1, 1, 1, 0.8), 1.5, true)
	draw_circle(p + Vector2(-4, -2), 1.6, Color(0.2, 0.1, 0.2))
	draw_circle(p + Vector2(4, -2), 1.6, Color(0.2, 0.1, 0.2))


func _sonar() -> void:
	var age := DiveSim.SONAR_TIME - sim.sonar_time
	var fade := clampf(sim.sonar_time / DiveSim.SONAR_TIME, 0.0, 1.0)
	var r := minf(1.0, age / 0.8) * DiveSim.SONAR_RADIUS * TS
	draw_arc(_ping_origin, r, 0, TAU, 64, Color(0.5, 1.0, 0.9, 0.7 * fade), 3.0, true)
	draw_arc(_ping_origin, r * 0.8, 0, TAU, 64, Color(0.5, 1.0, 0.9, 0.3 * fade), 2.0, true)
	var center := sim.pos
	var rr := int(DiveSim.SONAR_RADIUS)
	for y in range(center.y - rr, center.y + rr + 1):
		for x in range(center.x - rr, center.x + rr + 1):
			var tile_center := Vector2(x, y) * TS + Vector2(TS, TS) * 0.5
			if tile_center.distance_to(_ping_origin) > r:
				continue
			var m := sim.world.get_tile(x, y)
			var col := Color(0, 0, 0, 0)
			match m:
				WorldModel.Mat.COPPER:
					col = Color("e07a3a")
				WorldModel.Mat.GOLD:
					col = Color("ffd34d")
				WorldModel.Mat.CRYSTAL:
					col = Color("c7a8ff")
				WorldModel.Mat.CURIO, WorldModel.Mat.SCRAP:
					col = Color("7fe0b0")
			if col.a > 0.0:
				draw_rect(Rect2(Vector2(x, y) * TS + Vector2(3, 3), Vector2(TS - 6, TS - 6)), Color(col, 0.9 * fade), false, 3.0)
	for c: Dictionary in sim.creatures:
		var cp := Vector2(float(c.fx), float(c.get("fy", c.y))) * TS + Vector2(TS, TS) * 0.5
		if cp.distance_to(_ping_origin) <= r:
			draw_arc(cp, 22.0, 0, TAU, 24, Color(1.0, 0.4, 0.4, 0.9 * fade), 2.5, true)
