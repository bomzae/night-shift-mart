extends "res://tests/prompt14_14_products.gd"
func run_checks() -> void:
	await starter_main()
	staff = player.get_node("Staff")
	player.position = Vector3(0,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	await frames(8)
	var data := {}
	for key in [&"detergent",&"shampoo",&"toilet_paper",&"frying_pan"]:
		var item := make_item(key)
		await place(item,interaction.camera.global_position+Vector3.FORWARD*1.8)
		interaction.toggle_grab()
		await frames(95)
		var planes := []
		var cam: Camera3D = interaction.camera
		var sleeves: StaffHands = cam.get_node("WorkSleeves")
		var rel: Transform3D = item.global_transform.affine_inverse()
		for obj: MeshInstance3D in [staff.find_child("L Hand",true,false),staff.find_child("R Hand",true,false),sleeves.hands[0],sleeves.hands[1],sleeves.sleeves[0],sleeves.sleeves[1]]:
			var projection := obj in sleeves.hands or obj in sleeves.sleeves
			for i in obj.mesh.get_surface_count():
				var mat = obj.get_active_material(i)
				var col: Color = mat.get_shader_parameter("cloth") if projection else mat.albedo_color
				var surface := obj.mesh.surface_get_arrays(i)
				var verts := []
				for point: Vector3 in surface[Mesh.ARRAY_VERTEX]:
					var v: Vector3 = rel*obj.to_global(point)
					verts.append([v.x,-v.z,v.y])
				planes.append([projection,col.to_html(false),verts,Array(surface[Mesh.ARRAY_INDEX])])
		var eye := rel*cam.global_position
		var back := rel.basis*cam.global_basis.z
		data[key]=[planes,[eye.x,-eye.z,eye.y],[back.x,-back.z,back.y],cam.fov]
		interaction.drop_held(true)
		item.queue_free()
		await frames(3)
	var file := FileAccess.open("res://.godot/home_contacts.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	main.queue_free()
	await frames(4)
	quit()
