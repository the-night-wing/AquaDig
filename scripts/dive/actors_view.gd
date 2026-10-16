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
	_draw_crab()
	_draw_cracks()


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
