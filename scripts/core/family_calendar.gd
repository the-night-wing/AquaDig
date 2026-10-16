extends RefCounted
## Optional monthly family visits. Past events stay available; no streaks or expiry.


static func definitions() -> Array:
	var data: Variant = Content.load_json("res://data/family_events.en.json")
	return data if data is Array else []


static func month_events(year: int, month: int) -> Array:
	var events: Array = []
	for definition: Dictionary in definitions():
		var event := definition.duplicate(true)
		event["date"] = "%04d-%02d-%02d" % [year, month, int(definition.day)]
		event["key"] = str(event.date) + ":" + str(event.id)
		events.append(event)
	return events


static func claim(p: Progress, event_key: String, today: String) -> Dictionary:
	var parts := event_key.split(":")
	if parts.size() != 2 or not valid_date(parts[0]) or not valid_date(today) or parts[0] > today:
		return {}
	var date := parts[0].split("-")
	for event: Dictionary in month_events(int(date[0]), int(date[1])):
		if event.key != event_key or p.calendar_claims.has(event_key):
			continue
		p.calendar_claims.append(event_key)
		var reward := maxi(0, int(event.reward))
		p.shells += reward
		p.stats.earned_events += reward
		p.add_journal("family_event_" + event_key, event.title, event.memory)
		return event
	return {}


static func valid_date(value: String) -> bool:
	if value.length() != 10 or value.substr(4, 1) != "-" or value.substr(7, 1) != "-":
		return false
	var parts := value.split("-")
	if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return false
	var year := int(parts[0])
	var month := int(parts[1])
	var day := int(parts[2])
	if year < 1970 or year > 9999 or month < 1 or month > 12 or day < 1 or day > 31:
		return false
	var month_days := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0):
		month_days[1] = 29
	return day <= int(month_days[month - 1])
