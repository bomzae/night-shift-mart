extends "res://tests/prompt14_14_film.gd"
## The only changes between the two benchmark passes are the render meshes.
func run_checks() -> void:
	output_dir = "res://artifacts/prompt14_17/godot/"
	frames_dir = "res://.godot/applianceFilm/"
	goods = ["tv","microwave","vacuum_cleaner"]
	return_shelf = "MicrowaveShelf"
	withdrawal_height = 2.32
	throw_key = "vacuum_cleaner"
	throw_charge = 1.0
	scale_positions = [1.015,.026,-.762]
	grid_pitch = Vector2(.92,.826)
	await super.run_checks()

func check_triangle_budget(old_count: int, current_count: int) -> void:
	check(old_count == 240*12, "original 240 box products")
	check(current_count <= 240*360, "appliances average under 360 triangles")
	for i in goods.size():
		var dims := ProductCatalog.find(goods[i]).size
		var other := ProductCatalog.find(goods[(i+1)%goods.size()]).size
		check((dims.x+other.x)*.5 < grid_pitch.x and dims.y < grid_pitch.y, "no benchmark overlap "+goods[i])

func still(key: String, target: Vector3, offset: Vector3, both := false) -> void:
	await super.still(key,target,offset,both)
	if not film: return
	if key.begins_with("hold_"):
		await super.still(key.replace("hold_", "opposite_"),target,Vector3(-1.20,1.13,-1.62))
	if key == "scale_angle":
		# Same props, poses and camera as the new render. No physics edits.
		var props := mart.get_children().filter(func(p):return p is GrabbableBody and p.freeze and p.product_type in goods)
		check(props.size()==3, "three scale props")
		for body in props:
			var base: MeshInstance3D = body.get_node("Mesh")
			base.layers = 1
			base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			base.material_override = StandardMaterial3D.new()
			base.material_override.albedo_color = body.tint
			base.get_node("Package").hide()
		await super.still("scale_before",target,offset)

func fresh() -> void:
	await starter_main()
	if film: view.world_3d = mart.get_world_3d()
	player.position = Vector3(0,.01,20)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.health.max_health = 100
	player.health.current_health = 100
	await place(mart.get_node("Cart"), Vector3(5,.03,18))
	await frames(12)

func cart_load() -> void:
	var cart := mart.get_node("Cart") as ShoppingCart
	player.position = Vector3(0,.01,23.1)
	player.rotation = Vector3.ZERO
	player.head.rotation.x = -.33
	await place(cart,Vector3(0,.02,21))
	await frames(15)
	var start := cart.position
	var cargo: Array[GrabbableBody] = []
	var drops := [Vector3(0,1.38,-.556), Vector3(-.358,1.29,.105), Vector3(.359,1.42,.132)]
	for tick in 240:
		if tick in [0,30,60]:
			var i := int(tick/30)
			var goods_body := make_item(goods[i]) as GrabbableBody
			goods_body.global_position = cart.to_global(drops[i])
			goods_body.sleeping = false
			cargo.append(goods_body)
		if tick == 102:
			check(cart.begin_carry(interaction,player), "engage loaded cart handle")
			interaction.held_object = cart
			Input.action_press("move_forward")
		if tick == 178: Input.action_release("move_forward")
		await frames(1)
		if tick%2 == 0:
			await capture(frames_dir+"cart_%04d"%(tick/2),cart.position+Vector3(0,.86,0),Vector3(2.54,2.11,2.08),false)
	cart.refresh_load()
	print("TRACE17 cart ",cart.loaded_weight," kg moved ",cart.position.distance_to(start))
	check(cart.position.distance_to(start)>2 and is_equal_approx(cart.loaded_weight,23.0),"move 23 kg of loose cargo")
	for part in cargo:
		check(part in cart.cargo and not part.freeze and part.global_basis.y.y>.86, "upright after braking "+part.product_type)
	interaction.drop_held(true)
	for key in goods: await impact(key)
	await theft()
	await bump()
	await fresh()

func impact(key: String) -> void:
	await fresh()
	player.head.rotation.x = .025
	var item := make_item(key) as GrabbableBody
	await place(item,interaction.camera.global_position-interaction.camera.global_basis.z*1.46)
	interaction.toggle_grab()
	check(interaction.held_object==item,"grab for impact "+key)
	await frames(24)
	var boss: KingRat = mart.get_node("Bosses").spawn_boss()
	boss.position = Vector3(0,.02,16.25)
	boss.rotation.y = PI
	boss.current_zone = boss.nearest_zone(boss.position)
	boss.provoke(player)
	var expected: float = interaction.damage_for(item.price,1.0)
	var peak := 0.0
	var air := 0
	var vy := 0.0
	for tick in 120:
		if tick==22: interaction.throw_held(1.0)
		await frames(1)
		if tick >= 8:
			peak = maxf(peak,boss.position.y)
			vy = maxf(vy,boss.velocity.y)
			if not boss.is_on_floor(): air += 1
		if tick%2==0:
			await capture(frames_dir+"hit_"+key+"_%04d"%(tick/2),Vector3(0,.92,18.05),Vector3(4.65,.84,1.45),true)
	print("TRACE17 hit ",key," damage=",boss.last_damage," hp=",boss.current_health," y=",peak," vy=",vy," air=",air)
	check(boss.hit_count==1 and is_equal_approx(boss.last_damage,expected) and is_equal_approx(boss.current_health,300-expected),"actual single charged hit "+key)
	check(peak<.04 and vy<.05 and air<=2,"14.13.1 ground limits "+key)

func theft() -> void:
	await fresh()
	var director: ThiefManager = mart.get_node("Thieves")
	var shelf: StockShelf = mart.get_node("Shelves/TVShelf")
	var item: GrabbableBody = shelf.stocked_objects[0]
	var thief := director.spawn_thief()
	# Controlled selection. Use the real shelf approach, steal timer, escape and recovery.
	thief.target_shelf = shelf
	thief.target_product = item
	thief.position = Vector3(0,.01,shelf.position.z)
	thief.approach_target()
	for i in 1600:
		await frames(1)
		if not is_instance_valid(thief) or thief.capturable(): break
	if is_instance_valid(thief): print("TRACE17 approach ",thief.position," state=",thief.theft_state)
	check(is_instance_valid(thief) and thief.capturable(), "theft completes on TV shelf")
	if not is_instance_valid(thief) or not thief.capturable(): return
	var from := thief.position
	var grip: MeshInstance3D = item.get_node("Mesh")
	var package: MeshInstance3D = grip.get_node("Package")
	for tick in 76:
		await frames(1)
		if tick%2==0:
			var focus := thief.position + Vector3.UP*.984
			var eye := thief.global_basis*Vector3(-.80,.42,-3.21)
			await capture(frames_dir+"thief_%04d"%(tick/2),focus,eye,false)
			if tick==58: await capture(output_dir+"thief",focus,eye,false)
	print("TRACE17 theft ",item.product_type," scale=",grip.scale," travel=",thief.position.distance_to(from))
	check(thief.position.distance_to(from)>1.2 and item.get_parent()==thief._mesh.grasp and package.is_visible_in_tree() and
		is_equal_approx(grip.scale.x*item.definition.size.x,.36),"escape holding same TV at existing display width")
	player.position = thief.position + thief.global_basis.x*1.3
	check(thief.capture(player) and director.last_recovered==item and grip.scale.is_equal_approx(Vector3.ONE),"full-sized TV returned")

func bump() -> void:
	await fresh()
	var shelf: StockShelf = mart.get_node("Shelves/TVShelf")
	var products := shelf.stocked_objects.duplicate()
	var actor: DrunkCustomer = mart.get_node("Drunks").spawn_drunk()
	actor._rng.seed = 137
	await place(actor,shelf.to_global(Vector3(0,.76,-1.8)))
	actor.reset_wander_route()
	actor._direction_wait = 100
	actor.wander_direction = shelf.global_basis*Vector3.BACK
	var fell := false
	var contact := false
	for tick in 210:
		await frames(1)
		if actor.last_shelf_impact.get("shelf","")==shelf.name: contact=true
		for item in products:
			var pos := shelf.to_local(item.global_position)
			if pos.y<.5 and pos.z>.68: fell=true
		if tick%2==0:
			await capture(frames_dir+"bump_%04d"%(tick/2),shelf.to_global(Vector3(0,.8,.24)),shelf.global_basis*Vector3(2.51,1.14,3.72),false)
	print("TRACE17 rear ",actor.last_shelf_impact," fall=",fell)
	check(contact and fell, "rear contact dislodges real TV towards aisle")
