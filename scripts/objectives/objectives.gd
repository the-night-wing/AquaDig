class_name Objectives
extends RefCounted
## Optional expedition objectives fed by domain events (not UI clicks).
## Each pays its reward exactly once; repeats and reloads can't duplicate it.


static func all() -> Array:
	var data: Variant = Content.load_json("res://data/objectives.json")
	return data if data is Array else []


## The next few unfinished objectives, in list order.
static func active(p: Progress, count: int = 2) -> Array:
	var out: Array = []
	for o: Dictionary in all():
		if not p.objectives_done.has(o.id):
			out.append(o)
			if out.size() >= count:
				break
	return out


## Applies an event; returns the objectives it completed (rewards already granted).
static func handle(p: Progress, event: String, data: Dictionary = {}) -> Array:
	var done: Array = []
	for o: Dictionary in all():
		if o.get("event", "") != event or p.objectives_done.has(o.id):
			continue
		if not _matches(o, data):
			continue
		p.objectives_done.append(o.id)
		var reward := int(o.get("reward", 0))
		p.shells += reward
		p.stats.earned_objectives += reward
		done.append(o)
	return done


static func _matches(o: Dictionary, data: Dictionary) -> bool:
	if o.has("key") and data.get("key", "") != o.key:
		return false
	if o.has("min_ore") and int(data.get("ore", 0)) < int(o.min_ore):
		return false
	if o.has("min_depth") and int(data.get("depth", 0)) < int(o.min_depth):
		return false
	if o.has("min_oxygen") and float(data.get("oxygen", 0.0)) < float(o.min_oxygen):
		return false
	if o.get("no_damage", false) and not data.get("no_damage", false):
		return false
	if o.has("min") and int(data.get("total", 0)) < int(o.min):
		return false
	return true
