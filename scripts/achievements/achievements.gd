class_name Achievements
extends RefCounted
## Local, authoritative achievement registry. Unlocks are derived from game
## state and lifetime counters (never from UI clicks), happen once, and are
## queued for an optional platform sync (Google Play Games later, see P7).


static func catalog() -> Array:
	var data: Variant = Content.load_json("res://data/achievements.json")
	return data if data is Array else []


## Current progress value and target for incremental display.
static func progress_of(p: Progress, a: Dictionary) -> Vector2i:
	if a.has("stat"):
		return Vector2i(int(p.stats.get(a.stat, 0)), int(a.min))
	if a.has("idle_built"):
		return Vector2i(p.idle_built(), int(a.idle_built))
	if a.has("idle_lifetime"):
		return Vector2i(int(p._idle_state(a.idle_lifetime).lifetime), int(a.get("min", 1)))
	if a.has("net_lifetime"):
		return Vector2i(int(p.net.lifetime), int(a.net_lifetime))
	if a.has("decor"):
		return Vector2i(p.decor.size(), int(a.decor))
	if a.has("discoveries"):
		return Vector2i(p.discoveries.size(), int(a.discoveries))
	if a.has("goal"):
		return Vector2i(1 if p.goals_done.has(a.goal) else 0, 1)
	if a.has("flag"):
		return Vector2i(1 if p.has_flag(a.flag) else 0, 1)
	return Vector2i(0, 1)


static func is_met(p: Progress, a: Dictionary) -> bool:
	var v := progress_of(p, a)
	return v.x >= v.y


## Unlocks everything newly satisfied; returns the newly unlocked entries.
static func check(p: Progress) -> Array:
	var fresh: Array = []
	var unlocked: Array = p.achievements.unlocked
	for a: Dictionary in catalog():
		if unlocked.has(a.key) or not is_met(p, a):
			continue
		unlocked.append(a.key)
		if not p.achievements.pending_sync.has(a.key):
			p.achievements.pending_sync.append(a.key)
		fresh.append(a)
	return fresh


## Pushes queued unlocks through the platform adapter; each key leaves the queue
## only after the platform confirms, so offline unlocks sync later, at most once.
static func sync(p: Progress, platform: PlatformAchievements) -> int:
	if platform == null or not platform.is_available():
		return 0
	var sent := 0
	for key: String in p.achievements.pending_sync.duplicate():
		if platform.unlock(key):
			p.achievements.pending_sync.erase(key)
			sent += 1
	return sent
