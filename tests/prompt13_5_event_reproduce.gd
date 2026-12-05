extends "res://tests/prompt6_1_smoke.gd"

func run_checks() -> void:
	await setup_mart()
	var day: DayManager = mart.get_node("DayManager")
	day.set_physics_process(false)
	day.timeline_enabled = true
	day.shift_elapsed_seconds = 150 # 23:00: actual Day 1 schedule.
	day._tick_timeline()
	check(day.intro_states.drunk == "ACTIVE", "scheduled Drunk appears at 23:00")
	day.shift_elapsed_seconds = 375 # 00:30: actual Day 1 schedule.
	day._tick_timeline()
	var pairs: Array = mart.get_node("LostFamilies").pairs
	check(day.intro_states.family == "ACTIVE" and pairs.size() == 1, "scheduled Lost Child coexists with unresolved Drunk")
	var child: LostChild = pairs[0].child
	check(await reunite_at(child, Vector3(0, 0.65, 0.7)), "real drop triggers reunion")
	var parent: LostParent = child.parent_npc
	# Keep the resolved family physically present to isolate scheduler behavior.
	parent.set_physics_process(false)
	day.shift_elapsed_seconds = 600 # 02:00: scheduled Thief entry.
	day._tick_timeline()
	var thief_entered: bool = day.intro_states.thief == "ACTIVE" and mart.get_node("Thieves").get_children().any(func(actor): return actor is ThiefCustomer)
	print("EVENT135 THIEF clock=", day.clock_text(), " state=", day.intro_states.thief, " active=", day.active_event_count(), " reunion=", child.reunited)
	check(thief_entered, "reunited family physical exit does not block scheduled Thief")
	await frames(1800) # Let the no-stock Thief follow its real exit path.
	day.shift_elapsed_seconds = 900 # 04:00: scheduled KING RAT.
	day._tick_timeline()
	print("EVENT135 BOSS clock=", day.clock_text(), " family=", day.intro_states.family, " thief=", day.intro_states.thief, " boss=", day.automatic_bosses)
	check(day.intro_states.boss == "ACTIVE" and day.automatic_bosses == 1, "resolved family and earlier events do not block scheduled KING RAT")
	print("Prompt 13.5 scheduler reproduction completed; failures: ", failures)
	quit(1 if failures else 0)
