class_name Humor
extends RefCounted
## Picks humorous events from data/humor.en.json. Effects are always gentle:
## small shell gifts or cosmetic home flags, never penalties.

const AWAY_NEWS_CHANCE := 0.6


## News that "happened while you were in the depths". Returns {} or {id, lines}.
static func pick_away_news(p: Progress, rng: RandomNumberGenerator) -> Dictionary:
	var data := Content.humor()
	if not p.humor_pending.is_empty():
		var fid: String = p.humor_pending.pop_front()
		var follow: Dictionary = data.get("followups", {}).get(fid, {})
		if not follow.is_empty():
			_apply(p, follow, data)
			return {"id": fid, "lines": follow.get("lines", [])}
	if rng.randf() > AWAY_NEWS_CHANCE:
		return {}
	var pool: Array = []
	for e: Dictionary in data.get("away_news", []):
		if _eligible(p, e) and not p.humor_seen.has(e.id):
			pool.append(e)
	if pool.is_empty():
		# Everything repeatable has been seen: start the cycle again (one-offs stay seen).
		var keep: Array = []
		for e: Dictionary in data.get("away_news", []):
			if e.get("once", false) and p.humor_seen.has(e.id):
				keep.append(e.id)
		p.humor_seen = keep
		for e: Dictionary in data.get("away_news", []):
			if _eligible(p, e) and not p.humor_seen.has(e.id):
				pool.append(e)
	if pool.is_empty():
		return {}
	var pick: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	p.humor_seen.append(pick.id)
	_apply(p, pick, data)
	return {"id": pick.id, "lines": pick.get("lines", [])}


static func radio_line(p: Progress, rng: RandomNumberGenerator, avoid_text: String = "") -> Dictionary:
	var pool: Array = []
	for line: Dictionary in Content.humor().get("radio", []):
		if line.has("requires_flag") and not p.has_flag(line.requires_flag):
			continue
		if line.get("text", "") != avoid_text:
			pool.append(line)
	if pool.is_empty():
		return {}
	return pool[rng.randi_range(0, pool.size() - 1)]


static func rescue_line(rng: RandomNumberGenerator) -> Dictionary:
	var pool: Array = Content.humor().get("rescue", [])
	if pool.is_empty():
		return {"speaker": "Old Brine", "text": "Rescued. Kitten safe."}
	return pool[rng.randi_range(0, pool.size() - 1)]


## A curio item for cargo; prefers ones not yet in the scrapbook.
static func random_curio(p: Progress, rng: RandomNumberGenerator, also_avoid: Array = []) -> Dictionary:
	var all: Array = Content.humor().get("curios", [])
	var fresh: Array = []
	for c: Dictionary in all:
		if not p.discoveries.has(c.id) and not also_avoid.has(c.id):
			fresh.append(c)
	var pool := fresh if not fresh.is_empty() else all
	if pool.is_empty():
		return {"id": "junk", "name": "Mysterious junk", "value": 5, "text": "Nobody knows."}
	return pool[rng.randi_range(0, pool.size() - 1)]


static func _eligible(p: Progress, e: Dictionary) -> bool:
	if int(p.stats.dives) < int(e.get("min_dives", 0)):
		return false
	if e.has("requires_idle") and not p.idle_unlocked(e.requires_idle):
		return false
	if e.has("requires_flag") and not p.has_flag(e.requires_flag):
		return false
	if e.has("requires_not_goal") and p.goals_done.has(e.requires_not_goal):
		return false
	return true


static func _apply(p: Progress, e: Dictionary, _data: Dictionary) -> void:
	var fx: Dictionary = e.get("effect", {})
	if fx.has("shells"):
		var gift := maxi(0, int(fx.shells))
		p.shells += gift
		p.stats.earned_events += gift
	if fx.has("flag"):
		p.set_flag(fx.flag)
	if e.has("followup") and not p.humor_pending.has(e.followup):
		p.humor_pending.append(e.followup)
