extends "res://tests/fixture13_7.gd"
## Record one real Main customer from the entrance, through payment, to the exit.
## Run at --fixed-fps 60. The rendered run samples every third physics tick (20 fps).

var frames_directory := "res://.godot/p147_motion_frames"
var review_directory := "res://artifacts/prompt14_7"
var review_presets: Array[StringName] = [&"approved", &"approved", &"approved", &"approved"]
const STEP := 3
var rendered := DisplayServer.get_name() != "headless"
var observer: Camera3D
var buyer: BasicCustomer
var model: Node3D
var extra_shoppers: Array[BasicCustomer] = []
var frame_counts := {}
var checked_images := {}
var best_blink := -1
var review_viewport: Viewport

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	await starter_main()
	player.set_physics_process(false)
	player.global_position = Vector3(-5, 0.01, 32)
	for layer: CanvasLayer in main.find_children("*", "CanvasLayer", true, false): layer.hide()
	observer = Camera3D.new()
	review_viewport = root
	if "--offscreen-review" in OS.get_cmdline_user_args():
		var target := SubViewport.new()
		target.size = root.size
		target.world_3d = mart.get_world_3d()
		target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(target)
		target.add_child(observer)
		review_viewport = target
	else:
		mart.add_child(observer)
	observer.make_current()
	if rendered:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(review_directory))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(frames_directory))
	buyer = manager.spawn_customer([&"can"], null, {"appearance_preset": review_presets[0]})
	if buyer == null or buyer.goods.size() != 1:
		check(false, "Day 1 Main reserves one real starter-stock can for the shopper")
		quit(1)
		return
	model = buyer._mesh.get_node("NormalCustomer")
	# In the long central aisle there is room for the camera on either side.
	for tick in 1200:
		if buyer.global_position.z < 28 and buyer.velocity.z < -1.5: break
		await frames(1)
	var start := buyer.global_position
	await film("front_walk", 108)
	await film("side_walk", 90)
	check(buyer.global_position.distance_to(start) > 5.0, "Tracking views follow actual walking in the central aisle")
	for tick in 4500:
		if not is_instance_valid(buyer) or buyer.state == BasicCustomer.State.CHECKOUT: break
		await frames(1)
	if not is_instance_valid(buyer) or buyer.state != BasicCustomer.State.CHECKOUT:
		check(false, "Original shopper reaches checkout")
		quit(1)
		return
	check(manager.current_customer() == buyer and buyer.picked_items.size() == 1, "Original shopper collects the item and physically queues at checkout")
	await frames(30)
	var parked := buyer.global_position
	await film("checkout_idle", 150)
	check(buyer.global_position.distance_to(parked) < 0.03, "Checkout idle and bag motion are observed on a stationary shopper")
	await observe_blink()
	station = manager.checkout
	player.global_position = station.to_global(Vector3(0, 0.01, 1.25))
	interaction.camera.look_at(station.get_node("Scanner").global_position)
	await frames(2)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var scanned: bool = station.use_station(station.aimed_action())
	check(scanned and buyer.scanned == 1, "Player at the actual till scans the reserved item")
	await frames(35)
	# Keep the camera continuous across the payment transition.
	await film("paid_exit", 21)
	var old_sales := manager.sales
	interaction.camera.look_at(station.get_node("Payment").global_position)
	await frames(2)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var paid: bool = station.use_station(station.aimed_action())
	check(paid and buyer.state == BasicCustomer.State.EXIT and is_equal_approx(manager.sales - old_sales, 5.0),
			"Payment at the till records five dollars and dispatches this shopper to the exit")
	var departing := buyer.global_position
	await film("paid_exit", 144)
	var travel := buyer.velocity.slide(Vector3.UP)
	var alignment := model.global_basis.z.slide(Vector3.UP).normalized().dot(travel.normalized())
	print("PAID_EXIT initial=", departing, " after=", buyer.global_position, " speed=", travel.length(), " forward_dot=", alignment)
	check(buyer.global_position.distance_to(departing) > 3 and alignment > 0.8, "Departing visual faces its real exit travel")
	for tick in 1400:
		if not is_instance_valid(buyer): break
		await frames(1)
	check(not is_instance_valid(buyer), "Paid customer completes the physical exit")
	for index in 3:
		var distance := (index - 1) * 1.25
		var shopper := manager.spawn_customer([&"milk"], null, {
			"position": manager.exit_position() + Vector3.RIGHT * distance,
			"appearance_preset": review_presets[index + 1]})
		if shopper != null: extra_shoppers.append(shopper)
		await frames(8)
	check(extra_shoppers.size() == 3, "Three ordinary customer instances share the entrance and move under their own AI")
	if extra_shoppers.size() == 3:
		await film("multiple", 87)
	if rendered and failures == 0:
		var manifest := FileAccess.open(frames_directory.path_join("capture_manifest.json"), FileAccess.WRITE)
		manifest.store_string(JSON.stringify({"counts": frame_counts, "closed_eye": best_blink, "fps": 60 / STEP}))
	print("MOTION_REVIEW frames=", frame_counts, " blink_closed_index=", best_blink, " failures=", failures)
	quit(int(failures > 0))

func observe_blink() -> void:
	var saw_open := false
	for tick in 600:
		point_camera("blink")
		var blink_player := buyer._mesh.get("blink_player") as AnimationPlayer
		var closed := blink_player != null and blink_player.current_animation == &"Blink" and blink_player.current_animation_position >= 0.066 and blink_player.current_animation_position <= 0.103
		if tick % STEP == 0:
			var index := int(frame_counts.get("blink", 0))
			var still := ""
			if not saw_open and blink_player != null and blink_player.current_animation != &"Blink":
				saw_open = true
				still = "blink_open"
			if closed and best_blink == -1:
				best_blink = index
				still = "blink_closed"
			await exposure("blink", still)
			if best_blink >= 0 and index >= best_blink + 14: break
		await frames(1)
	check(saw_open and best_blink >= 0, "A natural checkout blink shows open and closed eyes in the recorded shot")

func film(shot: String, ticks: int) -> void:
	for tick in ticks:
		if not is_instance_valid(buyer) and shot != "multiple": break
		point_camera(shot)
		if tick % STEP == 0:
			var index := int(frame_counts.get(shot, 0))
			var pose_index := 24 if shot == "paid_exit" else 13
			await exposure(shot, shot if index == pose_index else "")
		await frames(1)

func point_camera(shot: String) -> void:
	var actor := extra_shoppers[1] if shot == "multiple" else buyer
	var target := actor.global_position + Vector3.UP * 0.92
	var offset := Vector3.ZERO
	observer.fov = 44
	match shot:
		"front_walk": offset = Vector3(0.72, 0.47, -2.85)
		"side_walk": offset = Vector3(2.95, 0.40, -0.36)
		"checkout_idle", "blink":
			var front := model.global_basis.z.slide(Vector3.UP).normalized()
			# Offset along the tote side. Keep both the face and the marked paper bag in view.
			var diagonal := (front + 0.34 * Vector3.UP.cross(front)).normalized()
			if shot == "blink":
				target = actor.global_position + Vector3.UP * 1.36
				offset = diagonal * 1.1 + Vector3.UP * 0.08
				observer.fov = 34
			else:
				offset = diagonal * 2.85 + Vector3.UP * 0.52
		"paid_exit": offset = Vector3(-2.5, 0.67, -2.05)
		"multiple":
			target = Vector3.ZERO
			for member in extra_shoppers: target += member.global_position
			target = target / float(extra_shoppers.size()) + Vector3.UP * 1.0
			offset = Vector3(0.54, 0.8, -4.05)
	observer.global_position = target + offset
	observer.look_at(target)

func exposure(shot: String, still: String) -> void:
	var index := int(frame_counts.get(shot, 0))
	frame_counts[shot] = index + 1
	if index == 0:
		var subject := extra_shoppers[1] if shot == "multiple" else buyer
		var face := subject.global_position + Vector3.UP * 1.35
		var ray := PhysicsRayQueryParameters3D.create(observer.global_position, face, 1,
				[subject.get_rid(), player.get_rid()])
		check(mart.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),
				"Store geometry does not occlude the shopper's face in " + shot)
	if not rendered: return
	await RenderingServer.frame_post_draw
	var img := review_viewport.get_texture().get_image()
	var file := "%s_%04d.png" % [shot, index]
	if not checked_images.has(shot):
		checked_images[shot] = true
		var light := 0.0
		var dark := 1.0
		for y in range(8, img.get_height(), 24):
			for x in range(8, img.get_width(), 24):
				var value := img.get_pixel(x, y).get_luminance()
				light = maxf(light, value)
				dark = minf(dark, value)
		check(light - dark > 0.3, "Camera sees store geometry for shot " + shot)
	if img.save_png(frames_directory.path_join(file)) != OK:
		check(false, "Write review frame " + file)
	if not still.is_empty():
		check(img.save_png(review_directory.path_join(still + ".png")) == OK, "Saved review pose " + still)
