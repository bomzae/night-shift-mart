extends "res://tests/fixture13_7.gd"
## The controlled straight pass isolates foot travel from the yaw of an aisle turn.
## The other shots use a Main rigid body with its ordinary motor and sensor callbacks.
const FOOTAGE := "res://.godot/p1491_frames"
const ANGLES := {"front": Vector3(0,0.44,-3.1), "side": Vector3(3.1,0.44,0), "rear": Vector3(0,0.44,3.1)}
var cameras := {}
var filming := DisplayServer.get_name() != "headless"

func run_checks() -> void:
	await starter_main()
	player.set_physics_process(false)
	player.position = Vector3(-6,0.01,31)
	var actor: DrunkCustomer = mart.get_node("Drunks").spawn_drunk()
	var rig: NormalCustomerMotion = actor.get_node("Mesh/Presentation")
	var old := OS.get_cmdline_user_args().has("--baseline")
	measure_support(rig, actor.wander_speed, old)
	if old:
		quit(0)
		return
	if filming:
		prepare_camera()
	actor._rng.seed = 137
	rig.rest_for_knockdown()
	rig._blink_rng.seed = 1491
	rig._until_blink = 1.35
	await place(actor, Vector3(0,0.76,24))
	actor.reset_wander_route()
	actor._direction_wait = 30
	actor.wander_direction = Vector3.FORWARD
	rig.rotation.y = 0
	await frames(18)
	var origin := actor.position
	var min_x := origin.x
	var max_x := origin.x
	var roll_min := INF
	var roll_max := -INF
	var torso := rig.find_child("BodyMotion",true,false) as Node3D
	var initial_angle := actor.rotation
	var hand := rig.find_child("ShoulderL",true,false) as Node3D
	var raised := 0.0
	var aligned := 0
	var previous := actor.position
	for tick in 264:
		await frames(1)
		var step := actor.position - previous
		previous = actor.position
		if step.normalized().dot(-rig.global_basis.z) > 0.95: aligned += 1
		min_x = minf(min_x,actor.position.x)
		max_x = maxf(max_x,actor.position.x)
		roll_min = minf(roll_min,torso.rotation.z)
		roll_max = maxf(roll_max,torso.rotation.z)
		raised = maxf(raised,absf(hand.rotation.z))
		if filming and tick % 3 == 0:
			var focus := Vector3(actor.position.x * 0.7, 0.76, actor.position.z)
			await record(ANGLES,focus,tick)
	print("AISLE displacement=",actor.position-origin," lateral=",max_x-min_x," roll=",Vector2(roll_min,roll_max)," arm=",raised," aligned=",aligned)
	check(actor.position.z < origin.z-4.6 and max_x-min_x > .34, "Actual path advances with gentle lateral drift")
	check(aligned > 240 and initial_angle.is_equal_approx(actor.rotation),"Visual yaw follows displacement without rotating physics")
	check(roll_min < -.10 and roll_max > .10 and raised > .28,"Both directions of lean and intermittent balancing arm reach Main")
	actor.wander_speed = 0
	actor.linear_velocity = Vector3.ZERO
	await frames(28)
	rig.rest_for_knockdown()
	rig.advance_motion(0.0,0.0)
	rig._until_blink = 1.25
	var anchored := actor.global_position
	var eye := rig.find_child("L Eye | Ivory",true,false) as MeshInstance3D
	var lid := rig.find_child("BlinkLine",true,false) as Node3D
	var gaze := rig.find_child("TipsyGaze",true,false) as Node3D
	var eye_open := eye.global_basis.get_scale().y
	var gaze_start := gaze.position
	var scan := 0.0
	var closed := 0
	var lowest := lid.position.y
	var highest := lowest
	var blink_ticks := 0
	for tick in 246:
		await frames(1)
		if rig.blink_player.is_playing(): blink_ticks += 1
		if eye.global_basis.get_scale().y < eye_open * .20: closed += 1
		lowest = minf(lowest,lid.position.y)
		highest = maxf(highest,lid.position.y)
		scan = maxf(scan,gaze.position.distance_to(gaze_start))
		if filming and tick % 3 == 0:
			await record({"idle":Vector3(0,.25,-2.95),"blink":Vector3(0,.05,-1.43)},
					anchored + Vector3.UP*.02,tick)
	print("IDLE blink_ticks=",blink_ticks," closed=",closed," gaze_m=",scan," lid_travel=",highest-lowest)
	check(rig.locomotion_player.current_animation == &"Idle" and actor.global_position.distance_to(anchored)<.08,"Idle leaves the stopped body in place")
	check(eye_open > .8 and closed > 1 and blink_ticks >= 19 and highest-lowest > .06,"Lids visibly lower for a slow blink")
	check(scan > .002 and scan < .016,"Subtle pupil drift is independent of locomotion")
	actor.queue_free()
	await frames(3)
	await impact_shot()
	await check_front_row()
	print("Prompt 14.9.1 motion completed; failures: ",failures)
	quit(1 if failures else 0)

func measure_support(rig: NormalCustomerMotion, speed: float, baseline: bool) -> void:
	var feet := [rig.find_child("AnkleL",true,false),rig.find_child("AnkleR",true,false)]
	var last := [Vector3.ZERO,Vector3.ZERO]
	var worst := [0.0,0.0]
	var stance := [0,0]
	var stride := [0.0,0.0]
	var count := [0,0]
	var grounded := [false,false]
	var carrier := rig.get_parent() as Node3D
	var start := carrier.position
	# Run at 120 Hz for several complete cycles, sampling the flat part of each stance.
	for tick in 950:
		carrier.position.z -= speed/120
		rig.present(Vector3.FORWARD*speed,false,0,1.0/120)
		for i in 2:
			var foot: Vector3 = feet[i].global_position
			var height := rig.to_local(foot).y + .75 - .9*.11
			if tick < 50: continue
			if height < .002:
				if not grounded[i]:
					last[i] = foot
					count[i] += 1
				stance[i] += 1
				worst[i] = maxf(worst[i],absf(foot.z-last[i].z))
			else:
				stride[i] = maxf(stride[i],height)
			grounded[i] = height < .002
	carrier.position = start
	print("FOOT speed=",speed," stance_ticks=",stance," steps=",count," max_slide_m=",worst," max_lift_m=",stride)
	if not baseline:
		check(abs(count[0]-count[1]) <= 1 and count.min() >= 10 and abs(stance[0]-stance[1]) < 50,"Balanced stance durations and alternating counts")
		check(stride.min()>.04 and absf(stride[0]-stride[1])<.004, "Both shoes lift equally")
		check(worst.max()<.015,"Grounded ankle slips less than 1.5 cm during a straight support phase")

func impact_shot() -> void:
	var shelf: StockShelf = mart.get_node("Shelves/TVShelf")
	var actor: DrunkCustomer = mart.get_node("Drunks").spawn_drunk()
	actor._rng.seed = 137
	await place(actor,shelf.to_global(Vector3(0,.76,-2.4)))
	actor.reset_wander_route()
	actor._direction_wait = 100
	actor.wander_direction = shelf.global_basis.z
	var rig: NormalCustomerMotion = actor.get_node("Mesh/Presentation")
	rig.rotation.y = atan2(-actor.wander_direction.x,-actor.wander_direction.z)
	var hits := 0
	var recovered := false
	var previous := &""
	for tick in 174:
		await frames(1)
		var clip := rig.locomotion_player.current_animation
		if clip == &"ShelfBump" and clip != previous: hits += 1
		if hits == 1 and clip == &"Walk": recovered = true
		previous = clip
		if filming and tick % 3 == 0:
			var focus := actor.global_position.lerp(shelf.to_global(Vector3(0,.8,-.9)),.48)
			await record({"bump":shelf.global_basis*Vector3(3.35,1.15,-.55)},focus,tick)
	check(hits == 1 and actor.rear_shelf_impacts > 0 and recovered,"Real rear impact plays one recoil and walking resumes")

func check_front_row() -> void:
	# Test the front of the multi-tier deck separately from deep Starter Stock.
	await setup_mart()
	var shelf: StockShelf = mart.get_node("Shelves/CanShelf")
	var can := await stock("can",Vector3(.65,0,.54))
	check(not DrunkCustomer.single_low_deck(shelf),"Front row sample uses a multi-tier rack")
	var actor: DrunkCustomer = mart.get_node("Drunks").spawn_drunk()
	actor._rng.seed = 137
	await place(actor,shelf.to_global(Vector3(0,.76,2)))
	actor.reset_wander_route()
	actor._direction_wait = 100
	actor.wander_direction = -shelf.global_basis.z
	await frames(165)
	check(actor.last_shelf_impact.get("shelf") == shelf.name and can.global_position.y < .5,
			"A stocked front-row can physically falls after a multi-tier bump")

func prepare_camera() -> void:
	root.disable_3d = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOOTAGE))
	for label: Label3D in mart.find_children("*","Label3D",true,false): label.hide()
	for key in ["front","side","rear","idle","blink","bump"]:
		var view := SubViewport.new()
		view.size = Vector2i(600,450)
		view.world_3d = mart.get_world_3d()
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		var camera := Camera3D.new()
		view.add_child(camera)
		camera.fov = 38
		camera.make_current()
		cameras[key] = camera

func record(angles: Dictionary,center: Vector3,tick: int) -> void:
	for key in angles:
		var camera: Camera3D = cameras[key]
		var focus := center + Vector3.UP*.42 if key=="blink" else center
		camera.global_position = focus + angles[key]
		camera.look_at(focus)
		camera.get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	for key in angles:
		var img: Image = cameras[key].get_viewport().get_texture().get_image()
		var err := img.save_png(FOOTAGE.path_join("%s_%03d.png" % [key,tick]))
		if err != OK: check(false,"Could not save " + key)
