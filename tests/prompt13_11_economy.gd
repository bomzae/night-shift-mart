extends "res://tests/prompt4_smoke.gd"

func prepare_buyer() -> BasicCustomer:
	var customer := manager.spawn_customer([&"can", &"watermelon"])
	customer.set_physics_process(false)
	customer.state = BasicCustomer.State.SHOP
	customer.shopping_shelf = mart.get_node("Shelves/CanShelf")
	customer.shopping_point_index = 0
	customer.global_position = customer.shopping_shelf.shopping_point(customer.shopping_point_index)
	check(manager.pickup_from_shelf(customer, customer.shopping_shelf, &"can"), "pick $5 can into physical basket")
	customer.visited_types.append(&"can")
	customer.state = BasicCustomer.State.STORE
	return customer

func run_checks() -> void:
	await setup_mart()
	var can := await stock("can")
	var first_melon := await stock("watermelon", Vector3(-0.35, 0, 0))
	var spare_melon := await stock("watermelon", Vector3(0.35, 0, 0))
	var customer := await prepare_buyer()
	check(customer.goods.size() == 1 and customer.goods[0] == first_melon, "reserve exact next watermelon target")
	first_melon.global_position += Vector3(0, 0, 3)
	await frames(2)
	check(manager.repair_missing_goods(customer), "temporarily displaced watermelon is replaced from valid shelf stock")
	check(customer.goods.size() == 1 and customer.goods[0] == spare_melon and manager.unpaid_loss == 0, "replacement preserves basket and records no loss")

	await setup_mart()
	can = await stock("can")
	var melon := await stock("watermelon")
	customer = await prepare_buyer()
	var can_source: int = customer.picked_items[0].source_id
	check(can.price == 5 and manager.basket_total(customer) == 5, "QA can value is $5")
	check(customer.goods.size() == 1 and customer.goods[0] == melon, "reserve one watermelon as next target")
	melon.global_position += Vector3(0, 0, 3)
	await frames(2)
	manager.repair_reservations(customer)
	manager.out_of_stock(customer)
	check(not customer.resolved and customer.purchase_types == [&"can"], "unavailable watermelon is abandoned while can becomes partial checkout")
	check(customer.picked_items.size() == 1 and customer.goods.is_empty() and manager.unpaid_loss == 0, "basket preserved with no AI-caused unpaid loss")
	check(not manager._claims.values().has(customer) and customer.shopping_shelf == null, "unavailable target reservation and shopping point released")
	check(not is_instance_id_valid(can_source) and is_instance_valid(melon), "picked can remains consumed once and displaced melon is not duplicated")
	customer.set_physics_process(true)
	await wait_checkout(customer)
	await aim_action("scan")
	await frames(45)
	await aim_action("pay")
	check(customer.resolved and manager.sales == 5 and manager.unpaid_loss == 0, "partial can basket is paid normally")
	check(customer.picked_items.is_empty() and manager.transaction_count == 1, "partial checkout settles once without product duplication")

	await setup_mart()
	await stock("can")
	customer = manager.spawn_customer([&"can"])
	customer.set_physics_process(false)
	customer.state = BasicCustomer.State.SHOP
	customer.shopping_shelf = mart.get_node("Shelves/CanShelf")
	customer.shopping_point_index = 0
	check(manager.pickup_from_shelf(customer, customer.shopping_shelf, &"can"), "physical can pickup before real unpaid departure")
	customer.visited_types.append(&"can")
	customer.state = BasicCustomer.State.STORE
	manager.finish(customer, false)
	check(customer.resolved and manager.unpaid_loss == 5, "actual unpaid departure still records $5 loss")
	print("Prompt 13.11 economy recovery completed; failures: ", failures)
	quit(1 if failures else 0)
