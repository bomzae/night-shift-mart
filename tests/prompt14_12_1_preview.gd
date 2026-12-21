extends "res://tests/fixture13_7.gd"

const PREVIEW := preload("res://scenes/characters/staff_preview.tscn")

func run_checks() -> void:
	var room := PREVIEW.instantiate()
	root.add_child(room)
	await frames(3)
	var selected := StaffUniform.read_style()
	check(room.ids==selected,"editor displays saved IDs")
	var path := "user://test_staff_%s.json" % OS.get_process_id()
	for i in 4:
		room.apply_preset(i)
		var original: Dictionary = room.ids.duplicate()
		for key in StaffUniform.FIELDS:
			room.step(key,1)
			check(room.ids[key]!=original[key] and StaffUniform.valid(room.ids),"independent "+key)
		room.restore()
		check(room.ids==original,"restore preset "+str(i))
	for hair in 6:
		for hat in 5:
			room.randomize_style()
			room.choose("hair",hair)
			room.choose("hat",hat)
			var label: String = StaffUniform.catalog.hair[hair]+("Fit" if hat else "")
			var head: Node = room.rig.find_child("HeadMotion",true,false)
			check(head.has_node(label) and (hat==0 or head.has_node(StaffUniform.catalog.hat[hat])),"crown compatibility "+label+" "+str(hat))
			check(room.rig.find_children("*","CollisionObject3D",true,false).is_empty(),"visual only")
			check(StaffUniform.save_style(room.ids,path)==OK and StaffUniform.read_style(path)==room.ids,"stable IDs from disk")
			await frames(1)
	check(StaffUniform.save_style({"base":88},path)==ERR_INVALID_DATA,"incomplete IDs rejected")
	var invalid: Dictionary = room.ids.duplicate()
	invalid.hat = 5
	check(not StaffUniform.valid(invalid),"unknown hat rejected")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	room.queue_free()
	await frames(2)
	await starter_main()
	check(player.get_node("Staff").appearance==selected,"Main uses same selection as preview")
	main.queue_free()
	await frames(3)
	quit(1 if failures else 0)
