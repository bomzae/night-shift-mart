extends "res://tests/prompt4_smoke.gd"

func run_checks() -> void:
	await setup_mart()
	var day: DayManager = mart.get_node("DayManager")
	day.timeline_enabled = true
	day.set_physics_process(false)
	# Isolate pending thief at debug closing; preceding slots have already finished.
	day._intro_step = 2
	day.shift_elapsed_seconds = 1050
	day.advance_hour()
	var blocker := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2,2,2)
	collider.shape = box
	blocker.add_child(collider)
	mart.add_child(blocker)
	blocker.global_position = manager.exit_position()+Vector3.UP*0.85
	await frames(3)
	day.set_physics_process(true)
	await frames(1)
	check(day.state == DayManager.State.ACTIVE and day.intro_states.thief == "FAILED_TO_SPAWN", "blocked entrance at 06:00 defers Result without consuming pending thief")
	var attempts: int = day.intro_spawn_attempts.thief
	blocker.queue_free()
	await frames(600)
	check(day.intro_spawn_attempts.thief == attempts and day._intro_step == 2, "closing retry retains six game minute interval")
	await frames(320)
	check(day._intro_step == 3 and day.intro_states.thief == "ACTIVE" and day.automatic_events == 1, "closing scheduler advances despite frozen visible clock and retries successfully")
	await frames(2100)
	check(day.boss_spawned_today and day.automatic_bosses == 1, "empty stock thief safely leaves and pending boss follows")
	await frames(900)
	check(day.state == DayManager.State.RESULT and day.result.stolen == 0, "failed theft has no stolen loss and debug backlog reaches Result")
	print("Prompt 13.9 retry completed; failures: ", failures)
	quit(1 if failures else 0)
