class_name StaffMotion
extends NormalCustomerMotion
## One rig per employee. Only the local camera sees its separate grips.
@export_enum("Orange", "Coral", "Honey", "Mint") var staff_style := 0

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
	appearance_preset = StaffUniform.STYLES[staff_style]
	super._ready()
	StaffUniform.dress($NormalCustomer,staff_style)
	for side in ["L","R"]:
		_hips.append(pelvis.get_node("Hip"+side))
		_feet.append(_hips.back().get_node("Ankle"+side))
		_arms.append(torso.get_node("Shoulder"+side))
	hands.setup(use.camera,staff_style)
	use.thrown.connect(_on_throw)
	process_physics_priority = 30

func _on_throw() -> void:
	_throwing = true
	_release = .30

func _physics_process(delta: float) -> void:
	var kd: KnockdownState = actor.knockdown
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
	_crouch = move_toward(_crouch,1.0 if actor.crouched else 0.0,delta*7)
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
	elif held is ShoppingCart:
		pitch += .16 * _reach
	elif held is FireExtinguisher and held.spraying:
		pitch -= .08
	var fold := lerpf(pitch,1.34,_crouch)
	torso.rotation.y += -.52*_swing
	torso.rotation.x = fold
	torso.position.y = 0
	face.rotation.x += -.65*pitch - .82*_crouch - actor.head.rotation.x*.28
	face.rotation.y += .38*_swing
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
		var neutral := Vector3(.12*sign_x,-.37,.045+.022*sign_x).normalized()
		var pitch := lerpf(arm.rotation.x*(1+1.25*run)-fold,.21,_crouch)
		var pose := Basis(Vector3.BACK,.31*sign_x*_crouch)*Basis(Vector3.RIGHT,pitch)
		if _air: pose = Basis(Vector3.BACK,.53*sign_x)*pose
		if holding:
			var target := StaffHands._contact(item,-sign_x,use.camera.global_basis)
			var aim := (torso.to_local(target)-arm.position).normalized()
			aim.x = lerpf(aim.x,sign_x*.16,.45) - .71*_swing
			if item is FireExtinguisher and item.spraying: aim.y += .09
			# Raise the forearm target when reaching down from a low stance.
			var world_aim := torso.global_basis * aim
			world_aim.y = maxf(world_aim.y,lerpf(-1,-.34,_crouch))
			aim = torso.global_basis.inverse() * world_aim
			_last_aim[i] = aim.normalized()
		var reach := maxf(_reach,beat)
		if reach > 0:
			var forward: Vector3 = _last_aim[i]
			forward.y += beat*.46 - float(use.charge_ratio)*.22
			var hold := Quaternion(neutral,forward.normalized())
			pose = Basis(pose.get_rotation_quaternion().slerp(hold,reach))
		arm.basis = pose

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
