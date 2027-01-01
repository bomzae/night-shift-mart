extends "res://tests/prompt14_14_film.gd"
# Supplementary audit for a centered narrow aisle, a wall, actual stocked
# shelves, and releases. Record the hands only until release, never in flight.
func barrier(pos: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	mart.add_child(wall)
	wall.position = pos
	var solid := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	solid.shape = box
	wall.add_child(solid)
	return wall

func run_checks() -> void:
	var release_near := "--release-near" in OS.get_cmdline_user_args()
	var modes := ["wall","drop","throw","shelf","narrow"]
	if release_near: modes = ["wall_drop","wall_throw","shelf_drop","shelf_throw"]
	var raw := FileAccess.open("res://.godot/near.bin" if release_near else "res://.godot/limits.bin",FileAccess.WRITE)
	for key in ["frying_pan","tv","bread","rice_bag"]:
		for mode: String in modes:
			var at_shelf := mode.begins_with("shelf")
			await starter_main()
			staff = player.get_node("Staff")
			var item: RigidBody3D
			if at_shelf:
				var shelf: StockShelf = mart.get_node("Shelves/"+ProductCatalog.find(key).shelf_name)
				item = shelf.stocked_objects[0]
				player.position = shelf.to_global(Vector3(shelf.to_local(item.position).x,.01,1.5))
				player.rotation.y = shelf.rotation.y
				await frames(4)
				player._set_stance(true)
				await frames(2)
				interaction.camera.look_at(item.position)
				await press("grab")
				await frames(90)
			else:
				player.position = Vector3(0,.01,23)
				player.rotation = Vector3.ZERO
				player.head.rotation = Vector3.ZERO
				await frames(8)
				item = make_item(key)
				await place(item,interaction.camera.global_position+Vector3.FORWARD*1.8)
				await press("grab")
				await frames(180)
			if interaction.held_object != item:
				check(false, "MISS "+key+" "+mode+" actual "+str(interaction.held_object))
				continue
			var walls: Array[StaticBody3D] = []
			if mode == "narrow":
				for side in [-1,1]:
					walls.append(barrier(Vector3(item.position.x+side*.69,1,item.position.z),Vector3(.12,2,5)))
			if mode.begins_with("wall"): walls.append(barrier(item.position+Vector3.FORWARD*.68,Vector3(4,2,.16)))
			if not at_shelf: await frames(3)
			var start := player.rotation.y
			var art: MeshInstance3D = item.get_node("Mesh/Package")
			var faces := art.mesh.get_faces()
			var length := 240
			if mode.ends_with("drop") or mode.ends_with("throw"): length = 48 if at_shelf else 8
			raw.store_line(JSON.stringify([key,mode,length,faces.size(),staff._samples[0].size(),staff._samples[1].size()]))
			raw.store_buffer(faces.to_byte_array())
			var blocked := 0
			var overlap := 0
			var dep := 0.0
			var velocity := 0.0
			var dims: Vector3 = item.definition.size
			var bounds := AABB(-dims*.5,dims)
			var q := PhysicsShapeQueryParameters3D.new()
			var solid := item.get_node("CollisionShape3D") as CollisionShape3D
			q.shape = solid.shape.duplicate()
			q.exclude = [item.get_rid(),player.get_rid()]
			if q.shape is BoxShape3D: q.shape.size *= .96
			for tick in 240:
				var turn := 24 if at_shelf else 16
				if tick < turn: player.rotation.y = start+PI*.75*smoothstep(0,turn,tick+1)
				elif tick < 3*turn: player.rotation.y = start+lerpf(PI*.75,-PI*.75,smoothstep(turn,3*turn,tick+1))
				if tick == length and mode.ends_with("drop"): interaction.drop_held(true)
				if tick == length and mode.ends_with("throw"): interaction.throw_held(.67)
				await frames(1)
				if tick >= length:
					if tick == length: check(interaction.held_object==null and item.holder==null, "released "+key+" "+mode)
					if is_instance_valid(item): velocity = maxf(velocity,item.linear_velocity.length())
					continue
				if interaction.hold_obstructed: blocked += 1
				if interaction.held_object != item: check(false, "UNEXPECTED RELEASE "+key+" "+mode+" "+str(tick))
				for i in 2:
					var local := art.global_transform.affine_inverse()*staff._mitts[i].global_transform
					raw.store_buffer((local*staff._samples[i]).to_byte_array())
				if walls:
					q.transform = solid.global_transform
					for hit in mart.get_world_3d().direct_space_state.intersect_shape(q,16):
						if hit.collider in walls:
							overlap += 1
							break
					if mode=="narrow":
						for i in 8:
							var p: Vector3 = item.to_global(bounds.get_endpoint(i))
							dep = maxf(dep, absf(p.x)-.63)
			print("LIMIT ",key," ",mode," blocked=",blocked," overlap=",overlap," depth=",dep," speed_after=",velocity)
	raw.close()
	print("completed clearance")
	quit(1 if failures else 0)
