class_name Progress
extends RefCounted
## Durable meta-progression: shells, upgrades, family goals, fishing net,
## scrapbook and stats. Pure data + rules; no rendering, no autoload access.

const SCHEMA_VERSION := 2
const MAX_LEVEL := 15

## Fishing net (initial tuning from the design doc).
const FISH_VALUE := 6
const NET_MAX_OFFLINE := 6 * 3600
## Dock visits with a goal READY before the cosmetic "delayed" dialogue may play.
const DELAY_VISITS := 3

var world_seed := 7241
var shells := 0
## Salvaged scrap metal (a building material for the roof, not sold).
var scrap := 0
var objectives_done: Array = []
## Deep Quiet machine valves turned (indices into WorldModel.VALVES).
var valves: Array = []
## Optional home decorations owned (ids from data/decorations.json).
var decor: Array = []
## One-time gadgets bought at the workshop.
var gadgets := {"sonar": false, "lift_bag": false, "coolant": false, "winch": false}
## Carried supplies (bought at the store, used during dives).
var items := {"bomb": 0, "beacon": 0, "air": 0}
## Placed cable beacons: [[x, y], ...] (deepest last), ride home or start dives there.
var beacons: Array = []
var levels := {"drill": 1, "oxygen": 1, "cargo": 1, "hull": 1}
var stats := {
	"dives": 0, "safe_returns": 0, "rescues": 0, "deepest_m": 0,
	"ore_mined": 0, "copper_mined": 0, "gold_mined": 0, "crystal_mined": 0, "tiles_broken": 0, "crab_hits": 0, "upgrades": 0,
	"earned_dive": 0, "earned_net": 0, "earned_events": 0, "earned_objectives": 0, "scrap_total": 0, "spent_family": 0, "spent_gear": 0,
}
var treasures: Array = []
var discoveries: Array = []
var artifacts: Array = []
var goals_done: Array = []
var goal_ready_visits: Dictionary = {}
var delayed_seen: Array = []
var journal: Array = []
var flags: Array = []
var seen_story: Array = []
var humor_seen: Array = []
var humor_pending: Array = []
## Idle generators by id: {unlocked, level, stored, remainder, last_utc, lifetime, scrap_carry}.
var idle: Dictionary = {}
## The fishing net, kept as its own name because a lot of the game talks about it.
var net: Dictionary:
	get:
		return _idle_state("net")
var prefs := {"sfx": true, "music": true, "reduced_shake": false, "story": true, "analytics": false}
## Optional daily Harbor Board: {date, max_date, tasks: [{id, progress, claimed}]}.
var dailies: Dictionary = {}
## Dated family events already visited, so reloads and clock changes cannot repeat rewards.
var calendar_claims: Array = []
var achievements := {"unlocked": [], "pending_sync": []}
## Snapshot of an unfinished dive (resumed paused on relaunch), or null.
var dive: Variant = null


# --- Equipment --------------------------------------------------------------

static func store() -> Dictionary:
	var data: Variant = Content.load_json("res://data/store.json")
	return data if data is Dictionary else {}


static func upgrade_def(key: String) -> Dictionary:
	return store().get("upgrades", {}).get(key, {})


func max_level(key: String) -> int:
	return int(upgrade_def(key).get("max", MAX_LEVEL))


func oxygen_max() -> float:
	var l: int = levels.oxygen
	return 100.0 + (mini(l, 4) - 1) * 65.0 + maxi(0, l - 4) * 85.0


func cargo_max() -> int:
	return 10 + (levels.cargo - 1) * 8


func drill_speed() -> float:
	var l: int = levels.drill
	return 1.0 + (mini(l, 4) - 1) * 1.6 + maxi(0, l - 4) * 1.2


## Multiplier for incoming damage (creatures, heat, bombs).
func damage_factor() -> float:
	return maxf(0.2, 1.0 - 0.08 * (int(levels.get("hull", 1)) - 1))


func upgrade_cost(key: String) -> int:
	var d := upgrade_def(key)
	var lvl: int = levels.get(key, 1)
	return int(round(float(d.get("base", 100)) * pow(lvl, float(d.get("exp", 2.0)))))


func upgrade_scrap(key: String) -> int:
	var d := upgrade_def(key)
	var lvl: int = levels.get(key, 1)
	return int(round(float(d.get("scrap", 0)) * pow(lvl - 1, float(d.get("scrap_exp", 1.5)))))


func can_buy_upgrade(key: String) -> bool:
	return levels.has(key) and levels[key] < max_level(key) and shells >= upgrade_cost(key) and scrap >= upgrade_scrap(key)


func buy_upgrade(key: String) -> bool:
	if not can_buy_upgrade(key):
		return false
	var cost := upgrade_cost(key)
	shells -= cost
	scrap -= upgrade_scrap(key)
	stats.spent_gear += cost
	levels[key] += 1
	stats.upgrades += 1
	return true


static func gadget_def(key: String) -> Dictionary:
	return store().get("gadgets", {}).get(key, {})


static func supply_def(key: String) -> Dictionary:
	return store().get("supplies", {}).get(key, {})


func buy_supply(key: String) -> bool:
	var d := supply_def(key)
	if d.is_empty() or int(items.get(key, 0)) >= int(d.get("max", 1)):
		return false
	if shells < int(d.cost) or scrap < int(d.get("scrap", 0)):
		return false
	shells -= int(d.cost)
	scrap -= int(d.get("scrap", 0))
	stats.spent_gear += int(d.cost)
	items[key] = int(items.get(key, 0)) + 1
	return true


## Spends one carried supply (bomb, beacon, air) during a dive.
func use_item(key: String) -> bool:
	if int(items.get(key, 0)) <= 0:
		return false
	items[key] = int(items[key]) - 1
	return true


func sell_scrap(amount: int) -> int:
	var n := mini(amount, scrap)
	if n <= 0:
		return 0
	var value := n * int(store().get("scrap_price", 5))
	scrap -= n
	shells += value
	stats.earned_dive += value
	return value


func buy_gadget(key: String) -> bool:
	var d := gadget_def(key)
	if d.is_empty() or not gadgets.has(key) or gadgets[key]:
		return false
	if shells < int(d.cost) or scrap < int(d.get("scrap", 0)):
		return false
	shells -= int(d.cost)
	scrap -= int(d.get("scrap", 0))
	stats.spent_gear += int(d.cost)
	stats.upgrades += 1
	gadgets[key] = true
	return true


## Remembers a placed cable beacon (max 6; the oldest is retired).
func add_beacon(at: Vector2i) -> void:
	for b: Array in beacons:
		if int(b[0]) == at.x and int(b[1]) == at.y:
			return
	beacons.append([at.x, at.y])
	beacons.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]))
	while beacons.size() > 6:
		beacons.pop_front()


func has_beacon(at: Vector2i) -> bool:
	for b: Array in beacons:
		if int(b[0]) == at.x and int(b[1]) == at.y:
			return true
	return false


## Optional home decoration: independent of the story goals, bought once.
func buy_decor(id: String) -> bool:
	var item := Content.decoration(id)
	if item.is_empty() or decor.has(id) or shells < int(item.cost):
		return false
	shells -= int(item.cost)
	stats.spent_family += int(item.cost)
	decor.append(id)
	set_flag("decor_" + id)
	return true


# --- Selling ----------------------------------------------------------------

## Sells cargo items ({kind, value, ...}) once; returns total shells earned.
func sell_cargo(cargo: Array) -> int:
	var total := 0
	for item: Dictionary in cargo:
		total += int(item.get("value", 0))
	shells += total
	stats.earned_dive += total
	return total


func add_journal(id: String, title: String, text: String) -> bool:
	for e: Dictionary in journal:
		if e.get("id", "") == id:
			return false
	journal.append({"id": id, "title": title, "text": text})
	return true


func has_flag(flag: String) -> bool:
	return flags.has(flag)


func set_flag(flag: String) -> void:
	if not flags.has(flag):
		flags.append(flag)


# --- Family goals -----------------------------------------------------------

## "done", "ready", "active" or "locked". Only the first unfinished goal is open.
func goal_state(id: String) -> String:
	if goals_done.has(id):
		return "done"
	for g: Dictionary in Content.goals():
		var gid: String = g.get("id", "")
		if goals_done.has(gid):
			continue
		if gid != id:
			return "locked"
		return "ready" if goal_affordable(g) else "active"
	return "locked"


func current_goal() -> Dictionary:
	for g: Dictionary in Content.goals():
		if not goals_done.has(g.get("id", "")):
			return g
	return {}


func goal_requirements_met(g: Dictionary) -> bool:
	var req: Dictionary = g.get("requires", {})
	if int(stats.deepest_m) < int(req.get("depth_m", 0)):
		return false
	if req.has("flag") and not has_flag(req.flag):
		return false
	if discoveries.size() < int(req.get("discoveries", 0)):
		return false
	if scrap < int(req.get("scrap", 0)):
		return false
	if req.has("artifact") and not artifacts.has(req.artifact):
		return false
	return true


func goal_affordable(g: Dictionary) -> bool:
	return shells >= int(g.get("cost", 0)) and goal_requirements_met(g)


## Deliberate "Give to Family" purchase. Returns false if not ready (no double spend).
func complete_goal(id: String) -> bool:
	if goal_state(id) != "ready":
		return false
	var g := Content.goal(id)
	var cost := int(g.get("cost", 0))
	shells -= cost
	scrap -= int(g.get("requires", {}).get("scrap", 0))
	stats.spent_family += cost
	goals_done.append(id)
	add_journal("goal_" + id, g.get("title", id), g.get("journal", ""))
	return true


## Called on each dock. Returns a goal id whose cosmetic delayed dialogue should play, or "".
func note_dock_visit_for_goals() -> String:
	var g := current_goal()
	if g.is_empty():
		return ""
	var id: String = g.id
	if goal_state(id) != "ready" or delayed_seen.has(id):
		return ""
	goal_ready_visits[id] = int(goal_ready_visits.get(id, 0)) + 1
	if goal_ready_visits[id] >= DELAY_VISITS:
		delayed_seen.append(id)
		return id
	return ""


# --- Idle harbor (fishing net, crab catcher, kelp, magnet, sifter) ------------
# Each generator accrues capped production from saved timestamps (no background
# process). A backward clock awards nothing and keeps the old reference so the
# same interval can never be counted twice.

static func idle_defs() -> Array:
	var data: Variant = Content.load_json("res://data/idle.json")
	return data if data is Array else []


static func idle_def(id: String) -> Dictionary:
	for d: Dictionary in idle_defs():
		if d.id == id:
			return d
	return {}


func _idle_state(id: String) -> Dictionary:
	if not idle.has(id):
		idle[id] = {"unlocked": false, "level": 0, "stored": 0, "remainder": 0, "last_utc": 0, "lifetime": 0, "scrap_carry": 0}
	return idle[id]


func idle_unlocked(id: String) -> bool:
	return bool(_idle_state(id).unlocked)


func idle_seconds(id: String) -> int:
	var lvl := maxi(1, int(_idle_state(id).level))
	return maxi(60, int(round(float(idle_def(id).get("seconds", 1200)) * pow(0.85, lvl - 1))))


func idle_capacity(id: String) -> int:
	var lvl := maxi(1, int(_idle_state(id).level))
	return int(idle_def(id).get("capacity", 6)) + 2 * (lvl - 1)


func idle_unlock(id: String, now: int, free: bool = false) -> bool:
	var s := _idle_state(id)
	var d := idle_def(id)
	if d.is_empty() or s.unlocked or (not free and not idle_requirement(id).is_empty()):
		return false
	if not free:
		if shells < int(d.get("unlock_shells", 0)) or scrap < int(d.get("unlock_scrap", 0)):
			return false
		shells -= int(d.get("unlock_shells", 0))
		scrap -= int(d.get("unlock_scrap", 0))
		stats.spent_gear += int(d.get("unlock_shells", 0))
	s.unlocked = true
	s.level = 1
	s.stored = 0
	s.remainder = 0
	s.last_utc = now
	return true


## Empty means the data-defined prerequisite is satisfied.
func idle_requirement(id: String) -> String:
	var req: Dictionary = idle_def(id).get("requires", {})
	if req.get("first_sale", false) and int(stats.earned_dive) <= 0:
		return "Sell your first haul"
	if req.has("goal") and not goals_done.has(req.goal):
		return "Complete " + str(Content.goal(req.goal).get("title", req.goal))
	if req.has("flag") and not has_flag(req.flag):
		return "Find the sunken ferry"
	return ""


func idle_built() -> int:
	var count := 0
	for d: Dictionary in idle_defs():
		if idle_unlocked(d.id):
			count += 1
	return count


func idle_claim_all(now: int) -> Dictionary:
	var total := {"units": 0, "shells": 0, "scrap": 0}
	for d: Dictionary in idle_defs():
		var result := idle_claim(d.id, now)
		for key: String in total:
			total[key] += int(result[key])
	return total


## [shells, scrap] for the next level, or [] when maxed.
func idle_upgrade_cost(id: String) -> Array:
	var s := _idle_state(id)
	var d := idle_def(id)
	if not s.unlocked or int(s.level) >= int(d.get("max_level", 6)):
		return []
	var lvl := int(s.level)
	return [int(round(float(d.get("upgrade_base", 150)) * pow(1.7, lvl - 1))), 2 * lvl]


func idle_upgrade(id: String, now: int) -> bool:
	var cost := idle_upgrade_cost(id)
	if cost.is_empty() or shells < int(cost[0]) or scrap < int(cost[1]):
		return false
	idle_advance(id, now)
	shells -= int(cost[0])
	scrap -= int(cost[1])
	stats.spent_gear += int(cost[0])
	_idle_state(id).level = int(_idle_state(id).level) + 1
	return true


func idle_advance_all(now: int) -> void:
	for d: Dictionary in idle_defs():
		idle_advance(d.id, now)


func idle_advance(id: String, now: int) -> void:
	var s := _idle_state(id)
	if not s.unlocked:
		return
	var last: int = s.last_utc
	if now <= last:
		return
	var cap := idle_capacity(id)
	var elapsed := clampi(now - last, 0, NET_MAX_OFFLINE)
	s.last_utc = now
	if int(s.stored) >= cap:
		s.remainder = 0
		return
	var spf := idle_seconds(id)
	var total: int = int(s.remainder) + elapsed
	var added := mini(total / spf, cap - int(s.stored))
	s.stored = int(s.stored) + added
	if int(s.stored) >= cap:
		s.remainder = 0
	else:
		s.remainder = total % spf


## Seconds until the next unit, or -1 when full/locked.
func idle_seconds_to_next(id: String) -> int:
	var s := _idle_state(id)
	if not s.unlocked or int(s.stored) >= idle_capacity(id):
		return -1
	return idle_seconds(id) - int(s.remainder)


## Collects and sells/banks everything stored. Returns {units, shells, scrap}
## (all zero on a repeat claim).
func idle_claim(id: String, now: int) -> Dictionary:
	idle_advance(id, now)
	var s := _idle_state(id)
	var d := idle_def(id)
	var units: int = s.stored
	if units <= 0:
		return {"units": 0, "shells": 0, "scrap": 0}
	if units >= idle_capacity(id):
		s.remainder = 0
	s.stored = 0
	s.lifetime = int(s.lifetime) + units
	var value := units * int(d.get("shells", 0))
	var got_scrap := units * int(d.get("scrap_per_unit", 0))
	var every := int(d.get("scrap_every", 0))
	if every > 0:
		var carry := int(s.scrap_carry) + units
		got_scrap += carry / every
		s.scrap_carry = carry % every
	shells += value
	scrap += got_scrap
	stats.earned_net += value
	stats.scrap_total += got_scrap
	return {"units": units, "shells": value, "scrap": got_scrap}


func idle_total_stored() -> int:
	var n := 0
	for d: Dictionary in idle_defs():
		if idle_unlocked(d.id):
			n += int(_idle_state(d.id).stored)
	return n


# Fishing-net shorthands (the first idle generator).
func net_seconds_per_fish() -> int:
	return idle_seconds("net")


func net_capacity() -> int:
	return idle_capacity("net")


func unlock_net(now: int) -> void:
	idle_unlock("net", now, true)


func net_advance(now: int) -> void:
	idle_advance_all(now)


func net_seconds_to_next() -> int:
	return idle_seconds_to_next("net")


func net_claim(now: int) -> int:
	return int(idle_claim("net", now).units)


# --- Serialization ----------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"shells": shells,
		"scrap": scrap,
		"objectives_done": objectives_done.duplicate(),
		"valves": valves.duplicate(),
		"decor": decor.duplicate(),
		"gadgets": gadgets.duplicate(),
		"items": items.duplicate(),
		"beacons": beacons.duplicate(true),
		"levels": levels.duplicate(),
		"stats": stats.duplicate(),
		"treasures": treasures.duplicate(),
		"discoveries": discoveries.duplicate(),
		"artifacts": artifacts.duplicate(),
		"goals_done": goals_done.duplicate(),
		"goal_ready_visits": goal_ready_visits.duplicate(),
		"delayed_seen": delayed_seen.duplicate(),
		"journal": journal.duplicate(true),
		"flags": flags.duplicate(),
		"seen_story": seen_story.duplicate(),
		"humor_seen": humor_seen.duplicate(),
		"humor_pending": humor_pending.duplicate(),
		"idle": idle.duplicate(true),
		"prefs": prefs.duplicate(),
		"dailies": dailies.duplicate(true),
		"calendar_claims": calendar_claims.duplicate(),
		"achievements": achievements.duplicate(true),
		"dive": dive,
	}


static func from_dict(d: Dictionary) -> Progress:
	var p := Progress.new()
	d = migrate(d)
	p.world_seed = _safe_int(d.get("world_seed", p.world_seed))
	p.shells = maxi(0, _safe_int(d.get("shells", 0)))
	p.scrap = maxi(0, _safe_int(d.get("scrap", 0)))
	p.objectives_done = _arr(d, "objectives_done")
	p.decor = _arr(d, "decor")
	for v: Variant in _arr(d, "valves"):
		if _is_number(v) and _safe_int(v) >= 0 and _safe_int(v) < WorldModel.VALVES.size() and not p.valves.has(_safe_int(v)):
			p.valves.append(_safe_int(v))
	var gadgets_d: Variant = d.get("gadgets", {})
	if gadgets_d is Dictionary:
		for k: String in p.gadgets:
			p.gadgets[k] = gadgets_d.get(k, false) == true
	_merge_ints(p.items, d.get("items", {}))
	for b: Variant in _arr(d, "beacons"):
		if b is Array and b.size() == 2 and _is_number(b[0]) and _is_number(b[1]) and WorldModel.in_bounds(_safe_int(b[0]), _safe_int(b[1])):
			p.add_beacon(Vector2i(_safe_int(b[0]), _safe_int(b[1])))
	_merge_ints(p.levels, d.get("levels", {}))
	for k: String in p.levels:
		p.levels[k] = clampi(p.levels[k], 1, MAX_LEVEL)
	_merge_ints(p.stats, d.get("stats", {}))
	p.treasures = _arr(d, "treasures")
	p.discoveries = _arr(d, "discoveries")
	p.artifacts = _arr(d, "artifacts")
	p.goals_done = _arr(d, "goals_done")
	p.delayed_seen = _arr(d, "delayed_seen")
	p.journal = _arr(d, "journal")
	p.flags = _arr(d, "flags")
	p.seen_story = _arr(d, "seen_story")
	p.humor_seen = _arr(d, "humor_seen")
	p.humor_pending = _arr(d, "humor_pending")
	p.calendar_claims = _arr(d, "calendar_claims")
	var visits: Variant = d.get("goal_ready_visits", {})
	if visits is Dictionary:
		for key: Variant in visits:
			if key is String:
				p.goal_ready_visits[key] = maxi(0, _safe_int(visits[key]))
	var idle_d: Variant = d.get("idle", {})
	if idle_d is Dictionary:
		for definition: Dictionary in idle_defs():
			var saved: Variant = idle_d.get(definition.id, {})
			if not saved is Dictionary:
				continue
			var state := p._idle_state(definition.id)
			for k: String in state:
				if saved.has(k):
					state[k] = (saved[k] == true) if k == "unlocked" else maxi(0, _safe_int(saved[k]))
			state.level = clampi(_safe_int(state.level), 1, _safe_int(definition.max_level)) if state.unlocked else 0
			state.stored = mini(_safe_int(state.stored), p.idle_capacity(definition.id)) if state.unlocked else 0
			state.remainder = mini(_safe_int(state.remainder), p.idle_seconds(definition.id) - 1)
	var prefs_d: Variant = d.get("prefs", {})
	if prefs_d is Dictionary:
		for k: String in p.prefs:
			if prefs_d.has(k):
				p.prefs[k] = prefs_d[k] if prefs_d[k] is bool else p.prefs[k]
	var dailies_d: Variant = d.get("dailies", {})
	if dailies_d is Dictionary:
		p.dailies = {"date": _safe_string(dailies_d.get("date", "")), "max_date": _safe_string(dailies_d.get("max_date", "")), "tasks": [], "history": {}}
		var tasks: Variant = dailies_d.get("tasks", [])
		if tasks is Array:
			for t: Variant in tasks:
				if not t is Dictionary or not t.get("id") is String:
					continue
				var definition := Dailies.def(t.id)
				if definition.is_empty() or p.dailies.tasks.any(func(existing: Dictionary) -> bool: return existing.id == t.id):
					continue
				p.dailies.tasks.append({"id": t.id, "progress": clampi(_safe_int(t.get("progress", 0)), 0, int(definition.target)), "claimed": t.get("claimed", false) == true})
		var history: Variant = dailies_d.get("history", {})
		if history is Dictionary:
			for key: Variant in history:
				if key is String:
					p.dailies.history[key] = clampi(_safe_int(history[key]), 0, Dailies.COUNT)
	var ach_d: Variant = d.get("achievements", {})
	if ach_d is Dictionary:
		for k: String in ["unlocked", "pending_sync"]:
			if ach_d.get(k, null) is Array:
				p.achievements[k] = _strings(ach_d[k])
	var dive_d: Variant = d.get("dive", null)
	p.dive = _safe_dive(dive_d)
	return p


static func _arr(d: Dictionary, key: String) -> Array:
	var v: Variant = d.get(key, [])
	if key == "journal":
		var entries: Array = []
		if v is Array:
			for entry: Variant in v:
				if entry is Dictionary and entry.get("id") is String and entry.get("title") is String and entry.get("text") is String:
					entries.append(entry.duplicate())
		return entries
	if key in ["valves", "beacons"]:
		return v.duplicate(true) if v is Array else []
	return _strings(v)


static func _merge_ints(target: Dictionary, source: Variant) -> void:
	if not source is Dictionary:
		return
	for k: String in target:
		if source.has(k):
			target[k] = _safe_int(source[k])


## One explicit function per schema step keeps future migrations independent.
static func migrate(source: Dictionary) -> Dictionary:
	var data := source.duplicate(true)
	if _safe_int(data.get("schema_version", 1), 1) == 1:
		_migrate_v1(data)
	return data


static func _migrate_v1(data: Dictionary) -> void:
	var old: Variant = data.get("net", {})
	if old is Dictionary:
		var migrated: Dictionary = old.duplicate()
		migrated["level"] = 1 + _safe_int(old.get("capacity_level", 0)) + _safe_int(old.get("efficiency_level", 0)) if old.get("unlocked", false) == true else 0
		data["idle"] = {"net": migrated}
	data["schema_version"] = 2


static func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


static func _safe_int(value: Variant, fallback: int = 0) -> int:
	return clampi(int(value), 0, 2147483647) if _is_number(value) else fallback


static func _safe_string(value: Variant) -> String:
	return value if value is String else ""


static func _strings(value: Variant) -> Array:
	var result: Array = []
	if value is Array:
		for entry: Variant in value:
			if entry is String and not result.has(entry):
				result.append(entry)
	return result


static func _safe_dive(value: Variant) -> Variant:
	if not value is Dictionary:
		return null
	for key: String in ["x", "y", "oxygen", "crab_phase", "max_depth", "elapsed"]:
		if value.has(key) and not _is_number(value[key]):
			return null
	var result: Dictionary = value.duplicate(true)
	result["facing"] = str(value.get("facing", "right")) if value.get("facing", "right") in ["left", "right", "up", "down"] else "right"
	result["cargo"] = []
	if value.get("cargo") is Array:
		for item: Variant in value.cargo:
			if not item is Dictionary or not item.get("kind") is String:
				continue
			var clean := {"kind": item.kind, "value": _safe_int(item.get("value", 0))}
			for key: String in ["id", "name", "text"]:
				clean[key] = _safe_string(item.get(key, ""))
			result.cargo.append(clean)
	return result
