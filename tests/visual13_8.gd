extends "res://tests/fixture13_7.gd"

func run_checks() -> void:
	await starter_main()
	var day: DayManager=mart.get_node("DayManager")
	manager.sales=1245.75
	manager.sold_product_count=39
	day.paid_customers=14
	manager.unpaid_loss=45
	manager.unpaid_product_count=3
	mart.get_node("Thieves").stolen_goods_value=120
	mart.get_node("Thieves").stolen_product_count=1
	mart.get_node("Fires").fire_damage_value=35.5
	mart.get_node("Fires").burned_product_count=2
	mart.get_node("Bosses").boss_product_loss_value=75
	mart.get_node("Bosses").eaten_product_count=3
	mart.get_node("Drunks").broken_product_value=20
	mart.get_node("Drunks").broken_product_count=2
	mart.get_node("TeamLife").consumed_product_value=30
	mart.get_node("TeamLife").consumed_product_count=2
	day.shift_elapsed_seconds=day.shift_duration_seconds
	await frames(140)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	for size in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size
		await frames(5)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/p138_result_%d.png" % size.x)
		print("RESULT RENDER ",size," details=",day.result_details.get_global_rect()," events=",day.result_events.get_global_rect())
	print("Visual 13.8 completed")
	quit(0)
