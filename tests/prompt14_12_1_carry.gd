extends "res://tests/fixture13_7.gd"
## Signed distances from the real third-person hand vertices to the physical
## package shell (or the visible tool handle). Never use the 2D projection.
const JOBS := ["can","cereal","watermelon","tv","microwave","bat","extinguisher","mop","cart"]
var staff: StaffMotion

func run_checks() -> void:
	await starter_main()
	staff = player.get_node("Staff")
	for key in JOBS:
		await exercise(key)
	main.queue_free()
	await frames(4)
	quit(1 if failures else 0)

func make_item(key: String) -> RigidBody3D:
	var item: RigidBody3D
	match key:
		"cart": item = mart.get_node("Cart")
		"bat":
			item = WeaponBody.new()
			item.weapon = load("res://data/weapons/bat.tres")
		"extinguisher": item = load("res://scenes/interactables/fire_extinguisher.tscn").instantiate()
		"mop": item = mart.get_node("Mop")
		_: item = load("res://scenes/interactables/products/"+key+".tscn").instantiate()
	if not item.is_inside_tree(): mart.add_child(item)
	return item

func gap(hand: MeshInstance3D, surface: MeshInstance3D) -> float:
	var box := surface.get_aabb()
	var size := box.size*.5
	var minimum := INF
	var rel := surface.global_transform.affine_inverse()*hand.global_transform
	for i in hand.mesh.get_surface_count():
		for vertex: Vector3 in hand.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			var v: Vector3 = rel*vertex-box.get_center()
			var q := v.abs()-size
			var d := q.max(Vector3.ZERO).length()+minf(q[q.max_axis_index()],0)
			if surface.mesh is CylinderMesh:
				var c := Vector2(Vector2(v.x,v.z).length()-size.x,q.y)
				d = c.max(Vector2.ZERO).length()+minf(maxf(c.x,c.y),0)
			elif surface.mesh is SphereMesh: d = v.length()-size.x
			minimum = minf(minimum,d)
	return minimum

func exercise(key: String) -> void:
	player.position = Vector3(0,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await frames(12)
	var item := make_item(key)
	if key=="cart":
		await place(item,Vector3(0,.02,21))
		player.head.rotation.x = -.33
		if item.begin_carry(interaction,player): interaction.held_object = item
	else:
		await place(item,interaction.camera.global_position+Vector3.FORWARD*1.8)
		if key=="cereal": item.rotation.y = .62
		interaction.toggle_grab()
	await frames(95)
	check(interaction.held_object==item and not item.freeze,"simulated "+key)
	var surface := item.get_node("Handle" if key=="cart" else "Mesh") as MeshInstance3D
	var collider := item.get_node("HandleCollision" if key=="cart" else "CollisionShape3D") as CollisionShape3D
	check(surface.global_position.distance_to(collider.global_position)<.001 and not collider.disabled,"visible and physical grips share an origin "+key)
	var dist := measure(item,surface)
	print("GAP ",key," ",dist," pos ",player.to_local(item.global_position))
	var worst := Vector2(dist[dist.min_axis_index()],dist[dist.max_axis_index()])
	for t in 15:
		await frames(1)
		dist = measure(item,surface)
		worst.x = minf(worst.x,dist[dist.min_axis_index()])
		worst.y = maxf(worst.y,dist[dist.max_axis_index()])
	print("RANGE ",key," ",worst)
	check(worst.y<.025 and worst.x>-.045,"both physical grips over 16 settled ticks "+key)
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		await postures(key,item,surface)
	interaction.drop_held(true)
	item.queue_free()

func measure(item: RigidBody3D,surface: MeshInstance3D) -> Vector2:
	var d := Vector2()
	for i in 2:
		var hand := staff.find_child(["L Hand","R Hand"][i],true,false) as MeshInstance3D
		d[i] = gap(hand,surface)
		if item is FireExtinguisher: d[i] = minf(d[i],gap(hand,item.get_node("Nozzle")))
	return d

func postures(key: String,item: RigidBody3D,surface: MeshInstance3D) -> void:
	var start := player.position
	Input.action_press("move_forward")
	await frames(60)
	check(start.distance_to(player.position)>2.0 and interaction.held_object==item,"moving carry "+key)
	for mode in ["run","down","up","crouch"]:
		if mode!="run":
			Input.action_release("move_forward")
			player.head.rotation.x = -.62 if mode=="down" else .62
			if mode=="crouch":
				player.head.rotation.x = 0
				Input.action_press("crouch")
			await frames(60)
		var d := measure(item,surface)
		print("POSTURE ",key," ",mode," ",d)
		check(d[d.max_axis_index()]<.05 and d[d.min_axis_index()]>-.065 and interaction.held_object==item,mode+" hands "+key)
	check(player.crouched,"real crouch "+key)
	Input.action_release("crouch")
	await frames(24)
	if key=="can":
		var height := player.position.y
		Input.action_press("jump")
		await frames(3)
		Input.action_release("jump")
		player.rotation.y = PI*.5
		await frames(11)
		check(player.position.y>height+.15 and interaction.held_object==item,"jump and turn retain product")
		await frames(85)
		var d := measure(item,surface)
		check(player.is_on_floor() and d.abs()[d.abs().max_axis_index()]<.035,"settle after jump and turn")
