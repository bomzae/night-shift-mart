extends "res://tests/fixture13_7.gd"
## One continuous validation session. The observation camera never drives the actor.
const RAW := "res://.godot/ratFilm/"
const OUT := "res://artifacts/prompt14_13/godot/"
var filming := DisplayServer.get_name()!="headless"
var view: SubViewport
var lens: Camera3D
var rat: KingRat
var focus := Vector3.ZERO

func run_checks() -> void:
	if filming:
		for d in [RAW,OUT]: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
		view = SubViewport.new()
		view.size = Vector2i(1280,720)
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.set_cull_mask_value(StaffUniform.HAND_LAYER,false)
		lens.fov=38
		view.add_child(lens)
		lens.make_current()
	await idle()
	await walk()
	await attack(false)
	await attack(true)
	await wall_contact()
	await combat(false)
	await combat(true)
	if filming:
		await benchmark()
		view.queue_free()
	main.queue_free()
	await frames(5)
	print("completed rat reel, failures=",failures)
	quit(1 if failures else 0)

func aisle(z: float=23.0) -> void:
	await starter_main()
	if filming: view.world_3d=mart.get_world_3d()
	player.health.max_health=100
	player.health.current_health=100
	player.position=Vector3(0,.02,z)
	player.rotation=Vector3.ZERO
	player.head.rotation.x=-.14
	await place(mart.get_node("Cart"),Vector3(5,.03,18))
	await frames(12)

func spawn(z: float) -> void:
	rat=mart.get_node("Bosses").spawn_boss()
	rat.position=Vector3(0,.02,z)
	rat.rotation.y=PI
	rat.current_zone=rat.nearest_zone(rat.position)
	focus=rat.position+Vector3.UP*.76

func food(point: Vector3) -> GrabbableBody:
	var can: GrabbableBody=load(ProductCatalog.find(&"can").scene_path).instantiate()
	mart.get_node("Products").add_child(can)
	await place(can,point)
	return can

func shot(label: String, tick: int, at: Vector3, offset: Vector3, first := false, still := "") -> void:
	if not filming or tick%2!=0: return
	if not first:
		lens.global_position=at+offset
		lens.look_at(at)
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var snap: Image = (root if first else view).get_texture().get_image()
	if label!="":
		if snap.save_png(RAW+label+"_%04d.png"%(tick/2))!=OK: check(false,label)
	if still!="": snap.save_png(OUT+still+".png")

func idle() -> void:
	await aisle()
	await food(Vector3(-1.12,.21,15))
	await food(Vector3(1.09,.22,15.6))
	spawn(15)
	var blinks:=0
	var sitting:=0
	for i in 204:
		await frames(1)
		if rat.motion_rig.clip==&"Idle": sitting+=1
		if rat.motion_rig.parts.EyeL.scale.y<.3: blinks+=1
		await shot("idle",i,rat.position+Vector3.UP*.83,Vector3(.68, .43,3.1),false,"idle" if i==14 else "")
		if i==10: await shot("",0,focus,Vector3.ZERO,true,"first_sighting")
	print("IDLE ticks=",sitting," closed=",blinks," meals=",rat.director.eaten_product_count)
	check(sitting>=160 and blinks>0,"naturally stationary while eating with blink")

func walk() -> void:
	await aisle(31)
	spawn(6)
	rat.provoke(player)
	var walking:=0
	for i in 230:
		if i==107: Input.action_press("move_right")
		if i==144: Input.action_release("move_right")
		await frames(1)
		if rat.motion_rig.clip==&"Walk": walking+=1
		var angle:=smoothstep(48,200,i)*PI+.08
		await shot("walk",i,rat.position+Vector3.UP*.62,Vector3(3.35*sin(angle),.63,3.35*cos(angle)),false,"walk" if i==120 else "")
	print("GAIT ticks=",walking," end=",rat.position)
	check(walking>180,"actual quadruped advance and turn")

func attack(cart: bool) -> void:
	await aisle(20)
	if cart:
		await place(mart.get_node("Cart"),Vector3(0,.02,20))
		player.position=Vector3(0,.5,20)
		await frames(20)
	spawn(14 if cart else 9)
	rat.provoke(player)
	var seen := {}
	var shots: Array[String] = []
	for i in (154 if cart else 202):
		await frames(1)
		var clip: String=rat.motion_rig.clip
		seen[clip]=true
		var at:=rat.position+Vector3.UP*.68
		var stand:=Vector3(2.13,.79,2.6)
		if cart:
			at.z=clampf(at.z+1.5,16.8,19.1)
			stand=Vector3(4.12,1.17,.25)
		elif clip in ["Charge","Recovery"] or rat.motion_rig.impacts>0:
			stand=Vector3(3.24,.75,.74)
		var snap: String=""
		if i%2==0:
			var key: String="cart" if cart else clip.to_lower()
			if rat.motion_rig.impacts>0 and not cart: key="impact" if clip=="Charge" else "recovery"
			if key not in shots and (rat.motion_rig.phase>.42 or key=="impact") and (not cart or rat.motion_rig.impacts>0):
				shots.append(key)
				snap=key
		await shot("cart" if cart else "charge",i,at,stand,false,snap)
	print("CONTACT cart=",cart," seen=",seen," impacts=",rat.motion_rig.impacts," HP=",player.health.current_health)
	check(rat.motion_rig.impacts==1 and seen.has("Telegraph") and seen.has("Recovery") and player.health.current_health<=70,"real charge hit and release, rider="+str(cart))

func wall_contact() -> void:
	await aisle(34.7)
	player.position.x=1.8
	spawn(30.35)
	rat.position.x=1.8
	rat.provoke(player)
	var charging:=0
	var touch:=false
	for i in 138:
		await frames(1)
		if rat.state==KingRat.State.CHARGE:
			charging+=1
			if charging==1: Input.action_press("move_right")
			if charging==23: Input.action_release("move_right")
			if rat.motion_rig.impacts>0 and rat.position.z>35.1: touch=true
		var at:=rat.position+Vector3.UP*.68
		at.z=clampf(at.z+.5,31.7,34.6)
		await shot("wall",i,at,Vector3(-3.95,.58,.4),false,"wall_contact" if touch and i==90 else "")
	Input.action_release("move_right")
	print("WALL z=",rat.position.z," charge=",charging," real_hit=",touch," HP=",player.health.current_health)
	check(touch and player.health.current_health==100 and rat.motion_rig.impacts==1,"evaded charge physically hits Main front wall once")

func combat(finish: bool) -> void:
	await aisle(20)
	player.head.rotation.x=-.115
	var can := await food(interaction.camera.global_position-interaction.camera.global_basis.z*1.46)
	interaction.toggle_grab()
	check(interaction.held_object==can,"grab actual can")
	await frames(24)
	spawn(14.1)
	if finish: rat.receive_damage(298,player,player)
	else: rat.provoke(player)
	var director: KingRatManager=rat.director
	var launched:=false
	var touch:=false
	var evaded:=false
	var avoiding:=0
	var dead:=false
	for i in (164 if finish else 187):
		if i==22:
			interaction.throw_held(1.0)
			launched=true
		await frames(1)
		var snap: String=""
		if is_instance_valid(rat):
			focus=rat.position+Vector3.UP*.68
			if launched and rat.hit_count>(1 if finish else 0): touch=true
			if touch and rat._flash>0 and i%2==0 and not finish: snap="product_hit"
			if rat.state==KingRat.State.CHARGE:
				if avoiding==0: Input.action_press("move_right")
				avoiding+=1
			if avoiding==19: Input.action_release("move_right")
			if rat.state==KingRat.State.CHARGE_RECOVERY and avoiding>0: evaded=player.health.current_health==100
			if avoiding>0 and not finish:
				var offset:=rat.position-player.position
				player.rotation.y=lerp_angle(player.rotation.y,atan2(-offset.x,-offset.z),.25)
			if rat.is_defeated:
				dead=true
				if i==94: snap="defeat"
		var first:=not finish or i<48
		await shot("defeat" if finish else "combat",i,focus,Vector3(1.35,.63,3.0),first,snap)
	Input.action_release("move_right")
	print("COMBAT finish=",finish," can=",touch," dodge=",evaded," HP=",player.health.current_health," count=",director.bosses_defeated)
	check(touch,"thrown can damage")
	if finish: check(dead and not is_instance_valid(rat) and director.bosses_defeated==1,"final can, collapse, removal")
	else: check(evaded,"sidestep a committed charge")

# The old seven-part display is confined to this measurement. Identical world, 
# animation processing, lens, HUD and customers, changing only rendered geometry.
func legacy() -> Node3D:
	var previous := Node3D.new()
	var plum := StandardMaterial3D.new()
	plum.albedo_color=Color(.5,.27,.45)
	for pair in [[Vector3(1.3,1.3,1.6),Vector3(0,.72,0)],[Vector3(.7,.6,.65),Vector3(0,.65,-.8)],[Vector3(.42,.5,.2),Vector3(-.43,1.4,-.4)],[Vector3(.42,.5,.2),Vector3(.43,1.4,-.4)]]:
		var obj:=MeshInstance3D.new()
		obj.mesh=SphereMesh.new()
		obj.scale=pair[0]
		obj.position=pair[1]
		obj.material_override=plum
		previous.add_child(obj)
	for s in [-1,1]: Graybox.box(previous,"Eye",Vector3(.12,.12,.1),Vector3(s*.23,.85,-1.1),Color.GOLD,false)
	Graybox.box(previous,"Tail",Vector3(.16,.16,1.4),Vector3(0,.25,1.1),Color.SALMON,false)
	rat.add_child(previous)
	return previous

func benchmark() -> void:
	await aisle(15)
	player.position.x=-1.65
	player.rotation.y=PI
	var customer:=manager.spawn_customer([&"can"],null,{"position":Vector3(1.65,.01,15)})
	customer.rotation.y=PI
	customer.set_physics_process(false)
	spawn(15)
	rat.set_physics_process(false)
	await frames(3)
	await shot("",0,Vector3(0,.88,15),Vector3(0,.48,4.52),false,"scale")
	var old:=legacy()
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	for crowd in [false,true]:
		if crowd:
			for i in 8:
				var npc:=manager.spawn_customer([&"can"],null,{"position":Vector3(-3.5+i,.01,12.6),"tourist":true})
				if npc:
					npc.rotation.y=PI
					npc.set_physics_process(false)
		for modern in [false,true]:
			lens.global_position=Vector3(0,1.44,19.6)
			lens.look_at(Vector3(0,.87,15))
			rat.visual.visible=modern
			old.visible=not modern
			await frames(14)
			if crowd and modern: await shot("",0,Vector3(0,.87,15),Vector3(0,.57,4.6),false,"crowd")
			view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
			var elapsed: Array[float] = []
			var draws:=0
			for tick in 60:
				var us:=Time.get_ticks_usec()
				await process_frame
				elapsed.append((Time.get_ticks_usec()-us)/1000.0)
				draws+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			elapsed.sort()
			print("PERF customers=",manager.customers.size()," model=",modern," median_ms=",elapsed[30]," p95=",elapsed[56]," draws=",draws/60.0)
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
