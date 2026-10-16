extends Node2D
## The Teakettle: a little yellow submarine with Miso in the porthole and a
## ROUND burr drill (not a pointy chisel). Drawn procedurally.

const TS := 40.0

var facing := "right"
var last_horizontal := 1.0
var drilling := false
var drill_level := 1
var at_surface := true
var rescued := false
var lift_bag := false

var _t := 0.0
var _spin := 0.0
var _prop := 0.0
var _flash := 0.0
var _blink := 0.0
var _bubbles: CPUParticles2D


func _ready() -> void:
	_bubbles = CPUParticles2D.new()
	_bubbles.amount = 10
	_bubbles.lifetime = 1.8
	_bubbles.texture = _circle_texture(6)
	_bubbles.direction = Vector2(0, -1)
	_bubbles.spread = 25.0
	_bubbles.gravity = Vector2(0, -50)
	_bubbles.initial_velocity_min = 10.0
	_bubbles.initial_velocity_max = 30.0
	_bubbles.scale_amount_min = 0.35
	_bubbles.scale_amount_max = 0.9
	_bubbles.color = Color(1, 1, 1, 0.55)
	_bubbles.local_coords = false
	add_child(_bubbles)


func hit() -> void:
	_flash = 0.5


func _process(delta: float) -> void:
	_t += delta
	_prop += delta * (14.0 if not at_surface else 5.0)
	_spin += delta * (16.0 if drilling else 2.0)
	_flash = maxf(0.0, _flash - delta)
	_blink -= delta
	if _blink < -3.2:
		_blink = 0.15
	if facing == "left":
		last_horizontal = -1.0
	elif facing == "right":
		last_horizontal = 1.0
	_bubbles.position = Vector2(-24 * last_horizontal, 0)
	_bubbles.emitting = not at_surface
	queue_redraw()


func _draw() -> void:
	var s := last_horizontal
	var bob := Vector2(0, sin(_t * 2.2) * 1.6)
	if drilling:
		bob += Vector2(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8))
	var body := Color("f2c14e")
	if _flash > 0.0 and fmod(_flash, 0.12) < 0.06:
		body = Color("ff7a5c")
	var o := Paint.OUTLINE
	var drill_r := 8.0 * (1.0 + (drill_level - 1) * 0.15)

	# Drill arm + round drill head (drawn first so the hull overlaps the arm root).
	if facing == "down":
		var root := bob + Vector2(5 * s, 10)
		var head := bob + Vector2(5 * s, 22 + drill_r * 0.3)
		draw_line(root, head, Color("5b6b73"), 6.0)
		Paint.round_drill(self, head, drill_r, _spin, drilling)
	else:
		var root := bob + Vector2(16 * s, 3)
		var head := bob + Vector2((25 + drill_r * 0.4) * s, 3)
		draw_line(root, head, Color("5b6b73"), 6.0)
		Paint.round_drill(self, head, drill_r, _spin * s, drilling)

	# Propeller.
	var pc := bob + Vector2(-22 * s, 2)
	draw_line(pc + Vector2(3 * s, 0), pc, o, 3.0)
	for i in 2:
		var a := _prop + i * PI
		var blade := Vector2(0, cos(a) * 9.0)
		Paint.ellipse(self, pc + blade * 0.5, Vector2(2.5, absf(blade.y) * 0.5 + 1.0), Color("c9d6dc"), 0.0, 1.0)
	# Tail fins.
	draw_colored_polygon(PackedVector2Array([bob + Vector2(-14 * s, -4), bob + Vector2(-21 * s, -12), bob + Vector2(-19 * s, -2)]), body.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([bob + Vector2(-14 * s, 6), bob + Vector2(-21 * s, 13), bob + Vector2(-19 * s, 4)]), body.darkened(0.15))
	# Conning tower + periscope.
	draw_rect(Rect2(bob + Vector2(-9 * s if s > 0 else 1, -18), Vector2(8, 8)), body.darkened(0.08))
	draw_line(bob + Vector2(-5 * s, -18), bob + Vector2(-5 * s, -24), o, 2.0)
	draw_line(bob + Vector2(-5 * s, -24), bob + Vector2(-1 * s, -24), o, 2.0)
	# Hull.
	Paint.ellipse(self, bob, Vector2(19, 13), body, 0.0, 2.0)
	draw_line(bob + Vector2(-17, 6), bob + Vector2(17, 6), body.darkened(0.25), 2.0)
	for i in 4:
		draw_circle(bob + Vector2((-12 + i * 5) * s, 9), 1.1, body.darkened(0.4))
	# Porthole with Miso.
	var ph := bob + Vector2(4 * s, -1)
	draw_circle(ph, 9.5, Color("2b4a5a"))
	draw_circle(ph, 8.0, Color("bfe6f2"))
	Paint.cat_head(self, ph + Vector2(0, 1.5), 5.2, Color("f2a65a"), {"blink": _blink > 0.0, "look": Vector2(s, 0.3 if facing == "down" else 0.0), "mouth": "o" if _flash > 0.0 else "smile", "stripe": Color("c9772f")})
	draw_arc(ph, 8.0, -2.4, -1.2, 8, Color(1, 1, 1, 0.7), 2.0)
	draw_arc(ph, 9.5, 0, TAU, 24, o, 2.0)
	if rescued:
		# Rescue buoy tethered on top.
		draw_line(bob + Vector2(0, -12), bob + Vector2(0, -34), Color("f4f1e8"), 1.5)
		if lift_bag:
			Paint.ellipse(self, bob + Vector2(0, -44), Vector2(14, 17), Color("ffd34d"), 0.0, 2.0)
			draw_arc(bob + Vector2(-4, -50), 6, 3.6, 4.6, 6, Color(1, 1, 1, 0.8), 2.0)
		else:
			draw_circle(bob + Vector2(0, -40), 9, Color("ff5a4f"))
			draw_circle(bob + Vector2(0, -40), 4, Color("f4f1e8"))


static func _circle_texture(r: int) -> ImageTexture:
	var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var d := Vector2(x - r + 0.5, y - r + 0.5).length()
			var a := clampf(r - d, 0.0, 1.0)
			var ring := 1.0 if d > r - 2.0 else 0.35
			img.set_pixel(x, y, Color(1, 1, 1, a * ring))
	return ImageTexture.create_from_image(img)
