extends "res://tests/fixture13_7.gd"
## Real mart, input, contacts and physics. The optional observer owns no game nodes.
const TEMP := "res://.godot/staff1412/"
var film := DisplayServer.get_name() != "headless"
var view: SubViewport
var lens: Camera3D
var staff: StaffMotion
var eyes: Camera3D
var seen := {}
var actions := {}
var low := INF
var support_max := 0.0
var pad_depth := INF
var shoes: Array[MeshInstance3D] = []
var previous: Vector3
var planted := false
var slip := Vector2.ZERO
var samples := 0

func run_checks() -> void:
	await starter_main()
	staff = player.get_node("Staff")
	eyes = interaction.camera
	for side in ["L","R"]:
		shoes.append(staff.find_child(side+" Sole",true,false))
	if film:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP))
		view = SubViewport.new()
		view.size = Vector2i(1280,720)
		view.msaa_3d = Viewport.MSAA_4X
		view.world_3d = mart.get_world_3d()
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.set_cull_mask_value(StaffUniform.HAND_LAYER,false)
		lens.fov = 36
		view.add_child(lens)
		lens.make_current()
	await check_styles()
	await locomotion()
	await handling()
	print("Staff actions ",actions," gait ",seen)
	if film: view.queue_free()
	main.queue_free()
	await frames(4)
	quit(1 if failures else 0)

func check_styles() -> void:
	player.position = Vector3(-6,0,30)
	var asset := load("res://scenes/player/player.tscn") as PackedScene
	var kit := {}
	var roster: Array[Node3D] = []
	for i in 4:
		var owner := asset.instantiate() as CharacterBody3D
		var rig := owner.get_node("Staff") as StaffMotion
		rig.staff_style = i
		owner.position = Vector3(1.8-i*1.2,0,22)
		owner.get_node("Head/Camera3D").current = false
		mart.add_child(owner)
		var body := rig.find_child("Uniform",true,false) as MeshInstance3D
		kit[body.mesh] = true
		check(rig.appearance_preset == StaffUniform.STYLES[i] and body.is_visible_in_tree() and
			rig.hands.hands.size()==2 and rig.find_children("*","CollisionObject3D",true,false).is_empty(),
			"employee %d has fitted kit, hands and no physical body" % i)
		roster.append(owner)
	if film:
		lens.position = Vector3(0,1.02,16.8)
		lens.look_at(Vector3(0,.84,22))
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("res://artifacts/prompt14_12/godot_team.png")
	for member in roster: member.free()
	eyes.make_current()
	check(kit.size()==1,"shared GLB for four employees")
	check(not eyes.get_cull_mask_value(19) and eyes.get_cull_mask_value(20) and
		staff.hands.hands[0].layers == 1<<19 and not player.get_node("Body").visible,
		"first-person camera isolates hands")
	var isolated := true
	for part in staff.find_children("*","MeshInstance3D",true,false):
		isolated = isolated and part.layers == 1<<18
	check(isolated and is_equal_approx(player.get_node("CollisionShape3D").shape.height,1.8) and
		is_equal_approx(player.move_speed,5.0) and is_equal_approx(interaction.grab_distance,2.8),
		"all body meshes external only, player motor and acquisition range unchanged")

func shot(key: String, frame: int, local := false) -> void:
	if not film or frame%3!=0: return
	var follow := player.global_position
	var down := staff._fall
	var focus := follow + Vector3.UP*(.87-.38*staff._crouch-.54*down)
	var offset := Vector3(2.56,.72+down*1.33,-2.83)
	if local:
		focus += Vector3(0,.14,-.62)
		offset = Vector3(3.83,.88,-1.55)
	lens.position = focus + offset
	lens.look_at(focus)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var suffix := "%s_%04d.png" % [key,frame]
	if view.get_texture().get_image().save_png(TEMP+"external_"+suffix)!=OK: check(false,suffix)
	if local:
		var snap := root.get_texture().get_image()
		if snap.save_png(TEMP+"local_"+suffix)!=OK: check(false,suffix)

func tick() -> void:
	await frames(1)
	seen[staff.gait] = true
	actions[staff.action] = true

func footwear() -> void:
	var step := player.get_position_delta().slide(Vector3.UP)
	var foot := shoes[0].to_global(shoes[0].get_aabb().get_center())
	var down := (shoes[0].global_transform*shoes[0].get_aabb()).position.y < .02 and (shoes[1].global_transform*shoes[1].get_aabb()).position.y > .03
	down = down and absf(staff._speed - 5)<.01 and staff.gait == &"Run"
	if planted and down:
		slip += Vector2(foot.slide(Vector3.UP).distance_to(previous.slide(Vector3.UP)),step.length())
		samples += 1
	previous = foot
	planted = down

func extent() -> Vector2:
	var height := Vector2(INF,-INF)
	for part: MeshInstance3D in staff.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree(): continue
		for i in part.mesh.get_surface_count():
			for v: Vector3 in part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var y := part.to_global(v).y-player.global_position.y
				height = Vector2(minf(height.x,y),maxf(height.y,y))
	return height

func locomotion() -> void:
	player.rotation = Vector3.ZERO
	player.position = Vector3(0,.01,31)
	await frames(12)
	staff._until_blink = .23
	var blink := false
	var stance_low := INF
	for i in 390:
		match i:
			42: Input.action_press("move_forward",.68)
			100: Input.action_press("move_forward")
			175: Input.action_press("jump")
			178: Input.action_release("jump")
			217: Input.action_release("move_forward")
			249: Input.action_press("crouch")
			280: Input.action_release("crouch")
			296: player.knockdown.try_start(Vector3.RIGHT*1.75)
		await tick()
		blink = blink or staff.blink_player.is_playing()
		footwear()
		if i in [30,130,190,270,325,389]: print("height ",staff.gait," ",extent()," at ",player.position)
		if i>=249 and i<296: stance_low = minf(stance_low,extent().x)
		if i>=296 and i<=383: low = minf(low,extent().x)
		await shot("motion",i)
	for state in [&"Idle",&"Walk",&"Run",&"Jump",&"Landing",&"Crouch",&"Knockdown",&"Recovery"]:
		check(seen.has(state),"real motor: "+str(state))
	print("Running support samples ",samples," sole vs motor m ",slip," lowest fall vertex ",low)
	print("Lowest crouch vertex ",stance_low)
	check(stance_low>-.01,"hands, boots and apron clear floor in crouch")
	check(samples>=6 and slip.x < slip.y*.12,"left support sole drift under 12 percent at full speed")
	check(low>-.025 and staff.gait==&"Idle" and blink,"fall floor and upright blink")
	var team: TeamLifeManager = player.health.team
	player.health.team = null # isolate revive from single-player shift failure
	player.health.receive_damage(player.health.current_health)
	for i in 42:
		await tick()
		await shot("downed",i)
	check(staff.gait==&"Downed" and not staff.hands.visible and not staff.locomotion_player.is_playing(),"downed takes priority")
	player.health.revive(40)
	player.health.team = team
	for i in 36:
		await tick()
		await shot("downed",i+42)
	check(staff.gait==&"Idle" and staff.hands.visible and staff.face.get_node("BlinkOpen").visible,"revive restores hands and face")

func check_grip(index: int) -> void:
	var palm := staff.hands.hands[index]
	var contact := eyes.to_local(staff.hands.contacts[index])
	var grip := Vector2(contact.x,contact.y)/-contact.z
	var rect: Rect2
	for i in 8:
		var corner := eyes.to_local(palm.to_global(palm.get_aabb().get_endpoint(i)))
		pad_depth = minf(pad_depth,-corner.z)
		var pt := Vector2(corner.x,corner.y)/-corner.z
		rect = Rect2(pt,Vector2.ZERO) if i==0 else rect.expand(pt)
	support_max = maxf(support_max,grip.distance_to(grip.clamp(rect.position,rect.end))*360/tan(deg_to_rad(eyes.fov*.5)))

func handling() -> void:
	var span := {}
	for key in ["can","cereal","watermelon","bat","cart","extinguisher","mop"]:
		player.position = Vector3(0,.01,23)
		player.rotation = Vector3.ZERO
		player.head.rotation = Vector3.ZERO
		player.velocity = Vector3.ZERO
		await frames(12)
		var item: RigidBody3D
		match key:
			"bat":
				item = WeaponBody.new()
				item.weapon = load("res://data/weapons/bat.tres")
			"cart": item = mart.get_node("Cart")
			"extinguisher": item = load("res://scenes/interactables/fire_extinguisher.tscn").instantiate()
			"mop": item = mart.get_node("Mop")
			_: item = load("res://scenes/interactables/products/"+key+".tscn").instantiate()
		if not item.is_inside_tree(): mart.add_child(item)
		if key=="cart":
			await place(item,Vector3(0,.02,21))
			player.head.rotation.x = -.33
		else:
			await place(item,eyes.global_position+Vector3.FORWARD*1.67)
		if key=="cereal": item.rotation.y = .62
		var start := item.position
		var active := false
		for i in 120 if key=="bat" else 102:
			if i==6:
				if key=="cart":
					if item.begin_carry(interaction,player): interaction.held_object = item
				else: interaction.toggle_grab()
				check(interaction.held_object==item,"physical grab "+key)
			if i==28:
				if key=="bat": item.start_swing()
				if key=="extinguisher": Input.action_press("use_tool")
				if key in ["cart","can","watermelon"]: Input.action_press("move_forward",.68)
			if i==69 and key=="bat": item.start_swing()
			if i>=15 and key=="mop":
				player.head.rotation.x = -.52 * minf(1,(i-15)/20.0)
				player.rotation.y = .34*sin((i-15)*.097)
			if i==67: Input.action_release("move_forward")
			if i==(96 if key=="bat" else 78):
				Input.action_release("use_tool")
				if key=="can": interaction.throw_held(.85)
				else: interaction.drop_held(true)
			await tick()
			if i==26:
				# Sample a settled frame, not the interpolated approach to the item.
				for hand in 2:
					check_grip(hand)
				span[key] = staff.hands.contacts[0].distance_to(staff.hands.contacts[1])
				check(interaction.held_object==item and span[key]>.04 and staff.hands.visible,"two physical contact targets "+key)
			if i>30 and i<75:
				active = active or staff.action==&"Tool"
			await shot(key,i,true)
		if key=="cart": check(start.distance_to(item.position)>.15,"cart travels under push")
		if key in ["extinguisher","mop"]: check(active,key+" use pose during physical use")
		if key=="can": check(item.global_position.distance_to(start)>3,"throw launches actual product")
		check(interaction.held_object==null and staff.action==&"","release "+key)
		if is_instance_valid(item): item.queue_free()
	print("Contact spans m ",span," projected error (720p) ",support_max," min palm depth ",pad_depth)
	check(pad_depth>eyes.near and support_max < 8,"projected grip intersects each hand within 8 px and clears near plane")
	check(span.watermelon>span.can*1.5 and span.cereal>0.20 and span.cereal<0.41,"palm spacing responds to size and rotated carton")
	for event in [&"Grab",&"Carry",&"Throw",&"Drop",&"Cart",&"Tool",&"Swing"]:
		check(actions.has(event),"visual event "+str(event))
