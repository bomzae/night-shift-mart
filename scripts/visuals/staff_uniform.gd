class_name StaffUniform
extends RefCounted
## The meshes in staff.glb are cut in the local axes of the existing motion pivots.
const KIT := preload("res://assets/characters/staff/staff.glb")
const STYLES := [&"approved", &"paprika", &"granola", &"dairy"]
const ACCENTS := [Color("#ff8426"), Color("#f65356"), Color("#ffbe34"), Color("#29c4bf")]
const NAVY := Color("#243d62")
const CREAM := Color("#ffeacb")
const BODY_LAYER := 19
const HAND_LAYER := 20
static var _plain_shirt: StandardMaterial3D
static var _meshes: Dictionary[StringName, Mesh] = {}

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

static func tint(piece: MeshInstance3D, index: int) -> void:
	var colors := {
		"NSM | Printed shirt and shopper": CREAM, "NSM | Shirt": CREAM,
		"NSM | Shirt_Light": NAVY, "NSM | Pants": Color("#213047"),
		"NSM | Pants_Light": Color("#435776"), "NSM | Shoe": Color("#172339"),
		"NSM | Sole": Color("#df9651"), "StaffSkin": CustomerAppearance.PRESETS[STYLES[index]].skin,
		"Accent": ACCENTS[index]
	}
	for i in piece.mesh.get_surface_count():
		var material := piece.mesh.surface_get_material(i) as StandardMaterial3D
		var key := material.resource_name
		var trim := piece.name.ends_with("Turned sleeve") or piece.name.ends_with("Vamp inlay")
		if not trim and not colors.has(key): continue
		var color: Color = ACCENTS[index] if trim else colors[key]
		if key == "NSM | Printed shirt and shopper":
			# Never remove a texture from the shared customer material cache.
			if not _plain_shirt:
				_plain_shirt = material.duplicate()
				_plain_shirt.albedo_color = CREAM
				_plain_shirt.albedo_texture = null
			piece.set_surface_override_material(i,_plain_shirt)
		else:
			piece.set_surface_override_material(i, CustomerAppearance._colored_material(material,color))

static func dress(model: Node3D, index: int) -> void:
	var head := model.find_child("HeadMotion",true,false) as Node3D
	var torso := model.find_child("BodyMotion",true,false) as Node3D
	head.get_node("FaceMood").hide()
	part(head, &"Welcome")
	var apron := part(torso, &"Uniform")
	apron.scale = CustomerAppearance.BODY_SCALES[CustomerAppearance.PRESETS[STYLES[index]].body]
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.name.begins_with("Accessory |") or mesh.name == "Backpack":
			mesh.free()
			continue
		mesh.layers = 1 << (BODY_LAYER - 1)
		tint(mesh, index)
