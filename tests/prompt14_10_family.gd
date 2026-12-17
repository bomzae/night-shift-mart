extends "res://tests/fixture13_7.gd"

const FRAMES := "res://.godot/family_1410"
var film := DisplayServer.get_name() != "headless"
var view: SubViewport
var lens: Camera3D

func shoot(key: String, tick: int, focus: Vector3, offset: Vector3) -> void:
	if not film or tick % 3 != 0: return
	lens.position = focus + offset
	lens.look_at(focus)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var path := FRAMES.path_join("%s_%03d.png" % [key,tick])
	if view.get_texture().get_image().save_png(path) != OK: check(false,path)

func aligned(actor: Node3D, travel: Vector3) -> bool:
	var figure := actor.presentation.get_node("NormalCustomer") as Node3D
	return figure.global_basis.z.normalized().dot(travel.slide(Vector3.UP).normalized()) > .88

func run_checks() -> void:
	await starter_main()
	player.set_physics_process(false)
	var families = mart.get_node("LostFamilies")
	families._next_style = 0
	var child: LostChild = families.spawn_pair()
	var other: LostChild = families.spawn_pair()
	var parent := child.parent_npc as LostParent
	for actor in [child,other]:
		var adult: LostParent = actor.parent_npc
		check(actor.family_id == adult.family_id and actor.presentation.column == adult.presentation.column,"ID and artwork agree")
		for member in [actor,adult]:
			var markers := 0
			for sign_node: Label3D in member.find_children("*", "Label3D", true, false):
				if sign_node.text in ["●", "◆"]: markers += 1
			check(markers == 0, "No overhead family marker")
		for figure: FamilyMotion in [actor.presentation,adult.presentation]:
			check(figure.searching.visible and not figure.relieved.visible and figure.find_children("*","CollisionObject3D",true,false).is_empty(),"Searching expression and visual-only rig")
			var print_found := false
			var torso := figure.find_child("Torso |*",true,false) as MeshInstance3D
			for s in torso.mesh.get_surface_count():
				var mat := torso.get_active_material(s) as StandardMaterial3D
				if mat.albedo_texture == FamilyMotion.PRINTS:
					print_found = is_equal_approx(mat.uv1_offset.x, figure.column / 3.0)
			check(print_found,"Actual shirt uses the matching family atlas column")
	check(child.family_style != other.family_style and not families.can_reunite(child,other.parent_npc),"Simultaneous pairs have different looks and reject a mismatch")
	check(child.presentation._stride_metres < .5 and parent.presentation._stride_metres > .8,"Short child stride and normal adult stride")
	if film:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FRAMES))
		root.disable_3d = true
		view = SubViewport.new()
		view.size = Vector2i(720,540)
		view.msaa_3d = Viewport.MSAA_4X
		view.world_3d = mart.get_world_3d()
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(view)
		lens = Camera3D.new()
		lens.fov = 39
		view.add_child(lens)
		lens.make_current()
	await frames(15)
	child.presentation._until_blink = .85
	var blink := false
	var start := child.presentation.head.rotation.y
	var scan := 0.0
	for tick in 135:
		await frames(1)
		blink = blink or child.presentation.blink_player.is_playing()
		scan = maxf(scan,absf(child.presentation.head.rotation.y-start))
		await shoot("found",tick,child.position+Vector3.UP*.17,Vector3(.32,.28,2.23))
	check(blink and scan > .18,"Searching head motion and independent blink")
	player.position = child.position + Vector3(0,-.48,1.55)
	interaction.camera.look_at(child.position)
	await frames(2)
	interaction.toggle_grab()
	check(child.holder == interaction,"Real carry begins")
	for tick in 105:
		player.position.x += .017
		interaction.camera.rotation.x = move_toward(interaction.camera.rotation.x,-.24,.013)
		await frames(1)
		await shoot("carry",tick,child.position-Vector3.UP*.20,Vector3(.95,.48,2.73))
	check(child.holder == interaction and not child.presentation.locomotion_player.is_playing(),"Carry suppresses gait")
	interaction.drop_held()
	# Cut to a separate handoff take. Keep normal drop, LOS, timer and exit AI.
	player.position = parent.position + Vector3(2.65,.01,0)
	await place(child,parent.position + Vector3(1.17,.55,0))
	interaction.camera.look_at(child.position)
	await frames(3)
	interaction.toggle_grab()
	await frames(8)
	check(parent.handoff_ready,"Ready at the matching parent")
	interaction.drop_held(true)
	player.position = Vector3(-7,.01,31)
	check(child.reunited and families.lost_children_found == 1 and not other.reunited,"Only the matching pair is counted")
	if not child.reunited:
		quit(1)
		return
	var together := 0
	for tick in 72:
		await frames(1)
		if aligned(child,parent.position-child.position) and aligned(parent,child.position-parent.position):
			together += 1
		await shoot("reunion",tick,parent.position+Vector3(.44,1.04,0),Vector3(.55,.34,3.99))
	check(together > 14 and child.presentation.relieved.visible and parent.presentation.relieved.visible,"Reciprocal look and relief in the original handoff window")
	var facing := 0
	for tick in 204:
		await frames(1)
		if aligned(parent,parent.get_position_delta()) and aligned(child,child.linear_velocity):
			facing += 1
		var focus := (parent.position+child.position)*.5
		focus.y = 1.02
		await shoot("exit",tick,focus,Vector3(-1.35,.64,3.95))
	check(facing > 145 and child.presentation.locomotion_player.current_animation == &"Walk","Both walk facing the physical exit route")
	for tick in 2100:
		if not is_instance_valid(child): break
		await frames(1)
	check(not is_instance_valid(parent) and not is_instance_valid(child),"Real exit frees both actors")
	var third: LostChild = families.spawn_pair()
	check(third != null and third.family_style == 2 and third.presentation.column == third.parent_npc.presentation.column,"Third outfit after slot reuse")
	if film:
		# Keep both live pairings and their signage, arranged only for a comparison plate.
		for pair in families.pairs:
			var x: float = -1.15 if pair.child == other else 1.15
			pair.parent.position = Vector3(x-.42,.01,26)
			await place(pair.child,Vector3(x+.46,.51,26))
		await frames(12)
		await shoot("pairs",0,Vector3(0,1.17,26),Vector3(0,.35,4.85))
	third.knockdown.try_start(Vector3.RIGHT)
	await frames(22)
	check(not third.presentation.locomotion_player.is_playing() and third.get_node("Mesh").rotation.z > 1,"Knockdown overrides scanning")
	await frames(90)
	check(third.presentation.locomotion_player.current_animation == &"Idle","Recovery returns to searching")
	quit(1 if failures else 0)
