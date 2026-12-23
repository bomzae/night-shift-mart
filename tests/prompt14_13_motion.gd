extends "res://tests/fixture13_7.gd"
## Sample imported geometry and pivots, then exercise the real actor and its clocks.
var inspect := false
var verts := {}
func bounds(rat: KingRat, exclude_tail := false) -> AABB:
	var b := AABB(Vector3.UP*.5,Vector3.ZERO)
	for m: MeshInstance3D in rat._flash_meshes:
		if exclude_tail and m == rat.motion_rig.tail: continue
		if not verts.has(m):
			var v := PackedVector3Array()
			for index in m.mesh.get_surface_count():
				v.append_array(m.mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX])
			verts[m] = v
		var xform := rat.global_transform.affine_inverse()*m.global_transform
		var low := 100.0
		for v in verts[m]:
			b=b.expand(xform*v)
			low=minf(low,(xform*v).y)
		if inspect and low<-.002: print("BELOW ",m.name," ",low," ",xform)
	return b

func run_checks() -> void:
	await starter_main()
	player.health.max_health = 100
	player.health.current_health = 100
	player.position = Vector3(0,.01,24)
	var manager_rat: KingRatManager = mart.get_node("Bosses")
	var rat := manager_rat.spawn_boss()
	var rig := rat.motion_rig
	rat.position=Vector3(0,.01,9)
	await frames(8)
	print("PIVOTS ",rig.parts.keys()," clips=",rig.player.get_animation_list())
	check(rig.clip==&"Idle" and rig.parts.size()==32,"dedicated pivot rig on Main")
	check(rat.visual.find_children("*","CollisionObject3D",true,false).is_empty() and rat.visual.find_children("*","CollisionShape3D",true,false).is_empty(),"presentation has zero physics")
	check(rig.tail.mesh.get_blend_shape_count()==2,"both tail curves")
	var healthy := true
	var toes := [&"ForePawL",&"ForePawR",&"HindPawL",&"HindPawR"]
	for clip in [&"Idle",&"Walk",&"Telegraph",&"Charge",&"Recovery",&"Defeat"]:
		check(rig.player.has_animation(clip),"GLB "+clip)
		var minimum := 10.0
		var max_slip := 0.0
		var high := Vector4.ZERO
		var contacts := 0
		var previous := {}
		var pose_box := AABB()
		var base_h := 0.0
		for i in 61:
			var t := i/60.0
			rig._pose(clip,t,1)
			inspect=i==60 or i==15
			var box := bounds(rat,true)
			minimum=minf(minimum,box.position.y)
			if i==0: base_h=rig.parts.Head.position.y
			if i==60 or (i==15 and clip in [&"Walk",&"Charge"]): pose_box=box
			var grounded := false
			for j in 4:
				var pos: Vector3 = rat.to_local(rig.parts[toes[j]].global_position)
				high[j]=maxf(high[j],pos.y)
				if pos.y < .0005:
					grounded=true
					if clip in [&"Walk",&"Charge"] and previous.has(j) and previous[j].y<.0005:
						var stride := rig.RUN_METRES if clip==&"Charge" else rig.WALK_METRES
						max_slip=maxf(max_slip,absf(pos.z-previous[j].z-stride/60))
				previous[j]=pos
			if grounded: contacts+=1
			for part in rig.parts.values(): healthy=healthy and part.transform.is_finite() and part.basis.determinant()>0
		print("GEOMETRY ",clip," body excluding tail ",pose_box," minimum=",minimum," raised=",high," contacts=",contacts," max support error=",max_slip)
		check(minimum>=-.004,"floor clearance "+clip)
		if clip in [&"Walk",&"Charge"]:
			check(high[high.min_axis_index()]>.07 and contacts>=49,"four independent footfalls "+clip)
			check(max_slip<.004,"planted feet follow displacement "+clip)
		if clip==&"Telegraph":
			check(rig.parts.Head.position.y<base_h-.2 and contacts==61,"lowered wind-up, forefeet planted")
	check(healthy,"finite transforms throughout six clips")
	rig._pose(&"Idle",0,1)
	var rest := rig.parts.Head.position
	rat.provoke(player)
	var seen := {}
	var hit_once := false
	var synced := 0
	for tick in 255:
		var prev := rig.phase
		var last := rig.clip
		await frames(1)
		seen[rig.clip]=true
		if rig.clip==&"Walk" and last==rig.clip and is_equal_approx(fposmod(prev+rat.get_position_delta().slide(Vector3.UP).length()/rig.WALK_METRES,1),rig.phase): synced+=1
		if rat.telegraph_active and not hit_once and rig.phase>.22:
			rat.receive_damage(5,player)
			rat.receive_damage(5,player)
			hit_once=true
		if rig.clip==&"Recovery" and rig.phase>.6: break
	print("ACTUAL ",seen," stride ticks=",synced," impact count=",rig.impacts)
	check(hit_once and seen.has(&"Walk") and seen.has(&"Telegraph") and seen.has(&"Charge") and seen.has(&"Recovery") and synced>=20,"actual pursuit through repeated hits and recovery")
	check(rig.impacts==1 and rat.charge_count==1,"one impact per continuous real contact")
	rat.receive_damage(300,player)
	await frames(58)
	check(rig.clip==&"Defeat" and rig.parts.EyeL.scale.y<.12 and rig.parts.Head.position.y<rest.y*.5,"collapse and close eyes before removal")
	await frames(39)
	check(not is_instance_valid(rat) and not is_instance_valid(rig) and manager_rat.bosses_defeated==1,"defeat cleanup and single count")
	var fresh := manager_rat.spawn_boss()
	await frames(7)
	check(fresh.motion_rig.clip==&"Idle" and fresh.motion_rig.impacts==0,"clean respawn")
	var mount : Vector3 = fresh.motion_rig.parts.Basket.position
	fresh.set_physics_process(false)
	fresh.motion_rig._pose(&"Walk",.25,1)
	# Stationary downstream of move_and_slide even if intent remains.
	fresh.last_ai_velocity=Vector3.FORWARD*3.6
	for i in 270: fresh.motion_rig.sync(fresh,1.0/60)
	check(fresh.motion_rig.clip==&"Idle" and fresh.motion_rig.parts.EyeL.scale.y>.05 and fresh.motion_rig.parts.Basket.position.distance_to(mount)<.00001,"blocked, no cycling feet or cumulative drift")
	main.queue_free()
	await frames(4)
	quit(1 if failures else 0)
