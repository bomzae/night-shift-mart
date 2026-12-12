extends "res://tests/fixture13_7.gd"
## Main shopping lifecycle, observed with the same actor and physical starter stock.
## Headless verifies the states; a rendered run also saves frames and measures presentation.

const OUTPUT := "res://artifacts/prompt14_6/godot"
var observer: Camera3D
var rendered := DisplayServer.get_name() != "headless"
var cart_review := "--offscreen-cart-review" in OS.get_cmdline_user_args()
var capture_viewport: Viewport

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	await starter_main()
	player.set_physics_process(false)
	player.global_position = Vector3(-5, 0.01, 32)
	for layer: CanvasLayer in main.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	observer = Camera3D.new()
	capture_viewport = root
	if cart_review:
		# A GPU viewport on a private desktop can capture the two cart frames
		# without opening another review window on the player's desktop.
		var offscreen := SubViewport.new()
		offscreen.size = Vector2i(1280, 720)
		offscreen.world_3d = mart.get_world_3d()
		offscreen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(offscreen)
		offscreen.add_child(observer)
		capture_viewport = offscreen
	else:
		mart.add_child(observer)
	observer.fov = 49
	observer.make_current()
	if rendered:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var buyer := manager.spawn_customer([&"can"])
	if buyer == null or buyer.goods.is_empty():
		check(false, "Day 1 buyer reserves an available physical can")
		quit(1)
		return
	check(buyer._mesh.get_node_or_null("NormalCustomer") != null, "Real Main spawn contains the new normal-customer visual")
	var source := buyer.goods[0]
	await frames(60)
	await inspect_grab(buyer)
	await inspect_spill(buyer)
	var saw_shelf := false
	for tick in 4200:
		if not is_instance_valid(buyer) or buyer.state == BasicCustomer.State.CHECKOUT:
			break
		if buyer.state == BasicCustomer.State.SHOP and not saw_shelf and buyer.shopping_shelf != null:
			var shelf := buyer.shopping_shelf
			var offset := (buyer.global_position - shelf.global_position).slide(Vector3.UP).normalized()
			var along := Vector3.UP.cross(offset)
			var subject := buyer.global_position.lerp(shelf.global_position, 0.32)
			point_camera(subject + 1.85 * offset + 2.8 * along + Vector3.UP * 1.55, subject + Vector3.UP * 0.97)
			print("SHOP shelf=", shelf.name, " customer=", buyer.global_position, " physical_product=", source.global_position)
			await snapshot("shelf_approach")
			saw_shelf = true
		await frames(1)
	check(saw_shelf and is_instance_valid(buyer) and buyer.picked_items.size() == 1 and not is_instance_valid(source),
			"Original customer visits a stocked shelf and collects the reserved can")
	if not is_instance_valid(buyer) or buyer.state != BasicCustomer.State.CHECKOUT:
		check(false, "Original shopper arrives at checkout")
		quit(1)
		return
	check(manager.current_customer() == buyer and not buyer.resolved, "Shopper waits at checkout with their purchased item awaiting scan")
	var origin := buyer.global_position
	point_camera(origin + Vector3(-3.9, 1.75, -1.15), origin + Vector3(0, 1, 0.5))
	await snapshot("checkout_wait")
	await inspect_cart(buyer)
	if not cart_review: await inspect_group()
	print("STORE_OBSERVATION failures=", failures)
	quit(int(failures > 0))

func inspect_grab(buyer: BasicCustomer) -> void:
	player.global_position = buyer.global_position + Vector3(0, 0, -1.55)
	interaction.camera.look_at(buyer.global_position + Vector3.UP * 0.95)
	var start: Vector3 = interaction.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(start, start - interaction.camera.global_basis.z * interaction.grab_distance,
			3 | HumanSeparation.HUMAN_LAYER | HumanSeparation.MONSTER_LAYER, [player.get_rid()])
	var hit := mart.get_world_3d().direct_space_state.intersect_ray(query)
	check(hit.get("collider") == buyer, "Player's interaction ray actually hits ordinary customer capsule")
	interaction.toggle_grab()
	check(interaction.held_object == null, "Ordinary customer retains existing non-carryable behavior on player Grab")
	point_camera(start, buyer.global_position + Vector3.UP * 0.95)
	await snapshot("normal_customer_grab_attempt")
	player.global_position = Vector3(-5, 0.01, 32)

func inspect_spill(buyer: BasicCustomer) -> void:
	for tick in 360:
		if buyer.velocity.slide(Vector3.UP).length() >= buyer.knockdown.minimum_fall_speed and buyer.global_position.z < 33.8:
			break
		await frames(1)
	var movement := buyer.velocity.slide(Vector3.UP).normalized()
	var before := buyer.global_position
	point_camera(before + movement * 3.0 + Vector3(1.1, 1.45, 0), before + Vector3.UP * 1.02)
	await snapshot("store_walk")
	var hazard: SpillZone = mart.get_node("Accidents").create_spill(buyer.global_position + movement * 1.2)
	check(hazard != null, "Spill spawns on actual store floor ahead of the moving shopper")
	var down := false
	for tick in 300:
		if buyer.knockdown.phase == KnockdownState.Phase.DOWN:
			down = true
			break
		await frames(1)
	check(down, "Customer enters DOWN through actual moving body / Spill overlap")
	if not down: return
	var at := buyer.global_position
	point_camera(at + Vector3(2.35, 1.4, -2.1), at + Vector3.UP * 0.5)
	await snapshot("spill_knockdown")
	for tick in 180:
		if buyer.knockdown.phase == KnockdownState.Phase.IMMUNE: break
		await frames(1)
	check(buyer.knockdown.phase == KnockdownState.Phase.IMMUNE and buyer.knockdown.fall_count == 1,
			"Same shopper regains upright pose through normal knockdown recovery")
	at = buyer.global_position
	point_camera(at + Vector3(2.2, 1.65, -2.35), at + Vector3.UP * 0.96)
	await snapshot("spill_recovery")

func inspect_cart(buyer: BasicCustomer) -> void:
	var cart: ShoppingCart = mart.get_node("Cart")
	var parked := Transform3D(Basis.IDENTITY, buyer.global_position + Vector3(-2.3, 0.04, -0.3))
	cart.global_transform = parked
	PhysicsServer3D.body_set_state(cart.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, parked)
	cart.linear_velocity = Vector3.ZERO
	cart.angular_velocity = Vector3.ZERO
	await frames(2)
	check(cart.global_position.distance_to(parked.origin) < 0.15, "Cart has physically settled at the controlled checkout position")
	# A second loose can is a fixture. Carry, release, gravity and load detection are live.
	var can: GrabbableBody = preload("res://scenes/interactables/products/can.tscn").instantiate()
	mart.get_node("Products").add_child(can)
	can.global_position = cart.global_position + Vector3(0.7, 0.25, -2)
	player.global_position = cart.global_position + Vector3(0, 0.01, -1.82)
	await frames(25)
	interaction.camera.look_at(can.global_position)
	interaction.toggle_grab()
	check(interaction.held_object == can, "Player picks up a loose product beside the customer and cart")
	if interaction.held_object != can: return
	# Lift clear of the rim on the player's side, then turn the held product over the basket.
	interaction.camera.look_at(player.global_position + Vector3(1.7, 1.85, -0.4))
	await frames(45)
	interaction.camera.look_at(cart.global_position + Vector3.UP * 1.65)
	await frames(65)
	var held_position := can.global_position
	var over_basket := cart.to_local(held_position)
	var can_release := absf(over_basket.x) < 0.75 and absf(over_basket.z) < 0.9 and over_basket.y > 1.0
	check(can_release and interaction.held_object == can, "Player holds can over the actual cart basket")
	point_camera(cart.global_position + Vector3(0.3, 2.2, -3.8), cart.global_position + Vector3(0.9, 1.0, 0))
	if can_release: await snapshot("carrying_product")
	interaction.drop_held()
	await frames(120)
	cart.refresh_load()
	print("CART release=", held_position, " settled_local=", cart.to_local(can.global_position), " load=", cart.loaded_weight)
	check(cart.cargo.has(can) and is_equal_approx(cart.loaded_weight, can.weight), "Released physical can settles in basket and is counted once")
	check(not (buyer as Node is GrabbableBody) and cart.cargo.size() == 1 and cart.cargo[0] == can,
			"Cart contains only the product while the ordinary customer waits beside it")
	if cart.cargo.has(can): await snapshot("cart_loaded")

func inspect_group() -> void:
	# Use separate legal entry positions. All three execute the normal customer scene and AI.
	player.global_position = Vector3(-5.7, 0.01, 32)
	var group: Array[BasicCustomer] = []
	for offset in [-1.3, 0.0, 1.3]:
		var shopper := manager.spawn_customer([&"milk"], null, {"position": manager.exit_position() + Vector3.RIGHT * offset})
		if shopper != null: group.append(shopper)
	check(group.size() == 3, "Three additional ordinary shoppers coexist at the entrance")
	if group.size() != 3: return
	await frames(8)
	var center := group[1].global_position
	point_camera(center + Vector3(0.45, 1.75, -4.4), center + Vector3.UP * 1.02)
	await snapshot("multiple_customers")
	if not rendered: return
	# Identical AI/world snapshot for both samples; only two visual subtrees change visibility.
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for count in [1, 3]:
		for index in group.size():
			group[index]._mesh.visible = index < count
		for warmup in 12: await RenderingServer.frame_post_draw
		var samples: Array[float] = []
		var last := Time.get_ticks_usec()
		for sample in 90:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			samples.append((now - last) / 1000.0)
			last = now
		samples.sort()
		print("VISIBLE_MODELS count=", count, " frames=", samples.size(), " median_ms=", samples[45], " p95_ms=", samples[85],
				" draw_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				" primitives=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	main.process_mode = Node.PROCESS_MODE_INHERIT

func point_camera(from: Vector3, target: Vector3) -> void:
	observer.global_position = from
	observer.look_at(target)

func snapshot(label: String) -> void:
	if not rendered or (cart_review and label not in ["carrying_product", "cart_loaded"]): return
	await RenderingServer.frame_post_draw
	var image := capture_viewport.get_texture().get_image()
	# A view entirely inside a wall (or aimed into the background) is not visual evidence.
	var low := 1.0
	var high := 0.0
	for py in range(8, image.get_height(), 24):
		for px in range(8, image.get_width(), 24):
			var light := image.get_pixel(px, py).get_luminance()
			low = minf(low, light)
			high = maxf(high, light)
	check(high - low > 0.25 and image.save_png(OUTPUT.path_join(label + ".png")) == OK, "Saved nonempty Main viewport: " + label)
	# Snapshot resumes at frame_post_draw. Resume gameplay staging in the same
	# physics/process phase as the headless observation.
	await frames(1)
