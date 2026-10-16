class_name Progress
extends RefCounted
## Durable meta-progression: shells, upgrades, family goals, fishing net,
## scrapbook and stats. Pure data + rules; no rendering, no autoload access.

const SCHEMA_VERSION := 1
const MAX_LEVEL := 15

## Fishing net (initial tuning from the design doc).
const FISH_VALUE := 6
const NET_SECONDS_PER_FISH := [1200, 900]
const NET_CAPACITY := [6, 10]
const NET_MAX_OFFLINE := 4 * 3600
const NET_UPGRADE_COST := {"capacity": 120, "efficiency": 200}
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
var net := {"unlocked": false, "capacity_level": 0, "efficiency_level": 0, "stored": 0, "remainder": 0, "last_utc": 0, "lifetime": 0}
var prefs := {"sfx": true, "music": true, "reduced_shake": false, "story": true}
## Optional daily Harbor Board: {date, max_date, tasks: [{id, progress, claimed}]}.
var dailies: Dictionary = {}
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


# --- Fishing net ------------------------------------------------------------

func net_seconds_per_fish() -> int:
	return NET_SECONDS_PER_FISH[clampi(net.efficiency_level, 0, 1)]


func net_capacity() -> int:
	return NET_CAPACITY[clampi(net.capacity_level, 0, 1)]


func unlock_net(now: int) -> void:
	if net.unlocked:
		return
	net.unlocked = true
	net.stored = 0
	net.remainder = 0
	net.last_utc = now


## Accrues capped offline production exactly once. A backward clock awards nothing
## and keeps the old reference so the same interval can't be counted twice.
func net_advance(now: int) -> void:
	if not net.unlocked:
		return
	var last: int = net.last_utc
	if now <= last:
		return
	var cap := net_capacity()
	var elapsed := clampi(now - last, 0, NET_MAX_OFFLINE)
	net.last_utc = now
	if net.stored >= cap:
		net.remainder = 0
		return
	var spf := net_seconds_per_fish()
	var total: int = int(net.remainder) + elapsed
	var added := mini(total / spf, cap - int(net.stored))
	net.stored += added
	if net.stored >= cap:
		net.remainder = 0
	else:
		net.remainder = total % spf


## Seconds until the next fish, or -1 when full/locked.
func net_seconds_to_next() -> int:
	if not net.unlocked or net.stored >= net_capacity():
		return -1
	return net_seconds_per_fish() - int(net.remainder)


## Claims and sells stored fish. Returns fish claimed (0 on repeat claims).
func net_claim(now: int) -> int:
	net_advance(now)
	var fish: int = net.stored
	if fish <= 0:
		return 0
	var was_full: bool = fish >= net_capacity()
	net.stored = 0
	if was_full:
		net.remainder = 0
	net.lifetime += fish
	var value := fish * FISH_VALUE
	shells += value
	stats.earned_net += value
	return fish


func net_upgrade_available(kind: String) -> bool:
	var key := kind + "_level"
	return net.unlocked and net.has(key) and int(net[key]) < 1


func buy_net_upgrade(kind: String, now: int) -> bool:
	if not net_upgrade_available(kind):
		return false
	var cost: int = NET_UPGRADE_COST[kind]
	if shells < cost:
		return false
	net_advance(now)
	shells -= cost
	stats.spent_gear += cost
	net[kind + "_level"] = 1
	return true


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
		"net": net.duplicate(),
		"prefs": prefs.duplicate(),
		"dailies": dailies.duplicate(true),
		"achievements": achievements.duplicate(true),
		"dive": dive,
	}


static func from_dict(d: Dictionary) -> Progress:
	var p := Progress.new()
	p.world_seed = int(d.get("world_seed", p.world_seed))
	p.shells = maxi(0, int(d.get("shells", 0)))
	p.scrap = maxi(0, int(d.get("scrap", 0)))
	p.objectives_done = _arr(d, "objectives_done")
	p.decor = _arr(d, "decor")
	for v: Variant in _arr(d, "valves"):
		if not p.valves.has(int(v)):
			p.valves.append(int(v))
	var gadgets_d: Variant = d.get("gadgets", {})
	if gadgets_d is Dictionary:
		for k: String in p.gadgets:
			p.gadgets[k] = bool(gadgets_d.get(k, false))
	_merge_ints(p.items, d.get("items", {}))
	for b: Variant in _arr(d, "beacons"):
		if b is Array and b.size() == 2:
			p.beacons.append([int(b[0]), int(b[1])])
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
	var visits: Variant = d.get("goal_ready_visits", {})
	if visits is Dictionary:
		p.goal_ready_visits = visits
	var net_d: Variant = d.get("net", {})
	if net_d is Dictionary:
		for k: String in p.net:
			if net_d.has(k):
				p.net[k] = bool(net_d[k]) if k == "unlocked" else int(net_d[k])
	var prefs_d: Variant = d.get("prefs", {})
	if prefs_d is Dictionary:
		for k: String in p.prefs:
			if prefs_d.has(k):
				p.prefs[k] = bool(prefs_d[k])
	var dailies_d: Variant = d.get("dailies", {})
	if dailies_d is Dictionary and dailies_d.get("tasks", null) is Array:
		p.dailies = dailies_d.duplicate(true)
		for t: Dictionary in p.dailies.tasks:
			t.progress = int(t.get("progress", 0))
			t.claimed = bool(t.get("claimed", false))
	var ach_d: Variant = d.get("achievements", {})
	if ach_d is Dictionary:
		for k: String in ["unlocked", "pending_sync"]:
			if ach_d.get(k, null) is Array:
				p.achievements[k] = ach_d[k].duplicate()
	var dive_d: Variant = d.get("dive", null)
	p.dive = dive_d if dive_d is Dictionary else null
	return p


static func _arr(d: Dictionary, key: String) -> Array:
	var v: Variant = d.get(key, [])
	return v.duplicate(true) if v is Array else []


static func _merge_ints(target: Dictionary, source: Variant) -> void:
	if not source is Dictionary:
		return
	for k: String in target:
		if source.has(k):
			target[k] = int(source[k])
