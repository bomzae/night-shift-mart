extends "res://tests/prompt14_7_motion_observation.gd"
## One GPU run captures the same nine Main visuals in the studio and a real purchase.

const CUSTOMER_VISUAL := preload("res://scenes/characters/normal_customer_visual.tscn")
const LOOKS: Array[StringName] = [
	&"approved", &"dairy", &"granola", &"paprika", &"marina", &"lilac",
	&"orchard", &"espresso", &"tide",
]
const VIEWS := {"front": 0.0, "three_quarter": 45.0, "side": 90.0, "rear": 180.0}
const PERF_FRAMES := 72

func run_checks() -> void:
	review_directory = "res://artifacts/prompt14_8"
	frames_directory = "res://.godot/p148_motion_frames"
	review_presets.assign([&"paprika", &"dairy", &"lilac", &"orchard"])
	if "--offscreen-review" in OS.get_cmdline_user_args():
		root.disable_3d = true
	if rendered:
		for folder: String in [review_directory, frames_directory, frames_directory.path_join("studio")]:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await capture_studio()
	if rendered: await compare_render_cost()
	await super.run_checks()

func make_visual(preset: StringName) -> NormalCustomerMotion:
	var visual := CUSTOMER_VISUAL.instantiate() as NormalCustomerMotion
	visual.set("appearance_preset", preset)
	return visual

func capture_studio() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(520, 600)
	viewport.world_3d = World3D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.msaa_3d = Viewport.MSAA_4X
	root.add_child(viewport)
	var studio := Node3D.new()
	viewport.add_child(studio)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#e0dfd9")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f2f6ff")
	env.ambient_light_energy = 0.37
	viewport.world_3d.environment = env
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	floor_mesh.mesh = plane
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color("#bab7af")
	matte.roughness = 1
	floor_mesh.material_override = matte
	studio.add_child(floor_mesh)
	var key := DirectionalLight3D.new()
	studio.add_child(key)
	key.global_position = Vector3(3, 6, -4)
	key.look_at(Vector3.ZERO)
	key.light_energy = 0.51
	key.light_color = Color("#fff3e4")
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 10
	var camera := Camera3D.new()
	studio.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.97
	camera.global_position = Vector3(0, 1.31, -5.0)
	camera.look_at(Vector3(0, 0.825, 0))
	camera.make_current()
	for preset in LOOKS:
		var visual := make_visual(preset)
		studio.add_child(visual)
		visual.position.y = 0.825
		check(visual.get("appearance_preset") == preset, "Studio instantiated preset %s" % preset)
		for view: String in VIEWS:
			visual.rotation.y = deg_to_rad(VIEWS[view])
			if rendered:
				viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				var still := viewport.get_texture().get_image()
				var filename := "%s_%s.png" % [preset, view]
				check(still.save_png(frames_directory.path_join("studio").path_join(filename)) == OK,
						"Saved studio view %s" % filename)
		visual.free()
	viewport.queue_free()
	await frames(2)

func compare_render_cost() -> void:
	# Match visual count, camera and pose history. Keep the store in the same physical
	# snapshot and sample wall time between renders with no image readback/encoding.
	await starter_main()
	for canvas: CanvasLayer in main.find_children("*", "CanvasLayer", true, false): canvas.hide()
	var cam := Camera3D.new()
	var bench_view: Viewport = root
	if "--offscreen-review" in OS.get_cmdline_user_args():
		var target := SubViewport.new()
		target.size = root.size
		target.world_3d = mart.get_world_3d()
		target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(target)
		target.add_child(cam)
		bench_view = target
	else:
		mart.add_child(cam)
	cam.fov = 48
	cam.global_position = Vector3(0, 3.30, 22)
	cam.look_at(Vector3(0, 0.90, 28.6))
	cam.make_current()
	var populations: Array[Node3D] = []
	for varied in [false, true]:
		var group := Node3D.new()
		mart.add_child(group)
		for i in LOOKS.size():
			var visual := make_visual(LOOKS[i] if varied else &"approved")
			group.add_child(visual)
			var row := int(i / 5.0)
			var column := (i % 5) - (1.5 if row else 2.0)
			visual.position = Vector3(column * 1.18, 0.825, 27.5 + row * 1.45)
			visual.advance_motion(2.2, 0.05 * i)
		var all_visible := true
		for actor: Node3D in group.get_children():
			all_visible = all_visible and cam.is_position_in_frustum(actor.global_position)
		check(all_visible, "Nine measured customer visuals are in the same Main camera frustum")
		populations.append(group)
	paused = true
	var elapsed := {false: [], true: []}
	var draws := {false: [], true: []}
	var primitive_counts := {false: [], true: []}
	for varied in [false, true, true, false]:
		populations[0].visible = not varied
		populations[1].visible = varied
		var active := populations[int(varied)]
		for warmup in 24: await RenderingServer.frame_post_draw
		var previous := Time.get_ticks_usec()
		for sample_idx in PERF_FRAMES:
			for visual: NormalCustomerMotion in active.get_children():
				visual.advance_motion(2.2, 1.0 / 60)
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			elapsed[varied].append((now - previous) / 1000.0)
			draws[varied].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			primitive_counts[varied].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			previous = now
	for varied in [false, true]:
		var times: Array = elapsed[varied]
		times.sort()
		draws[varied].sort()
		primitive_counts[varied].sort()
		var idx := times.size() / 2
		var calls: int = draws[varied][idx]
		check(calls > 0 and times.size() == PERF_FRAMES * 2, "Sampled rendered Main store and nine customer visuals")
		print("VARIETY_BENCH varied=", varied, " sample_frames=", times.size(), " scene_draw_calls=", calls,
				" scene_primitives=", primitive_counts[varied][idx], " median_frame_ms=", times[idx],
				" p95_frame_ms=", times[ceili(0.95 * times.size()) - 1])
	print("VARIETY_BENCH adapter=", RenderingServer.get_video_adapter_name(), " window=", root.size)
	if bench_view != root: bench_view.queue_free()
	paused = false
