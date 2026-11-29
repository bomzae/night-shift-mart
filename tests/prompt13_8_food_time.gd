extends "res://tests/prompt11_1_smoke.gd"

func run_checks() -> void:
	await setup_thief()
	var day: DayManager = mart.get_node("DayManager")
	day.set_physics_process(false)
	day.timeline_enabled = false
	day.shift_duration_seconds = 1200
	var team: TeamLifeManager = mart.get_node("TeamLife")
	player.position = Vector3(0,0.01,3)
	for type in [&"bread", &"milk", &"watermelon"]:
		player.health.current_health = 100
		var food := held_food(type)
		food.price += 0.25 # Actual instance price, not a second catalog lookup.
		var price := food.price
		var value := team.consumed_product_value
		var count := team.consumed_product_count
		await frames(3)
		check(interaction.context_prompt.text.contains("[F] EAT"),"full HP advertises EAT " + type)
		await press("use_tool")
		check(not is_instance_valid(food) and interaction.held_object == null,"F removes actual held food " + type)
		check(player.health.current_health == 100,"food never exceeds maximum HP " + type)
		check(team.consumed_product_value == value+price and team.consumed_product_count == count+1,"actual price and one item booked " + type)
		await press("use_tool")
		check(team.consumed_product_value == value+price,"repeated F cannot consume removed item " + type)
	var food := held_food(&"bread")
	var value := team.consumed_product_value
	check(player.health.use_food(food) and not player.health.use_food(food),"same-frame duplicate consumption rejected")
	check(team.consumed_product_value == value+food.price,"same-frame loss recorded once")
	await frames(2)
	food = held_food(&"tv")
	check(not player.health.can_use_food(food),"nonfood remains forbidden at full HP")
	interaction.drop_held()
	food.queue_free()
	await frames(2)
	day.shift_elapsed_seconds = 300 # Midnight.
	var drunk: DrunkCustomer = mart.get_node("Drunks").spawn_drunk()
	check(drunk != null,"register real unresolved event")
	day.shift_elapsed_seconds = 375
	var age: float = day.elapsed_hours()-day._event_slots[drunk.get_instance_id()].hour
	var totals := day._stats()
	var product_count := mart.get_node("Products").get_child_count()
	var hp: float = player.health.current_health
	var rewind := InputEventKey.new()
	rewind.physical_keycode = KEY_BRACKETLEFT
	rewind.pressed = true
	check(rewind.is_action_pressed("debug_rewind_hour"),"left bracket Input Map action")
	Input.parse_input_event(rewind)
	await frames(1)
	var release := InputEventKey.new()
	release.physical_keycode = KEY_BRACKETLEFT
	Input.parse_input_event(release)
	check(day.clock_text() == "23:30" and day.clock_label.text.contains("23:30"),"one hour rewind crosses midnight and updates HUD")
	check(is_equal_approx(day.elapsed_hours()-day._event_slots[drunk.get_instance_id()].hour,age),"rewind preserves elapsed exclusive grace")
	check(day._stats() == totals and hp == player.health.current_health and product_count == mart.get_node("Products").get_child_count(),"rewind preserves economy HP and products")
	check(day._lease_blocks(drunk),"unresolved actor still gets remaining resolution window")
	day.shift_elapsed_seconds += 112.5 # Remaining 45 game minutes.
	check(not day._lease_blocks(drunk) and not drunk.get_meta("removed",false),"75 minute lease releases without fake completion")
	day.rewind_hour()
	check(not day._lease_blocks(drunk),"released lease never re-blocks after rewind")
	day._intro_step = 3
	day.boss_spawned_today = true
	for repeat in range(6): day.rewind_hour()
	check(day.clock_text() == "22:00" and day.shift_elapsed_seconds == 0,"rewind clamps at shift start")
	check(day._intro_step == 3 and day.boss_spawned_today,"rewind retains event cursor and daily boss quota")
	day.shift_elapsed_seconds = 1200
	day.end_day()
	day.set_physics_process(true)
	await frames(140)
	check(day.state == DayManager.State.RESULT,"ordinary result reached")
	var final_time := day.shift_elapsed_seconds
	day._input(rewind)
	day.rewind_hour()
	check(day.state == DayManager.State.RESULT and day.shift_elapsed_seconds == final_time,"rewind cannot reactivate Result")
	check(day.result.food == totals.food and day.result.food_count == totals.food_count,"daily result includes all full HP consumption")
	check(day.result.losses == EconomyHud.total_losses(day.result) and day.result.net == day.result.sales-day.result.losses,"result loss sum and net agree")
	day.confirm_result()
	check(day.day_number == 2 and day.baseline.food == totals.food,"next day consumption baseline settled")
	await frames(2)
	check(day.economy_hud.losses == 0,"day two HUD does not repeat prior losses")
	print("Prompt 13.8 food/time completed; failures: ",failures)
	quit(1 if failures else 0)
