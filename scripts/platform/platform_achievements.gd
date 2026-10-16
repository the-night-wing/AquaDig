class_name PlatformAchievements
extends RefCounted
## Adapter between the local achievement registry and a store platform.
## This base class is the desktop/editor no-op: it reports "unavailable", so
## unlocks simply wait in the local sync queue. An Android Play Games adapter
## (P7) will subclass this and map keys via data/play_achievement_ids.json.


func is_available() -> bool:
	return false


## Returns true once the platform has accepted the unlock.
func unlock(_key: String) -> bool:
	return false


func show_ui() -> void:
	pass


static func platform_id(key: String) -> String:
	var ids: Variant = Content.load_json("res://data/play_achievement_ids.json")
	return str(ids.get(key, "")) if ids is Dictionary else ""
