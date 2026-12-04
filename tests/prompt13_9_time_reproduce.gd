extends "res://tests/fixture13_7.gd"

func key(code: int) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	Input.parse_input_event(event)
	await frames(1)
	event=InputEventKey.new()
	event.physical_keycode=code
	Input.parse_input_event(event)
	await frames(1)

func run_checks() -> void:
	await starter_main()
	var day: DayManager=mart.get_node("DayManager")
	player.global_position = Vector3(0, 0.01, 20)
	day.timeline_enabled=true
	var events:=[]
	mart.get_node("Thieves").thief_entered.connect(func(_actor):events.append("thief"))
	day.event_started.connect(func(kind):
		if kind!=&"thief":events.append(String(kind)))
	for _hour in range(8): await key(KEY_J)
	await frames(20)
	print("TIME139 BEFORE ",JSON.stringify(day.introduction_status()))
	await frames(800)
	print("TIME139 AFTER ",JSON.stringify(day.introduction_status())," events=",events)
	check(events==["drunk","family","thief","boss"],"J time skips dispatch each newly due event in schedule order")
	check(day.intro_spawn_attempts.size()==4 and day.state==DayManager.State.RESULT,"fast debug catch-up closes immediately without a deferred event queue")
	quit(1 if failures else 0)
