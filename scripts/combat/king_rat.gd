class_name KingRat
extends CombatTarget
enum State { SPAWN, SEEK_FOOD, MOVE_TO_FOOD, EAT, TELEGRAPH, CHARGE, STAGGER, DEFEATED, TRAVEL_ZONE, PURSUIT, CHARGE_RECOVERY, REPOSITION, RECOIL, HOLD }
enum AttackPhase { NONE, COMBAT_APPROACH, TELEGRAPH, CHARGE }
@export var desired_attack_distance: float = 3.2
@export var too_close_distance: float = 2.5
@export var combat_repath_interval: float = 0.4
@export var combat_stuck_time: float = 0.8
@export var orbit_speed: float = 2.0
var _retreating: bool = false
var _lane_wait: float = 0
var _clear_attack_lane: bool = false
@export var reposition_speed: float = 3.5
@export var post_hit_grace: float = 0.2
@export var separation_push_interval: float = 0.4
var _spacing_grace: float = 0
var _push_waits: Dictionary = {}
var separation_push_count: int = 0
var _reposition_side: float = 1.0
var _reposition_blocked: float = 0.0
@export var move_speed: float = 3.6
@export var eat_time: float = 1.5
@export var eat_reach: float = 1.9
@export var max_food_height: float = 2.25
@export var charge_cooldown: float = 4.5
@export var charge_range: float = 7.0
@export var telegraph_time: float = 0.65
@export var committed_path_timeout: float = 1.25
var attack_committed: bool = false
var _charge_started: bool = false
var telegraph_remaining: float = 0
var attack_instance_id: int = 0
var telegraph_start_count: int = 0
var approach_interrupt_count: int = 0
var _attack_stagger_left: float = 0
var telegraph_active: bool:
	get: return attack_committed and not _charge_started
var attack_phase: AttackPhase:
	get:
		if telegraph_active: return AttackPhase.TELEGRAPH
		if state == State.CHARGE: return AttackPhase.CHARGE
		if state in [State.PURSUIT, State.REPOSITION]: return AttackPhase.COMBAT_APPROACH
		return AttackPhase.NONE
var new_attack_commit_count: int:
	get: return attack_commit_count
var telegraph_resume_count: int:
	get: return attack_resume_count
var charge_start_count: int:
	get: return charge_count
var attack_commit_count: int = 0
var attack_cancel_count: int = 0
var attack_resume_count: int = 0
var charge_count: int = 0
var last_attack_cancel: String = ""
var _attack_target: CharacterBody3D
var _attack_resume_pending: bool = false
var _attack_path_blocked: float = 0
@export var charge_speed: float = 7.5
@export var charge_duration: float = 0.8
@export var charge_damage: float = 30.0
@export var charge_push: float = 3.5
@export var stagger_threshold: float = 45.0
@export var stagger_time: float = 0.45
@export var stagger_rearm_time: float = 2.0
var _stagger_wait: float = 0
@export var defeat_time: float = 1.5
@export var stuck_time: float = 2.5
var state := State.SPAWN
var food: GrabbableBody
var director: Node
var player: CharacterBody3D
@export var aggro_memory_time: float = 12.0
@export var close_threat_distance: float = 2.5
@export var close_threat_time: float = 1.25
var is_aggro: bool = false
var aggro_target: CharacterBody3D
var _close_threats: Dictionary = {}
var route: Array[Vector3] = []
var charge_direction := Vector3.FORWARD
var _left: float = 0.5
var _charge_wait: float = 0.0
var _hit_targets := {}
var _blocked: float = 0
var _last_position: Vector3
var _ignored_food := {}
var _flash: float = 0
var _flash_material := StandardMaterial3D.new()
var _flash_meshes: Array[MeshInstance3D] = []
var _saved_overlays: Array[Material] = []
var _reaction_left: float = 0
var _pose_left: float = 0
var _reaction_duration: float = 0.1
var _reaction_wait: float = 0
var _reaction_tilt: float = 0
var _impact_mass: float = 0
@export var body_contact_radius: float = 1.2
const CONTACT_ALLOWED_GAP: float = 0.03
# Contact is a body-shell test, not a minimum attack range. Close attacks overlap
# the contact band; only an invalid direction/path can prevent a telegraph.
const TELEGRAPH_MIN_DISTANCE: float = 0.0
@export var hold_decision_interval: float = 0.2
@export var combat_inactivity_window: float = 1.5
var _hold_decision_left: float = 0
var combat_inactive_time: float = 0
var combat_inactivity_recovery_count: int = 0
var _observed_contact_count: int = 0
@export var body_separation_speed: float = 2.0
@export var contact_damage: float = 10.0
@export var contact_knockback: float = 2.8
@export var contact_damage_cooldown: float = 1.0
var _contact_waits: Dictionary = {}
var contact_damage_count: int = 0
var last_ai_velocity := Vector3.ZERO
var last_impact_impulse := Vector3.ZERO
var _approach_resume_target: Node3D
var charge_interrupt_count: int = 0
var ended_attack_instance_id: int = 0
var visual: Node3D
var motion_rig := preload("res://scripts/visuals/king_rat_motion.gd").new()
var _basket: MeshInstance3D
var material := StandardMaterial3D.new()
var mood: Label3D
var _character_pairs: Dictionary = {}
var character_zone: Area3D
@export var food_search_radius: float = 42.0
@export var overlap_push: float = 12.0

# Clear aisle entries around the store, not destinations inside shelf geometry.
const ZONE_ENTRIES: Array[Vector3] = [Vector3(0, 0.01, 6), Vector3(26, 0.01, 6), Vector3(26, 0.01, 27), Vector3(0, 0.01, 27), Vector3(-26, 0.01, 27), Vector3(-26, 0.01, 6)]
const ZONE_NAMES := ["Produce/Cookware", "Household", "Electronics", "Front/Dairy", "Pantry", "Rear Snacks"]
@export var zone_dwell_time: float = 18.0
@export var zone_eat_limit: int = 2
@export var player_awareness_radius: float = 22.0
@export var pursuit_speed: float = 4.8
@export var charge_recovery_time: float = 0.55
@export var recoil_duration: float = 0.25
@export var max_recoil_speed: float = 4.5
@export var recoil_damage_scale: float = 0.055
@export var recoil_cooldown: float = 0.3
var target_memory: float = 0.0
var last_known_position := Vector3.ZERO
var pursuit_route: Array[Vector3] = []
var pursuit_planner: RatAisleRoute
var _route_wait: float = 0
var _pursuit_blocked: float = 0
var _pursuit_detour_left: float = 0
@export var pursuit_progress_window: float = 2.0
@export var pursuit_minimum_progress: float = 0.3
var local_no_progress_time: float = 0
var combat_recovery_count: int = 0
var combat_recovery_stage: int = 0
var _progress_origin := Vector3.ZERO
var _progress_distance: float = 0
var _escape_goal := Vector3.ZERO
var _escape_left: float = 0
var _recoil_left: float = 0
var _recoil_wait: float = 0
var recoil_velocity := Vector3.ZERO
var last_recoil_speed: float = 0
var _sees_player: bool = false
var current_zone: int = 0
var destination_zone: int = -1
var zone_age: float = 0
var zone_eaten: int = 0
var visited_zones: Array[int] = []

func nearest_zone(at: Vector3) -> int:
	var result := 0
	for i in range(ZONE_ENTRIES.size()):
		if at.distance_squared_to(ZONE_ENTRIES[i]) < at.distance_squared_to(ZONE_ENTRIES[result]): result = i
	return result

func change_zone() -> void:
	destination_zone = (current_zone + 1) % ZONE_ENTRIES.size()
	food = null
	var entry := ZONE_ENTRIES[destination_zone]
	if absf(global_position.x) > 20 and signf(global_position.x) == signf(entry.x):
		route = [Vector3(entry.x, 0.01, global_position.z), entry]
	else:
		route = StoreRoutes.via_main(global_position, entry)
	state = State.TRAVEL_ZONE
	_blocked = 0

func travel_zone(delta: float) -> Vector3:
	if global_position.distance_to(ZONE_ENTRIES[destination_zone]) < 1.0:
		current_zone = destination_zone
		destination_zone = -1
		zone_age = 0
		zone_eaten = 0
		if not visited_zones.has(current_zone): visited_zones.append(current_zone)
		state = State.SEEK_FOOD
		return Vector3.ZERO
	_blocked = _blocked + delta if global_position.distance_to(_last_position) < 0.005 else 0
	if _blocked >= stuck_time or route.is_empty():
		# Try the next clear sector instead of retrying one blocked entry forever.
		current_zone = destination_zone
		change_zone()
	if route.is_empty(): return Vector3.ZERO
	var offset := route[0] - global_position
	offset.y = 0
	if offset.length() < 0.25:
		route.pop_front()
		return Vector3.ZERO
	return offset.normalized() * minf(move_speed, offset.length() * 4)

func _ready() -> void:
	super._ready()
	pursuit_planner = RatAisleRoute.new(self)
	collision_mask &= ~HumanSeparation.HUMAN_LAYER
	character_zone = Area3D.new()
	character_zone.name = "CharacterHitArea"
	character_zone.collision_layer = 0
	character_zone.collision_mask = 1 | HumanSeparation.HUMAN_LAYER
	var hit_shape := CollisionShape3D.new()
	var hit_capsule := CapsuleShape3D.new()
	hit_capsule.radius = 1.0
	hit_capsule.height = 1.8
	hit_shape.shape = hit_capsule
	hit_shape.position.y = 0.9
	character_zone.add_child(hit_shape)
	add_child(character_zone)
	_sync_character_exceptions()
	floor_snap_length = 0.2
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.65
	capsule.height = 1.3
	shape.shape = capsule
	shape.position.y = 0.65
	add_child(shape)
	visual = Node3D.new()
	add_child(visual)
	material.albedo_color = Color(0.5, 0.27, 0.45)
	visual.name = "Visual"
	visual.add_child(motion_rig)
	# Keep the warning color on the actual rim. Never tint shared GLB resources.
	material.roughness = .83
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color(1, 0.95, 0.65)
	for child in visual.find_children("*", "MeshInstance3D", true, false):
		_flash_meshes.append(child)
		if child.name == &"Inverted crate": _basket = child
	mood = Graybox.sign(self, "KING RAT", Vector3(0, 2, 0), Color.GOLD)
	damaged.connect(_on_damage)
	defeated.connect(_on_defeat)
	_last_position = global_position
	current_zone = nearest_zone(global_position)
	visited_zones.append(current_zone)

func valid_food(body: GrabbableBody) -> bool:
	return is_instance_valid(body) and not body.is_queued_for_deletion() and body.product_type != &"" and not is_instance_valid(body.holder) and not body.get_meta("sold", false) and not body.get_meta("stolen", false) and not body.get_meta("broken", false) and not body.get_meta("boss_eaten", false)

func seek_food() -> void:
	food = null
	var best := INF
	for body in get_tree().get_nodes_in_group("grabbable"):
		if not body is GrabbableBody or not valid_food(body): continue
		if _ignored_food.get(body.get_instance_id(), 0) > Time.get_ticks_msec(): continue
		var at: Vector3 = body.global_position
		if absf(at.x) > 35.5 or at.z < 0 or at.z > 36: continue
		var score := global_position.distance_squared_to(at)
		if score > food_search_radius * food_search_radius: continue
		if nearest_zone(at) != current_zone: score += food_search_radius * food_search_radius
		if score < best:
			best = score
			food = body
	if food == null:
		change_zone()
		return
	var destination := food.global_position
	for shelf: StockShelf in director.get_parent().get_node("Shelves").get_children():
		if shelf.zone.overlaps_body(food):
			var nearest := INF
			for i in range(shelf.shopping_point_count):
				var point := shelf.shopping_point(i)
				var distance := point.distance_squared_to(food.global_position)
				if distance < nearest:
					nearest = distance
					destination = point
			break
	destination.y = 0.01
	route = StoreRoutes.via_main(global_position, destination)
	_blocked = 0
	state = State.MOVE_TO_FOOD

func can_eat() -> bool:
	if not valid_food(food): return false
	var offset := food.global_position - global_position
	if absf(offset.y) > max_food_height: return false
	offset.y = 0
	if offset.length() > eat_reach: return false
	# Reach each physical tier from its approach, without biting through a deck.
	var mouth_height := clampf(food.global_position.y - global_position.y, 1.05, 2.1)
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * mouth_height, food.global_position, 1)
	query.exclude = [get_rid(), food.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func finish_eating() -> bool:
	if not can_eat(): return false
	food.set_meta("boss_eaten", true)
	food.hide()
	director.boss_product_loss_value += food.price
	director.eaten_product_count += 1
	food.queue_free() # Synchronous queued flag invalidates sale/theft/fire in this tick.
	for shelf: StockShelf in director.get_parent().get_node("Shelves").get_children(): shelf.refresh_stock(0)
	food = null
	zone_eaten += 1
	return true

func begin_telegraph() -> void:
	if attack_committed or not is_aggro or not valid_attacker(aggro_target): return
	attack_committed = true
	_charge_started = false
	_attack_target = aggro_target
	telegraph_remaining = telegraph_time
	_attack_resume_pending = false
	_attack_path_blocked = 0
	attack_commit_count += 1
	attack_instance_id = attack_commit_count
	telegraph_start_count += 1
	state = State.TELEGRAPH
	mood.text = "!"
	material.albedo_color = Color.ORANGE_RED
	_left = telegraph_time
	charge_direction = _attack_target.global_position - global_position
	charge_direction.y = 0
	charge_direction = charge_direction.normalized()
	_hit_targets.clear()
	_charge_wait = charge_cooldown

func _physics_process(delta: float) -> void:
	if attack_committed and not valid_attacker(_attack_target): cancel_attack("target_invalid")
	update_awareness(delta)
	_stagger_wait = maxf(0, _stagger_wait - delta)
	_attack_stagger_left = maxf(0, _attack_stagger_left - delta)
	_recoil_left = maxf(0, _recoil_left - delta)
	_recoil_wait = maxf(0, _recoil_wait - delta)
	_reaction_left = maxf(0, _reaction_left - delta)
	_pose_left = maxf(0, _pose_left - delta)
	_reaction_wait = maxf(0, _reaction_wait - delta)
	_spacing_grace = maxf(0, _spacing_grace - delta)
	_hold_decision_left = maxf(0, _hold_decision_left - delta)
	_lane_wait = maxf(0, _lane_wait - delta)
	for id in _push_waits.keys():
		_push_waits[id] -= delta
		if _push_waits[id] <= 0: _push_waits.erase(id)
	for id in _contact_waits.keys():
		_contact_waits[id] -= delta
		if _contact_waits[id] <= 0: _contact_waits.erase(id)
	_sync_character_exceptions()
	_character_contacts(delta)
	contact_push(delta)
	# Reaction overlays pause the current execution clock, never restart it.
	if not (attack_committed and damage_reaction_active()): _left -= delta
	_charge_wait -= delta
	_flash = maxf(0, _flash - delta)
	external_velocity *= exp(-push_drag * delta) # Preserve small continuous spray forces.
	var desired := Vector3.ZERO
	if state == State.DEFEATED:
		visual.rotation.x = 0.0
		visual.position.z = 0.0
		if _left <= 0: queue_free()
	elif damage_reaction_active():
		pass # Impact motion owns this tick; no pursuit or charge transitions.
	elif attack_committed and state != State.CHARGE:
		advance_committed_attack(delta)
		if state == State.CHARGE: desired = charge_direction * charge_speed
	elif is_instance_valid(_approach_resume_target) and is_aggro and valid_attacker(_approach_resume_target):
		aggro_target = _approach_resume_target
		_approach_resume_target = null
		state = State.PURSUIT
		_route_wait = 0
	elif state == State.RECOIL or state == State.STAGGER:
		if state == State.RECOIL or _left <= 0:
			_spacing_grace = post_hit_grace
			state = State.HOLD
			_retreating = false
	elif state == State.HOLD and _spacing_grace > 0:
		pass # Recover at the impact position; do not add automatic retreat.
	elif state == State.HOLD and _hold_decision_left > 0 and _charge_wait > 0:
		pass # Bounded cooldown beat; ready attacks bypass the remaining wait.
	elif state == State.SPAWN:
		if _left <= 0: state = State.SEEK_FOOD
	elif state == State.TELEGRAPH:
		state = State.HOLD # A canceled preparation cannot execute a stale charge.
	elif state == State.CHARGE:
		desired = charge_direction * charge_speed
		if _left <= 0:
			attack_committed = false
			_attack_target = null
			_charge_started = false
			state = State.CHARGE_RECOVERY
			_left = charge_recovery_time
	elif state == State.CHARGE_RECOVERY:
		if _left <= 0: desired = combat_move(delta) if is_aggro else Vector3.ZERO
		if _left <= 0 and not is_aggro: state = State.SEEK_FOOD
	elif is_aggro:
		desired = combat_move(delta)
	else:
		if destination_zone < 0: zone_age += delta
		if destination_zone >= 0:
			state = State.TRAVEL_ZONE
			desired = travel_zone(delta)
		elif zone_age >= zone_dwell_time or zone_eaten >= zone_eat_limit:
			change_zone()
		elif state == State.SEEK_FOOD:
			seek_food()
		elif not valid_food(food):
			food = null
			state = State.SEEK_FOOD
		elif state == State.EAT:
			if not can_eat(): state = State.SEEK_FOOD
			elif _left <= 0:
				finish_eating()
				state = State.SEEK_FOOD
		elif can_eat():
			state = State.EAT
			_left = eat_time
		else:
			if not route.is_empty():
				var offset := route[0] - global_position
				offset.y = 0
				if offset.length() < 0.25: route.pop_front()
				else: desired = offset.normalized() * minf(move_speed, offset.length() * 4)
			_blocked = _blocked + delta if global_position.distance_to(_last_position) < 0.005 else 0
			if _blocked >= stuck_time or route.is_empty():
				_ignored_food[food.get_instance_id()] = Time.get_ticks_msec() + 5000
				state = State.SEEK_FOOD
	_last_position = global_position
	last_ai_velocity = desired
	var motion := desired + external_velocity
	if _recoil_left > 0 and not is_defeated:
		var direction := recoil_velocity.normalized()
		var impact_external := external_velocity - direction * minf(0, external_velocity.dot(direction))
		motion = (recoil_velocity * (_recoil_left / recoil_duration) + impact_external).limit_length(max_recoil_speed)
	velocity.x = motion.x
	velocity.z = motion.z
	velocity.y = 0 if is_on_floor() else velocity.y - 9.8 * delta
	_move_grounded()
	observe_combat_progress(delta)
	observe_combat_inactivity(delta)
	for i in range(get_slide_collision_count()):
		var body := get_slide_collision(i).get_collider()
		if state == State.CHARGE and not damage_reaction_active(): _charge_hit(body)
		if body is RigidBody3D and desired.length() > 0.1:
			PhysicsPush.apply(body, desired.normalized() * (60 if state == State.CHARGE else 12) * delta)
		elif body is BasicCustomer and desired.length() > 0.1:
			PhysicsPush.apply(body, desired.normalized() * 12 * delta)
	if state in [State.TELEGRAPH, State.PURSUIT, State.REPOSITION, State.HOLD] and target_memory > 0 and combat_distance() > 0.1:
		look_at(Vector3(last_known_position.x, global_position.y, last_known_position.z), Vector3.UP)
	elif desired.length() > 0.1:
		look_at(global_position + desired, Vector3.UP)
	material.albedo_color = Color.ORANGE_RED if telegraph_active else Color(0.5, 0.27, 0.45)
	if _flash <= 0: _restore_flash()
	if telegraph_active != (_basket.material_override == material):
		_basket.material_override = material if telegraph_active else null
	if not is_defeated:
		# Local pose only: collision, player and world clocks keep running.
		var reaction := _pose_left / _reaction_duration
		visual.rotation.x = -_reaction_tilt * reaction
		visual.position.z = _reaction_tilt * 0.35 * reaction
	motion_rig.sync(self, delta)
	if telegraph_active:
		mood.text = "!  -%.0f" % last_damage if _flash > 0 else "!"
	elif _flash <= 0:
		mood.text = "✓" if is_defeated else UiText.RAT_STATES[State.keys()[state]]

func _move_grounded() -> void:
	# A spinning product touching the grounded capsule can become its platform.
	# Exclude its layer from platform carry for this step, never from collisions.
	var grounded := is_on_floor()
	var start_y := global_position.y
	var platforms := platform_floor_layers
	if grounded and contact_zone.has_overlapping_bodies():
		for body in contact_zone.get_overlapping_bodies():
			if body is GrabbableBody and body.product_type != &"":
				platform_floor_layers &= ~body.collision_layer
	move_and_slide()
	platform_floor_layers = platforms

	# A glancing product can also separate the rounded capsule upwards. Clear
	# the sloping contact horizontally before asking the real floor to snap.
	var lift := global_position.y - start_y
	if not grounded or is_on_floor() or lift <= 0 or lift > floor_snap_length: return
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		var product := contact.get_collider() as GrabbableBody
		var normal := contact.get_normal()
		if not product or product.product_type == &"" or normal.y <= 0 or normal.y >= cos(floor_max_angle): continue
		var side := normal.slide(Vector3.UP)
		var clearance := side * (lift * normal.y + safe_margin) / side.length_squared()
		var block := move_and_collide(clearance)
		if block and block.get_collider() == product:
			move_and_collide(block.get_remainder())
		apply_floor_snap()
		break

func _charge_hit(body: Node) -> void:
	# A real charge collision transfers its existing impact to a rider on the
	# struck cart. No proximity damage, extra reach, cart translation or noclip.
	if body is ShoppingCart and state == State.CHARGE:
		for health in get_tree().get_nodes_in_group("player_health"):
			var rider := health.get_parent() as CharacterBody3D
			if valid_attacker(rider) and cart_supports(body, rider) and can_see(rider):
				_charge_hit(rider)
		return
	if _hit_targets.has(body.get_instance_id()): return
	var knockdown := body.get_node_or_null("Knockdown") as KnockdownState
	if knockdown == null: return
	_hit_targets[body.get_instance_id()] = true
	var health := body.get_node_or_null("PlayerHealth") as PlayerHealth
	if health != null:
		health.receive_damage(charge_damage, self)
		_contact_waits[body.get_instance_id()] = contact_damage_cooldown
	if is_aggro and body == aggro_target and state == State.CHARGE: _left = minf(_left, 0.12)
	if knockdown.try_start(charge_direction):
		if body is CharacterBody3D: body.velocity += charge_direction * charge_push
		else: PhysicsPush.apply(body, charge_direction * charge_push * 3)

func _on_damage(amount: float) -> void:
	var heavy := amount >= stagger_threshold or _impact_mass >= 6
	var medium := amount >= 15 or _impact_mass >= 1
	_flash = 0.15 if heavy else (0.12 if medium else 0.1)
	_flash_material.albedo_color = Color(1, 1, 1, .58) if heavy else Color(1, 0.95, 0.65, .42)
	if _saved_overlays.is_empty():
		for mesh in _flash_meshes:
			_saved_overlays.append(mesh.material_overlay)
			mesh.material_overlay = _flash_material
	# Every hit has a visual response; only AI interruption has a rearm gate.
	_reaction_duration = 0.24 if heavy else (0.16 if medium else 0.1)
	_pose_left = _reaction_duration
	_reaction_tilt = 0.24 if heavy else (0.13 if medium else 0.055)
	visual.rotation.x = -_reaction_tilt
	visual.position.z = _reaction_tilt * 0.35
	# Do not extend AI interruption every frame when a cart rubs or hits arrive in a burst.
	if _reaction_wait <= 0:
		_reaction_left = _reaction_duration
		_reaction_wait = maxf(0.35, stagger_rearm_time if heavy else 0.35)
		if not attack_committed and state != State.STAGGER: state = State.RECOIL
	mood.text = ("!  -%.0f" if telegraph_active else "-%.0f") % amount
	if amount >= stagger_threshold and _stagger_wait <= 0:
		if attack_committed:
			_attack_stagger_left = stagger_time
		else:
			state = State.STAGGER
			_left = stagger_time
		_stagger_wait = stagger_rearm_time
	if telegraph_active and damage_reaction_active():
		_attack_resume_pending = true

func damage_reaction_active() -> bool:
	return _recoil_left > 0 or _reaction_left > 0 or _attack_stagger_left > 0 or (state == State.STAGGER and _left > 0)

func _restore_flash() -> void:
	for i in range(_saved_overlays.size()):
		_flash_meshes[i].material_overlay = _saved_overlays[i]
	_saved_overlays.clear()

# BODY_SEPARATION never enters receive_impulse / COMBAT_IMPACT. The player's
# motor removes inward motion, retains tangent/escape input, and resolves any
# existing overlap through move_and_slide, so world walls remain authoritative.
func constrain_player_body(body: CharacterBody3D, motion: Vector3, delta: float) -> Vector3:
	if is_defeated or state == State.CHARGE or delta <= 0: return motion
	var offset := body.global_position - global_position
	if offset.y > 1.5 or offset.y < -1.8: return motion
	var sample := body_contact_sample(body.global_position)
	var normal := Vector3(sample.x, 0, sample.z)
	var radial := motion.dot(normal)
	var allowed := sample.w / delta
	if sample.w >= 0 and radial >= -allowed: return motion
	var outward := minf(body_separation_speed, maxf(0, -allowed))
	var minimum := outward if sample.w < 0 else -allowed
	return motion + normal * maxf(0, minimum - radial)

func body_contact_sample(at: Vector3) -> Vector4:
	# Horizontal body shell plus the visible tail; radii include the player capsule.
	var local := to_local(at)
	local.y = 0
	var offset := local
	var gap := offset.length() - body_contact_radius
	var tail_offset := local - Vector3(0, 0, clampf(local.z, 0.65, 1.8))
	var tail_gap := tail_offset.length() - 0.42
	if tail_gap < gap:
		offset = tail_offset
		gap = tail_gap
	var normal := global_basis * (offset.normalized() if offset.length_squared() > 0.0001 else Vector3.RIGHT)
	return Vector4(normal.x, 0, normal.z, gap)

func _on_defeat() -> void:
	cancel_attack("defeated")
	state = State.DEFEATED
	_left = defeat_time
	food = null
	route.clear()

# Pair exceptions keep the shared world/product layer intact. Never ghost carts.
func _sync_character_exceptions() -> void:
	var characters := get_tree().get_nodes_in_group("human_npcs")
	for health in get_tree().get_nodes_in_group("player_health"):
		characters.append(health.get_parent())
	for body in characters:
		if body is PhysicsBody3D and not body.is_queued_for_deletion():
			var id := body.get_instance_id()
			if not _character_pairs.has(id):
				_character_pairs[id] = weakref(body)
				add_collision_exception_with(body)
				body.add_collision_exception_with(self)
				body.tree_exiting.connect(_forget_character.bind(body), CONNECT_ONE_SHOT)

func _character_contacts(_delta: float) -> void:
	if not contact_enabled(): return
	# Tail contact is normal body contact only; the charge hit area stays unchanged.
	if state != State.CHARGE:
		for health in get_tree().get_nodes_in_group("player_health"):
			_resolve_body_contact.call_deferred(weakref(health.get_parent()))
	for body in character_zone.get_overlapping_bodies():
		if body.get_node_or_null("Knockdown") == null: continue
		if body is CarryableCharacter and is_instance_valid(body.holder): continue
		var health := body.get_node_or_null("PlayerHealth") as PlayerHealth
		if health != null and health.is_downed: continue
		if state == State.CHARGE:
			_charge_hit(body)
		elif health != null:
			continue # Deferred above, after this tick's weapon sweeps.
		else:
			if state in [State.REPOSITION, State.CHARGE_RECOVERY]: continue
			if _push_waits.has(body.get_instance_id()): continue
			_push_waits[body.get_instance_id()] = separation_push_interval
			separation_push_count += 1
			var away: Vector3 = body.global_position - global_position
			away.y = 0
			if away.length_squared() < 0.001: away = Vector3.RIGHT
			PhysicsPush.apply(body, away.normalized() * minf(overlap_push / 60.0, 0.3))

func contact_enabled() -> bool:
	return not is_defeated and not damage_reaction_active() and state not in [State.RECOIL, State.STAGGER, State.DEFEATED]

func _resolve_body_contact(reference: WeakRef) -> void:
	var body := reference.get_ref() as CharacterBody3D
	if not is_instance_valid(body) or body.is_queued_for_deletion() or not contact_enabled() or state == State.CHARGE: return
	var id := body.get_instance_id()
	if _contact_waits.has(id): return
	var health := body.get_node_or_null("PlayerHealth") as PlayerHealth
	if health == null or health.is_downed or KnockdownState.blocked(body): return
	var away := body.global_position - global_position
	if away.y > 1.5 or away.y < -1.8: return
	away.y = 0
	var sample := body_contact_sample(body.global_position)
	if sample.w > CONTACT_ALLOWED_GAP or not can_see(body): return
	away = Vector3(sample.x, 0, sample.z)
	var before := health.current_health
	health.receive_damage(contact_damage, self)
	if health.current_health >= before: return
	_contact_waits[id] = contact_damage_cooldown
	contact_damage_count += 1
	if body.has_method("receive_body_bump"):
		body.receive_body_bump(away.normalized() * contact_knockback)
	else:
		PhysicsPush.apply(body, away.normalized() * contact_knockback)

func _forget_character(body: PhysicsBody3D) -> void:
	if not is_instance_valid(body): return
	_character_pairs.erase(body.get_instance_id())
	_contact_waits.erase(body.get_instance_id())
	remove_collision_exception_with(body)
	body.remove_collision_exception_with(self)

func _exit_tree() -> void:
	for ref: WeakRef in _character_pairs.values():
		var body := ref.get_ref() as PhysicsBody3D
		if is_instance_valid(body):
			remove_collision_exception_with(body)
			body.remove_collision_exception_with(self)
	_character_pairs.clear()

func update_awareness(delta: float) -> void:
	target_memory = maxf(0, target_memory - delta)
	_route_wait = maxf(0, _route_wait - delta)
	_sees_player = false
	if is_defeated: return
	if not is_aggro:
		var nearby := {}
		for health in get_tree().get_nodes_in_group("player_health"):
			var candidate := health.get_parent() as CharacterBody3D
			if not valid_attacker(candidate): continue
			var id := candidate.get_instance_id()
			if global_position.distance_to(candidate.global_position) <= close_threat_distance and can_see(candidate):
				nearby[id] = float(_close_threats.get(id, 0)) + delta
				if nearby[id] >= close_threat_time:
					provoke(candidate)
					break
		_close_threats = nearby
		if not is_aggro: return
	if not valid_attacker(aggro_target):
		clear_aggro()
		return
	player = aggro_target
	if global_position.distance_to(player.global_position) <= player_awareness_radius:
		_sees_player = can_see(player)
	if _sees_player:
		if target_memory <= 0: _route_wait = 0
		target_memory = aggro_memory_time
		last_known_position = player.global_position
	elif target_memory <= 0:
		clear_aggro()

func can_see(candidate: CharacterBody3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, candidate.global_position + Vector3.UP, 1)
	query.exclude = [get_rid(), candidate.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func valid_attacker(candidate) -> bool:
	if not is_instance_valid(candidate) or not candidate is CharacterBody3D or candidate.is_queued_for_deletion(): return false
	var health := candidate.get_node_or_null("PlayerHealth") as PlayerHealth
	return health != null and not health.is_downed

func provoke(attacker) -> void:
	if is_defeated or not valid_attacker(attacker): return
	if not is_aggro and state == State.SPAWN: state = State.PURSUIT
	is_aggro = true
	aggro_target = attacker as CharacterBody3D
	player = aggro_target
	target_memory = aggro_memory_time
	last_known_position = player.global_position
	pursuit_route.clear()
	_route_wait = 0
	_close_threats.clear()
	_lane_wait = 0

func clear_aggro() -> void:
	_approach_resume_target = null
	cancel_attack("aggro_ended")
	is_aggro = false
	aggro_target = null
	player = null
	target_memory = 0
	_sees_player = false
	_close_threats.clear()
	pursuit_route.clear()
	route.clear()
	food = null
	destination_zone = -1
	current_zone = nearest_zone(global_position)
	zone_age = 0
	zone_eaten = 0
	_retreating = false
	if state not in [State.RECOIL, State.STAGGER, State.DEFEATED]: state = State.SEEK_FOOD

func receive_damage(amount: float, source: Node = null, instigator = null) -> void:
	prepare_damage_phase(amount)
	var before := current_health
	super.receive_damage(amount, source, instigator)
	if current_health < before and not is_defeated:
		provoke(_approach_resume_target if is_instance_valid(_approach_resume_target) else instigator)

func pursue_player(delta: float) -> Vector3:
	_pursuit_detour_left = maxf(0, _pursuit_detour_left - delta)
	_pursuit_blocked = _pursuit_blocked + delta if global_position.distance_to(_last_position) < 0.008 else 0
	if _route_wait <= 0 or _pursuit_blocked >= combat_stuck_time:
		if _pursuit_blocked >= combat_stuck_time:
			_pursuit_detour_left = 4.0
			_pursuit_blocked = 0
		var goal := last_known_position
		if _sees_player and _clear_attack_lane:
			var away := global_position - last_known_position
			away.y = 0
			goal += away.normalized() * desired_attack_distance
		pursuit_route = pursuit_planner.build(global_position, goal, _pursuit_detour_left > 0)
		_route_wait = combat_repath_interval
	if pursuit_route.is_empty(): return Vector3.ZERO
	var offset := pursuit_route[0] - global_position
	offset.y = 0
	if offset.length() < 0.35:
		pursuit_route.pop_front()
		return Vector3.ZERO
	return offset.normalized() * minf(pursuit_speed, offset.length() * 4)

func receive_impact(amount: float, impulse: Vector3, instigator = null, impact_mass: float = 0, melee_hit: bool = false) -> void:
	if is_defeated: return
	var interrupted_charge := state == State.CHARGE and amount > 0 and is_finite(amount)
	prepare_damage_phase(amount)
	last_impact_impulse = impulse
	# Combat impacts have direction; continuous spray remains receive_impulse only.
	# Fresh once-per-swing melee is never suppressed by the environmental/stagger rearm gate.
	var can_recoil := interrupted_charge or melee_hit or (_recoil_wait <= 0 and (amount < stagger_threshold or _stagger_wait <= 0))
	if impulse.is_finite() and impulse.length_squared() > 0.001 and amount > 0 and can_recoil:
		var direction := Vector3(impulse.x, 0, impulse.z).normalized()
		last_recoil_speed = minf(max_recoil_speed, amount * recoil_damage_scale + impulse.length() / target_mass * 0.25)
		recoil_velocity = direction * last_recoil_speed
		_recoil_left = recoil_duration
		_recoil_wait = recoil_cooldown
		if not attack_committed and state != State.STAGGER: state = State.RECOIL
		external_velocity -= direction * minf(0, external_velocity.dot(direction))
	# Preserve shared damage/weak external-force contract without stacking recoil.
	_impact_mass = impact_mass
	super.receive_impact(amount, impulse, instigator, impact_mass, melee_hit)
	_impact_mass = 0

func prepare_damage_phase(amount: float) -> void:
	if is_defeated or amount <= 0 or not is_finite(amount): return
	if state == State.CHARGE:
		ended_attack_instance_id = attack_instance_id
		charge_interrupt_count += 1
		cancel_attack("combat_hit")
		_approach_resume_target = null
		_attack_stagger_left = 0
		_left = 0
		velocity.x = 0
		velocity.z = 0
		last_ai_velocity = Vector3.ZERO
		_reaction_left = maxf(_reaction_left, 0.1)
		state = State.RECOIL
	else:
		interrupt_approach()

func combat_distance() -> float:
	var offset := last_known_position - global_position
	offset.y = 0
	return offset.length()

func interrupt_approach() -> void:
	if not is_aggro or attack_phase != AttackPhase.COMBAT_APPROACH: return
	approach_interrupt_count += 1
	_approach_resume_target = aggro_target
	pursuit_route.clear()
	_route_wait = 0
	_spacing_grace = post_hit_grace
	state = State.RECOIL # Suspend movement, retaining the same combat target.

func resume_combat() -> void:
	_route_wait = 0
	_lane_wait = 0
	if not is_aggro or target_memory <= 0:
		state = State.SEEK_FOOD
	else:
		combat_move(0)

func combat_move(delta: float) -> Vector3:
	if attack_committed:
		advance_committed_attack(delta)
		return charge_direction * charge_speed if state == State.CHARGE else Vector3.ZERO
	if not is_aggro or not valid_attacker(aggro_target):
		state = State.SEEK_FOOD
		return Vector3.ZERO
	if _escape_left > 0:
		_escape_left = maxf(0,_escape_left-delta)
		var escape := _escape_goal-global_position
		escape.y = 0
		if escape.length() < 0.15: _escape_left = 0
		else:
			state = State.PURSUIT
			return escape.normalized()*minf(orbit_speed,escape.length()*4)
	var distance := combat_distance()
	if _lane_wait <= 0:
		pursuit_planner.refresh_exclusions()
		_clear_attack_lane = _sees_player and clear_combat_lane(last_known_position)
		_lane_wait = 0.2
	var lane := _sees_player and _clear_attack_lane
	var ready := _charge_wait <= 0 and _spacing_grace <= 0
	_retreating = false
	# Only a blocked attack path warrants local repositioning, never proximity alone.
	if not lane and _sees_player and distance < charge_range and _pursuit_detour_left <= 0:
		state = State.REPOSITION
		return reposition_move(delta, distance)
	_reposition_blocked = 0
	var action := CombatDecision.choose(distance, lane, ready, TELEGRAPH_MIN_DISTANCE, charge_range)
	match action:
		CombatDecision.Action.ATTACK:
			begin_telegraph()
			return Vector3.ZERO
		CombatDecision.Action.HOLD:
			state = State.HOLD
			_hold_decision_left = minf(hold_decision_interval, maxf(0, _charge_wait))
			return Vector3.ZERO
		_:
			state = State.PURSUIT
			return pursue_player(delta)

func reposition_move(delta: float, _distance: float) -> Vector3:
	var away := global_position - last_known_position
	away.y = 0
	if away.length_squared() < 0.01: away = global_basis.z
	away = away.normalized()
	var side := away.cross(Vector3.UP) * _reposition_side
	_reposition_blocked += delta
	# Bound one adjustment to 0.75m at the default speed, then reuse aisle escape.
	if _reposition_blocked >= 0.375 or (test_move(global_transform, side * 0.7) and test_move(global_transform, -side * 0.7)):
		_reposition_blocked = 0
		_pursuit_detour_left = 1.0
		_route_wait = 0
		state = State.PURSUIT
		return pursue_player(delta)
	if test_move(global_transform, side * 0.7):
		_reposition_side *= -1
		side = -side
	return side * orbit_speed

func cancel_attack(reason: String) -> void:
	# Telegraph damage delays; actual charge damage terminates the execution.
	if attack_committed:
		attack_cancel_count += 1
		last_attack_cancel = reason
	attack_committed = false
	_charge_started = false
	_attack_target = null
	_attack_resume_pending = false
	_attack_path_blocked = 0
	telegraph_remaining = 0
	if state in [State.TELEGRAPH, State.CHARGE]: state = State.HOLD

func resume_telegraph() -> void:
	# One logical warning stays visible through the overlay; no enter or timer reset.
	_attack_resume_pending = false
	_attack_path_blocked = 0
	attack_resume_count += 1

func advance_committed_attack(delta: float) -> void:
	if not telegraph_active: return # Executing charge must never re-enter preparation.
	if not is_aggro or not valid_attacker(_attack_target):
		cancel_attack("target_invalid")
		return
	# Recheck from the recoil position, including the full boss width, before execution.
	pursuit_planner.refresh_exclusions()
	var destination := _attack_target.global_position
	var offset := destination - global_position
	offset.y = 0
	var clear := offset.length_squared() > 0.01 and can_see(_attack_target) and clear_combat_lane(destination)
	if not clear:
		_attack_path_blocked += delta
		if _attack_path_blocked >= committed_path_timeout:
			cancel_attack("path_blocked")
			_lane_wait = 0
		return
	last_known_position = destination
	if _attack_resume_pending or _attack_path_blocked > 0:
		resume_telegraph()
		_left = telegraph_remaining
		return # Preserve the exact paused progress on the resume tick.
	telegraph_remaining = maxf(0, telegraph_remaining - delta)
	_left = telegraph_remaining
	if _left > 0: return
	# The warning tracks the current target. Only actual charge motion locks direction.
	charge_direction = offset.normalized()
	look_at(global_position + charge_direction, Vector3.UP)
	# Phase, direction lock, start count and motor all begin on this same tick.
	_charge_started = true
	charge_count += 1
	state = State.CHARGE
	_left = charge_duration

func cart_supports(cart: ShoppingCart, rider: CharacterBody3D) -> bool:
	var local := cart.to_local(rider.global_position)
	if absf(local.x) > 0.95 or absf(local.z) > 1.05 or local.y < 0.2 or local.y > 1.5: return false
	var ray := PhysicsRayQueryParameters3D.create(rider.global_position + Vector3.UP * 0.08, rider.global_position - Vector3.UP * 0.25, 1)
	ray.exclude = [rider.get_rid(), get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider == cart

func clear_combat_lane(destination: Vector3) -> bool:
	# The existing 1m CharacterHitArea reaches the player before body centres meet.
	# Do not demand a 0.63m boss sphere fit at a player standing beside a cart.
	var offset := destination-global_position
	offset.y = 0
	var endpoint := destination-offset.normalized()*minf(0.8,offset.length()*0.5)
	if pursuit_planner.clear_segment(global_position,endpoint): return true
	# A low cart carrying the target is a chargeable physical obstacle, not a
	# walkable destination. Only planning may omit that cart; move_and_slide and
	# existing collision impulses still stop/push it. Walls/other carts stay solid.
	if not valid_attacker(aggro_target): return false
	for cart in get_tree().get_nodes_in_group("shopping_cart"):
		if not cart is ShoppingCart or cart.is_queued_for_deletion(): continue
		if not cart_supports(cart, aggro_target): continue
		var saved := pursuit_planner.exclusions.duplicate()
		pursuit_planner.exclusions.append(cart.get_rid())
		var lane := pursuit_planner.clear_segment(global_position,endpoint)
		pursuit_planner.exclusions.assign(saved)
		if lane: return true
	return false

func observe_combat_inactivity(delta: float) -> void:
	var contact_happened := contact_damage_count != _observed_contact_count
	_observed_contact_count = contact_damage_count
	# Deliberate cooldown and damage/recovery windows are not combat failures.
	if not is_aggro or not valid_attacker(aggro_target) or combat_distance() > charge_range or attack_committed or damage_reaction_active() or state in [State.CHARGE, State.CHARGE_RECOVERY, State.STAGGER, State.RECOIL, State.DEFEATED] or _spacing_grace > 0 or _charge_wait > 0 or contact_happened:
		combat_inactive_time = 0
		return
	combat_inactive_time += delta
	if combat_inactive_time < combat_inactivity_window: return
	combat_inactivity_recovery_count += 1
	print("RAT INACTIVITY pos=", global_position, " distance=", combat_distance(), " state=", state, " cooldown=", _charge_wait, " lane=", _clear_attack_lane)
	combat_inactive_time = 0
	_hold_decision_left = 0
	_lane_wait = 0
	_route_wait = 0
	_pursuit_detour_left = 0
	pursuit_route.clear()
	combat_move(0) # Keep target and use the same attack/path policy as normal ticks.

func observe_combat_progress(delta: float) -> void:
	if not is_aggro or attack_committed or damage_reaction_active() or state not in [State.PURSUIT,State.REPOSITION]:
		local_no_progress_time = 0
		_escape_left = 0
		return
	if local_no_progress_time == 0:
		_progress_origin = global_position
		_progress_distance = combat_distance()
	local_no_progress_time += delta
	var moved := Vector2(global_position.x-_progress_origin.x,global_position.z-_progress_origin.z).length()
	if moved >= pursuit_minimum_progress or _progress_distance-combat_distance() >= pursuit_minimum_progress:
		local_no_progress_time = 0
		combat_recovery_stage = 0
		return
	if local_no_progress_time < pursuit_progress_window: return
	combat_recovery_count += 1
	combat_recovery_stage = combat_recovery_stage % 5 + 1
	var collisions := []
	for i in get_slide_collision_count(): collisions.append(str(get_slide_collision(i).get_collider()))
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 3
	query.shape = sphere
	query.transform.origin = global_position+Vector3.UP
	query.exclude = [get_rid()]
	print("RAT RECOVERY stage=",combat_recovery_stage," pos=",global_position," target=",last_known_position," distance=",combat_distance()," state=",state," route=",pursuit_route," window=",local_no_progress_time," cooldown=",_charge_wait," lane=",_clear_attack_lane," overlap=",body_contact_sample(last_known_position).w," slides=",collisions," nearby=",get_world_3d().direct_space_state.intersect_shape(query,16))
	local_no_progress_time = 0
	_lane_wait = 0
	match combat_recovery_stage:
		1:
			combat_move(0) # Reevaluate stale state/lane before attempting another path.
		2:
			pursuit_route = pursuit_planner.build(global_position,last_known_position,true)
			_route_wait = pursuit_progress_window
			_pursuit_detour_left = pursuit_progress_window
		3,4:
			var forward := last_known_position-global_position
			forward.y = 0
			var side := forward.normalized().cross(Vector3.UP)
			if side.length_squared() < 0.1: side = global_basis.x
			for sign_value in [1.0,-1.0]:
				var offset: Vector3 = side*sign_value*(1.0 if combat_recovery_stage == 3 else 0.6)
				if not test_move(global_transform,offset):
					_escape_goal = global_position+offset
					_escape_left = 0.7
					break
		5:
			pursuit_route.clear()
			_route_wait = 0
			_pursuit_detour_left = 0
			state = State.HOLD
			_spacing_grace = post_hit_grace
