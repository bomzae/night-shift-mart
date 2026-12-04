class_name ThiefManager
extends Node3D
signal thief_entered(thief: ThiefCustomer)

@export var enable_thief_test_spawn: bool = true
@export var max_active_thieves: int = 2
@export var high_value_bias: float = 0.25
var thieves_caught: int = 0
var last_spawn_failure: String = ""
var stolen_goods_value: float = 0
var stolen_product_count: int = 0
var last_recovered: GrabbableBody
var recovery_abort_count: int = 0
var recovery_returned_value: float = 0
var _label: Label

func _ready() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	_label = Label.new()
	canvas.add_child(_label)
	HudLayout.stat(_label, 5)
	_update_label()

func _unhandled_input(event: InputEvent) -> void:
	if enable_thief_test_spawn and event.is_action_pressed("debug_spawn_thief") and not event.is_echo() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		spawn_thief()
		get_viewport().set_input_as_handled()

func stock_candidates() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for shelf: StockShelf in get_parent().get_node("Shelves").get_children():
		for product in shelf.stocked_objects:
			if shelf.has_stock(product) and not product.get_meta("broken", false) and not product.scene_file_path.is_empty():
				result.append({"shelf": shelf, "product": product})
	return result

func spawn_thief() -> ThiefCustomer:
	last_spawn_failure = "shift_inactive"
	if not DayManager.allows_activity(self): return null
	var count := get_children().filter(func(n): return n is ThiefCustomer and not n.is_queued_for_deletion()).size()
	last_spawn_failure = "active_cap"
	if count >= max_active_thieves: return null
	var customers: CustomerManager = get_parent().get_node("Customers")
	var at := customers.exit_position()
	var query := PhysicsShapeQueryParameters3D.new()
	var bounds := SphereShape3D.new()
	bounds.radius = 0.4
	query.shape = bounds
	query.transform.origin = at + Vector3.UP * 0.85
	last_spawn_failure = "entrance_blocked"
	var space := get_world_3d().direct_space_state
	query.transform.origin = at + Vector3.UP * 0.85
	var hits := space.intersect_shape(query, 8)
	if not hits.is_empty():
		# If a moving actor happens to occupy the doorway at the scheduled time,
		# use another point along the same entrance instead of consuming the event.
		# Static geometry still fails normally and follows the manager retry policy.
		var dynamic_occupancy := true
		for hit in hits:
			var collider: Object = hit.get("collider")
			if not collider is PhysicsBody3D or collider is StaticBody3D:
				dynamic_occupancy = false
				break
		if not dynamic_occupancy: return null
		var entrance: Node3D = get_parent().get_node("Entrance")
		var side := entrance.global_basis.x
		side.y = 0
		side = side.normalized()
		var found_clear_entry := false
		for offset in [0.75, -0.75, 1.5, -1.5]:
			var candidate: Vector3 = at + side * offset
			query.transform.origin = candidate + Vector3.UP * 0.85
			if space.intersect_shape(query, 1).is_empty():
				at = candidate
				found_clear_entry = true
				break
		if not found_clear_entry: return null
	var thief: ThiefCustomer = preload("res://scenes/interactables/thief_customer.tscn").instantiate()
	thief.manager = customers
	thief.theft_manager = self
	thief.position = at
	var has_target := select_target(thief)
	if has_target:
		thief.theft_state=ThiefCustomer.TheftState.ENTRY
		thief.waypoints=StoreRoutes.via_main(at,Vector3(0,0.01,27))
		# The full-width cross aisle is walkable; arbitrary z values cut through racks.
		thief.browse_point=Vector3((-1 if thief.target_shelf.position.x<0 else 1)*randf_range(8,12),0.01,21)
	add_child(thief)
	if not has_target: thief.leave_empty()
	last_spawn_failure = ""
	thief_entered.emit(thief) # Scheduler registration is still at entry, not at theft.
	return thief

func select_target(thief: ThiefCustomer) -> bool:
	if is_instance_valid(thief.target_shelf): thief.target_shelf.release_shopping_point(thief)
	var candidates := stock_candidates()
	if candidates.is_empty(): return false
	var deep := candidates.filter(func(entry):return entry.shelf.global_position.z<=21 and entry.shelf.global_position.distance_to(escape_position())>12)
	if not deep.is_empty(): candidates.assign(deep)
	var total := 0.0
	for entry in candidates: total += 1 + high_value_bias * log(1 + maxf(0, entry.product.price))
	var draw := randf() * total
	for entry in candidates:
		draw -= 1 + high_value_bias * log(1 + maxf(0, entry.product.price))
		if draw>0 and entry!=candidates.back(): continue
		thief.target_product=entry.product
		thief.target_shelf=entry.shelf
		return true
	return false
func snapshot(product: GrabbableBody) -> Dictionary:
	if product.scene_file_path.is_empty(): return {}
	var settings := {}
	for property in product.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_STORAGE:
			settings[property.name] = product.get(property.name)
	for key in ["gravity_scale", "linear_damp", "angular_damp", "collision_layer", "collision_mask", "physics_material_override", "scale"]:
		settings[key] = product.get(key)
	return {"product_type": product.product_type, "price": product.price, "weight": product.weight, "source_id": product.get_instance_id(), "scene": product.scene_file_path, "settings": settings}

func recover(thief: ThiefCustomer, _player: PhysicsBody3D, recovery_fallback: bool = false) -> bool:
	if not thief.capturable(): return false
	var loot := thief.stolen_item
	var product: GrabbableBody = load(loot.scene).instantiate()
	if loot.settings.has("definition"): product.definition = loot.settings.definition
	for key in loot.settings:
		if key != "definition": product.set(key, loot.settings[key])
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = product.carry_radius
	query.shape = shape
	query.exclude = [thief.get_rid()]
	var found := false
	var location := Vector3.ZERO
	var offsets := [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK, Vector3.ZERO]
	if recovery_fallback:
		for radius in [2.0,3.0]:
			for direction in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]: offsets.append(direction*radius)
	for offset in offsets:
		location = thief.global_position + offset * (product.carry_radius + 0.6) + Vector3.UP * (product.carry_radius + 0.15)
		query.transform.origin = location
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			found = true
			break
	if not found:
		product.free()
		return false # Do not resolve an event without returning the real goods.
	get_parent().get_node("Products").add_child(product)
	product.global_position = location
	last_recovered = product
	thief.stolen_item.clear()
	if not recovery_fallback: thieves_caught += 1
	_update_label()
	return true

func abort_escape(thief: ThiefCustomer) -> void:
	if thief.resolved: return
	recovery_abort_count += 1
	if not thief.stolen_item.is_empty():
		recovery_returned_value += float(thief.stolen_item.price)
		if not recover(thief,null,true):
			# No free physical drop location: neutral accounting, never a false theft.
			thief.stolen_item.clear()
	thief.resolved = true
	thief.queue_free()

func finish_escape(thief: ThiefCustomer) -> void:
	if thief.resolved: return
	if thief.global_position.distance_to(escape_position()) > 0.5: return
	thief.resolved = true
	if not thief.stolen_item.is_empty():
		stolen_goods_value += thief.stolen_item.price
		stolen_product_count += 1
		thief.stolen_item.clear()
	_update_label()
	thief.queue_free()

func escape_position() -> Vector3:
	var entrance: Vector3 = get_parent().get_node("Entrance").global_position
	return Vector3(entrance.x, 0.01, entrance.z + 1.75)

func _update_label() -> void:
	_label.text = "[T] 도둑 체포 %d명" % thieves_caught
