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
	day.timeline_enabled=true
	var events:=[]
	mart.get_node("Thieves").thief_entered.connect(func(_actor):events.append("thief"))
	day.event_started.connect(func(kind):
		if kind!=&"thief":events.append(String(kind)))
	await key(KEY_J)
	await frames(20)
	print("TIME139 BEFORE ",JSON.stringify(day.introduction_status()))
	for tick in range(5): await key(KEY_J)
	await frames(800)
	print("TIME139 AFTER ",JSON.stringify(day.introduction_status())," events=",events)
	check(events.size()>=2 and events[0]=="drunk" and events[1]=="family","J crossing 04:00 preserves next pending family before boss")
	check(day.intro_states.family!="SKIPPED_LATE_WINDOW" and day.intro_states.thief!="SKIPPED_LATE_WINDOW","late debug time does not discard pending introductions")
	quit(1 if failures else 0)
