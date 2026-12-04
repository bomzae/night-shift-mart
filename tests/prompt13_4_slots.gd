extends "res://tests/prompt4_smoke.gd"

func run_checks() -> void:
	await setup_mart()
	var day: DayManager = mart.get_node("DayManager")
	day.set_physics_process(false)
	day.timeline_enabled = true
	day.shift_elapsed_seconds = 150
	var drunks = mart.get_node("Drunks")
	var drunk: DrunkCustomer = drunks.spawn_drunk()
	day.intro_states.drunk = "ACTIVE"
	day._intro_actors.drunk = weakref(drunk)
	check(day.introduction_event_count() == 1 and day.active_event_count() == 1,"actor diagnostic does not own an exclusive scheduler slot")
	day.shift_elapsed_seconds = day.shift_duration_seconds * 4.1 / 8
	day._tick_introduction()
	check(day.intro_spawn_attempts.has("family") and day.intro_spawn_attempts.has("thief"),"unresolved Drunk does not block later event attempts")
	check(is_instance_valid(drunk) and drunks.drunks_removed == 0,"unresolved actor remains in world without fake completion")
	check(is_instance_valid(drunk) and drunk.is_physics_processing(),"unresolved drunk still simulates normally")
	check(day.event_banner.description.text.contains("출구"),"first drunk guidance states exit goal")
	await place(drunk,drunks.get_node("ExitRemovalZone").global_position)
	await frames(5)
	check(not is_instance_valid(drunk) and drunks.drunks_removed == 1,"late physical exit resolves once after slot release")
	day.introduction_event_count()
	check(day._drunk_slots.is_empty() and drunks.drunks_removed == 1,"resolved Drunk is pruned from actor diagnostics")
	quit(1 if failures else 0)
