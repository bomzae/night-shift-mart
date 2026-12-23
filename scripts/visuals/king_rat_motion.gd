extends Node3D
## Presentation only. No actor movement, physics body, camera or shared RNG.
const MODEL := preload("res://assets/characters/king_rat/king_rat.glb")
const WALK_METRES := .86
const RUN_METRES := 1.52
var player: AnimationPlayer
var parts: Dictionary[StringName, Node3D] = {}
var tail: MeshInstance3D
var clip: StringName
var phase := 0.0
var impacts := 0
var _last_impact := -1
var _impact_left := 0.0
var _contact_age := 0.0
var _still := 1.0
var _from: Dictionary[StringName, Transform3D] = {}
var _mix := 1.0
var _blink_clock := 1.2
var _rng := RandomNumberGenerator.new()
var _last_yaw := 0.0
var _lag := 0.0
var _alert := 0.0
var _stream := 0.0
var _probe := PhysicsRayQueryParameters3D.new()
var _clearance := 1.0
var _probe_time := 0.0
var _seat: Dictionary[StringName, Transform3D] = {}
var _brace := 0.0
var _last_normal := Vector3.ZERO
var _front := PhysicsRayQueryParameters3D.new()

func _ready() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	model.rotation.y = PI # Blender -Y exports along +Z. Actor looks down -Z.
	player = model.get_node("AnimationPlayer")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for node: Node3D in model.find_children("*","Node3D",true,false):
		if node is MeshInstance3D:
			if node.mesh.get_blend_shape_count() == 2: tail = node
		elif node.name != &"KingRat_DirectionB":
			parts[node.name] = node
	_pose(&"Idle",0,0)
	# Rest targets for a short, feet-first stop at solid scenery.
	for key in [&"Mass",&"Head",&"Throat",&"ForePawL",&"ForePawR",&"ForeLegL",&"ForeLegR",&"ForeLengthL",&"ForeLengthR"]:
		_seat[key] = parts[key].transform
	_front.collision_mask = 1

func _pose(next: StringName, at: float, dt: float) -> void:
	if next != clip:
		if not clip.is_empty():
			for key in parts: _from[key] = parts[key].transform
			_mix = 0.0
		clip = next
		player.play(clip)
	phase = clampf(at,0,1)
	player.seek(phase * player.current_animation_length,true)
	if _mix < 1:
		_mix = minf(1.0,_mix + dt / (.19 if clip == &"Idle" else (.062 if clip == &"Charge" else .105)))
		var weight := smoothstep(0,1,_mix)
		for key in parts:
			parts[key].transform = _from[key].interpolate_with(parts[key].transform,weight)

func sync(rat: KingRat, dt: float) -> void:
	var travel := rat.get_position_delta().slide(Vector3.UP)
	var distance := travel.length()
	var walking := distance > .08 * dt
	_still = 0 if walking else _still + dt
	var next := &"Idle"
	var at := 0.0
	if rat.is_defeated:
		next = &"Defeat"
		at = 1.0 - rat._left / rat.defeat_time
	elif rat.telegraph_active:
		next = &"Telegraph"
		at = 1.0 - rat.telegraph_remaining / rat.telegraph_time
	elif rat.state == KingRat.State.CHARGE:
		next = &"Charge"
		at = fposmod((phase if clip==next else 0.0)+distance/RUN_METRES,1.0)
		_collision(rat)
	elif rat.state == KingRat.State.CHARGE_RECOVERY:
		next = &"Recovery"
		at = 1.0 - rat._left / rat.charge_recovery_time
	elif walking or (clip==&"Walk" and _still<.15):
		next = &"Walk"
		at = fposmod((phase if clip==next else 0.0)+distance/WALK_METRES,1.0)
	else:
		at = fposmod((phase if clip==next else 0.0)+dt/3.2,1.0)
	_pose(next,at,dt)
	# Face travel on detours without turning the physics root away from its target.
	var yaw := 0.0
	if walking and clip==&"Walk" and not rat.damage_reaction_active():
		var local := rat.global_basis.inverse()*travel
		yaw = atan2(-local.x,-local.z)
	rotation.y = lerp_angle(rotation.y,yaw,1-exp(-dt*(15 if clip==&"Walk" else 32)))
	# The original actor's recoil is measured at the feet. Cancel the ground
	# pivot tilt here and put that reaction on the head and chest instead.
	rotation.x = -rat.visual.rotation.x
	_brace_at_obstacle(rat,dt)
	_secondary(rat,dt)
	_tail_motion(rat,dt)

func _brace_at_obstacle(rat: KingRat,dt: float) -> void:
	# The projecting snout and toes lead the 65 cm capsule. Only a solid
	# barrier can fold the shoulders back. Never steer or move the actor.
	var flank := Vector3.ZERO
	var distance := 1.38
	_front.from = rat.global_position+Vector3.UP*.56
	_front.to = _front.from-global_basis.z*distance
	var obstacle := get_world_3d().direct_space_state.intersect_ray(_front)
	if not obstacle.is_empty() and (obstacle.collider is StaticBody3D or obstacle.collider is ShoppingCart):
		distance = _front.from.distance_to(obstacle.position)
		_last_normal = obstacle.normal
	elif not _last_normal.is_zero_approx():
		# A turn can leave the wide flank against the same wall.
		_front.to = _front.from-_last_normal*.75
		obstacle = get_world_3d().direct_space_state.intersect_ray(_front)
		if obstacle.is_empty() or not (obstacle.collider is StaticBody3D or obstacle.collider is ShoppingCart):
			_last_normal = Vector3.ZERO
	if not _last_normal.is_zero_approx():
		var gap := _front.from.distance_to(obstacle.position)
		flank = parts.Mass.get_parent_node_3d().global_basis.inverse()*_last_normal*clampf(.718-gap,0,.068)
	var weight := clampf((1.34-distance)/.68,0,1)
	_brace = maxf(weight,move_toward(_brace,0,dt*5))
	if _brace<=0 and flank.is_zero_approx(): return
	# A charge into a wall lifts the forequarters. Keep the hind feet,
	# facial overlays and the independent tail on their existing tracks.
	var fold := _brace if clip!=&"Defeat" else _brace*.23
	for key in _seat:
		parts[key].transform = parts[key].transform.interpolate_with(_seat[key],fold)
	parts.Mass.position += flank
	parts.Head.position += flank
	parts.Head.position.z -= .127*_brace
	for paw in [&"ForePawL",&"ForePawR",&"ForeLegL",&"ForeLegR"]:
		parts[paw].position.z -= .139*_brace

func _collision(rat: KingRat) -> void:
	if rat.charge_count == _last_impact: return
	var hit := not rat._hit_targets.is_empty()
	for idx in rat.get_slide_collision_count():
		if absf(rat.get_slide_collision(idx).get_normal().y)<.6: hit = true
	if hit:
		_last_impact = rat.charge_count
		impacts += 1
		_impact_left = .38

func _secondary(rat: KingRat,dt: float) -> void:
	_blink_clock -= dt
	if _blink_clock < -.145: _blink_clock = _rng.randf_range(2.1,4.6)
	var blink := sin(PI*clampf(-_blink_clock/.145,0,1))
	if rat.telegraph_active or rat.is_defeated: blink = 0
	var hit := rat._pose_left / rat._reaction_duration
	var fade := _impact_left/.38
	var bounce := fade*sin(11*(1-fade))
	var wobble := fade*sin(11*(1-fade)-.85)
	_impact_left = maxf(0,_impact_left-dt)
	var turn := wrapf(rat.rotation.y+rotation.y-_last_yaw,-PI,PI)
	_last_yaw = rat.rotation.y+rotation.y
	_lag = clampf(_lag*exp(-dt*7)-turn*.48,-.32,.32)
	for side in ["L","R"]:
		var s := -1 if side=="L" else 1
		var eye := parts["Eye"+side]
		eye.scale.y *= 1.0-.94*maxf(blink,smoothstep(.12,.62,hit))
		parts["Ear"+side].rotation.z += s*(bounce*.15 + hit*.17)
		parts["Cheek"+side].position.y += wobble*.014+hit*.01
		parts["Cheek"+side].scale.x *= 1.0+bounce*.044
		parts["Pupil"+side].position.x += _lag*.019
	parts["Head"].rotation.x -= hit*.108
	parts["Head"].position.z -= .04*bounce
	parts["Belly"].scale.z *= 1.0-.026*bounce
	parts["Belly"].scale.x *= 1.0+.022*bounce
	parts["Jaw"].position.y += hit*.008
	parts["Muzzle"].rotation.x -= hit*.04
	parts["Basket"].rotation.z += .135*wobble+.075*hit
	parts["Basket"].position.y += .016*hit
	parts["Handle"].rotation.x += .058*wobble
	parts["Tail"].rotation.y += _lag + .055*wobble

func _tail_motion(rat: KingRat,dt: float) -> void:
	# Two continuous shapes on one tapered tube. Query only scenery along
	# the outer arc, retracting the silhouette in narrow aisles.
	_stream = move_toward(_stream,float(clip==&"Charge"),dt*6)
	_alert = minf(1.0-_stream,move_toward(_alert,float(clip==&"Telegraph"),dt*4))
	tail.set_blend_shape_value(0,_alert)
	tail.set_blend_shape_value(1,_stream)
	_probe_time -= dt
	if _probe_time<=0:
		_probe_time = .05
		_probe.from = rat.global_position + Vector3.UP*.22
		_probe.to = _probe.from + global_basis*Vector3(-1.08,0,.15).lerp(Vector3(0,0,2.23),_stream)
		_probe.exclude = [rat.get_rid()]
		_probe.collision_mask = 1
		var contact := get_world_3d().direct_space_state.intersect_ray(_probe)
		_clearance = 1.0
		if not contact.is_empty():
			_clearance = clampf((_probe.from.distance_to(contact.position)-.33)/(_probe.from.distance_to(_probe.to)-.31),.34,1)
	var tail_node := parts["Tail"]
	_contact_age = move_toward(_contact_age,1-_clearance,dt*8)
	tail_node.scale = Vector3(1-_contact_age*(1-_stream),1,minf(1-_contact_age*_stream,1-.44*_brace*(1-_stream)))
