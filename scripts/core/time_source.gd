class_name TimeSource
extends RefCounted
## Injectable UTC clock so offline production can be tested deterministically.

## When >= 0 this fixed value is returned instead of the system clock (tests).
var fixed_utc := -1


func now_utc() -> int:
	if fixed_utc >= 0:
		return fixed_utc
	return int(Time.get_unix_time_from_system())


## When non-empty, returned instead of the real local date (tests).
var fixed_date := ""


## Local calendar date "YYYY-MM-DD" for the optional daily board.
func local_date_key() -> String:
	if fixed_date != "":
		return fixed_date
	return Time.get_date_string_from_system(false)
