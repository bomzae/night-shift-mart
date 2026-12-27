extends "res://tests/prompt14_14_film.gd"
## Keep the existing 20x12 grid spacing. Pan neighbours must fit the .61 m pitch.
func run_checks() -> void:
	output_dir = "res://artifacts/prompt14_16/godot/"
	frames_dir = "res://.godot/householdFilm/"
	goods = ["detergent","frying_pan","shampoo","toilet_paper"]
	throw_key = "frying_pan"
	scale_positions = [1.06,.36,-.26,-.83]
	return_shelf = "FryingPanShelf"
	# Clear the 1.85 m opening via normal look input before aiming back at the deck.
	withdrawal_height = 2.26
	await super.run_checks()

func drop_positions() -> Array:
	return [Vector3(-.45,1.52,-.43),Vector3(.20,1.4,.35),
		Vector3(.49,1.46,-.5),Vector3(-.01,1.53,-.13)]

func check_triangle_budget(old_count: int, current_count: int) -> void:
	check(old_count==240*12, "baseline is 240 original box products")
	check(current_count <= 51200, "240 household meshes within the 14.15 triangle count")
	for i in goods.size():
		var width := ProductCatalog.find(goods[i]).size.x
		var next := ProductCatalog.find(goods[(i+1)%goods.size()]).size.x
		check((width+next)*.5 <= .61, "adjacent benchmark items fit "+goods[i])

func still(key: String, target: Vector3, offset: Vector3, both := false) -> void:
	await super.still(key,target,offset,both)
	if key.begins_with("hold_"):
		await super.still(key.replace("hold_", "grip_"),target,Vector3(-.66,1.36,-1.56))

func cart_load() -> void:
	await super.cart_load()
	player.position = Vector3(0,.01,20)
	player.rotation = Vector3.ZERO
	player.head.rotation.x = -.09
	player.health.max_health = 100
	player.health.current_health = 100
	await place(mart.get_node("Cart"),Vector3(5,.03,18))
	await frames(12)
	var pan := make_item("frying_pan") as GrabbableBody
	await place(pan,interaction.camera.global_position-interaction.camera.global_basis.z*1.46)
	interaction.toggle_grab()
	check(interaction.held_object==pan and not pan is WeaponBody, "grabbable pan with normal product controls")
	await frames(34)
	var boss: KingRat = mart.get_node("Bosses").spawn_boss()
	boss.position = Vector3(0,.02,14.8)
	boss.rotation.y = PI
	boss.current_zone = boss.nearest_zone(boss.position)
	boss.provoke(player)
	var damage: float = interaction.damage_for(pan.price,1.0)
	check(boss.current_health == 300 and is_equal_approx(damage,10.2), "original HP and full-charge price scaling")
	var peak := 0.0
	for tick in 168:
		if tick==41: interaction.throw_held(1.0)
		await frames(1)
		peak = maxf(peak,boss.position.y)
		if tick%2==0:
			await capture(frames_dir+"pan_hit_%04d"%(tick/2),Vector3(0,1.01,17.35),Vector3(5.94,1.53,1.94),true)
	print("PAN hits=",boss.hit_count," damage=",boss.last_damage," HP=",boss.current_health," peak_y=",peak)
	check(boss.hit_count == 1 and is_equal_approx(boss.last_damage,damage), "one real pan hit with expected damage")
	check(is_equal_approx(boss.current_health,300-damage) and peak<.16,"boss stays grounded through the hit")
	boss.queue_free()
	if is_instance_valid(pan): pan.queue_free()
	await frames(5)
