extends "res://tests/prompt14_14_film.gd"
## QA-1418-STOCK-001. Only the operator is positioned by the fixture.
## The actual starter item falls, is ray-grabbed and returns under physics.
var recording := ""
var frame_number := 0

func run_checks() -> void:
	for trial in 3:
		for slot in [Vector2(0,.38), Vector2(0,-.30), Vector2(.96,.38)]:
			await recover("watermelon",slot,trial)
	await recover("vacuum_cleaner",Vector2(.625,.41),0)
	await recover("vacuum_cleaner",Vector2(.625,-.4),0)
	await recover("milk",Vector2(.3125,.535),0)
	await recover("milk",Vector2(.3125,-.4),0)
	await corridor()
	main.queue_free()
	await frames(4)
	print("Stock tests completed, failures=",failures)
	quit(1 if failures else 0)

func record_shelf(shelf: StockShelf) -> void:
	if recording == "": return
	if frame_number%2 == 0:
		var center := shelf.to_global(Vector3(.12,.84,.44))
		await capture(frames_dir+recording+"_%04d"%(frame_number/2),center,shelf.global_basis*Vector3(2.5,1.22,1.7),true)
	frame_number += 1

func recover(key: String, slot: Vector2, trial: int) -> void:
	await starter_main()
	if view: view.world_3d = mart.get_world_3d()
	player.set_physics_process(false)
	var shelf: StockShelf = mart.get_node("Shelves/"+ProductCatalog.find(key).shelf_name)
	var fruit := key=="watermelon"
	var item: GrabbableBody = shelf.stocked_objects[0]
	for candidate in shelf.stocked_objects:
		if absf(shelf.to_local(candidate.position).x - (0.0 if fruit else slot.x)) < .05:
			item = candidate
			break
	var label := "%s %s trial%d"%[key,slot,trial]
	# Milk starts immediately under another deck. A rising impulse jams
	# the carton in place, so knock it horizontally out of the opening.
	var kick := shelf.global_basis.z * 6.6 if key == "milk" else shelf.global_basis.z*4.5 + Vector3.UP*1.5
	item.apply_central_impulse(kick * item.mass)
	await frames(240)
	check(item.position.y < .45 and not shelf.has_stock(item),label+" loose on floor")
	for side in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
		player.position = item.position + shelf.global_basis*side*1.2
		player.position.y = .01
		player._set_stance(true)
		await frames(1)
		interaction.camera.look_at(item.position)
		if interaction.find_candidate()==item:
			await press("grab")
			break
	check(player.crouched and interaction.held_object==item,label+" crouch ray pickup")
	interaction.camera.look_at(player.position + shelf.global_basis.z*4 + Vector3.UP*1.5)
	await frames(90)
	var operator := shelf.to_global(Vector3(slot.x,.01,1.65))
	for tick in 1200:
		if player.position.distance_to(operator) < .02: break
		player.position = player.position.move_toward(operator,.04)
		await frames(1)
	player._set_stance(true)
	await frames(1)
	var aim := Vector3(slot.x,.65 + item.definition.size.y*.5 + .025,slot.y)
	interaction.camera.look_at(shelf.to_global(aim))
	var ticks := 0
	for tick in 240:
		await frames(1)
		ticks += 1
		if interaction.placement_shelf==shelf and item.position.distance_to(interaction.desired_hold_position)<.06: break
		await record_shelf(shelf)
	var target: Vector3 = interaction.desired_hold_position
	var pos := shelf.to_local(item.position)
	print("PLACE ",label," ticks=",ticks," local=",pos," target=",shelf.to_local(target)," speed=",item.linear_velocity," spin=",item.angular_velocity," reason=",shelf.placement_reason)
	check(interaction.placement_shelf==shelf and item.position.distance_to(target)<.06,label+" valid physical preview")
	# No settling frames between the first valid indication and input.
	if recording.is_empty():
		await press("grab")
	else:
		# Same press cadence as the headless check. Include the release
		# itself in the movie without adding an extra wait for the solver.
		var event := InputEventAction.new()
		event.action = "grab"
		for pressed in [true,false]:
			event.pressed = pressed
			Input.parse_input_event(event)
			for tick in 2:
				await record_shelf(shelf)
				await frames(1)
	print("RELEASE ",label," v=",item.linear_velocity," w=",item.angular_velocity)
	check(item.holder==null and not item.freeze and item.gravity_scale>0,label+" free release")
	var retained := true
	for tick in 185:
		await frames(1)
		if tick>=60: retained = retained and shelf.has_stock(item)
		await record_shelf(shelf)
	var final := shelf.to_local(item.position)
	print("SETTLED ",label," local=",final," stock=",shelf.has_stock(item)," distance=",item.position.distance_to(target))
	check(retained and shelf.has_stock(item) and item.position.distance_to(target)<.08 and
		absf(final.x-slot.x)<.06 and absf(final.z-slot.y)<.1,label+" settled at intended depth through 3s")
	if fruit:
		player.position = shelf.to_global(Vector3(-1,.01,2.3))
		interaction.camera.look_at(item.position)
		item.apply_central_impulse(shelf.global_basis.z*item.mass*2.4)
		for tick in 100:
			await frames(1)
			await record_shelf(shelf)
		check(not item.freeze and not shelf.has_stock(item) and item.position.y<.45,label+" external impact dislodges stock")

func corridor() -> void:
	await starter_main()
	player.set_physics_process(false)
	var shelf: StockShelf = mart.get_node("Shelves/VacuumCleanerShelf")
	var item: GrabbableBody = shelf.stocked_objects[0]
	if shelf.to_local(item.position).x<0: item = shelf.stocked_objects[1]
	player.position = shelf.to_global(Vector3(.625,.01,1.655))
	player._set_stance(true)
	await place(item,shelf.to_global(Vector3(.625,.59,1.133)))
	check(item.begin_carry(interaction,player),"real carrier exception")
	# Reproduce the tipped appliance from the audit before free-carry steering.
	item.rotation_degrees = Vector3(-89.95154,98.31,87.14355)
	var origin: Vector3 = interaction.camera.global_position
	var direction := origin.direction_to(shelf.to_global(Vector3(.625,1.05,-.4)))
	var free := shelf.placement_point(origin,direction,item,2.8)
	print("VACUUM yaw=",item.rotation_degrees," free=",free," reason=",shelf.placement_reason)
	check(free.has("align"),"unobstructed rear corridor permits upright alignment past holder")
	var wall := StaticBody3D.new()
	shelf.add_child(wall)
	wall.position = Vector3(0,1.05,.43)
	var solid := CollisionShape3D.new()
	solid.shape = BoxShape3D.new()
	solid.shape.size = Vector3(2.76,.7,.16)
	wall.add_child(solid)
	await frames(2)
	check(shelf.placement_point(origin,direction,item,2.8).is_empty() and shelf.placement_reason=="path_blocked","real solid across opening still blocks rear")
	wall.queue_free()
	await frames(2)
	check(not shelf.placement_point(origin,direction,item,2.8).is_empty(),"rear corridor reopens")
	item.end_carry()
