extends Control
## Family home / harbor hub: the visible home, the current goal, menus for
## goals, workshop upgrades, fishing net, scrapbook, talk and settings, and the
## dialogue player for queued homecoming scenes.

signal dive_requested

var _painter: Control
var _shells_label: Label
var _goal_label: Label
var _goal_bar: ProgressBar
var _hint_label: Label
var _modal: Control
var _dialogue: Control
var _dlg_title: Label
var _dlg_speaker: Label
var _dlg_text: Label
var _scene_lines: Array = []
var _line_index := 0
var _net_button: Button
var _board_button: Button
var _talk_index := -1
var _calendar_month_offset := 0
const FAMILY_CALENDAR := preload("res://scripts/core/family_calendar.gd")


func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	var title := UiKit.label("Shellhaven", 26, UiKit.ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_shells_label = UiKit.label("0 shells", 24, UiKit.TEXT)
	top.add_child(_shells_label)

	var goal_row := VBoxContainer.new()
	goal_row.add_theme_constant_override("separation", 2)
	col.add_child(goal_row)
	_goal_label = UiKit.label("", 17, UiKit.MUTED)
	goal_row.add_child(_goal_label)
	_goal_bar = ProgressBar.new()
	_goal_bar.custom_minimum_size = Vector2(0, 14)
	_goal_bar.show_percentage = false
	goal_row.add_child(_goal_bar)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.panel_box(Color("2a1c17"), 16))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(frame)
	_painter = preload("res://scripts/home/home_painter.gd").new()
	_painter.progress = Game.progress
	_painter.custom_minimum_size = Vector2(0, 300)
	_painter.mouse_filter = Control.MOUSE_FILTER_STOP
	_painter.character_tapped.connect(_talk_to)
	_painter.calendar_tapped.connect(_open_calendar)
	frame.add_child(_painter)

	_hint_label = UiKit.label("", 18, UiKit.TEXT, true)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_hint_label)

	var dive := UiKit.button("Dive!", _on_dive, 68)
	dive.add_theme_font_size_override("font_size", 28)
	col.add_child(dive)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	var buttons := [
		["Family", _open_goals], ["Store", _open_store], ["Harbor", _open_net], ["Board", _open_board],
		["Scrapbook", _open_scrapbook], ["Trophies", _open_trophies], ["Calendar", _open_calendar], ["Settings", _open_settings],
	]
	for b: Array in buttons:
		var btn := UiKit.secondary(UiKit.button(b[0], b[1], 52))
		btn.add_theme_font_size_override("font_size", 17)
		btn.clip_text = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(btn)
		if b[0] == "Board":
			_board_button = btn
		if b[0] == "Harbor":
			_net_button = btn

	_build_dialogue()
	Game.refresh_dailies()
	Sfx.music("harbor")
	Game.changed.connect(_refresh)
	_refresh()
	_play_next_scene()


func _process(_delta: float) -> void:
	# Keep the net counter live while the home screen is open.
	if Engine.get_process_frames() % 60 == 0:
		Game.progress.net_advance(Game.time.now_utc())
		_refresh_net_button()


func _refresh() -> void:
	var p := Game.progress
	_shells_label.text = "%d shells" % p.shells + ("  ·  %d scrap" % p.scrap if p.scrap > 0 or p.goal_state("roof") in ["active", "ready"] else "")
	var g := p.current_goal()
	if g.is_empty():
		_goal_label.text = "Every family goal complete. The Teakettle hums happily."
		_goal_bar.max_value = 1.0
		_goal_bar.value = 1.0
	else:
		var state := p.goal_state(g.id)
		_goal_label.text = "%s — %s: %d / %d shells%s" % [g.chapter, g.title, mini(p.shells, int(g.cost)), int(g.cost), "  (READY!)" if state == "ready" else ""]
		_goal_bar.max_value = float(g.cost)
		_goal_bar.value = minf(p.shells, float(g.cost))
	_hint_label.text = _what_next()
	_refresh_net_button()
	_painter.queue_redraw()


func _refresh_net_button() -> void:
	var p := Game.progress
	_net_button.text = "Harbor (%d)" % p.idle_total_stored() if p.idle_total_stored() > 0 else "Harbor"
	_net_button.modulate.a = 1.0 if p.net.unlocked else 0.6
	var claimable := 0
	for t: Dictionary in p.dailies.get("tasks", []):
		var d := Dailies.def(t.id)
		if not t.claimed and int(t.progress) >= int(d.get("target", 1)):
			claimable += 1
	_board_button.text = "Board (%d)" % claimable if claimable > 0 else "Board"


func _what_next() -> String:
	var p := Game.progress
	if int(p.stats.dives) == 0:
		return "Take the Teakettle out for its first dive. Hold DOWN to drill!"
	var g := p.current_goal()
	if not g.is_empty() and p.goal_state(g.id) == "ready":
		return "You can afford \"%s\"! Open Family to give it to the family." % g.title
	if not g.is_empty() and p.shells >= int(g.cost) and not p.goal_requirements_met(g):
		return "Enough shells for \"%s\", but it also needs: %s." % [g.title, _requirement_text(g)]
	if p.net.unlocked and int(p.net.stored) >= p.net_capacity():
		return "The fishing net is full. Collect it before the fish unionize."
	for key: String in ["drill", "oxygen", "cargo"]:
		if p.can_buy_upgrade(key):
			return "Old Brine can upgrade your %s in the Store." % key
	if not p.treasures.has(DiveSim.TREASURE_ID) and int(p.stats.deepest_m) >= 30:
		return "Rumor says a crab guards something shiny around 38 m, to the east."
	if g.is_empty():
		return "Dive for fun. Find odd things. Bring home stories."
	return "Dive for shells. Next goal: %s. (Tap the family to chat, or the wall calendar to plan.)" % g.title


func _requirement_text(g: Dictionary) -> String:
	var req: Dictionary = g.get("requires", {})
	var parts: PackedStringArray = []
	if req.has("depth_m"):
		parts.append("Reach %d m (%d m explored)" % [int(req.depth_m), int(Game.progress.stats.deepest_m)])
	if req.has("flag"):
		parts.append("Find the bath plug" + (" (found)" if Game.progress.has_flag(req.flag) else ""))
	if req.has("discoveries"):
		parts.append("%d/%d discoveries" % [mini(Game.progress.discoveries.size(), int(req.discoveries)), int(req.discoveries)])
	if req.has("scrap"):
		parts.append("%d/%d scrap metal (old shipping lanes, ~74 m)" % [mini(Game.progress.scrap, int(req.scrap)), int(req.scrap)])
	if req.has("artifact"):
		parts.append("Grandpa's brass compass" + (" (found)" if Game.progress.artifacts.has(req.artifact) else " (somewhere near the crab...)"))
	return ", ".join(parts)


# --- Dialogue ---------------------------------------------------------------

func _build_dialogue() -> void:
	_dialogue = Control.new()
	_dialogue.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialogue.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialogue.visible = false
	add_child(_dialogue)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel_box(Color(0.07, 0.2, 0.26, 0.97), 18))
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 14
	panel.offset_right = -14
	panel.offset_top = -300
	panel.offset_bottom = -16
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_dlg_title = UiKit.label("", 16, UiKit.MUTED)
	box.add_child(_dlg_title)
	_dlg_speaker = UiKit.label("", 24, UiKit.ACCENT)
	box.add_child(_dlg_speaker)
	_dlg_text = UiKit.label("", 21, UiKit.TEXT, true)
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_dlg_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var skip := UiKit.secondary(UiKit.button("Skip", _skip_scene, 46))
	skip.custom_minimum_size.x = 100
	row.add_child(skip)
	var next := UiKit.button("Next", _next_line, 46)
	next.custom_minimum_size.x = 120
	row.add_child(next)
	_dialogue.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_next_line())


func _play_next_scene() -> void:
	if Game.home_queue.is_empty():
		_dialogue.visible = false
		_refresh()
		return
	var scene: Dictionary = Game.home_queue.pop_front()
	_scene_lines = scene.get("lines", [])
	_line_index = 0
	_dlg_title.text = scene.get("title", "")
	if _scene_lines.is_empty():
		_play_next_scene()
		return
	_dialogue.visible = true
	_show_line()


func _show_line() -> void:
	var line: Dictionary = _scene_lines[_line_index]
	var speaker: String = line.get("speaker", "")
	_dlg_speaker.text = speaker
	_dlg_speaker.visible = speaker != ""
	_dlg_speaker.add_theme_color_override("font_color", UiKit.speaker_color(speaker))
	_dlg_text.text = line.get("text", "")
	_dlg_text.add_theme_color_override("font_color", UiKit.TEXT if speaker != "" else UiKit.MUTED)
	if speaker in ["Pip", "Luma", "Miso"]:
		_painter.bounce(speaker)
	Sfx.play("click", 1.4)


func _next_line() -> void:
	_line_index += 1
	if _line_index >= _scene_lines.size():
		_play_next_scene()
	else:
		_show_line()


func _skip_scene() -> void:
	_line_index = _scene_lines.size()
	_play_next_scene()


func _talk_to(who: String) -> void:
	var pool: Array = []
	for line: Dictionary in Content.lines("talk"):
		if who == "" or line.get("speaker", "") == who:
			pool.append(line)
	if who == "Miso":
		pool = [{"speaker": "Miso", "text": ["One more dive. Then dinner. Then one more dive.", "I'm not lost. I'm exploring with confidence.", "The drill is round so it hugs the rock. Gently. Violently. Gently.", "Somewhere down there is a sock with my name on it."][Game.rng.randi_range(0, 3)]}]
	if pool.is_empty():
		return
	_talk_index = (_talk_index + 1 + Game.rng.randi_range(0, pool.size() - 1)) % pool.size()
	Game.home_queue.append({"title": "", "lines": [pool[_talk_index]]})
	_play_next_scene()


# --- Modals -----------------------------------------------------------------

func _close_modal() -> void:
	if _modal != null:
		_modal.queue_free()
		_modal = null
	_refresh()


func _open(title: String) -> VBoxContainer:
	_close_modal()
	var m := UiKit.modal(self, title, 500)
	_modal = m[0]
	return m[1]


func _close_row(box: VBoxContainer) -> void:
	box.add_child(UiKit.secondary(UiKit.button("Close", _close_modal, 48)))


func _open_goals() -> void:
	var outer := _open("Family Goals")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 550)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	var p := Game.progress
	for g: Dictionary in Content.goals():
		var state := p.goal_state(g.id)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit.panel_box(UiKit.PANEL_LIGHT if state != "locked" else Color("12313d"), 12))
		box.add_child(card)
		var v := VBoxContainer.new()
		card.add_child(v)
		if state == "locked":
			v.add_child(UiKit.label("%s — ???" % g.chapter, 18, UiKit.MUTED))
			continue
		v.add_child(UiKit.label("%s — %s" % [g.chapter, g.title], 20, UiKit.GOOD if state == "done" else UiKit.ACCENT))
		v.add_child(UiKit.label(g.desc, 16, UiKit.TEXT, true))
		if state == "done":
			v.add_child(UiKit.label("Done! Look around the house.", 16, UiKit.GOOD))
			continue
		var cost_line := "%d / %d shells" % [mini(p.shells, int(g.cost)), int(g.cost)]
		if not g.get("requires", {}).is_empty():
			cost_line += "  ·  " + _requirement_text(g)
		v.add_child(UiKit.label(cost_line, 16, UiKit.MUTED, true))
		var give := UiKit.button("Give to Family (%d)" % int(g.cost), func() -> void:
			if Game.give_to_family(g.id):
				Sfx.play("treasure")
				_close_modal()
				_play_next_scene(), 48)
		give.disabled = state != "ready"
		v.add_child(give)
	box.add_child(UiKit.label("No deadlines. The family is happy to wait — and happier when you visit.", 15, UiKit.MUTED, true))
	box.add_child(UiKit.secondary(UiKit.button("Decorate the house (%d/%d)" % [p.decor.size(), Content.decorations().size()], _open_decor, 48)))
	_close_row(outer)


func _open_decor() -> void:
	var box := _open("Home Touches")
	var p := Game.progress
	box.add_child(UiKit.label("Optional little things for the house. They don't count toward the story, just toward the mood.", 15, UiKit.MUTED, true))
	for d: Dictionary in Content.decorations():
		var owned := p.decor.has(d.id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(UiKit.label(d.name, 18, UiKit.GOOD if owned else UiKit.ACCENT))
		v.add_child(UiKit.label(d.desc, 14, UiKit.TEXT, true))
		var id: String = d.id
		var b := UiKit.button("Home" if owned else "%d" % int(d.cost), func() -> void:
			if Game.progress.buy_decor(id):
				Sfx.play("buy")
				var notices := Game.check_achievements()
				Game.save_game()
				Game.notify_changed()
				_painter.bounce("Pip")
				_painter.bounce("Luma")
				if not notices.is_empty():
					Game.home_queue.append({"title": "Progress", "lines": notices})
					_close_modal()
					_play_next_scene()
				else:
					_open_decor(), 46)
		b.custom_minimum_size.x = 80
		b.disabled = owned or p.shells < int(d.cost)
		row.add_child(b)
	box.add_child(UiKit.secondary(UiKit.button("Back to Family Goals", _open_goals, 46)))


func _open_store() -> void:
	_close_modal()
	var m := UiKit.modal(self, "Old Brine's Store", 510)
	_modal = m[0]
	var panel := preload("res://scripts/home/store_panel.gd").new()
	(m[1] as VBoxContainer).add_child(panel)
	panel.closed.connect(_close_modal)
	panel.notices.connect(func(lines: Array) -> void:
		Game.home_queue.append({"title": "Progress", "lines": lines})
		_close_modal()
		_play_next_scene())


func _open_net() -> void:
	var box := _open("Idle Harbor")
	var p := Game.progress
	p.idle_advance_all(Game.time.now_utc())
	box.add_child(UiKit.label("The harbor works while you're away, up to 6 hours. Storage is limited; collect to make room.", 15, UiKit.MUTED, true))
	var collect_all := UiKit.button("Collect all (%d)" % p.idle_total_stored(), func() -> void: _collect_idle(""), 48)
	collect_all.disabled = p.idle_total_stored() == 0
	box.add_child(collect_all)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 480)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	for d: Dictionary in Progress.idle_defs():
		var id: String = d.id
		var state := p._idle_state(id)
		list.add_child(UiKit.label(d.name + (" · Lv %d" % int(state.level) if state.unlocked else ""), 21, UiKit.ACCENT))
		list.add_child(UiKit.label(d.desc, 14, UiKit.TEXT, true))
		if not state.unlocked:
			var requirement := p.idle_requirement(id)
			var unlock := UiKit.secondary(UiKit.button(requirement if requirement != "" else "Build: %d shells + %d scrap" % [int(d.unlock_shells), int(d.unlock_scrap)], func() -> void:
				if p.idle_unlock(id, Game.time.now_utc()):
					Sfx.play("buy")
					var notices := Game.game_event("idle_built", {"total": p.idle_built()})
					Game.save_game()
					Game.notify_changed()
					if not notices.is_empty():
						Game.home_queue.append({"title": "Harbor progress", "lines": notices})
						_close_modal()
						_play_next_scene()
					else:
						_open_net(), 46))
			unlock.disabled = requirement != "" or p.shells < int(d.unlock_shells) or p.scrap < int(d.unlock_scrap)
			list.add_child(unlock)
			continue
		var nxt := p.idle_seconds_to_next(id)
		var status := "Full" if nxt < 0 else "Next in %d:%02d" % [nxt / 60, nxt % 60]
		list.add_child(UiKit.label("%d / %d %s · %s" % [int(state.stored), p.idle_capacity(id), d.unit_plural, status], 16, UiKit.GOOD, true))
		var returns := "%d shells each" % int(d.shells)
		if int(d.get("scrap_per_unit", 0)) > 0:
			returns += " + %d scrap" % int(d.scrap_per_unit)
		if int(d.get("scrap_every", 0)) > 0:
			returns += " + 1 scrap per %d" % int(d.scrap_every)
		list.add_child(UiKit.label(returns, 14, UiKit.MUTED, true))
		var claim := UiKit.button("Collect", func() -> void: _collect_idle(id), 46)
		claim.disabled = int(state.stored) == 0
		list.add_child(claim)
		var cost := p.idle_upgrade_cost(id)
		if not cost.is_empty():
			var upgrade := UiKit.secondary(UiKit.button("Upgrade: %d shells + %d scrap" % [int(cost[0]), int(cost[1])], func() -> void:
				if p.idle_upgrade(id, Game.time.now_utc()):
					Sfx.play("buy")
					Game.save_game()
					Game.notify_changed()
					_open_net(), 46))
			upgrade.disabled = p.shells < int(cost[0]) or p.scrap < int(cost[1])
			list.add_child(upgrade)
		else:
			list.add_child(UiKit.label("Fully upgraded", 14, UiKit.GOOD))
	_close_row(box)


func _collect_idle(id: String) -> void:
	var lines := Game.collect_idle(id)
	if lines.is_empty():
		_open_net()
		return
	Sfx.play("pickup")
	Game.home_queue.append({"title": "Harbor Harvest", "lines": lines})
	_close_modal()
	_play_next_scene()


func _open_scrapbook() -> void:
	var box := _open("Family Scrapbook")
	var p := Game.progress
	var s := p.stats
	box.add_child(UiKit.label("Dives %d · Safe returns %d · Rescues %d · Deepest %d m · Ore %d · Discoveries %d" % [s.dives, s.safe_returns, s.rescues, s.deepest_m, s.ore_mined, p.discoveries.size()], 15, UiKit.MUTED, true))
	var all_obj := Objectives.all()
	box.add_child(UiKit.label("Objectives  %d/%d" % [p.objectives_done.size(), all_obj.size()], 18, UiKit.GOOD))
	for o: Dictionary in Objectives.active(p, 3):
		box.add_child(UiKit.label("•  %s — %s  (+%d)" % [o.title, o.desc, int(o.reward)], 15, UiKit.TEXT, true))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	if p.journal.is_empty():
		list.add_child(UiKit.label("Empty for now. Every good memory starts with a dive.", 17, UiKit.TEXT, true))
	for i in range(p.journal.size() - 1, -1, -1):
		var e: Dictionary = p.journal[i]
		list.add_child(UiKit.label("Memory %d — %s" % [i + 1, e.get("title", "")], 18, UiKit.ACCENT, true))
		list.add_child(UiKit.label(e.get("text", ""), 16, UiKit.TEXT, true))
	_close_row(box)


func _open_board() -> void:
	Game.refresh_dailies()
	var box := _open("Harbor Board")
	var p := Game.progress
	box.add_child(UiKit.label("Small optional jobs pinned up by the neighbors. New ones every day. Skip them, and nothing happens. Nobody keeps a streak.", 15, UiKit.MUTED, true))
	for t: Dictionary in p.dailies.get("tasks", []):
		var d := Dailies.def(t.id)
		if d.is_empty():
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(UiKit.label(d.title, 19, UiKit.GOOD if t.claimed else UiKit.ACCENT))
		v.add_child(UiKit.label("%s  (%d/%d)" % [d.desc, int(t.progress), int(d.target)], 15, UiKit.TEXT, true))
		var done: bool = int(t.progress) >= int(d.target)
		var id: String = t.id
		var b := UiKit.button("Done" if t.claimed else "+%d" % int(d.reward), func() -> void:
			if Dailies.claim(Game.progress, id) > 0:
				Sfx.play("buy")
				Game.save_game()
				Game.notify_changed()
				_open_board(), 48)
		b.custom_minimum_size.x = 84
		b.disabled = t.claimed or not done
		row.add_child(b)
	if p.dailies.get("tasks", []).is_empty():
		box.add_child(UiKit.label("The board is empty today. Nori is 'between ideas'.", 17, UiKit.TEXT, true))
	_close_row(box)


const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]


## The Family Calendar: this month (stamps for finished board jobs; blank days
## are fine), the goal pinned to it (no deadline), today's jobs, recent memories.
func _open_calendar() -> void:
	Game.refresh_dailies()
	var p := Game.progress
	var today: String = Game.time.local_date_key()
	var parts := today.split("-")
	var year := int(parts[0])
	var month := int(parts[1]) + _calendar_month_offset
	while month < 1:
		month += 12
		year -= 1
	while month > 12:
		month -= 12
		year += 1
	var outer := _open("Family Calendar")
	var navigation := HBoxContainer.new()
	outer.add_child(navigation)
	navigation.add_child(UiKit.secondary(UiKit.button("<", func() -> void:
		_calendar_month_offset -= 1
		_open_calendar(), 42)))
	var month_title := _centered(UiKit.label("%s %d" % [MONTHS[month - 1], year], 22, UiKit.TEXT))
	month_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_child(month_title)
	navigation.add_child(UiKit.secondary(UiKit.button(">", func() -> void:
		_calendar_month_offset += 1
		_open_calendar(), 42)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 530)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)

	var first_unix := int(Time.get_unix_time_from_datetime_string("%04d-%02d-01" % [year, month]))
	var first_wd: int = Time.get_datetime_dict_from_unix_time(first_unix).weekday  # 0 = Sunday
	var offset := (first_wd + 6) % 7  # Monday-first grid
	var days := 28
	while days < 31 and Time.get_datetime_dict_from_unix_time(first_unix + days * 86400).month == month:
		days += 1

	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for wd in ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]:
		var h := UiKit.label(wd, 14, UiKit.MUTED)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.custom_minimum_size = Vector2(58, 0)
		grid.add_child(h)
	for i in offset:
		grid.add_child(Control.new())
	for day in range(1, days + 1):
		var key := "%04d-%02d-%02d" % [year, month, day]
		var stamped := Dailies.stamps(p, key)
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(58, 40)
		var bg := Color("f4ecd8") if key != today else Color("ffe08a")
		var sb := UiKit.panel_box(bg, 6)
		sb.border_color = Color("c9b48a") if key != today else UiKit.ACCENT_DARK
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		cell.add_theme_stylebox_override("panel", sb)
		var family_date := FAMILY_CALENDAR.month_events(year, month).any(func(event: Dictionary) -> bool: return event.date == key)
		var l := UiKit.label(str(day) + (" +" if family_date else "") + ("*" if stamped > 0 else ""), 15, Color("2b1d14") if stamped == 0 else Color("b8452a"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(l)
		grid.add_child(cell)
	box.add_child(UiKit.label("+ = family visit · * = Harbor Board keepsake. Blank days are fine. Past visits stay available.", 13, UiKit.MUTED, true))
	box.add_child(UiKit.label("Family visits", 20, UiKit.ACCENT))
	for event: Dictionary in FAMILY_CALENDAR.month_events(year, month):
		box.add_child(UiKit.label("%s · %s" % [event.date, event.title], 18, UiKit.ACCENT, true))
		box.add_child(UiKit.label(event.desc, 15, UiKit.TEXT, true))
		var claimed := p.calendar_claims.has(event.key)
		var upcoming: bool = str(event.date) > today
		var key: String = event.key
		var visit := UiKit.button("Visited" if claimed else ("Upcoming" if upcoming else "Visit · +%d shells" % int(event.reward)), func() -> void:
			_visit_family_event(key), 46)
		visit.disabled = claimed or upcoming
		box.add_child(visit)

	var g := p.current_goal()
	if not g.is_empty():
		box.add_child(UiKit.label("Pinned: %s (%s)" % [g.title, g.chapter], 18, UiKit.ACCENT))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 14)
		bar.show_percentage = false
		bar.max_value = float(g.cost)
		bar.value = minf(p.shells, float(g.cost))
		box.add_child(bar)
		var req := _requirement_text(g)
		box.add_child(UiKit.label("%d / %d shells%s. No deadline: it's a plan, not a bill." % [mini(p.shells, int(g.cost)), int(g.cost), ("  ·  " + req) if req != "" else ""], 14, UiKit.TEXT, true))
	else:
		box.add_child(UiKit.label("Every family goal done. The calendar just has doodles now.", 16, UiKit.GOOD, true))

	var today_line: PackedStringArray = []
	for t: Dictionary in p.dailies.get("tasks", []):
		var d := Dailies.def(t.id)
		if not d.is_empty():
			today_line.append("%s %s (%d/%d)" % ["[done]" if t.claimed else "-", d.title, mini(int(t.progress), int(d.target)), int(d.target)])
	box.add_child(UiKit.label("Today on the Harbor Board", 17, UiKit.ACCENT))
	box.add_child(UiKit.label("\n".join(today_line) if not today_line.is_empty() else "Nothing pinned today.", 14, UiKit.TEXT, true))

	if not p.journal.is_empty():
		box.add_child(UiKit.label("Recent memories", 17, UiKit.ACCENT))
		var mem: PackedStringArray = []
		for i in range(p.journal.size() - 1, maxi(-1, p.journal.size() - 4), -1):
			mem.append("Memory %d: %s" % [i + 1, p.journal[i].get("title", "")])
		box.add_child(UiKit.label("\n".join(mem), 14, UiKit.TEXT, true))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	outer.add_child(row)
	for b: Array in [["Harbor Board", _open_board], ["Family Goals", _open_goals], ["Close", _close_modal]]:
		var btn := UiKit.secondary(UiKit.button(b[0], b[1], 46))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 16)
		row.add_child(btn)


func _visit_family_event(key: String) -> void:
	var event := FAMILY_CALENDAR.claim(Game.progress, key, Game.time.local_date_key())
	if event.is_empty():
		return
	Sfx.play("treasure")
	Game.home_queue.append({"title": event.title, "lines": event.lines})
	Game.save_game()
	Game.notify_changed()
	_close_modal()
	_play_next_scene()


func _centered(c: Control) -> Control:
	if c is Label:
		(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return c


func _open_trophies() -> void:
	var box := _open("Trophies")
	var p := Game.progress
	var cat := Achievements.catalog()
	box.add_child(UiKit.label("%d / %d unlocked" % [p.achievements.unlocked.size(), cat.size()], 17, UiKit.MUTED))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for a: Dictionary in cat:
		var got: bool = p.achievements.unlocked.has(a.key)
		var secret: bool = a.get("hidden", false) and not got
		var title := ("???" if secret else str(a.name)) + ("" if got else "  (locked)")
		list.add_child(UiKit.label(title, 18, UiKit.ACCENT if got else UiKit.MUTED))
		var desc := "A secret. Keep exploring." if secret else str(a.desc)
		var pr := Achievements.progress_of(p, a)
		if not got and pr.y > 1:
			desc += "  (%d/%d)" % [mini(pr.x, pr.y), pr.y]
		list.add_child(UiKit.label(desc, 15, UiKit.TEXT if got else UiKit.MUTED, true))
	_close_row(box)


func _open_settings() -> void:
	var box := _open("Settings")
	var p := Game.progress
	for pref: Array in [["music", "Music"], ["sfx", "Sound effects"], ["reduced_shake", "Reduce screen shake"], ["story", "Story conversations"], ["analytics", "Local debug analytics"]]:
		var c := CheckButton.new()
		c.text = pref[1]
		c.button_pressed = p.prefs[pref[0]]
		c.toggled.connect(func(v: bool) -> void:
			Game.progress.prefs[pref[0]] = v
			Sfx.refresh_music()
			Game.save_game())
		box.add_child(c)
	box.add_child(UiKit.label("Desktop: WASD / arrows to move & drill, E to dock, Esc to pause.", 14, UiKit.MUTED, true))
	var reset := UiKit.secondary(UiKit.button("Erase save and start over", func() -> void: _confirm_reset(), 46))
	box.add_child(reset)
	_close_row(box)


func _confirm_reset() -> void:
	var box := _open("Start over?")
	box.add_child(UiKit.label("This erases shells, upgrades, tunnels, goals and the scrapbook. The hamsters will forget you.", 17, UiKit.TEXT, true))
	box.add_child(UiKit.button("Yes, erase everything", func() -> void:
		Game.reset_game()
		_painter.progress = Game.progress
		_close_modal()
		_play_next_scene(), 50))
	_close_row(box)


func _on_dive() -> void:
	var p := Game.progress
	if not p.gadgets.get("winch", false) or p.beacons.is_empty():
		Game.next_dive_beacon = Vector2i(-1, -1)
		dive_requested.emit()
		return
	var box := _open("Where to?")
	box.add_child(UiKit.label("The Cable Winch can lower the Teakettle straight to one of your beacons.", 15, UiKit.MUTED, true))
	box.add_child(UiKit.button("From the dock", func() -> void:
		Game.next_dive_beacon = Vector2i(-1, -1)
		_close_modal()
		dive_requested.emit(), 52))
	for i in range(p.beacons.size() - 1, -1, -1):
		var b: Array = p.beacons[i]
		var at := Vector2i(int(b[0]), int(b[1]))
		var label := "Beacon at %d m  (%s)" % [WorldModel.depth_m(at.y), WorldModel.biome_at(at.y).name]
		box.add_child(UiKit.secondary(UiKit.button(label, func() -> void:
			Game.next_dive_beacon = at
			_close_modal()
			dive_requested.emit(), 50)))
	_close_row(box)
