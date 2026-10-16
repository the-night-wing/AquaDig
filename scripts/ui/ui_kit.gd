class_name UiKit
extends RefCounted
## Code-built theme and widget helpers so every screen shares one look.

const BG := Color("0f2f3d")
const PANEL := Color("16404f")
const PANEL_LIGHT := Color("1f5466")
const TEXT := Color("fdf4e3")
const MUTED := Color("a9c7cf")
const ACCENT := Color("f2c14e")
const ACCENT_DARK := Color("b8892a")
const GOOD := Color("7fd18b")
const WARN := Color("ff8a65")

const SPEAKER_COLORS := {
	"Miso": Color("f2a65a"),
	"Pip": Color("ffd166"),
	"Luma": Color("9ad1ff"),
	"Old Brine": Color("c7b299"),
	"Nori": Color("8fe3c0"),
	"Radio": Color("d6a2ff"),
	"Narrator": Color("a9c7cf"),
}

static var _theme: Theme


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 20
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "Button", Color("2b1d14"))
	t.set_color("font_hover_color", "Button", Color("2b1d14"))
	t.set_color("font_pressed_color", "Button", Color("2b1d14"))
	t.set_color("font_focus_color", "Button", Color("2b1d14"))
	t.set_color("font_disabled_color", "Button", Color(0.17, 0.11, 0.08, 0.55))
	t.set_stylebox("normal", "Button", _box(ACCENT, 14, ACCENT_DARK))
	t.set_stylebox("hover", "Button", _box(ACCENT.lightened(0.12), 14, ACCENT_DARK))
	t.set_stylebox("pressed", "Button", _box(ACCENT.darkened(0.12), 14, ACCENT_DARK))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), 14, Color(1, 1, 1, 0.6)))
	t.set_stylebox("disabled", "Button", _box(Color("6f7f80"), 14, Color("55615f")))
	t.set_stylebox("panel", "PanelContainer", _box(PANEL, 18, PANEL_LIGHT, 3))
	t.set_stylebox("panel", "Panel", _box(PANEL, 18, PANEL_LIGHT, 3))
	t.set_stylebox("background", "ProgressBar", _box(Color("0a2029"), 8, Color("0a2029"), 0, 2))
	t.set_stylebox("fill", "ProgressBar", _box(GOOD, 8, GOOD, 0, 2))
	t.set_color("font_color", "ProgressBar", TEXT)
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", TEXT)
	t.set_color("font_pressed_color", "CheckButton", TEXT)
	t.set_color("font_hover_pressed_color", "CheckButton", TEXT)
	t.set_color("font_focus_color", "CheckButton", TEXT)
	t.set_stylebox("normal", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("hover", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("pressed", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("hover_pressed", "CheckButton", StyleBoxEmpty.new())
	_theme = t
	return t


static func _box(color: Color, radius: int, border: Color, border_w: int = 2, margin: int = 12) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.border_color = border
	b.set_border_width_all(border_w)
	b.content_margin_left = margin + 4
	b.content_margin_right = margin + 4
	b.content_margin_top = margin * 0.6
	b.content_margin_bottom = margin * 0.6
	return b


static func label(text: String, size: int = 20, color: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, callback: Callable, min_height: int = 52) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_height)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		callback.call())
	return b


static func secondary(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", _box(PANEL_LIGHT, 14, Color("2d6b7f"), 2, 6))
	b.add_theme_stylebox_override("hover", _box(PANEL_LIGHT.lightened(0.1), 14, Color("2d6b7f"), 2, 6))
	b.add_theme_stylebox_override("pressed", _box(PANEL_LIGHT.darkened(0.1), 14, Color("2d6b7f"), 2, 6))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, TEXT)
	return b


static func panel_box(color: Color = PANEL, radius: int = 18) -> StyleBoxFlat:
	return _box(color, radius, PANEL_LIGHT, 3, 16)


## Full-screen dimmed overlay with a centred panel; returns [overlay, content VBox].
static func modal(parent: Control, title: String, width: float = 480.0) -> Array:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.55)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", panel_box())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	if title != "":
		var t := label(title, 28, ACCENT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(t)
	return [overlay, box]


static func speaker_color(speaker: String) -> Color:
	return SPEAKER_COLORS.get(speaker, MUTED)
