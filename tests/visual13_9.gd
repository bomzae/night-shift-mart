extends "res://tests/fixture13_7.gd"
## One rendering session, two resolutions. No OS focus or mouse assertion.
func capture(label: String, width: int) -> void:
	await frames(6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/p139_%s_%d.png" % [label,width])

func run_checks() -> void:
	await starter_main()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	interaction.set_physics_process(false)
	interaction.set_process_unhandled_input(false)
	var day: DayManager = mart.get_node("DayManager")
	station = manager.checkout
	player.global_position = station.global_position + Vector3(0,0.01,1.25)
	interaction.camera.look_at(station.get_node("Scanner").global_position)
	var customer := manager.spawn_customer([&"can"])
	# Controlled visual fixture: a queue customer, not synthetic input/focus.
	customer.set_physics_process(false)
	customer.state = BasicCustomer.State.CHECKOUT
	manager.queue.append(customer)
	manager.sales = 1245.75
	manager.sold_product_count = 39
	day.paid_customers = 14
	manager.unpaid_loss = 45
	manager.unpaid_product_count = 3
	mart.get_node("Thieves").stolen_goods_value = 120
	mart.get_node("Thieves").stolen_product_count = 1
	mart.get_node("Fires").fire_damage_value = 35.5
	mart.get_node("Fires").burned_product_count = 2
	mart.get_node("Bosses").boss_product_loss_value = 75
	mart.get_node("Bosses").eaten_product_count = 3
	mart.get_node("Drunks").broken_product_value = 20
	mart.get_node("Drunks").broken_product_count = 2
	mart.get_node("TeamLife").consumed_product_value = 30
	mart.get_node("TeamLife").consumed_product_count = 2
	interaction.context_prompt.text = "[E] 스캔\n[F] 먹기"
	interaction.context_prompt.show()
	for size in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = size
		day.event_banner.clear_pending()
		day.event_banner.seen.erase(&"drunk")
		day.event_banner.announce(&"drunk")
		await capture("hud",size.x)
	day.shift_elapsed_seconds = day.shift_duration_seconds
	await frames(140)
	for size in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = size
		await capture("result",size.x)
	print("Visual 13.9 completed")
	quit(0)
