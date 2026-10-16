extends Node2D
## Dive screen controller: runs DiveSim at a fixed step, routes input, and turns
## simulation events into particles, sound, shake, radio chatter and transitions.

signal finished

const TS := 40.0
const STEP := 1.0 / 60.0
const MOVE_ACTIONS := {"move_left": "left", "move_right": "right", "move_up": "up", "move_down": "down"}

var sim: DiveSim
var hud: CanvasLayer
var _backdrop: Node2D
var _terrain: Node2D
var _actors: Node2D
var _sub: Node2D
var _camera: Camera2D
var _tint: CanvasModulate
var _accum := 0.0
var _held: Array[String] = []
var _paused := false
var _shake := 0.0
var _radio_timer := 30.0
var _last_radio := ""
var _drill_tick := 0.0
var _ending := false
var _depth_reported := 0
var _heart := 0.0
var _dark: ColorRect
var _glow: Node2D


func _ready() -> void:
	var resumed: bool = Game.progress.dive is Dictionary
	sim = Game.start_dive(Game.next_dive_beacon)
	Game.next_dive_beacon = Vector2i(-1, -1)

	_tint = CanvasModulate.new()
	add_child(_tint)
	_backdrop = preload("res://scripts/dive/backdrop.gd").new()
	add_child(_backdrop)
	_terrain = preload("res://scripts/dive/terrain_view.gd").new()
	_terrain.setup(Game.world)
	add_child(_terrain)
	_actors = preload("res://scripts/dive/actors_view.gd").new()
	_actors.sim = sim
	add_child(_actors)
	_sub = preload("res://scripts/dive/sub_view.gd").new()
	_sub.position = _tile_center(sim.pos)
	_sub.drill_level = Game.progress.levels.drill
	add_child(_sub)

	_camera = Camera2D.new()
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	_camera.zoom = Vector2(1.2, 1.2)
	_camera.limit_left = 0
	_camera.limit_right = int(WorldModel.WIDTH * TS)
	_camera.limit_top = int(-8 * TS)
	_camera.limit_bottom = int(WorldModel.HEIGHT * TS)
	add_child(_camera)
	_camera.position = _camera_target()
	_camera.reset_smoothing()

	var dark_layer := CanvasLayer.new()
	dark_layer.layer = 5
	add_child(dark_layer)
	_dark = ColorRect.new()
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/dive/darkness.gdshader")
	_dark.material = mat
	dark_layer.add_child(_dark)
	var glow_layer := CanvasLayer.new()
	glow_layer.layer = 6
	glow_layer.follow_viewport_enabled = true
	add_child(glow_layer)
	_glow = preload("res://scripts/dive/glow_view.gd").new()
	_glow.sim = sim
	glow_layer.add_child(_glow)

	hud = preload("res://scripts/ui/dive_hud.gd").new()
	add_child(hud)
	hud.dock_pressed.connect(_dock)
	hud.sonar_pressed.connect(_ping)
	hud.lift_pressed.connect(func() -> void: sim.lift())
	hud.item_pressed.connect(_use_item)
	hud.pause_toggled.connect(func(on: bool) -> void:
		_paused = on
		if on:
			Game.save_game())
	hud.rescue_requested.connect(func() -> void:
		sim.oxygen = 0.0
		sim.result = DiveSim.Result.RESCUED
		sim.events.append({"type": "rescue"}))

	if resumed:
		sim.say("Welcome back! Your dive was saved right where you left it.", 4.0)
		hud.set_paused(true)
	elif Game.progress.stats.dives == 0:
		sim.say("Hold DOWN to drill. Copper glints just beneath the sand.", 5.0)
	else:
		sim.say("A little courage. A lot of ocean.", 3.0)
	_radio_timer = Game.rng.randf_range(18.0, 30.0)
	Sfx.music("deep")
	var next_obj := Objectives.active(Game.progress, 1)
	if not resumed and not next_obj.is_empty() and Game.progress.stats.dives > 0:
		hud.show_radio({"speaker": "Objective", "text": "%s — %s" % [next_obj[0].title, next_obj[0].desc]})


func _notification(what: int) -> void:
	var interrupt := what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED
	# On phones losing focus means a call or the home button; on desktop it's just alt-tab.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile"):
		interrupt = true
	if interrupt and hud != null and not _ending:
		hud.set_paused(true)


func _input(event: InputEvent) -> void:
	for action: String in MOVE_ACTIONS:
		if event.is_action_pressed(action):
			_held.erase(action)
			_held.append(action)
		elif event.is_action_released(action):
			_held.erase(action)


func _direction() -> String:
	for i in range(_held.size() - 1, -1, -1):
		if Input.is_action_pressed(_held[i]):
			return MOVE_ACTIONS[_held[i]]
	for action: String in MOVE_ACTIONS:
		if Input.is_action_pressed(action):
			return MOVE_ACTIONS[action]
	return ""


func _process(delta: float) -> void:
	# Polled (not _input) so touch buttons and injected actions behave the same as keys.
	if Input.is_action_just_pressed("pause") and not _ending:
		hud.set_paused(not hud.is_paused())
	elif Input.is_action_just_pressed("bomb") and not _paused:
		_use_item("bomb")
	elif Input.is_action_just_pressed("beacon") and not _paused:
		_use_item("beacon")
	elif Input.is_action_just_pressed("air") and not _paused:
		_use_item("air")
	elif Input.is_action_just_pressed("lift") and not _paused:
		sim.lift()
	elif Input.is_action_just_pressed("sonar") and not _paused:
		_ping()
	elif Input.is_action_just_pressed("dock") and not _paused and (sim.at_surface() or sim.at_beacon()):
		_dock()
	if not _paused and not _ending:
		_accum += minf(delta, 0.25)
		var dir := _direction()
		while _accum >= STEP:
			_accum -= STEP
			sim.update(STEP, dir)
			if sim.result != DiveSim.Result.NONE:
				break
		_handle_events()
		_update_radio(delta)
		_update_tutorial()
	if not _ending:
		_sub.position = _sub.position.move_toward(_tile_center(sim.pos), TS / 0.12 * delta)
	_sub.facing = sim.facing
	_sub.drilling = sim.drilling and not _paused
	_sub.at_surface = sim.at_surface()
	_drill_tick -= delta
	_heart -= delta
	if not _paused and not _ending and not sim.at_surface() and sim.oxygen_ratio() < 0.15 and _heart <= 0.0:
		_heart = 0.85
		Sfx.play("heart")
	if sim.drilling and not _paused and _drill_tick <= 0.0:
		_drill_tick = 0.11
		Sfx.play("drill", randf_range(0.9, 1.1))

	_camera.position = _camera_target()
	var vs := get_viewport_rect().size / _camera.zoom
	var view := Rect2(_camera.get_screen_center_position() - vs * 0.5, vs)
	_terrain.update_window(view)
	_backdrop.update_window(view)
	_actors.view_rect = view
	_shake = maxf(0.0, _shake - delta * 2.5)
	var amp := _shake * (3.0 if Game.progress.prefs.reduced_shake else 10.0)
	_camera.offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	var depth_t := clampf(float(sim.pos.y - WorldModel.SEABED) / 100.0, 0.0, 1.0)
	var biome_tint: Color = WorldModel.biome_at(int(_sub.position.y / TS)).get("tint", Color.WHITE)
	_tint.color = Color(1, 1, 1).lerp(Color(0.62, 0.68, 0.85), depth_t) * biome_tint
	_update_darkness(view)
	hud.refresh(sim, delta)


## Grotto darkness: fades in below GROTTO_ROW; the sub's headlight cuts a hole,
## and a sonar ping briefly lifts it.
func _update_darkness(view: Rect2) -> void:
	var row := _sub.position.y / TS
	var dark := clampf((row - WorldModel.GROTTO_ROW) / 6.0, 0.0, 1.0) * 0.86
	var mat := _dark.material as ShaderMaterial
	var screen := get_viewport().get_canvas_transform() * _sub.position
	mat.set_shader_parameter("rect_size", _dark.size)
	mat.set_shader_parameter("light_pos", screen)
	mat.set_shader_parameter("radius", TS * (3.4 + minf(1.6, float(Game.progress.levels.get("hull", 1)) * 0.0 + float(Game.progress.levels.oxygen) * 0.1)) * _camera.zoom.x)
	mat.set_shader_parameter("strength", dark)
	mat.set_shader_parameter("flash", clampf(sim.sonar_time / DiveSim.SONAR_TIME, 0.0, 1.0) * 0.55)
	_dark.visible = dark > 0.01
	_glow.view_rect = view
	_glow.darkness = dark


func _ping() -> void:
	if sim.ping():
		_glow.ping_at(_sub.position)
		Sfx.play("radio", 0.6)
	elif not Game.progress.gadgets.get("sonar", false):
		sim.say("No sonar yet. Old Brine sells one in the Workshop.", 2.5)


func _camera_target() -> Vector2:
	var target := _sub.position if _sub != null else _tile_center(sim.pos)
	# Look ahead downward so the player sees what's below (and less sky at the dock).
	target.y += TS * (2.5 if not sim.at_surface() else 4.0)
	return target


func _tile_center(p: Vector2i) -> Vector2:
	return Vector2(p) * TS + Vector2(TS, TS) * 0.5


func _handle_events() -> void:
	var done: Array = []
	var events := sim.events.duplicate()
	sim.events.clear()
	for e: Dictionary in events:
		match e.type:
			"biome_arrival":
				Game.queue_story("deep_arrivals/" + str(e.key), "A new chapter")
				done.append_array(Game.game_event("biome_arrival", {"key": e.key}))
			"landmark":
				Sfx.play("curio")
				done.append_array(Game.game_event("landmark", {"key": e.key}))
			"break":
				var at := Vector2(e.x, e.y) * TS + Vector2(TS, TS) * 0.5
				_burst(at, int(e.mat))
				done.append_array(Game.game_event("tile_broken", {"mat": int(e.mat)}))
				var item: Dictionary = e.item
				if not item.is_empty():
					var label := "+%d" % int(item.value) if int(item.get("value", 0)) > 0 else "+1 scrap"
					if item.kind == "curio":
						label = str(item.get("name", "?"))
					_float_text(at, label, Color("ffd34d") if item.kind == "gold" else Color("fff3d6"))
				if item.is_empty():
					Sfx.play("break_soft" if e.mat in [WorldModel.Mat.SAND, WorldModel.Mat.WRECK] else "break_hard", randf_range(0.9, 1.1))
				elif item.kind == "curio":
					Sfx.play("curio")
				elif item.kind == "scrap":
					Sfx.play("break_hard", 1.4)
				else:
					Sfx.play("pickup", 1.0 if item.kind == "copper" else 1.25)
					done.append_array(Game.game_event("crystal" if item.kind == "crystal" else "ore"))
			"blocked":
				Sfx.play("bump")
			"crab_hit", "creature_hit":
				_sub.hit()
				_shake = 1.0
				Sfx.play("hit")
			"eel_zap":
				_shake = 1.2
			"puffer_inflate":
				Sfx.play("warn", 1.6)
				done.append_array(Game.game_event("puffer_inflate"))
			"eel_passed":
				done.append_array(Game.game_event("eel_passed"))
			"sonar":
				done.append_array(Game.game_event("sonar_ping"))
			"wreck_found":
				Sfx.play("curio", 0.8)
				Game.on_wreck_found()
				done.append_array(Game.game_event("wreck_found"))
			"valve":
				_shake = 1.4
				Sfx.play("hit", 0.5)
				if int(e.count) == 1:
					Game.queue_story("valve", "Something Down There")
				done.append_array(Game.game_event("valve", {"count": int(e.count), "total": int(e.count)}))
			"door_open":
				_shake = 2.0
				Sfx.play("rescue", 0.6)
			"heart":
				Sfx.play("treasure", 0.7)
				_shake = 0.8
				Game.on_heart_found()
				done.append_array(Game.game_event("heart"))
			"bell":
				Sfx.play("treasure", 0.9)
				_shake = 0.3
				Game.on_bell_found()
			"treasure":
				Sfx.play("treasure")
				_shake = 0.4
				Game.on_treasure_found()
				done.append_array(Game.game_event("treasure", {"no_damage": e.no_damage}))
			"dive_started":
				Sfx.play("splash")
				done.append_array(Game.on_dive_started())
			"surfaced":
				Sfx.play("splash", 1.2)
			"low_oxygen":
				Sfx.play("warn")
			"depth_record":
				sim.say("New personal record: %d m! Pip will want to hear about this." % int(e.depth), 3.0)
			"cable":
				_start_rescue(true, "Hooked onto the beacon cable. Far above, Old Brine starts cranking. And complaining.")
			"bomb_drop":
				Sfx.play("click", 0.6)
				sim.say("Fuse lit! Swim at least two tiles away!", 2.0)
			"bomb":
				_explode(Vector2(int(e.x), int(e.y)) * TS + Vector2(TS, TS) * 0.5)
			"beacon_placed":
				Sfx.play("radio", 0.8)
				done.append_array(Game.game_event("beacon"))
			"air":
				Sfx.play("splash", 1.6)
			"plug":
				Sfx.play("treasure", 0.5)
				_shake = 1.5
				Game.on_plug_found()
				done.append_array(Game.game_event("plug"))
			"lift":
				_start_rescue(true)
			"rescue":
				_start_rescue()
	if sim.max_depth > _depth_reported:
		_depth_reported = sim.max_depth
		done.append_array(Game.game_event("depth", {"depth": sim.max_depth}))
		if sim.max_depth >= WorldModel.depth_m(WorldModel.GROTTO_ROW):
			Game.queue_story("grotto", "The Lantern Grotto")
	for n: Dictionary in done:
		hud.show_radio(n, true)
	if not done.is_empty():
		Sfx.play("buy", 1.2)


func _update_radio(delta: float) -> void:
	if sim.at_surface() or sim.message_time > 1.0:
		return
	_radio_timer -= delta
	if _radio_timer <= 0.0:
		_radio_timer = Game.rng.randf_range(35.0, 65.0)
		var line := Humor.radio_line(Game.progress, Game.rng, _last_radio)
		if not line.is_empty():
			_last_radio = line.get("text", "")
			hud.show_radio(line)
			Sfx.play("radio")


func _burst(at: Vector2, mat: int) -> void:
	var colors := {
		WorldModel.Mat.SAND: Color("d6b986"), WorldModel.Mat.ROCK: Color("7d9692"),
		WorldModel.Mat.COPPER: Color("e07a3a"), WorldModel.Mat.GOLD: Color("ffd34d"),
		WorldModel.Mat.CURIO: Color("7fe0b0"),
	}
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.amount = 16
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.spread = 180.0
	p.direction = Vector2(0, -1)
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 150.0
	p.gravity = Vector2(0, 220)
	p.damping_min = 40.0
	p.damping_max = 80.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = colors.get(mat, Color.WHITE)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Rising, fading label for pickups ("+18", "Rubber duck").
func _float_text(at: Vector2, text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 5)
	l.position = at + Vector2(-20, -30)
	l.z_index = 40
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 46.0, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 1.0).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)


func _dock() -> void:
	if not _ending and sim.at_beacon():
		sim.ride_cable()
		return
	if _ending or not sim.at_surface() or sim.result != DiveSim.Result.NONE:
		return
	_ending = true
	Sfx.play("buy" if not sim.cargo.is_empty() else "click")
	hud.set_paused(false)
	Game.finish_dive(sim)
	finished.emit()


func _start_rescue(lifted: bool = false, text: String = "") -> void:
	if _ending:
		return
	_ending = true
	hud.set_paused(false)
	Sfx.play("splash" if lifted else "rescue")
	if text == "":
		text = "Lift bag inflated! Going up, cargo and all. Whee." if lifted else "Rescue buoy deployed! Hold on to your whiskers..."
	sim.say(text, 3.0)
	_sub.rescued = true
	_sub.lift_bag = lifted
	var tw := create_tween()
	tw.tween_interval(0.6)
	var rise := clampf(float(sim.pos.y) / 60.0, 2.2, 6.0)
	tw.tween_property(_sub, "position", _tile_center(WorldModel.START), rise).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.4)
	tw.tween_callback(func() -> void:
		Game.finish_dive(sim)
		finished.emit())


## One-time onboarding tips, triggered by what the player is actually doing.
func _update_tutorial() -> void:
	var p := Game.progress
	if int(p.stats.safe_returns) >= 3:
		return
	var tip := ""
	var flag := ""
	if not sim.cargo.is_empty() and not p.has_flag("tut_cargo"):
		flag = "tut_cargo"
		tip = "Ore goes into your cargo hold. You can drill LEFT and RIGHT too, just never up."
	elif not sim.at_surface() and sim.oxygen_ratio() < 0.6 and not p.has_flag("tut_air"):
		flag = "tut_air"
		tip = "Keep an eye on the O2 bar. To get home, swim UP through the tunnel you dug."
	elif sim.at_surface() and sim.left_surface and not sim.cargo.is_empty() and not p.has_flag("tut_dock"):
		flag = "tut_dock"
		tip = "Made it! Press DOCK (or E) to sell your haul and see the family."
	if flag != "":
		p.set_flag(flag)
		hud.show_radio({"speaker": "Tip", "text": tip}, true)


func _use_item(key: String) -> void:
	if _paused or _ending:
		return
	match key:
		"bomb":
			sim.drop_bomb()
		"beacon":
			if not sim.place_beacon() and sim.depth() < 20 and Game.progress.items.get("beacon", 0) > 0:
				sim.say("Too shallow for a beacon. The dock is right there.", 2.0)
		"air":
			sim.use_air()


func _explode(at: Vector2) -> void:
	_shake = 1.6
	Sfx.play("hit", 0.4)
	Sfx.play("break_hard", 0.6)
	for k in 3:
		var p := CPUParticles2D.new()
		p.position = at
		p.one_shot = true
		p.amount = 28
		p.lifetime = 0.8
		p.explosiveness = 1.0
		p.spread = 180.0
		p.initial_velocity_min = 80.0
		p.initial_velocity_max = 260.0
		p.damping_min = 60.0
		p.damping_max = 120.0
		p.scale_amount_min = 4.0
		p.scale_amount_max = 9.0
		p.color = [Color("ffef8a"), Color("ff8a3d"), Color("7d7d85")][k]
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)
	var flash := Polygon2D.new()
	flash.polygon = Paint.ellipse_points(Vector2.ZERO, Vector2(TS * 1.8, TS * 1.8))
	flash.color = Color(1, 0.9, 0.6, 0.7)
	flash.position = at
	flash.z_index = 30
	add_child(flash)
	var tw := flash.create_tween()
	tw.tween_property(flash, "scale", Vector2(1.6, 1.6), 0.25)
	tw.parallel().tween_property(flash, "modulate:a", 0.0, 0.3)
	tw.tween_callback(flash.queue_free)
