extends Node2D
## Backdrop: sky and harbor skyline up top, then the sea darkening with depth,
## biome names and depth markers. Draws only the visible window (the ocean is
## thousands of rows deep) and redraws when that window moves.

const TS := 40.0
const WATERLINE := WorldModel.SURFACE_Y * TS + TS * 0.45

## Sea colour stops by row: deeper = darker, biomes add their own hue.
const STOPS := [
	[4.45, Color("2f8fa0")], [6.0, Color("1d6f80")], [20.0, Color("154955")], [50.0, Color("0f3442")],
	[90.0, Color("0b2433")], [150.0, Color("081a28")], [200.0, Color("0a1530")], [600.0, Color("2a0e0c")],
	[1200.0, Color("0b2220")], [2000.0, Color("070b1c")], [3000.0, Color("140a22")], [4000.0, Color("05030a")],
]

var _window := Rect2i()


func update_window(view: Rect2) -> void:
	var r := Rect2i(int(view.position.x / TS) - 2, int(view.position.y / TS) - 2, int(view.size.x / TS) + 4, int(view.size.y / TS) + 4)
	if r != _window:
		_window = r
		queue_redraw()


func _sea_color(row: float) -> Color:
	for i in STOPS.size() - 1:
		var a: Array = STOPS[i]
		var b: Array = STOPS[i + 1]
		if row <= float(b[0]):
			return (a[1] as Color).lerp(b[1], clampf((row - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0))
	return STOPS[STOPS.size() - 1][1]


func _draw() -> void:
	var w := WorldModel.WIDTH * TS
	var y0 := float(_window.position.y) * TS
	var y1 := float(_window.end.y) * TS
	if y0 < WATERLINE:
		var sky_top := minf(y0, -12.0 * TS)
		draw_polygon(PackedVector2Array([Vector2(-200, sky_top), Vector2(w + 200, sky_top), Vector2(w + 200, WATERLINE), Vector2(-200, WATERLINE)]),
			PackedColorArray([Color("ffd9a8"), Color("ffd9a8"), Color("ffeccc"), Color("ffeccc")]))
		draw_circle(Vector2(w * 0.78, -5 * TS), 46, Color("fff3c4"))
		draw_circle(Vector2(w * 0.78, -5 * TS), 34, Color("ffe08a"))
		_draw_harbor()
	# Sea, in bands of a few rows so the gradient stays smooth at any depth.
	var row := maxf(4.45, float(_window.position.y))
	var end_row := float(_window.end.y)
	while row < end_row:
		var next := minf(end_row, floorf(row / 4.0) * 4.0 + 4.0)
		var c0 := _sea_color(row)
		var c1 := _sea_color(next)
		var a := maxf(row * TS, WATERLINE)
		draw_polygon(PackedVector2Array([Vector2(-200, a), Vector2(w + 200, a), Vector2(w + 200, next * TS), Vector2(-200, next * TS)]),
			PackedColorArray([c0, c0, c1, c1]))
		row = next
	var font := ThemeDB.fallback_font
	for b: Dictionary in WorldModel.BIOMES:
		var by: float = float(b.row) * TS
		if by > y0 - TS and by < y1 + TS:
			draw_string(font, Vector2(TS * 1.2, by - 6), b.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.4))
	for f: Dictionary in WorldModel.FLOORS:
		var fy: float = float(f.row) * TS
		if fy > y0 - TS and fy < y1 + TS:
			draw_string(font, Vector2(TS * 1.2, fy - 6), "Bedrock floor: bombs only", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.8, 0.6, 0.55))
	var first := maxi(WorldModel.SEABED + 4, _window.position.y - (_window.position.y % 5))
	for r in range(first, mini(WorldModel.HEIGHT - 1, _window.end.y), 5):
		var y := r * TS + TS * 0.5
		draw_line(Vector2(TS * 0.55, y), Vector2(TS * 0.95, y), Color(1, 1, 1, 0.35), 2.0)
		draw_string(font, Vector2(2, y - 4), "%dm" % WorldModel.depth_m(r), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.45))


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
	# Fishing net and crab traps hanging off the dock (decorative).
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
