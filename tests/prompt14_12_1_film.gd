extends "res://tests/prompt14_12_1_carry.gd"
## Optional contact reel. Both cameras render one world on the same tick.
const OUT := "res://artifacts/prompt14_12_1/"
const RAW := "res://.godot/staff121/"
var film := DisplayServer.get_name() != "headless"
var view: SubViewport
var lens: Camera3D

func run_checks() -> void:
	if film:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RAW))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		await wardrobe()
	await starter_main()
	player.health.max_health = 100
	player.health.current_health = 100
	staff = player.get_node("Staff")
	if film:
		view = SubViewport.new()
		view.size = Vector2i(1280,720)
		view.msaa_3d = Viewport.MSAA_4X
		view.world_3d = mart.get_world_3d()
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.set_cull_mask_value(StaffUniform.HAND_LAYER,false)
		lens.fov = 37
		view.add_child(lens)
		lens.make_current()
	for key in JOBS:
		await shoot(key)
	await restock()
	if film: view.queue_free()
	main.queue_free()
	await frames(5)
	print("completed staff reel, failures=",failures)
	quit(1 if failures else 0)

func wardrobe() -> void:
	var room := preload("res://scenes/characters/staff_preview.tscn").instantiate()
	root.add_child(room)
	for n in 12:
		var style := StaffUniform.preset(n%4)
		if n>=4:
			style.hair = (n-4)%6
			style.hat = 0 if n<10 else (1 if n==10 else 3)
			style.detail = [0,3,1,2,0,1,2,0][n-4]
			style.hair_color = (n+1)%6
			style.accent = n%6
			style.skin = (n+1)%6
		room.show_style(style)
		room._turn = -.24 if n==0 else .12
		await frames(4)
		await RenderingServer.frame_post_draw
		var snap := root.get_texture().get_image()
		if n==0: snap.save_png(OUT+"preview.png")
		snap.save_png(RAW+"combo_%02d.png"%n)
	room.queue_free()
	await frames(2)

func shot(key: String, tick: int) -> void:
	await frames(1)
	if not film or tick%3!=0: return
	var focus := player.global_position+player.global_basis*Vector3(0,.95,-.5)
	var offset := Vector3(3.04,.51,-.96)
	if key=="restock": offset = Vector3(2.4,.95,2.25)
	elif key=="cart": offset = Vector3(3.93,.94,-1.07)
	lens.global_position = focus + player.global_basis*offset
	lens.look_at(focus)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var suffix := "%s_%04d.png"%[key,tick]
	if root.get_texture().get_image().save_png(RAW+"local_"+suffix)!=OK: check(false,suffix)
	if view.get_texture().get_image().save_png(RAW+"external_"+suffix)!=OK: check(false,suffix)

func shoot(key: String) -> void:
	player.position = Vector3(0,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await frames(8)
	var item := make_item(key)
	if key=="cart":
		await place(item,Vector3(0,.02,21))
		player.head.rotation.x = -.33
	else:
		await place(item,interaction.camera.global_position+Vector3.FORWARD*1.8)
		if key=="cereal": item.rotation.y = .62
	for i in 129:
		if i==6:
			if key=="cart":
				if item.begin_carry(interaction,player): interaction.held_object = item
			else: interaction.toggle_grab()
		if i==49:
			check(interaction.held_object==item,"camera take holding "+key)
			if key=="bat": item.start_swing()
			elif key=="extinguisher": Input.action_press("use_tool")
			elif key in ["can","cereal","watermelon","cart"]: Input.action_press("move_forward",.47)
		if key=="mop" and i>=38:
			player.head.rotation.x = -.61 * minf(1,(i-38)/18.0)
			player.rotation.y = .39*sin((i-38)*.114)
		if i==82:
			Input.action_release("move_forward")
			Input.action_release("use_tool")
		if i==98:
			check(interaction.held_object==item,"retained "+key)
			if key=="can": interaction.throw_held(.82)
			else: interaction.drop_held(true)
		await shot(key,i)
		if i==99 and key=="can": check(item.linear_velocity.z < -10,"can thrown")
	if is_instance_valid(item): item.queue_free()

func restock() -> void:
	var shelf: StockShelf = mart.get_node("Shelves/InstantNoodlesShelf")
	var item: GrabbableBody = shelf.stocked_objects[0]
	var x := shelf.to_local(item.global_position).x
	player.position = shelf.to_global(Vector3(x,.01,1.72))
	player.look_at(shelf.to_global(Vector3(x,.01,0)))
	player.head.rotation.x = 0
	await frames(8)
	interaction.camera.look_at(item.global_position)
	check(interaction.find_candidate()==item,"starter shelf ray")
	interaction.toggle_grab()
	check(interaction.held_object==item,"starter stock picked up")
	var start := item.global_position
	var returned := false
	for tick in 225:
		if tick<29:
			interaction.camera.look_at(start.lerp(shelf.to_global(Vector3(x,.85,0)),tick/29.0))
		if tick==64:
			print("EXTRACT ",shelf.to_local(item.global_position))
			check(shelf.to_local(item.global_position).z>.6,"starter product actually withdrawn")
		if tick>=64:
			var aim := shelf.to_global(Vector3(x,.65+shelf.tier_height+item.definition.size.y/2+.025,-.4))
			interaction.camera.look_at(shelf.to_global(Vector3(x,.85,0)).lerp(aim,minf(1,(tick-64)/22.0)))
		if tick>=135 and not returned and interaction.placement_shelf==shelf:
			print("RESTOCK at ",tick," ",shelf.to_local(item.global_position))
			interaction.toggle_grab()
			returned = true
		await shot("restock",tick)
	await frames(60)
	check(returned and shelf.has_stock(item),"same physical product placed in recessed tier")
