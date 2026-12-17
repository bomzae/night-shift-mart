class_name ThiefCustomer
extends BasicCustomer

enum TheftState { APPROACH, STEAL, ESCAPING, CAPTURED, LEAVING, ENTRY, BROWSING }
@export var escape_speed: float = 3.8
@export var steal_time: float = 0.6
@export var capture_distance: float = 1.8
@export var capture_feedback_time: float = 0.7
var theft_state := TheftState.APPROACH
var theft_manager: Node
var target_product: GrabbableBody
var target_shelf: StockShelf
var stolen_item: Dictionary = {}
var _steal_left: float = 0
var _capture_left: float = 0
var _wish: MeshInstance3D
var _mesh_scale: Vector3
var _product_mode: ProcessMode
var browse_point := Vector3.ZERO
var browsing_visits: int = 0
var target_retries: int = 0

func _ready() -> void:
	separation_multiplier = 0.4
	state = State.EXIT # Reuse waypoint walking without purchase/queue logic.
	super._ready()
	add_to_group("thieves")
	if is_instance_valid(target_product):
		_wish = _purchase_icon(target_product.product_type, 0, 1)
	update_mood()

func _physics_process(delta: float) -> void:
	if theft_state == TheftState.CAPTURED:
		_capture_left -= delta
		velocity = Vector3.ZERO
		if _capture_left <= 0: queue_free()
		return
	if knockdown.active() or fire_reaction.active():
		super._physics_process(delta)
		return
	if theft_state == TheftState.APPROACH or theft_state == TheftState.STEAL:
		if not is_instance_valid(target_product) or not target_shelf.has_stock(target_product):
			leave_empty()
	if theft_state == TheftState.STEAL:
		var facing := target_shelf.global_position
		facing.y = global_position.y
		look_at(facing)
		_steal_left -= delta
		if _steal_left <= 0: steal()
	# Physical tools/products can shove the same NPC motor; no scripted stun.
	for body in _contact_zone.get_overlapping_bodies():
		if body is RigidBody3D and not body is ShoppingCart:
			var away := global_position - body.global_position
			away.y = 0
			var closing: float = body.linear_velocity.dot(away.normalized())
			if closing > 0.1: apply_external_impulse(away.normalized() * minf(5, closing * body.mass) * delta * 8)
	super._physics_process(delta)

func finish_exit() -> void:
	if theft_state == TheftState.ENTRY:
		theft_state = TheftState.BROWSING
		waypoints = StoreRoutes.via_main(global_position,browse_point)
	elif theft_state == TheftState.BROWSING:
		browsing_visits += 1
		approach_target()
	elif theft_state == TheftState.APPROACH:
		theft_state = TheftState.STEAL
		state = State.EVENT_WAIT
		_steal_left = steal_time
	else:
		theft_manager.finish_escape(self)

func recover_progress(level: int) -> void:
	if level == 6 and theft_state in [TheftState.ENTRY,TheftState.BROWSING,TheftState.APPROACH,TheftState.STEAL]:
		recovery_last_action = "abort_theft"
		leave_empty() # Never steal remotely because an approach timed out.
	elif level == 6:
		recovery_last_action = "abort_escape"
		theft_manager.abort_escape(self)
	else:
		super.recover_progress(level)

func approach_target() -> void:
	if not is_instance_valid(target_product) or not is_instance_valid(target_shelf) or not target_shelf.has_stock(target_product):
		if target_retries >= 2 or not theft_manager.select_target(self):
			leave_empty()
			return
		target_retries += 1
		if _wish: _wish.free()
		_wish = _purchase_icon(target_product.product_type, 0, 1)
	var point: int=target_shelf.reserve_shopping_point(self,target_product.global_position)
	if point<0:
		leave_empty()
		return
	theft_state=TheftState.APPROACH
	state=State.EXIT
	waypoints=StoreRoutes.via_main(global_position,target_shelf.shopping_point(point))

func steal() -> void:
	if theft_state != TheftState.STEAL: return
	if not is_instance_valid(target_product) or not target_shelf.has_stock(target_product):
		leave_empty()
		return
	stolen_item = theft_manager.snapshot(target_product)
	if stolen_item.is_empty():
		leave_empty()
		return
	# Exclusive ownership until recovery or exit. Removing the rigid body from
	# physics keeps it out of queries, impacts and held-object interactions.
	if _wish: _wish.hide()
	var item := target_product.get_node("Mesh") as MeshInstance3D
	_mesh_scale = item.scale
	_product_mode = target_product.process_mode
	target_product.set_meta("stolen", true)
	target_product.remove_from_group("grabbable")
	target_product.linear_velocity = Vector3.ZERO
	target_product.angular_velocity = Vector3.ZERO
	target_product.process_mode = PROCESS_MODE_DISABLED
	var size := item.get_aabb().size * _mesh_scale
	item.scale *= minf(1.0, 0.36 / size[size.max_axis_index()])
	var socket := (_mesh as ThiefMotion).embrace(item.get_aabb().size * item.scale)
	target_product.reparent(socket, false)
	target_product.transform = Transform3D.IDENTITY
	target_shelf.refresh_stock(0)
	target_shelf.release_shopping_point(self)
	theft_state = TheftState.ESCAPING
	update_mood()
	DayManager.notify_event(self, &"thief") # Only a successful physical pickup reveals the event.
	move_speed = escape_speed
	start_exit()

func release_goods(products: Node, location: Vector3) -> void:
	target_product.reparent(products, false)
	target_product.global_transform = Transform3D(Basis.IDENTITY, location)
	target_product.get_node("Mesh").scale = _mesh_scale
	target_product.remove_meta("stolen")
	target_product.add_to_group("grabbable")
	target_product.mass = target_product.weight
	target_product.process_mode = _product_mode
	target_product.sleeping = false
	(_mesh as ThiefMotion).release_goods()

func leave_empty() -> void:
	if _wish: _wish.hide()
	if is_instance_valid(target_shelf): target_shelf.release_shopping_point(self)
	theft_state = TheftState.LEAVING
	start_exit()

func start_exit() -> void:
	super.start_exit()
	var outside: Vector3 = theft_manager.escape_position()
	if absf(global_position.x - outside.x) < 1.2 and global_position.z >= manager.exit_position().z - 0.3:
		waypoints.clear()
	# Normal customer's final waypoint is inside the entrance; theft resolves outside.
	waypoints.append(outside)

func capturable() -> bool:
	return theft_state == TheftState.ESCAPING and not resolved and not stolen_item.is_empty()

func capture(player_body: CharacterBody3D) -> bool:
	if not capturable() or KnockdownState.blocked(player_body): return false
	if player_body.global_position.distance_to(global_position) > capture_distance: return false
	if not theft_manager.recover(self, player_body): return false
	resolved = true
	theft_state = TheftState.CAPTURED
	state = State.EVENT_WAIT
	_capture_left = capture_feedback_time
	velocity = Vector3.ZERO
	fire_reaction.remaining = 0
	fire_reaction.cooldown_left = capture_feedback_time + 1
	fire_reaction.tick(0)
	update_mood()
	return true

func update_mood() -> void:
	if not is_instance_valid(_mood): return
	_mood.text = "✓" if theft_state == TheftState.CAPTURED else ("!!" if theft_state == TheftState.ESCAPING else ":)")
	_mood.modulate = Color.LIME_GREEN if theft_state == TheftState.CAPTURED else (Color.ORANGE_RED if theft_state == TheftState.ESCAPING else Color.WHITE)

func _exit_tree() -> void:
	if is_instance_valid(target_shelf): target_shelf.release_shopping_point(self)
	super._exit_tree()
