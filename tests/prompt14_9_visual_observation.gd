extends "res://tests/prompt14_8_lineup_observation.gd"

func run_checks() -> void:
	review_directory = "res://artifacts/prompt14_9"
	frames_directory = "res://.godot/p149_frames"
	if rendered:
		root.disable_3d = true
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(frames_directory.path_join("studio")))
		await capture_studio()
	await starter_main()
	check_print_layouts()
	for canvas: CanvasLayer in main.find_children("*", "CanvasLayer", true, false):
		canvas.hide()
	var shelf: StockShelf = mart.get_node("Shelves/TVShelf")
	var drunk: DrunkCustomer = mart.get_node("Drunks").spawn_drunk()
	var rig: NormalCustomerMotion = drunk.get_node("Mesh/Presentation")
	var clips := rig.locomotion_player
	drunk._rng.seed = 137
	if rendered:
		var view := SubViewport.new()
		view.size = Vector2i(720,480)
		view.world_3d = mart.get_world_3d()
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		observer = Camera3D.new()
		view.add_child(observer)
		review_viewport = view
		observer.make_current()
		observer.fov = 40
	await place(drunk,shelf.to_global(Vector3(0,.76,-2.4)))
	drunk.reset_wander_route()
	drunk._direction_wait = 100
	drunk.wander_direction = shelf.global_basis.z
	var flinches := 0
	var previous_clip := StringName()
	var walk := false
	var contact := false
	var resumed := false
	for tick in 145:
		await frames(1)
		var clip := clips.current_animation
		if clip == &"ShelfBump" and previous_clip != clip: flinches += 1
		previous_clip = clip
		walk = walk or clip == &"Walk"
		if clip == &"ShelfBump" and not drunk.last_shelf_impact.is_empty(): contact = true
		if contact and clip == &"Walk": resumed = true
		if rendered and tick % 3 == 0:
			for label: Label3D in mart.find_children("*", "Label3D", true, false): label.hide()
			var focus := drunk.global_position.lerp(shelf.to_global(Vector3(0,.8,-.9)),.35)
			observer.global_position = focus + shelf.global_basis * Vector3(3.5,1.35,-1.0)
			observer.look_at(focus)
			await snap(frames_directory.path_join("walk_%03d.png" % tick))
	check(walk and contact and resumed and flinches == 1,"Physical rear shelf impact plays ShelfBump once then returns to locomotion")
	check(drunk.rear_shelf_impacts > 0,"Rear impact retains game jolt")
	var cart: ShoppingCart = mart.get_node("Cart")
	await place(cart, Vector3(-3,.03,22))
	player.set_physics_process(false)
	player.global_position = Vector3(1,0.01,23.2)
	await place(drunk,Vector3(1,.78,22))
	check(drunk.begin_carry(interaction,player),"Drunk can be carried during visual playback")
	drunk.hold_target = Vector3(1,1.55,22)
	await frames(18)
	check(not clips.is_playing(),"Carried actor has no walking or bump clip")
	await portrait(drunk,"carry")
	drunk.end_carry()
	await frames(20)
	await place(drunk,cart.to_global(Vector3(0,1.19,0)))
	for tick in 120:
		await frames(1)
		if drunk.supported_by_cart and not clips.is_playing(): break
	check(drunk.supported_by_cart and not clips.is_playing(),"Actual cart floor supports actor in resting pose")
	await portrait(drunk,"cart")
	# A fresh rider starts the floor test away from the moving cart and its contacts.
	drunk.queue_free()
	await frames(3)
	drunk = mart.get_node("Drunks").spawn_drunk()
	rig = drunk.get_node("Mesh/Presentation")
	clips = rig.locomotion_player
	await place(drunk,Vector3(0,.755,17))
	await frames(4)
	check(drunk.knockdown.try_start(Vector3.FORWARD),"Start existing knockdown")
	await frames(18)
	check(drunk.knockdown.active() and not clips.is_playing(),"Down state owns presentation")
	var bottom := INF
	var worst_turn := INF
	var pivot: Node3D = rig.get_parent()
	for part: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		for surface in part.mesh.get_surface_count():
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var world := part.to_global(vertex)
				bottom = minf(bottom,world.y)
				var local := rig.to_local(world)
				var radial := Vector2(local.x,local.z).length()
				worst_turn = minf(worst_turn,pivot.global_position.y+cos(pivot.rotation.z)*local.y-absf(sin(pivot.rotation.z))*radial)
	print("DRUNK_DOWN_BOTTOM ", bottom, " WORST_YAW_BEFORE_COMPENSATION ", worst_turn)
	check(bottom >= -.025,"Resting drunk mesh clears floor within physics tolerance")
	await portrait(drunk,"knockdown")
	await frames(120)
	check(not drunk.knockdown.active() and clips.is_playing(),"Recovers presentation after knockdown")
	# Observe a stationary physical body for longer than the maximum blink interval.
	drunk.freeze = true
	drunk.linear_velocity = Vector3.ZERO
	await frames(4)
	var torso := rig.find_child("BodyMotion",true,false) as Node3D
	var initial := drunk.global_transform
	var min_roll := INF
	var max_roll := -INF
	var blink := false
	for tick in 340:
		await frames(1)
		if tick < 15: continue
		min_roll = minf(min_roll,torso.rotation.z)
		max_roll = maxf(max_roll,torso.rotation.z)
		blink = blink or rig.blink_player.is_playing()
	print("STATIONARY_REVIEW clip=", clips.current_animation, " roll=", Vector2(min_roll,max_roll), " blink=", blink, " drift=", initial.origin.distance_to(drunk.global_position), " cart=", drunk.supported_by_cart, " speed=", drunk.linear_velocity)
	check(clips.current_animation == &"Idle" and max_roll-min_roll > .06,"Stationary drunk sways on the torso pivot")
	check(blink and drunk.global_transform.is_equal_approx(initial),"Independent blink and idle leave the physical root stationary")
	print("Prompt 14.9 review completed; failures: ",failures)
	quit(1 if failures else 0)

func portrait(drunk: DrunkCustomer, label: String) -> void:
	if not rendered: return
	observer.global_position = drunk.global_position - drunk.get_node("Mesh/Presentation").global_basis.z * 3.0 + Vector3(1.0,1.25,0)
	observer.look_at(drunk.global_position)
	await snap(review_directory.path_join(label+".png"))

func snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	check(review_viewport.get_texture().get_image().save_png(path) == OK,"Capture "+path.get_file())


func check_print_layouts() -> void:
	var ink := StandardMaterial3D.new()
	var centered := preload("res://assets/characters/normal_customer/textures/wardrobe_prints.png")
	for garment in ["milk", "cereal", "crisps", "orchard"]:
		var bare := CustomerAppearance._print_material(ink, garment, centered, "none")
		var pack := CustomerAppearance._print_material(ink, garment, centered, "backpack")
		var tote := CustomerAppearance._print_material(ink, garment, centered, "tote")
		check(bare == pack and bare.albedo_texture == centered and bare.albedo_texture != tote.albedo_texture,
				"Accessory selects the intended shared print layout for " + garment)
