class_name Paint
extends RefCounted
## Shared procedural drawing helpers (no sprites): cats, ellipses, the round drill.

const OUTLINE := Color("2b1d14")


static func ellipse_points(center: Vector2, radii: Vector2, rot: float = 0.0, segments: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * i / segments
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(rot))
	return pts


static func ellipse(ci: CanvasItem, center: Vector2, radii: Vector2, color: Color, rot: float = 0.0, outline_w: float = 0.0, outline: Color = OUTLINE) -> void:
	var pts := ellipse_points(center, radii, rot)
	ci.draw_colored_polygon(pts, color)
	if outline_w > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, outline, outline_w, true)


static func circle_outline(ci: CanvasItem, center: Vector2, r: float, color: Color, fill: Color, w: float = 2.0) -> void:
	ci.draw_circle(center, r, fill)
	ci.draw_arc(center, r, 0.0, TAU, 32, color, w, true)


## A round burr drill head: a sphere-like rotor with rounded knobs and spinning grooves.
## No pointy chisel tip, by design.
static func round_drill(ci: CanvasItem, center: Vector2, r: float, spin: float, active: bool) -> void:
	var steel := Color("9fb3bd")
	var dark := Color("4d5f68")
	var knobs := 8
	for i in knobs:
		var a := spin + TAU * i / knobs
		var kp := center + Vector2(cos(a), sin(a)) * r * 0.92
		ci.draw_circle(kp, r * 0.26, dark)
		ci.draw_circle(kp, r * 0.2, steel.lightened(0.15))
	ci.draw_circle(center, r * 0.9, dark)
	ci.draw_circle(center, r * 0.8, steel)
	for i in 4:
		var a := spin * 1.5 + TAU * i / 4.0
		var p0 := center + Vector2(cos(a), sin(a)) * r * 0.15
		var p1 := center + Vector2(cos(a + 0.9), sin(a + 0.9)) * r * 0.75
		ci.draw_line(p0, p1, dark, maxf(1.5, r * 0.12), true)
	ci.draw_circle(center, r * 0.22, Color("e8eef1"))
	ci.draw_circle(center + Vector2(-r * 0.3, -r * 0.35), r * 0.16, Color(1, 1, 1, 0.55))
	if active:
		ci.draw_arc(center, r * 1.25, spin * 2.0, spin * 2.0 + 1.2, 10, Color(1, 1, 1, 0.45), 2.0, true)
		ci.draw_arc(center, r * 1.25, spin * 2.0 + PI, spin * 2.0 + PI + 1.2, 10, Color(1, 1, 1, 0.45), 2.0, true)


## Cat head centred at `c` with head radius `r`.
## opts: blink (bool), look (Vector2), mouth ("smile"|"o"|"flat"), glasses, hat, bow (Color)
static func cat_head(ci: CanvasItem, c: Vector2, r: float, fur: Color, opts: Dictionary = {}) -> void:
	var inner := Color("f4a6a6")
	var ow := maxf(1.2, r * 0.08)
	for side in [-1.0, 1.0]:
		var ear := PackedVector2Array([
			c + Vector2(side * r * 0.95, -r * 0.25),
			c + Vector2(side * r * 0.75, -r * 1.25),
			c + Vector2(side * r * 0.2, -r * 0.82),
		])
		ci.draw_colored_polygon(ear, fur)
		var ear_closed := ear.duplicate()
		ear_closed.append(ear[0])
		ci.draw_polyline(ear_closed, OUTLINE, ow, true)
		var inner_ear := PackedVector2Array([
			c + Vector2(side * r * 0.8, -r * 0.4),
			c + Vector2(side * r * 0.72, -r * 1.02),
			c + Vector2(side * r * 0.35, -r * 0.78),
		])
		ci.draw_colored_polygon(inner_ear, inner)
	ellipse(ci, c, Vector2(r, r * 0.88), fur, 0.0, ow)
	if opts.has("stripe"):
		var sc: Color = opts.stripe
		for i in 3:
			var x := (i - 1) * r * 0.28
			ci.draw_line(c + Vector2(x, -r * 0.86), c + Vector2(x * 0.8, -r * 0.55), sc, ow * 1.3, true)
	ellipse(ci, c + Vector2(0, r * 0.38), Vector2(r * 0.5, r * 0.32), fur.lightened(0.35))
	var look: Vector2 = opts.get("look", Vector2.ZERO)
	var eye_y := -r * 0.08
	for side in [-1.0, 1.0]:
		var e := c + Vector2(side * r * 0.38, eye_y)
		if opts.get("blink", false):
			ci.draw_arc(e + Vector2(0, -r * 0.04), r * 0.14, 0.2, PI - 0.2, 8, OUTLINE, ow, true)
		else:
			ellipse(ci, e, Vector2(r * 0.15, r * 0.19), Color.WHITE)
			ci.draw_circle(e + look * r * 0.06, r * 0.1, OUTLINE)
			ci.draw_circle(e + look * r * 0.06 + Vector2(-r * 0.04, -r * 0.05), r * 0.035, Color.WHITE)
	if opts.get("glasses", false):
		for side in [-1.0, 1.0]:
			ci.draw_arc(c + Vector2(side * r * 0.38, eye_y), r * 0.24, 0, TAU, 16, OUTLINE, ow, true)
		ci.draw_line(c + Vector2(-r * 0.14, eye_y), c + Vector2(r * 0.14, eye_y), OUTLINE, ow, true)
	var nose := c + Vector2(0, r * 0.22)
	ci.draw_colored_polygon(PackedVector2Array([nose + Vector2(-r * 0.09, -r * 0.05), nose + Vector2(r * 0.09, -r * 0.05), nose + Vector2(0, r * 0.06)]), inner.darkened(0.15))
	match opts.get("mouth", "smile"):
		"o":
			ci.draw_circle(nose + Vector2(0, r * 0.2), r * 0.08, OUTLINE)
		"flat":
			ci.draw_line(nose + Vector2(-r * 0.12, r * 0.17), nose + Vector2(r * 0.12, r * 0.17), OUTLINE, ow, true)
		_:
			ci.draw_arc(nose + Vector2(-r * 0.09, r * 0.07), r * 0.09, 0.2, PI - 0.2, 6, OUTLINE, ow, true)
			ci.draw_arc(nose + Vector2(r * 0.09, r * 0.07), r * 0.09, 0.2, PI - 0.2, 6, OUTLINE, ow, true)
	for side in [-1.0, 1.0]:
		for k in 2:
			var w0 := c + Vector2(side * r * 0.42, r * 0.3 + k * r * 0.12)
			ci.draw_line(w0, w0 + Vector2(side * r * 0.6, -r * 0.08 + k * r * 0.14), Color(OUTLINE, 0.7), maxf(1.0, ow * 0.6), true)
	if opts.has("bow"):
		var bc: Color = opts.bow
		var bp := c + Vector2(r * 0.55, -r * 0.8)
		ci.draw_colored_polygon(PackedVector2Array([bp, bp + Vector2(-r * 0.32, -r * 0.2), bp + Vector2(-r * 0.32, r * 0.2)]), bc)
		ci.draw_colored_polygon(PackedVector2Array([bp, bp + Vector2(r * 0.32, -r * 0.2), bp + Vector2(r * 0.32, r * 0.2)]), bc)
		ci.draw_circle(bp, r * 0.09, bc.darkened(0.3))
	if opts.get("hat", false):
		var hb := c + Vector2(0, -r * 0.78)
		ci.draw_rect(Rect2(hb + Vector2(-r * 0.75, -r * 0.08), Vector2(r * 1.5, r * 0.2)), Color("1f2d3d"))
		ci.draw_colored_polygon(PackedVector2Array([hb + Vector2(-r * 0.55, 0), hb + Vector2(r * 0.55, 0), hb + Vector2(r * 0.45, -r * 0.5), hb + Vector2(-r * 0.45, -r * 0.5)]), Color("f4f1e8"))
		ci.draw_rect(Rect2(hb + Vector2(-r * 0.5, -r * 0.18), Vector2(r, r * 0.12)), Color("1f2d3d"))
		ci.draw_circle(hb + Vector2(0, -r * 0.3), r * 0.1, Color("f2c14e"))


## Full sitting/standing cat for the home scene. `c` = body centre, `s` = size unit.
static func cat_body(ci: CanvasItem, c: Vector2, s: float, fur: Color, tail_phase: float, opts: Dictionary = {}) -> void:
	var ow := maxf(1.2, s * 0.06)
	var tail := PackedVector2Array()
	for i in 10:
		var t := i / 9.0
		tail.append(c + Vector2(s * (0.7 + t * 0.7), s * (0.6 - t * 1.0) + sin(tail_phase + t * 3.0) * s * 0.18 * t))
	ci.draw_polyline(tail, OUTLINE, s * 0.26, true)
	ci.draw_polyline(tail, fur, s * 0.18, true)
	ellipse(ci, c, Vector2(s * 0.75, s * 0.95), fur, 0.0, ow)
	if opts.has("apron"):
		var ac: Color = opts.apron
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.45, -s * 0.3), c + Vector2(s * 0.45, -s * 0.3), c + Vector2(s * 0.55, s * 0.75), c + Vector2(-s * 0.55, s * 0.75)]), ac)
	else:
		ellipse(ci, c + Vector2(0, s * 0.15), Vector2(s * 0.42, s * 0.6), fur.lightened(0.35))
	if opts.has("scarf"):
		var sc: Color = opts.scarf
		ci.draw_rect(Rect2(c + Vector2(-s * 0.55, -s * 0.85), Vector2(s * 1.1, s * 0.22)), sc)
		ci.draw_rect(Rect2(c + Vector2(s * 0.2, -s * 0.7), Vector2(s * 0.22, s * 0.55)), sc.darkened(0.1))
	for side in [-1.0, 1.0]:
		ellipse(ci, c + Vector2(side * s * 0.38, s * 0.92), Vector2(s * 0.26, s * 0.15), fur.lightened(0.2), 0.0, ow)
	var head_opts := opts.duplicate()
	cat_head(ci, c + Vector2(0, -s * 1.25), s * 0.72, fur, head_opts)
