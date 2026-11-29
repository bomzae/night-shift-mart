extends "res://tests/fixture13_7.gd"

func run_checks() -> void:
	await starter_main()
	var shelf: StockShelf=mart.get_node("Shelves/TVShelf")
	var drunk: DrunkCustomer=mart.get_node("Drunks").spawn_drunk()
	await place(drunk,shelf.to_global(Vector3(0,0.76,-1.8)))
	drunk._rng.seed=138
	drunk.reset_wander_route()
	drunk._direction_wait=100
	drunk.wander_direction=shelf.global_basis.z
	for tick in range(240):
		await frames(1)
		if drunk.rear_shelf_impacts>0: break
	check(drunk.rear_shelf_impacts==1,"real rear collision starts one impact episode")
	var recorded: Dictionary=drunk.last_shelf_impact
	var direct:=PhysicsServer3D.body_get_direct_state(drunk.get_rid())
	var bodies:=[]
	for index in range(direct.get_contact_count()):
		var body=direct.get_contact_collider_object(index)
		if body.get_parent()==shelf: bodies.append(body)
	check(not bodies.is_empty(),"episode uses actual contacting shelf geometry")
	for repeat in range(10):
		for body in bodies:
			drunk._contact_wait=0 # Even if generic cooldown expires, the episode is latched.
			drunk._contact(body)
	check(drunk.rear_shelf_impacts==1 and is_same(recorded,drunk.last_shelf_impact),"same contact and panel changes cannot repeat shelf impulse")
	check(drunk._jolted_shelves.has(shelf.get_instance_id()),"episode retained while touching")
	await frames(180) # Normal bump movement leaves the shelf; no fixture position reset.
	check(not drunk._jolted_shelves.has(shelf.get_instance_id()),"real separation and displacement re-arm a future independent encounter")
	check(drunk.position.distance_to(recorded.point)>0.6,"re-arm requires actual movement away")
	print("Prompt 13.8 impact episode completed; failures: ",failures)
	quit(1 if failures else 0)
