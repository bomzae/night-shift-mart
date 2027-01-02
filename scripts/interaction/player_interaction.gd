extends Node
## Input/selection and tuning; the object owns physical carry and impact behavior.

signal thrown

@export_range(0.5, 5.0) var grab_distance: float = 2.8
const TRACK_ACCELERATION := 140.0
const TRACK_GAIN := 42.0
const CARRY_FOLD_RATE := 4.4
const STRONG_FONT: Font = preload("res://assets/fonts/Pretendard-SemiBold.otf")
@export_range(0.8, 3.0) var hold_distance: float = 1.7
@export var hold_strength: float = 12.0
@export var max_carry_speed: float = 8.0
@export var max_carry_acceleration: float = 45.0
@export var break_distance: float = 4.0
@export var hard_break_distance: float = 6.0
@export var break_grace_time: float = 0.5
@export var stalled_release_time: float = 3.0
@export var hold_obstruction_margin: float = 0.03
@export var hold_target_speed: float = 12.0
@export var hold_distance_return_speed: float = 6.0
@export var base_throw_force: float = 18.0
@export var weight_throw_penalty: float = 0.25
@export var base_damage: float = 2.0
@export var price_damage_multiplier: float = 0.04
@export var impact_min_speed: float = 2.0
@export var knockback_multiplier: float = 0.15
@export var max_knockback_impulse: float = 18.0
@export_range(0.05, 5.0) var max_charge_time: float = 1.2
@export_range(0.0, 3.0) var min_throw_multiplier: float = 0.35
@export_range(0.0, 3.0) var max_throw_multiplier: float = 1.5
@export_range(0.0, 3.0) var min_charge_damage_multiplier: float = 0.5
@export_range(0.0, 3.0) var max_charge_damage_multiplier: float = 1.5

@onready var player: CharacterBody3D = get_parent()
@onready var camera: Camera3D = player.get_node("Head/Camera3D")
@onready var crosshair: Label = $Feedback/Crosshair
@onready var charge_bar: ProgressBar = $Feedback/ChargeBar
var camera_impact: float = 0
var _camera_rest_position: Vector3
var weapon_info: Label
var weapon_notice: float = 0
var weapon_notice_text: String = ""
var _drop_requested: bool = false
var _interact_requested: bool = false
var product_info: Label
var context_prompt: Label
var _secondary_requested: bool = false
var held_object: RigidBody3D
var is_charging: bool = false
var charge_ratio: float = 0.0
var _charge_object: RigidBody3D
var _grab_requested: bool = false
var _consume_requested: bool = false
var _release_requested: bool = false
var _probe := SphereShape3D.new()
var desired_hold_position: Vector3
var safe_hold_position: Vector3
var hold_obstructed: bool = false
var placement_shelf: StockShelf
var placement_intent: StockShelf
var break_timer: float = 0.0
var _stalled_timer: float = 0.0
var _tracked_hold: RigidBody3D
var _hold_goal: Vector3
var _extraction: StockShelf
var _active_hold_distance: float = 0.0
var _last_hold_position: Vector3

# An acquired package moves along a bounded horizontal arc. Keep camera
# aiming independent. Extraction, shelf placement and throw prep use their
# original spring, aim line and obstruction checks.
var carry_forward := Vector3.ZERO
var _turn_speed := 0.0
var _previous_look := Vector3.ZERO
var _was_crouched := false
var _rapid_turn := false
var _pull_clear := false
var _carry_fold := 0.0


func _ready() -> void:
	_camera_rest_position = camera.position
	product_info = Label.new()
	product_info.name = "ProductInfo"
	$Feedback.add_child(product_info)
	product_info.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	product_info.offset_left = -130
	product_info.offset_top = 30
	product_info.offset_right = 130
	product_info.offset_bottom = 114
	product_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	product_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	product_info.add_theme_font_size_override("font_size", 18)
	product_info.add_theme_color_override("font_shadow_color", Color.BLACK)
	product_info.add_theme_constant_override("shadow_offset_x", 1)
	product_info.add_theme_constant_override("shadow_offset_y", 1)
	product_info.hide()
	context_prompt = Label.new()
	context_prompt.name = "ContextPrompt"
	$Feedback.add_child(context_prompt)
	context_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	context_prompt.offset_left = -180
	context_prompt.offset_right = 180
	context_prompt.offset_top = 120
	context_prompt.offset_bottom = 176
	context_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	context_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	context_prompt.add_theme_font_size_override("font_size", 18)
	context_prompt.add_theme_font_override("font", STRONG_FONT)
	context_prompt.add_theme_color_override("font_shadow_color", Color.BLACK)
	context_prompt.add_theme_constant_override("shadow_offset_x", 1)
	context_prompt.add_theme_constant_override("shadow_offset_y", 1)
	context_prompt.hide()
	weapon_info = Label.new()
	weapon_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Feedback.add_child(weapon_info)
	weapon_info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	weapon_info.offset_left = -340
	weapon_info.offset_top = -100
	weapon_info.offset_right = -24
	weapon_info.offset_bottom = -30
	weapon_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_info.add_theme_color_override("font_shadow_color", Color.BLACK)
	weapon_info.add_theme_constant_override("shadow_offset_x", 1)
	weapon_info.add_theme_constant_override("shadow_offset_y", 1)
	weapon_info.hide()

func update_product_info(candidate: PhysicsBody3D, active: bool) -> void:
	product_info.hide()
	if not active or not candidate is GrabbableBody or candidate.product_type == &"": return
	product_info.text = "%s\n$%.0f  |  %.1f kg" % [UiText.product(candidate.product_type, candidate.display_name), candidate.price, candidate.weight]
	var data := ProductCatalog.find(candidate.product_type)
	if data != null and data.is_food:
		product_info.text += "\n체력 +%.0f" % data.heal_value
	product_info.show()


func _unhandled_input(event: InputEvent) -> void:
	if KnockdownState.blocked(player):
		cancel_charge()
		return
	if event.is_action_pressed("toggle_mouse_capture"):
		cancel_charge()
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		cancel_charge()
		return
	if event.is_action_pressed("drop_item"):
		_drop_requested = true
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not event.is_echo():
		_interact_requested = true
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_tool") and not event.is_echo():
		_secondary_requested = true
	elif event.is_action_pressed("consume_item") and not event.is_echo():
		_consume_requested = true
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("grab"):
		_grab_requested = true
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("throw"):
		if not is_charging and is_instance_valid(held_object) and not held_object is CarryableCharacter and held_object.holder == self and not (held_object is WeaponBody and held_object.swinging()):
			is_charging = true
			charge_ratio = 0.0
			_charge_object = held_object
		get_viewport().set_input_as_handled()
	elif event.is_action_released("throw"):
		_release_requested = is_charging
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	camera_impact = move_toward(camera_impact, 0, delta * 0.25)
	camera.position = _camera_rest_position + Vector3(0, 0, camera_impact)
	var active := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not KnockdownState.blocked(player)
	if not active:
		cancel_charge()
	if active and _drop_requested: drop_held(true)
	_drop_requested = false
	if active and _interact_requested:
		var action: Callable = InteractionContext.resolve(self).primary_call
		if action.is_valid(): action.call()
	_interact_requested = false
	if active and _secondary_requested:
		var action: Callable = InteractionContext.resolve(self).secondary_call
		if action.is_valid(): action.call()
	_secondary_requested = false
	if active and _grab_requested:
		if held_object is WeaponBody:
			if not is_charging: held_object.start_swing()
		else: toggle_grab()
	_grab_requested = false
	if active and _consume_requested:
		consume_held_food()
	_consume_requested = false
	# Validate ownership and safety BEFORE a queued throw.
	if is_instance_valid(held_object):
		if held_object.holder != self:
			held_object = null
			cancel_charge()
		elif held_object is ShoppingCart and camera.global_position.distance_to(held_object.global_position) > held_object.emergency_break_distance:
			drop_held()
		else:
			_update_hold_target(delta)
			if not held_object is ShoppingCart:
				_update_hold_safety(delta)
	else:
		held_object = null
	if not is_instance_valid(held_object):
		_reset_hold_tracking()
	if not is_instance_valid(held_object) or held_object != _charge_object:
		cancel_charge()
	if is_charging:
		if _release_requested:
			throw_held(charge_ratio)
		else:
			charge_ratio = clampf(charge_ratio + delta / maxf(0.05, max_charge_time), 0.0, 1.0)
	_release_requested = false
	charge_bar.visible = active and is_charging
	charge_bar.value = charge_ratio
	crosshair.visible = active
	var candidate := find_candidate() if active and not is_instance_valid(held_object) else null
	crosshair.modulate = Color.ORANGE if is_instance_valid(held_object) else (Color.LIME_GREEN if candidate != null else Color.WHITE)
	update_product_info(held_object if InteractionContext.food(held_object) else candidate, active)
	context_prompt.text = InteractionContext.prompt(InteractionContext.resolve(self)) if active else ""
	context_prompt.visible = active and not context_prompt.text.is_empty()
	weapon_notice = maxf(0, weapon_notice - delta)
	weapon_info.visible = active and (held_object is WeaponBody or weapon_notice > 0)
	if active and held_object is WeaponBody:
		weapon_info.text = "%s  내구도 %d / %d" % [UiText.weapon(held_object.display_name), held_object.durability, held_object.weapon.durability_max]
		weapon_info.modulate = Color.GOLD if held_object.hit_feedback > 0 else (Color.SALMON if held_object.durability <= held_object.weapon.durability_max * 0.25 else Color.WHITE)
	elif weapon_notice > 0:
		weapon_info.text = weapon_notice_text
		weapon_info.modulate = Color.ORANGE


func find_candidate() -> PhysicsBody3D:
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_basis.z * grab_distance)
	query.collision_mask = 3 | HumanSeparation.HUMAN_LAYER | HumanSeparation.MONSTER_LAYER # Bodies + handles + humans, not hazard sensors.
	query.exclude = [player.get_rid()]
	query.collide_with_areas = true
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider is ThiefCustomer and hit.collider.capturable() and player.global_position.distance_to(hit.collider.global_position) <= hit.collider.capture_distance:
		return hit.collider
	if not hit.is_empty() and hit.collider is CarryableCharacter and not is_instance_valid(hit.collider.holder):
		return hit.collider
	if not hit.is_empty() and hit.collider is GrabbableBody and not is_instance_valid(hit.collider.holder):
		return hit.collider as GrabbableBody
	if not hit.is_empty() and hit.collider is Area3D and hit.collider.is_in_group("cart_handle"):
		var cart := hit.collider.get_parent() as ShoppingCart
		if cart != null and not is_instance_valid(cart.holder):
			return cart
	return null


func toggle_grab() -> void:
	if is_instance_valid(held_object):
		drop_held(true)
		return
	var candidate := find_candidate()
	if candidate is ThiefCustomer:
		candidate.capture(player)
		return
	if candidate == null or not candidate.begin_carry(self, player):
		return
	held_object = candidate
	if held_object is GrabbableBody:
		held_object.follow_strength = hold_strength
		held_object.max_carry_speed = max_carry_speed
		held_object.max_carry_acceleration = max_carry_acceleration
	_update_hold_target()


func drop_held(player_drop: bool = false) -> void:
	cancel_charge()
	var released := held_object
	# A sphere can roll all the way off a level deck on the last follower
	# correction alone. Set it down once, only on a confirmed manual PLACE.
	if player_drop and is_instance_valid(placement_shelf) and released is GrabbableBody \
			and released.holder == self and released.definition and released.definition.shape_kind == 2 \
			and released.global_position.distance_to(desired_hold_position) <= .06 \
			and released.linear_velocity.length() <= .12 and released.angular_velocity.length() <= .12:
		released.linear_velocity = Vector3.ZERO
		released.angular_velocity = Vector3.ZERO
	held_object = null
	_reset_hold_tracking()
	if is_instance_valid(released):
		released.end_carry()
		if player_drop and released is CarryableCharacter:
			released.on_player_drop()


func throw_speed(weight: float, charge: float = 0.0) -> float:
	return maxf(0.0, base_throw_force) * throw_multiplier(charge) / (1.0 + maxf(0.0, weight_throw_penalty) * maxf(0.0, weight - 1.0))


func throw_multiplier(charge: float) -> float:
	var minimum := maxf(0.0, min_throw_multiplier)
	return lerpf(minimum, maxf(minimum, max_throw_multiplier), clampf(charge, 0.0, 1.0))


func damage_for(price: float, charge: float = 0.0) -> float:
	var price_damage := maxf(0.0, base_damage) + maxf(0.0, price) * maxf(0.0, price_damage_multiplier)
	var multiplier := lerpf(maxf(0.0, min_charge_damage_multiplier), maxf(min_charge_damage_multiplier, max_charge_damage_multiplier), clampf(charge, 0.0, 1.0))
	return price_damage * multiplier


func throw_held(charge: float) -> void:
	if not is_instance_valid(held_object) or held_object is CarryableCharacter or held_object.holder != self:
		cancel_charge()
		return
	var object := held_object
	held_object = null
	_reset_hold_tracking()
	cancel_charge()
	thrown.emit()
	if object is ShoppingCart:
		object.launch_cart(-camera.global_basis.z, throw_multiplier(charge), charge, self)
		return
	object.impact_min_speed = impact_min_speed
	# Charge scales the feedback impulse as well as launch speed; keep the cap.
	object.knockback_multiplier = knockback_multiplier * throw_multiplier(charge)
	object.max_knockback_impulse = max_knockback_impulse
	object.launch(-camera.global_basis.z, throw_speed(object.weight, charge), damage_for(object.price, charge))


func cancel_charge() -> void:
	is_charging = false
	charge_ratio = 0.0
	_charge_object = null
	_release_requested = false
	if is_instance_valid(charge_bar):
		charge_bar.value = 0.0
		charge_bar.hide()

func reset_for_shift() -> void:
	drop_held()
	cancel_charge()
	_reset_hold_tracking()
	_drop_requested = false
	_interact_requested = false
	_grab_requested = false
	_consume_requested = false
	_secondary_requested = false
	camera_impact = 0
	camera.position = _camera_rest_position
	weapon_notice = 0
	weapon_info.hide()
	product_info.hide()
	context_prompt.hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_charge()


func _reset_hold_tracking() -> void:
	placement_intent = null
	placement_shelf = null
	if is_instance_valid(_tracked_hold) and _tracked_hold is GrabbableBody:
		_end_package_tracking(_tracked_hold)
	_tracked_hold = null
	carry_forward = Vector3.ZERO
	_extraction = null
	_pull_clear = false
	break_timer = 0.0
	_stalled_timer = 0.0
	hold_obstructed = false


func _update_hold_safety(delta: float) -> void:
	var distance := camera.global_position.distance_to(held_object.global_position)
	var actual_speed := held_object.global_position.distance_to(_last_hold_position) / maxf(delta, 0.001)
	_last_hold_position = held_object.global_position
	if distance > maxf(break_distance, hard_break_distance):
		break_timer += delta
		# Never launch a remotely separated body while its safety grace is running.
		cancel_charge()
	elif distance < break_distance:
		break_timer = 0.0
	var stuck: bool = distance > break_distance or (hold_obstructed and distance > hold_distance + held_object.carry_radius and held_object.global_position.distance_to(desired_hold_position) > 1.0)
	# Measure actual progress: contact/frozen bodies can retain a requested velocity.
	_stalled_timer = _stalled_timer + delta if stuck and actual_speed < 0.25 else 0.0
	if break_timer >= maxf(0.05, break_grace_time) or _stalled_timer >= maxf(break_grace_time, stalled_release_time):
		drop_held()


func _end_package_tracking(body: GrabbableBody) -> void:
	if carry_forward.is_zero_approx(): return
	carry_forward = Vector3.ZERO
	body.follow_strength = hold_strength
	body.max_carry_acceleration = max_carry_acceleration


func _track_package(body: GrabbableBody, delta: float) -> void:
	var look := -camera.global_basis.z
	var last := _previous_look
	var was_crouched := _was_crouched
	_previous_look = look
	var forward := look.slide(Vector3.UP).normalized()
	var yaw := last.slide(Vector3.UP).normalized().signed_angle_to(forward, Vector3.UP)
	_rapid_turn = absf(yaw) > 3.0 * delta
	if _rapid_turn and _extraction and body.definition and not body.definition.legacy:
		_pull_clear = true
	_was_crouched = player.crouched
	if not body.definition or body.definition.legacy or is_charging or _extraction or placement_intent:
		_end_package_tracking(body)
		return
	if carry_forward.is_zero_approx():
		# A stationary pickup must keep its original spring and launch point.
		var moving := player.is_physics_processing() and player.get_real_velocity().length_squared() > .01
		if not _pull_clear and not moving and last.is_equal_approx(look) and was_crouched == player.crouched: return
		# Finish the normal grab before switching to close control. Compare
		# with the last carry goal, not a far point on the new camera ray.
		var offset := desired_hold_position - body.global_position
		if offset.length() > .12 and moving:
			offset -= player.get_real_velocity().limit_length(max_carry_speed) / maxf(1, hold_strength)
		if offset.length() > .12:
			var near := (body.global_position - player.global_position).slide(Vector3.UP).length()
			if not _pull_clear or absf(near - body.definition.size.z * .5 - .53) > .14: return
		carry_forward = (body.global_position - player.global_position).slide(Vector3.UP).normalized()
		if carry_forward.is_zero_approx(): return
		_pull_clear = false
		_turn_speed = 0.0
		_carry_fold = float(was_crouched)
		body.max_carry_acceleration = TRACK_ACCELERATION
	body.follow_strength = TRACK_GAIN
	_carry_fold = move_toward(_carry_fold, float(player.crouched), delta * CARRY_FOLD_RATE)
	# Reserve enough of the existing speed cap to follow the outside of
	# the arc instead of cutting through the carrier on fast reversals.
	var radius := .53 + body.definition.size.z * .5 + .25 * _carry_fold
	var rate := lerpf(11.0, 9.4, clampf(body.mass / 10.0, 0.0, 1.0))
	rate = minf(rate, .94 * max_carry_speed / radius)
	var angle := carry_forward.signed_angle_to(forward, Vector3.UP)
	var yaw_rate := yaw / maxf(.001, delta)
	# Bound the input lead to cover the follower response and the next physics step.
	var lead := clampf(.066 * yaw_rate, -1.48, 1.48)
	var speed := clampf((angle + lead) * 18.0, -rate, rate)
	_turn_speed = move_toward(_turn_speed, speed, delta * 215.0)
	carry_forward = carry_forward.rotated(Vector3.UP, _turn_speed * delta).normalized()


# The interaction ray still reaches 2.8 m. Only the free-carry destination
# changes. Shelf insertion is solved independently from the camera ray below.
func _carry_goal(body: GrabbableBody, delta: float) -> Vector3:
	var forward := -camera.global_basis.z
	var tracking := not carry_forward.is_zero_approx()
	var flat := carry_forward if tracking else forward.slide(Vector3.UP).normalized()
	var right := camera.global_basis.x
	var mesh := body.get_node_or_null("Mesh") as MeshInstance3D
	var depth := body.carry_radius
	var half_height := depth
	if mesh and mesh.mesh:
		var half := mesh.get_aabb().size*.5
		var axis := mesh.global_basis.transposed() * flat
		depth = axis.abs().dot(half)
		half_height = (mesh.global_basis.transposed()*Vector3.UP).abs().dot(half)
		if mesh.mesh is SphereMesh:
			depth = half.x
			half_height = half.y
		elif mesh.mesh is CylinderMesh:
			depth = half.x*Vector2(axis.x,axis.z).length()+half.y*absf(axis.y)
	if tracking:
		# Use the final facing depth while turning. The conservative probe and
		# the second sweep still use the current, rotated collision shape.
		depth = body.definition.size.z*.5
	var reach := depth+.530 - .11*maxf(0,forward.y)
	var rise := minf(1.245,1.426-half_height) + forward.y*.47
	var lateral := 0.0
	if body is WeaponBody:
		var pose: Vector3 = body.hold_offset()
		reach = .492+body.weapon.shaft_size.z*.31-pose.z
		rise = 1.669+pose.y+forward.y*.47
		lateral = pose.x+.041
		if body.swinging():
			reach = maxf(reach,1.085)
	elif body is Mop:
		reach = .514
		lateral = .145
		rise = maxf(.812,1.103+forward.y*.7)
	elif body is FireExtinguisher:
		reach = .637
		rise = 1.093+forward.y*.48
	if tracking:
		var compact: bool = mesh and mesh.mesh is BoxMesh and mesh.get_aabb().size.length() <= .8
		reach += (.197 if compact else .25) * _carry_fold
		rise = lerpf(rise, maxf(half_height+.025,.42+forward.y*.4), _carry_fold)
	elif player.crouched:
		# The bent torso moves the shoulders forward. Leave extra room
		# between the near face of a broad appliance and the folded arms.
		reach += .30
		if body is Mop:
			reach -= .04
		elif mesh and mesh.mesh is BoxMesh and not body is WeaponBody:
			reach -= .053 if mesh.get_aabb().size.length()<=.8 else 0.0
		rise = maxf(half_height+.025,.42+forward.y*.4)
	if body.definition and not body.definition.legacy and not is_charging:
		# Stay inside the same rigid arms at full pitch and in a deep fold.
		if player.crouched and not tracking: reach -= .05
		if not player.crouched:
			# During a turn the box's outside corner briefly overstates
			# the depth it will present when the damped follower gets there.
			if not tracking and mesh and mesh.mesh is BoxMesh and not _extraction and not placement_intent:
				reach -= clampf(depth - mesh.get_aabb().size.z*.5,0,.18)
			var high_aim := maxf(0, forward.y - .28)
			rise -= (.20 if half_height < .09 else .13) * high_aim
			# Leave room for the folded wrist on a broad face at low aim.
			if body.definition.size.x >= .5 and mesh and mesh.mesh is BoxMesh:
				reach += .062 * maxf(0, -forward.y - .28)
	if tracking and not player.crouched and forward.y < 0.0:
		# Unpitch a downward carry slightly through tight turns, so a
		# broad corner clears the lip before lowering again.
		var turning := smoothstep(1.0, 5.0, absf(_turn_speed))
		rise = lerpf(rise, maxf(rise, .73 + half_height), turning)
	var target := player.global_position+flat*reach+right*lateral+Vector3.UP*rise
	# Wind up on the original launch line. Preserve the impulse and use
	# exactly the same continuous, collision-limited follower as carrying.
	if is_charging:
		target = target.lerp(camera.global_position+forward*reach,smoothstep(0,.18,charge_ratio))
	# Counter the follower's lag on a walking or jumping carrier. The target
	# still passes through both obstruction sweeps and the existing speed cap.
	if player.is_physics_processing():
		target += player.get_real_velocity().limit_length(max_carry_speed) * (delta + 1.0/maxf(1, body.follow_strength))
	return target


func _update_hold_target(delta: float = 1.0 / 60.0) -> void:
	if held_object is ShoppingCart:
		held_object.update_control(player, camera)
		return
	if _tracked_hold != held_object:
		_reset_hold_tracking()
		_tracked_hold = held_object
		_rapid_turn = false
		_previous_look = -camera.global_basis.z
		_was_crouched = player.crouched
		if held_object is GrabbableBody and held_object.product_type != &"":
			for shelf: StockShelf in get_tree().get_nodes_in_group("stock_shelves"):
				var local := shelf.to_local(held_object.global_position)
				var level := local.y - shelf.tier_height - .65
				if absf(local.x)<1.4 and absf(local.z)<.71 and level>=0 and level<shelf.opening_clearance():
					_extraction = shelf
					break
		_hold_goal = held_object.global_position
		_last_hold_position = held_object.global_position
		_active_hold_distance = hold_distance
	elif held_object is GrabbableBody:
		_track_package(held_object, delta)
	var origin := camera.global_position
	var forward := -camera.global_basis.z
	if held_object is GrabbableBody:
		desired_hold_position = _carry_goal(held_object, delta)
	else:
		desired_hold_position = origin + forward * hold_distance
	var distance := origin.distance_to(desired_hold_position)
	var sweep_direction := origin.direction_to(desired_hold_position)
	hold_obstructed = false
	# Prefer a conservative camera sweep, but overlap at its origin is NOT a drop.
	_probe.radius = held_object.carry_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.margin = hold_obstruction_margin
	query.transform = Transform3D(Basis.IDENTITY, origin)
	# A broad appliance's sphere can hit the floor or a side wall
	# before its box. Use its real box in a low stance or on the arc.
	if (player.crouched or not carry_forward.is_zero_approx()) and held_object is GrabbableBody and held_object.product_type != &"":
		var solid := held_object.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if solid and solid.shape is BoxShape3D:
			query.shape = solid.shape
			query.transform.basis = solid.global_basis
	query.exclude = [player.get_rid(), held_object.get_rid()]
	var space := camera.get_world_3d().direct_space_state
	var available := distance
	if not space.intersect_shape(query, 1).is_empty():
		hold_obstructed = true
		# A large sphere may overlap a shelf even while the actual held shape fits.
		# Bound the forward center ray, then sweep the real body below.
		var ray := PhysicsRayQueryParameters3D.create(origin, desired_hold_position)
		ray.exclude = query.exclude
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			available = maxf(0, origin.distance_to(hit.position) - held_object.carry_radius - hold_obstruction_margin)
	else:
		query.motion = sweep_direction * distance
		var sweep := space.cast_motion(query)
		available = maxf(0, distance * sweep[0] - hold_obstruction_margin)
		hold_obstructed = sweep[0] < 1.0
	# A yaw change can put the entire grip beyond a side wall. Keep
	# turning up to the last reachable bearing. Both sweeps still apply.
	var stop_turn := hold_obstructed and not carry_forward.is_zero_approx() \
			and absf(_turn_speed) > .001 and player.get_real_velocity().length_squared() < .01
	if stop_turn:
		carry_forward = carry_forward.rotated(Vector3.UP, -_turn_speed * delta).normalized()
		_turn_speed = 0.0
	else:
		_active_hold_distance = minf(available, move_toward(_active_hold_distance, available, hold_distance_return_speed * delta))
	var destination := _hold_goal if stop_turn else origin + sweep_direction * _active_hold_distance
	if stop_turn: destination.y = maxf(destination.y, desired_hold_position.y)
	placement_shelf = null
	placement_intent = null
	if held_object is GrabbableBody and held_object.product_type != &"" and not is_charging:
		var nearest := INF
		var intended: StockShelf
		var alignment: Dictionary = {}
		for shelf in get_tree().get_nodes_in_group("stock_shelves"):
			var region: Dictionary = shelf.aim_region(camera.global_position,forward,grab_distance)
			if not region.is_empty() and region.distance<nearest:
				nearest = region.distance
				intended = shelf
		if intended and intended.accepted_type != held_object.product_type:
			intended = null # Allow physical Drop but do not offer PLACE for other products.
		# Passing across a shelf at speed is not a request to insert the
		# package. Resume normal aiming immediately as the look slows.
		if _rapid_turn and (not carry_forward.is_zero_approx() or _pull_clear):
			intended = null
		if intended != null:
			_pull_clear = false
			placement_intent = intended
			_end_package_tracking(held_object)
			alignment = intended.placement_point(camera.global_position,forward,held_object,grab_distance)
			if not alignment.is_empty():
				placement_shelf = intended
				destination = alignment.get("approach",alignment.position)
		# Pull clear of the board at the same level before lowering a
		# retrieved package. An occupied opening keeps the item outside.
		if is_instance_valid(_extraction):
			var local := _extraction.to_local(held_object.global_position)
			var front := .2 if _extraction.tier_height>0 else .7
			if absf(local.x)>1.4 or local.z > front+held_object.carry_radius:
				_extraction = null
			elif intended == null and _pull_clear:
				# Pull a turning pickup towards the aisle before sweeping
				# its long edge sideways through the opening.
				var axis := _extraction.global_basis.z
				var y := destination.y
				var depth: float = held_object.definition.size.z * .5
				destination = player.global_position - axis * (.50 + depth)
				destination.y = y
				if (held_object.global_position - destination).slide(Vector3.UP).length() < .10:
					_extraction = null
					desired_hold_position = destination
			if _extraction and intended == null and (_extraction.tier_height > 0 or _extraction.opening_clearance() < _extraction.tier_clearance):
				# Clear the lip horizontally before lowering a low-tier package.
				destination.y = held_object.global_position.y
		if intended and alignment.is_empty():
			destination.y = maxf(destination.y,minf(camera.global_position.y,intended.global_position.y+intended.tier_height+.86))
		if placement_shelf != null:
			desired_hold_position = destination
			hold_obstructed = false
		if alignment.get("staging",false) or held_object.global_position.distance_to(destination)>0.06 or held_object.linear_velocity.length()>0.12 or held_object.angular_velocity.length()>0.12:
			placement_shelf=null
		# Also check the velocity the next physics step will request. At a
		# staging reversal the current speed can be zero while the new target
		# is still several centimetres away.
		if placement_shelf and held_object.definition and held_object.definition.shape_kind == 2 \
				and held_object.global_position.distance_to(destination) * held_object.follow_strength > .12:
			placement_shelf = null
		if alignment.has("align"):
			var turn: Quaternion = (alignment.align * held_object.global_basis.inverse()).get_rotation_quaternion()
			if turn.w < 0: turn = -turn
			held_object.angular_velocity = (turn.get_axis() * turn.get_angle() * 6.0).limit_length(3.0)
			placement_shelf = null # PLACE is advertised only once the real orientation fits.
	var candidate := _hold_goal.move_toward(destination, hold_target_speed * delta)
	# Also test the path from the body's CURRENT position: a turn can sweep across
	# a shelf corner even when the camera-to-target ray itself is unobstructed.
	query.motion = candidate - held_object.global_position
	var safe_fraction := 1.0
	for shape in held_object.get_children():
		if shape is CollisionShape3D and not shape.disabled:
			query.shape = shape.shape
			query.transform = shape.global_transform
			safe_fraction = minf(safe_fraction, space.cast_motion(query)[0])
	if safe_fraction < 1.0:
		placement_shelf = null
		hold_obstructed = true
		candidate = held_object.global_position + query.motion * safe_fraction
	if not carry_forward.is_zero_approx():
		# A clear target alone says nothing about momentum across the aisle.
		# Allow for the target update and integration, then the braking distance.
		var velocity := held_object.linear_velocity
		if not hold_obstructed and velocity.length_squared() > 1.0:
			query.transform = Transform3D(Basis.IDENTITY, held_object.global_position)
			query.shape = _probe
			query.motion = velocity * (2.0 * delta + .5 * velocity.length() / TRACK_ACCELERATION)
			hold_obstructed = space.cast_motion(query)[0] < 1.0
		if hold_obstructed:
			held_object.follow_strength = hold_strength
	_hold_goal = candidate
	safe_hold_position = candidate
	held_object.hold_target = candidate
	if held_object is GrabbableBody and held_object.definition and not held_object.definition.legacy \
			and not is_charging and not hold_obstructed and not placement_intent and not _extraction and not _pull_clear:
		_turn_package(held_object, query, delta)


func _turn_package(body: GrabbableBody, query: PhysicsShapeQueryParameters3D, delta: float) -> void:
	# Let the actual rigid package follow yaw. A stationary world-space box
	# otherwise presents a far corner to one hand after a turn.
	if body.definition.shape_kind == 2: return
	var tracking := not carry_forward.is_zero_approx()
	var back := -carry_forward if tracking else camera.global_basis.z.slide(Vector3.UP).normalized()
	if back.is_zero_approx(): return
	var goal := Basis(Vector3.UP.cross(back), Vector3.UP, back)
	var turn := (goal * body.global_basis.inverse()).get_rotation_quaternion()
	if turn.w < 0: turn = -turn
	if turn.get_angle() < .001: return
	var gain := 28.0 if tracking else 16.0
	var spin := (turn.get_axis() * turn.get_angle() * gain).limit_length(12.5 if tracking else 8.5)
	# Never drive a corner into scenery. Retain physical lag, damping and
	# collision response, including when an item is first lifted off the floor.
	var solid := body.get_node("CollisionShape3D") as CollisionShape3D
	query.shape = solid.shape
	query.motion = Vector3.ZERO
	query.margin = .001
	query.transform = Transform3D(Basis(spin.normalized(),spin.length()*delta)*body.global_basis,body.global_position)*solid.transform
	if camera.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
		body.angular_velocity = spin


func _exit_tree() -> void:
	drop_held()



func consume_held_food() -> bool:
	if not held_object is GrabbableBody or KnockdownState.blocked(player): return false
	var health := player.get_node_or_null("PlayerHealth") as PlayerHealth
	if health == null: return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * (health.feed_distance + 0.5), 1 | 64 | 128, [player.get_rid(), held_object.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	var target: PlayerHealth
	if not hit.is_empty(): target = hit.collider.get_node_or_null("PlayerHealth") as PlayerHealth
	# Only a valid downed teammate takes priority. An alive, distant or
	# obstructed target must not prevent eating the food in our own hand.
	if target != null and target != health and target.is_downed:
		if health.use_food(held_object, target): return true
	return health.use_food(held_object)
