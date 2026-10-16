extends SceneTree
## M3 scenario estimator. Run headless with -s res://tests/pacing.gd.
## Scenario model, not observed play telemetry or route simulation.
const MOVE := 0.14
const BREAK := 0.08
const SOLID_SHARE := 0.65
const BANDS := [
	{"name":"Deep Quiet","rows":80,"ores":[[55,0.05],[120,0.03],[18,0.04]],"drill":1.05,"hours":1.5},
	{"name":"Abyssal Plain","rows":400,"ores":[[200,0.035],[55,0.05],[120,0.015],[18,0.03]],"drill":1.20,"hours":2.0},
	{"name":"Magma Vents","rows":600,"ores":[[320,0.035],[55,0.04],[200,0.02]],"drill":1.55,"hours":4.0},
	{"name":"Sunken Kingdom","rows":800,"ores":[[420,0.02],[55,0.06],[320,0.02]],"drill":1.25,"hours":5.0},
	{"name":"Trench","rows":1000,"ores":[[700,0.03],[320,0.02],[200,0.03]],"drill":2.26,"hours":6.0},
	{"name":"Bottom of Everything","rows":996,"ores":[[1200,0.02],[700,0.03]],"drill":2.50,"hours":6.5},
]
const LEVELS := [1,4,8,12,15]
const CHAPTER_BOUND := 7.0

func _initialize() -> void:
	var store: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/store.json"))
	var upgrade_shells := _upgrade_shells(store)
	var upgrade_scrap := _upgrade_scrap(store)
	var gadget_cost := 0
	for d: Dictionary in store.gadgets.values():
		gadget_cost += int(d.cost)
	var stock_cost := 12 * int(store.supplies.bomb.cost) + 6 * int(store.supplies.beacon.cost) + 6 * int(store.supplies.air.cost)
	print("PACING SCENARIO (not observed telemetry)")
	print("Max upgrades: %d shells, %d scrap; gadgets: %d shells; optional full supply stock: %d shells" % [upgrade_shells, upgrade_scrap, gadget_cost, stock_cost])
	print("All maxed upgrades + gadgets + supply stock: %d shells" % [upgrade_shells + gadget_cost + stock_cost])
	print("Oxygen and modeled mixed Magma down/up range:")
	for level: int in LEVELS:
		var oxygen := _oxygen(level)
		var row_cost := MOVE + SOLID_SHARE * 1.55 / _speed(level) + BREAK * SOLID_SHARE + MOVE
		print("  tank Lv %d: %d s; about %d rows" % [level, oxygen, int(floor(oxygen / row_cost))])
	print("Solid drill time by material tier (before level speed):")
	for tier: int in [1,3,4,6,9,12]:
		print("  tier %d representative mean: %.2f s" % [tier, _tier_time(tier)])
	var total_hours := 0.0
	var gate_hours := 0.0
	print("Band | ore shells/full 18-slot hold | gross shells/hour | time")
	for i in BANDS.size():
		var b: Dictionary = BANDS[i]
		var chance := 0.0
		var tile_value := 0.0
		for ore: Array in b.ores:
			chance += float(ore[1])
			tile_value += float(ore[0]) * float(ore[1])
		var hold := int(round(18.0 * tile_value / chance))
		var hours: float = b.hours
		total_hours += hours
		print("%s | %d | %d | %.1f h" % [b.name, hold, hold, hours])
		_assert(chance > 0.0 and hold > 0, "ore value expected")
		_assert(hours <= CHAPTER_BOUND, "%s chapter exceeds bound" % b.name)
		if i in [1,2,3,4]:
			gate_hours += hours
			_assert(gate_hours <= CHAPTER_BOUND, "floor chapter exceeds bound")
			gate_hours = 0.0
	_assert(absf(total_hours - 25.0) < 0.01, "scenario target changed")
	print("Time to row 3996: %.1f active hours; each floor chapter <= %.1f h" % [total_hours, CHAPTER_BOUND])
	print("ACCESS LIMIT: rows 600/1200/2000/3000 require bombs. Cable return is assumed; affordability does not prove route safety.")
	print("PASS: pacing bounds")

func _upgrade_shells(store: Dictionary) -> int:
	var total := 0
	for key: String in ["drill","oxygen","cargo","hull"]:
		var d: Dictionary = store.upgrades[key]
		for level in range(1, int(d.max)):
			total += int(round(float(d.base) * pow(level, float(d.exp))))
	return total

func _upgrade_scrap(store: Dictionary) -> int:
	var total := 0
	for key: String in ["drill","oxygen","cargo","hull"]:
		var d: Dictionary = store.upgrades[key]
		for level in range(1, int(d.max)):
			total += int(round(float(d.scrap) * pow(level - 1, float(d.scrap_exp))))
	return total

func _oxygen(level: int) -> int:
	return 100 + (mini(level,4) - 1) * 65 + maxi(0,level - 4) * 85

func _speed(level: int) -> float:
	return 1.0 + float(mini(level,4) - 1) * 1.6 + float(maxi(0,level - 4)) * 1.2

func _tier_time(tier: int) -> float:
	match tier:
		1: return 1.05
		3: return 1.20
		4: return 1.25
		6: return 1.55
		9: return 2.26
		12: return 2.50
	return 0.78

func _assert(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		quit(1)
