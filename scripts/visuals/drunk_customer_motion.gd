extends NormalCustomerMotion
## The rigid body owns contact and steering. Only this child follows the velocity.
var suspended := false
var _rest_bounds := PackedVector3Array()
var _lean := 0.0
var _look_time := 0.0
@onready var _body: Node3D = find_child("BodyMotion", true, false)
@onready var _head: Node3D = find_child("HeadMotion", true, false)
@onready var _gaze: Node3D = find_child("TipsyGaze", true, false)

func _ready() -> void:
	super._ready()
	_stride_metres *= $NormalCustomer.scale.x
	rest_for_knockdown()
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var bounds := part.get_aabb()
		for i in 8:
			_rest_bounds.append(to_local(part.to_global(bounds.get_endpoint(i))))

func startle() -> void:
	if not suspended:
		locomotion_player.speed_scale = 1.0
		locomotion_player.play(&"ShelfBump", 0.04)

func advance_blink(delta: float) -> void:
	_look_time += delta
	_gaze.position.x = 0.004 * sin(_look_time * 2.3) + 0.002 * sin(_look_time * 3.7)
	_gaze.position.y = 0.002 * sin(_look_time * 1.7)
	var was_blinking := blink_player.is_playing()
	super.advance_blink(delta)
	if not was_blinking and blink_player.is_playing():
		blink_player.speed_scale = _blink_rng.randf_range(0.86, 1.12)
		_until_blink = _blink_rng.randf_range(1.9, 4.9)

func present(velocity: Vector3, interrupt: bool, tilt: float, delta: float, drift: float = 0.0) -> void:
	# The wider hands and shoe corners need clearance during the existing capsule roll.
	var pivot := get_parent() as Node3D
	position = Vector3.ZERO
	if interrupt and absf(tilt) > 0.001:
		var floor_offset := -0.75 - pivot.position.y
		var lowest := floor_offset
		for point in _rest_bounds:
			lowest = minf(lowest, (global_basis * point).y)
		position = pivot.global_basis.inverse() * Vector3.UP * (floor_offset - lowest)
	if interrupt:
		if not suspended:
			rest_for_knockdown()
			_gaze.position = Vector3.ZERO
		_lean = 0.0
		suspended = true
		return
	suspended = false
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > START_SPEED:
		rotation.y = rotate_toward(rotation.y, atan2(-velocity.x, -velocity.z), 5.0 * delta)
	if locomotion_player.current_animation == &"ShelfBump":
		_lean = 0.0
		locomotion_player.advance(delta)
		advance_blink(delta)
	else:
		advance_motion(speed, delta)
		var balance := clampf(speed, 0.0, 1.0) * drift
		_lean = lerpf(_lean, balance * 0.34, 1.0 - exp(-5.5 * delta))
		_body.rotation.z -= _lean
		_head.rotation.z += _lean * 0.32
