extends Control
## Procedurally drawn family home. Every completed family goal and some humor
## flags change something visible. Design space is 540x500, scaled to fit.

signal character_tapped(who: String)
signal calendar_tapped

const CALENDAR_RECT := Rect2(306, 50, 44, 40)

const DESIGN := Vector2(540, 500)

var progress: Progress
var _t := 0.0
var _blinks := {"Pip": 0.0, "Luma": 1.3, "Miso": 2.1}
var _scale := 1.0
var _offset := Vector2.ZERO
var _bounce := {}
const CHAR_POS := {"Pip": Vector2(118, 318), "Luma": Vector2(318, 318), "Miso": Vector2(452, 318)}


func _process(delta: float) -> void:
	_t += delta
	for k: String in _blinks:
		_blinks[k] -= delta
		if _blinks[k] < -3.5 - k.length() * 0.3:
			_blinks[k] = 0.14
	for k: String in _bounce.keys():
		_bounce[k] = maxf(0.0, _bounce[k] - delta * 2.0)
	queue_redraw()


func bounce(who: String) -> void:
	_bounce[who] = 1.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = (event.position - _offset) / _scale
		if CALENDAR_RECT.grow(6).has_point(p):
			calendar_tapped.emit()
			accept_event()
			return
		for who: String in CHAR_POS:
			if p.distance_to(CHAR_POS[who] + Vector2(0, -20)) < 46.0:
				bounce(who)
				character_tapped.emit(who)
				accept_event()
				return


func done(id: String) -> bool:
	return progress != null and progress.goals_done.has(id)


func _draw() -> void:
	if progress == null:
		return
	_scale = minf(size.x / DESIGN.x, size.y / DESIGN.y)
	_offset = Vector2((size.x - DESIGN.x * _scale) * 0.5, size.y - DESIGN.y * _scale)
	draw_rect(Rect2(Vector2.ZERO, size), Color("4a2f22"))
	for i in 8:
		var x := size.x * (i + 0.5) / 8.0
		draw_line(Vector2(size.x * 0.5, 0), Vector2(x, _offset.y + 4), Color("3a2418"), 6.0)
	draw_set_transform(_offset, 0.0, Vector2(_scale, _scale))
	_draw_room()
	_draw_window()
	_draw_harbor()
	_draw_shelves()
	_draw_desk()
	_draw_table()
	_draw_extras()
	_draw_decor()
	_draw_deep_family()
	_draw_wall_calendar()
	_draw_family()
	_draw_roof()
	_draw_disco()
	draw_set_transform(Vector2.ZERO)


func _draw_room() -> void:
	var cozy := done("house")
	var wall := Color("e9d5b3") if cozy else Color("cdb894")
	draw_rect(Rect2(0, 40, 540, 340), wall)
	for i in 14:
		var x := 20 + i * 40
		draw_line(Vector2(x, 40), Vector2(x, 380), wall.darkened(0.06 if cozy else 0.09), 6.0)
	if not cozy:
		# A couple of water stains and a crooked crack.
		Paint.ellipse(self, Vector2(250, 90), Vector2(30, 14), Color(0.55, 0.45, 0.3, 0.25))
		draw_polyline(PackedVector2Array([Vector2(200, 40), Vector2(206, 70), Vector2(198, 96), Vector2(210, 120)]), Color(0.3, 0.2, 0.15, 0.5), 2.0)
	var floor_c := Color("9c6b45") if cozy else Color("85593a")
	draw_rect(Rect2(0, 380, 540, 120), floor_c)
	for i in 6:
		draw_line(Vector2(0, 380 + i * 20), Vector2(540, 380 + i * 20), floor_c.darkened(0.15), 2.0)
	draw_rect(Rect2(0, 374, 540, 8), floor_c.darkened(0.3))
	var rug := Color("b6403a") if cozy else Color("7b6a8f")
	Paint.ellipse(self, Vector2(300, 448), Vector2(170, 34), rug)
	Paint.ellipse(self, Vector2(300, 448), Vector2(140, 24), rug.lightened(0.2) if cozy else rug.darkened(0.1))
	if cozy:
		for i in 10:
			var a := TAU * i / 10.0
			draw_circle(Vector2(300, 448) + Vector2(cos(a) * 120, sin(a) * 18), 4, Color("f2c14e"))


func _draw_window() -> void:
	var r := Rect2(370, 80, 140, 120)
	draw_rect(r.grow(8), Color("6b4128"))
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([Color("ffd9a8"), Color("ffd9a8"), Color("2f8fa0"), Color("2f8fa0")]))
	draw_rect(Rect2(r.position.x, r.position.y + 70, r.size.x, 50), Color("2f8fa0"))
	for i in 3:
		var y := r.position.y + 72 + i * 4
		draw_line(Vector2(r.position.x, y + sin(_t * 2.0 + i) * 2.0), Vector2(r.end.x, y + cos(_t * 2.0 + i) * 2.0), Color(1, 1, 1, 0.4), 1.5)
	# Lighthouse in the distance.
	draw_rect(Rect2(r.position.x + 104, r.position.y + 34, 10, 36), Color("f4f1e8"))
	draw_rect(Rect2(r.position.x + 104, r.position.y + 46, 10, 6), Color("d9534f"))
	draw_circle(Vector2(r.position.x + 109, r.position.y + 32), 5, Color(1, 0.9, 0.5, 0.5 + 0.5 * sin(_t * 2.0)))
	# The Teakettle bobbing at the dock.
	var sub_p := Vector2(r.position.x + 48, r.position.y + 74 + sin(_t * 1.8) * 2.0)
	Paint.ellipse(self, sub_p, Vector2(16, 8), Color("f2c14e"), 0.0, 1.5)
	draw_circle(sub_p + Vector2(4, -1), 4, Color("bfe6f2"))
	if not done("roof"):
		for i in 7:
			var x := fmod(i * 23.0 + _t * 40.0, r.size.x)
			var y := fmod(i * 37.0 + _t * 160.0, r.size.y)
			draw_line(r.position + Vector2(x, y), r.position + Vector2(x - 3, y + 10), Color(0.8, 0.9, 1.0, 0.6), 1.5)
	draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color("6b4128"), 6.0)
	draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), Color("6b4128"), 6.0)


## Late family goals leave practical, visible additions in the home.
func _draw_deep_family() -> void:
	if done("boat"):
		draw_colored_polygon(PackedVector2Array([Vector2(392, 148), Vector2(432, 148), Vector2(424, 158), Vector2(400, 158)]), Color("c57a43"))
		draw_line(Vector2(412, 148), Vector2(412, 126), Color("6b4128"), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(413, 128), Vector2(429, 145), Vector2(413, 145)]), Color("fff1cf"))
	if done("workshop"):
		draw_rect(Rect2(28, 340, 66, 35), Color("a46b46"))
		draw_rect(Rect2(24, 336, 74, 7), Color("d9ae70"))
		for i in 3:
			draw_rect(Rect2(34, 347 + i * 8, 52, 5), Color("69442e"))
			draw_circle(Vector2(60, 349 + i * 8), 1.5, Color("e8c889"))
	if done("greenhouse"):
		draw_rect(Rect2(480, 218, 48, 84), Color(0.5, 0.8, 0.85, 0.5))
		draw_rect(Rect2(480, 218, 48, 84), Color("789c7b"), false, 3.0)
		for i in 3:
			var stem := Vector2(488 + i * 15, 296)
			draw_rect(Rect2(stem - Vector2(5, 0), Vector2(10, 5)), Color("b46c47"))
			draw_line(stem, stem - Vector2(0, 38 + i * 4), Color("4b925f"), 3.0)
			draw_circle(stem - Vector2(3, 28), 5, Color("d9604c"))
	if done("library"):
		draw_rect(Rect2(24, 204, 164, 7), Color("6b4128"))
		for i in 12:
			draw_rect(Rect2(28 + i * 13, 181 - i % 3 * 4, 10, 23 + i % 3 * 4), Color.from_hsv(i * 0.08, 0.45, 0.8))
	if done("homecoming"):
		draw_line(Vector2(12, 45), Vector2(528, 45), Color("e8d5aa"), 2.0)
		for i in 16:
			var at := Vector2(16 + i * 32, 46)
			draw_colored_polygon(PackedVector2Array([at, at + Vector2(22, 0), at + Vector2(11, 18)]), Color.from_hsv(i * 0.12, 0.55, 0.95))


func _draw_shelves() -> void:
	# Bookshelf: fills up when Pip's course is funded.
	var books := 4 if not done("tuition") else 12
	draw_rect(Rect2(28, 110, 160, 8), Color("6b4128"))
	draw_rect(Rect2(28, 170, 160, 8), Color("6b4128"))
	var palette := [Color("d9534f"), Color("5bc0de"), Color("f0ad4e"), Color("5cb85c"), Color("9b59b6"), Color("e8e1cf")]
	for i in books:
		var row := i / 6
		var x := 34 + (i % 6) * 25
		var hgt := 34 + (i * 7) % 12
		draw_rect(Rect2(x, 110 + row * 60 - hgt, 18, hgt), palette[i % palette.size()])
	# Museum of Odd Things: one trinket per discovery.
	draw_rect(Rect2(214, 196, 130, 6), Color("6b4128"))
	var n := mini(progress.discoveries.size(), 9)
	for i in n:
		var p := Vector2(224 + (i % 9) * 14, 190)
		var c: Color = palette[(i * 2 + 1) % palette.size()]
		match i % 3:
			0:
				draw_circle(p, 5, c)
			1:
				draw_rect(Rect2(p - Vector2(4, 6), Vector2(8, 12)), c)
			_:
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(5, 5), p + Vector2(-5, 5)]), c)
	if n == 0:
		draw_string(ThemeDB.fallback_font, Vector2(214, 188), "(odd things go here)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.3, 0.2, 0.15, 0.6))
	# Family photo + acceptance letter.
	draw_rect(Rect2(240, 92, 56, 44), Color("6b4128"))
	draw_rect(Rect2(245, 97, 46, 34), Color("f4e3c1"))
	draw_circle(Vector2(256, 116), 6, Color("f2a65a"))
	draw_circle(Vector2(270, 118), 5, Color("9aa8b8"))
	draw_circle(Vector2(281, 121), 4, Color("ffd166"))
	if done("tuition"):
		draw_rect(Rect2(306, 96, 44, 54), Color("f4f1e8"))
		draw_rect(Rect2(306, 96, 44, 54), Color("b8892a"), false, 3.0)
		for i in 4:
			draw_line(Vector2(312, 108 + i * 9), Vector2(344, 108 + i * 9), Color(0.3, 0.3, 0.4, 0.6), 1.5)
		draw_circle(Vector2(338, 142), 6, Color("d9534f"))
	if progress.has_flag("medal"):
		draw_line(Vector2(222, 140), Vector2(228, 160), Color("5bc0de"), 3.0)
		draw_line(Vector2(234, 140), Vector2(228, 160), Color("5bc0de"), 3.0)
		draw_circle(Vector2(228, 166), 8, Color("f2c14e"))
		draw_string(ThemeDB.fallback_font, Vector2(224, 170), "ok", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("6b4128"))


func _draw_desk() -> void:
	draw_rect(Rect2(24, 290, 176, 12), Color("8b5a3c"))
	draw_rect(Rect2(32, 302, 10, 78), Color("6b4128"))
	draw_rect(Rect2(182, 302, 10, 78), Color("6b4128"))
	# Lamp: broken and bent until goal 1, then glowing.
	var base := Vector2(48, 290)
	if done("lamp"):
		var glow := 0.18 + 0.03 * sin(_t * 3.0)
		draw_colored_polygon(PackedVector2Array([base + Vector2(16, -50), base + Vector2(30, -50), base + Vector2(110, 0), base + Vector2(-10, 0)]), Color(1, 0.92, 0.6, glow))
		draw_line(base, base + Vector2(0, -40), Color("3a3a3a"), 4.0)
		draw_line(base + Vector2(0, -40), base + Vector2(18, -54), Color("3a3a3a"), 4.0)
		draw_colored_polygon(PackedVector2Array([base + Vector2(10, -62), base + Vector2(34, -58), base + Vector2(30, -46), base + Vector2(12, -48)]), Color("5cb85c"))
		draw_circle(base + Vector2(22, -48), 4, Color("fff3b0"))
		# New schoolbag.
		draw_rect(Rect2(204, 344, 34, 36), Color("3b7dd8"))
		draw_rect(Rect2(204, 344, 34, 36), Color("1f4f99"), false, 2.0)
		draw_rect(Rect2(212, 356, 18, 10), Color("5b9bf0"))
	else:
		draw_line(base, base + Vector2(4, -30), Color("3a3a3a"), 4.0)
		draw_line(base + Vector2(4, -30), base + Vector2(22, -24), Color("3a3a3a"), 4.0)
		draw_colored_polygon(PackedVector2Array([base + Vector2(16, -30), base + Vector2(34, -20), base + Vector2(28, -12), base + Vector2(14, -20)]), Color("4d6b4d"))
		draw_line(base + Vector2(28, -12), base + Vector2(30, -6), Color("ffd166"), 1.0)
	# Computer or a pile of handwritten notes.
	if done("computer"):
		draw_rect(Rect2(110, 222, 74, 56), Color("2b2b33"))
		var screen := Color("5ec8ff").lerp(Color("9ff0ff"), 0.5 + 0.5 * sin(_t * 1.5))
		draw_rect(Rect2(116, 228, 62, 44), screen)
		for i in 3:
			draw_line(Vector2(122, 238 + i * 9), Vector2(150 + (i * 13) % 20, 238 + i * 9), Color(0.1, 0.2, 0.3, 0.7), 2.0)
		if fmod(_t, 1.0) < 0.5:
			draw_rect(Rect2(160, 256, 6, 9), Color(0.1, 0.2, 0.3))
		draw_rect(Rect2(140, 278, 14, 12), Color("2b2b33"))
		draw_rect(Rect2(120, 286, 54, 5), Color("44444f"))
	else:
		for i in 4:
			var p := Vector2(116 + i * 6, 280 - i * 4)
			draw_rect(Rect2(p, Vector2(48, 8)), Color("f4f1e8").darkened(i * 0.04))
			draw_line(p + Vector2(4, 4), p + Vector2(40, 4), Color(0.3, 0.3, 0.6, 0.6), 1.0)


func _draw_table() -> void:
	draw_rect(Rect2(250, 330, 140, 10), Color("8b5a3c"))
	draw_rect(Rect2(262, 340, 8, 40), Color("6b4128"))
	draw_rect(Rect2(370, 340, 8, 40), Color("6b4128"))
	Paint.ellipse(self, Vector2(300, 326), Vector2(18, 6), Color("e8e1cf"), 0.0, 1.5)
	draw_line(Vector2(296, 314), Vector2(298, 304 + sin(_t * 2.0) * 2.0), Color(1, 1, 1, 0.4), 1.5)
	if progress.has_flag("pager"):
		draw_rect(Rect2(336, 318, 20, 12), Color("444444"))
		draw_rect(Rect2(339, 320, 14, 6), Color("9fe870") if fmod(_t, 2.0) < 1.0 else Color("5a8a40"))


func _draw_extras() -> void:
	if progress.has_flag("hamsters"):
		# Hamster cage with way too many hamsters.
		var c := Rect2(14, 400, 92, 56)
		draw_rect(c, Color(0.9, 0.95, 1.0, 0.25))
		for i in 9:
			draw_line(Vector2(c.position.x + i * 11.5, c.position.y), Vector2(c.position.x + i * 11.5, c.end.y), Color("9aa8b8"), 1.5)
		draw_rect(c, Color("6c7a89"), false, 2.0)
		for i in 11:
			var hp := Vector2(c.position.x + 8 + fmod(i * 17.0 + _t * (8 + i), c.size.x - 16), c.end.y - 8 - (i % 3) * 7)
			Paint.ellipse(self, hp, Vector2(5, 4), Color("e0a96d"))
			draw_circle(hp + Vector2(3, -1), 0.9, Color.BLACK)
	if done("house"):
		# Potted plant and a tidy workshop toolbox.
		draw_rect(Rect2(500, 410, 26, 26), Color("b85c38"))
		for i in 5:
			var a := -PI / 2 + (i - 2) * 0.4 + sin(_t + i) * 0.05
			draw_line(Vector2(513, 410), Vector2(513, 410) + Vector2(cos(a), sin(a)) * 34, Color("3f8f5a"), 4.0)
		draw_rect(Rect2(420, 446, 60, 24), Color("d9534f"))
		draw_rect(Rect2(440, 440, 20, 6), Color("444444"))
	else:
		# Old tools in a heap and the sub blueprint pinned up.
		draw_rect(Rect2(410, 236, 70, 44), Color("dbe8f0"))
		Paint.ellipse(self, Vector2(445, 258), Vector2(20, 10), Color(0.2, 0.4, 0.8, 0.0), 0.0, 1.5, Color("3b5d9c"))
		draw_circle(Vector2(465, 258), 6, Color(0, 0, 0, 0))
		draw_arc(Vector2(468, 258), 5, 0, TAU, 12, Color("3b5d9c"), 1.5)


func _draw_family() -> void:
	var miso_home := true
	var bob := sin(_t * 2.0) * 1.5
	_cat("Pip", Vector2(0, bob * 0.6), 24.0, Color("ffd166"), {"glasses": true, "bow": Color("e05a7a"), "look": Vector2(-0.6, 0.2) if done("computer") else Vector2.ZERO})
	_cat("Luma", Vector2(0, bob), 30.0, Color("9aa8b8"), {"apron": Color("e8e1cf"), "stripe": Color("7c8a99")})
	if miso_home:
		_cat("Miso", Vector2(0, -bob), 32.0, Color("f2a65a"), {"hat": true, "scarf": Color("d9534f"), "stripe": Color("c9772f")})


func _cat(who: String, extra: Vector2, s: float, fur: Color, opts: Dictionary) -> void:
	var b: float = _bounce.get(who, 0.0)
	var jump := -absf(sin(b * PI * 2.0)) * 16.0 * b
	var o := opts.duplicate()
	o["blink"] = _blinks[who] > 0.0
	if b > 0.0:
		o["mouth"] = "o"
	Paint.cat_body(self, CHAR_POS[who] + extra + Vector2(0, jump), s, fur, _t * 2.5 + who.length(), o)


func _draw_roof() -> void:
	var fixed := done("roof")
	draw_rect(Rect2(0, 0, 540, 40), Color("5a3a2a") if not fixed else Color("6e4a35"))
	for i in 10:
		draw_rect(Rect2(i * 56, 30, 8, 14), Color("4a2f22"))
	if not fixed:
		# Patches and a drip into Gerald the bucket.
		draw_rect(Rect2(150, 8, 40, 22), Color("7b8f6a"))
		draw_rect(Rect2(330, 12, 30, 18), Color("8f7b6a"))
		draw_line(Vector2(150, 8), Vector2(190, 30), Color("3a2a1a"), 2.0)
		var drip_y := 44 + fmod(_t * 220.0, 380.0)
		if drip_y < 408:
			Paint.ellipse(self, Vector2(206, drip_y), Vector2(3, 5), Color(0.6, 0.85, 1.0, 0.9))
		draw_colored_polygon(PackedVector2Array([Vector2(188, 410), Vector2(224, 410), Vector2(220, 446), Vector2(192, 446)]), Color("8a99a6"))
		draw_rect(Rect2(186, 406, 40, 6), Color("6c7a89"))
		Paint.ellipse(self, Vector2(206, 414), Vector2(16, 3), Color(0.5, 0.75, 0.95, 0.8))
	else:
		draw_line(Vector2(270, 40), Vector2(270, 70), Color("3a2a1a"), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(254, 82), Vector2(286, 82), Vector2(278, 70), Vector2(262, 70)]), Color("f2c14e"))
		draw_circle(Vector2(270, 84), 6, Color(1, 0.95, 0.7, 0.8 + 0.2 * sin(_t * 2.0)))
		# Gerald the bucket, promoted to flower pot.
		draw_colored_polygon(PackedVector2Array([Vector2(188, 410), Vector2(224, 410), Vector2(220, 446), Vector2(192, 446)]), Color("8a99a6"))
		for i in 3:
			draw_circle(Vector2(196 + i * 10, 400 - (i % 2) * 6), 6, [Color("e05a7a"), Color("ffd166"), Color("9b59b6")][i])


func has_decor(id: String) -> bool:
	return progress != null and progress.decor.has(id)


## Optional decorations bought in "Home Touches".
func _draw_decor() -> void:
	var o := Paint.OUTLINE
	if has_decor("photo_wall"):
		var frames := [[Rect2(198, 52, 30, 24), Color("f2a65a")], [Rect2(200, 82, 24, 30), Color("9aa8b8")], [Rect2(160, 186, 30, 22), Color("c7b299")]]
		for fr: Array in frames:
			var r: Rect2 = fr[0]
			draw_rect(r, Color("6b4128"))
			draw_rect(r.grow(-3), Color("f4e3c1"))
			draw_circle(r.get_center(), 5, fr[1])
		# Grandpa with the old pointy drill: a stern face and a tiny triangle.
		var g: Rect2 = frames[2][0]
		draw_colored_polygon(PackedVector2Array([g.get_center() + Vector2(6, 0), g.get_center() + Vector2(13, -2), g.get_center() + Vector2(6, -5)]), Color("5b6b73"))
	if has_decor("poster"):
		var r := Rect2(212, 214, 40, 52)
		draw_rect(r, Color("e8f0f2"))
		draw_rect(r, Color("6c7a89"), false, 2.0)
		# Upside-down "hang in there" cat: branch at the bottom, cat dangling up.
		draw_line(Vector2(216, 258), Vector2(248, 256), Color("6b4128"), 3.0)
		draw_line(Vector2(232, 257), Vector2(232, 244), Color("f2a65a"), 2.0)
		draw_circle(Vector2(232, 236), 7, Color("f2a65a"))
		draw_colored_polygon(PackedVector2Array([Vector2(226, 231), Vector2(228, 224), Vector2(231, 230)]), Color("f2a65a"))
		draw_colored_polygon(PackedVector2Array([Vector2(238, 231), Vector2(236, 224), Vector2(233, 230)]), Color("f2a65a"))
		draw_string(ThemeDB.fallback_font, Vector2(216, 224), "ereht ni", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, o)
	if has_decor("cactus"):
		draw_rect(Rect2(186, 280, 12, 10), Color("b85c38"))
		Paint.ellipse(self, Vector2(192, 270), Vector2(4, 10), Color("5c9e5a"), 0.0, 1.2)
		Paint.ellipse(self, Vector2(197, 268), Vector2(2.5, 5), Color("5c9e5a"), 0.4, 1.0)
		draw_circle(Vector2(192, 260), 2, Color("ff8fb1"))
	if has_decor("record_player"):
		draw_rect(Rect2(358, 316, 30, 14), Color("8b5a3c"))
		var spin := _t * 3.0
		draw_circle(Vector2(373, 316), 10, Color("1f1f24"))
		draw_circle(Vector2(373, 316), 3, Color("d9534f"))
		draw_line(Vector2(373, 316) + Vector2(cos(spin), sin(spin) * 0.4) * 8, Vector2(373, 316) + Vector2(cos(spin), sin(spin) * 0.4) * 9.5, Color(1, 1, 1, 0.6), 1.5)
		for k in 2:
			var nt := fmod(_t * 0.6 + k * 0.5, 1.0)
			var np := Vector2(380 + k * 8 + sin(nt * 6.0) * 4, 300 - nt * 40)
			draw_circle(np, 2.5, Color(0.2, 0.15, 0.1, 1.0 - nt))
			draw_line(np + Vector2(2, 0), np + Vector2(2, -7), Color(0.2, 0.15, 0.1, 1.0 - nt), 1.2)
	if has_decor("cat_tree"):
		draw_rect(Rect2(512, 236, 10, 140), Color("c9a77c"))
		for lvl in 3:
			draw_rect(Rect2(498, 236 + lvl * 50, 38, 8), Color("8b5a3c"))
		draw_rect(Rect2(500, 368, 34, 10), Color("7b6a8f"))
		# A hamster has claimed the top platform.
		if progress.has_flag("hamsters"):
			Paint.ellipse(self, Vector2(517, 230), Vector2(6, 4.5), Color("e0a96d"))
	if has_decor("aquarium"):
		var r := Rect2(246, 462, 78, 34)
		draw_rect(r, Color(0.45, 0.75, 0.9, 0.55))
		draw_rect(Rect2(r.position.x, r.end.y - 6, r.size.x, 6), Color("c9aa73"))
		draw_rect(r, Color("44525c"), false, 2.0)
		for k in 3:
			var fx := r.position.x + 10 + fmod(_t * (12 + k * 5) + k * 23.0, r.size.x - 20)
			var fy := r.position.y + 10 + k * 7
			Paint.ellipse(self, Vector2(fx, fy), Vector2(4, 2.5), [Color("ff8a65"), Color("ffd166"), Color("8fe3c0")][k])
			draw_circle(Vector2(fx + 2, fy - 0.5), 0.8, Color.BLACK)
		Paint.ellipse(self, Vector2(r.end.x - 16, r.end.y - 10), Vector2(7, 4), Color("f2c14e"), 0.0, 1.0)


func _draw_disco() -> void:
	if not has_decor("disco_ball"):
		return
	var c := Vector2(140, 64)
	draw_line(Vector2(140, 40), c, Color("3a2a1a"), 1.5)
	draw_circle(c, 11, Color("c9d6dc"))
	for k in 6:
		var a := _t * 1.5 + k
		draw_rect(Rect2(c + Vector2(cos(a) * 6 - 2, sin(a * 1.3) * 6 - 2), Vector2(4, 4)), Color(1, 1, 1, 0.8))
	for k in 8:
		var a := _t * 0.7 + k * TAU / 8.0
		var sp := c + Vector2(cos(a) * (120 + k * 20), absf(sin(a)) * 220 + 40)
		draw_circle(sp, 3, Color.from_hsv(fmod(k * 0.13 + _t * 0.1, 1.0), 0.5, 1.0, 0.55))


func _draw_wall_calendar() -> void:
	var r := CALENDAR_RECT
	draw_line(Vector2(r.get_center().x, r.position.y - 6), Vector2(r.get_center().x, r.position.y), Color("3a2a1a"), 1.5)
	draw_rect(r, Color("f8f3e6"))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 9)), Color("d9534f"))
	draw_rect(r, Color("8a7a60"), false, 1.5)
	for row in 3:
		for col in 5:
			draw_rect(Rect2(r.position + Vector2(4 + col * 8, 13 + row * 9), Vector2(5, 5)), Color(0.5, 0.45, 0.4, 0.5))
	# Today's square circled in red marker, with a little shell doodle.
	var today := r.position + Vector2(4 + 3 * 8, 13 + 9) + Vector2(2.5, 2.5)
	draw_arc(today, 5.5, 0, TAU, 12, Color("d9534f"), 1.5)
	var pulse := 0.5 + 0.5 * sin(_t * 2.0)
	draw_circle(r.position + Vector2(r.size.x - 5, 4), 2.5, Color(1, 1, 1, 0.5 + 0.5 * pulse))


## Dock equipment appears through the window as each neighbor joins the harbor.
func _draw_harbor() -> void:
	for i in Progress.idle_defs().size():
		var d: Dictionary = Progress.idle_defs()[i]
		if not progress.idle_unlocked(d.id):
			continue
		var at := Vector2(380 + i * 25, 166)
		var full := int(progress._idle_state(d.id).stored) >= progress.idle_capacity(d.id)
		var tint := Color("ffd166") if full else Color("91b9bc")
		draw_line(at, at + Vector2(0, 24), Color("6b4128"), 1.5)
		match d.id:
			"net", "crab_trap":
				draw_rect(Rect2(at + Vector2(-8, 16), Vector2(16, 12)), tint, false, 1.5)
				for j in 3:
					draw_line(at + Vector2(-5 + j * 5, 16), at + Vector2(-5 + j * 5, 28), tint, 1.0)
			"kelp":
				for j in 3:
					draw_line(at + Vector2(-6 + j * 6, 27), at + Vector2(-6 + j * 6 + sin(_t + j) * 3, 12), Color("69bf7c"), 3.0)
			"magnet":
				draw_line(at + Vector2(-7, 0), at + Vector2(-7, -10), tint, 3.0)
				draw_line(at + Vector2(-7, -10), at + Vector2(4, -10), tint, 3.0)
				draw_arc(at + Vector2(0, 20), 6, 0, PI, 12, Color("d9534f"), 4.0)
			"sifter":
				draw_circle(at + Vector2(0, 18), 8, tint)
				var angle := _t * 2.0
				draw_line(at + Vector2(0, 18), at + Vector2(cos(angle), sin(angle)) * 7 + Vector2(0, 18), Color("6b4128"), 2.0)
		if full:
			draw_circle(at + Vector2(0, -4), 3, Color("ffd166"))
