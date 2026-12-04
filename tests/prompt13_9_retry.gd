extends "res://tests/prompt4_smoke.gd"

func run_checks() -> void:
	await setup_mart()
	var day: DayManager = mart.get_node("DayManager")
	day.timeline_enabled = true
	day.set_physics_process(false)
	# Earlier daily entries are marked as already completed to isolate the real Thief entrance retry.
	day.intro_states.drunk = "RESOLVED"
	day.intro_states.family = "RESOLVED"
	day._intro_step = 2
	day.shift_elapsed_seconds = day.shift_duration_seconds * 4.0 / 8.0
	var blocker := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2,2,2)
	collider.shape = box
	blocker.add_child(collider)
	mart.add_child(blocker)
	blocker.global_position = manager.exit_position()+Vector3.UP*0.85
	await frames(3)
	day._tick_timeline()
	check(day.state == DayManager.State.ACTIVE and day.intro_states.thief == "FAILED_TO_SPAWN", "scheduled Thief reports its real blocked entrance")
	check(day.automatic_events == 0 and int(day.intro_spawn_attempts.get("thief",0)) == 1, "failed spawn is not counted as a created event")
	check(day.intro_states.boss == "NOT_STARTED", "Thief entrance failure does not consume the later Boss opportunity")
	blocker.queue_free()
	await frames(3)
	var retry_hour := float(day._intro_retry_hours.thief)
	day.shift_elapsed_seconds = day.shift_duration_seconds * (retry_hour - 0.001) / 8.0
	day._tick_timeline()
	check(int(day.intro_spawn_attempts.thief) == 1, "failed event waits only for its own retry interval")
	day.shift_elapsed_seconds = day.shift_duration_seconds * (retry_hour + 0.001) / 8.0
	day._tick_timeline()
	check(day.intro_states.thief == "ACTIVE" and day.automatic_events == 1, "Thief retries after entrance clears")
	check(day.intro_states.drunk == "RESOLVED" and day.intro_states.family == "RESOLVED", "retry does not alter other event states")
	day.shift_elapsed_seconds = day.shift_duration_seconds
	day.set_physics_process(true)
	await frames(1)
	check(day.state == DayManager.State.ENDING and day.clock_text() == "06:00", "closing is not delayed for unresolved events or announcement playback")
	await frames(140)
	check(day.state == DayManager.State.RESULT and day.result.stolen == 0, "failed theft has no stolen loss and Result proceeds")
	print("Prompt 13.10 independent event retry policy completed; failures: ", failures)
	quit(1 if failures else 0)
