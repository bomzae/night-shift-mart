extends "res://tests/prompt14_12_1_carry.gd"
## In Main. The two lenses expose the same physical item at the same tick.
var output_dir := "res://artifacts/prompt14_14/godot/"
var frames_dir := "res://.godot/marketFilm/"
var goods := ["can","milk","cereal","chips","watermelon"]
var throw_key := "can"
var throw_charge := .67
var return_shelf := "CerealShelf"
var withdrawal_height := .85
var grid_pitch := Vector2(.61,.61)
var scale_positions := [1.02,.61,.16,-.32,-.94]
var film := DisplayServer.get_name() != "headless"
var view: SubViewport
var lens: Camera3D

func run_checks() -> void:
	await starter_main()
	staff = player.get_node("Staff")
	if film:
		for folder in [output_dir,frames_dir]:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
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
		for key in goods:
			var data := ProductCatalog.find(key)
			var rack: StockShelf = mart.get_node("Shelves/"+data.shelf_name)
			var target := rack.to_global(Vector3(0,.65+rack.tier_height+data.size.y/2,-.14))
			await still("shelf_"+key,target,rack.global_basis*Vector3(.23,.14,2.64))
			await still("aisle_"+key,target,rack.global_basis*Vector3(.94,.48,3.6))
	await scale_check()
	for key in goods:
		await hold(key)
	await restock()
	await cart_load()
	if film:
		view.queue_free()
		await frames(3)
	await performance()
	main.queue_free()
	await frames(5)
	print("completed ",output_dir," Main reel, failures=", failures)
	quit(1 if failures else 0)

func capture(path: String, target: Vector3, offset: Vector3, both: bool) -> void:
	if not film: return
	lens.global_position = target+offset
	lens.look_at(target)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if view.get_texture().get_image().save_png(path+".png")!=OK: check(false,path)
	if both and root.get_texture().get_image().save_png(path+"_player.png")!=OK: check(false,path)

func still(key: String, target: Vector3, offset: Vector3, both := false) -> void:
	await frames(1)
	await capture(output_dir+key,target,offset,both)

func scale_check() -> void:
	player.position = Vector3(-1.18,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	var shopper := manager.spawn_customer([&"can"],null,{"position": Vector3(1.18,.01,23)})
	shopper.set_physics_process(false)
	shopper.rotation = Vector3.ZERO
	var props := []
	for i in goods.size():
		var item := make_item(goods[i]) as GrabbableBody
		item.freeze = true
		item.position = Vector3(scale_positions[i],item.definition.size.y/2,22.36)
		item.rotation.y = PI
		props.append(item)
	await frames(10)
	await still("scale",Vector3(0,.91,22.74),Vector3(.05,.33,-3.36))
	await still("scale_angle",Vector3(0,.81,22.74),Vector3(-1.04,1.18,-3.55))
	for body in props: body.queue_free()
	shopper.queue_free()
	await frames(4)

func hold(key: String) -> void:
	player.position = Vector3(0,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await frames(8)
	var item := make_item(key)
	await place(item,interaction.camera.global_position+Vector3.FORWARD*1.8)
	interaction.toggle_grab()
	await frames(63)
	check(interaction.held_object == item and not item.freeze,"Main grab "+key)
	var target := player.position+Vector3(0,1.08,-.54)
	await still("hold_"+key,target,Vector3(1.62,.46,-1.52),true)
	await still("profile_"+key,target,Vector3(2.23,.25,.24))
	if key == throw_key:
		for tick in 96:
			if tick==30: interaction.throw_held(throw_charge)
			await frames(1)
			if tick==31: check(item.linear_velocity.z < -10,throw_key+" throw")
			if tick%2 == 0:
				var center := Vector3(0,1.05,21.43)
				await capture(frames_dir+"throw_%04d"%(tick/2),center,Vector3(4.65,.34,1.55),true)
	else:
		interaction.drop_held(true)
	item.queue_free()
	await frames(2)

func drop_positions() -> Array:
	return [Vector3(-.42,1.48,-.51),Vector3(.38,1.5,-.49),Vector3(-.43,1.47,.19),
		Vector3(.4,1.4,.46),Vector3(.05,1.58,.02)]

func cart_load() -> void:
	player.position = Vector3(-3,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	var cart := make_item("cart") as ShoppingCart
	await place(cart,Vector3(0,.02,21))
	await frames(15)
	var pos := drop_positions()
	var drop_ticks := pos.size()*30
	var cargo := []
	for tick in range(drop_ticks+52):
		if tick%30 == 0 and tick < drop_ticks:
			var i := int(tick/30)
			var item := make_item(goods[i])
			item.global_position = cart.to_global(pos[i])
			item.sleeping = false
			cargo.append(item)
		await frames(1)
		if tick%2==0:
			await capture(frames_dir+"cart_%04d"%(tick/2),cart.global_position+Vector3(0,.75,0),Vector3(.82,2.26,2.72),false)
	cart.refresh_load()
	for box in cargo:
		check(box in cart.cargo, "physical cart cargo "+str(box.product_type))
		box.queue_free()
	await frames(3)

func shot(key: String,tick: int) -> void:
	await frames(1)
	if tick%2==0:
		var at := player.global_position + player.global_basis*Vector3(0,1.06,-1.09)
		await capture(frames_dir+"%s_%04d"%[key,tick/2],at,player.global_basis*Vector3(2.15,.74,1.49),true)

func check_triangle_budget(old_count: int, current_count: int) -> void:
	check(current_count < old_count,"240 packages triangle budget vs primitives")

func performance() -> void:
	# A/B in the same Main instance. The rack faces a wall, clear of starter shelves.
	player.position = Vector3(0,.01,22)
	var camera := Camera3D.new()
	camera.fov = 40
	camera.set_cull_mask_value(StaffUniform.HAND_LAYER,false)
	mart.add_child(camera)
	camera.position = Vector3(0,.52+5.5*grid_pitch.y,35.6-10.6*maxf(grid_pitch.x,grid_pitch.y)/.61)
	camera.rotation.y = PI
	camera.make_current()
	var rows := []
	var old_tri := 0
	var new_tri := 0
	for i in 240:
		var item := make_item(goods[i%goods.size()]) as GrabbableBody
		item.freeze = true
		item.position = Vector3((9.5-i%20)*grid_pitch.x,.52+int(i/20)*grid_pitch.y,35.6)
		item.rotation.y = PI
		var grip: MeshInstance3D = item.get_node("Mesh")
		var art: MeshInstance3D = grip.get_node("Package")
		var mat := StandardMaterial3D.new()
		mat.albedo_color = item.tint
		var old := item.definition.mesh()
		old_tri += old.get_faces().size()/3
		new_tri += art.mesh.get_faces().size()/3
		rows.append([grip,grip.mesh,old,mat,art])
	print("TRIANGLES 240 old ",old_tri," new ",new_tri)
	check_triangle_budget(old_tri,new_tri)
	for step in [0,1,1,0]:
		var original: bool = step==0
		for row in rows:
			var grip: MeshInstance3D = row[0]
			grip.mesh = row[2] if original else row[1]
			grip.layers = 1 if original else 0
			grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if original else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grip.material_override = row[3] if original else null
			row[4].visible = not original
		await frames(25 if film else 2)
		if not film: continue
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.save_png(output_dir+"bench_%d.png"%step)
		await frames(15)
		var times: Array[int] = []
		var draws: Array[int] = []
		var triangles: Array[int] = []
		var prev := Time.get_ticks_usec()
		for i in 100:
			await process_frame
			var now := Time.get_ticks_usec()
			draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			triangles.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			times.append(now-prev)
			prev = now
		print("SAMPLES ", step," ",times)
		times.sort()
		draws.sort()
		triangles.sort()
		print("BENCH ",step," viewport=",root.size," median_us=",times[50]," p95_us=",times[94],
			" visible_calls=",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" primitives=",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			" total_calls=",draws[50],
			" total_primitives=",triangles[50])

func restock() -> void:
	var shelf: StockShelf = mart.get_node("Shelves/"+return_shelf)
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
			interaction.camera.look_at(start.lerp(shelf.to_global(Vector3(x,withdrawal_height,0)),tick/29.0))
		if tick==64:
			print("EXTRACT ",shelf.to_local(item.global_position))
			var clear_z: float = .6 if shelf.tier_height > 0 else .7 + item.definition.size.z*.5
			check(shelf.to_local(item.global_position).z > clear_z,"starter product actually withdrawn")
		if tick>=64:
			var aim := shelf.to_global(Vector3(x,.65+shelf.tier_height+item.definition.size.y/2+.025,-.4))
			interaction.camera.look_at(shelf.to_global(Vector3(x,withdrawal_height,0)).lerp(aim,minf(1,(tick-64)/22.0)))
		if tick>=135 and not returned and interaction.placement_shelf==shelf:
			print("RESTOCK at ",tick," ",shelf.to_local(item.global_position))
			interaction.toggle_grab()
			returned = true
		await shot("restock",tick)
	await frames(60)
	check(returned and shelf.has_stock(item),"same physical product placed on source shelf")
