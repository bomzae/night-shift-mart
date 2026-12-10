extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	root.size = Vector2i(1280, 720)
	var main := load("res://scenes/main/main.tscn").instantiate() as Node3D
	root.add_child(main)
	await process_frame
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for layer in main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var character_scene := load("res://assets/characters/normal_customer/normal_customer.glb") as PackedScene
	var character := character_scene.instantiate() as Node3D
	character.name = "TemporaryDirectionBCustomer"
	character.position = Vector3(0, 0, 19)
	character.rotation.y = PI
	main.add_child(character)
	var camera := Camera3D.new()
	camera.name = "TemporaryStorePreviewCamera"
	camera.fov = 52
	main.add_child(camera)
	camera.global_position = Vector3(-3.5, 2.2, 13.5)
	camera.look_at(Vector3(0, .83, 19), Vector3.UP)
	camera.current = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var output_dir := ProjectSettings.globalize_path("res://artifacts/prompt14_3/godot")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var image := root.get_texture().get_image()
	var path := output_dir.path_join("customer_store.png")
	var error := image.save_png(path)
	if error != OK:
		push_error("FAIL: Main store screenshot failed: " + str(error))
		quit(1)
		return
	print("PASS: GLB captured temporarily inside actual Main store; image=", path, " size=", image.get_size())
	quit(0)
