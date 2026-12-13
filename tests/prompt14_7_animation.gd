extends "res://tests/fixture13_7.gd"
## Sample the displayed parts on actual shopping customers, independently of clip state labels.

func run_checks() -> void:
	await starter_main()
	# This gait reference measures the original tote and its follow-through.
	var buyer := manager.spawn_customer([&"can"], null, {"appearance_preset": &"approved"})
	if not is_instance_valid(buyer):
		check(false, "Main spawns the animation test shopper")
		quit(1)
		return
	var left := visual_part(buyer, "L Sole")
	var right := visual_part(buyer, "R Sole")
	var arm := visual_part(buyer, "L Hand")
	var bag := visual_part(buyer, "Accessory | Folded paper shopper")
	if left == null or right == null or arm == null or bag == null:
		quit(1)
		return
	var minimum := INF
	var maximum := -INF
	var opposite := 0
	var sampled := 0
	var last_delta := Vector2.ZERO
	var bag_angle := 0.0
	var bag_at_rest := local_part_transform(buyer, bag).basis.orthonormalized().get_rotation_quaternion()
	var has_take := false
	var idle_at_shelf := false
	for tick in 4300:
		await frames(1)
		if buyer.state == BasicCustomer.State.SHOP:
			has_take = true
			if buyer.get_real_velocity().slide(Vector3.UP).length() < 0.08:
				idle_at_shelf = idle_at_shelf or buyer._mesh.locomotion_player.current_animation == &"Idle"
		if buyer.state == BasicCustomer.State.CHECKOUT:
			break
		if buyer.get_real_velocity().slide(Vector3.UP).length() > 1.7:
			var foot_z := center(buyer, left).z
			var gap := foot_z - center(buyer, right).z
			minimum = minf(minimum, gap)
			maximum = maxf(maximum, gap)
			var pose := Vector2(foot_z, center(buyer, arm).z)
			if last_delta != Vector2.ZERO:
				var change := pose - last_delta
				if absf(change.x) > 0.002 and absf(change.y) > 0.001:
					sampled += 1
					if change.x * change.y < 0.0: opposite += 1
			last_delta = pose
			var rotation_now := local_part_transform(buyer, bag).basis.orthonormalized().get_rotation_quaternion()
			bag_angle = maxf(bag_angle, bag_at_rest.angle_to(rotation_now))
		else:
			last_delta = Vector2.ZERO
	check(has_take and buyer.picked_items.size() == 1 and manager.current_customer() == buyer, "moving and shopping clips preserve the actual can purchase and checkout queue")
	check(idle_at_shelf, "shopper idles when it stops to collect the reserved can")
	check(minimum < -0.09 and maximum > 0.09, "the feet alternate front and back on the walking shopper")
	check(sampled > 30 and opposite > 0.65 * sampled, "left arm swings against its own foot through most of the stride")
	check(bag_angle > deg_to_rad(0.6), "shopping bag has visible secondary motion during walking")
	print("WALK gap_min_max_m=", Vector2(minimum, maximum), " opposing_samples=", opposite, "/", sampled, " bag_degrees=", rad_to_deg(bag_angle))

	await inspect_idle_and_blink(buyer)
	await inspect_paid_exit(buyer)
	await inspect_cadence()
	await inspect_blocked_walk()
	inspect_blink_during_walk()
	print("Prompt 14.7 animation completed; failures: ", failures)
	quit(1 if failures else 0)

func visual_part(customer: BasicCustomer, part_name: String) -> MeshInstance3D:
	var part := customer._mesh.find_child(part_name, true, false) as MeshInstance3D
	if part == null:
		check(false, "customer exposes approved mesh " + part_name)
	return part

func local_part_transform(customer: BasicCustomer, part: MeshInstance3D) -> Transform3D:
	return customer.global_transform.affine_inverse() * part.global_transform

func center(customer: BasicCustomer, part: MeshInstance3D) -> Vector3:
	return local_part_transform(customer, part) * part.get_aabb().get_center()

func inspect_idle_and_blink(buyer: BasicCustomer) -> void:
	var neighbor := manager.spawn_customer([&"milk"], null, {"position": Vector3(7, 0.01, 30)})
	if neighbor == null:
		check(false, "second shopper spawns for the independent blink sample")
		return
	neighbor.state = BasicCustomer.State.EVENT_WAIT
	var eye := visual_part(buyer, "L Eye | Ivory")
	var other_eye := visual_part(neighbor, "L Eye | Ivory")
	var chest := visual_part(buyer, "Torso | Folded citrus carton")
	if eye == null or other_eye == null or chest == null: return
	# Wait for the checkout arrival deceleration before measuring an idle stance.
	await frames(75)
	var start_position := buyer.global_position
	var start_yaw := buyer.rotation.y
	var min_y := INF
	var max_y := -INF
	var independent_close := [false, false]
	var min_aperture := 1.0
	var blink_count := 0
	var was_shut := false
	for tick in 720:
		await frames(1)
		var chest_y := center(buyer, chest).y
		min_y = minf(min_y, chest_y)
		max_y = maxf(max_y, chest_y)
		var aperture := eye.global_basis.get_scale().abs().y
		var other_aperture := other_eye.global_basis.get_scale().abs().y
		min_aperture = minf(min_aperture, aperture)
		if aperture < 0.4 and other_aperture > 0.85: independent_close[0] = true
		if other_aperture < 0.4 and aperture > 0.85: independent_close[1] = true
		if aperture < 0.4 and not was_shut: blink_count += 1
		was_shut = aperture < 0.4
	check(max_y - min_y > 0.001 and max_y - min_y < 0.035, "idle shopper breathes within a small visible range")
	check(buyer.global_position.distance_to(start_position) < 0.05 and absf(angle_difference(start_yaw, buyer.rotation.y)) < 0.01, "checkout idle does not translate or twitch the customer body")
	check(blink_count >= 2 and min_aperture > 0.005 and eye.is_visible_in_tree(), "eyes blink repeatedly and retain a visible closed shape")
	check(independent_close[0] and independent_close[1], "each customer blinks while the other customer's eyes are open")
	print("IDLE breath_m=", max_y - min_y, " blinks_in_12s=", blink_count, " minimum_eye_scale=", min_aperture)

func inspect_paid_exit(buyer: BasicCustomer) -> void:
	station = manager.checkout
	player.set_physics_process(false)
	player.global_position = station.global_position + Vector3(0, 0.01, 1.25)
	var scanned: bool = station.use_station("scan")
	await frames(33)
	var paid: bool = station.use_station("pay")
	check(scanned and paid and buyer.state == BasicCustomer.State.EXIT and manager.sales == 5, "checkout scans the reserved item and pays exactly $5 before exiting")
	if not paid: return
	var previous := buyer.global_position
	var start_scale := buyer.scale
	var max_scale_delta := 0.0
	var fast_ticks := 0
	var aligned := 0
	var backwards := 0
	var longest_backwards := 0
	var max_yaw_step := 0.0
	var yaw := buyer.rotation.y
	for tick in 2200:
		await frames(1)
		if not is_instance_valid(buyer): break
		var step := (buyer.global_position - previous).slide(Vector3.UP)
		previous = buyer.global_position
		max_scale_delta = maxf(max_scale_delta, start_scale.distance_to(buyer.scale))
		max_yaw_step = maxf(max_yaw_step, absf(angle_difference(yaw, buyer.rotation.y)))
		yaw = buyer.rotation.y
		if step.length() < 0.012: continue
		var dot := step.normalized().dot(-buyer.global_basis.z)
		fast_ticks += 1
		if dot >= 0.90: aligned += 1
		backwards = backwards + 1 if dot < -0.5 else 0
		longest_backwards = maxi(longest_backwards, backwards)
	check(fast_ticks > 30 and aligned > 0.80 * fast_ticks and longest_backwards < 24, "paid customer turns and then faces the actual exit travel through the route")
	check(max_yaw_step < deg_to_rad(30), "the paid turn is spread over multiple physics ticks")
	check(max_scale_delta < 0.00001, "repeated turning preserves the physical customer's unit scale")
	check(not is_instance_valid(buyer) and manager.exited_count >= 1, "paid customer physically reaches the exit")
	print("EXIT aligned=", aligned, "/", fast_ticks, " longest_backwards_ticks=", longest_backwards, " largest_yaw_step_deg=", rad_to_deg(max_yaw_step))

func inspect_blink_during_walk() -> void:
	# Give both instances the exact same stride phase so only one eye layer differs.
	var scene := preload("res://scenes/characters/normal_customer_visual.tscn")
	var blinking := scene.instantiate() as NormalCustomerMotion
	var control := scene.instantiate() as NormalCustomerMotion
	root.add_child(blinking)
	root.add_child(control)
	blinking._until_blink = 0.50
	control._until_blink = 10.0
	var moving_parts := ["L Sole", "R Hand", "Accessory | Folded paper shopper"]
	var closed_samples := 0
	var same_stride := true
	var eye := blinking.find_child("L Eye | Ivory", true, false) as MeshInstance3D
	var open_eye := control.find_child("L Eye | Ivory", true, false) as MeshInstance3D
	for i in 45:
		blinking.advance_motion(2.2, 1.0 / 60.0)
		control.advance_motion(2.2, 1.0 / 60.0)
		if eye.global_basis.get_scale().y < 0.40 and open_eye.global_basis.get_scale().y > 0.85:
			closed_samples += 1
			for part_name in moving_parts:
				var a := blinking.find_child(part_name, true, false) as Node3D
				var b := control.find_child(part_name, true, false) as Node3D
				same_stride = same_stride and a.global_transform.is_equal_approx(b.global_transform)
	check(closed_samples >= 2 and same_stride, "blinking mid-stride preserves the rendered shoe, hand and bag poses")
	blinking.queue_free()
	control.queue_free()

func inspect_cadence() -> void:
	var strides := []
	for speed: float in [1.1, 2.2]:
		var walker := manager.spawn_customer([&"can"], null, {"position": Vector3(0, 0.01, 23)})
		if walker == null:
			check(false, "cadence shopper spawns")
			return
		walker.move_speed = speed
		walker.waypoints = [Vector3(0, 0.01, 9)]
		var left := visual_part(walker, "L Sole")
		var right := visual_part(walker, "R Sole")
		if left == null or right == null: return
		await frames(25)
		var start := walker.global_position
		var last_crossing := start
		var crossed := false
		var stride_lengths: Array[float] = []
		var previous_gap := center(walker, left).z - center(walker, right).z
		var last_foot := left.to_global(left.get_aabb().get_center())
		var was_planted := false
		var planted_samples := 0
		var planted_travel := 0.0
		for tick in 150:
			await frames(1)
			var foot := left.to_global(left.get_aabb().get_center())
			var left_box := left.global_transform * left.get_aabb()
			var right_box := right.global_transform * right.get_aabb()
			var planted := left_box.position.y < 0.02 and right_box.position.y > 0.03
			if planted and was_planted:
				planted_samples += 1
				planted_travel += (foot - last_foot).slide(Vector3.UP).length()
			was_planted = planted
			last_foot = foot
			var gap := center(walker, left).z - center(walker, right).z
			if previous_gap < 0.0 and gap >= 0.0:
				if crossed:
					stride_lengths.append(last_crossing.distance_to(walker.global_position))
				last_crossing = walker.global_position
				crossed = true
			previous_gap = gap
		check(walker.global_position.distance_to(start) > speed * 2.1, "cadence sample moves freely at %.1f m/s" % speed)
		check(not stride_lengths.is_empty(), "left foot completes full strides at %.1f m/s" % speed)
		if stride_lengths.is_empty(): return
		stride_lengths.sort()
		strides.append(stride_lengths[stride_lengths.size() / 2])
		var slide_speed := planted_travel * Engine.physics_ticks_per_second / maxi(1, planted_samples)
		check(planted_samples > 10 and slide_speed < speed * 0.2, "loaded shoe stays planted during single support at %.1f m/s" % speed)
		print("CADENCE body_speed_m_s=", speed, " complete_cycles=", stride_lengths.size(), " median_m_per_cycle=", strides.back(), " planted_shoe_slide_m_s=", slide_speed, " planted_samples=", planted_samples)
		# Reuse the clear starting position for the other speed and exclude crowd steering.
		manager.remove_customer(walker)
		await frames(3)
	check(absf(strides[0] - strides[1]) < 0.10, "distance per stride stays consistent as customer speed doubles")

func inspect_blocked_walk() -> void:
	const START := Vector3(0, 0.01, 19)
	var wall := Graybox.box(mart, "AnimationTestWall", Vector3(4, 2, 0.2), START + Vector3(0, 1.0, -1.1), Color.GRAY)
	var walker := manager.spawn_customer([&"can"], null, {"position": START})
	if walker == null:
		check(false, "blocked-walk test shopper spawns")
		return
	walker.waypoints = [START + Vector3(0, 0, -4)]
	var sole := visual_part(walker, "L Sole")
	if sole == null: return
	var on_wall := false
	for i in 60:
		await frames(1)
		if walker.is_on_wall():
			on_wall = true
			break
	check(on_wall, "shopper physically contacts a wall with its waypoint still beyond it")
	await frames(12)
	var min_z := INF
	var max_z := -INF
	var initial := walker.global_position
	for tick in 22:
		await frames(1)
		var z := center(walker, sole).z
		min_z = minf(min_z, z)
		max_z = maxf(max_z, z)
	check(not walker.waypoints.is_empty() and walker.global_position.distance_to(initial) < 0.04 and max_z - min_z < 0.025, "blocked walker settles its foot despite an outstanding target")
	print("BLOCKED displacement_m=", walker.global_position.distance_to(initial), " foot_travel_m=", max_z - min_z)
	wall.queue_free()
	await frames(12)
	var motion: Node = walker._mesh
	check(motion.locomotion_player.current_animation == &"Walk", "removing the wall resumes the walk")
	check(walker.knockdown.try_start(Vector3.RIGHT), "walking shopper enters the existing knockdown")
	await frames(15)
	check(walker.knockdown.active() and not motion.locomotion_player.is_playing() and not motion.blink_player.is_playing(), "knockdown has exclusive control of the pose")
	await frames(90)
	check(not walker.knockdown.active() and motion.locomotion_player.is_playing(), "gameplay recovery resumes the ordinary shopper animation")
