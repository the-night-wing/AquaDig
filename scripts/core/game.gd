extends Node
## Autoload "Game": owns the durable Progress, the WorldModel and save timing,
## and turns dive results into home scenes (summaries, story, humor).

signal changed

const AUTOSAVE_SECONDS := 20.0

var progress: Progress
var world: WorldModel
var time := TimeSource.new()
var rng := RandomNumberGenerator.new()
## The running dive, if any (set by the dive view) so it can be saved mid-dive.
var active_sim: DiveSim = null
## Scenes queued for the home screen: {"title": String, "lines": Array}.
var home_queue: Array = []
## Beacon chosen on the dive-start screen (Cable Winch), consumed by the next dive.
var next_dive_beacon := Vector2i(-1, -1)
## Store achievements adapter; the base class is a harmless offline no-op.
var platform: PlatformAchievements = AndroidPlayGames.new() if OS.get_name() == "Android" else PlatformAchievements.new()

var _autosave := 0.0
## Local session counters, never uploaded.
var analytics := {"seconds": 0.0, "dive_seconds": 0.0, "dive_shells": 0, "idle_shells": 0, "returns": 0, "rescues": 0}


func _ready() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_game()
	get_tree().set_auto_accept_quit(false)


func _process(delta: float) -> void:
	analytics.seconds += delta
	_autosave += delta
	if _autosave >= AUTOSAVE_SECONDS:
		save_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			save_game()
			get_tree().quit()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if progress != null:
				progress.net_advance(time.now_utc())
				refresh_dailies()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			save_game()


func load_game() -> void:
	var data := SaveService.load_data()
	progress = Progress.from_dict(data) if not data.is_empty() else Progress.new()
	world = WorldModel.new(progress.world_seed)
	var mods: Variant = data.get("modified_tiles", [])
	if mods is Array:
		world.apply_modified(mods)
	progress.net_advance(time.now_utc())
	Dailies.refresh(progress, time.local_date_key())
	refresh_idle_unlocks()
	check_achievements()
	if data.is_empty():
		queue_story("intro", "Shellhaven")


func save_game() -> void:
	_autosave = 0.0
	if progress == null:
		return
	progress.net_advance(time.now_utc())
	if active_sim != null and active_sim.result == DiveSim.Result.NONE:
		progress.dive = active_sim.to_dict()
	var data := progress.to_dict()
	data["modified_tiles"] = world.modified_to_array()
	SaveService.save(data)


func reset_game() -> void:
	SaveService.delete_all()
	active_sim = null
	home_queue.clear()
	load_game()
	changed.emit()


func notify_changed() -> void:
	changed.emit()


## Queues a story dialogue once (respects the "story" preference).
func queue_story(key: String, title: String = "") -> void:
	if progress.seen_story.has(key):
		return
	progress.seen_story.append(key)
	if not progress.prefs.story and key != "intro":
		return
	var lines := Content.lines(key)
	if not lines.is_empty():
		home_queue.append({"title": title, "lines": lines})


## Starts (or resumes) a dive; `beacon` (if given and the Winch is owned) starts it there.
func start_dive(beacon: Vector2i = Vector2i(-1, -1)) -> DiveSim:
	var sim := DiveSim.new(world, progress)
	if progress.dive is Dictionary:
		sim.load_dict(progress.dive)
	elif beacon.x >= 0 and progress.gadgets.get("winch", false) and progress.has_beacon(beacon):
		sim.start_at(beacon)
	active_sim = sim
	return sim


func on_dive_started() -> Array:
	progress.stats.dives += 1
	var notices := game_event("dive_started")
	save_game()
	return notices


## Ends the active dive: sells (or loses) cargo and queues the homecoming scenes.
func finish_dive(sim: DiveSim) -> void:
	var rescued := sim.result == DiveSim.Result.RESCUED
	analytics.dive_seconds += sim.elapsed
	analytics["rescues" if rescued else "returns"] += 1
	var lines: Array = []
	var objective_done: Array = []
	if rescued:
		progress.stats.rescues += 1
		lines.append(Humor.rescue_line(rng))
		var lost := sim.cargo.size()
		var lost_text := "Unbanked cargo lost (%d items). Tunnels, upgrades and shells are safe." % lost if lost > 0 else "Nothing in the hold to lose. Tunnels, upgrades and shells are safe."
		lines.append({"speaker": "", "text": lost_text})
	else:
		if sim.result == DiveSim.Result.LIFTED:
			lines.append({"speaker": "Old Brine", "text": "Came up on the lift bag, eh? Bag's deflated, cargo's dry. I'll patch it for the next dive, free of charge. This once. Every time."})
		elif sim.result == DiveSim.Result.CABLE:
			lines.append({"speaker": "Old Brine", "text": "Winched you up the beacon cable. Took forty minutes and my whole arm. You owe me a sandwich."})
		progress.stats.safe_returns += 1
		var sellable: Array = []
		var scrap_n := 0
		var ore_n := 0
		for item: Dictionary in sim.cargo:
			match item.get("kind", ""):
				"scrap":
					scrap_n += 1
				"copper", "gold":
					ore_n += 1
					sellable.append(item)
				_:
					sellable.append(item)
		var value := progress.sell_cargo(sellable)
		analytics.dive_shells += value
		if value > 0:
			lines.append({"speaker": "", "text": "Haul sold: %s — %d shells." % [_cargo_summary(sellable), value]})
		if scrap_n > 0:
			progress.scrap += scrap_n
			progress.stats.scrap_total += scrap_n
			lines.append({"speaker": "Old Brine", "text": "%d scrap metal! Roof-grade. Probably. You've got %d in the shed now." % [scrap_n, progress.scrap]})
			objective_done.append_array(game_event("scrap_total", {"total": int(progress.stats.scrap_total)}))
			objective_done.append_array(game_event("scrap_banked", {"amount": scrap_n}))
		objective_done.append_array(game_event("docked", {"ore": ore_n, "oxygen": sim.surface_oxygen_ratio, "depth": sim.max_depth}))
		for item: Dictionary in sim.cargo:
			if item.get("kind", "") == "curio" and not progress.discoveries.has(item.id):
				progress.discoveries.append(item.id)
				progress.add_journal("curio_" + str(item.id), str(item.get("name", "")), str(item.get("text", "")))
				lines.append({"speaker": "Pip", "text": "Ooh, %s! That goes in the Museum of Odd Things." % str(item.get("name", "")).to_lower()})
				objective_done.append_array(game_event("curio_banked"))
		if value > 0 and not progress.net.unlocked:
			refresh_idle_unlocks()
			progress.add_journal("first_haul", "The First Haul", "Miso sold his first copper. Nori lent us a fishing net with a bad back.")
	if not lines.is_empty():
		home_queue.append({"title": "Rescued!" if rescued else "Back at the dock", "lines": lines})
	if rescued:
		queue_story("first_rescue", "Nine Lives, One Buoy")
	elif progress.net.unlocked:
		queue_story("first_sale", "A Net Gain")

	if sim.left_surface:
		var news := Humor.pick_away_news(progress, rng)
		if not news.is_empty():
			var news_lines: Array = [{"speaker": "", "text": "Meanwhile, while you were in the depths..."}]
			news_lines.append_array(news.lines)
			home_queue.append({"title": "News from home", "lines": news_lines})

	var delayed := progress.note_dock_visit_for_goals()
	if delayed != "" and progress.prefs.story:
		var dl := Content.lines("goal_delayed/" + delayed)
		if not dl.is_empty():
			home_queue.append({"title": "Meanwhile at home", "lines": dl})

	if rescued:
		objective_done.append_array(game_event("rescued"))
	objective_done.append_array(check_achievements())
	if not objective_done.is_empty():
		home_queue.append({"title": "Progress", "lines": objective_done})

	progress.dive = null
	active_sim = null
	save_game()
	changed.emit()


func on_treasure_found() -> void:
	progress.add_journal("treasure", "The Sunken Cache", "Grandpa's brass compass was in the crab's living room. It points down. Of course it does.")
	queue_story("treasure", "Grandpa's Compass")
	save_game()


func on_wreck_found() -> void:
	progress.set_flag("ferry")
	progress.add_journal("wreck", "The Old Ferry", "Found the Shellhaven ferry on the seabed. Old Brine swears he wasn't driving. Nobody asked.")
	queue_story("wreck", "The Old Ferry")


func on_heart_found() -> void:
	progress.set_flag("sea_heart")
	progress.add_journal("sea_heart", "The Heart of the Sea", "At the very bottom: an old machine, three valves, one round door, and a warm, slowly beating pearl. The sea has a heart. Miso brought it home. It now lives on the kitchen shelf, next to the salt.")
	queue_story("heart", "The Heart of the Sea")
	save_game()


func on_plug_found() -> void:
	progress.set_flag("the_plug")
	progress.add_journal("the_plug", "The Bottom of Everything", "Eight kilometres down, past the fire and the kingdom and the trench: a giant brass bath plug on a chain. Labelled DO NOT PULL. Miso did not pull it. The tide went out a little early that evening. Unrelated, surely.")
	queue_story("plug", "The Bottom of Everything")
	save_game()


func on_bell_found() -> void:
	progress.add_journal("ferry_bell", "The Ferry Bell", "Brought up the ferry's brass bell. Pip rings it for dinner now. Every dinner. Loudly.")
	queue_story("bell", "Ding")
	save_game()


## Routes a domain event to objectives, the daily board and achievements.
## Returns notices as dialogue-style lines {speaker, text}; rewards are paid once.
func game_event(event: String, data: Dictionary = {}) -> Array:
	if event == "treasure" and data.get("no_damage", false):
		progress.set_flag("crab_no_damage")
	elif event == "eel_passed":
		progress.set_flag("eel_dodged")
	var notices: Array = []
	for o: Dictionary in Objectives.handle(progress, event, data):
		notices.append({"speaker": "Objective complete", "text": "%s  (+%d shells)" % [o.title, int(o.reward)]})
	for d: Dictionary in Dailies.handle(progress, event, data):
		notices.append({"speaker": "Harbor Board", "text": "\"%s\" done! Claim +%d shells on the board at home." % [d.title, int(d.reward)]})
	notices.append_array(check_achievements())
	if not notices.is_empty():
		changed.emit()
	return notices


func check_achievements() -> Array:
	var notices: Array = []
	for a: Dictionary in Achievements.check(progress):
		notices.append({"speaker": "Achievement unlocked", "text": "%s — %s" % [a.name, a.desc]})
	Achievements.sync(progress, platform)
	return notices


func refresh_dailies() -> void:
	if Dailies.refresh(progress, time.local_date_key()):
		changed.emit()


func give_to_family(goal_id: String) -> bool:
	if not progress.complete_goal(goal_id):
		return false
	var lines := Content.lines("goal_complete/" + goal_id).duplicate()
	lines.append_array(check_achievements())
	if not lines.is_empty():
		home_queue.append({"title": Content.goal(goal_id).get("title", ""), "lines": lines})
	save_game()
	changed.emit()
	return true


func _cargo_summary(cargo: Array) -> String:
	var counts := {}
	var order: Array = []
	for item: Dictionary in cargo:
		var key: String = item.get("name", item.get("kind", "?")) if item.get("kind", "") == "curio" else str(item.get("kind", "?"))
		if not counts.has(key):
			order.append(key)
		counts[key] = int(counts.get(key, 0)) + 1
	var parts: PackedStringArray = []
	for key: String in order:
		parts.append("%d %s" % [counts[key], key] if counts[key] > 1 or key in ["copper", "gold", "crystal"] else key)
	return ", ".join(parts)


func _setup_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"pause": [KEY_ESCAPE, KEY_P],
		"dock": [KEY_E, KEY_ENTER],
		"sonar": [KEY_Q, KEY_F],
		"lift": [KEY_L],
		"bomb": [KEY_B],
		"beacon": [KEY_V],
		"air": [KEY_C],
	}
	for action: String in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	var pads := {"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT, "move_up": JOY_BUTTON_DPAD_UP, "move_down": JOY_BUTTON_DPAD_DOWN, "pause": JOY_BUTTON_START, "dock": JOY_BUTTON_A, "sonar": JOY_BUTTON_Y}
	for action: String in pads:
		var jb := InputEventJoypadButton.new()
		jb.button_index = pads[action]
		InputMap.action_add_event(action, jb)


## Free generators open when their configured requirements become true.
func refresh_idle_unlocks() -> void:
	for d: Dictionary in Progress.idle_defs():
		if int(d.get("unlock_shells", 0)) == 0 and int(d.get("unlock_scrap", 0)) == 0 and progress.idle_requirement(d.id).is_empty():
			progress.idle_unlock(d.id, time.now_utc())


## Collection routes each generator through the same reward and event flow.
func collect_idle(id: String = "") -> Array:
	var lines: Array = []
	for d: Dictionary in Progress.idle_defs():
		if id != "" and id != d.id:
			continue
		var result := progress.idle_claim(d.id, time.now_utc())
		analytics.idle_shells += int(result.shells)
		if int(result.units) == 0:
			continue
		lines.append({"speaker": d.owner, "text": "%d %s: %d shells and %d scrap. %s" % [result.units, d.unit_plural, result.shells, result.scrap, d.get("claim_line", "A good day's work.")]})
		lines.append_array(game_event("idle_claim", {"key": d.id, "amount": int(result.units)}))
		if d.id == "net":
			lines.append_array(game_event("fish", {"amount": int(result.units)}))
		if int(result.scrap) > 0:
			lines.append_array(game_event("scrap_total", {"total": int(progress.stats.scrap_total)}))
	if not lines.is_empty():
		save_game()
		changed.emit()
	return lines


func analytics_text() -> String:
	var minutes := maxf(1.0 / 60.0, float(analytics.seconds) / 60.0)
	var finished := int(analytics.returns) + int(analytics.rescues)
	var average := float(analytics.dive_seconds) / maxf(1.0, finished)
	return "Local session · %d min\nDive %.1f / idle %.1f shells/min\nMean dive %.0f s · safe returns %d/%d" % [int(minutes), float(analytics.dive_shells) / minutes, float(analytics.idle_shells) / minutes, average, int(analytics.returns), finished]
