extends "res://tests/fixture13_7.gd"
## Snapshot the physical shelves, after real rigid-body settlement.
func check_plan() -> void:
	var file := FileAccess.open("res://artifacts/prompt14_19/qa/shelf-plan-14-19.csv", FileAccess.READ)
	file.get_csv_line()
	var racks := {}
	var points := {}
	var owners := {}
	var checked := {}
	var stock := {}
	var capacity := {}
	var value := 0
	while file.get_position()<file.get_length():
		var row := file.get_csv_line()
		if row.size() < 14: continue
		var id := row[0]
		var key := &"vacuum_cleaner" if id=="S22" else StringName(row[12])
		var shelf: StockShelf = mart.get_node("Shelves/"+row[1])
		var ground := shelf.point_owner if shelf.point_owner else shelf
		var definition := ProductCatalog.find(key)
		if not racks.has(id):
			racks[id] = []
			points[id] = Vector2(shelf.position.x,shelf.position.z)
			owners[id] = ground
		check(not checked.has(row[1]) and owners[id] == ground and int(row[5]) == racks[id].size()+1 and
			Vector2(shelf.position.x,shelf.position.z).distance_to(Vector2(float(row[2]),float(row[3]))) < .0001 and
			absf(angle_difference(shelf.rotation.y,float(row[4]))) < .0001 and
			is_equal_approx(shelf.tier_height,float(row[6])), id+" fixed node/pose/tier "+row[1])
		var limit := int(row[7])
		if row[1]=="DetergentShelf": limit = 8
		if row[1]=="ShampooShelf_cooking_oil": limit = 6
		check(shelf.accepted_type==key and not definition.legacy and shelf._label.text==definition.display_name.to_upper()
			and shelf.stock_count==int(row[13]) and shelf.stock_count>0 and shelf.max_stock==limit,
			id+" plan, display, settled stock and capacity "+row[1])
		checked[row[1]] = true
		racks[id].append(key)
		stock[key] = stock.get(key,0)+shelf.stock_count
		capacity[key] = capacity.get(key,0)+limit
		value += shelf.stock_count*definition.price
	var combos := {}
	var duplicates := 0
	for a: String in racks:
		if racks[a].size()>1:
			racks[a].sort()
			combos[",".join(racks[a])] = true
		for b: String in racks:
			if a>=b or points[a].distance_to(points[b])>8.1: continue
			for key in racks[a]:
				if key in racks[b]: duplicates+=1
	check(racks.size()==37 and checked.size()==56 and checked.size()==mart.get_node("Shelves").get_child_count()
		and combos.size()==13 and duplicates==0,"37 racks, 56 zones, 13 unique multi-tier sets, no common ID within 8.1 m")
	check(mart.get_node("Products").get_child_count()==131 and value==6796 and stock.size()==18,
		"131 active products at $6796")
	var total := 0
	var first_load := [&"can",&"watermelon",&"tv",&"can",&"watermelon",&"microwave"]
	for key in ProductCatalog.ids():
		var primary: StockShelf = mart.get_node("Shelves/"+ProductCatalog.find(key).shelf_name)
		check(primary.accepted_type==key and capacity[key]-stock[key]>=2+first_load.count(key), "primary, first load and one regular pair "+key)
		total+=capacity[key]
	check(total==318, "318 slots")

func snapshot() -> void:
	for s: StockShelf in mart.get_node("Shelves").get_children():
		var d := ProductCatalog.find(s.accepted_type)
		var poses := []
		for body in s.stocked_objects:
			var local := s.to_local(body.global_position)
			var angle := (s.global_basis.inverse()*body.global_basis).get_euler()
			poses.append([local.x,local.y,local.z,angle.x,angle.y,angle.z])
		print("RACK ",JSON.stringify({"node":s.name,"x":s.position.x,"z":s.position.z,"yaw":s.rotation.y,
			"height":s.tier_height,"clearance":s.tier_clearance,"opening":s.opening_clearance(),
			"root":s.point_owner.name if s.point_owner else s.name,"span":s.shopping_point_span,
			"id":s.accepted_type,"label":s._label.text,"qty":s.stock_count,"capacity":s.max_stock,
			"price":d.price,"kg":d.weight,"poses":poses}))
	var delivery: DeliveryManager = mart.get_node("Delivery")
	delivery.arrive()
	await frames(120)
	for item in delivery.shipment:
		print("FIRST ",JSON.stringify([item.product_type,item.price,item.weight,interaction.damage_for(item.price,1),interaction.throw_speed(item.weight,1)]))
	var expected := [&"can",&"watermelon",&"tv",&"can",&"watermelon",&"microwave"]
	var rotation := {}
	for batch in 7:
		if batch>0:
			delivery.arrive()
			await frames(110)
		check(delivery.shipment.size()==6,"six physical products on delivery %d"%(batch+1))
		for item in delivery.shipment:
			check(not item.definition.legacy and delivery._on_pallet(item), "active shipment "+item.product_type)
			if batch==0: expected.erase(item.product_type)
			else: rotation[item.product_type] = rotation.get(item.product_type,0)+1
		delivery.depart()
		await frames(4)
	check(expected.is_empty() and rotation.size()==18,"first manifest and six subsequent shipments")
	for id in ProductCatalog.ids(): check(rotation.get(id)==2, "one pair "+id)
	check(mart.get_node("AutoStock").top_up()==187, "one full restock")
	check(mart.get_node("AutoStock").top_up()==0, "repeat cannot overfill")
	await frames(180)
	for s: StockShelf in mart.get_node("Shelves").get_children():
		print("FULL ",s.name," ",s.stock_count," ",s.max_stock)
		check(s.stock_count == s.max_stock, "full "+s.name)

func run_checks() -> void:
	await starter_main()
	check_plan()
	await snapshot()
	print("layout completed failures: ", failures)
	quit(1 if failures else 0)
