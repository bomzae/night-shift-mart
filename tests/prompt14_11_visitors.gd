extends "res://tests/fixture13_7.gd"

const OUT := "res://artifacts/prompt14_11/"
const TEMP := "res://.godot/visitors1411/"
var film := DisplayServer.get_name() != "headless"
var view: SubViewport
var lens: Camera3D
var planted := false
var previous_foot: Vector3
var travel := Vector2.ZERO
var samples := 0

func shot(key: String, focus: Vector3, offset: Vector3, frame := -1) -> void:
	if not film or (frame >= 0 and frame % 3 != 0): return
	lens.position = focus + offset
	lens.look_at(focus)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var path := TEMP + "%s_%04d.png" % [key,frame] if frame >= 0 else OUT + key + ".png"
	if view.get_texture().get_image().save_png(path) != OK: check(false,path)

func run_checks() -> void:
	await starter_main()
	player.set_physics_process(false)
	player.position = Vector3(-7,.01,31)
	if film:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		root.disable_3d = true
		view = SubViewport.new()
		view.size = Vector2i(960,600)
		view.msaa_3d = Viewport.MSAA_4X
		view.world_3d = mart.get_world_3d()
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.fov = 41
		view.add_child(lens)
		lens.make_current()
	await wardrobes()
	await theft()
	await pairs_check()
	await rush()
	print("VISITORS 14.11 failures: ",failures)
	quit(1 if failures else 0)

func measure_step(actor: BasicCustomer) -> void:
	var left := actor._mesh.find_child("L Sole", true, false) as MeshInstance3D
	var right := actor._mesh.find_child("R Sole", true, false) as MeshInstance3D
	var foot := left.to_global(left.get_aabb().get_center())
	var down := (left.global_transform * left.get_aabb()).position.y < .02 and (right.global_transform * right.get_aabb()).position.y > .03
	var step := actor.get_position_delta().slide(Vector3.UP)
	down = down and step.length() > .03 and step.normalized().dot(-actor.global_basis.z) > .999
	if down and planted:
		samples += 1
		travel += Vector2(foot.slide(Vector3.UP).distance_to(previous_foot.slide(Vector3.UP)),step.length())
	previous_foot = foot
	planted = down

func verify_step(label: String) -> void:
	print(label," planted frames=",samples," sole vs motor m=",travel)
	check(samples>=8 and travel.x < travel.y * .12,label+" support foot stays planted on straight runs")
	travel = Vector2.ZERO
	samples = 0
	planted = false

func wardrobes() -> void:
	var thieves: ThiefManager = mart.get_node("Thieves")
	var seen := {}
	for index in CustomerAppearance.PRESETS.size():
		var thief := thieves.spawn_thief()
		if thief == null:
			check(false, "door available for disguise test")
			return
		thief.set_physics_process(false)
		var rig := thief._mesh as ThiefMotion
		var buyer: NormalCustomerMotion = preload("res://scenes/characters/normal_customer_visual.tscn").instantiate()
		buyer.appearance_preset = thief.appearance_preset
		mart.add_child(buyer)
		var same := true
		for part: MeshInstance3D in buyer.find_children("*","MeshInstance3D",true,false):
			var peer := rig.get_node_or_null(buyer.get_path_to(part)) as MeshInstance3D
			same = same and peer != null and peer.mesh == part.mesh and peer.transform.is_equal_approx(part.transform)
			if not same: break
			for slot in peer.mesh.get_surface_count():
				same = same and part.get_active_material(slot) == peer.get_active_material(slot)
		seen[thief.appearance_preset] = true
		check(same and not is_instance_valid(rig.alarm) and rig.find_children("*","MeshInstance3D",true,false).size()==buyer.find_children("*","MeshInstance3D",true,false).size(), "identical customer geometry and materials before theft: "+str(thief.appearance_preset))
		buyer.free()
		if index==0:
			thief.theft_state = ThiefCustomer.TheftState.STEAL
			thief.steal()
			rig.advance_motion(3.8,.12)
			check(thief.knockdown.try_start(Vector3.RIGHT) and not rig.locomotion_player.is_playing() and thief.target_product.get_parent()==rig.grasp, "knockdown interrupts escape while preserving ownership")
			var fires = mart.get_node("Fires")
			check(not fires._burnable(thief.target_product) and not thief.target_shelf.stock_eligible(thief.target_product), "exclusive item cannot burn or return to a shelf in flight")
			thieves.abort_escape(thief)
		else:
			thief.queue_free()
		await frames(2)
	check(seen.size()==9,"nine unique ordinary entry outfits without replacement")
	# Keep the filmed route separate from the synthetic wardrobe and fall probes.
	await starter_main()
	if film: view.world_3d = mart.get_world_3d()
	player.set_physics_process(false)
	player.position = Vector3(-7,.01,31)

func theft() -> void:
	var thieves: ThiefManager = mart.get_node("Thieves")
	seed(137)
	thieves._appearances._remaining.assign([&"granola"])
	var thief := thieves.spawn_thief()
	var rig := thief._mesh as ThiefMotion
	var source := thief.target_product
	var initial_scale: Vector3 = source.get_node("Mesh").scale
	var alarm_early := false
	var saw_walk := false
	var saw_idle := false
	var blink := false
	print("target ",source.product_type," at ",source.position)
	for t in 4000:
		await frames(1)
		if not is_instance_valid(thief) or thief.capturable(): break
		alarm_early = alarm_early or is_instance_valid(rig.alarm) or not rig.head.get_node("FaceMood").visible
		saw_walk = saw_walk or rig.locomotion_player.current_animation == &"Walk"
		blink = blink or rig.blink_player.is_playing()
		var focus := thief.position + Vector3.UP * 1.04
		if t < 162: await shot("entry",focus,Vector3(-1.25,.35,-3.36),t)
		if t == 144: await shot("before",focus,thief.global_basis * Vector3(0,.12,-3.46))
		if thief.theft_state == ThiefCustomer.TheftState.STEAL:
			saw_idle = saw_idle or rig.locomotion_player.current_animation == &"Idle"
			await shot("theft",focus,Vector3(3.23,.88,.95),t)
	check(not alarm_early and saw_walk and saw_idle and blink,"ordinary anonymous Walk, Blink and shelf Idle up to pickup")
	check(is_instance_valid(thief) and thief.capturable() and rig.alarm.visible,"real shelf pickup activates alarm pose")
	if not is_instance_valid(thief) or not thief.capturable(): return
	var attached := true
	var min_sole := 10.0
	var shoe := rig.find_child("L Sole",true,false) as MeshInstance3D
	for t in 175:
		await frames(1)
		var focus := thief.position + Vector3.UP * 1.04
		attached = attached and source.get_parent() == rig.grasp and source.global_position.distance_to(rig.grasp.global_position)<.005
		if t%30 == 0: print("FLEE ",t," ",thief.position," dir ",-thief.global_basis.z," hold ",source.global_position)
		if t>16:
			measure_step(thief)
			min_sole = minf(min_sole,(shoe.global_transform * shoe.get_aabb()).position.y)
		if t<21: await shot("turn",focus,Vector3(3.23,.88,.95),t)
		elif t<138: await shot("run",focus,Vector3(1.12,.45,3.12),t)
		if t==85: await shot("after",focus,thief.global_basis * Vector3(0,.12,-3.46))
	check(attached,"one original body follows the chest throughout escape")
	verify_step("Flee")
	print("Minimum running sole y=",min_sole)
	check(min_sole>-.013,"Running shoe stays clear of floor within authored contact tolerance")
	var camera_offset := thief.global_basis * Vector3(-1.18,.53,-3.5)
	for t in 60:
		await frames(1)
		if t==21:
			player.position = thief.position + thief.global_basis.x * 1.35
			check(thief.capture(player),"nearby capture resolves the physical pursuit")
		await shot("caught",thief.position + Vector3.UP * 1.04,camera_offset,t)
	check(thieves.last_recovered == source and source.get_node("Mesh").scale == initial_scale and not is_instance_valid(rig.alarm) and not rig.locomotion_player.is_playing(),"capture ends the run, clears alarm and restores original item and scale")
	player.position = Vector3(-7,.01,31)
	await frames(10)

func pairs_check() -> void:
	var families = mart.get_node("LostFamilies")
	families._next_style = 0
	var a: LostChild = families.spawn_pair()
	var b: LostChild = families.spawn_pair()
	var p := a.parent_npc as LostParent
	var q := b.parent_npc as LostParent
	p.position = Vector3(-1.66,.01,26)
	q.position = Vector3(1.66,.01,26)
	await place(a,q.position + Vector3(-.98,.55,0))
	check(not families.try_reunion(a) and families.lost_children_found == 0,"wrong parent refuses at real handoff distance")
	await place(a,p.position + Vector3(.98,.55,0))
	await place(b,q.position + Vector3(-.98,.55,0))
	await frames(12)
	await shot("families",Vector3(0,1.1,26),Vector3(0,.35,4.65))
	check(families.try_reunion(a) and families.try_reunion(b) and families.lost_children_found==2,"two physical matches without overhead symbols")
	await frames(17)
	await shot("reunited",Vector3(0,1.1,26),Vector3(0,.85,4.65))

func rush() -> void:
	await starter_main()
	if film: view.world_3d = mart.get_world_3d()
	player.set_physics_process(false)
	player.position = manager.checkout.global_position + Vector3(0,.01,1.25)
	manager._rng.seed = 10
	var bus: TouristBus = mart.get_node("TouristBus")
	bus.tourist_count = 12
	check(bus.start_event(),"12-passenger Main fixture starts real tourist bus")
	var active := 0
	var queue := 0
	var visited := {}
	var count := {}
	var shopping := 0
	var waiting := false
	var paid := false
	var previous := 0
	var plate := 0
	var entry_blink := false
	var entry_walk := false
	var track: BasicCustomer
	for t in 6300:
		await frames(1)
		active = maxi(active,manager.customers.size())
		queue = maxi(queue,manager.queue.size())
		if previous != bus.spawned_count:
			var rider := bus.passengers.back() as BasicCustomer
			if previous == 0: track = rider
			previous = bus.spawned_count
			count[rider.appearance_preset] = count.get(rider.appearance_preset,0)+1
			check(rider._mesh is TouristMotion and rider._mesh.find_child("Grin",true,false) and rider._pickup_marks.size()==rider.purchase_types.size(),"tourist %d body, face and purchase icons" % previous)
		if is_instance_valid(track) and t<595:
			entry_walk = entry_walk or track._normal_motion.locomotion_player.current_animation == &"Walk"
			entry_blink = entry_blink or track._normal_motion.blink_player.is_playing()
			measure_step(track)
		if t==600: verify_step("Bus")
		if t == 365:
			await shot("arrive%d"%t,Vector3(-1.8,1,33.9),Vector3(2.15,2.4,-6.6))
		if active==12 and t % 90==0 and plate<2:
			plate += 1
			await shot("group%d"%plate,Vector3(-1.8,.99,31.78),Vector3(3.52,4.4,-8.9))
		for actor in manager.customers:
			if actor.state == BasicCustomer.State.SHOP and not visited.has(actor.get_instance_id()):
				visited[actor.get_instance_id()] = true
				shopping += 1
				if shopping in [1,2,4,5]:
					await shot("shop%d"%shopping,actor.position+Vector3.UP*.96, actor.global_basis*Vector3(2.67,1.22,-1.88))
		var buyer := manager.current_customer()
		if buyer != null and queue>=2 and not paid:
			if not waiting:
				waiting = true
				await shot("checkout",buyer.position+Vector3(-1.05,1,0),Vector3(3.96,1.54,2.35))
			if buyer.scan_wait <= 0:
				var action := "scan" if buyer.scanned<buyer.purchase_types.size() else "pay"
				if manager.checkout.use_station(action) and action=="pay":
					paid = true
					await shot("paid",buyer.position+Vector3(-.64,1,0),Vector3(2.98,1.3,2.52))
		if paid and shopping>=10: break
		if film and t == 700: await profile_rush()
	print("RUSH ",count," peak active=",active," shoppers=",shopping," queue=",queue," served=",bus.tourist_customers_served)
	check(bus.spawned_count==12 and active==12 and count.size()==6 and count.values().all(func(n):return n==2),"two of every resort look and twelve concurrent passengers")
	check(shopping>0 and entry_walk and entry_blink and waiting and bus.tourist_customers_served==1 and manager.sales>0,"real browsing, blink, queue, scan and payment")
	var visitor: BasicCustomer = manager.customers.back()
	var head := visitor._mesh.find_child("HeadMotion",true,false) as Node3D
	visitor.set_physics_process(false)
	visitor.state = BasicCustomer.State.STORE
	var peak := 0.0
	for i in 150:
		visitor._normal_motion.advance_motion(0.0,1.0/60.0)
		peak = maxf(peak,absf(head.rotation.y))
	check(peak>.25 and peak<.5,"idle looks around without accumulating head rotation")
	visitor.state = BasicCustomer.State.CHECKOUT
	visitor._normal_motion.advance_motion(0.0,1.0/60.0)
	check(absf(head.rotation.y)<.05,"checkout suppresses the sightseeing layer")
	check(visitor.knockdown.try_start(Vector3.RIGHT) and not visitor._normal_motion.locomotion_player.is_playing(),"tourist fall suspends gait")
	if view: view.queue_free()
	await frames(2)

func profile_rush() -> void:
	lens.position = Vector3(2.3,6,21)
	lens.look_at(Vector3(-1,1,31))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await frames(8)
	var start := Time.get_ticks_usec()
	var draws := 0
	for i in 60:
		await frames(1)
		draws += view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("GPU Main passengers=",manager.customers.size()," draw calls=",draws/60.0," frame ms=",(Time.get_ticks_usec()-start)/60000.0)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
