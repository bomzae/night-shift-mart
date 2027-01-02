extends Node3D
@export var auto_stock_on_start: bool = false
@export var shift_duration_seconds: float = 1200.0
@export var starter_stock_enabled: bool = true
@export_range(0.0, 1.0) var initial_fill_ratio: float = 0.4
## Runtime primitive geometry; the reusable product/cart/player scenes own behavior.

func _ready() -> void:
	var wall := Color(0.48, 0.51, 0.55)
	Graybox.box($StoreFloor, "Floor", Vector3(72, 0.4, 36), Vector3(0, -0.2, 18), Color(0.4, 0.43, 0.46))
	Graybox.box($Backroom, "Floor", Vector3(18, 0.4, 3), Vector3(0, -0.2, -1.5), Color(0.32, 0.37, 0.4))
	Graybox.box($LoadingArea, "Floor", Vector3(18, 0.4, 3), Vector3(0, -0.2, -4.5), Color(0.28, 0.3, 0.32))
	for x in [-36, 36]:
		Graybox.box(self, "Boundary", Vector3(0.25, 3, 36), Vector3(x, 1.5, 18), wall)
	for x in [-9, 9]:
		Graybox.box(self, "RearBoundary", Vector3(0.25, 3, 6), Vector3(x, 1.5, -3), wall)
	for z in [-6]:
		Graybox.box(self, "Boundary", Vector3(18, 3, 0.25), Vector3(0, 1.5, z), wall)
	Graybox.box(self, "FrontLeft", Vector3(30, 3, 0.25), Vector3(-21, 1.5, 36), wall)
	Graybox.box(self, "FrontRight", Vector3(36, 3, 0.25), Vector3(18, 1.5, 36), wall)
	for x in [-22.5, 22.5]:
		Graybox.box(self, "WingRear", Vector3(27, 3, 0.25), Vector3(x, 1.5, 0), wall)
	Graybox.box(self, "Outside", Vector3(6, 0.4, 4), Vector3(-3, -0.2, 38), Color(0.25, 0.35, 0.3))
	Graybox.sign(self, "EXIT  ~_~ →", Vector3(-3, 2.5, 38), Color.LIME_GREEN)
	# One centered 5m rear door, directly joining dispatch and the main aisle.
	for doorway in [Vector2(0, 0)]:
		var left_end: float = doorway.x - 2.5
		var right_start: float = doorway.x + 2.5
		Graybox.box(self, "Partition", Vector3(left_end + 9, 3, 0.25), Vector3((-9 + left_end) / 2, 1.5, doorway.y), wall)
		Graybox.box(self, "Partition", Vector3(9 - right_start, 3, 0.25), Vector3((9 + right_start) / 2, 1.5, doorway.y), wall)
	Graybox.sign($LoadingArea, "↓ LOADING", Vector3(-3, 2.6, -5), Color.GOLD)
	Graybox.sign($Backroom, "BACKROOM / DELIVERY", Vector3(0, 2.6, -1))
	Graybox.sign($StoreFloor, "STORE", Vector3(0, 2.8, 3))
	Graybox.box($StoreFloor, "CheckoutReserved", Vector3(3, 0.025, 2), Vector3(11, 0.015, 34), Color(0.55, 0.5, 0.25), false)
	Graybox.box($Entrance, "DoorMarker", Vector3(6, 0.03, 0.3), Vector3(0, -1.23, 0), Color(0.25, 0.5, 0.55), false)
	Graybox.sign($Entrance, "ENTRANCE", Vector3(0, 1.8, -0.1))
	_build_supermarket_sections()
	var auto_stock := AutoStock.new()
	auto_stock.name = "AutoStock"
	auto_stock.auto_stock_on_start = auto_stock_on_start
	add_child(auto_stock)
	var families := Node3D.new()
	families.name = "LostFamilies"
	families.set_script(preload("res://scripts/systems/lost_family_manager.gd"))
	add_child(families)
	var accidents := Node3D.new()
	accidents.name = "Accidents"
	accidents.set_script(preload("res://scripts/systems/accident_manager.gd"))
	add_child(accidents)
	var mop := preload("res://scenes/interactables/mop.tscn").instantiate()
	mop.position = Vector3(7.5, 0.85, -1.5)
	add_child(mop)
	var fires := Node3D.new()
	fires.name = "Fires"
	fires.set_script(preload("res://scripts/systems/fire_manager.gd"))
	add_child(fires)
	var thieves := ThiefManager.new()
	thieves.name = "Thieves"
	add_child(thieves)
	var team := TeamLifeManager.new()
	team.name = "TeamLife"
	add_child(team)
	var boss_manager := KingRatManager.new()
	boss_manager.name = "Bosses"
	add_child(boss_manager)
	var tourist_bus := TouristBus.new()
	tourist_bus.name = "TouristBus"
	add_child(tourist_bus)
	for location in [Vector3(6.2, 0.45, -1.5), Vector3(16.0, 0.45, 17.0)]:
		var extinguisher := preload("res://scenes/interactables/fire_extinguisher.tscn").instantiate()
		extinguisher.position = location
		add_child(extinguisher)
		Graybox.sign(self, "[F]", location + Vector3.UP * 1.4, Color.ORANGE_RED)

	var day := DayManager.new()
	day.name = "DayManager"
	day.shift_duration_seconds = shift_duration_seconds
	add_child(day)

# Physical node paths remain stable even when a rack changes product.
func _floor_section(key: String, id: StringName, count: int, limit: int, x: float, z: float, yaw := 180.0, span := .95) -> void:
	var shelf := StockShelf.new()
	var data := ProductCatalog.find(id)
	shelf.name = key
	shelf.accepted_type = id
	shelf.starter_count = count
	shelf.max_stock = limit
	shelf.shelf_color = data.tint
	shelf.position = Vector3(x, 0, z)
	shelf.rotation_degrees.y = yaw
	shelf.shopping_point_span = span
	shelf.use_catalog_tier = key == data.shelf_name
	$Shelves.add_child(shelf)

func _upper_section(key: String, id: StringName, count: int, base_key: String, height: float, clearance := .5) -> void:
	var base: StockShelf = $Shelves.get_node(base_key)
	var data := ProductCatalog.find(id)
	var tier := StockShelf.new()
	tier.name = key
	tier.accepted_type = id
	tier.starter_count = count
	tier.max_stock = data.shelf_capacity
	tier.shelf_color = data.tint
	if key == data.shelf_name: tier.shopping_point_span = .8
	tier.use_catalog_tier = false
	tier.tier_height = height
	tier.tier_clearance = clearance
	tier.transform = base.transform
	tier.point_owner = base
	$Shelves.add_child(tier)

func _build_supermarket_sections() -> void:
	# Same creation and shopping order as the original islands. Counts belong
	# to Day 1, independent of each product's full refill capacity.
	$Shelves/CanShelf.starter_count = 3 # S15
	$Shelves/WatermelonShelf.starter_count = 2 # S21
	$Shelves/ApplianceShelf.starter_count = 1 # S22
	_floor_section("BreadShelf", &"bread", 3, 8, -14, 3, 90, .8) # S10
	_floor_section("MilkShelf", &"milk", 3, 8, -14, 9.3, 90, .8) # S11
	_floor_section("GlassDrinkShelf", &"glass_drink", 2, 8, -14, 15.6, 90, .8) # S12
	_floor_section("DetergentShelf", &"shampoo", 3, 8, 14, 3, -90, .8) # S25
	_floor_section("FryingPanShelf", &"frying_pan", 2, 4, -7, 12, 180, .8) # S16
	_floor_section("MicrowaveShelf", &"microwave", 1, 3, 14, 9.3, -90, .8) # S26
	_floor_section("TVShelf", &"tv", 1, 2, 14, 15.6, -90, .8) # S27
	_upper_section("ChipsShelf", &"chips", 3, "CanShelf", 0.95) # S15
	_upper_section("InstantNoodlesShelf", &"instant_noodles", 3, "CanShelf", 0.55, .35) # S15
	_upper_section("CerealShelf", &"cereal", 3, "BreadShelf", 0.65) # S10
	_upper_section("JuiceShelf", &"juice", 3, "MilkShelf", 0.65) # S11
	_floor_section("CookingOilShelf", &"cooking_oil", 3, 8, 23, 6, 180, .8) # S30
	_floor_section("ShampooShelf", &"shampoo", 3, 8, 23, 12, 180, .8) # S31
	_floor_section("ToiletPaperShelf", &"toilet_paper", 2, 4, 23, 18, 180, .8) # S32
	_floor_section("RiceBagShelf", &"instant_noodles", 3, 4, -23, 18, 180, .8) # S05
	_floor_section("VacuumCleanerShelf", &"vacuum_cleaner", 2, 4, 29.5, 12, 180, .8) # S36

	_floor_section("ZoneSection0_0", &"rice_bag", 2, 4, -29, 24) # S03
	_floor_section("ZoneSection0_1", &"juice", 2, 4, -21, 24) # S08
	_floor_section("ZoneSection0_2", &"rice_bag", 2, 4, -13, 24) # S13
	_floor_section("ZoneSection0_3", &"milk", 2, 4, -6, 24) # S17
	_floor_section("ZoneSection0_4", &"frying_pan", 2, 4, 6, 24) # S19
	_floor_section("ZoneSection0_5", &"microwave", 1, 3, 13, 24) # S23
	_floor_section("ZoneSection0_6", &"tv", 1, 2, 21, 24) # S28
	_floor_section("ZoneSection0_7", &"vacuum_cleaner", 2, 4, 29, 24) # S33

	_floor_section("ZoneSection1_0", &"can", 2, 4, -29, 30) # S04
	_floor_section("ZoneSection1_1", &"milk", 2, 4, -21, 30) # S09
	_floor_section("ZoneSection1_2", &"glass_drink", 1, 4, -13, 30) # S14
	_floor_section("ZoneSection1_3", &"cereal", 2, 4, -6, 30) # S18
	_floor_section("ZoneSection1_4", &"cooking_oil", 2, 4, 6, 30) # S20
	_floor_section("ZoneSection1_5", &"detergent", 2, 4, 13, 30) # S24
	_floor_section("ZoneSection1_6", &"toilet_paper", 2, 4, 21, 30) # S29
	_floor_section("ZoneSection1_7", &"shampoo", 2, 4, 29, 30) # S34

	_floor_section("RearZone35", &"watermelon", 2, 4, -29, 6) # S01
	_floor_section("RearZone36", &"instant_noodles", 2, 4, -21, 6) # S06
	_floor_section("RearZone37", &"bread", 2, 4, -29, 12) # S02
	_floor_section("RearZone38", &"can", 2, 4, -21, 12) # S07
	_floor_section("RearZone39", &"detergent", 2, 4, 29.5, 6) # S35
	_floor_section("RearZone40", &"tv", 1, 2, 29.5, 18) # S37

	_upper_section("ZoneSection0_1_instant_noodles", &"chips", 4, "ZoneSection0_1", 0.55) # S08
	_upper_section("ZoneSection0_1_can", &"can", 3, "ZoneSection0_1", 1) # S08
	_upper_section("ZoneSection0_2_chips", &"instant_noodles", 3, "ZoneSection0_2", 0.45) # S13
	_upper_section("ZoneSection0_2_can", &"cooking_oil", 3, "ZoneSection0_2", 0.95) # S13
	_upper_section("ZoneSection0_3_cereal", &"can", 3, "ZoneSection0_3", 0.55) # S17
	_upper_section("ZoneSection0_3_chips", &"chips", 3, "ZoneSection0_3", 1.15) # S17
	_upper_section("ZoneSection1_1_instant_noodles", &"bread", 2, "ZoneSection1_1", 0.55) # S09
	_upper_section("ZoneSection1_1_chips", &"cereal", 3, "ZoneSection1_1", 0.95) # S09
	_upper_section("ZoneSection1_2_juice", &"chips", 4, "ZoneSection1_2", 0.65) # S14
	_upper_section("ZoneSection1_3_milk", &"juice", 3, "ZoneSection1_3", 0.55) # S18
	_upper_section("ZoneSection1_4_shampoo", &"instant_noodles", 3, "ZoneSection1_4", 0.75) # S20
	_upper_section("RearZone38_instant_noodles", &"chips", 3, "RearZone38", 0.55) # S07
	_upper_section("RearZone38_chips", &"cereal", 3, "RearZone38", 0.95) # S07
	_upper_section("RearZone37_cereal", &"milk", 3, "RearZone37", 0.55) # S02
	_upper_section("ShampooShelf_cooking_oil", &"detergent", 2, "ShampooShelf", 0.55) # S31

	for entry in [["PRODUCE", 7, 3], ["DRINKS / DAIRY", -14, 9], ["SNACKS / PANTRY", -23, 24], ["HOUSEHOLD", 23, 15], ["COOKWARE", -7, 12], ["ELECTRONICS", 23, 25], ["CHECKOUT", 11, 33]]:
		Graybox.sign(self, entry[0], Vector3(entry[1], 3.4, entry[2]), Color.GOLD)
		Graybox.box(self, "ZoneStripe", Vector3(5, 0.015, 0.3), Vector3(entry[1], 0.01, entry[2] - 2), Color(0.5, 0.45, 0.25), false)
	for pad in [[Vector3(7, 0.003, 6), Vector3(5, 0.004, 4), Color(0.29, 0.43, 0.33)], [Vector3(-14, 0.003, 11), Vector3(6, 0.004, 12), Color(0.3, 0.4, 0.49)], [Vector3(-22, 0.003, 26), Vector3(24, 0.004, 10), Color(0.45, 0.38, 0.3)], [Vector3(26, 0.003, 12), Vector3(12, 0.004, 17), Color(0.36, 0.43, 0.42)], [Vector3(-7, 0.003, 12), Vector3(6, 0.004, 4), Color(0.46, 0.4, 0.3)], [Vector3(20, 0.003, 24), Vector3(29, 0.004, 5), Color(0.4, 0.35, 0.48)]]:
		Graybox.box(self, "ZoneFloor", pad[1], pad[0], pad[2], false)
