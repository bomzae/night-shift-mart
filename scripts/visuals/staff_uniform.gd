class_name StaffUniform
extends RefCounted
## Only IDs are stored. Entry order in wardrobe.json is append-only within v1.
const KIT := preload("res://assets/characters/staff/staff.glb")
const STYLES := [&"approved", &"paprika", &"granola", &"dairy"]
const FIELDS := ["hair","hair_color","skin","face","hat","detail","accent"]
const SAVE_PATH := "user://staff_v1.json"
const BODY_LAYER := 19
const HAND_LAYER := 20
static var catalog: Dictionary = preload("res://assets/characters/staff/wardrobe.json").data
static var _meshes: Dictionary[StringName, Mesh] = {}
static var _colors := {}

static func preset(index: int) -> Dictionary:
	var ids := {"base":index}
	for i in FIELDS.size():
		ids[FIELDS[i]] = int(catalog.presets[index][i])
	return ids

static func valid(ids: Dictionary) -> bool:
	for key in FIELDS+["base"]:
		var v = ids.get(key)
		if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v): return false
		var count: int = STYLES.size() if key=="base" else catalog[key].size()
		if v < 0 or v >= count or v != floor(v): return false
	return true

static func read_style(path := SAVE_PATH) -> Dictionary:
	if FileAccess.file_exists(path):
		var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
		if raw is Dictionary and valid(raw):
			var ids := preset(int(raw.base))
			for key in FIELDS: ids[key] = int(raw[key])
			return ids
	return preset(0)

static func save_style(ids: Dictionary, path := SAVE_PATH) -> Error:
	if not valid(ids): return ERR_INVALID_DATA
	var output := FileAccess.open(path,FileAccess.WRITE)
	if not output: return FileAccess.get_open_error()
	output.store_string(JSON.stringify(ids))
	output.flush()
	return output.get_error()

static func part(socket: Node3D, label: StringName) -> MeshInstance3D:
	if _meshes.is_empty():
		var src := KIT.instantiate()
		for item: MeshInstance3D in src.find_children("*","MeshInstance3D",true,false):
			_meshes[item.name] = item.mesh
		src.free()
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = _meshes[label]
	socket.add_child(piece)
	return piece

static func tint(piece: MeshInstance3D, ids: Dictionary) -> void:
	var accent := Color(catalog.accent[ids.accent])
	var colors := {
		"NSM | Printed shirt and shopper": accent, "NSM | Shirt": accent,
		"NSM | Shirt_Light": accent, "NSM | Pants": Color("#213047"),
		"NSM | Pants_Light": Color("#435776"), "NSM | Shoe": Color("#263950"),
		"NSM | Sole": Color("#e9ae66"), "NSM | Skin": Color(catalog.skin[ids.skin]),
		"Accent": accent, "HairBase": Color(catalog.hair_color[ids.hair_color])
	}
	for i in piece.mesh.get_surface_count():
		var material := piece.mesh.surface_get_material(i) as StandardMaterial3D
		var slot := material.resource_name
		var trim := piece.name.ends_with("Turned sleeve")
		if not trim and not colors.has(slot): continue
		var color: Color = Color("#ffeaba") if trim else colors[slot]
		var key := slot+color.to_html(false)
		if not _colors.has(key):
			var plain := material.duplicate() as StandardMaterial3D
			plain.albedo_color = color
			plain.albedo_texture = null
			_colors[key] = plain
		piece.set_surface_override_material(i,_colors[key])

static func dress(model: Node3D, ids: Dictionary) -> void:
	var head := model.find_child("HeadMotion",true,false) as Node3D
	var torso := model.find_child("BodyMotion",true,false) as Node3D
	var fit: Vector3 = CustomerAppearance.BODY_SCALES[CustomerAppearance.PRESETS[STYLES[ids.base]].body]
	head.get_node("FaceMood").hide()
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var label := String(mesh.name)
		if label.begins_with("Accessory |") or label.begins_with("Hair |") or label.ends_with(" Hand") or label.ends_with("Vamp inlay"):
			mesh.free()
		else:
			CustomerAppearance._fit(mesh,label,fit)
	part(torso,&"Uniform").scale = fit
	part(head,catalog.hair[ids.hair]+("Fit" if ids.hat else ""))
	for key in ["face","hat","detail"]:
		var label: String = catalog[key][ids[key]]
		if label!="None": part(head,label)
	for side in ["L","R"]:
		part(torso.find_child("Wrist"+side,true,false),"Mitt"+side).name = side+" Hand"
		part(model.find_child("Ankle"+side,true,false),"Toe"+side)
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.layers = 1 << (BODY_LAYER - 1)
		tint(mesh,ids)
