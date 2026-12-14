class_name CustomerAppearance
extends RefCounted
## Styles share the approved figure, motion clips and a small wardrobe of rigid parts.
## Selection has its own RNG so a change of outfit cannot change a purchase or spawn time.

const PRESETS := {
	&"approved": {"hair": "approved", "face": "classic", "body": "standard", "garment": "citrus", "accessory": "tote",
		"skin": Color("#f2ad80"), "hair_color": Color("#592e3b"), "pants": Color("#374263"), "shoes": Color("#54323c")},
	&"dairy": {"hair": "short", "face": "brows", "body": "standard", "garment": "milk", "accessory": "backpack",
		"skin": Color("#ca875c"), "hair_color": Color("#392a32"), "pants": Color("#354757"), "shoes": Color("#a95e41")},
	&"granola": {"hair": "curly", "face": "freckles", "body": "stout", "garment": "cereal", "accessory": "none",
		"skin": Color("#995e46"), "hair_color": Color("#3c2630"), "pants": Color("#4a5d58"), "shoes": Color("#43333b")},
	&"paprika": {"hair": "tied", "face": "classic", "body": "slim", "garment": "crisps", "accessory": "glasses",
		"skin": Color("#e7a275"), "hair_color": Color("#512f40"), "pants": Color("#4c4769"), "shoes": Color("#60444a")},
	&"marina": {"hair": "parted", "face": "moustache", "body": "standard", "garment": "stripe", "accessory": "glasses",
		"skin": Color("#d49b74"), "hair_color": Color("#715547"), "pants": Color("#374f61"), "shoes": Color("#744b3d")},
	&"lilac": {"hair": "long", "face": "freckles", "body": "slim", "garment": "solid", "accessory": "none",
		"skin": Color("#edbb92"), "hair_color": Color("#aa6549"), "pants": Color("#485568"), "shoes": Color("#76475a")},
	&"orchard": {"hair": "none", "face": "brows", "body": "stout", "garment": "orchard", "accessory": "hat",
		"skin": Color("#ab7253"), "hair_color": Color("#523638"), "pants": Color("#574852"), "shoes": Color("#593e34")},
	&"espresso": {"hair": "none", "face": "moustache", "body": "standard", "garment": "solid", "accessory": "tote",
		"skin": Color("#8d563f"), "hair_color": Color("#3c3030"), "pants": Color("#384c4a"), "shoes": Color("#735743")},
	&"tide": {"hair": "parted", "face": "classic", "body": "standard", "garment": "milk", "accessory": "backpack",
		"skin": Color("#edbb92"), "hair_color": Color("#bd8a54"), "pants": Color("#4b506d"), "shoes": Color("#485160")},
}

# Print atlas is three columns by two rows, top to bottom. The tote retains its original UVs.
const PRINT_TILES := ["milk", "cereal", "crisps", "stripe", "solid", "orchard"]
const FABRICS := {"milk": Color("#4c83aa"), "cereal": Color("#8f4e44"), "crisps": Color("#c86d38"),
	"stripe": Color("#326f6c"), "solid": Color("#766487"), "orchard": Color("#596b47")}
const BODY_SCALES := {"standard": Vector3.ONE, "slim": Vector3(0.84, 1.0, 0.93), "stout": Vector3(1.12, 1.0, 1.08)}

static var _part_meshes: Dictionary[StringName, Mesh] = {}
static var _materials: Dictionary[String, StandardMaterial3D] = {}
var _remaining: Array[StringName] = []
var _rng := RandomNumberGenerator.new()

func choose(options: Dictionary) -> StringName:
	if options.has("appearance_preset"):
		var requested := StringName(options.appearance_preset)
		if PRESETS.has(requested):
			return requested
		push_warning("Unknown normal customer appearance: %s" % requested)
		return &"approved"
	if options.has("appearance_seed"):
		var seeded := RandomNumberGenerator.new()
		seeded.seed = int(options.appearance_seed)
		return PRESETS.keys()[seeded.randi_range(0, PRESETS.size() - 1)]
	if _remaining.is_empty():
		_remaining.assign(PRESETS.keys())
	return _remaining.pop_at(_rng.randi_range(0, _remaining.size() - 1))

static func dress(model: Node3D, preset: StringName, wardrobe: PackedScene, atlas: Texture2D) -> void:
	if preset == &"approved":
		return
	var style: Dictionary = PRESETS[preset]
	if _part_meshes.is_empty():
		var library := wardrobe.instantiate()
		for part: MeshInstance3D in library.find_children("*", "MeshInstance3D", true, false):
			_part_meshes[part.name] = part.mesh
		library.free()
	var head := model.find_child("HeadMotion", true, false) as Node3D
	var body := model.find_child("BodyMotion", true, false) as Node3D
	if style.hair != "none" and style.hair != "approved":
		_attach(head, "Hair" + str(style.hair).capitalize())
	if style.face != "classic":
		_attach(head, "Face" + str(style.face).capitalize())
	if style.accessory == "backpack":
		_attach(body, "Backpack")
	elif style.accessory in ["glasses", "hat"]:
		_attach(head, str(style.accessory).capitalize())

	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var label := String(part.name)
		if (label.begins_with("Hair |") and style.hair != "approved") or (label.begins_with("Accessory |") and style.accessory != "tote"):
			part.free()
			continue
		_fit(part, label, BODY_SCALES[style.body])
		for surface in part.mesh.get_surface_count():
			var original := part.mesh.surface_get_material(surface) as StandardMaterial3D
			if original.resource_name == "NSM | Printed shirt and shopper" and label.begins_with("Torso |"):
				part.set_surface_override_material(surface, _print_material(original, style.garment, atlas, style.accessory))
			else:
				var tint := _tint(original.resource_name, style)
				if tint.a > 0.0:
					part.set_surface_override_material(surface, _colored_material(original, tint))

static func _attach(pivot: Node3D, part_name: StringName) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = _part_meshes[part_name]
	pivot.add_child(part)

static func _fit(part: MeshInstance3D, label: String, fit: Vector3) -> void:
	# The animated pivots and sole clearance stay fixed. Adjust the cloth around
	# its cut (and the folded lapels with it) rather than scaling the entire rig.
	if fit == Vector3.ONE:
		return
	if label.begins_with("Torso |") or label.begins_with("Collar |"):
		part.scale *= fit
		part.position *= fit
	elif label.ends_with("Trouser") or label.ends_with("trouser hem"):
		part.scale *= Vector3.ONE.lerp(fit, 0.65)

static func _tint(slot: String, style: Dictionary) -> Color:
	var fabric: Color = FABRICS[style.garment]
	match slot:
		"NSM | Skin": return style.skin
		"HairBase", "NSM | Hair": return style.hair_color
		"NSM | Hair_Light": return (style.hair_color as Color).lightened(0.12)
		"FreckleInk": return (style.skin as Color).darkened(0.32)
		"NSM | Shirt": return fabric
		"NSM | Shirt_Light": return fabric.lightened(0.10)
		"NSM | Pants": return style.pants
		"NSM | Pants_Light": return (style.pants as Color).lightened(0.16)
		"NSM | Shoe": return style.shoes
	return Color.TRANSPARENT

static func _colored_material(source: StandardMaterial3D, tint: Color) -> StandardMaterial3D:
	var key := source.resource_name + "_" + tint.to_html(false)
	if not _materials.has(key):
		var result := source.duplicate() as StandardMaterial3D
		result.albedo_color = tint
		_materials[key] = result
	return _materials[key]

static func _print_material(source: StandardMaterial3D, garment: String, atlas: Texture2D, accessory: String) -> StandardMaterial3D:
	var offset_print := accessory == "tote" and garment in ["milk", "cereal", "crisps", "orchard"]
	var key := garment + ("_tote" if offset_print else "")
	if not _materials.has(key):
		var tile := PRINT_TILES.find(garment)
		var result := source.duplicate() as StandardMaterial3D
		result.albedo_texture = preload("res://assets/characters/normal_customer/textures/wardrobe_tote_prints.png") if offset_print else atlas
		result.uv1_scale = Vector3(0.5, 0.5, 1.0)
		result.uv1_offset = Vector3((tile % 3) / 3.0, 0.5 if tile >= 3 else 0.0, 0.0)
		_materials[key] = result
	return _materials[key]
