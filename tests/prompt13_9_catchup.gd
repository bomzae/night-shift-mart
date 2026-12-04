extends "res://tests/fixture13_7.gd"

func tap_key(code: int) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	Input.parse_input_event(key)
	await frames(1)
	key = InputEventKey.new()
	key.physical_keycode = code
	Input.parse_input_event(key)
	await frames(1)

func run_checks() -> void:
	await starter_main()
	var day: DayManager = mart.get_node("DayManager")
	# Start away from the doorway so the normal Thief entrance is physically open.
	player.global_position = Vector3(0, 0.01, 20)
	check(day.shift_duration_seconds == 1200 and Engine.time_scale == 1, "debug time keys retain the default 1200 second Day")
	day.timeline_enabled = true
	var timeline: Array[String] = []
	day.event_started.connect(func(kind): timeline.append(String(kind)))
	mart.get_node("Thieves").thief_entered.connect(func(_actor): timeline.append("thief_entry"))
	for _hour in range(8): await tap_key(KEY_J)
	check(day.state == DayManager.State.ENDING and day.clock_text() == "06:00", "final J begins normal closing immediately at 06:00")
	check(day.intro_states.drunk == "ACTIVE" and day.intro_states.family == "ACTIVE" and day.intro_states.thief == "ACTIVE" and day.intro_states.boss == "ACTIVE", "all due events spawn despite unresolved earlier actors")
	check(day.automatic_events == 3 and day.automatic_bosses == 1 and day._intro_step == 4, "J catch-up dispatches the full schedule exactly once")
	check(timeline == ["drunk", "family", "thief_entry", "boss"], "scheduled event dispatch order is preserved while notifications remain theft-based")
	check(day.event_banner.current == &"drunk" and day.event_banner.pending.has(&"family") and day.event_banner.pending.has(&"boss"), "banner notices queue without gating event creation")
	await frames(150)
	check(day.state == DayManager.State.RESULT and day.result.time == "06:00", "queued notices and unresolved events cannot defer the result")
	check(day.result.children == 0 and mart.get_node("Drunks").drunks_removed == 0, "debug catch-up grants no fake resolution credit")
	var counts := day.intro_spawn_attempts.duplicate()
	day.confirm_result()
	check(day.day_number == 2 and day.clock_text() == "22:00" and day._event_slots.is_empty(), "Day 2 cleanup resets runtime event actors")
	check(day.intro_spawn_attempts.is_empty() and day.automatic_events == 0 and day.automatic_bosses == 0, "Day 2 resets once-per-day event flags")
	print("Prompt 13.10 debug catchup completed; previous intro counts: ", JSON.stringify(counts), " failures: ", failures)
	quit(1 if failures else 0)
