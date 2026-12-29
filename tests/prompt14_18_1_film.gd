extends "res://tests/prompt14_18_1_stock.gd"
## Two synchronized cameras, one actual Main rigid body. Run at 60 Hz.
func run_checks() -> void:
	await starter_main()
	staff = player.get_node("Staff")
	output_dir = "res://artifacts/prompt14_18_1/godot/"
	frames_dir = "res://.godot/grip181/"
	if film:
		for folder in [output_dir,frames_dir]:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		root.size = Vector2i(1280,720)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		view = SubViewport.new()
		view.size = root.size
		view.world_3d = mart.get_world_3d()
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.set_cull_mask_value(StaffUniform.HAND_LAYER,false)
		view.add_child(lens)
		lens.make_current()
	for key in ["frying_pan","tv","bread","rice_bag"]:
		await sequence(key)
	recording = "watermelon"
	frame_number = 0
	if film: lens.fov = 46
	await recover("watermelon",Vector2(0,.38),0)
	print("MOVIE ",recording," ",ceili(frame_number/2.0))
	recording = "vacuum"
	frame_number = 0
	await recover("vacuum_cleaner",Vector2(.625,-.4),0)
	print("MOVIE ",recording," ",ceili(frame_number/2.0))
	if view: view.queue_free()
	main.queue_free()
	await frames(5)
	print("Film completed failures=",failures)
	quit(1 if failures else 0)

func sequence(key: String) -> void:
	player.position = Vector3(0,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await frames(8)
	var item := make_item(key)
	await place(item,interaction.camera.global_position+Vector3.FORWARD*1.8)
	interaction.toggle_grab()
	await frames(95)
	var frame := 0
	for stage in ["idle","move","turn","down","up","crouch","jump"]:
		Input.action_release("move_forward")
		Input.action_release("crouch")
		if stage=="move": Input.action_press("move_forward")
		if stage=="crouch": Input.action_press("crouch")
		if stage=="jump": Input.action_press("jump")
		var count := 82 if stage=="jump" else 46
		for tick in count:
			var t := smoothstep(0,16,tick+1)
			if stage=="turn": player.rotation.y = PI*.75*t
			if stage=="down": player.head.rotation.x = -.9*t
			if stage=="up": player.head.rotation.x = lerpf(-.9,.9,t)
			if stage=="crouch": player.head.rotation.x = .9*(1.0-t)
			if tick==3: Input.action_release("jump")
			await frames(1)
			if tick%2==0 and film:
				var center := player.position + player.global_basis*Vector3(0,1.05-.47*staff._crouch,-.42)
				var angle := player.global_basis*Vector3(2.24,.54,-1.14)
				lens.fov = 46
				await capture(frames_dir+key+"_%04d"%frame,center,angle,true)
				frame += 1
			elif film and tick==45 and stage in ["turn","down","crouch"]:
				# Match the original audit framing on a non-video tick.
				lens.fov = 75
				await capture(output_dir+key+"_"+stage,player.position+Vector3(0,.9,-.4),player.global_basis*Vector3(1.8,.5,-1.5),true)
		check(interaction.held_object==item and not item.freeze,key+" "+stage+" retained")
		print("POSE ",key," ",stage," item=",player.to_local(item.position)," camera=",interaction.camera.to_local(item.position)," gait=",staff.gait)
	print("MOVIE ",key," ",frame)
	interaction.drop_held(true)
	item.queue_free()
	await frames(4)
