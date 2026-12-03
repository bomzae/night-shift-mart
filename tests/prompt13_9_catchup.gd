extends "res://tests/fixture13_7.gd"
var records: Array[Dictionary] = []
var seconds: float = 0
var start_frame: int = 0

func record(kind: String) -> void:
	var day: DayManager = mart.get_node("DayManager")
	records.append({"event":kind,"seconds":float(Engine.get_physics_frames()-start_frame)/60.0,"clock":day.clock_text(),"scheduler_hours":day.scheduler_hours()})
	print("CATCHUP139 ",JSON.stringify(records.back()))

func run_checks() -> void:
	await starter_main()
	var day: DayManager = mart.get_node("DayManager")
	check(day.shift_duration_seconds == 1200 and Engine.time_scale == 1, "debug catch-up uses default 1200 second scheduler")
	day.timeline_enabled = true
	start_frame = Engine.get_physics_frames()
	day.event_started.connect(func(kind):
		if kind in [&"drunk", &"family", &"boss"]: record(String(kind)))
	mart.get_node("Thieves").thief_entered.connect(func(_actor): record("thief"))
	for i in range(8):
		var key := InputEventKey.new()
		key.physical_keycode = KEY_J
		key.pressed = true
		Input.parse_input_event(key)
		await frames(1)
		key = InputEventKey.new()
		key.physical_keycode = KEY_J
		Input.parse_input_event(key)
		await frames(1)
	check(day.clock_text() == "06:00" and day.state == DayManager.State.ACTIVE, "rapid J to closing defers Result for pending introductions")
	while day.state == DayManager.State.ACTIVE and seconds < 650:
		await frames(60)
		seconds += 1
		if int(seconds) % 60 == 0: print("CATCHUP139 TRACE ",JSON.stringify(day.introduction_status()))
	await frames(150)
	var order: Array = records.map(func(row): return row.event)
	check(order == ["drunk","family","thief","boss"], "both unresolved events preserve all four introductions in order without duplicates")
	if records.size() == 4:
		for i in range(1,4): check(records[i].seconds-records[i-1].seconds >= 12.0-1.0/60.0, "minimum real spacing retained for " + records[i].event)
		check(records[2].scheduler_hours-records[1].scheduler_hours >= 1.25, "new unresolved family receives full 75 game minute grace at frozen 06:00")
	check(day.state == DayManager.State.RESULT and day.result.time == "06:00", "catch-up completes through ordinary closing and Result")
	check(day.result.children == 0 and mart.get_node("Drunks").drunks_removed == 0, "catch-up never awards fake reunion or drunk removal")
	check(day.intro_spawn_attempts.get("drunk",0)==1 and day.intro_spawn_attempts.get("family",0)==1 and day.automatic_bosses==1, "per-day automatic quotas preserved")
	day.confirm_result()
	check(day.day_number == 2 and day.clock_text() == "22:00" and day._event_slots.is_empty(), "Day 2 cleans unresolved entities and scheduling leases")
	print("Prompt 13.9 catchup completed; failures: ", failures)
	quit(1 if failures else 0)
