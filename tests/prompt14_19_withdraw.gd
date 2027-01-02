extends "res://tests/fixture13_7.gd"

func run_checks() -> void:
	for id in ProductCatalog.ids():
		await starter_main()
		var shelf: StockShelf = mart.get_node("Shelves/"+ProductCatalog.find(id).shelf_name)
		var item := shelf.stocked_objects[0]
		var x := shelf.to_local(item.global_position).x
		player.position = shelf.to_global(Vector3(x,.01,1.55))
		player.rotation.y = shelf.rotation.y
		if shelf.tier_height == 0 and shelf.opening_clearance() < .6:
			Input.action_press("crouch")
		await frames(10)
		interaction.camera.look_at(item.global_position)
		await frames(2)
		await press("grab")
		check(interaction.held_object == item, "real shelf ray "+id)
		interaction.camera.look_at(player.position - shelf.global_basis.z*4 + Vector3.UP*2.38)
		Input.action_press("move_backward")
		await frames(20 if player.crouched else 12)
		Input.action_release("move_backward")
		await frames(64)
		# At eye level the sight line can still point directly at the top tier.
		if id == &"chips":
			check(interaction.placement_intent==shelf and interaction.held_object==item, "aim still inside top-tier opening")
			interaction.camera.look_at(player.position - shelf.global_basis.z*4 + Vector3.UP*3.0)
			await frames(64)
		var z := shelf.to_local(item.position).z
		print("DIRECT ",id," grip=",interaction.held_object == item, " depth=", z, " operator=",shelf.to_local(player.position))
		check(interaction.held_object==item and z>.70 and not shelf.has_stock(item),"clear of deck "+id)
		interaction.drop_held()
		Input.action_release("crouch")
	main.queue_free()
	await frames(4)
	print("walk back completed failures: ",failures)
	quit(1 if failures else 0)
