extends "res://tests/prompt14_13_film.gd"
## Measure the actual imported foreground mesh vertices against the inner
## face of Main's FrontRight static body. Export local controls for Blender QA.
var peaks := {}
var morphs: Array = []
var worst := -INF
var samples := 0
var poses := {}
var geometry := {}
var root_limit := -INF

func run_checks() -> void:
	filming=false
	await wall_contact()
	print("FRONT ",peaks," maximum=",worst," root=",root_limit," samples=",samples)
	check(worst<=.003 and samples>20,"real face, basket, belly and paw vertices clear the wall")
	check(absf(root_limit-35.225)<.002,"original capsule stops at the same wall plane")
	var pose_file := FileAccess.open("res://.godot/king_rat_contact.json",FileAccess.WRITE)
	pose_file.store_string(JSON.stringify(poses))
	pose_file.close()
	main.queue_free()
	await frames(4)
	quit(1 if failures else 0)

func shot(_label: String,tick: int,_at: Vector3,_offset: Vector3,_first := false,_still := "") -> void:
	if rat.position.z<34.45: return
	samples+=1
	root_limit=maxf(root_limit,rat.position.z)
	for m:MeshInstance3D in rat._flash_meshes:
		if not geometry.has(m):
			var coords:=PackedVector3Array()
			for idx in m.mesh.get_surface_count():
				coords.append_array(m.mesh.surface_get_arrays(idx)[Mesh.ARRAY_VERTEX])
			geometry[m]=coords
		var xf:=m.global_transform
		var d:float=-INF
		if m==rat.motion_rig.tail:
			if morphs.is_empty(): morphs=m.mesh.surface_get_blend_shape_arrays(0)
			var a:float=m.get_blend_shape_value(0)
			var b:float=m.get_blend_shape_value(1)
			var base := 1.0-a-b if m.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else 1.0
			for i in geometry[m].size():
				var pt: Vector3=geometry[m][i]*base+morphs[0][Mesh.ARRAY_VERTEX][i]*a+morphs[1][Mesh.ARRAY_VERTEX][i]*b
				d=maxf(d,(xf*pt).z-35.875)
		else:
			for v in geometry[m]: d=maxf(d,(xf*v).z-35.875)
		if d>-.05: peaks[m.name]=maxf(peaks.get(m.name,-INF),d)
		worst=maxf(worst,d)
	if tick in [76,82,88,96,110]:
		var refs:Dictionary={}
		for key in rat.motion_rig.parts:
			var xf:Transform3D=rat.motion_rig.parts[key].transform
			var a:=xf.basis.transposed()
			refs[key]=[a.x.x,a.x.y,a.x.z,xf.origin.x,a.y.x,a.y.y,a.y.z,xf.origin.y,a.z.x,a.z.y,a.z.z,xf.origin.z]
		poses[str(tick)]=[35.875-rat.position.z,rat.motion_rig._alert,rat.motion_rig._stream,refs]
