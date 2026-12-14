extends NormalCustomerMotion
## The rigid body owns contact and steering. Only this child follows the velocity.
var suspended := false
var _rest_bounds := PackedVector3Array()

func _ready() -> void:
	super._ready()
	rest_for_knockdown()
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var bounds := part.get_aabb()
		for i in 8:
			_rest_bounds.append(to_local(part.to_global(bounds.get_endpoint(i))))

func startle() -> void:
	if not suspended:
		locomotion_player.speed_scale = 1.0
		locomotion_player.play(&"ShelfBump", 0.04)

func present(velocity: Vector3, interrupt: bool, tilt: float, delta: float) -> void:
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
		suspended = true
		return
	suspended = false
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > START_SPEED:
		rotation.y = rotate_toward(rotation.y, atan2(-velocity.x, -velocity.z), 5.0 * delta)
	if locomotion_player.current_animation == &"ShelfBump":
		locomotion_player.advance(delta)
		advance_blink(delta)
	else:
		advance_motion(speed, delta)
