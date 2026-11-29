extends "res://tests/prompt11_1_smoke.gd"

func run_checks() -> void:
	await setup_thief()
	var customer := manager.spawn_customer([&"can"])
	customer.set_physics_process(false)
	customer.picked_items = [{"type":&"can","price":5.25},{"type":&"bread","price":10.0}]
	manager.record_unpaid_basket(customer)
	manager.record_unpaid_basket(customer)
	check(manager.unpaid_loss == 15.25 and manager.unpaid_product_count == 2,"unpaid basket contents counted once before clearing")
	var thieves = mart.get_node("Thieves")
	var thief: ThiefCustomer = thieves.spawn_thief()
	thief.set_physics_process(false)
	thief.stolen_item = {"type":&"can","price":7.25}
	thief.position = thieves.escape_position()
	thieves.finish_escape(thief)
	thieves.finish_escape(thief)
	check(thieves.stolen_goods_value == 7.25 and thieves.stolen_product_count == 1,"actual escape settlement counts stolen item only once")
	customer.queue_free()
	await frames(3)
	var drunk: DrunkCustomer = mart.get_node("Drunks").spawn_drunk()
	check(drunk != null,"entrance clear for actual drunk spawn")
	if drunk == null:
		quit(1)
		return
	var can := held_food(&"can")
	interaction.drop_held()
	drunk._incoming_speed = drunk.break_min_speed+0.1
	drunk._disturb_product(can)
	drunk._disturb_product(can)
	check(mart.get_node("Drunks").broken_product_value == can.price and mart.get_node("Drunks").broken_product_count == 1,"real impact break and duplicate contact count once")
	await frames(2)
	var bosses = mart.get_node("Bosses")
	var rat: KingRat = bosses.spawn_boss()
	rat.set_physics_process(false)
	rat.position = Vector3(0,0.01,12)
	can = held_food(&"can")
	interaction.drop_held()
	can.position = rat.position+Vector3(0,1.1,0.8)
	can.freeze = true
	await frames(2)
	rat.food = can
	check(rat.finish_eating() and not rat.finish_eating(),"real boss eating cannot repeat")
	check(bosses.eaten_product_count == 1 and bosses.boss_product_loss_value == can.price,"boss product amount and count agree")
	var fires: FireManager = mart.get_node("Fires")
	can = held_food(&"can")
	interaction.drop_held()
	can.position = Vector3(0,0.25,5)
	can.freeze = true
	var price := can.price
	fires.burn_exposure = 0.3
	await frames(2)
	var fire = fires.create_fire(Vector3(0,0.01,5),[can.get_rid()])
	check(fire != null,"actual fire fixture created")
	await frames(100)
	check(not is_instance_valid(can) and fires.burned_product_count == 1 and fires.fire_damage_value == price,"fire destruction counts actual product once")
	await frames(100)
	check(fires.burned_product_count == 1,"no repeat burn quantity after deletion")
	print("Prompt 13.8 ledger completed; failures: ",failures)
	quit(1 if failures else 0)
