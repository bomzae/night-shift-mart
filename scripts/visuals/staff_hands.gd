class_name StaffHands
extends Node3D
## First-person projection. Points come from the ACTUAL rigid body, including lag
## and rotation, never the unobstructed hold goal. No query, collider or input.
var sleeves: Array[MeshInstance3D] = []
var hands: Array[MeshInstance3D] = []
# Both camera projections use the same side of the physical object.
var grip_right := Vector3.ZERO
var contacts: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _last := [Vector3.ZERO, Vector3.ZERO]
var _clock := 0.0
var _last_size := [.79,.79]
const LIGHT := preload("res://scripts/visuals/staff_sleeve.gdshader")

func setup(camera: Camera3D, style: Dictionary) -> void:
	name = "WorkSleeves"
	# A shallow view model inside the capsule keeps sleeves clear of walls.
	# Scale around the eye, preserving every projected contact.
	scale = Vector3.ONE * .38
	camera.add_child(self)
	var palette := {}
	for i in 2:
		var arm := Node3D.new()
		arm.name = "Left" if i == 0 else "Right"
		add_child(arm)
		sleeves.append(StaffUniform.part(arm,&"Sleeve"))
		hands.append(StaffUniform.part(arm,&"Grip"))
		for piece: MeshInstance3D in [sleeves[i], hands[i]]:
			StaffUniform.tint(piece,style)
			for surface in piece.mesh.get_surface_count():
				var base := piece.get_active_material(surface) as StandardMaterial3D
				if not palette.has(base):
					var paint := ShaderMaterial.new()
					paint.shader = LIGHT
					paint.set_shader_parameter("cloth",base.albedo_color)
					palette[base] = paint
				piece.set_surface_override_material(surface,palette[base])
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.layers = 1 << (StaffUniform.HAND_LAYER-1)

func contact_point(item: RigidBody3D, side: float, eye: Basis) -> Vector3:
	if item is ShoppingCart:
		var handle := item.get_node("Handle") as Node3D
		var sign_x := signf(handle.global_basis.x.dot(eye.x))
		return handle.to_global(Vector3(side * sign_x * .30, .063, .077))
	if item is WeaponBody:
		return item.to_global(Vector3(0,0,item.weapon.shaft_size.z * (.365 if side>0 else .246)))
	if item is Mop:
		return item.to_global(Vector3(0,.15 if side>0 else -.12,0))
	if item is FireExtinguisher:
		return item.to_global(Vector3(.108,.18,.131) if side>0 else Vector3(-.128,.103,.114))
	var mesh := item.get_node_or_null("Mesh") as MeshInstance3D
	if not mesh:
		return item.global_position + eye * Vector3(side*.21,-.12,.1)
	var bounds := mesh.get_aabb()
	# Intersect a palm direction with a rotated package in its own coordinates.
	var extent := (bounds.size*.5).max(Vector3.ONE*.001)
	# Find two grips on the near face. On wide boxes the palms cradle
	# the base from behind rather than reaching around the far corners.
	var side_dir := eye.x.slide(Vector3.UP).normalized()
	var package := mesh.has_node("Package")
	if package and not grip_right.is_zero_approx():
		side_dir = grip_right
	var back := side_dir.cross(Vector3.UP)
	var lift := smoothstep(.33,.82,-eye.z.y) if package else 0.0
	var ray := mesh.global_basis.inverse() * (side_dir*side + back*.70 - Vector3.UP*(.19+lift*.55))
	if mesh.mesh is BoxMesh:
		if extent.length() < .4:
			var scaled := ray / extent
			return mesh.to_global(bounds.get_center()+ray/scaled.abs()[scaled.abs().max_axis_index()])
		# Move down to the lower edge as the package rises. The shoulders
		# cannot reach over the top of a raised TV.
		var spread := minf(.25,extent.x*.59) if package else .25
		var height := lerpf(.48,.16,lift) if package else .61
		var point := side_dir * side * spread + back * .68 + Vector3.UP*extent.y*height
		var local := mesh.global_basis.inverse() * point
		return mesh.to_global(bounds.get_center()+local.clamp(-extent,extent))
	ray.y = (.32 if mesh.mesh is SphereMesh else .15) - lift*.8
	var unit := ray / extent
	var divisor := unit.abs()[unit.abs().max_axis_index()]
	if mesh.mesh is SphereMesh:
		divisor = unit.length()
	elif mesh.mesh is CylinderMesh:
		divisor = maxf(absf(unit.y), Vector2(unit.x,unit.z).length())
	return mesh.to_global(bounds.get_center() + ray/maxf(.001,divisor))

func update_pose(delta: float, item: RigidBody3D, reach: float, throw_beat: float,
		fall: float, speed: float, cycle: float, charge: float) -> void:
	var camera := get_parent() as Camera3D
	visible = camera.is_current() and fall < .93
	if not visible: return
	_clock += delta
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var sway := side * sin(cycle * TAU) * clampf(speed / 5.0,0,1)
		var rest := Vector3(side*.425,-.359+.009*sin(3*_clock)+.024*sway,-.632-.045*sway)
		var size := .79
		var point := rest
		var contact := is_instance_valid(item)
		var arc := 0.0
		if contact:
			contacts[i] = contact_point(item,side,camera.global_basis)
			var local := camera.to_local(contacts[i])
			# Keep the palm edge on the line of sight to its grip. The model is
			# closer than the physical prop. Neither the camera nor item moves.
			var depth := clampf(-local.z * .98,.32,.66)
			var projected := local * depth / maxf(.09,-local.z)
			var active_size := .53 * depth/.68
			var offset := Vector3(side*.053,-.016,.0)
			if item is ShoppingCart: offset = Vector3(0,.016,0)
			elif item is WeaponBody:
				# The shaft can project almost end-on. Keep knuckles on opposite
				# sides with the support hand higher; expose the core of the bat.
				active_size *= .76
				offset = Vector3(side*.090,-.050 if i==1 else -.027,0)
				arc = item.motion_pose().origin.x - .25
			elif item is Mop:
				offset = Vector3(side*.038,-.012,0)
			elif item is FireExtinguisher and i==1: offset = Vector3(.064,.014,0)
			point = projected + offset * active_size
			hands[i].get_parent().visible = local.z < -.12 and absf(point.x)<1.5*depth and absf(point.y)<.9*depth
			_last[i] = point
			_last_size[i] = active_size
			point = rest.lerp(point,reach)
			size = lerpf(size,active_size,reach)
		else:
			hands[i].get_parent().visible = true
			point = rest.lerp(_last[i],reach)
			size = lerpf(size,_last_size[i],reach)
		point += Vector3(side*.04,-.45,.02)*fall
		point += Vector3(side*.08,.055,-.16)*throw_beat
		# Raise the cuff when charging. The fingertips stay at the grip.
		var base := Vector3(side*(.55+.07*charge)+.29*arc,-.64+.06*charge-.24*fall+.13*side*arc,-.31)
		if item is FireExtinguisher and item.spraying:
			base.y += .023*sin(31*_clock)
		var axis := (point-base).normalized()
		var wrist := point-axis*.075*size
		var right := Vector3.RIGHT if absf(axis.x)<.997 else Vector3.UP
		var z := right.cross(axis).normalized()
		var basis := Basis(axis.cross(z),axis,z)
		sleeves[i].transform = Transform3D(basis.scaled_local(Vector3(size,base.distance_to(wrist),size)),base)
		hands[i].transform = Transform3D(basis.scaled_local(Vector3(side*size,size,size)),wrist)
