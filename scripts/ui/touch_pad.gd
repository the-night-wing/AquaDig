extends Node2D
## Multitouch on-screen arrows built on TouchScreenButton (fires InputMap actions
## directly). Left/right for the left thumb, up/down for the right thumb.

const SIZE := 96.0
const GAP := 14.0
const MARGIN := 22.0

var _buttons: Dictionary = {}
var _pressed: Dictionary = {}


func _ready() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		var b := TouchScreenButton.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(SIZE, SIZE)
		b.shape = shape
		b.shape_centered = true
		b.action = action
		b.passby_press = true
		b.pressed.connect(func() -> void: _mark(action, true))
		b.released.connect(func() -> void: _mark(action, false))
		add_child(b)
		_buttons[action] = b
	get_viewport().size_changed.connect(_layout)
	_layout()


func _mark(action: String, on: bool) -> void:
	_pressed[action] = on
	queue_redraw()


func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	var y_low := vs.y - MARGIN - SIZE * 0.5
	var y_high := y_low - SIZE - GAP
	_buttons.move_left.position = Vector2(MARGIN + SIZE * 0.5, y_low)
	_buttons.move_right.position = Vector2(MARGIN + SIZE * 1.5 + GAP, y_low)
	_buttons.move_down.position = Vector2(vs.x - MARGIN - SIZE * 0.5, y_low)
	_buttons.move_up.position = Vector2(vs.x - MARGIN - SIZE * 0.5, y_high)
	queue_redraw()


func _draw() -> void:
	var arrows := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "move_up": Vector2.UP, "move_down": Vector2.DOWN}
	for action: String in _buttons:
		var c: Vector2 = _buttons[action].position
		var on: bool = _pressed.get(action, false)
		draw_circle(c, SIZE * 0.5, Color(0.05, 0.15, 0.2, 0.55 if on else 0.35))
		draw_arc(c, SIZE * 0.5 - 2, 0, TAU, 40, Color(1, 1, 1, 0.55 if on else 0.3), 3.0, true)
		var d: Vector2 = arrows[action]
		var tip := c + d * SIZE * 0.24
		var side := d.orthogonal() * SIZE * 0.17
		var back := c - d * SIZE * 0.1
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(1, 0.95, 0.8, 0.9 if on else 0.65))
