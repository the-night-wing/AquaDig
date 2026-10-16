extends Node2D
## Per-frame layer: surface waves, drilling cracks, the territorial crab and the treasure.

const TS := 40.0

var sim: DiveSim
var view_rect := Rect2()
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	_draw_waves()
	_draw_treasure()
	_draw_bell()
	_draw_crab()
	_draw_landmarks()
	for c: Dictionary in sim.creatures:
		var p := Vector2(float(c.fx), float(c.y)) * TS + Vector2(TS, TS) * 0.5
		if not view_rect.grow(TS * 4).has_point(p):
			continue
		if c.type == "puffer":
			_draw_puffer(c, p)
		elif c.type == "eel":
			_draw_eel(c, p)
		if c.has("variant"):
			draw_string(ThemeDB.fallback_font, p + Vector2(-70, -64), str(c.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, 140, 14, Color("ffd166"))
	_draw_cracks()


## Large silhouettes give every deep chapter a place worth remembering.
func _draw_landmarks() -> void:
	for chapter: Dictionary in Content.deep_biomes():
		var landmark: Dictionary = chapter.landmark
		var p := Vector2(int(landmark.x), int(landmark.y)) * TS + Vector2.ONE * TS * 0.5
		if not view_rect.grow(300).has_point(p):
			continue
		var bone := Color("d8d4b8")
		var brass := Color("e0b64e")
		match landmark.shape:
			"whale":
				draw_line(p + Vector2(-170, 20), p + Vector2(120, 20), bone, 10.0)
				for rib in 8:
					var center := p + Vector2(-120 + rib * 30, 12)
					draw_arc(center, 32 + rib * 3, PI, TAU, 20, bone, 6.0)
				Paint.ellipse(self, p + Vector2(150, 15), Vector2(44, 26), bone)
				draw_circle(p + Vector2(154, 7), 8, Color("253343"))
			"sauna":
				for i in 4:
					var at := p + Vector2(-100 + i * 65, 55)
					draw_rect(Rect2(at - Vector2(16, 90 + i % 2 * 25), Vector2(32, 90 + i % 2 * 25)), Color("744d58"))
					for j in 3:
						draw_circle(at + Vector2(sin(_t + j + i) * 10, -110 - j * 16), 9 - j, Color(0.7, 0.9, 1, 0.3))
				Paint.ellipse(self, p + Vector2(0, 34), Vector2(44, 18), Color("c85f48"))
			"throne":
				draw_rect(Rect2(p + Vector2(-56, -80), Vector2(112, 115)), brass)
				draw_rect(Rect2(p + Vector2(-38, -62), Vector2(76, 80)), Color("843c68"))
				draw_colored_polygon(PackedVector2Array([p + Vector2(-56, -80), p + Vector2(-56, -116), p + Vector2(-20, -80)]), brass)
				draw_colored_polygon(PackedVector2Array([p + Vector2(56, -80), p + Vector2(56, -116), p + Vector2(20, -80)]), brass)
				draw_rect(Rect2(p + Vector2(-84, 18), Vector2(168, 24)), brass)
			"satellite":
				for side in [-1, 1]:
					var panel := Rect2(p + Vector2(side * 115 - 48, -25), Vector2(96, 60))
					draw_rect(panel, Color("457baf"))
					for i in 4:
						draw_line(panel.position + Vector2(i * 24, 0), panel.position + Vector2(i * 24, 60), bone, 1.5)
					draw_line(p, p + Vector2(side * 115, 0), bone, 5.0)
				draw_rect(Rect2(p + Vector2(-32, -40), Vector2(64, 80)), bone)
				draw_arc(p + Vector2(0, -65), 28, 0, PI, 20, brass, 5.0)
		draw_string(ThemeDB.fallback_font, p + Vector2(-160, 100), str(landmark.name), HORIZONTAL_ALIGNMENT_CENTER, 320, 22, brass)


func _draw_bell() -> void:
	if sim.progress.treasures.has(DiveSim.BELL_ID):
		return
	var p := Vector2(WorldModel.WRECK_BELL) * TS + Vector2(TS * 0.5, TS * 0.5)
	if not view_rect.grow(80).has_point(p):
		return
	var swing := sin(_t * 1.5) * 0.25
	var top := p + Vector2(0, -14)
	var body := PackedVector2Array()
	for pt: Vector2 in [Vector2(-5, 0), Vector2(5, 0), Vector2(8, 12), Vector2(13, 20), Vector2(-13, 20), Vector2(-8, 12)]:
		body.append(top + pt.rotated(swing))
	draw_colored_polygon(body, Color("d4a83a"))
	var closed := body.duplicate()
	closed.append(body[0])
	draw_polyline(closed, Color("6b4a14"), 2.0)
	draw_circle(top + Vector2(0, 22).rotated(swing), 3.0, Color("6b4a14"))
	draw_line(top + Vector2(-4, 5).rotated(swing), top + Vector2(-6, 14).rotated(swing), Color(1, 1, 0.8, 0.7), 2.0)


## Pufferfish: small and cute while idle; a huge spiky ball (with a "!" telegraph) when startled.
func _draw_puffer(c: Dictionary, p: Vector2) -> void:
	var o := Paint.OUTLINE
	var k := 0.0
	match c.state:
		"inflating":
			k = clampf(float(c.t) / DiveSim.PUFFER_INFLATE_TIME, 0.0, 1.0)
		"inflated":
			k = 1.0
		"deflating":
			k = 1.0 - clampf(float(c.t) / 0.6, 0.0, 1.0)
	var dir := 1.0 if cos(float(c.phase)) >= 0.0 else -1.0
	var r := lerpf(11.0, TS * 1.25, k)
	var body := Color("f0d36a").lerp(Color("f4b860"), k)
	p += Vector2(0, sin(_t * 2.0 + float(c.phase)) * 2.0 * (1.0 - k))
	if k > 0.05:
		var spikes := 18
		for i in spikes:
			var a := TAU * i / spikes + _t * 0.3
			var base := p + Vector2(cos(a), sin(a)) * r * 0.92
			draw_line(base, base + Vector2(cos(a), sin(a)) * 9.0 * k, o, 2.0)
	# Tail fin behind.
	var tail := p + Vector2(-dir * r * 0.95, 0)
	draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(-dir * 9, -7), tail + Vector2(-dir * 9, 7)]), body.darkened(0.2))
	Paint.ellipse(self, p, Vector2(r * 1.1 if k < 0.5 else r, r), body, 0.0, 2.0)
	Paint.ellipse(self, p + Vector2(0, r * 0.35), Vector2(r * 0.7, r * 0.4), body.lightened(0.35))
	for i in 3:
		draw_circle(p + Vector2(-dir * r * 0.2 + i * 5 - 5, -r * 0.45), 1.6 + k, Color("b98a3a"))
	var eye := p + Vector2(dir * r * 0.45, -r * 0.15)
	draw_circle(eye, 3.0 + k * 4.0, Color.WHITE)
	draw_circle(eye + Vector2(dir, 0), 1.6 + k * 2.0, o)
	if k > 0.5:
		draw_line(eye + Vector2(-6, -9), eye + Vector2(6, -6), o, 2.5)  # grumpy brow
		draw_circle(p + Vector2(dir * r * 0.75, r * 0.15), 4.0, o)  # offended little "o" mouth
	else:
		draw_arc(p + Vector2(dir * r * 0.75, r * 0.1), 2.5, 0.0, PI, 6, o, 1.5)
	if c.state == "inflating":
		draw_string(ThemeDB.fallback_font, p + Vector2(-5, -r - 14), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("ffef8a"))


## Electric eel: a wavy body in its tunnel; sparks crackle while charging, then a zap ring.
func _draw_eel(c: Dictionary, p: Vector2) -> void:
	var o := Paint.OUTLINE
	var charging: bool = c.state == "charge"
	var zapping: bool = c.state == "zap"
	var glow := 0.0
	if charging:
		glow = clampf(float(c.t) / DiveSim.EEL_CHARGE, 0.0, 1.0)
	elif zapping:
		glow = 1.0
	var body_col := Color("4f7a5a").lerp(Color("f6f08a"), glow * 0.8)
	var pts := PackedVector2Array()
	var length := TS * 2.6
	var sway := sin(_t * 1.3 + float(c.phase)) * TS * 0.5
	for i in 14:
		var t := i / 13.0
		pts.append(p + Vector2(-length * 0.5 + t * length + sway, sin(t * 7.0 + _t * 4.0) * 6.0))
	draw_polyline(pts, o, 13.0, true)
	draw_polyline(pts, body_col, 9.0, true)
	for i in range(1, 13, 2):
		draw_circle(pts[i] + Vector2(0, -2), 1.6, Color("cfe8a0").lerp(Color.WHITE, glow))
	var head := pts[pts.size() - 1]
	draw_circle(head, 7.0, o)
	draw_circle(head, 5.5, body_col)
	draw_circle(head + Vector2(2, -2), 2.0, Color.WHITE)
	draw_circle(head + Vector2(2.5, -2), 1.0, o)
	if charging:
		# Telegraph: crackling sparks that intensify before the zap.
		var n := 3 + int(glow * 6)
		for i in n:
			var a := randf() * TAU
			var s0 := pts[randi() % pts.size()]
			var s1 := s0 + Vector2(cos(a), sin(a)) * randf_range(6, 14 + glow * 12)
			draw_line(s0, s0.lerp(s1, 0.5) + Vector2(randf_range(-3, 3), randf_range(-3, 3)), Color(1, 1, 0.6, 0.9), 1.5)
			draw_line(s0.lerp(s1, 0.5), s1, Color(1, 1, 0.6, 0.9), 1.5)
	if zapping:
		var rr := DiveSim.EEL_RANGE * TS
		draw_circle(p, rr, Color(1, 1, 0.5, 0.12))
		draw_arc(p, rr, 0, TAU, 48, Color(1, 1, 0.6, 0.6), 3.0, true)
		if c.hit:
			var target := Vector2(sim.pos) * TS + Vector2(TS, TS) * 0.5
			var prev := p
			for i in range(1, 7):
				var q := p.lerp(target, i / 6.0) + (Vector2(randf_range(-8, 8), randf_range(-8, 8)) if i < 6 else Vector2.ZERO)
				draw_line(prev, q, Color(1, 1, 0.7), 3.0)
				prev = q


func _draw_waves() -> void:
	var y := WorldModel.SURFACE_Y * TS + TS * 0.45
	if y < view_rect.position.y - 40 or y > view_rect.end.y + 40:
		return
	var pts := PackedVector2Array()
	var x := floorf(view_rect.position.x / 8.0) * 8.0 - 16.0
	while x < view_rect.end.x + 16.0:
		pts.append(Vector2(x, y + sin(x * 0.05 + _t * 2.0) * 3.0))
		x += 8.0
	if pts.size() > 1:
		draw_polyline(pts, Color(1, 1, 1, 0.75), 3.0, true)


func _draw_cracks() -> void:
	if sim.dig_target.x < 0 or sim.dig_progress <= 0.0:
		return
	var c := Vector2(sim.dig_target) * TS + Vector2(TS, TS) * 0.5
	var n := int(sim.dig_progress * 7.0)
	for i in n:
		var a := i * 2.39996
		var ln := TS * 0.25 + fmod(i * 7.3, TS * 0.25)
		var mid := c + Vector2(cos(a), sin(a)) * ln * 0.5 + Vector2(sin(a * 3.0), cos(a * 2.0)) * 3.0
		draw_polyline(PackedVector2Array([c, mid, c + Vector2(cos(a), sin(a)) * ln]), Color(0.1, 0.07, 0.05, 0.75), 2.0)
	draw_rect(Rect2(Vector2(sim.dig_target) * TS, Vector2(TS, TS)), Color(1, 1, 1, 0.08 + sim.dig_progress * 0.15))


func _draw_treasure() -> void:
	if sim.treasure_collected():
		return
	var p := Vector2(WorldModel.TREASURE) * TS + Vector2(TS * 0.5, TS * 0.7)
	draw_rect(Rect2(p + Vector2(-14, -10), Vector2(28, 16)), Color("8b5a2b"))
	draw_rect(Rect2(p + Vector2(-14, -10), Vector2(28, 16)), Color("3e2614"), false, 2.0)
	Paint.ellipse(self, p + Vector2(0, -10), Vector2(14, 6), Color("a0693a"), 0.0, 2.0, Color("3e2614"))
	draw_rect(Rect2(p + Vector2(-14, -4), Vector2(28, 3)), Color("f2c14e"))
	draw_rect(Rect2(p + Vector2(-3, -7), Vector2(6, 7)), Color("f2c14e"))
	var glint := 0.5 + 0.5 * sin(_t * 3.0)
	var g := p + Vector2(10, -16)
	draw_line(g + Vector2(-5, 0), g + Vector2(5, 0), Color(1, 1, 0.8, glint), 2.0)
	draw_line(g + Vector2(0, -5), g + Vector2(0, 5), Color(1, 1, 0.8, glint), 2.0)


func _draw_crab() -> void:
	var cx: float = float(sim.crab.x) * TS + TS * 0.5
	var p := Vector2(cx, float(sim.crab.y) * TS + TS * 0.62)
	if not view_rect.grow(80).has_point(p):
		return
	var alert: bool = sim.crab.alert
	var cooling: bool = float(sim.crab.cooldown) > 0.0
	var shell := Color("e0583a") if not cooling else Color("f08a6a")
	var o := Paint.OUTLINE
	var walk := sin(_t * 9.0)
	for side in [-1.0, 1.0]:
		for i in 3:
			var root := p + Vector2(side * (6 + i * 4), 4)
			var knee := root + Vector2(side * 8, -3 + walk * (1 if i % 2 == 0 else -1) * 2.0)
			draw_polyline(PackedVector2Array([root, knee, knee + Vector2(side * 3, 9)]), o, 2.0)
	# Claws: raised high as a telegraph when the kitten gets close.
	for side in [-1.0, 1.0]:
		var arm_root := p + Vector2(side * 12, -2)
		var claw := arm_root + (Vector2(side * 10, -16) if alert else Vector2(side * 13, -4))
		claw += Vector2(0, sin(_t * 12.0) * 2.0 if alert else 0.0)
		draw_line(arm_root, claw, o, 3.0)
		draw_circle(claw, 6.5, o)
		draw_circle(claw, 5.0, shell)
		var snap := 0.35 + (0.35 * absf(sin(_t * 10.0)) if alert else 0.1)
		draw_line(claw, claw + Vector2(side * 7, -4).rotated(-snap * side), o, 2.5)
		draw_line(claw, claw + Vector2(side * 7, 2).rotated(snap * side), o, 2.5)
	Paint.ellipse(self, p, Vector2(15, 9), shell, 0.0, 2.0)
	Paint.ellipse(self, p + Vector2(-4, -3), Vector2(5, 2.5), shell.lightened(0.3))
	for side in [-1.0, 1.0]:
		var stalk := p + Vector2(side * 5, -8)
		var eye := stalk + Vector2(side * 1.5, -7 if alert else -5)
		draw_line(stalk, eye, o, 2.0)
		draw_circle(eye, 3.5, Color.WHITE)
		draw_circle(eye + Vector2(0.5 * signf(sim.pos.x - float(sim.crab.x)), 0.5), 1.8, o)
	if cooling:
		draw_arc(p + Vector2(0, 2), 4, 0.2, PI - 0.2, 8, o, 1.5)
	if alert:
		var font := ThemeDB.fallback_font
		draw_string(font, p + Vector2(-5, -30), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("ffef8a"))
