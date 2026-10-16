class_name Dailies
extends RefCounted
## Optional "Harbor Board": three small tasks per local calendar date.
## No streaks, no penalties. Tasks are picked deterministically from the date,
## refresh only when the date moves forward, and each pays at most once.

const COUNT := 3
const MAT_NAMES := {"sand": WorldModel.Mat.SAND, "rock": WorldModel.Mat.ROCK}


static func pool() -> Array:
	var data: Variant = Content.load_json("res://data/dailies.json")
	return data if data is Array else []


static func def(id: String) -> Dictionary:
	for d: Dictionary in pool():
		if d.id == id:
			return d
	return {}


## Ensures the board matches `date_key` ("YYYY-MM-DD"). A date earlier than one
## already seen (clock set back) keeps the current board instead of re-rolling.
static func refresh(p: Progress, date_key: String) -> bool:
	var b: Dictionary = p.dailies
	if b.get("date", "") == date_key:
		return false
	if str(b.get("max_date", "")) != "" and date_key < str(b.max_date):
		return false
	var eligible: Array = []
	for d: Dictionary in pool():
		if d.has("requires_idle") and not p.idle_unlocked(d.requires_idle):
			continue
		if int(p.stats.deepest_m) < int(d.get("min_deepest", 0)):
			continue
		eligible.append(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = date_key.hash()
	var tasks: Array = []
	while tasks.size() < COUNT and not eligible.is_empty():
		var d: Dictionary = eligible.pop_at(rng.randi_range(0, eligible.size() - 1))
		tasks.append({"id": d.id, "progress": 0, "claimed": false})
	p.dailies = {"date": date_key, "max_date": date_key, "tasks": tasks, "history": b.get("history", {})}
	return true


## Feeds a domain event; returns tasks that just became claimable.
static func handle(p: Progress, event: String, data: Dictionary = {}) -> Array:
	var ready: Array = []
	for t: Dictionary in p.dailies.get("tasks", []):
		var d := def(t.id)
		if d.is_empty() or d.event != event or t.claimed:
			continue
		var target := int(d.target)
		if int(t.progress) >= target or not _matches(d, data):
			continue
		t.progress = mini(target, int(t.progress) + int(data.get("amount", 1)))
		if int(t.progress) >= target:
			ready.append(d)
	return ready


static func claim(p: Progress, id: String) -> int:
	for t: Dictionary in p.dailies.get("tasks", []):
		if t.id != id or t.claimed:
			continue
		var d := def(id)
		if int(t.progress) < int(d.get("target", 1)):
			return 0
		t.claimed = true
		_stamp(p, str(p.dailies.get("date", "")))
		var reward := int(d.get("reward", 0))
		p.shells += reward
		p.stats.earned_objectives += reward
		return reward
	return 0


static func _matches(d: Dictionary, data: Dictionary) -> bool:
	if d.has("mat") and int(data.get("mat", -1)) != int(MAT_NAMES.get(d.mat, -2)):
		return false
	if d.has("min_oxygen") and float(data.get("oxygen", 0.0)) < float(d.min_oxygen):
		return false
	if d.has("min_depth") and int(data.get("depth", 0)) < int(d.min_depth):
		return false
	return true


## Calendar stamps: how many board tasks were claimed on each date (last ~6 weeks).
## Purely a keepsake; an empty day is just an empty day.
static func _stamp(p: Progress, date_key: String) -> void:
	if date_key == "":
		return
	var hist: Dictionary = p.dailies.get("history", {})
	hist[date_key] = int(hist.get(date_key, 0)) + 1
	var keys := hist.keys()
	keys.sort()
	while keys.size() > 42:
		hist.erase(keys.pop_front())
	p.dailies["history"] = hist


static func stamps(p: Progress, date_key: String) -> int:
	return int(p.dailies.get("history", {}).get(date_key, 0))
