extends SceneTree

const PREVIEW_PATH := "res://scenes/previews/normal_customer_blender_preview.tscn"
const CURRENT_MODEL := "res://assets/characters/normal_customer/normal_customer.glb"

var model_path := CURRENT_MODEL
var output_dir: String
var capture_store := true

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
	if model_path != CURRENT_MODEL:
		# Historical bounds and named parts describe the archived revision.
		var archived := load(model_path) as PackedScene
		_check(archived != null, "Archived GLB loads: " + model_path)
		if archived == null:
			preview.free()
			quit(1)
			return
		var current := preview.get_node("NormalCustomer") as Node3D
		var archived_customer := archived.instantiate() as Node3D
		archived_customer.transform = current.transform
		current.free()
		archived_customer.name = "NormalCustomer"
		preview.add_child(archived_customer)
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
	_check_revision(customer, bounds)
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
	print("Customer preview GLB bounds=", bounds, " mesh_count=", meshes.size(), " textured_surfaces=", textured_materials)
	if DisplayServer.get_name() != "headless":
		await _capture_views(customer, camera)
		preview.queue_free()
		await process_frame
		if capture_store:
			await _capture_store()
	print("Customer preview completed failures=", failures)
	quit(1 if failures > 0 else 0)

func _check_revision(_customer: Node3D, _bounds: AABB) -> void:
	push_error("Missing customer revision checks")
	failures += 1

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

func _capture_views(customer: Node3D, camera: Camera3D) -> void:
	var absolute_dir := ProjectSettings.globalize_path(output_dir)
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
		print("Preview screenshot=", path, " resolution=", screenshot.get_size())

func _capture_store() -> void:
	var main := load("res://scenes/main/main.tscn").instantiate() as Node3D
	root.add_child(main)
	await process_frame
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for layer in main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var character_scene := load(model_path) as PackedScene
	var character := character_scene.instantiate() as Node3D
	character.name = "TemporaryDirectionBCustomer"
	character.position = Vector3(0, 0, 19)
	character.rotation.y = PI
	main.add_child(character)
	var store_camera := Camera3D.new()
	store_camera.fov = 52
	main.add_child(store_camera)
	store_camera.global_position = Vector3(-3.5, 2.2, 13.5)
	store_camera.look_at(Vector3(0, .83, 19), Vector3.UP)
	store_camera.current = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(output_dir).path_join("customer_store.png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := root.get_texture().get_image().save_png(path)
	_check(error == OK, "Temporary GLB captured in the real Main store")
	print("Store screenshot=", path, " resolution=", root.size)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)
