extends "res://tests/prompt4_smoke.gd"

func run_checks() -> void:
	await setup_mart()
	var day: DayManager = mart.get_node("DayManager")
	var banner: EventBanner = day.event_banner
	day.set_physics_process(false)
	manager.spawning_enabled = false
	day.timeline_enabled = true
	day.shift_elapsed_seconds = day.shift_duration_seconds / 8.0
	day._tick_timeline()
	check(day.automatic_events == 1 and day.intro_states.drunk == "ACTIVE", "23:00 scheduled Drunk spawns once")
	check(banner.current == &"drunk" and banner.description.visible, "Drunk introduction remains explanatory")
	day.shift_elapsed_seconds = day.shift_duration_seconds * 2.5 / 8.0
	day._tick_timeline()
	check(day.automatic_events == 2 and day.intro_states.family == "ACTIVE", "00:30 Lost Child spawns with Drunk unresolved")
	check(banner.pending.has(&"family"), "simultaneous event notices queue behind the current banner")
	day.shift_elapsed_seconds = day.shift_duration_seconds * 4.0 / 8.0
	day._tick_timeline()
	var thieves := mart.get_node("Thieves")
	var thief_present := false
	for candidate in thieves.get_children():
		if candidate is ThiefCustomer: thief_present = true
	check(day.automatic_events == 3 and day.intro_states.thief == "ACTIVE" and thief_present, "02:00 Thief enters independently; theft notice remains tied to pickup")
	check(banner.current != &"thief" and not banner.pending.has(&"thief"), "Thief browsing does not reveal its identity")
	day.shift_elapsed_seconds = day.shift_duration_seconds * 6.0 / 8.0
	day._tick_timeline()
	check(day.automatic_bosses == 1 and day.intro_states.boss == "ACTIVE", "04:00 KING RAT spawns alongside unresolved events")
	check(day._intro_step == 4 and day.active_event_count() >= 3, "all scheduled event actors coexist without an exclusive slot")
	check(day.introduction_event_count() >= 3 and (banner.pending.has(&"boss") or banner.current == &"boss"), "notice queue does not block due event creation")
	var attempts := day.intro_spawn_attempts.duplicate()
	day.rewind_hour()
	day.shift_elapsed_seconds = day.shift_duration_seconds * 6.0 / 8.0
	day._tick_timeline()
	check(day.intro_spawn_attempts == attempts and day.automatic_bosses == 1, "rewind and replay never duplicates an event")
	day.shift_elapsed_seconds = day.shift_duration_seconds
	day.set_physics_process(true)
	await frames(1)
	check(day.state == DayManager.State.ENDING and day.clock_text() == "06:00", "06:00 immediately starts closing despite unresolved events")
	await frames(140)
	check(day.state == DayManager.State.RESULT and day.result.time == "06:00", "unresolved event actors do not defer Day Result")
	day.confirm_result()
	manager.spawning_enabled = false
	day.timeline_enabled = false
	day.set_physics_process(false)
	check(day.day_number == 2 and day.clock_text() == "22:00" and day._intro_step == 0, "Day 2 resets once-per-day event state")
	print("Prompt 13.1 events updated for independent schedule; failures: ", failures)
	quit(1 if failures else 0)
