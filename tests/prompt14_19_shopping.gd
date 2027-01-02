extends "res://tests/fixture13_7.gd"

func start() -> void:
	await starter_main()
	station = manager.checkout
	player.set_physics_process(false)
	player.position = station.position + Vector3(0,.01,1.25)
	player.rotation = Vector3.ZERO

func pay_for(customer: BasicCustomer, units: int) -> void:
	for tick in 5300:
		if customer.state == BasicCustomer.State.CHECKOUT: break
		await frames(1)
	print("SHOP ",customer.state," at ",customer.position," goods=", customer.goods.size()," picked=",customer.picked_items.size())
	check(customer.state == BasicCustomer.State.CHECKOUT and customer.picked_items.size()==units,"walk and checkout all units")
	if customer.state != BasicCustomer.State.CHECKOUT: return
	for i in units:
		await aim_action("scan")
		await frames(32)
	await aim_action("pay")
	check(manager.sold_product_count == units and manager.sales == 25*units and manager.unpaid_loss == 0, "real glass drink payment once")

func run_checks() -> void:
	await start()
	var near: StockShelf = mart.get_node("Shelves/ZoneSection1_2")
	var far: StockShelf = mart.get_node("Shelves/GlassDrinkShelf")
	var buyer := manager.spawn_customer([&"glass_drink",&"glass_drink",&"glass_drink"])
	check(buyer.goods.size()==3 and near.stock_count==1 and far.stock_count==2,"S14 and S12 hold distinct units of one order")
	await pay_for(buyer,3)
	check(near.stock_count==0 and far.stock_count==0, "two visits consume three units")
	await start()
	near = mart.get_node("Shelves/ZoneSection1_2")
	far = mart.get_node("Shelves/GlassDrinkShelf")
	var prior := manager.spawn_customer([&"glass_drink",&"glass_drink"])
	prior.set_physics_process(false)
	prior.position = Vector3(4,.01,32)
	buyer = manager.spawn_customer([&"glass_drink"])
	for tick in 1600:
		if buyer.shopping_shelf == near: break
		await frames(1)
	check(buyer.shopping_shelf == near and near.has_stock(buyer.goods[0]), "reserved S14 last unit")
	manager.remove_customer(prior)
	var bottle := near.stocked_objects[0]
	check(bottle.begin_carry(interaction,player), "last S14 bottle becomes unavailable in transit")
	await frames(5)
	check(not buyer.goods.is_empty() and far.has_stock(buyer.goods[0]) and manager.valid_goods(buyer), "S12 replacement reserved")
	await pay_for(buyer,1)
	check(far.stock_count==1 and near.stock_count==0 and bottle.holder==interaction,"no remote pickup or stock duplication")
	bottle.end_carry()
	print("shared stock completed failures: ",failures)
	quit(1 if failures else 0)
