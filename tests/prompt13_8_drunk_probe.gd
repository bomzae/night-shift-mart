extends "res://tests/fixture13_7.gd"

func run_checks() -> void:
	for rack in ["CanShelf","TVShelf"]:
		for side in ["front","rear","side","corner"]:
			await starter_main()
			var shelf: StockShelf=mart.get_node("Shelves/"+rack)
			var origins: Dictionary={}
			for p in shelf.stocked_objects: origins[p]=p.global_position
			var drunk: DrunkCustomer=mart.get_node("Drunks").spawn_drunk()
			drunk._rng.seed=138
			var start:=Vector3(0,0.76,2)
			var direction:=Vector3.FORWARD
			if side=="rear":
				start.z=-1.8
				direction=Vector3.BACK
			elif side=="side":
				start=Vector3(2.1,0.76,0)
				direction=Vector3.LEFT
			elif side=="corner":
				start=Vector3(1.65,0.76,-1.0)
				direction=Vector3(-1,0,1).normalized()
			await place(drunk,shelf.to_global(start))
			drunk.reset_wander_route()
			drunk._direction_wait=100
			drunk.wander_direction=shelf.global_basis*direction
			var trace:=[]
			var impact: Dictionary={}
			var last:=drunk.position
			var still:=0.0
			var max_still:=0.0
			var positions:=[]
			for tick in range(2400 if side=="corner" else 360):
				await frames(1)
				if impact.is_empty() and not drunk.last_shelf_impact.is_empty():
					var struck: StockShelf=mart.get_node("Shelves/"+String(drunk.last_shelf_impact.shelf))
					if struck.global_position.distance_to(shelf.global_position)<0.01: impact=drunk.last_shelf_impact.duplicate(true)
				var direct:=PhysicsServer3D.body_get_direct_state(drunk.get_rid())
				if trace.is_empty():
					for index in range(direct.get_contact_count()):
						var body=direct.get_contact_collider_object(index)
						if body is StaticBody3D and body.get_parent()==shelf and absf(direct.get_contact_local_normal(index).y)<0.4:
							trace.append({"point":direct.get_contact_local_position(index),"normal":direct.get_contact_local_normal(index),"intent":drunk.wander_direction,"front":shelf.global_basis.z})
				if tick%60==59:
					if drunk.position.distance_to(last)<0.3: still+=1
					else:
						still=0
						last=drunk.position
					max_still=maxf(max_still,still)
					if tick%300==299: positions.append({"time":(tick+1)/60,"pos":drunk.position,"target":drunk.wander_target,"watchdog":drunk.progress_watchdog.elapsed,"recovery":drunk.progress_watchdog.recovery_count})
			var movements:=[]
			for p in origins:
				if is_instance_valid(p): movements.append({"type":p.product_type,"delta":shelf.global_basis.inverse()*(p.global_position-origins[p])})
			print("IMPACT138 ",JSON.stringify({"rack":rack,"side":side,"contact":trace,"products":movements,"max_still":max_still,"positions":positions,"impact":impact}))
			check(not trace.is_empty(),"real geometry contact observed " + rack + " " + side)
			check(not impact.is_empty(),"collision supplies contact-aware impulse " + rack + " " + side)
			if not impact.is_empty():
				for item in impact.impulses:
					var expected: Vector3 = shelf.global_basis.z if impact.rear else impact.normal
					check(item.impulse.dot(expected)>0,"impulse follows struck-face normal or explicit rear-to-front policy " + side)
			if rack=="CanShelf" and side=="front": check(movements.any(func(item):return item.delta.z>0.05),"front shelf jolt moves goods outward instead of deeper into the rack")
			if side=="corner": check(max_still<8,"corner escape without player intervention")
	quit(1 if failures else 0)
