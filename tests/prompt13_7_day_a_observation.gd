extends "res://tests/prompt4_smoke.gd"
func flow_name() -> String:
	return "A"

var theft_notifications:=0
var entry_time:=-1.0
var saw_theft_banner_display:=false
var saw_theft_banner_pending:=false
var real_theft_product_count:=0
var thief_entry_count:=0
var traced_thief: ThiefCustomer
var thief_target_lost_before_pickup:=false
var thief_left_without_pickup:=false
var thief_physical_pickup_seen:=false

func run_checks() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	mart = main.get_node("MartGraybox")
	player = mart.get_node("Player")
	interaction = player.get_node("Interaction")
	manager = mart.get_node("Customers")
	var day: DayManager = mart.get_node("DayManager")
	while day.state != DayManager.State.ACTIVE: await frames(1)
	player.health.max_health = 10000
	player.health.current_health = 10000
	mart.get_node("Thieves").thief_entered.connect(func(actor):
		traced_thief = actor
		thief_entry_count += 1
		entry_time=day.shift_elapsed_seconds
		var target_live: bool = is_instance_valid(actor.target_product) and is_instance_valid(actor.target_shelf) and actor.target_shelf.has_stock(actor.target_product)
		print("DAY137 THIEF ENTRY ",day.clock_text()," target_live=",target_live," target=",actor.target_product.product_type if is_instance_valid(actor.target_product) else "<none>"," shelf=",actor.target_shelf.name if is_instance_valid(actor.target_shelf) else "<none>"))
	day.event_started.connect(func(kind):
		if kind!=&"thief": return
		theft_notifications+=1
		var escaping: Array = mart.get_node("Thieves").get_children().filter(func(n): return n is ThiefCustomer and n.capturable())
		real_theft_product_count = escaping.size()
		saw_theft_banner_display = day.event_banner.current == &"thief"
		saw_theft_banner_pending = day.event_banner.pending.has(&"thief")
		check(day.shift_elapsed_seconds>entry_time+3 and not escaping.is_empty(),"theft notification follows real physical product pickup and internal travel")
		check(saw_theft_banner_display or saw_theft_banner_pending,"theft notification enters the actual banner queue")
		print("DAY137 THEFT ",day.clock_text()," delay=",day.shift_elapsed_seconds-entry_time," stolen_actor=",escaping.size()," banner=",day.event_banner.current," pending=",day.event_banner.pending))
	var stamps := {}
	var starts := {}
	# Scheduler tests count entry; the theft banner is checked separately in 13.7.
	day.event_started.connect(func(kind):
		if kind==&"thief": return
		stamps[kind] = day.clock_text()
		starts[kind] = day.shift_elapsed_seconds
		print("DAY137 EVENT ",kind," time=",day.clock_text()," seconds=",day.shift_elapsed_seconds))
	mart.get_node("Thieves").thief_entered.connect(func(_actor):
		var kind:=&"thief"
		stamps[kind] = day.clock_text()
		starts[kind] = day.shift_elapsed_seconds
		print("DAY137 EVENT ",kind," time=",day.clock_text()," seconds=",day.shift_elapsed_seconds))
	var drunk_done := false
	var family_done := false
	var unresolved_checked := false
	var unresolved_drunk_observed := false
	var previous_gate := ""
	for tick in range(72300):
		await frames(1)
		if day.event_banner.current == &"thief": saw_theft_banner_display = true
		if is_instance_valid(traced_thief):
			if not traced_thief.stolen_item.is_empty(): thief_physical_pickup_seen = true
			if traced_thief.theft_state in [ThiefCustomer.TheftState.ENTRY,ThiefCustomer.TheftState.BROWSING,ThiefCustomer.TheftState.APPROACH] and (not is_instance_valid(traced_thief.target_product) or not is_instance_valid(traced_thief.target_shelf) or not traced_thief.target_shelf.has_stock(traced_thief.target_product)):
				thief_target_lost_before_pickup = true
			if traced_thief.theft_state == ThiefCustomer.TheftState.LEAVING: thief_left_without_pickup = true
		if not unresolved_checked and day.shift_elapsed_seconds>=1050 and day.state==DayManager.State.ACTIVE:
			unresolved_checked=true
			if flow_name() in ["C","D","E"]:
				var pairs: Array=mart.get_node("LostFamilies").pairs
				check(pairs.size()==1 and not pairs[0].child.reunited and mart.get_node("LostFamilies").lost_children_found==0,"unresolved family stays alive without fake reunion at 05:00")
			if flow_name() in ["B","D","E"]:
				unresolved_drunk_observed = mart.get_node("Drunks").get_children().any(func(n):return n is DrunkCustomer) and mart.get_node("Drunks").drunks_removed==0
				check(unresolved_drunk_observed,"unresolved drunk stays alive without fake exit at 05:00")
		if flow_name() not in ["B","D","E"] and starts.has(&"drunk") and not drunk_done and day.shift_elapsed_seconds > starts[&"drunk"] + 30:
			for body in mart.get_node("Drunks").get_children():
				if body is DrunkCustomer:
					# Position only the carried actor at the real delivery trigger;
					# never edit event flags, scheduler clocks, counters or completion.
					body.begin_carry(interaction,player)
					interaction.held_object = body
					await place(body,mart.get_node("Drunks/ExitRemovalZone").global_position)
					interaction.drop_held(true)
					drunk_done = true
					print("DAY137 DRUNK EXIT DELIVERY ",day.clock_text())
		if flow_name() not in ["C","D","E"] and starts.has(&"family") and not family_done and day.shift_elapsed_seconds > starts[&"family"] + 30:
			for pair in mart.get_node("LostFamilies").pairs:
				pair.child.begin_carry(interaction,player)
				interaction.held_object = pair.child
				await place(pair.child,pair.parent.position+Vector3(0,0.65,0.7))
				interaction.drop_held(true)
				family_done = pair.child.reunited
				if flow_name() == "F": pair.parent.set_physics_process(false)
				print("DAY137 FAMILY DROP ",day.clock_text()," reunited=",family_done)
		if tick % 1800 == 0:
			var families := []
			for pair in mart.get_node("LostFamilies").pairs:
				families.append({"reunited":pair.child.reunited,"parent":pair.parent.position,"state":pair.parent.state,"waypoints":pair.parent.waypoints,"exit":pair.parent.exit_arrived})
			var report := {"time":day.clock_text(),"active":day.active_event_count(),"tracked":day.introduction_event_count(),"step":day._intro_step,"retry":day._intro_retry_hours,"drunks":day._drunk_slots.size(),"families":families,"boss":is_instance_valid(mart.get_node("Bosses").boss),"banner":day.event_banner.current}
			if day.has_method("introduction_status"): report["scheduler"] = day.introduction_status()
			print("DAY137 STATE ",JSON.stringify(report))
		if day.state == DayManager.State.RESULT:
			print("DAY137 RESULT ",day.clock_text()," ticks=",tick," stamps=",stamps)
			break
	check(day.shift_duration_seconds == 1200 and Engine.time_scale == 1,"default twenty-minute clock and real scheduler delta unchanged")
	check(unresolved_checked and stamps.has(&"drunk") and stamps.has(&"family"),"real scheduled introductions and late-world state observed")
	check((drunk_done or flow_name() in ["B","D","E"]) and (family_done or flow_name() in ["C","D","E"]),"real delivery/drop resolves selected introductory goals")
	if flow_name() in ["B","D","E"]:
		check(unresolved_drunk_observed and mart.get_node("Drunks").drunks_removed == 0,"unresolved drunk was observed before normal Day cleanup without fake completion")
	check(stamps.has(&"thief") and stamps.has(&"boss"),"normal Main reaches thief and boss after family")
	check(day.state == DayManager.State.RESULT and not day.failed,"full default shift reaches normal result")
	if thief_physical_pickup_seen or theft_notifications > 0 or mart.get_node("Thieves").stolen_product_count > 0:
		check(theft_notifications==1,"successful physical theft creates exactly one announcement")
		check(saw_theft_banner_display and real_theft_product_count == 1,"theft banner is displayed for one actor carrying a physically stolen product")
	else:
		check(thief_entry_count == 1 and thief_left_without_pickup and mart.get_node("Thieves").stolen_product_count == 0,"Thief entered but left without a physical pickup; no false theft announcement or loss")
		print("DAY137 NO THEFT entry=",thief_entry_count," target_lost=",thief_target_lost_before_pickup," left_empty=",thief_left_without_pickup," announcements=",theft_notifications," stolen_count=",mart.get_node("Thieves").stolen_product_count)
	check(day.event_banner.current == &"" and not day.event_banner.panel.visible,"normal Day Result is not covered by a lingering Event banner")
	day.confirm_result()
	check(day.day_number == 2 and day.clock_text() == "22:00","default full day resets to Day 2")
	print("Full day observation completed FLOW "+flow_name()+"")
	quit(1 if failures else 0)
