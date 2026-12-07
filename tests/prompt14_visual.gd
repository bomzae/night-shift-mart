extends "res://tests/fixture13_7.gd"

func run_checks() -> void:
	await starter_main()
	var ordinary := manager.spawn_customer([&"can"])
	check(ordinary != null, "normal customer spawns in real Main")
	await frames(2)
	check(ordinary._mesh is CustomerToyVisual, "ordinary customer uses reusable toy visual")
	var body_collision: CollisionShape3D = ordinary.get_node("BodyCollision")
	check(body_collision.shape is CapsuleShape3D, "existing gameplay capsule remains")
	check(is_equal_approx(body_collision.shape.radius, 0.32), "existing customer collision radius remains 0.32m")
	check(is_equal_approx(body_collision.shape.height, 1.65), "existing customer collision height remains 1.65m")
	check(is_equal_approx(ordinary.move_speed, 2.2), "existing customer move speed remains 2.2m/s")
	check(ordinary.knockdown.visual == ordinary._mesh, "knockdown tilts the complete character visual root")
	check(ordinary._mesh.get_node_or_null("Head") != null and ordinary._mesh.get_node_or_null("Body") != null, "visual exposes named head and torso parts")
	check(ordinary._mesh.get_node_or_null("Left Sleeve") != null and ordinary._mesh.get_node_or_null("Right Leg") != null, "visual exposes limbs for future animation")
	check(ordinary._mesh.get_node("Head").mesh is ArrayMesh, "head uses custom chamfered polygon geometry")
	check(ordinary._mesh.get_node("Eye Sclera").mesh is ArrayMesh and ordinary._mesh.get_node("Left Shoe").mesh is ArrayMesh, "eyes and footwear follow the angular art direction")
	var visual_colliders := ordinary._mesh.find_children("*", "CollisionShape3D", true, false)
	check(visual_colliders.is_empty(), "decorative visual adds no collision geometry")
	check(ordinary.knockdown.try_start(Vector3.RIGHT), "regular customer knockdown remains available")
	ordinary.knockdown.tick(ordinary.knockdown.fall_down_time)
	check(ordinary._mesh.rotation.z > deg_to_rad(70) and ordinary._mesh.position.y < 0.5, "whole model uses the existing knockdown pose")
	ordinary.knockdown.finish_recovery()
	check(is_equal_approx(ordinary._mesh.position.y, 0.825), "visual pivot returns to original gameplay alignment")
	var tourist: BasicCustomer = load("res://scenes/interactables/basic_customer.tscn").instantiate()
	tourist.manager = manager
	tourist.set_meta("tourist", true)
	tourist.set_physics_process(false)
	root.add_child(tourist)
	await frames(2)
	check(tourist._mesh is MeshInstance3D and not (tourist._mesh is CustomerToyVisual), "tourist keeps the existing graybox visual")
	tourist.queue_free()
	print("VISUAL14 CHECK complete; normal radius=", body_collision.shape.radius, " height=", body_collision.shape.height, " speed=", ordinary.move_speed)
	if DisplayServer.get_name() != "headless":
		await capture_customer_views(ordinary)
	print("Visual 14 completed")
	quit(0)

func capture_customer_views(customer: BasicCustomer) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	root.size = Vector2i(1280, 720)
	customer.set_physics_process(false)
	customer.global_position = Vector3(0, 0.01, 19)
	customer.rotation = Vector3.ZERO
	for child in customer.get_children():
		if child is MeshInstance3D and child != customer._mesh: child.visible = false
	customer._mood.visible = false
	var camera := Camera3D.new()
	camera.name = "CustomerArtPreviewCamera"
	main.add_child(camera)
	camera.current = true
	camera.fov = 52.0
	var subject := customer.global_position + Vector3(0, 1.02, 0)
	var folder := ProjectSettings.globalize_path("res://artifacts/prompt14_1")
	DirAccess.make_dir_recursive_absolute(folder)
	for layer in main.find_children("*", "CanvasLayer", true, false): layer.visible = false
	var views := {
		"front": customer.global_position + Vector3(0, 1.02, -2.6),
		"three_quarter": customer.global_position + Vector3(1.84, 1.02, -1.84),
		"side": customer.global_position + Vector3(2.6, 1.02, 0),
		"rear": customer.global_position + Vector3(0, 1.02, 2.6),
		"store": Vector3(-3.5, 2.2, 13.5)
	}
	for view_name in ["front", "three_quarter", "side", "rear", "store"]:
		camera.global_position = views[view_name]
		camera.look_at(subject, Vector3.UP)
		if view_name == "store": camera.look_at(subject, Vector3.UP)
		await frames(5)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := folder.path_join("customer_%s.png" % view_name)
		image.save_png(path)
		print("VISUAL14 screenshot=", path, " size=", image.get_size(), " view=", view_name)
