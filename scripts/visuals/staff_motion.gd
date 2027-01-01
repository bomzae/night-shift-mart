class_name StaffMotion
extends NormalCustomerMotion
## One rig per employee. Only the local camera sees its separate grips.
@export_enum("Saved:-1", "Orange:0", "Coral:1", "Honey:2", "Mint:3") var staff_style := -1
var appearance: Dictionary
var _mitts: Array[MeshInstance3D] = []
var _samples: Array[PackedVector3Array] = []
var _package_mesh: Mesh
var _shell: TriangleMesh
var _sockets: Array[Vector3] = []

@onready var actor: CharacterBody3D = get_parent()
@onready var use: Node = actor.get_node("Interaction")
@onready var pelvis := find_child("GaitPelvis",true,false) as Node3D
@onready var torso := find_child("BodyMotion",true,false) as Node3D
@onready var face := find_child("HeadMotion",true,false) as Node3D
var hands := StaffHands.new()
var gait: StringName = &"Idle"
var action: StringName
var _cycle := 0.0
var _speed := 0.0
var _reach := 0.0
var _release := 0.0
var _throwing := false
var _crouch := 0.0
var _impact := 0.0
var _air := false
var _grounded_once := false
var _fall := 0.0
var _busy := false
var _swing := 0.0
var _last_aim := [Vector3.DOWN, Vector3.DOWN]
var _hips: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _arms: Array[Node3D] = []

func _ready() -> void:
	appearance = StaffUniform.read_style() if staff_style<0 else StaffUniform.preset(staff_style)
	super._ready()
	appearance_preset = StaffUniform.STYLES[appearance.base]
	StaffUniform.dress($NormalCustomer,appearance)
	for side in ["L","R"]:
		_hips.append(pelvis.get_node("Hip"+side))
		_feet.append(_hips.back().get_node("Ankle"+side))
		_arms.append(torso.get_node("Shoulder"+side))
		_sockets.append(_arms.back().position)
		var mitt := _arms.back().find_child(side+" Hand",true,false) as MeshInstance3D
		_mitts.append(mitt)
		var vertices := PackedVector3Array()
		for index in mitt.mesh.get_surface_count():
			vertices.append_array(mitt.mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX])
		var unique := PackedVector3Array()
		for vertex in vertices:
			if not unique.has(vertex): unique.append(vertex)
		_samples.append(unique)
	hands.setup(use.camera,appearance)
	use.thrown.connect(_on_throw)
	process_physics_priority = 30

func _on_throw() -> void:
	_throwing = true
	_release = .30

func _physics_process(delta: float) -> void:
	var kd: KnockdownState = actor.knockdown
	# The carrier faces the load, even on a look reversal. Do not rotate
	# the physics body or camera to catch up with the employee's shoulders.
	var tracking: bool = use.held_object is GrabbableBody and use.held_object.definition != null \
			and not use.held_object.definition.legacy and not use.is_charging and _reach >= 1.0
	var load_offset := Vector3.ZERO
	var bearing := 0.0
	hands.grip_right = Vector3.ZERO
	if tracking:
		load_offset = use.held_object.global_position - actor.global_position
		hands.grip_right = load_offset.cross(Vector3.UP).normalized()
		var local := actor.global_basis.inverse() * load_offset
		bearing = atan2(-local.x, -local.z)
	if not tracking and not kd.active() and not is_instance_valid(use.held_object):
		bearing = move_toward(rotation.y, 0.0, 14.0 * delta)
	rotation.y = bearing
	if kd.active():
		_fallen(kd)
		return
	if gait in [&"Knockdown", &"Recovery", &"Downed"]:
		face.get_node("BlinkOpen").show()
		face.get_node("BlinkLine").scale.y = 1.0
		transform = Transform3D(Basis.IDENTITY,Vector3.UP*.825)
		_fall = 0.0
	_air = not actor.is_on_floor() and _grounded_once
	if actor.is_on_floor():
		if gait == &"Jump": _impact = .2
		_grounded_once = true
	_impact = maxf(0,_impact-delta)
	# The rigid prop takes longer than an empty hand to descend from high aim.
	var carrying: bool = use.held_object is GrabbableBody and use.held_object.definition != null
	var fold_step: float = delta * (use.CARRY_FOLD_RATE if carrying else 7.0)
	var fold_target := float(actor.crouched)
	if tracking and not actor.crouched:
		# Let the rigid package catch the rising torso during crouch -> jump.
		fold_target = minf(_crouch, 1.0 - smoothstep(.12, .84, load_offset.y))
	_crouch = move_toward(_crouch, fold_target, fold_step)
	var travel := (actor.get_position_delta()-actor.get_platform_velocity()*delta).slide(Vector3.UP)
	_speed = minf(actor.move_speed,travel.length()/delta) if actor.is_physics_processing() else 0.0
	var run := smoothstep(2.35,4.75,_speed)*(1-_crouch)
	var moving := _speed >= START_SPEED and not _air
	var landing := sin(PI*_impact/.2)
	gait = &"Idle"
	if moving: gait = &"Run" if run>.5 else &"Walk"
	if actor.crouched: gait = &"Crouch"
	if _impact>0: gait = &"Landing"
	if _air: gait = &"Jump"
	_stride_metres = lerpf(lerpf(.84,1.76,run),.75,_crouch)
	super.advance_motion(_speed if moving else 0.0,delta)
	if moving: _cycle = locomotion_player.current_animation_position/locomotion_player.current_animation_length
	var direction: Vector3 = $NormalCustomer.global_basis.inverse() * travel.normalized()
	_stride(direction, moving, run, landing)
	var pitch := .21*run + .12*landing + .12*float(_air)
	_swing = 0
	var held := use.held_object as RigidBody3D
	if held is WeaponBody and held.swinging():
		_swing = held.motion_pose().origin.x - .25
	if held and not held is CarryableCharacter:
		pitch = lerpf(pitch,.595 if held is ShoppingCart else .133,_reach)
		if held is ShoppingCart:
			# Let the carrier follow the real handle during acceleration.
			var lean := clampf(-actor.to_local(held.global_position).z-2.10,-.14,.07)
			pelvis.position.z += (.224+lean+.19*_crouch)*_reach
	if held is FireExtinguisher and held.spraying:
		pitch -= .025
	if tracking:
		# Ease the shoulders back when braking, or while a low load catches
		# up vertically. Leave the rigid wrists and shoulder limits intact.
		var half: Vector3 = held.definition.size * .5
		var height := minf(1.245, 1.426 - half.y)
		var radius := load_offset.slide(Vector3.UP).length()
		var clearance := .502 + half.z - .11 * maxf(0.0, -use.camera.global_basis.z.y)
		var braking := clampf((clearance - radius) * 1.75, 0.0, .095)
		pitch -= (braking + .115 * smoothstep(.01, .17, height - load_offset.y)) * (1.0 - _crouch)
	var fold := lerpf(pitch,.92 if held is ShoppingCart else 1.34,_crouch)
	if tracking and not actor.crouched:
		# A shallow package sits closer during the middle of an unfold.
		var compact := 1.0 - smoothstep(.1, .28, held.definition.size.z * .5)
		fold -= .18 * compact * sin(PI * _crouch)
	torso.rotation.y += -.52*_swing
	torso.rotation.x = fold
	torso.position.y = 0
	face.rotation.x += -.65*pitch - .82*_crouch - actor.head.rotation.x*.28
	face.rotation.y += .38*_swing - clampf(bearing*.5,-.5,.5)
	face.position.z = .125*_crouch
	_arms_pose(delta, run, fold)

func _stride(direction: Vector3, moving: bool, run: float, landing: float) -> void:
	# Sweep a rigid leg in the actual direction of travel (including strafes).
	# At a run the support interval shortens, leaving time for a flight phase.
	var stance := lerpf(lerpf(.5,.29,run),.27,_crouch)
	var phase := fposmod(_cycle,.5)
	var dip := cos(phase*TAU*2.0)
	var hip_height := .504 - .026*dip + run*(.026-.032*dip)
	if not moving: hip_height = .53
	hip_height -= landing*.088
	hip_height = lerpf(hip_height,.272,_crouch)
	pelvis.position = Vector3(0,hip_height,-.26*_crouch)
	for i in 2:
		var hip := _hips[i]
		var ankle := _feet[i]
		var sign_x := -1.0 if i==0 else 1.0
		var p := fposmod(_cycle+i*.5,1.0)
		var swing := clampf((p-stance)/(1.0-stance),0,1)
		var sweep := _stride_metres*(stance*.5-p+smoothstep(0,1,swing))
		var lift := pow(sin(PI*swing),2)*lerpf(.058,.113,run)
		if not moving:
			lift = 0
			sweep = 0
		var offset := direction*sweep
		if _air:
			offset = Vector3(0,0,sign_x*.142)
			lift = .08 + .048*sign_x
		if _crouch>0:
			offset = offset.lerp(Vector3(.06*sign_x,0,.304)+direction*sweep,_crouch)
		# Keep the ankle reachable without detaching the upper trouser from
		# the hip during a diagonal crouch step.
		offset = offset.limit_length(.395)
		var height := sqrt(.42*.42-offset.length_squared())
		hip.position.y = .11+lift+height-hip_height
		hip.quaternion = Quaternion(Vector3.DOWN,(offset+Vector3.DOWN*height).normalized())
		ankle.basis = hip.basis.inverse()*Basis(Vector3.RIGHT,.12*sin(swing*TAU)*lift/.11)

func _arms_pose(delta: float, run: float, fold: float) -> void:
	var item := use.held_object as RigidBody3D
	var holding := is_instance_valid(item)
	if holding:
		_release = 0.0
		_throwing = false
	elif _busy and not _throwing:
		_release = .18
	_busy = holding
	_release = maxf(0,_release-delta)
	_reach = move_toward(_reach,1.0 if holding else 0.0,delta*(9 if holding else 5))
	action = &""
	if holding:
		action = &"Grab" if _reach < 1 else &"Carry"
		if item is ShoppingCart: action = &"Cart"
		elif item is WeaponBody and item.swinging(): action = &"Swing"
		elif (item is FireExtinguisher and item.spraying) or (item is Mop and item.head_speed>item.minimum_clean_speed): action = &"Tool"
	elif _release>0: action = &"Throw" if _throwing else &"Drop"
	var beat := sin(PI*_release/.30) if _throwing else 0.0
	for i in 2:
		var arm := _arms[i]
		var sign_x := -1.0 if i==0 else 1.0
		arm.position = _sockets[i]
		# Shoulder-to-glove centre on the original rigid wrist.
		var wrist := arm.get_node("Wrist"+("L" if i==0 else "R")) as Node3D
		var rest := wrist.position + Vector3(.022*sign_x,-.107,.018)
		var pitch := lerpf(arm.rotation.x*(1+1.25*run)-fold,.21,_crouch)
		var pose := Basis(Vector3.BACK,.31*sign_x*_crouch)*Basis(Vector3.RIGHT,pitch)
		if _air: pose = Basis(Vector3.BACK,.53*sign_x)*pose
		if holding:
			var target := hands.contact_point(item,-sign_x,use.camera.global_basis)
			var line := torso.to_local(target)-arm.position
			var aim := line.normalized()
			# A small scapular shift takes up residual reach. The arm stays rigid.
			var shift := clampf(line.length() - .131 - rest.length(),-.075,.086)
			arm.position += aim * shift * _reach
			if item is WeaponBody: aim.x -= .23*_swing
			# Raise the forearm target when reaching down from a low stance.
			var world_aim := torso.global_basis * aim
			world_aim.y = maxf(world_aim.y,lerpf(-1,-.34,_crouch))
			aim = torso.global_basis.inverse() * world_aim
			_last_aim[i] = aim.normalized()
		var reach := maxf(_reach,beat)
		if reach > 0:
			var forward: Vector3 = _last_aim[i]
			forward.y += beat*.46
			var hold := Quaternion(rest.normalized(),forward.normalized())
			pose = Basis(pose.get_rotation_quaternion().slerp(hold,reach))
		arm.basis = pose
		if holding and _reach >= 1 and action!=&"Swing" and not item is CarryableCharacter:
			_seat_mitt(i,item)

# Refine the rigid shoulder position, including the thumb and folded cuff.
# Use the closest sampled vertex on the oriented shell. Never extend the
# limb to chase an object obstructed by a wall, a swing or a deep placement.
func _seat_mitt(i: int, item: RigidBody3D) -> void:
	var surface := item.get_node_or_null("Handle" if item is ShoppingCart else "Mesh") as MeshInstance3D
	if not surface or not surface.mesh: return
	var half := surface.get_aabb().size*.5
	var transform_mitt := surface.global_transform.affine_inverse()*_mitts[i].global_transform
	transform_mitt.origin -= surface.get_aabb().get_center()
	var outward := Vector3.ZERO
	var distance := INF
	var cylinder := surface.mesh is CylinderMesh
	var sphere := surface.mesh is SphereMesh
	for v in _samples[i]:
		var point := transform_mitt*v
		var closest := point.clamp(-half,half)
		if sphere:
			closest = point.normalized()*half.x
		elif cylinder and absf(point.y)<half.y:
			closest = Vector3(point.x,0,point.z).normalized()*half.x
			closest.y = point.y
		elif closest == point:
			var diff := point.abs()-half
			var axis := diff.max_axis_index()
			closest[axis] = signf(point[axis])*half[axis]
		var delta := point-closest
		var d := delta.length()*signf(delta.dot(closest))
		if d < distance:
			distance = d
			outward = delta.normalized()*signf(d)
	if absf(distance)>.105: return
	var shift := surface.global_basis*outward*clampf(-.004-distance,-.05,.068)
	var arm := _arms[i]
	arm.global_position += shift
	arm.position = _sockets[i]+(arm.position-_sockets[i]).limit_length(.116)
	var art := surface.get_node_or_null("Package") as MeshInstance3D
	if art:
		_fit_package(i, art)


# Sweep the glove samples from the outside against the actual printed hull.
# A box corner can be empty space on a pump, a wheel or a pan. This query
# uses the imported BVH only for the held package, never a second collider.
func _fit_package(i: int, art: MeshInstance3D) -> void:
	if _package_mesh != art.mesh:
		_package_mesh = art.mesh
		_shell = art.mesh.generate_triangle_mesh()
	var glove := art.global_transform.affine_inverse() * _mitts[i].global_transform
	var axis := glove * _mitts[i].get_aabb().get_center()
	axis.y *= .45
	if art.get_aabb().size.length() > .8:
		axis = art.global_basis.inverse() * global_basis.z
	axis = axis.normalized()
	var gap := INF
	for vertex in _samples[i]:
		var point := glove * vertex
		var hit := _shell.intersect_segment(point + axis*.16, point - axis*.12)
		if not hit.is_empty():
			gap = minf(gap,axis.dot(point-hit.position))
	if gap == INF: return
	var arm := _arms[i]
	arm.global_position -= art.global_basis * axis * clampf(gap-.002, -.12, .085)
	arm.position = _sockets[i]+(arm.position-_sockets[i]).limit_length(.116)

func _fallen(kd: KnockdownState) -> void:
	if gait not in [&"Knockdown",&"Recovery",&"Downed"]:
		rest_for_knockdown()
		pelvis.position = Vector3.UP * .53
		torso.rotation = Vector3.ZERO
		face.rotation = Vector3.ZERO
		face.position.z = 0
		for i in 2:
			_hips[i].position.y = 0
			_hips[i].basis = Basis.IDENTITY
			_feet[i].basis = Basis.IDENTITY
			_arms[i].basis = Basis.IDENTITY
			_arms[i].position = _sockets[i]
		_reach = 0
		_release = 0
		_busy = false
		_speed = 0
		_crouch = 0
	action = &""
	gait = &"Downed" if kd.persistent_down else &"Knockdown"
	_fall = 1.0
	if kd.phase == KnockdownState.Phase.FALLING:
		_fall = smoothstep(0,kd.fall_down_time,kd.elapsed)
	elif kd.phase == KnockdownState.Phase.STANDING_UP:
		gait = &"Recovery"
		_fall = 1-smoothstep(0,kd.stand_up_time,kd.elapsed)
	var tilt := _fall*PI*.5
	rotation.x = tilt
	position.y = .825*cos(tilt)+.225*sin(tilt)
	face.get_node("BlinkOpen").visible = not kd.persistent_down
	face.get_node("BlinkLine").scale.y = .08 if kd.persistent_down else 1.0
	for i in 2:
		_arms[i].rotation.z = (-1 if i==0 else 1)*.42*_fall

func _process(delta: float) -> void:
	var beat := sin(PI*_release/.30) if _throwing else 0.0
	hands.update_pose(delta,use.held_object,_reach,beat,_fall,_speed,_cycle,use.charge_ratio)
