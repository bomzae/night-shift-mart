extends "res://tests/prompt14_13_film.gd"
## Reuse the original Main aisle, camera, grab and full throw. Never stop the boss motor.
const CLIPS := ["can", "tv", "series", "finish"]
const RAW_HITS := "res://.godot/ratHits/"
const BAT = preload("res://data/weapons/bat.tres")

func run_checks() -> void:
	if filming:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RAW_HITS))
		view = SubViewport.new()
		view.size = Vector2i(1280, 720)
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.set_cull_mask_value(StaffUniform.HAND_LAYER, false)
		lens.fov = 36
		view.add_child(lens)
		lens.make_current()
	for label in CLIPS:
		await trial(label)
	if filming:
		view.queue_free()
	else:
		for label in ["watermelon", "microwave", "telegraph", "charge", "wall", "shelf", "bat"]:
			await trial(label)
		await aisle()
		spawn(15)
		rat.position.y = 1.4
		await frames(15)
		check(not rat.is_on_floor() and rat.velocity.y < -2 and rat.position.y < 1.2, "unforced gravity above floor")
		await frames(30)
		check(rat.is_on_floor() and absf(rat.position.y) < .01, "physical landing")
	main.queue_free()
	await frames(5)
	print("ground checks completed, failures=", failures)
	quit(1 if failures else 0)

func equip_item(kind: StringName) -> GrabbableBody:
	var body: GrabbableBody
	if kind == &"bat":
		var bat := WeaponBody.new()
		bat.weapon = BAT
		body = bat
	else:
		body = load(ProductCatalog.find(kind).scene_path).instantiate()
	mart.get_node("Products").add_child(body)
	await place(body, interaction.camera.global_position - interaction.camera.global_basis.z * 1.46)
	interaction.toggle_grab()
	check(interaction.held_object == body, "Main grab " + String(kind))
	await frames(24)
	return body

func trial(label: String) -> void:
	var kind := StringName(label) if label in ["tv", "microwave", "watermelon", "bat"] else &"can"
	var range_m := 5.9
	var pitch := -.115
	var player_z := 20.0
	var x := 0.0
	match label:
		"tv", "microwave":
			range_m = 3.75
			pitch = .025
		"watermelon":
			range_m = 4.65
			pitch = -.08
		"bat":
			range_m = 2.0
			pitch = -.12
		"wall":
			player_z = 30
			range_m = 5.2
			x = 1.8
		"shelf":
			x = -7
			player_z = 19.35
	await aisle(player_z)
	player.position.x = x
	player.head.rotation.x = pitch
	if label == "wall":
		player.rotation.y = PI
	var item := await equip_item(kind)
	spawn(player_z + (range_m if label == "wall" else -range_m))
	rat.position.x = x
	rat.current_zone = rat.nearest_zone(rat.position)
	var director: KingRatManager = rat.director
	check(rat.current_health == 300, label + " default boss HP")
	if label == "finish":
		# Exact 14.13 last-hit fixture. Only this case starts with 2 remaining HP.
		rat.receive_damage(298, player, player)
	else:
		rat.provoke(player)
	var start_hp := rat.current_health
	var hits := rat.hit_count
	var damage: float = BAT.damage if label == "bat" else interaction.damage_for(item.price, 1.0)
	var y0 := 0.0
	var peak := 0.0
	var up := 0.0
	var actual_up := 0.0
	var supported_y := 0.0
	var free_rise := 0.0
	var supported_by_can := false
	var air := 0
	var total := 0
	var delta_visual := 0.0
	var last_hp := start_hp
	var attack := 0
	var seen_charge := false
	var defeat := false
	var pushed := false
	var max_push := 0.0
	var states := PackedStringArray()
	var fired := false
	var extra: GrabbableBody
	var n := 164 if label == "finish" else 200
	for i in n:
		var release := i == 22
		if label == "charge": release = not fired and rat.state == KingRat.State.CHARGE
		if label == "telegraph": release = i == 9
		if i == 8:
			y0 = rat.position.y
			supported_y = y0
			check(rat.is_on_floor(), label + " starts grounded")
		if release or (label == "series" and i in [57, 92]):
			fired = true
			if label == "bat":
				check(item.start_swing(), "real bat swing")
			else:
				interaction.throw_held(1.0)
		# Feed the next two cans into the real grab ray. Raise aim as knockback opens the gap.
		if label == "series" and i == 74: player.head.rotation.x = -.052
		if label == "series" and i in [40, 75]:
			extra = load(ProductCatalog.find(&"can").scene_path).instantiate()
			mart.get_node("Products").add_child(extra)
			extra.position = interaction.camera.global_position - interaction.camera.global_basis.z * 1.46
		if label == "series" and i in [42, 77]:
			interaction.toggle_grab()
			check(interaction.held_object == extra, "next can grabbed")
		if not is_instance_valid(rat):
			await frames(1)
			await record(label, i)
			continue
		var before_hit: String = KingRat.State.keys()[rat.state]
		var serial := rat.attack_instance_id
		var prev := rat.position
		await frames(1)
		if not is_instance_valid(rat) or i < 8:
			await record(label, i)
			continue
		var step_vy := (rat.position.y - prev.y) * Engine.physics_ticks_per_second
		if label == "can" and i in [33, 34]:
			var at_actor := item.linear_velocity + item.angular_velocity.cross(prev - item.position)
			print("CONTACT tick=", i, " previous=", prev, " can=", item.position, " v=", item.linear_velocity, " spin=", item.angular_velocity, " point_velocity=", at_actor)
		if states.is_empty() or states[-1] != KingRat.State.keys()[rat.state]:
			states.append(KingRat.State.keys()[rat.state])
		if rat.hit_count > hits + total:
			total += 1
			attack = serial
			print("HIT ",label," ",i," ",before_hit," -> ",states[-1]," attack=",attack," impulse=",rat.last_impact_impulse," recoil=",rat.recoil_velocity," dmg=",rat.last_damage)
			check(is_equal_approx(rat.last_damage, damage), label + " original damage")
			if label == "telegraph":
				check(before_hit == "TELEGRAPH" and rat.telegraph_active and rat.attack_instance_id == serial, "same telegraph suspended")
			if label == "charge":
				check(before_hit == "CHARGE" and rat.ended_attack_instance_id == serial and rat.charge_interrupt_count == 1 and not rat.attack_committed, "damage interrupts that charge exactly once")
		if rat.state == KingRat.State.CHARGE and rat.attack_instance_id == attack and attack > 0:
			seen_charge = true
		last_hp = rat.current_health
		defeat = rat.is_defeated
		max_push = maxf(max_push, rat.recoil_velocity.length())
		pushed = pushed or (rat._recoil_left > 0 and rat.velocity.dot(rat.recoil_velocity) > 0)
		peak = maxf(peak, rat.position.y - y0)
		up = maxf(up, rat.velocity.y)
		actual_up = maxf(actual_up, step_vy)
		if rat.is_on_floor():
			supported_y = rat.position.y
			if label == "shelf" and supported_y > .15:
				for j in rat.get_slide_collision_count():
					var c := rat.get_slide_collision(j)
					if c.get_collider() == item and c.get_normal().y > .7:
						supported_by_can = true
		else:
			air += 1
			free_rise = maxf(free_rise, rat.position.y - supported_y)
		delta_visual = maxf(delta_visual, absf(rat.visual.global_position.y - rat.global_position.y))
		print("TRACE,",label,",",i,",",rat.global_position.y,",",rat.visual.global_position.y,",",rat.velocity.y,",",step_vy,",",int(rat.is_on_floor()),",",rat.get_platform_velocity().y,",",rat.current_health,",",states[-1],",",rat.position.z)
		await record(label, i)
	print("RESULT,",label,",",peak,",",up,",",actual_up,",",air,",",total,",",damage,",",last_hp,",",max_push,",",">".join(states))
	check(total == (3 if label == "series" else 1) and is_equal_approx(last_hp, maxf(0, start_hp - total * damage)), label + " correct hit count and HP")
	check(up < .05 and free_rise < .01, label + " no launch from last support")
	if label == "shelf":
		# A can wedged against the real shelf back can roll under the capsule.
		# Require physical support for elevation and a subsequent normal descent.
		check(peak < .1 or (supported_by_can and peak <= item.definition.size.y), "shelf rise requires the can underneath")
		check(air < 21 and rat.is_on_floor() and rat.position.y < .01, "steps off can onto real floor")
	else:
		check(peak < .04 and air <= 2, label + " grounded impact")
	if label in ["can", "finish", "telegraph"]:
		check(peak < .005 and air == 0, label + " continuous can contact with floor")
	check(delta_visual < .001, label + " visual follows actor")
	if label == "finish":
		check(defeat and not is_instance_valid(rat) and director.bosses_defeated == 1, "grounded defeat and single removal")
	else:
		check(pushed, label + " horizontal recoil")
	if label == "telegraph": check(seen_charge, "same attack resumes")
	if label == "charge": check(not seen_charge, "interrupted attack stays ended")

func record(label: String, i: int) -> void:
	if not filming or i % 2 != 0: return
	# Static floor reference. The observer never follows a possible vertical launch.
	var at := Vector3(0, .84, 17.0)
	var offset := Vector3(6.65, .97, 2.55)
	if label == "tv":
		at.z = 18.05
		offset = Vector3(4.65, .84, 1.45)
	elif label in ["series", "finish"]:
		at = Vector3(0, .74, 13.85)
		offset = Vector3(2.65, .62, 2.72)
	lens.global_position = at + offset
	lens.look_at(at)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	for frame in [root, view]:
		var path := RAW_HITS + label + ("_player" if frame == root else "_side") + "_%04d.png" % (i / 2)
		if frame.get_texture().get_image().save_png(path) != OK: check(false, path)
