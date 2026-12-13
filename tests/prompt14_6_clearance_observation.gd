extends "res://tests/fixture13_7.gd"
## Observe the approved visual at gameplay distances. Human separation is soft.

func run_checks() -> void:
	await starter_main()
	# Compare the same cheeks, tote and clearance as the original 14.6 measurement.
	var first := manager.spawn_customer([&"can"], null, {"position": Vector3(-0.08, 0.01, 18), "appearance_preset": &"approved"})
	var second := manager.spawn_customer([&"watermelon"], null, {"position": Vector3(0.08, 0.01, 22), "appearance_preset": &"approved"})
	check(is_instance_valid(first) and is_instance_valid(second), "Main admits both customers to the aisle")
	if first == null or second == null:
		quit(1)
		return
	first.waypoints = [Vector3(-0.08, 0.01, 22)]
	second.waypoints = [Vector3(0.08, 0.01, 18)]
	var head_a := first._mesh.find_child("Head*cheeks*", true, false) as MeshInstance3D
	var head_b := second._mesh.find_child("Head*cheeks*", true, false) as MeshInstance3D
	check(head_a != null and head_b != null, "crossing samples the approved cheek meshes in Main")
	if head_a == null or head_b == null:
		quit(1)
		return
	var triangles := head_a.mesh.get_faces()
	var nearest := INF
	var overlap_ticks := 0
	for tick in range(108):
		await frames(1)
		var distance := first.global_position.distance_to(second.global_position)
		nearest = minf(nearest, distance)
		if distance > 0.85:
			continue
		var midpoint := (head_a.to_global(head_a.get_aabb().get_center()) + head_b.to_global(head_b.get_aabb().get_center())) * 0.5
		if inside_head(head_a.to_local(midpoint), triangles) and inside_head(head_b.to_local(midpoint), triangles):
			overlap_ticks += 1
	check(first.position.z > second.position.z, "both shoppers pass under their normal motors")
	print("CROSSING minimum_center_m=%.3f head_overlap_ticks=%d tick_rate=%d" % [nearest, overlap_ticks, Engine.physics_ticks_per_second])

	var shelf_gap := INF
	var shopping_samples := 0
	for tick in range(5200):
		await frames(1)
		if first.state == BasicCustomer.State.SHOP:
			var shelf := first.shopping_shelf
			var deck := shelf.get_node("Deck") as StaticBody3D
			var shape := deck.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D
			var front := (shape.shape as BoxShape3D).size.z * 0.5
			shelf_gap = minf(shelf_gap, minimum_projection(first._mesh, shape.global_basis.z, shape.global_position) - front)
			shopping_samples += 1
		if not first.picked_items.is_empty():
			break
	check(shopping_samples > 0 and not first.picked_items.is_empty(), "shopper reaches the shelf and picks up the reserved can")
	check(shopping_samples > 0 and shelf_gap > 0.0, "the approved visual stays clear of the deck during the can pickup")
	print("SHOP front_plane_clearance_m=%.3f sampled_shop_ticks=%d" % [shelf_gap, shopping_samples])

	check(first.knockdown.try_start(Vector3.RIGHT), "knockdown starts after the shopping sample")
	var low_point := INF
	var down_height := INF
	for tick in range(120):
		await frames(1)
		if first.knockdown.active():
			var height := minimum_projection(first._mesh, Vector3.UP, Vector3.ZERO)
			low_point = minf(low_point, height)
			if first.knockdown.phase == KnockdownState.Phase.DOWN:
				down_height = height
		elif first.knockdown.phase == KnockdownState.Phase.IMMUNE:
			break
	check(down_height < INF and first.knockdown.phase == KnockdownState.Phase.IMMUNE, "shopper completes the existing fall and recovery")
	# 14.6 reference minima for this level can-shelf scenario were -0.272 / -0.140 m.
	check(low_point >= -0.282 and down_height >= -0.150, "locomotion does not deepen the pre-existing knockdown floor intersection")
	check(absf(first._mesh.rotation.z) < 0.001, "the complete visual returns upright before walking resumes")
	print("KNOCKDOWN min_world_y_m=%.3f down_world_y_m=%.3f" % [low_point, down_height])
	await inspect_cart_fit()
	print("Prompt 14.6 clearance observation completed; failures: ", failures)
	quit(1 if failures else 0)

func inspect_cart_fit() -> void:
	# Stage a standing customer over the actual basket to check the fit of the art.
	# Ordinary customers have no player carry action. Gravity and the cart stay live.
	var cart: ShoppingCart = mart.get_node("Cart")
	var floor_shape: CollisionShape3D = cart.get_node("FloorCollision")
	var deck := floor_shape.position.y + (floor_shape.shape as BoxShape3D).size.y * 0.5
	var shopper := manager.spawn_customer([&"milk"], null, {"position": cart.to_global(Vector3.UP * (deck + 0.10)), "appearance_preset": &"approved"})
	if shopper == null:
		check(false, "cart-fit shopper spawned")
		return
	shopper.state = BasicCustomer.State.EVENT_WAIT
	await frames(45)
	var on_basket := false
	for i in shopper.get_slide_collision_count():
		if shopper.get_slide_collision(i).get_collider() == cart:
			on_basket = true
	check(on_basket, "controlled standing shopper is supported by the actual cart")
	var left: CollisionShape3D = cart.get_node("LeftCollision")
	var right: CollisionShape3D = cart.get_node("RightCollision")
	var inside_left := left.position.x + (left.shape as BoxShape3D).size.x * 0.5
	var inside_right := right.position.x - (right.shape as BoxShape3D).size.x * 0.5
	var axis := cart.global_basis.x.normalized()
	var gap_left := minimum_projection(shopper._mesh, axis, cart.global_position) - inside_left
	var gap_right := inside_right + minimum_projection(shopper._mesh, -axis, cart.global_position)
	check(minf(gap_left, gap_right) > 0.0 and cart.cargo.is_empty(), "centered standing visual clears both rails and does not become cargo")
	print("STAGED_CART left_gap_m=%.3f right_gap_m=%.3f cargo_count=%d" % [gap_left, gap_right, cart.cargo.size()])

func minimum_projection(visual: Node3D, axis: Vector3, origin: Vector3) -> float:
	var lowest := INF
	for part: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		var transform := part.global_transform
		for surface in part.mesh.get_surface_count():
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for point in vertices:
				lowest = minf(lowest, (transform * point - origin).dot(axis))
	return lowest

func inside_head(point: Vector3, faces: PackedVector3Array) -> bool:
	# Odd crossings of a closed mesh put this witness point inside the cheeks.
	var outside := point + Vector3(1.74, 0.31, 0.27)
	var hits := 0
	for i in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(point, outside, faces[i], faces[i + 1], faces[i + 2]) != null:
			hits += 1
	return hits % 2 == 1
