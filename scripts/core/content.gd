class_name Content
extends RefCounted
## Read-only game content loaded from res://data JSON files (cached).

static var _cache: Dictionary = {}


static func load_json(path: String) -> Variant:
	if _cache.has(path):
		return _cache[path]
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if data == null:
		push_error("Content: failed to parse %s" % path)
	_cache[path] = data
	return data


static func goals() -> Array:
	var data: Variant = load_json("res://data/family_goals.json")
	return data if data is Array else []


static func deep_biomes() -> Array:
	var data: Variant = load_json("res://data/deep_biomes.json")
	return data if data is Array else []


static func goal(id: String) -> Dictionary:
	for g: Dictionary in goals():
		if g.get("id", "") == id:
			return g
	return {}


static func decorations() -> Array:
	var data: Variant = load_json("res://data/decorations.json")
	return data if data is Array else []


static func decoration(id: String) -> Dictionary:
	for d: Dictionary in decorations():
		if d.get("id", "") == id:
			return d
	return {}


static func humor() -> Dictionary:
	var data: Variant = load_json("res://data/humor.en.json")
	return data if data is Dictionary else {}


static func dialogue() -> Dictionary:
	var data: Variant = load_json("res://data/dialogue.en.json")
	return data if data is Dictionary else {}


## Dialogue lines for a key; supports "group/key" paths such as "goal_complete/lamp".
static func lines(key: String) -> Array:
	if key.begins_with("goal_complete/") or key.begins_with("goal_delayed/"):
		var extra: Variant = load_json("res://data/deep_family_dialogue.en.json")
		if extra is Dictionary and extra.get(key) is Array:
			return extra[key]
	var node: Variant = dialogue()
	for part in key.split("/"):
		if node is Dictionary and node.has(part):
			node = node[part]
		else:
			return []
	return node if node is Array else []
