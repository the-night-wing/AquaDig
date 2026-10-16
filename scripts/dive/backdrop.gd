extends Node2D
## Static backdrop: sky, harbor skyline, depth-graded sea, region names and depth markers.
## Drawn once; it never changes during a dive.

const TS := 40.0
const WATERLINE := WorldModel.SURFACE_Y * TS + TS * 0.45

const REGIONS := [
	{"row": 6, "name": "The Shallows"},
	{"row": 14, "name": "Copper Gardens"},
	{"row": 40, "name": "Old Shipping Lanes"},
	{"row": 80, "name": "The Lantern Grotto"},
	{"row": 120, "name": "Deep Quiet"},
]


func _draw() -> void:
	var w := WorldModel.WIDTH * TS
	var h := WorldModel.HEIGHT * TS
	# Sky.
	var sky_top := -12.0 * TS
	draw_polygon(PackedVector2Array([Vector2(-200, sky_top), Vector2(w + 200, sky_top), Vector2(w + 200, WATERLINE), Vector2(-200, WATERLINE)]),
		PackedColorArray([Color("ffd9a8"), Color("ffd9a8"), Color("ffeccc"), Color("ffeccc")]))
	draw_circle(Vector2(w * 0.78, -5 * TS), 46, Color("fff3c4"))
	draw_circle(Vector2(w * 0.78, -5 * TS), 34, Color("ffe08a"))
	_draw_harbor()
	# Sea: gradient from turquoise shallows to deep navy.
	var stops := [
		[WATERLINE, Color("2f8fa0")],
		[WorldModel.SEABED * TS, Color("1d6f80")],
		[20.0 * TS, Color("154955")],
		[50.0 * TS, Color("0f3442")],
		[90.0 * TS, Color("0b2433")],
		[h, Color("060f1c")],
	]
	for i in stops.size() - 1:
		var y0: float = stops[i][0]
		var y1: float = stops[i + 1][0]
		var c0: Color = stops[i][1]
		var c1: Color = stops[i + 1][1]
		draw_polygon(PackedVector2Array([Vector2(-200, y0), Vector2(w + 200, y0), Vector2(w + 200, y1), Vector2(-200, y1)]),
			PackedColorArray([c0, c0, c1, c1]))
	# Region labels and depth markers on the left wall.
	var font := ThemeDB.fallback_font
	for r: Dictionary in REGIONS:
		var y: float = r.row * TS
		draw_string(font, Vector2(TS * 1.2, y - 6), r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.35))
	for row in range(WorldModel.SEABED + 4, WorldModel.HEIGHT - 1, 5):
		var y := row * TS + TS * 0.5
		draw_line(Vector2(TS * 0.55, y), Vector2(TS * 0.95, y), Color(1, 1, 1, 0.35), 2.0)
		draw_string(font, Vector2(2, y - 4), "%dm" % WorldModel.depth_m(row), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.45))


func _draw_harbor() -> void:
	var base := WATERLINE
	# Shellhaven cottages on the left, Miso's home with a lit window first.
	var houses := [
		[1.0, 3.2, Color("d98c6a"), Color("8a3f2c")],
		[4.6, 2.6, Color("9cb8a5"), Color("4f6b5a")],
		[7.6, 3.6, Color("e3c16f"), Color("94632d")],
		[11.4, 2.4, Color("b8a1d9"), Color("6a4f8a")],
	]
	for hd: Array in houses:
		var x: float = hd[0] * TS
		var hh: float = hd[1] * TS
		var ww := 2.6 * TS
		draw_rect(Rect2(x, base - hh, ww, hh), hd[2])
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, base - hh), Vector2(x + ww + 8, base - hh), Vector2(x + ww * 0.5, base - hh - TS * 1.2)]), hd[3])
		draw_rect(Rect2(x + ww * 0.3, base - hh * 0.65, 22, 20), Color("ffe9a3"))
		draw_rect(Rect2(x + ww * 0.3, base - hh * 0.65, 22, 20), Color("4a2f22"), false, 2.0)
	# Dock where the Teakettle moors.
	var dx := 13.0 * TS
	draw_rect(Rect2(dx, base - 14, 6.0 * TS, 10), Color("8b5a3c"))
	for i in 5:
		draw_rect(Rect2(dx + i * 1.4 * TS + 6, base - 14, 8, 40), Color("6b4128"))
	# Fishing net hanging off the dock (decorative).
	for i in 6:
		draw_line(Vector2(dx + 4.6 * TS + i * 8, base - 6), Vector2(dx + 4.6 * TS + i * 6 + 6, base + 26), Color(0.95, 0.9, 0.75, 0.5), 1.0)
	# Lighthouse on the right.
	var lx := 27.0 * TS
	draw_colored_polygon(PackedVector2Array([Vector2(lx, base), Vector2(lx + 2 * TS, base), Vector2(lx + 1.5 * TS, base - 5 * TS), Vector2(lx + 0.5 * TS, base - 5 * TS)]), Color("f4f1e8"))
	for i in 3:
		var yy := base - (1.2 + i * 1.4) * TS
		draw_rect(Rect2(lx + 0.35 * TS + i * 6, yy, 1.3 * TS - i * 12, 18), Color("d9534f"))
	draw_rect(Rect2(lx + 0.4 * TS, base - 6 * TS, 1.2 * TS, TS), Color("ffe08a"))
	draw_colored_polygon(PackedVector2Array([Vector2(lx + 0.25 * TS, base - 6 * TS), Vector2(lx + 1.75 * TS, base - 6 * TS), Vector2(lx + TS, base - 6.8 * TS)]), Color("d9534f"))
