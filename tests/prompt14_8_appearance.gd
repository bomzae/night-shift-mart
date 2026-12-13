extends "res://tests/fixture13_7.gd"
## Exercise the actual spawn path, imported surfaces and mesh vertices for every stocked look.

const START := Vector3(0, 0.001, 24)
const LIBRARY := "res://assets/characters/normal_customer/textures/wardrobe_prints.png"
const FIELDS := ["hair", "face", "body", "garment", "accessory"]
var meshes_seen := {}
var shared_prints := {}
var reference_low := Vector2.ZERO
var width_range := Vector2(INF, -INF)

func run_checks() -> void:
	await starter_main()
	var catalog: Dictionary = CustomerAppearance.PRESETS
	var distinct := {}
	for field in FIELDS:
		distinct[field] = {}
	var prints := {}
	var cross_styles := {}
	for id: StringName in catalog:
		for field in FIELDS:
			distinct[field][catalog[id][field]] = true
		var buyer := spawn_look({"appearance_preset": id})
		check(is_instance_valid(buyer) and buyer._normal_motion.appearance_preset == id, "%s appears through the Main customer manager" % id)
		if not is_instance_valid(buyer): continue
		var motion := buyer._normal_motion
		var visible := displayed_parts(motion)
		check_dressed_parts(visible, catalog[id], id)
		var geometry := mesh_points(visible)
		var bounds := measure(geometry, buyer.global_transform)
		width_range = Vector2(minf(width_range.x, bounds.size.x), maxf(width_range.y, bounds.size.x))
		check(absf(bounds.position.y) < 0.012 and bounds.end.y > 1.43 and bounds.end.y < 1.69,
			"%s stands on its soles at ordinary customer scale" % id)
		var capsule := buyer.get_node("BodyCollision").shape as CapsuleShape3D
		check(is_equal_approx(capsule.height, 1.65) and is_equal_approx(capsule.radius, 0.32)
			and motion.find_children("*", "CollisionObject3D", true, false).is_empty()
			and motion.find_children("*", "CollisionShape3D", true, false).is_empty(), "%s only uses the original gameplay capsule" % id)
		var torso := motion.find_child("Torso | Folded citrus carton", true, false) as MeshInstance3D
		var fabric := torso.get_active_material(1) as BaseMaterial3D
		check(fabric != null and fabric.albedo_texture != null, "%s has a textured shirt front" % id)
		if fabric != null and fabric.albedo_texture != null:
			var garment: String = catalog[id].garment
			if shared_prints.has(garment):
				check(fabric == shared_prints[garment], "%s reuses its shirt material on another customer" % id)
			shared_prints[garment] = fabric
			prints[fabric.albedo_texture.get_rid()] = true
			if catalog[id].garment != &"citrus":
				var cell := (fabric.uv1_offset * Vector3(3, 2, 1)).round()
				cross_styles[catalog[id].garment] = cell
				check(fabric.albedo_texture.resource_path == LIBRARY and fabric.uv1_scale.is_equal_approx(Vector3(0.5, 0.5, 1)),
					"%s samples the common wardrobe atlas with the carton's Print UV" % id)
		for side in ["L", "R"]:
			var pupil := motion.find_child(side + " Eye | Pupil", true, false) as MeshInstance3D
			check(eye_clear(buyer, pupil, visible), "%s %s eye stays visible through its hairstyle, facial detail and accessories" % [id, side])
		check_shareable_parts(visible, id)
		check_motion(motion, id)
		check(motion.appearance_preset == id, "%s keeps its look across Walk, Blink and Idle" % id)
		check_fall(buyer, geometry, id)
		manager.remove_customer(buyer)
		await frames(2)
	check(catalog.size() >= 8 and distinct.hair.size() >= 7 and distinct.face.size() >= 3 and distinct.body.size() >= 3
		and distinct.garment.size() >= 6 and distinct.accessory.size() >= 5, "the selectable looks cover the required parts, body fits, prints and accessories")
	var cells := []
	for value in cross_styles.values():
		if value not in cells: cells.append(value)
	check(cells.size() == 6 and prints.size() == 2, "six different shirt panels share one new atlas alongside the approved original")
	await check_spawn_selection(catalog.size())
	var baseline := await crossing(&"approved", &"approved")
	var mixed := await crossing(&"granola", &"dairy")
	check(absf(mixed.x - baseline.x) < 0.02 and mixed.y <= baseline.y + 2,
		"mixed customers pass with the existing motor separation and comparable cheek overlap")
	print("VARIETY_CROSSING closest_capsule_centres_m/overlap_ticks approved=", baseline, " mixed=", mixed)
	print("VARIETY_RANGE visible_width_m=", width_range, " texture_atlases=", prints.size(), " meshes_reused_by_name=", meshes_seen.size())
	print("Prompt 14.8 appearance completed; failures: ", failures)
	quit(1 if failures else 0)

func spawn_look(options: Dictionary) -> BasicCustomer:
	options["position"] = START
	var buyer := manager.spawn_customer([&"can"], null, options)
	if buyer != null:
		buyer.set_physics_process(false)
	return buyer

func displayed_parts(root_node: Node3D) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	for part: MeshInstance3D in root_node.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree(): parts.append(part)
	return parts

func mesh_points(parts: Array[MeshInstance3D]) -> Dictionary:
	var result := {}
	for part in parts:
		var points := PackedVector3Array()
		for surface in part.mesh.get_surface_count():
			points.append_array(part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
		result[part] = points
	return result

func measure(geometry: Dictionary, relative_to: Transform3D) -> AABB:
	var low := Vector3(INF, INF, INF)
	var high := -low
	var to_local_space := relative_to.affine_inverse()
	for part: MeshInstance3D in geometry:
		var transform := to_local_space * part.global_transform
		for vertex: Vector3 in geometry[part]:
			var point := transform * vertex
			low = low.min(point)
			high = high.max(point)
	return AABB(low, high - low)

func eye_clear(buyer: BasicCustomer, pupil: MeshInstance3D, parts: Array[MeshInstance3D]) -> bool:
	if pupil == null or not pupil.is_visible_in_tree(): return false
	# Test only up to the front of the pupil. The head and white directly behind it are intentional.
	var end := pupil.to_global(pupil.get_aabb().get_center()) - buyer.global_basis.z * 0.003
	var start := end - buyer.global_basis.z
	for part in parts:
		if "Eye |" in String(part.name): continue
		var a := part.to_local(start)
		var b := part.to_local(end)
		if part.get_aabb().intersects_segment(a, b) == null: continue
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			if Geometry3D.segment_intersects_triangle(a, b, faces[i], faces[i + 1], faces[i + 2]) != null:
				print("EYE_OCCLUSION ", pupil.name, " by ", part.name)
				return false
	return true

func check_shareable_parts(parts: Array[MeshInstance3D], id: StringName) -> void:
	var shared := true
	for part in parts:
		if meshes_seen.has(part.name):
			shared = shared and meshes_seen[part.name] == part.mesh.get_rid()
		else:
			meshes_seen[part.name] = part.mesh.get_rid()
	check(shared, "%s reuses corresponding imported meshes across shoppers" % id)

func check_dressed_parts(parts: Array[MeshInstance3D], style: Dictionary, id: StringName) -> void:
	var hair_found := false
	var accessory_found := false
	var face_found := false
	var extra := false
	for mesh in parts:
		var label := String(mesh.name)
		if label.begins_with("Hair"):
			hair_found = true
			extra = extra or not (label.begins_with("Hair |") if style.hair == "approved" else label == "Hair" + str(style.hair).capitalize())
		if label.begins_with("Face"):
			face_found = true
			extra = extra or label != "Face" + str(style.face).capitalize()
		if label in ["Backpack", "Hat", "Glasses"] or label.begins_with("Accessory |"):
			accessory_found = true
			extra = extra or not (label.begins_with("Accessory |") if style.accessory == "tote" else label == str(style.accessory).capitalize())
		if label == "Head | Cut cheeks":
			var skin := mesh.get_active_material(0) as BaseMaterial3D
			check(skin != null and skin.albedo_color.to_html(false) == (style.skin as Color).to_html(false), "%s displays its specified skin swatch" % id)
		if label.begins_with("Torso |"):
			var width := mesh.scale.x
			var fit_ok := (width < .95 if style.body == "slim" else (width > 1.05 if style.body == "stout" else absf(width - 1.0) < .01))
			check(fit_ok, "%s fits the selected garment cut to the torso" % id)
	check(not extra and hair_found == (style.hair != "none") and accessory_found == (style.accessory != "none")
		and face_found == (style.face != "classic"), "%s displays exactly its selected optional head and accessory parts" % id)

func check_motion(motion: NormalCustomerMotion, id: StringName) -> void:
	var foot := motion.find_child("L Sole", true, false) as MeshInstance3D
	var eye := motion.find_child("R Eye | Ivory", true, false) as MeshInstance3D
	var chest := motion.find_child("Torso | Folded citrus carton", true, false) as MeshInstance3D
	var foot_z := Vector2(INF, -INF)
	var min_aperture := INF
	var rest_aperture := eye.global_basis.get_scale().y
	var pack := motion.find_child("Backpack", true, false) as MeshInstance3D
	var left_hand := motion.find_child("L Hand", true, false) as MeshInstance3D
	var right_hand := motion.find_child("R Hand", true, false) as MeshInstance3D
	var pack_touches_hand := false
	motion._until_blink = 0.3
	for tick in 66:
		motion.advance_motion(2.2, 1.0 / 60.0)
		if pack != null and not pack_touches_hand:
			pack_touches_hand = surfaces_cross(left_hand, pack) or surfaces_cross(right_hand, pack)
		var z := motion.to_local(foot.to_global(foot.get_aabb().get_center())).z
		foot_z = Vector2(minf(foot_z.x, z), maxf(foot_z.y, z))
		min_aperture = minf(min_aperture, eye.global_basis.get_scale().y)
	check(foot_z.y - foot_z.x > 0.25 and motion.locomotion_player.current_animation == &"Walk", "%s uses the shared planted gait" % id)
	check(min_aperture < .15 * rest_aperture and absf(eye.global_basis.get_scale().y / rest_aperture - 1) < .02, "%s closes and reopens its eyes while walking" % id)
	if pack != null:
		check(not pack_touches_hand, "%s backpack and straps clear both swinging hands" % id)
	var height := Vector2(INF, -INF)
	for tick in 150:
		motion.advance_motion(0, 1.0 / 60.0)
		if tick < 25: continue
		var y := chest.to_global(chest.get_aabb().get_center()).y
		height = Vector2(minf(height.x, y), maxf(height.y, y))
	check(motion.locomotion_player.current_animation == &"Idle" and height.y - height.x > 0.001, "%s breathes in the stationary pose" % id)

func surfaces_cross(hand: MeshInstance3D, accessory: MeshInstance3D) -> bool:
	if not (hand.global_transform * hand.get_aabb()).intersects(accessory.global_transform * accessory.get_aabb()): return false
	var hand_triangles := (accessory.global_transform.affine_inverse() * hand.global_transform) * hand.mesh.get_faces()
	var accessory_triangles := accessory.mesh.get_faces()
	for i in range(0, hand_triangles.size(), 3):
		var a := hand_triangles[i]
		var b := hand_triangles[i+1]
		var c := hand_triangles[i+2]
		var area := AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.0001)
		for j in range(0, accessory_triangles.size(), 3):
			var p := accessory_triangles[j]
			var q := accessory_triangles[j+1]
			var r := accessory_triangles[j+2]
			if not area.intersects(AABB(p, Vector3.ZERO).expand(q).expand(r)): continue
			if triangle_edges_cross(a, b, c, p, q, r) or triangle_edges_cross(p, q, r, a, b, c): return true
	return false

func triangle_edges_cross(a: Vector3, b: Vector3, c: Vector3, p: Vector3, q: Vector3, r: Vector3) -> bool:
	return Geometry3D.segment_intersects_triangle(a, b, p, q, r) != null or Geometry3D.segment_intersects_triangle(b, c, p, q, r) != null or Geometry3D.segment_intersects_triangle(c, a, p, q, r) != null

func check_fall(buyer: BasicCustomer, geometry: Dictionary, id: StringName) -> void:
	buyer.knockdown.try_start(Vector3.RIGHT)
	var lowest := Vector2(INF, INF)
	for tick in 95:
		if buyer.knockdown.tick(1.0 / 60.0):
			var height := measure(geometry, buyer.global_transform).position.y
			lowest.x = minf(lowest.x, height)
			if buyer.knockdown.phase == KnockdownState.Phase.DOWN:
				lowest.y = minf(lowest.y, height)
	if id == &"approved": reference_low = lowest
	print("VARIETY_FALL ", id, " min/down=", lowest)
	check(lowest.x >= reference_low.x - .01 and lowest.y >= reference_low.y - .01 and buyer.knockdown.phase == KnockdownState.Phase.IMMUNE,
		"%s recovers with the original knockdown and stays within 1 cm of the approved floor envelope" % id)

func check_spawn_selection(count: int) -> void:
	var cycle := {}
	for i in count:
		var buyer := spawn_look({})
		if buyer == null:
			check(false, "unforced Main spawn succeeds")
			return
		cycle[buyer._normal_motion.appearance_preset] = true
		manager.remove_customer(buyer)
		await frames(2)
	check(cycle.size() == count, "ordinary spawns use the complete shuffled collection before repeating")
	var seeded_looks := []
	for i in 2:
		var buyer := spawn_look({"appearance_seed": 431})
		if buyer == null: return
		seeded_looks.append(buyer._normal_motion.appearance_preset)
		manager.remove_customer(buyer)
		await frames(2)
	check(seeded_looks[0] == seeded_looks[1], "independent repeat spawns reproduce the same appearance seed")

func crossing(first_id: StringName, second_id: StringName) -> Vector2:
	var a := manager.spawn_customer([&"can"], null, {"appearance_preset": first_id, "position": Vector3(-0.08, 0.01, 18)})
	var b := manager.spawn_customer([&"milk"], null, {"appearance_preset": second_id, "position": Vector3(0.08, 0.01, 22)})
	if a == null or b == null:
		check(false, "two shoppers enter the crossing aisle")
		return Vector2(INF, INF)
	a.waypoints = [Vector3(-0.08, .01, 22)]
	b.waypoints = [Vector3(0.08, .01, 18)]
	var head_a := a._mesh.find_child("Head | Cut cheeks", true, false) as MeshInstance3D
	var head_b := b._mesh.find_child("Head | Cut cheeks", true, false) as MeshInstance3D
	var near := INF
	var overlap := 0
	for tick in 108:
		await frames(1)
		var gap := a.global_position.distance_to(b.global_position)
		near = minf(near, gap)
		if gap > 0.85: continue
		var witness := head_a.to_global(head_a.get_aabb().get_center()).lerp(head_b.to_global(head_b.get_aabb().get_center()), .5)
		if inside_cheeks(head_a, witness) and inside_cheeks(head_b, witness): overlap += 1
	check(a.position.z > b.position.z, "%s and %s physically pass under their own movement" % [first_id, second_id])
	manager.remove_customer(a)
	manager.remove_customer(b)
	await frames(2)
	return Vector2(near, overlap)

func inside_cheeks(head: MeshInstance3D, world_point: Vector3) -> bool:
	var p := head.to_local(world_point)
	var ray_end := p + Vector3(1.74, 0.31, 0.27)
	var faces := head.mesh.get_faces()
	var hits := 0
	for i in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(p, ray_end, faces[i], faces[i+1], faces[i+2]) != null: hits += 1
	return hits % 2 == 1
