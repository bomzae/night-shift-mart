extends "res://tests/fixture13_7.gd"

func run_checks() -> void:
	await starter_main()
	var ordinary := manager.spawn_customer([&"can"])
	check(ordinary != null, "normal customer spawns in real Main")
	await frames(2)
	var model := ordinary._mesh.get_node_or_null("NormalCustomer")
	check(model != null and model.scene_file_path == "res://assets/characters/normal_customer/normal_customer.glb", "ordinary customer uses the approved Blender scene")
	var body_collision: CollisionShape3D = ordinary.get_node("BodyCollision")
	check(body_collision.shape is CapsuleShape3D, "existing gameplay capsule remains")
	check(is_equal_approx(body_collision.shape.radius, 0.32), "existing customer collision radius remains 0.32m")
	check(is_equal_approx(body_collision.shape.height, 1.65), "existing customer collision height remains 1.65m")
	check(is_equal_approx(ordinary.move_speed, 2.2), "existing customer move speed remains 2.2m/s")
	check(ordinary.knockdown.visual == ordinary._mesh, "knockdown tilts the complete character visual root")
	# These mesh topology contracts and historical screenshots belong to the procedural asset.
	var legacy_visual := preload("res://scenes/characters/customer_toy_visual.tscn").instantiate() as CustomerToyVisual
	legacy_visual.hide()
	ordinary._mesh.add_child(legacy_visual)
	check(legacy_visual.get_node_or_null("Head") != null and legacy_visual.get_node_or_null("Body") != null, "visual exposes named head and torso parts")
	check(legacy_visual.get_node_or_null("Left Sleeve") != null and legacy_visual.get_node_or_null("Right Leg") != null, "visual exposes limbs for future animation")
	check(legacy_visual.get_node("Head").mesh is ArrayMesh, "head uses custom chamfered polygon geometry")
	check(legacy_visual.get_node("Eye Sclera").mesh is ArrayMesh and legacy_visual.get_node("Left Shoe").mesh is ArrayMesh, "eyes and footwear follow the angular art direction")
	check(legacy_visual.get_node_or_null("Swept Fringe") != null and legacy_visual.get_node_or_null("Left Temple Hair") != null, "angular fringe and temple hair complete the hair silhouette")
	var critical_parts := ["Head", "Hair Crown", "Swept Fringe", "Left Temple Hair", "Body", "Left Sleeve", "Left Leg", "Left Shoe", "Left Sole"]
	for part_name in critical_parts:
		var part := legacy_visual.get_node(part_name) as MeshInstance3D
		check(_mesh_edges_are_closed(part.mesh), "%s mesh has a closed two-manifold surface" % part_name)
		check(_mesh_triangles_face_outward(part.mesh), "%s triangle winding agrees with face normals" % part_name)
	var every_mesh_is_solid := true
	for part in legacy_visual.get_children():
		if part is MeshInstance3D:
			var closed := _mesh_edges_are_closed(part.mesh)
			var wound := _mesh_triangles_face_outward(part.mesh)
			var part_is_solid := closed and wound
			every_mesh_is_solid = every_mesh_is_solid and part_is_solid
	check(every_mesh_is_solid, "all character parts are closed solids with outward-facing triangles")
	var body_material := (legacy_visual.get_node("Body") as MeshInstance3D).material_override as StandardMaterial3D
	check(body_material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and is_equal_approx(body_material.albedo_color.a, 1.0), "character material is opaque")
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
	check(tourist._mesh is TouristMotion and tourist._mesh.has_node("NormalCustomer/AnimationPlayer") and tourist._mesh.find_child("Bucket", true, false) != null, "tourist uses the visitor wardrobe and approved locomotion rig")
	tourist.queue_free()
	print("VISUAL14 CHECK complete; normal radius=", body_collision.shape.radius, " height=", body_collision.shape.height, " speed=", ordinary.move_speed)
	if failures == 0 and DisplayServer.get_name() != "headless":
		(model as Node3D).hide()
		legacy_visual.show()
		await capture_customer_views(ordinary)
	print("Visual 14 completed")
	quit(1 if failures else 0)

func _mesh_edges_are_closed(mesh: Mesh) -> bool:
	if not mesh is ArrayMesh or mesh.get_surface_count() != 1:
		return false
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var edge_counts: Dictionary = {}
	for index in range(0, vertices.size(), 3):
		var keys := [_point_key(vertices[index]), _point_key(vertices[index + 1]), _point_key(vertices[index + 2])]
		for edge in [[0, 1], [1, 2], [2, 0]]:
			var first: String = keys[edge[0]]
			var second: String = keys[edge[1]]
			var edge_key := first + "|" + second if first < second else second + "|" + first
			edge_counts[edge_key] = int(edge_counts.get(edge_key, 0)) + 1
	for count in edge_counts.values():
		if count != 2:
			return false
	return not edge_counts.is_empty()

func _mesh_triangles_face_outward(mesh: Mesh) -> bool:
	if not mesh is ArrayMesh or mesh.get_surface_count() != 1:
		return false
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index in range(0, vertices.size(), 3):
		var cross := (vertices[index + 1] - vertices[index]).cross(vertices[index + 2] - vertices[index])
		if cross.length_squared() < 0.0000000000000001 or cross.dot(normals[index]) <= 0.0:
			return false
	return true

func _point_key(point: Vector3) -> String:
	return "%d,%d,%d" % [roundi(point.x * 100000.0), roundi(point.y * 100000.0), roundi(point.z * 100000.0)]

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
	var folder := ProjectSettings.globalize_path("res://artifacts/prompt14_2")
	DirAccess.make_dir_recursive_absolute(folder)
	for layer in main.find_children("*", "CanvasLayer", true, false): layer.visible = false
	var views := {
		"front": customer.global_position + Vector3(0, 1.02, -2.6),
		"three_quarter": customer.global_position + Vector3(1.84, 1.02, -1.84),
		"side": customer.global_position + Vector3(2.6, 1.02, 0),
		"rear": customer.global_position + Vector3(0, 1.02, 2.6),
		"face_detail": customer.global_position + Vector3(0, 1.52, -1.25),
		"body_detail": customer.global_position + Vector3(0, 0.90, -1.55),
		"store": Vector3(-3.5, 2.2, 13.5)
	}
	for view_name in ["front", "three_quarter", "side", "rear", "face_detail", "body_detail", "store"]:
		camera.global_position = views[view_name]
		var camera_target := subject
		camera.fov = 52.0
		if view_name == "face_detail":
			camera_target = customer.global_position + Vector3(0, 1.55, 0)
			camera.fov = 36.0
		elif view_name == "body_detail":
			camera_target = customer.global_position + Vector3(0, 0.93, 0)
			camera.fov = 42.0
		camera.look_at(camera_target, Vector3.UP)
		if view_name == "store": camera.look_at(subject, Vector3.UP)
		await frames(5)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := folder.path_join("customer_%s.png" % view_name)
		image.save_png(path)
		print("VISUAL14 screenshot=", path, " size=", image.get_size(), " view=", view_name)
