class_name ThiefMotion
extends NormalCustomerMotion

# These offsets are local to the approved 14.7 pivots. The actor motor remains
# authoritative even while the face changes or a step blends back to idle.
const RUN_STRIDE := 1.12
const LEG := 0.42
@onready var torso := find_child("BodyMotion", true, false) as Node3D
@onready var head := find_child("HeadMotion", true, false) as Node3D
var alarm: MeshInstance3D
var grasp: Node3D
var _width: float
var _stride: float
var _eye_rest: Dictionary[MeshInstance3D, Transform3D] = {}

func embrace(size: Vector3) -> Node3D:
	_stride = _stride_metres
	_stride_metres = RUN_STRIDE
	head.get_node("FaceMood").hide()
	var brows := head.get_node_or_null("FaceBrows")
	if brows: brows.hide()
	# Tighten each pupil about its own centre, keeping the glint inside.
	# BlinkOpen and BlinkLine remain independent animated parents.
	for side in ["L", "R"]:
		var pupil := head.find_child(side + " Eye | Pupil", true, false) as MeshInstance3D
		var glint := head.find_child(side + " Eye | Glint", true, false) as MeshInstance3D
		var center := pupil.transform * pupil.get_aabb().get_center()
		for ink: MeshInstance3D in [pupil, glint]:
			_eye_rest[ink] = ink.transform
			ink.position = center + (ink.position - center) * Vector3(.70, .70, 1)
			ink.scale *= Vector3(.70, .70, 1)
	alarm = VisitorParts.attach(head, "Alarm")
	grasp = Node3D.new()
	grasp.name = "StolenGoods"
	torso.add_child(grasp)
	_width = size.x
	grasp.position = Vector3(-.04, .30, .19 + size.z * .5)
	return grasp

func release_goods() -> void:
	for ink in _eye_rest:
		ink.transform = _eye_rest[ink]
	_eye_rest.clear()
	grasp.free()
	alarm.free()
	head.get_node("FaceMood").show()
	var brows := head.get_node_or_null("FaceBrows")
	if brows: brows.show()
	_stride_metres = _stride
	rest_for_knockdown()

func advance_motion(speed: float, delta: float) -> void:
	super.advance_motion(speed, delta)
	if not is_instance_valid(grasp): return
	var run := clampf(speed / 3.8, 0.0, 1.0)
	torso.rotate_object_local(Vector3.RIGHT, .24 * run)
	head.rotate_object_local(Vector3.RIGHT, -.13 * run)
	var pelvis := torso.get_parent() as Node3D
	var support_drop := 0.0
	var support := "L" if locomotion_player.current_animation_position < .5 * locomotion_player.current_animation_length else "R"
	for side in ["L", "R"]:
		var shoulder := torso.get_node("Shoulder" + side) as Node3D
		var wrist := shoulder.get_node("Wrist" + side) as Node3D
		var sign_x := signf(shoulder.position.x)
		var hand := grasp.position + Vector3(sign_x * (.052 + .5 * _width), -.046, .025)
		var axis := wrist.position + Vector3(.018 * sign_x, -.065, .0)
		shoulder.quaternion = Quaternion(axis.normalized(), (hand - shoulder.position).normalized())
		if locomotion_player.current_animation != &"Walk": continue
		# Lengthen the imported flat support sweep at the same measured speed.
		# Compensate for the arc vertically and keep the soles level.
		var hip := pelvis.get_node("Hip" + side) as Node3D
		var ankle := hip.get_node("Ankle" + side) as Node3D
		var pitch := hip.rotation.x
		var longer := asin(clampf(sin(pitch) * RUN_STRIDE / _stride, -.98, .98))
		hip.rotation.x = longer
		ankle.rotation.x -= longer - pitch
		var drop := LEG * (cos(longer) - cos(pitch))
		hip.position.y += drop
		if side == support: support_drop = drop
	# Keep the swing shoe's authored lift independent of stance-foot depth.
	for side in ["L", "R"]:
		pelvis.get_node("Hip" + side).position.y -= support_drop
	pelvis.position.y += support_drop
	torso.position.y -= support_drop * .56
