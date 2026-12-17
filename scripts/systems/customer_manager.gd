class_name CustomerManager
extends Node3D

signal customer_paid(customer: BasicCustomer)

@export var spawn_interval_min: float = 6.0
@export var spawn_interval_max: float = 10.0
@export var max_active_customers: int = 6
@export var absolute_customer_cap: int = 18
var event_spawn_paused: bool = false:
	set(value):
		event_spawn_paused = value
		if is_instance_valid(_spawn_label): _update_spawn_label()
@export var patience_time: float = 25.0
@export var queue_spacing: float = 1.25
@export_range(1, 3) var max_purchase_units: int = 3
@export var spawning_enabled: bool = true:
	set(value):
		spawning_enabled = value
		if is_instance_valid(_spawn_label): _update_spawn_label()
var sales: float = 0.0
var sold_product_count: int = 0
var unpaid_loss: float = 0.0
var unpaid_product_count: int = 0
var npc_recovery_abort_count: int = 0
var npc_recovery_returned_count: int = 0
var npc_recovery_returned_value: float = 0
var npc_recovery_unpaid_loss: float = 0
var customers: Array[BasicCustomer] = []
var queue: Array[BasicCustomer] = []
var _claims: Dictionary = {}
var _timer: float
var _rng := RandomNumberGenerator.new()
var _next_tourist := 0
var _appearances := CustomerAppearance.new()
var checkout: Node3D
var exited_count: int = 0
var transaction_count: int = 0
var _spawn_label: Label

func _ready() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	_spawn_label = Label.new()
	canvas.add_child(_spawn_label)
	HudLayout.stat(_spawn_label, 1)
	_update_spawn_label()
	_rng.randomize()
	_reset_timer()
	checkout = preload("res://scenes/interactables/checkout.tscn").instantiate()
	checkout.manager = self
	checkout.position = Vector3(11, 0, 34)
	add_child(checkout)

func _reset_timer() -> void:
	_timer = _rng.randf_range(maxf(0.1, spawn_interval_min), maxf(maxf(0.1, spawn_interval_min), spawn_interval_max))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_customer_spawn") and not event.is_echo() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		spawning_enabled = not spawning_enabled
		_update_spawn_label()
		print(_spawn_label.text)
		get_viewport().set_input_as_handled()

func _update_spawn_label() -> void:
	_spawn_label.text = "[U] 손님 자동 등장: " + ("켜짐" if spawning_enabled else "꺼짐")
	if event_spawn_paused: _spawn_label.text += " (관광객 응대 중)"

func _physics_process(delta: float) -> void:
	if not DayManager.allows_activity(self): return
	if not spawning_enabled or event_spawn_paused:
		return
	_timer -= delta
	if _timer <= 0:
		spawn_customer()
		_reset_timer()

func exit_position() -> Vector3:
	var entrance: Vector3 = get_parent().get_node("Entrance").global_position
	return Vector3(entrance.x, 0.01, entrance.z - 1.05)

func product_color(type: StringName) -> Color:
	var definition := ProductCatalog.find(type)
	return definition.tint if definition != null else Color.WHITE

func available_goods() -> Array[GrabbableBody]:
	var available: Array[GrabbableBody] = []
	for shelf in get_parent().get_node("Shelves").get_children():
		for body in shelf.stocked_objects:
			if shelf.has_stock(body) and not _claims.has(body.get_instance_id()):
				available.append(body)
	return available

func spawn_customer(requested: Array[StringName] = [], customer_scene: PackedScene = null, event_options: Dictionary = {}) -> BasicCustomer:
	if not DayManager.allows_activity(self): return null
	requested = requested.duplicate()
	var tourist: bool = event_options.get("tourist", false)
	var normal_count := customers.filter(func(c): return not c.get_meta("tourist", false)).size()
	if customers.size() >= absolute_customer_cap or (not tourist and normal_count >= max_active_customers):
		return null
	var spawn_at: Vector3 = event_options.get("position", exit_position())
	for other in customers:
		if other.global_position.distance_to(spawn_at) < 0.85:
			return null # Do not stack new capsules at the door.
	if tourist:
		var query := PhysicsShapeQueryParameters3D.new()
		var bounds := SphereShape3D.new()
		bounds.radius = 0.4
		query.shape = bounds
		query.transform.origin = spawn_at + Vector3.UP * 0.85
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(): return null
	var scene := customer_scene if customer_scene != null else preload("res://scenes/interactables/basic_customer.tscn")
	var customer: BasicCustomer = scene.instantiate()
	customer.manager = self
	customer.patience_time = patience_time
	if tourist:
		customer.set_meta("tourist", true)
		customer.appearance_preset = TouristMotion.TRIPS.keys()[_next_tourist]
		_next_tourist = (_next_tourist + 1) % TouristMotion.TRIPS.size()
	elif customer.visual_scene != null:
		customer.appearance_preset = _appearances.choose(event_options)
	var available := available_goods()
	if requested.is_empty():
		if available.is_empty():
			var catalog := ProductCatalog.ids()
			requested.append(catalog[_rng.randi_range(0, catalog.size() - 1)])
		else:
			var upper := mini(int(event_options.get("max_units", max_purchase_units)), available.size())
			var lower := mini(maxi(1, int(event_options.get("min_units", 1))), upper)
			var count := _rng.randi_range(lower, upper)
			for i in range(count):
				var index := _rng.randi_range(0, available.size() - 1)
				requested.append(available[index].product_type)
				available.remove_at(index)
	available = available_goods()
	customer.purchase_types = requested.duplicate()
	for type in requested:
		for body in available:
			if body.product_type == type:
				customer.goods.append(body)
				customer.purchase_total += body.price
				_claims[body.get_instance_id()] = customer
				available.erase(body)
				break
	customer.position = spawn_at
	# Reach the front aisle before visiting the actual reserved stock.
	customer.waypoints = [Vector3(-3, 0, 34.5), Vector3(0, 0, 34.5)]
	if event_options.has("entry_waypoints"):
		customer.waypoints.assign(event_options.entry_waypoints + customer.waypoints)
	for type in requested:
		if not customer.shopping_types.has(type):
			customer.shopping_types.append(type)
	add_child(customer)
	customers.append(customer)
	return customer

func valid_goods(customer: BasicCustomer) -> bool:
	if customer.goods.size() + customer.picked_items.size() != customer.purchase_types.size() or customer.purchase_types.is_empty():
		return false
	var remaining := customer.purchase_types.duplicate()
	for item in customer.picked_items:
		if not remaining.has(item.product_type):
			return false
		remaining.erase(item.product_type)
	for body in customer.goods:
		if not is_instance_valid(body) or body.is_queued_for_deletion():
			return false
		if not remaining.has(body.product_type):
			return false
		remaining.erase(body.product_type)
		var found := false
		for shelf in get_parent().get_node("Shelves").get_children():
			if shelf.has_stock(body):
				found = true
				break
		if not found or _claims.get(body.get_instance_id()) != customer:
			return false
	return true

func pickup_from_shelf(customer: BasicCustomer, shelf: StockShelf, type: StringName) -> bool:
	# Validate every reserved unit before committing this shelf's pickup. No awaits.
	if customer.resolved or customer.state != BasicCustomer.State.SHOP or customer.shopping_shelf != shelf or customer.visited_types.has(type):
		return false
	for item in customer.picked_items:
		if item.product_type == type:
			return false
	if not valid_goods(customer):
		out_of_stock(customer)
		return false
	var selected: Array[GrabbableBody] = []
	for body in customer.goods:
		if body.product_type == type:
			if not shelf.has_stock(body):
				out_of_stock(customer)
				return false
			selected.append(body)
	if selected.is_empty() or selected.size() != customer.purchase_types.count(type):
		out_of_stock(customer)
		return false
	for body in selected:
		customer.picked_items.append({"product_type": body.product_type, "price": body.price, "source_id": body.get_instance_id()})
		_claims.erase(body.get_instance_id())
		customer.goods.erase(body)
		body.set_meta("sold", true) # Reuse shelf exclusion; payment has not happened yet.
		body.hide()
		body.queue_free()
	shelf.refresh_stock(0.0)
	customer.purchase_total = basket_total(customer)
	for body in customer.goods:
		customer.purchase_total += body.price
	customer.show_pickup(type)
	return true

func basket_total(customer: BasicCustomer) -> float:
	var total := 0.0
	for item in customer.picked_items:
		total += float(item.price)
	return total

func record_unpaid_basket(customer: BasicCustomer) -> void:
	var total := basket_total(customer)
	if not customer.picked_items.is_empty():
		customer.unpaid = true
		unpaid_loss += total
		unpaid_product_count += customer.picked_items.size()
		print("UNPAID LOSS -$%.2f" % total)
	customer.picked_items.clear()

func join_queue(customer: BasicCustomer) -> void:
	if not valid_goods(customer):
		out_of_stock(customer)
		return
	if not queue.has(customer):
		queue.append(customer)
	customer.state = BasicCustomer.State.QUEUE

func queue_position(customer: BasicCustomer) -> Vector3:
	var index := maxi(0, queue.find(customer))
	var row := index / 9
	var column := index % 9 if row % 2 == 0 else 8 - index % 9
	return global_position + Vector3(11 - column * queue_spacing, 0.01, 32.6 - row * queue_spacing)

func current_customer() -> BasicCustomer:
	if queue.is_empty() or queue[0].state != BasicCustomer.State.CHECKOUT:
		return null
	return queue[0]

func release_claims(customer: BasicCustomer) -> void:
	customer.release_shopping_points()
	for id in _claims.keys():
		if _claims[id] == customer:
			_claims.erase(id)
	queue.erase(customer)

func repair_reservations(customer: BasicCustomer) -> void:
	# Never evict another live shopper's legitimate reservation.
	for id in _claims.keys():
		var owner = _claims[id]
		if not is_instance_valid(owner) or owner.resolved or owner.is_queued_for_deletion(): _claims.erase(id)
	for product in customer.goods:
		if is_instance_valid(product) and not product.is_queued_for_deletion() and not _claims.has(product.get_instance_id()):
			for shelf in get_parent().get_node("Shelves").get_children():
				if shelf.has_stock(product): _claims[product.get_instance_id()] = customer
	for shelf in get_parent().get_node("Shelves").get_children(): shelf.prune_shopping_points()

func repair_missing_goods(customer: BasicCustomer) -> bool:
	if customer.resolved: return false
	var needed: Dictionary = {}
	for type in customer.purchase_types: needed[type] = int(needed.get(type, 0)) + 1
	for item in customer.picked_items:
		var type: StringName = item.product_type
		needed[type] = maxi(0, int(needed.get(type, 0)) - 1)
	var kept: Array[GrabbableBody] = []
	for body in customer.goods:
		var usable: bool = is_instance_valid(body) and not body.is_queued_for_deletion() and int(needed.get(body.product_type, 0)) > 0 and _claims.get(body.get_instance_id()) == customer
		if usable:
			for shelf in get_parent().get_node("Shelves").get_children():
				if shelf.has_stock(body): usable = true; break
				usable = false
		if usable:
			kept.append(body)
			needed[body.product_type] = int(needed[body.product_type]) - 1
		else:
			if is_instance_valid(body) and _claims.get(body.get_instance_id()) == customer:
				_claims.erase(body.get_instance_id())
	customer.goods = kept
	for type in needed:
		for _index in range(int(needed[type])):
			var replacement: GrabbableBody
			for candidate in available_goods():
				if candidate.product_type == type:
					replacement = candidate
					break
			if replacement == null: continue
			customer.goods.append(replacement)
			_claims[replacement.get_instance_id()] = customer
	customer.purchase_total = basket_total(customer)
	for body in customer.goods: customer.purchase_total += body.price
	return valid_goods(customer)

func abort_shopping_path(customer: BasicCustomer, reason: String = "path_exhausted") -> void:
	if customer.resolved: return
	var loss_before := unpaid_loss
	npc_recovery_abort_count += 1
	customer.recovery_abort_reason = reason
	var checkout_failed := customer._heading_queue
	release_claims(customer)
	customer.goods.clear() # Unpicked physical stock stays on its shelf.
	customer.shopping_shelf = null
	customer.shopping_point_index = -1
	customer._occupancy_wait = 0
	print("NPC PATH ABORT id=",customer.get_instance_id()," reason=",reason," basket=",customer.picked_items.size()," checkout_failed=",checkout_failed)
	if not customer.picked_items.is_empty() and not checkout_failed:
		customer.purchase_types.clear()
		for item in customer.picked_items: customer.purchase_types.append(item.product_type)
		customer.purchase_total = basket_total(customer)
		customer.shopping_types = customer.visited_types.duplicate()
		customer._heading_queue = true
		customer.state = BasicCustomer.State.STORE
		customer.waypoints = StoreRoutes.via_main(customer.global_position,Vector3(1,0.01,32.6))
	else:
		# A second, impossible checkout route is neutral recovery accounting,
		# not a sale or unpaid departure. Never respawn an already consumed item.
		npc_recovery_returned_count += customer.picked_items.size()
		npc_recovery_returned_value += basket_total(customer)
		customer.picked_items.clear()
		customer.resolved = true
		customer.disappoint()
	npc_recovery_unpaid_loss += unpaid_loss-loss_before

func out_of_stock(customer: BasicCustomer) -> void:
	if customer.resolved:
		return
	# A shelf target becoming unavailable is not an unpaid departure. First
	# reassign the missing requested unit to another live shelf, then settle the
	# physical basket already picked if no replacement exists.
	if repair_missing_goods(customer): return
	var picked := customer.picked_items.duplicate(true)
	release_claims(customer)
	customer.goods.clear()
	customer.release_shopping_points()
	customer.shopping_shelf = null
	customer.shopping_point_index = -1
	customer._occupancy_wait = 0
	customer.scanned = 0
	customer.scan_wait = 0
	customer.purchase_types.clear()
	for item in picked: customer.purchase_types.append(item.product_type)
	customer.purchase_total = basket_total(customer)
	customer.shopping_types = customer.visited_types.duplicate()
	customer.unpaid = false
	if picked.is_empty():
		customer.resolved = true
		customer.disappoint()
		return
	customer._heading_queue = false
	customer.waypoints.clear()
	customer.state = BasicCustomer.State.STORE

func finish(customer: BasicCustomer, paid: bool) -> bool:
	if customer.resolved:
		return false
	if paid and (current_customer() != customer or customer.scanned != customer.purchase_types.size() or customer.scan_wait > 0):
		return false
	if not valid_goods(customer) or not customer.goods.is_empty():
		out_of_stock(customer)
		return false
	# Physical stock was consumed at SHOP; settle the price snapshot exactly once.
	var total := basket_total(customer)
	customer.purchase_total = total
	customer.resolved = true
	customer.unpaid = not paid
	release_claims(customer)
	transaction_count += 1
	if paid:
		sales += total
		sold_product_count += customer.picked_items.size()
		customer.picked_items.clear()
		print("SALES +$%.2f" % total)
		customer_paid.emit(customer)
	else:
		record_unpaid_basket(customer)
	customer.start_exit()
	return true

func remove_customer(customer: BasicCustomer) -> void:
	release_claims(customer)
	customers.erase(customer)
	exited_count += 1
	customer.queue_free()
