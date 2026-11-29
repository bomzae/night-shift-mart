extends "res://tests/prompt4_smoke.gd"

func run_checks() -> void:
	await setup_mart()
	var day: DayManager = mart.get_node("DayManager")
	day.timeline_enabled = false
	# Nonzero cumulative baselines ensure only today's amounts and counts display.
	manager.sales = 125.25
	manager.sold_product_count = 9
	day.baseline = day._stats()
	var product := await stock("can")
	var price := product.price
	var customer := manager.spawn_customer([&"can"])
	await wait_checkout(customer)
	await aim_action("scan")
	await frames(35)
	await aim_action("pay")
	check(manager.sold_product_count == 10,"real scanned checkout counts exactly one purchased product")
	check(not manager.finish(customer,true),"paid customer cannot settle twice")
	# Isolate all ledger sources; gameplay recording paths are covered separately.
	manager.unpaid_loss += 1.25
	manager.unpaid_product_count += 1
	mart.get_node("Thieves").stolen_goods_value += 2.5
	mart.get_node("Thieves").stolen_product_count += 2
	mart.get_node("Fires").fire_damage_value += 3.75
	mart.get_node("Fires").burned_product_count += 3
	mart.get_node("Bosses").boss_product_loss_value += 4.25
	mart.get_node("Bosses").eaten_product_count += 4
	mart.get_node("Drunks").broken_product_value += 5.5
	mart.get_node("Drunks").broken_product_count += 5
	mart.get_node("TeamLife").consumed_product_value += 6.75
	mart.get_node("TeamLife").consumed_product_count += 6
	await frames(3)
	var losses := day.economy_hud.losses
	check(is_equal_approx(losses,24.0),"HUD sums all six real loss categories")
	var loose := await stock("can")
	await place(loose,Vector3(0,1,15))
	await frames(90)
	check(day.economy_hud.losses == losses,"mere physical product fall creates no economic loss")
	day.shift_elapsed_seconds = day.shift_duration_seconds
	await frames(140)
	check(day.result.sales == price and day.result.sales_count == 1,"daily sales amount and quantity exclude baseline")
	check(day.result.losses == losses and day.result.net == price-losses,"Result agrees with HUD exactly")
	check(day.result_details.text.contains("Food consumed  $6.75  (6 items)") and day.result_details.text.contains("TOTAL LOSSES  $24.00"),"detailed amounts counts and total readable")
	for size in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = size
		await frames(3)
		var viewport_rect := Rect2(Vector2.ZERO,Vector2(root.size))
		var labels := [day.result_label,day.result_details,day.result_events]
		for label in labels:
			check(viewport_rect.encloses(label.get_global_rect()),"Result fits viewport " + str(size))
			check(label.size.y >= label.get_minimum_size().y,"Result content height fits " + str(size))
		check(not day.result_details.get_global_rect().intersects(day.result_events.get_global_rect()),"economy and event columns separated " + str(size))
		check(not day.result_label.get_global_rect().intersects(day.result_details.get_global_rect()),"heading separate from detail " + str(size))
	day.confirm_result()
	await frames(3)
	check(day.economy_hud.sales == 0 and day.economy_hud.losses == 0,"new day baselines reset daily summary only")
	print("Prompt 13.8 result completed; failures: ",failures)
	quit(1 if failures else 0)
