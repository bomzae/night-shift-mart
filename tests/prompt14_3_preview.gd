extends SceneTree

const PREVIEW_PATH := "res://scenes/previews/normal_customer_blender_preview.tscn"
const OUTPUT_DIR := "res://artifacts/prompt14_3/godot"

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load(PREVIEW_PATH) as PackedScene
	_check(packed != null, "Godot preview scene loads")
	if packed == null:
		quit(1)
		return
	var preview := packed.instantiate() as Node3D
	root.add_child(preview)
	await process_frame
	await process_frame
	var customer := preview.get_node_or_null("NormalCustomer") as Node3D
	var camera := preview.get_node_or_null("Camera3D") as Camera3D
	_check(customer != null, "GLB instance exists in the isolated preview")
	_check(camera != null, "Preview camera exists")
	if customer == null or camera == null:
		quit(1)
		return
	var meshes := customer.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() >= 20, "GLB contains the character mesh parts")
	_check(customer.find_children("*", "CollisionShape3D", true, false).is_empty(), "GLB adds no gameplay collider")
	var bounds := _combined_bounds(meshes)
	var height := bounds.size.y
	_check(height > 1.45 and height < 1.8, "GLB height fits the existing 1.65m customer capsule; measured %.3fm" % height)
	_check(bounds.size.x > 0.60 and bounds.size.x < 0.72, "GLB width stays close to the existing 0.64m capsule; measured %.3fm" % bounds.size.x)
	var textured_materials := 0
	for mesh_instance in meshes:
		var mesh := mesh_instance as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface_idx in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface_idx) as BaseMaterial3D
			if material != null and material.albedo_texture != null:
				textured_materials += 1
	_check(textured_materials > 0, "GLB preserves the UV package artwork texture")
	print("PROMPT14_3 GLB bounds=", bounds, " mesh_count=", meshes.size(), " textured_surfaces=", textured_materials)
	if DisplayServer.get_name() != "headless":
		await _capture_views(preview, customer, camera)
	print("PROMPT14_3 PREVIEW completed failures=", failures)
	quit(1 if failures > 0 else 0)

func _combined_bounds(meshes: Array[Node]) -> AABB:
	var initialized := false
	var result := AABB()
	for node in meshes:
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var local := mesh.mesh.get_aabb()
		var global_box := mesh.global_transform * local
		if not initialized:
			result = global_box
			initialized = true
		else:
			result = result.merge(global_box)
	return result

func _capture_views(preview: Node3D, customer: Node3D, camera: Camera3D) -> void:
	var absolute_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var target := customer.global_position + Vector3(0, 0.83, 0)
	var views := {
		"front": Vector3(0, 0.9, -3.8),
		"three_quarter": Vector3(2.7, 1.1, -2.7),
		"side": Vector3(3.8, 0.9, 0),
		"rear": Vector3(0, 0.9, 3.8),
	}
	for view_name in ["front", "three_quarter", "side", "rear"]:
		camera.global_position = views[view_name]
		camera.look_at(target, Vector3.UP)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		var path := absolute_dir.path_join("customer_" + view_name + ".png")
		var error := screenshot.save_png(path)
		_check(error == OK, "Godot " + view_name + " screenshot saved")
		print("PROMPT14_3 screenshot=", path, " resolution=", screenshot.get_size())

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)
