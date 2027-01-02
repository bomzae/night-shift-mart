extends "res://tests/prompt4_smoke.gd"
## Use stage.py on an isolated copy to load both Main layouts in one window.
var capture := DisplayServer.get_name()!="headless"
var out := ""
var lens: Camera3D
var view: SubViewport
var tick := 0
var overhead := Vector3.ZERO

func setup_layout(before: bool) -> void:
	main = load("res://tests/main_before19.tscn" if before else "res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	mart = main.get_node("MartGraybox")
	player = mart.get_node("Player")
	interaction = player.get_node("Interaction")
	manager = mart.get_node("Customers")
	var day: DayManager = mart.get_node("DayManager")
	day.timeline_enabled = false
	var delivery: DeliveryManager = mart.get_node("Delivery")
	delivery.set_physics_process(false)
	if before:
		delivery.product_scenes = [load(ProductCatalog.find(&"can").scene_path),load(ProductCatalog.find(&"watermelon").scene_path),load(ProductCatalog.find(&"appliance").scene_path)]
	while day.state!=DayManager.State.ACTIVE: await frames(1)
	manager.spawning_enabled = false # Day start enables it again.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	delivery.arrive()
	await frames(120)
	for canvas in mart.find_children("*","CanvasLayer",true,false): canvas.visible = false
	var manifest := []
	for item in delivery.shipment: manifest.append(item.product_type)
	print("MANIFEST ",before," ",manifest)
	check(delivery.shipment.size()==6 and day.starter_stock_count==131,"real first shipment and starters")
	verify_stock(before)
	if not capture: return
	view.world_3d = mart.get_world_3d()
	var prefix := "before_" if before else "after_"
	await shot(prefix+"map",Vector3(0,0,15),Vector3(0,58,0),true)
	await shot(prefix+"delivery",delivery.position+Vector3(0,.58,0),Vector3(1.25,3.4,-4.5))
	for row in [["food","ZoneSection0_2"],["milk","ZoneSection1_1"],["drinks","ZoneSection1_2"],
			["household","ShampooShelf"],["appliances","ApplianceShelf"],["aisle","ZoneSection0_3"],
			["shampoo","DetergentShelf"],["noodles","RiceBagShelf"]]:
		var shelf: StockShelf = mart.get_node("Shelves/"+row[1])
		var height := 1.15 if row[0] in ["food","milk","drinks","household","aisle"] else .87
		await shot(prefix+row[0],shelf.to_global(Vector3(0,height,0)),shelf.global_basis*Vector3(.44,.59,3.56))

func verify_stock(before: bool) -> void:
	var total := 0
	for shelf: StockShelf in mart.get_node("Shelves").get_children():
		total+=shelf.stock_count
		print("STOCK ",int(before)," ",shelf.name," ",shelf.accepted_type," ",shelf.stock_count)
	check(total==131, "131 physical items before="+str(before))

func shot(key: String, target: Vector3, offset: Vector3, map := false) -> void:
	lens.position = target + offset
	lens.look_at(target,Vector3.FORWARD if map else Vector3.UP)
	if map:
		lens.keep_aspect = Camera3D.KEEP_WIDTH
		lens.set_orthogonal(77, .05, 160)
	else:
		lens.keep_aspect = Camera3D.KEEP_HEIGHT
		lens.set_perspective(37,.05,160)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	check(view.get_texture().get_image().save_png(out+"/images/"+key+".png")==OK,key)

func move(direction: Vector3) -> void:
	var v := player.global_basis.inverse()*direction
	for action in ["move_left","move_right","move_forward","move_backward"]: Input.action_release(action)
	if absf(v.x)>.001: Input.action_press("move_left" if v.x<0 else "move_right", absf(v.x))
	if absf(v.z)>.001: Input.action_press("move_forward" if v.z<0 else "move_backward", absf(v.z))

func expose() -> void:
	tick += 1
	var focus := player.position - player.global_basis.z*1.9
	overhead = overhead.lerp(focus,.056)
	if capture and tick%2==0:
		lens.position = overhead+Vector3(0,9.5,-5.7)
		lens.look_at(overhead)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await frames(1)
	if capture and tick%2==0:
		await RenderingServer.frame_post_draw
		var frame := "%05d.jpg"%int(tick/2)
		root.get_texture().get_image().save_jpg(out+"/frames/walk"+frame,.94)
		view.get_texture().get_image().save_jpg(out+"/frames/above"+frame,.94)

# Only movement input and look. No transforms assigned to the walking actor.
func travel(x: float,z: float,look_x: float,look_z: float,pitch := -.17, pause := 0) -> void:
	var dest := Vector3(x,0,z)
	var heading := atan2(-look_x,-look_z)
	var begin := tick
	for i in 1100:
		var offset := (dest-player.position).slide(Vector3.UP)
		if offset.length() < .33: break
		player.rotation.y = rotate_toward(player.rotation.y,heading,.032)
		player.head.rotation.x = move_toward(player.head.rotation.x,pitch,.006)
		move(offset.normalized())
		await expose()
	move(Vector3.ZERO)
	print("LEG ",begin," ",tick," ",dest," at ",player.position)
	if tick-begin >= 1100:
		check(false,"impeded route")
		quit(1)
		return
	for i in pause:
		player.rotation.y = rotate_toward(player.rotation.y,heading,.032)
		player.head.rotation.x = move_toward(player.head.rotation.x,pitch,.006)
		await expose()

func tour() -> void:
	overhead = player.position
	if capture: lens.set_perspective(55,.05,160)
	print("TOUR fov=",interaction.camera.fov," speed=",player.move_speed," position=",player.position)
	await travel(1.75,-4.7,0,1,-.1)
	await travel(1.6,-1,0,1,-.1)
	await travel(0,2.75,-.4,1)
	await travel(-6.9,2.75,-.65,1,-.13,15)
	await travel(-10.7,2.75,-1,.1,-.15,15)
	await travel(-10.7,9.2,-1,.38,-.16,18)
	await travel(-10.7,15.5,-1,.44,-.22,16)
	await travel(-10.7,20.95,-.7,1)
	await travel(-20.8,20.95,-.35,1,-.15,12)
	await travel(-26.4,20.95,-.8,-.45)
	await travel(-26.4,15.1,.84,-.4)
	await travel(-22.8,15.1,.4,1,-.22,16)
	await travel(-17.5,15,.9,-.4)
	await travel(-17.5,3.1,-.45,-1)
	await travel(-29.3,3.1,-.85,.8,-.23,15)
	await travel(-32,3.1,-.1,1)
	await travel(-32,9.1,.55,1)
	await travel(-21.1,9.1,.75,1,-.14,18)
	await travel(-17.6,9.1,1,.5)
	await travel(-17.6,21,.15,1)
	await travel(-29,21,-.65,1,-.21,16)
	await travel(-32.3,21,-.5,1)
	await travel(-32.3,27,.55,1)
	await travel(-21.1,27,.8,1,-.11,16)
	await travel(-13,27,.55,1,-.14,16)
	await travel(-6,27,.65,1,-.14,12)
	await travel(0,27,1,.1)
	await travel(0,20.9,-.15,-1)
	await travel(-6.1,20.9,-1,.8,-.1,23)
	await travel(6,20.9,.5,1,-.24,14)
	await travel(13,20.9,.7,1,-.23,18)
	await travel(21,20.9,.55,1,-.21,16)
	await travel(29,20.9,.65,1,-.2,16)
	await travel(32.3,21,.1,1)
	await travel(32.3,27,-.25,1)
	await travel(21,27,-.72,1,-.23)
	await travel(13,27,-.66,1,-.23)
	await travel(6,27,-.62,1,-.15,20)
	await travel(2.8,27,-1,-.5)
	await travel(2.8,15.1,.5,-1)
	await travel(10.8,15.1,1,.1,-.21,11)
	await travel(11.4,12.45,1,-.4)
	await travel(18.8,12.45,1,.12)
	await travel(23,15,.8,.8,-.22)
	await travel(29.4,15,.6,1,-.2,11)
	await travel(32.2,15,.7,-.3)
	await travel(32.2,9,-.55,-1)
	await travel(29.4,9,-.65,1,-.22,12)
	await travel(23,9,-.6,1,-.16,18)
	await travel(19,9,-.9,-.1)
	await travel(19,3,-.15,-1)
	await travel(29.4,3,1,.7,-.21)
	await travel(32,3,.5,1,-.17,20)
	await travel(17,3,-1,.75,-.17)
	await travel(17,6.25,-.68,1)
	await travel(10.7,6.25,-1,-.2)
	await travel(10.7,3,-.2,-1,-.18,16)
	await travel(10.7,3,1,0,-.21,31)
	await travel(10.7,9.3,.85,.48,-.2,17)
	await travel(10.7,16,1,.4,-.23,20)
	await travel(10.7,9,-.8,-1,-.21)
	await travel(7,9,-.7,1,-.2,21)
	await travel(3,9,-1,.2)
	await travel(3,3,.45,-1)
	await travel(7,3,1,.74,-.22,20)
	await travel(-6.8,3,-1,.3,-.16)
	await travel(-3.3,9,-.4,1)
	await travel(-7,9,-1,.76,-.21,26)
	await travel(0,9,.3,1,-.03,40)
	print("END TOUR frames=",int(tick/2))
	verify_stock(false)

func run_checks() -> void:
	if capture:
		out = OS.get_cmdline_user_args()[0]
		for folder in ["/images","/frames"]: DirAccess.make_dir_recursive_absolute(out+folder)
		view = SubViewport.new()
		view.size = Vector2i(1600,900)
		view.msaa_3d = Viewport.MSAA_2X
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.set_cull_mask_value(StaffUniform.HAND_LAYER,false)
		view.add_child(lens)
		lens.make_current()
	await setup_layout(true)
	main.queue_free()
	await frames(5)
	await setup_layout(false)
	if capture: view.size = Vector2i(1280,720)
	await tour()
	if capture: view.queue_free()
	main.queue_free()
	await frames(6)
	print("tour completed failures: ",failures)
	quit(1 if failures else 0)
