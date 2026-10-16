extends CanvasLayer
## Opt-in local session measurements for desktop and device playtests.

var _label: Label
var _timer := 0.0


func _ready() -> void:
	layer = 30
	_label = UiKit.label("", 14, Color("b9f5d8"), true)
	_label.position = Vector2(14, 180)
	_label.custom_minimum_size = Vector2(330, 90)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override("font_outline_color", Color("0a1c28"))
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	_refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.5
		_refresh()


func _refresh() -> void:
	_label.visible = Game.progress != null and Game.progress.prefs.get("analytics", false)
	if _label.visible:
		_label.text = Game.analytics_text()
