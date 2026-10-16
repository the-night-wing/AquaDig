extends SceneTree
## Calendar reward regressions, including missed visits and clock rollback.

const CALENDAR := preload("res://scripts/core/family_calendar.gd")
var _passed := 0
var _failed := 0


func _init() -> void:
	var p := Progress.new()
	var events := CALENDAR.month_events(2026, 10)
	check(events.size() == 4, "four dated monthly visits")
	var key: String = events[0].key
	check(CALENDAR.claim(p, key, "2026-10-04").is_empty(), "future visit cannot pay")
	check(not CALENDAR.claim(p, key, "2026-10-05").is_empty(), "visit pays on its date")
	check(p.shells == 10 and p.journal.size() == 1, "reward and memory granted")
	check(CALENDAR.claim(p, key, "2026-10-05").is_empty(), "repeat cannot pay")
	check(CALENDAR.claim(p, key, "2026-10-01").is_empty(), "rollback cannot pay")
	var restored := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(restored.calendar_claims == p.calendar_claims, "claim persists in save")
	check(CALENDAR.claim(restored, key, "2026-11-05").is_empty(), "reload and later date cannot repay")
	check(not CALENDAR.claim(restored, str(events[1].key), "2026-11-05").is_empty(), "missed visit remains available next month")
	var next := CALENDAR.month_events(2026, 11)
	check(not CALENDAR.claim(restored, str(next[0].key), "2026-11-05").is_empty(), "new month is a distinct occurrence")
	check(restored.shells == 30, "three separate visits pay exactly thirty")
	for bad: String in ["", "no-date:soup_night", "2026-13-05:soup_night", "2026-02-30:soup_night", "2026-10-05:unknown", "2026-10-06:soup_night", "2026-10-05:soup_night:extra"]:
		check(CALENDAR.claim(restored, bad, "2026-11-05").is_empty(), "malformed or unknown occurrence rejected: " + bad)
	check(CALENDAR.valid_date("2028-02-29") and not CALENDAR.valid_date("2026-02-29"), "leap dates validated")
	check(p.levels.drill == 1 and p.goals_done.is_empty(), "visits never force equipment or family spending")
	print("Calendar: %d checks passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(ok: bool, message: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		push_error(message)
