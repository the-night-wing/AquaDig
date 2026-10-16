class_name AndroidPlayGames
extends PlatformAchievements
## Google Play Games adapter. It only works once a Play Games plugin is
## installed and enabled (Gradle build; see docs/ANDROID_RELEASE_CHECKLIST.md).
## Without the plugin, or when the player isn't signed in, it reports
## "unavailable" and unlocks wait in the local queue. Nothing here can block
## or crash the offline game.
##
## TODO(P7, needs plugin): confirm the singleton and method names against the
## pinned godot-play-game-services release before shipping.

const SINGLETON_NAMES := ["GodotPlayGameServices", "GodotAndroidPlayGameServices"]

var _plugin: Object = null


func _init() -> void:
	for n: String in SINGLETON_NAMES:
		if Engine.has_singleton(n):
			_plugin = Engine.get_singleton(n)
			break


func is_available() -> bool:
	if _plugin == null:
		return false
	if _plugin.has_method("isAuthenticated"):
		return bool(_plugin.call("isAuthenticated"))
	return false


func unlock(key: String) -> bool:
	var id := PlatformAchievements.platform_id(key)
	if id == "" or not is_available() or not _plugin.has_method("unlockAchievement"):
		return false
	_plugin.call("unlockAchievement", id)
	return true


func show_ui() -> void:
	if is_available() and _plugin.has_method("showAchievements"):
		_plugin.call("showAchievements")
