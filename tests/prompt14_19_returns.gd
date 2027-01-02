extends "res://tests/prompt14_14_film.gd"
const SECOND_GROUP := [&"shampoo",&"toilet_paper",&"rice_bag",&"vacuum_cleaner"]
## Use a real ray pickup, a continuous approach, the preview and a free drop.
func run_checks() -> void:
	for rack in ["ZoneSection0_2","ZoneSection1_1","ZoneSection0_3","ZoneSection0_2_can",
			"ShampooShelf_cooking_oil","RearZone38_instant_noodles","ZoneSection0_1_instant_noodles",
			"ZoneSection1_3","ZoneSection0_1","RearZone37_cereal"]:
		await return_pair(rack)
	await return_pair("ZoneSection0_2","ZoneSection0_0")
	await wrong_shelf()
	# Split the floor recoveries across fixtures to fit the 24,000 tick runner limit.
	for key in SECOND_GROUP:
		await return_pair(ProductCatalog.find(key).shelf_name,"",true)
		await launch(key)
	main.queue_free()
	await frames(4)
	print("returns completed failures: ",failures)
	quit(1 if failures else 0)

func wrong_shelf() -> void:
	await starter_main()
	player.set_physics_process(false)
	var shelf: StockShelf = mart.get_node("Shelves/CanShelf")
	var item := make_item("bread") as GrabbableBody
	player.position = shelf.to_global(Vector3(.9,.01,1.8))
	interaction.camera.look_at(player.position + shelf.global_basis.z * 4 + Vector3.UP * 1.6)
	await place(item,interaction.camera.global_position+shelf.global_basis.z*1.5)
	interaction.toggle_grab()
	await frames(75)
	interaction.camera.look_at(shelf.to_global(Vector3(.9,.8,.32)))
	await frames(120)
	check(interaction.held_object==item and interaction.placement_shelf==null,"no bread PLACE at can shelf")
	await press("grab")
	await frames(150)
	check(item.holder == null and not shelf.has_stock(item) and shelf.stock_count == 3,"free drop does not register bread as a can")

func return_pair(rack: String, target_rack: String = "", from_floor := false) -> void:
	await starter_main()
	player.set_physics_process(false)
	var source: StockShelf = mart.get_node("Shelves/"+rack)
	var shelf: StockShelf = source if target_rack.is_empty() else mart.get_node("Shelves/"+target_rack)
	var item := source.stocked_objects[0]
	var x := source.to_local(item.position).x
	for rear in [false,true]:
		var label := "%s %s back=%s"%[shelf.name,shelf.accepted_type,rear]
		var origin := source.to_global(Vector3(x,.01,1.65))
		if from_floor:
			player.position = Vector3(0,.01,34) # Stand clear of the falling product.
			await frames(2)
			var impulse := source.global_basis.z * 4.5 + Vector3.UP * 1.5
			if item.product_type == &"milk": impulse = source.global_basis.z * 6.6
			item.apply_central_impulse(item.mass*impulse)
			await frames(240)
			check(not source.has_stock(item) and item.position.y < .46,label+" falls out before recovery")
			for side in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
				player.position = item.position + source.global_basis*side*1.2
				player.position.y = .01
				player._set_stance(true)
				await frames(1)
				interaction.camera.look_at(item.position)
				if interaction.find_candidate()==item: break
		else:
			player.position = origin
			player._set_stance(source.tier_height==0)
			await frames(3)
			interaction.camera.look_at(item.position)
		await press("grab")
		check(interaction.held_object == item,label+" starter Grab")
		if interaction.held_object != item: return
		interaction.camera.look_at(player.position + source.global_basis.z*4 + Vector3.UP*1.5)
		await frames(90)
		var extracted := source.to_local(item.position).z
		check(interaction.held_object==item and not item.freeze and extracted > .7 and not source.has_stock(item),label+" extraction")
		if source != shelf: x = 0.0
		if from_floor or source != shelf:
			var end := shelf.to_global(Vector3(x,.01,1.65))
			for tick in 500:
				if player.position.distance_to(end) < .02: break
				player.position = player.position.move_toward(end,.04)
				await frames(1)
		player._set_stance(shelf.tier_height==0)
		await frames(2)
		var center := .65 + shelf.tier_height + item.definition.size.y*.5 + .025
		var z := (.2 if shelf.tier_height>0 else .7) - item.definition.size.z*.5 - .05
		if rear: z = -.30 if item.product_type == &"watermelon" else -.38
		# The vacant center lane at S03 is between two sacks. Use an
		# interior target that also clears the back at 45 degrees of yaw.
		if rear and not target_rack.is_empty(): z = -.25
		interaction.camera.look_at(shelf.to_global(Vector3(x,center,z)))
		for tick in 240:
			await frames(1)
			if interaction.placement_shelf==shelf and item.position.distance_to(interaction.desired_hold_position)<.06: break
		var valid: bool = interaction.placement_shelf==shelf and interaction.held_object==item
		var goal: Vector3 = interaction.desired_hold_position
		print("INSERT ",label," valid=",valid," extracted=",extracted," reason=",shelf.placement_reason," local=",shelf.to_local(item.position)," goal=",shelf.to_local(goal)," rot=",item.rotation_degrees)
		check(valid,label+" valid preview")
		if not valid: return
		await press("grab")
		await frames(185)
		var at := shelf.to_local(item.position)
		print("REST ", label, " ",at," stock=",shelf.has_stock(item)," v=",item.linear_velocity," w=",item.angular_velocity," rot=",item.rotation_degrees)
		check(shelf.has_stock(item) and item.holder==null and not item.freeze and
			goal.distance_to(item.position)<.08 and absf(at.z-z)<.1,label+" settled depth")
		source = shelf
		x = at.x
	if rack in ["ZoneSection0_2_can","ShampooShelf_cooking_oil"]:
		item.apply_central_impulse(shelf.global_basis.z*item.mass*4.5)
		await frames(180)
		check(not shelf.has_stock(item) and item.position.y < .65, "real dislodgement "+rack)

func launch(key: String) -> void:
	player.position = Vector3(0,.01,23)
	player._set_stance(false)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	interaction.camera.rotation = Vector3.ZERO
	await frames(5)
	var item := make_item(key) as GrabbableBody
	await place(item,interaction.camera.global_position+Vector3.FORWARD*1.8)
	await press("grab")
	await frames(65)
	check(interaction.held_object == item and not item.freeze, "physical carry "+key)
	interaction.throw_held(.67)
	await frames(2)
	check(item.holder == null and interaction.held_object == null and item.linear_velocity.z < -2 and
		is_equal_approx(item.throw_damage,interaction.damage_for(item.price,.67)), "launch and damage "+key)
	item.queue_free()
	await frames(2)
