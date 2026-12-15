class_name LostParent
extends BasicCustomer

var family_id: int
var family_style: int
var _child: LostChild
var presentation: FamilyMotion

var family_symbol: Label3D
var reunited: bool = false
var handoff_ready: bool = false
var exit_arrived: bool = false
var exit_direction: Vector3 = Vector3.FORWARD

func meet(child: LostChild) -> void:
	_child = child
	presentation.celebrate()

# Parent exit steering already owns the physics body heading.
func _animate_normal_step(delta: float, attempting_step: bool, _face_travel: bool) -> void:
	super._animate_normal_step(delta, attempting_step, false)

func uses_customer_separation() -> bool:
	return true

func _physics_process(delta: float) -> void:
	if not knockdown.active() and state == State.EXIT and not waypoints.is_empty():
		var direction := waypoints[0] - global_position
		direction.y = 0
		if direction.length() > 0.05:
			exit_direction = direction.normalized()
			look_at(global_position + exit_direction, Vector3.UP)
	super._physics_process(delta)
	var face := Vector3.ZERO
	if state == State.EVENT_WAIT and is_instance_valid(_child):
		face = _child.global_position - global_position
	elif state == State.EXIT:
		face = get_position_delta().slide(Vector3.UP) / delta
	presentation.pose(delta,face,knockdown.active() or fire_reaction.active())

func _ready() -> void:
	state = State.EVENT_WAIT
	visual_scene = preload("res://scenes/characters/family_parent.tscn")
	super._ready()
	presentation = _mesh as FamilyMotion
	presentation.dress(family_style,false)
	move_speed = 1.5
	separation_multiplier = 0.35
	knockdown.minimum_fall_speed = 1.3

func update_mood() -> void:
	if is_instance_valid(_mood):
		_mood.text = "♥" if reunited else ("✓" if handoff_ready else "? :(")
		_mood.modulate = Color.PINK if reunited else (Color.LIME_GREEN if handoff_ready else Color.WHITE)

func finish_exit() -> void:
	exit_arrived = true
	state = State.EVENT_WAIT
