extends SceneTree
## Late family goals: chapter gates, explicit spending, memories and reloads.

var passed := 0
var failed := 0


func _init() -> void:
	var p := Progress.new()
	p.shells = 1000000
	p.scrap = 1000
	p.discoveries = ["a", "b", "c", "d", "e", "f", "g", "h"]
	p.artifacts.append("brass_compass")
	check(Content.goals().size() == 10, "ten family chapters")
	for goal: Dictionary in Content.goals():
		var id: String = goal.id
		if int(goal.get("requires", {}).get("depth_m", 0)) > 0:
			check(p.goal_state(id) == "active" and not p.complete_goal(id), "depth gate blocks " + id)
			p.stats.deepest_m = int(goal.requires.depth_m)
		if goal.get("requires", {}).has("flag"):
			check(not p.complete_goal(id), "finale waits for plug")
			p.set_flag(str(goal.requires.flag))
		var before := p.shells
		check(p.complete_goal(id) and p.shells == before - int(goal.cost), "explicit purchase " + id)
		check(not p.complete_goal(id), "no repeat spend " + id)
		check(not Content.lines("goal_complete/" + id).is_empty(), "completion dialogue " + id)
		if id in ["boat", "workshop", "greenhouse", "library", "homecoming"]:
			check(not Content.lines("goal_delayed/" + id).is_empty(), "gentle delayed dialogue " + id)
	var restored := Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(restored.goals_done.size() == 10 and restored.current_goal().is_empty(), "ten goals survive reload")
	check(restored.journal.size() == 10, "all family memories retained")
	print("Deep family: %d checks passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error(label)
