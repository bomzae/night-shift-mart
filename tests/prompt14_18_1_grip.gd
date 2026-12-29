extends "res://tests/prompt14_14_products.gd"
## Repeat the QA-1418 trajectory, using the independent printed-triangle
## measurement from 14.14. Also pick up tilted products and turn the other way.
const STAGES := ["front","yaw135","down","up","crouch"]
var trace: FileAccess
var samples: Array[PackedVector3Array] = []

func run_checks() -> void:
	await starter_main()
	staff = player.get_node("Staff")
	for side in ["L Hand","R Hand"]:
		var hand := staff.find_child(side,true,false) as MeshInstance3D
		var vertices := PackedVector3Array()
		for index in hand.mesh.get_surface_count():
			for v in hand.mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]:
				if not vertices.has(v): vertices.append(v)
		samples.append(vertices)
	if "--trace" in OS.get_cmdline_user_args():
		trace = FileAccess.open("res://.godot/hand_samples.bin",FileAccess.WRITE)
	for variant in 2:
		for key in ProductCatalog.ids():
			await test_grip(key,variant)
	if trace: trace.close()
	main.queue_free()
	await frames(4)
	print("Grip tests completed, failures=",failures)
	quit(1 if failures else 0)

func test_grip(key: StringName, variant: int) -> void:
	player.position = Vector3(0,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await frames(10)
	var item := make_item(key)
	await place(item,interaction.camera.global_position + Vector3.FORWARD*1.8)
	if variant:
		item.rotation_degrees = Vector3(31,-73,22)
		await frames(1)
	interaction.toggle_grab()
	var art := item.get_node("Mesh/Package") as MeshInstance3D
	if trace:
		var faces := art.mesh.get_faces()
		trace.store_line(JSON.stringify([key,variant,faces.size(),samples[0].size(),samples[1].size()]))
		trace.store_buffer(faces.to_byte_array())
	for stage in (STAGES if not variant else ["reverse"]):
		match stage:
			"yaw135": player.rotation.y += PI*.75
			"down": player.head.rotation.x = -.9
			"up": player.head.rotation.x = .9
			"crouch":
				player.head.rotation.x = 0
				Input.action_press("crouch")
			"reverse":
				await frames(42)
				player.rotation.y = -PI*.75
				Input.action_press("jump")
				Input.action_press("move_forward")
		for tick in 180:
			await frames(1)
			if variant and tick == 3: Input.action_release("jump")
			if variant and tick == 22: Input.action_release("move_forward")
			if trace:
				for i in 2:
					var rel := art.global_transform.affine_inverse()*staff._mitts[i].global_transform
					trace.store_buffer((rel*samples[i]).to_byte_array())
		var d := Vector2()
		var shift := 0.0
		for i in 2:
			var hand := staff.find_child(["L Hand","R Hand"][i],true,false) as MeshInstance3D
			d[i] = surface_distance(hand,art)
			shift = maxf(shift,staff._arms[i].position.distance_to(staff._sockets[i]))
		var label: String = String(key)+" "+stage
		print("SURFACE ",label," ",d," shift=",shift," speed=",item.linear_velocity.length()," degrees=",item.rotation_degrees)
		check(interaction.held_object==item and not item.freeze and item.linear_velocity.length()<.05 and
			art.global_transform.is_equal_approx(item.global_transform),label+" physical pose and registration")
		check(player.crouched==(stage=="crouch") and player.is_on_floor(),label+" stance")
		check(maxf(d.x,d.y) < .025 and shift <= .11601,label+" gloves within 25 mm without extending arms")
	Input.action_release("crouch")
	interaction.drop_held(true)
	item.queue_free()
	await frames(4)
