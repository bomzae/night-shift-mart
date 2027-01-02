extends "res://tests/prompt14_12_1_carry.gd"

const ORIGINAL := [&"can", &"milk", &"cereal", &"chips", &"watermelon"]
const PANTRY := [&"glass_drink", &"juice", &"bread", &"instant_noodles", &"cooking_oil", &"rice_bag"]
const HOUSEHOLD := [&"detergent", &"shampoo", &"toilet_paper", &"frying_pan"]
const APPLIANCES := [&"tv", &"microwave", &"vacuum_cleaner"]
const PRINTED := ORIGINAL + PANTRY + HOUSEHOLD + APPLIANCES

func run_checks() -> void:
	await starter_main()
	check(ProductCatalog.ids().size()==PRINTED.size() and PRINTED.all(func(id): return id in ProductCatalog.ids()), "all active IDs covered")
	var legacy_count := 0
	var meshes := {}
	var grips := {}
	var counts := {}
	var inks: Dictionary[String, BaseMaterial3D] = {}
	for item: GrabbableBody in mart.get_node("Products").get_children():
		var key := item.product_type
		var grip: MeshInstance3D = item.get_node("Mesh")
		var art := grip.get_node_or_null("Package") as MeshInstance3D
		if key not in PRINTED:
			check(false, "unexpected non-catalog item in starter "+key)
			legacy_count += 1
			check(art == null and grip.layers == 1 and grip.material_override.albedo_color == item.tint, "unchanged "+key)
			continue
		check(art != null and art.is_visible_in_tree() and art.layers == 1 and grip.layers == 0, "one render "+key)
		if art == null: continue
		var data := item.definition
		if key in APPLIANCES:
			var hit_box: BoxShape3D = item.get_node("CollisionShape3D").shape
			check(hit_box.size == data.size and grip.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and
				art.mesh.get_aabb().size.y <= data.size.y+.002, "appliance dimensions and no primitive shadow "+key)
		var old := data.mesh()
		var collider: Shape3D = item.get_node("CollisionShape3D").shape
		check(grip.mesh.get_class() == old.get_class() and grip.get_aabb().is_equal_approx(old.get_aabb()), "carry bounds "+key)
		check(collider.get_class() == data.collision_shape().get_class() and item.get_shape_owners().size() == 1 and
			is_equal_approx(item.mass, data.weight) and item.price == data.price and item.carry_radius == data.carry_radius, "physics & data "+key)
		check(art.transform == Transform3D.IDENTITY and art.mesh.get_surface_count() == 1 and
			art.get_child_count() == 0 and art.material_override == null, "single local surface "+key)
		if not meshes.has(key):
			meshes[key] = art.mesh
			grips[key] = grip.mesh
			var bounds := art.get_aabb()
			var size := data.size
			print("MASS %.10f expected %.10f"%[item.mass, data.weight])
			print("MODEL ", key, " ", bounds, " collider=", size, " triangles=", art.mesh.surface_get_array_index_len(0)/3)
			check(absf(bounds.position.y+size.y*.5)<.005 and bounds.end.y < size.y*.5+(.052 if key==&"watermelon" else .01) and
				bounds.size.x <= size.x+.002 and bounds.size.z <= size.z+.002 and
				bounds.size.x > size.x*.79 and bounds.size.z > size.z*.87, "grounded at physical scale "+key)
		var group := "original" if key in ORIGINAL else ("pantry" if key in PANTRY else "household")
		if key in APPLIANCES: group = "appliances"
		if not inks.has(group): inks[group] = art.mesh.surface_get_material(0)
		var ink := inks[group]
		check(ink != null and ink == art.mesh.surface_get_material(0) and meshes[key] == art.mesh and grips[key] == grip.mesh, "shared "+key)
		counts[key] = counts.get(key,0)+1
	for key in PRINTED:
		check(counts.get(key,0) >= 2,"multiple starter instances "+key)
	check(inks.size() == 4, "four product libraries")
	for pair in [["original","pantry"], ["pantry","household"], ["original","household"],
		["appliances","original"], ["appliances","pantry"], ["appliances","household"]]:
		var a := inks[pair[0]]
		var b := inks[pair[1]]
		check(a != b and a.albedo_texture != b.albedo_texture, "independent print sheets "+str(pair))
	for group in inks:
		var ink := inks[group]
		check(ink != null and ink.albedo_texture != null and ink.albedo_texture.get_size() == Vector2(2048,1024) and
			ink.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and ink.roughness > .8, "one opaque matte atlas "+group)
	var total := 0
	for key in counts: total += counts[key]
	check(legacy_count == 0 and total == 131, "all 131 starter products use printed models")
	# Explicitly loading an old product must still give it a visible representation.
	var old_product: GrabbableBody = load(ProductCatalog.find(&"appliance").scene_path).instantiate()
	mart.get_node("Products").add_child(old_product)
	var old_mesh := old_product.get_node("Mesh") as MeshInstance3D
	check(old_product.definition.legacy and not old_mesh.has_node("Package") and old_mesh.layers==1 and
		old_mesh.material_override.albedo_color==old_product.tint, "explicit appliance compatibility")
	old_product.queue_free()
	print("STARTER ", counts," active=",total," legacy=",legacy_count)
	await check_gloves()
	main.queue_free()
	await frames(4)
	quit(1 if failures else 0)

# Distance from the external glove's vertices to the actual printed triangles,
# independent of the analytic hand-placement envelope. Edges include the folds.
func surface_distance(hand: MeshInstance3D, art: MeshInstance3D) -> float:
	var faces := art.mesh.get_faces()
	var relative := art.global_transform.affine_inverse()*hand.global_transform
	var best := INF
	for i in hand.mesh.get_surface_count():
		for vertex: Vector3 in hand.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			var p := relative*vertex
			for start in range(0,faces.size(),3):
				var a := faces[start]
				var b := faces[start+1]
				var c := faces[start+2]
				var plane := Plane(a,b,c)
				if absf(plane.distance_to(p)) >= best: continue
				var projection := plane.project(p)
				var ab := (b-a).cross(projection-a).dot(plane.normal)
				var bc := (c-b).cross(projection-b).dot(plane.normal)
				var ca := (a-c).cross(projection-c).dot(plane.normal)
				if minf(ab,minf(bc,ca)) >= 0 or maxf(ab,maxf(bc,ca)) <= 0:
					best = minf(best,p.distance_to(projection))
				else:
					best = minf(best,p.distance_to(Geometry3D.get_closest_point_to_segment(p,a,b)))
					best = minf(best,p.distance_to(Geometry3D.get_closest_point_to_segment(p,b,c)))
					best = minf(best,p.distance_to(Geometry3D.get_closest_point_to_segment(p,c,a)))
	return best

func check_gloves() -> void:
	staff = player.get_node("Staff")
	player.position = Vector3(0,.01,23)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	await frames(8)
	for key in PRINTED:
		var item := make_item(key)
		await place(item,interaction.camera.global_position+Vector3.FORWARD*1.8)
		interaction.toggle_grab()
		await frames(95)
		check(interaction.held_object==item and not item.freeze,"physical hold "+key)
		var distances := Vector2()
		for i in 2:
			var hand := staff.find_child(["L Hand","R Hand"][i],true,false) as MeshInstance3D
			distances[i] = surface_distance(hand,item.get_node("Mesh/Package"))
		check(distances[distances.max_axis_index()] < .025, "both gloves within 25 mm of printed surface "+key)
		print("GLOVES ",key," surface=",distances," physical=",measure(item,item.get_node("Mesh")))
		interaction.drop_held(true)
		item.queue_free()
		await frames(3)
