extends "res://tests/fixture13_7.gd"

const CUSTOMER_MODEL := "res://assets/characters/normal_customer/normal_customer.glb"

func run_checks() -> void:
	await starter_main()
	# This fixture measures the approved model's exact materials, atlas and hand span.
	var first := manager.spawn_customer([&"can"], null, {"position": Vector3(-3.5, 0.01, 28), "appearance_preset": &"approved"})
	var second := manager.spawn_customer([&"milk"], null, {"position": Vector3(3.5, 0.01, 28), "appearance_preset": &"approved"})
	check(first != null and second != null, "Two regular shoppers spawn through the Main customer manager")
	if first == null or second == null:
		quit(1)
		return
	var left := _imported_model(first)
	var right := _imported_model(second)
	check(left != null and right != null and left != right, "Both customers own distinct instances of the approved GLB")
	if left == null or right == null:
		quit(1)
		return
	_compare_resources(left, right)
	_check_body(first, left)
	var independently_standing := second._mesh.transform
	var first_pose := first._mesh.transform
	var capsule_pose := (first.get_node("BodyCollision") as CollisionShape3D).global_transform
	check(first.knockdown.try_start(Vector3.RIGHT), "Ordinary customer enters knockdown through its gameplay state")
	first.knockdown.tick(first.knockdown.fall_down_time)
	check(not first._mesh.transform.is_equal_approx(first_pose), "Knockdown moves the imported figure's visual pivot")
	check(second._mesh.transform.is_equal_approx(independently_standing), "Another instance stays upright while using the same art resources")
	check((first.get_node("BodyCollision") as CollisionShape3D).global_transform.is_equal_approx(capsule_pose), "Knockdown retains the existing capsule transform")
	first.knockdown.finish_recovery()
	check(first._mesh.transform.is_equal_approx(first_pose), "Recovery restores the complete imported figure")
	print("Prompt 14.6 customer resources completed failures=", failures)
	quit(0 if failures == 0 else 1)

func _imported_model(customer: BasicCustomer) -> Node3D:
	for node in customer.find_children("*", "Node3D", true, false):
		if node.scene_file_path == CUSTOMER_MODEL:
			return node
	return null

func _compare_resources(first: Node3D, second: Node3D) -> void:
	var parts := first.find_children("*", "MeshInstance3D", true, false)
	var meshes := {}
	var materials := {}
	var textures := {}
	var shared_meshes := true
	var shared_materials := true
	var shared_textures := true
	var printed_surfaces := 0
	for part: MeshInstance3D in parts:
		var peer := second.get_node_or_null(first.get_path_to(part)) as MeshInstance3D
		if peer == null or peer == part or part.mesh == null or peer.mesh != part.mesh:
			shared_meshes = false
			continue
		meshes[part.mesh.get_rid()] = true
		for s in part.mesh.get_surface_count():
			var material := part.get_active_material(s) as BaseMaterial3D
			var other := peer.get_active_material(s) as BaseMaterial3D
			if material == null or other != material:
				shared_materials = false
				continue
			materials[material.get_rid()] = true
			if material.albedo_texture != null:
				printed_surfaces += 1
				textures[material.albedo_texture.get_rid()] = true
				shared_textures = shared_textures and other.albedo_texture == material.albedo_texture
	check(not parts.is_empty() and parts.size() == second.find_children("*", "MeshInstance3D", true, false).size() and shared_meshes, "Corresponding GLB mesh resources are shared across customers")
	check(materials.size() > 1 and shared_materials, "All corresponding GLB surface materials are shared across customers")
	check(shared_textures and printed_surfaces >= 2 and textures.size() == 1, "Shirt and shopping bag share one imported print atlas across customers")
	print("14.6 shared resources parts=", parts.size(), " meshes=", meshes.size(), " materials=", materials.size(), " print surfaces=", printed_surfaces, " atlases=", textures.size())

func _check_body(customer: BasicCustomer, model: Node3D) -> void:
	var body_shape := customer.get_node("BodyCollision") as CollisionShape3D
	var capsule := body_shape.shape as CapsuleShape3D
	check(capsule != null and is_equal_approx(capsule.height, 1.65) and is_equal_approx(capsule.radius, 0.32), "Customer collision capsule stays 0.64 m wide by 1.65 m tall")
	check(model.find_children("*", "CollisionObject3D", true, false).is_empty() and model.find_children("*", "CollisionShape3D", true, false).is_empty(), "Imported art has no collision bodies, triggers or shapes")
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var to_customer := customer.global_transform.affine_inverse() * part.global_transform
		for s in part.mesh.get_surface_count():
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var point := to_customer * vertex
				low = low.min(point)
				high = high.max(point)
	check(absf(low.y) < .012 and absf(high.y - 1.65) < .02, "Visual feet meet the customer floor and crown meets the capsule height")
	check(low.x < -.44 and high.x > .44 and absf((high.x - low.x) - .937) < .025, "Character retains the approved hand span outside the gameplay capsule")
	print("14.6 customer space vertices min=", low, " max=", high, " size=", high - low)
