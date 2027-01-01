extends "res://tests/prompt14_14_film.gd"
## QA-14182-GRIP-001. Run at 60 Hz. The PNG pair and both sets of vertices
## come from one Main tick. For exact distances and penetration also run
## artifacts/prompt14_18_3/qa/measure.py on the resulting motion.bin.
const DEST := "res://.godot/motion183/"
const PRODUCTS := ["frying_pan", "tv", "bread", "rice_bag"]
const MOTIONS := ["normal_turn", "fast90", "fast135", "alternate", "move_turn",
	"jump", "crouch_jump", "stop_land", "pitch"]
const TICKS := 90
var trace: FileAccess
var states: FileAccess
var vertices: Array[PackedVector3Array] = []

func run_checks() -> void:
	await starter_main()
	staff = player.get_node("Staff")
	root.size = Vector2i(960, 540)
	frames_dir = DEST + "frames/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(frames_dir))
	if film:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		view = SubViewport.new()
		view.size = root.size
		view.world_3d = mart.get_world_3d()
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.set_cull_mask_value(StaffUniform.HAND_LAYER, false)
		lens.fov = 46
		view.add_child(lens)
		lens.make_current()
	for glove in staff._mitts:
		var points := PackedVector3Array()
		for j in glove.mesh.get_surface_count():
			for v in glove.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]:
				if not points.has(v): points.append(v)
		vertices.append(points)
	trace = FileAccess.open(DEST+"motion.bin", FileAccess.WRITE)
	states = FileAccess.open(DEST+"motion_state.csv", FileAccess.WRITE)
	states.store_line("product,phase,tick,physics_frame,held,body_speed,spin,shoulder_shift,player_y,item_y,yaw,grounded,radius,bearing_deg")
	# Append the slow 135-degree control after the original 3,240 samples.
	for phases in [MOTIONS, ["normal135"]]:
		for key in PRODUCTS:
			await record_product(key, phases)
	trace.close()
	states.close()
	print("completed dynamic grip, failures: ", failures)
	quit(1 if failures else 0)

func record_product(key: String, phases: Array) -> void:
	player.position = Vector3(0,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await frames(8)
	var item := make_item(key)
	await place(item, interaction.camera.global_position+Vector3.FORWARD*1.8)
	await press("grab")
	await frames(180)
	var art := item.get_node("Mesh/Package") as MeshInstance3D
	var faces := art.mesh.get_faces()
	var surface := art.mesh.generate_triangle_mesh()
	for stage in phases:
		Input.action_release("move_forward")
		Input.action_release("crouch")
		Input.action_release("jump")
		player.head.rotation.x = 0
		if stage == "crouch_jump": Input.action_press("crouch")
		await frames(180)
		var start := player.rotation.y
		if stage == "crouch_jump": Input.action_release("crouch")
		if stage in ["jump", "crouch_jump"]: Input.action_press("jump")
		if stage in ["move_turn", "stop_land"]: Input.action_press("move_forward")
		trace.store_line(JSON.stringify([key,stage,TICKS,faces.size(),vertices[0].size(),vertices[1].size()]))
		trace.store_buffer(faces.to_byte_array())
		var worst_shift := 0.0
		var detached := 0
		var aligned := true
		var rigid := true
		var peak_turn := 0.0
		var airborne := false
		for tick in TICKS:
			drive(stage, start, tick)
			await frames(1)
			aligned = aligned and interaction.held_object == item and not item.freeze and art.global_transform.is_equal_approx(item.global_transform)
			airborne = airborne or not player.is_on_floor()
			peak_turn = maxf(peak_turn, absf(angle_difference(start, player.rotation.y)))
			var shift := 0.0
			for i in 2:
				var local := art.global_transform.affine_inverse() * staff._mitts[i].global_transform
				var points := local * vertices[i]
				trace.store_buffer(points.to_byte_array())
				if not touches(surface, points): detached += 1
				shift = maxf(shift, staff._arms[i].position.distance_to(staff._sockets[i]))
				rigid = rigid and staff._arms[i].scale.is_equal_approx(Vector3.ONE)
			worst_shift = maxf(worst_shift, shift)
			var offset := (item.position-player.position).slide(Vector3.UP)
			var bearing := (-player.global_basis.z).signed_angle_to(offset, Vector3.UP)
			states.store_line("%s,%s,%d,%d,%s,%.5f,%.5f,%.6f,%.5f,%.5f,%.6f,%s,%.6f,%.4f" % [
				key,stage,tick,Engine.get_physics_frames(),interaction.held_object==item,
				item.linear_velocity.length(),item.angular_velocity.length(),shift,
				player.position.y,item.position.y,player.rotation.y,player.is_on_floor(),offset.length(),rad_to_deg(bearing)])
			if film: await capture_pair("%s_%s_%03d" % [key,stage,tick])
		var label := "%s %s " % [key,stage]
		check(aligned and rigid and worst_shift <= .11601, label+"registered rigid package and original arm limits")
		check(detached == 0, label+"both gloves within 25 mm on every tick, misses=%d" % detached)
		if stage in ["jump","crouch_jump","stop_land"]: check(airborne and player.is_on_floor(), label+"jump and land")
		if stage in ["normal_turn","fast90","alternate","fast135","move_turn","normal135"]:
			var degrees := 135 if stage in ["fast135","move_turn","normal135"] else 90
			check(absf(rad_to_deg(peak_turn)-degrees) < .1, label+"mouse turn delivered")
	interaction.drop_held(true)
	item.queue_free()
	await frames(4)

# A triangle hit within 25 mm on any local axis is a conservative witness.
# Exact nearest-triangle and closed-volume tests run on the recorded points.
func touches(mesh: TriangleMesh, points: PackedVector3Array) -> bool:
	for p in points:
		for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
			if not mesh.intersect_segment(p-axis*.025, p+axis*.025).is_empty(): return true
	return false

func drive(stage: String, start: float, tick: int) -> void:
	var target := player.rotation.y
	var n := tick+1
	match stage:
		"normal_turn": target = start+PI*.5*minf(n/60.0,1)
		"normal135": target = start+PI*.75*minf(n/90.0,1)
		"fast90": target = start+PI*.5*smoothstep(0,8,n)
		"fast135": target = start+PI*.75*smoothstep(0,16,n)
		"alternate":
			if tick < 60: target = start+PI*.5*sin(n*PI/12)
		"move_turn": target = start-PI*.75*smoothstep(0,32,n)
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(-(target-player.rotation.y)/player.mouse_sensitivity,0)
	root.push_input(event, true)
	if stage == "pitch": player.head.rotation.x = .9*sin(n*PI/45)
	if tick == 3: Input.action_release("jump")
	if stage == "stop_land" and tick == 20: Input.action_press("jump")
	if stage == "stop_land" and tick == 23: Input.action_release("jump")
	if tick == 30: Input.action_release("move_forward")

func capture_pair(label: String) -> void:
	var center := player.position+player.global_basis*Vector3(0,1.05-.47*staff._crouch,-.42)
	lens.global_position = center+player.global_basis*Vector3(2.24,.54,-1.14)
	lens.look_at(center)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var joined := Image.create(1920,540,false,Image.FORMAT_RGB8)
	var first := root.get_texture().get_image()
	var other := view.get_texture().get_image()
	first.convert(Image.FORMAT_RGB8)
	other.convert(Image.FORMAT_RGB8)
	joined.blit_rect(first,Rect2i(0,0,960,540),Vector2i.ZERO)
	joined.blit_rect(other,Rect2i(0,0,960,540),Vector2i(960,0))
	if joined.save_png(frames_dir+label+".png") != OK: push_error("Failed to save "+label)
