extends "res://tests/prompt4_smoke.gd"

func run_checks() -> void:
	await setup_mart()
	var day: DayManager = mart.get_node("DayManager")
	day.set_physics_process(false)
	day.timeline_enabled = true
	day.shift_duration_seconds = 1200
	day.shift_elapsed_seconds = day.shift_duration_seconds * 6.0 / 8.0
	day._tick_introduction()
	check(day.clock_text() == "04:00", "fixture retains production Day clock scale")
	for kind in ["drunk", "family", "thief", "boss"]:
		check(day.intro_states[kind] == "ACTIVE", "unresolved event spawns independently at scheduled time: " + kind)
	check(day.active_event_count() >= 3, "all four scheduled events coexist in the world")
	check(day.introduction_event_count() >= 3, "actor history is diagnostic and not an exclusive lease")
	check(mart.get_node("Drunks").drunks_removed == 0 and mart.get_node("LostFamilies").lost_children_found == 0, "independent scheduling does not fake event success")
	var attempts := day.intro_spawn_attempts.duplicate()
	day._tick_introduction()
	check(day.intro_spawn_attempts == attempts, "repeat tick does not duplicate successfully spawned actors")
	day.shift_elapsed_seconds = day.shift_duration_seconds
	day.set_physics_process(true)
	await frames(140)
	check(day.state == DayManager.State.RESULT and day.clock_text() == "06:00", "06:00 Result proceeds despite unresolved actors")
	day.confirm_result()
	check(day.day_number == 2 and day._event_slots.is_empty(), "Day 2 clears actor diagnostics")
	quit(1 if failures else 0)
