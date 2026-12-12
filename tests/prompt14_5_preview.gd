extends "res://tests/fixture_customer_preview.gd"

# Reference landmarks run from x=484 to 966 across the fists, y=147 to 997 in height.
# Compare rendered geometry to that silhouette independently of the physical capsule.
const REFERENCE_SPAN_RATIO := 482.0 / 850.0
const SILHOUETTE_TOLERANCE := 0.05

func _init() -> void:
	output_dir = "res://artifacts/prompt14_5/godot"

func _check_revision(customer: Node3D, _box: AABB) -> void:
	var parts := customer.find_children("*", "MeshInstance3D", true, false)
	var bounds := _vertex_bounds(parts)
	var ratio := bounds.size.x / bounds.size.y
	_check(absf(bounds.size.y - 1.65) < 0.06, "Customer keeps standing height at gameplay scale")
	_check(absf(bounds.position.y) < 0.015, "Soles meet the floor at the character origin")
	_check(absf(ratio - REFERENCE_SPAN_RATIO) < SILHOUETTE_TOLERANCE, "Fist span / height matches Direction B; measured %.3f" % ratio)
	_check(customer.find_children("*", "CollisionObject3D", true, false).is_empty(), "Imported model contains no physics bodies or areas")
	_check(customer.find_children("*", "Camera3D", true, false).is_empty() and customer.find_children("*", "Light3D", true, false).is_empty(), "Studio camera and lights stayed outside the game GLB")
	var all_opaque := true
	for part in parts:
		var mesh_instance := part as MeshInstance3D
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as BaseMaterial3D
			if material == null or material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				all_opaque = false
	_check(all_opaque, "All imported character surfaces are opaque")
	var head := _one_part(customer, "Head | Cut cheeks")
	var hair := _one_part(customer, "Hair | Swept awning")
	var tuft := _one_part(customer, "Hair | Side flick")
	# The carton turns towards the aisle. Measure its thickness along the
	# carton's own axes, independently of the projected span above.
	var torso := _one_part(customer, "Torso | Folded citrus carton", true)
	var shoe := _one_part(customer, "R Shoe | Sloping upper", true)
	if head.has_volume() and hair.has_volume() and tuft.has_volume():
		_check(head.size.x > head.size.z * 1.4, "Head has a broad front and a shallow side profile")
		_check(hair.size.x > head.size.x * 1.1, "Fringe projects beyond the cheeks")
		_check(tuft.end.y > hair.end.y and absf(tuft.get_center().x - hair.get_center().x) > head.size.x * 0.10, "Crown lock rises off-center from the swept hair")
	if torso.has_volume():
		_check(torso.size.x > torso.size.z * 1.6, "Carton front is substantially broader than its side")
	if shoe.has_volume():
		_check(shoe.size.x > shoe.size.y * 1.5, "Broad shoe upper has a low instep")
	print("14.5 actual vertices: extent=", bounds.size, " floor=", bounds.position.y, " span/height=", ratio, " head=", head.size, " hair=", hair.size, " torso=", torso.size, " shoe=", shoe.size)

func _one_part(customer: Node3D, name_pattern: String, local_axes := false) -> AABB:
	var parts := customer.find_children(name_pattern, "MeshInstance3D", true, false)
	_check(parts.size() == 1, "One mesh for " + name_pattern)
	return _vertex_bounds(parts, local_axes)

func _vertex_bounds(parts: Array[Node], local_axes := false) -> AABB:
	# Using the vertices avoids including empty corners of a rotated local AABB.
	var result := AABB()
	var first := true
	for part in parts:
		var mesh_instance := part as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var transform := mesh_instance.global_transform
		if local_axes:
			transform = Transform3D(Basis.from_scale(transform.basis.get_scale().abs()), Vector3.ZERO)
		for surface in mesh_instance.mesh.get_surface_count():
			var arrays := mesh_instance.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var point := transform * vertex
				if first:
					result = AABB(point, Vector3.ZERO)
					first = false
				else:
					result = result.expand(point)
	return result
