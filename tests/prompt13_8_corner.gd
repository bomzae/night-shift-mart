extends "res://tests/fixture13_7.gd"

func run_checks() -> void:
	await starter_main()
	# A real fixed L corner in an open Main aisle. Repeated decisions reproduce the
	# watchdog-reset condition; no body pin, collision exception or position repair.
	Graybox.box(mart,"CornerEast",Vector3(0.2,2,3),Vector3(0.6,1,12),Color.GRAY)
	Graybox.box(mart,"CornerNorth",Vector3(3,2,0.2),Vector3(0,1,10.6),Color.GRAY)
	var drunk: DrunkCustomer=mart.get_node("Drunks").spawn_drunk()
	await place(drunk,Vector3(0.13,0.76,11.07))
	drunk._rng.seed=138
	var origin:=drunk.position
	var previous:=origin
	var maximum_step:=0.0
	var recovery_seen:=false
	var resets:=0
	for tick in range(900):
		if not recovery_seen:
			# Model route/bump churn observed in code, while actual wall physics blocks.
			if tick%12==0:
				drunk.reset_wander_route()
				drunk.wander_target=Vector3(1+float(tick%24)/24,0,10)
				resets+=1
			drunk._direction_wait=10
			drunk.bump_cooldown=1
			drunk.wander_direction=Vector3(1,0,-1).normalized()
		await frames(1)
		var count=drunk.get("local_recovery_count")
		if count!=null and count>0: recovery_seen=true
		maximum_step=maxf(maximum_step,drunk.position.distance_to(previous))
		previous=drunk.position
	check(recovery_seen,"actual spatial stagnation survives repeated target/route resets")
	check(drunk.position.distance_to(origin)>1.5,"open aisle escape uses autonomous movement after failed short steering")
	check(maximum_step<0.15,"corner recovery has no teleport")
	print("CORNER138 resets=",resets," recovery=",drunk.get("local_recovery_count")," displacement=",drunk.position.distance_to(origin)," step=",maximum_step)
	# Carry/Cart/knockdown are intentional immobility and reset only the local sample.
	var count=drunk.get("local_recovery_count")
	if count!=null:
		drunk.supported_by_cart=true
		drunk._observe_local_progress(6)
		check(drunk.local_recovery_count==count and drunk.local_still_time==0,"cart cargo excluded from autonomous recovery")
		drunk.supported_by_cart=false
		drunk.knockdown.hold_downed()
		drunk._observe_local_progress(6)
		check(drunk.local_recovery_count==count and drunk.local_still_time==0,"knockdown takes priority")
	print("Prompt 13.8 corner completed; failures: ",failures)
	quit(1 if failures else 0)
