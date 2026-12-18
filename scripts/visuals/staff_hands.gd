class_name StaffHands
extends Node3D
## First-person projection. Points come from the ACTUAL rigid body, including lag
## and rotation, never the unobstructed hold goal. No query, collider or input.
var sleeves: Array[MeshInstance3D] = []
var hands: Array[MeshInstance3D] = []
var contacts: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _last := [Vector3.ZERO, Vector3.ZERO]
var _clock := 0.0
var _last_size := [.79,.79]
const LIGHT := preload("res://scripts/visuals/staff_sleeve.gdshader")

func setup(camera: Camera3D, style: int) -> void:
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

static func _contact(item: RigidBody3D, side: float, eye: Basis) -> Vector3:
	if item is ShoppingCart:
		var handle := item.get_node("Handle") as Node3D
		var sign_x := signf(handle.global_basis.x.dot(eye.x))
		return handle.to_global(Vector3(side * sign_x * .42, .035, .0))
	if item is WeaponBody:
		return item.to_global(Vector3(0,0,item.weapon.shaft_size.z * (.35 if side>0 else .095)))
	if item is Mop:
		return item.to_global(Vector3(0,.24 if side>0 else -.24,0))
	if item is FireExtinguisher:
		return item.to_global(Vector3(.04,.295,-.035) if side>0 else Vector3(-.15,-.10,.065))
	var mesh := item.get_node_or_null("Mesh") as MeshInstance3D
	if not mesh:
		return item.global_position + eye * Vector3(side*.21,-.12,.1)
	var bounds := mesh.get_aabb()
	# Intersect a palm direction with a rotated package in its own coordinates.
	var extent := (bounds.size*.5).max(Vector3.ONE*.001)
	var ray := mesh.global_basis.inverse() * (eye * Vector3(side,-.26,.34))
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
		var rest := Vector3(side*.405,-.372+.009*sin(3*_clock)+.024*sway,-.632-.045*sway)
		var size := .79
		var point := rest
		var contact := is_instance_valid(item)
		var arc := 0.0
		if contact:
			contacts[i] = _contact(item,side,camera.global_basis)
			var local := camera.to_local(contacts[i])
			# Keep the palm edge on the line of sight to its grip. The model is
			# closer than a product at 1.7 m. Neither the camera nor item moves.
			var depth := clampf(-local.z * .76,.16,.68)
			var projected := local * depth / maxf(.09,-local.z)
			var active_size := .53 * depth/.68
			var offset := Vector3(side*.071,-.029,.0)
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
		var base := Vector3(side*(.49+.07*charge)+.29*arc,-.66+.06*charge-.24*fall+.13*side*arc,-.31)
		if item is FireExtinguisher and item.spraying:
			base.y += .023*sin(31*_clock)
		var axis := (point-base).normalized()
		var wrist := point-axis*.075*size
		var right := Vector3.RIGHT if absf(axis.x)<.997 else Vector3.UP
		var z := right.cross(axis).normalized()
		var basis := Basis(axis.cross(z),axis,z)
		sleeves[i].transform = Transform3D(basis.scaled_local(Vector3(size,base.distance_to(wrist),size)),base)
		hands[i].transform = Transform3D(basis.scaled_local(Vector3(side*size,size,size)),wrist)
