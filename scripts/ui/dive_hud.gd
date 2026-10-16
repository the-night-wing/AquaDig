extends CanvasLayer
## In-dive HUD: oxygen, cargo, depth, shells, toasts, radio chatter,
## dock + pause buttons, touch arrows and the pause menu.

signal dock_pressed
signal pause_toggled(paused: bool)
signal rescue_requested
signal sonar_pressed
signal lift_pressed
signal item_pressed(key: String)

var root: Control
var _oxygen_bar: ProgressBar
var _oxygen_label: Label
var _cargo_label: Label
var _depth_label: Label
var _shells_label: Label
var _toast: Label
var _radio_panel: PanelContainer
var _radio_speaker: Label
var _radio_text: Label
var _dock_button: Button
var _sonar_button: Button
var _lift_button: Button
var _item_buttons: Dictionary = {}
const ITEM_LABELS := {"bomb": "BOMB", "beacon": "BEACON", "air": "AIR"}
var _can_lift := false
var _pause_menu: Control
var _radio_time := 0.0
var _fill_style: StyleBoxFlat
var _t := 0.0
var _underwater := false
var _notices: Array = []
var _notice_showing := false
const NOTICE_SPEAKERS := ["Objective complete", "Objective", "Achievement unlocked", "Harbor Board", "Tip"]


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.theme()
	add_child(root)

	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UiKit.panel_box(Color(0.06, 0.18, 0.24, 0.85), 16))
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 10
	top.offset_right = -10
	top.offset_top = 10
	root.add_child(top)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	top.add_child(col)

	var row1 := HBoxContainer.new()
	col.add_child(row1)
	var o2 := UiKit.label("O2", 20, UiKit.ACCENT)
	row1.add_child(o2)
	_oxygen_bar = ProgressBar.new()
	_oxygen_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_oxygen_bar.custom_minimum_size = Vector2(0, 26)
	_oxygen_bar.show_percentage = false
	_fill_style = UiKit._box(UiKit.GOOD, 8, UiKit.GOOD, 0, 2)
	_oxygen_bar.add_theme_stylebox_override("fill", _fill_style)
	row1.add_child(_oxygen_bar)
	_oxygen_label = UiKit.label("100s", 18)
	_oxygen_label.custom_minimum_size = Vector2(58, 0)
	_oxygen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row1.add_child(_oxygen_label)
	var pause := UiKit.secondary(UiKit.button("II", func() -> void: set_paused(true), 40))
	pause.custom_minimum_size = Vector2(48, 40)
	row1.add_child(pause)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 18)
	col.add_child(row2)
	_depth_label = UiKit.label("Depth 0 m", 18, UiKit.TEXT)
	_cargo_label = UiKit.label("Cargo 0/10", 18, UiKit.TEXT)
	_shells_label = UiKit.label("0 shells", 18, UiKit.ACCENT)
	for l: Label in [_depth_label, _cargo_label, _shells_label]:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(l)

	_toast = UiKit.label("", 18, UiKit.TEXT, true)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = 112
	_toast.offset_left = 24
	_toast.offset_right = -24
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_toast.add_theme_constant_override("outline_size", 6)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast)

	_radio_panel = PanelContainer.new()
	_radio_panel.add_theme_stylebox_override("panel", UiKit.panel_box(Color(0.12, 0.08, 0.2, 0.88), 14))
	_radio_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_radio_panel.offset_left = 12
	_radio_panel.offset_right = -12
	_radio_panel.offset_bottom = -296
	_radio_panel.offset_top = -390
	_radio_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radio_panel.visible = false
	root.add_child(_radio_panel)
	var rbox := VBoxContainer.new()
	_radio_panel.add_child(rbox)
	_radio_speaker = UiKit.label("", 16, UiKit.ACCENT)
	_radio_text = UiKit.label("", 17, UiKit.TEXT, true)
	rbox.add_child(_radio_speaker)
	rbox.add_child(_radio_text)

	_dock_button = UiKit.button("Dock & sell", func() -> void: dock_pressed.emit(), 64)
	_dock_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dock_button.offset_left = -110
	_dock_button.offset_right = 110
	_dock_button.offset_top = -150
	_dock_button.offset_bottom = -82
	root.add_child(_dock_button)

	_sonar_button = UiKit.secondary(UiKit.button("PING", func() -> void: sonar_pressed.emit(), 56))
	_sonar_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sonar_button.offset_left = -240
	_sonar_button.offset_right = -136
	_sonar_button.offset_top = -210
	_sonar_button.offset_bottom = -150
	_sonar_button.add_theme_color_override("font_color", Color("8ff0dc"))
	_sonar_button.visible = false
	root.add_child(_sonar_button)

	_lift_button = UiKit.secondary(UiKit.button("LIFT", func() -> void: lift_pressed.emit(), 56))
	_lift_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lift_button.offset_left = -240
	_lift_button.offset_right = -136
	_lift_button.offset_top = -276
	_lift_button.offset_bottom = -216
	_lift_button.add_theme_color_override("font_color", Color("ffd34d"))
	_lift_button.visible = false
	root.add_child(_lift_button)

	# Supplies bar above the left/right arrows.
	var ix := 22
	for key: String in ["bomb", "beacon", "air"]:
		var k := key
		var ib := UiKit.secondary(UiKit.button(ITEM_LABELS[key], func() -> void: item_pressed.emit(k), 48))
		ib.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		ib.offset_left = ix
		ib.offset_right = ix + 82
		ib.offset_top = -196
		ib.offset_bottom = -148
		ib.add_theme_font_size_override("font_size", 14)
		ib.visible = false
		root.add_child(ib)
		_item_buttons[key] = ib
		ix += 88

	var pad := preload("res://scripts/ui/touch_pad.gd").new()
	add_child(pad)


func refresh(sim: DiveSim, delta: float) -> void:
	_t += delta
	_underwater = not sim.at_surface()
	var p := sim.progress
	_oxygen_bar.max_value = p.oxygen_max()
	_oxygen_bar.value = sim.oxygen
	_oxygen_label.text = "%ds" % ceili(sim.oxygen)
	var ratio := sim.oxygen_ratio()
	var col := UiKit.GOOD
	if ratio < 0.15:
		col = UiKit.WARN.lerp(Color("ffb199"), 0.5 + 0.5 * sin(_t * 6.0))
	elif ratio < 0.3:
		col = UiKit.WARN
	elif ratio < 0.55:
		col = UiKit.ACCENT
	_fill_style.bg_color = col
	_depth_label.text = "Depth %d m%s" % [sim.depth(), "  HOT!" if sim.is_hot() else ""]
	_depth_label.add_theme_color_override("font_color", UiKit.WARN if sim.is_hot() else UiKit.TEXT)
	_cargo_label.text = "Cargo %d/%d" % [sim.cargo.size(), p.cargo_max()]
	_cargo_label.add_theme_color_override("font_color", UiKit.WARN if sim.cargo.size() >= p.cargo_max() else UiKit.TEXT)
	_shells_label.text = "%d shells" % p.shells
	_toast.text = sim.message if sim.message_time > 0.0 else ""
	_toast.modulate.a = clampf(sim.message_time * 2.0, 0.0, 1.0)
	_dock_button.visible = sim.at_surface() and sim.result == DiveSim.Result.NONE and _pause_menu == null
	_sonar_button.visible = p.gadgets.get("sonar", false) and not sim.at_surface() and _pause_menu == null and sim.result == DiveSim.Result.NONE
	_sonar_button.text = "PING" if sim.sonar_cooldown <= 0.0 else "%d" % ceili(sim.sonar_cooldown)
	_sonar_button.disabled = sim.sonar_cooldown > 0.0
	_can_lift = sim.can_lift()
	_lift_button.visible = _can_lift and _pause_menu == null and sim.depth() >= 20
	_dock_button.text = "Dock & sell (%d)" % sim.cargo_value() if not sim.cargo.is_empty() else "Dock at home"
	if sim.at_beacon() and sim.result == DiveSim.Result.NONE and _pause_menu == null:
		_dock_button.visible = true
		_dock_button.text = "Ride cable home"
	for key: String in _item_buttons:
		var n := int(p.items.get(key, 0))
		var ib: Button = _item_buttons[key]
		ib.visible = n > 0 and not sim.at_surface() and _pause_menu == null and sim.result == DiveSim.Result.NONE
		ib.text = "%s %d" % [ITEM_LABELS[key], n]
	if _radio_time > 0.0:
		_radio_time -= delta
		_radio_panel.modulate.a = clampf(_radio_time, 0.0, 1.0)
		if _radio_time <= 0.0:
			_radio_panel.visible = false
	if not _notices.is_empty() and _radio_time < 0.6:
		_display(_notices.pop_front(), 3.8)


## Radio chatter replaces whatever is showing; progress notices queue up
## (objectives, achievements, board tasks) so none are missed.
func show_radio(line: Dictionary, queue: bool = false) -> void:
	if queue and _radio_time > 0.6 and _notice_showing:
		_notices.append(line)
		return
	_display(line, 3.8 if queue else 6.5)


func _display(line: Dictionary, seconds: float) -> void:
	var speaker: String = line.get("speaker", "Radio")
	_notice_showing = speaker in NOTICE_SPEAKERS or speaker.begins_with("Objective")
	_radio_speaker.text = speaker.to_upper() if _notice_showing else "RADIO  ·  " + speaker
	var col := UiKit.speaker_color(speaker)
	if _notice_showing:
		col = UiKit.ACCENT if speaker == "Achievement unlocked" else UiKit.GOOD
	_radio_speaker.add_theme_color_override("font_color", col)
	_radio_text.text = line.get("text", "")
	_radio_panel.visible = true
	_radio_time = seconds
	if speaker == "Achievement unlocked":
		Sfx.play("treasure", 1.3)


func set_paused(on: bool) -> void:
	if on and _pause_menu == null:
		var m := UiKit.modal(root, "Paused", 400)
		_pause_menu = m[0]
		var box: VBoxContainer = m[1]
		box.add_child(UiKit.label("The ocean waits. Oxygen does too — it's paused.", 17, UiKit.MUTED, true))
		box.add_child(UiKit.button("Resume", func() -> void: set_paused(false)))
		var sfx := CheckButton.new()
		sfx.text = "Sound effects"
		sfx.button_pressed = Game.progress.prefs.sfx
		sfx.toggled.connect(func(v: bool) -> void: Game.progress.prefs.sfx = v)
		box.add_child(sfx)
		var shake := CheckButton.new()
		shake.text = "Reduce screen shake"
		shake.button_pressed = Game.progress.prefs.reduced_shake
		shake.toggled.connect(func(v: bool) -> void: Game.progress.prefs.reduced_shake = v)
		box.add_child(shake)
		if _can_lift:
			box.add_child(UiKit.button("Inflate the lift bag (keep cargo)", func() -> void:
				set_paused(false)
				lift_pressed.emit()))
		if _underwater:
			box.add_child(UiKit.secondary(UiKit.button("Call the rescue buoy (lose cargo)", func() -> void:
				set_paused(false)
				rescue_requested.emit())))
		pause_toggled.emit(true)
	elif not on and _pause_menu != null:
		_pause_menu.queue_free()
		_pause_menu = null
		pause_toggled.emit(false)


func is_paused() -> bool:
	return _pause_menu != null
