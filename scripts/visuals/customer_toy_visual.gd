class_name CustomerToyVisual
extends Node3D
## Reusable angular package-like customer model. Geometry is visual only.
@export var skin_color := Color("#bd7557")
@export var hair_color := Color("#49352f")
@export var shirt_color := Color("#245d70")
@export var trouser_color := Color("#303954")
@export var shoe_color := Color("#49383d")
@export var sole_color := Color("#ead9bd")
@export var accent_color := Color("#f2aa39")
@export_range(0.9, 1.1, 0.01) var body_scale := 1.0

static var _box_mesh_cache: Dictionary = {}

func _ready() -> void:
	build_model()

func build_model() -> void:
	for child in get_children():
		child.queue_free()
	var shirt := _material(shirt_color)
	var pants := _material(trouser_color)
	var skin := _material(skin_color)
	var hair := _material(hair_color)
	var shoes := _material(shoe_color)
	var sole := _material(sole_color)
	var accent := _material(accent_color)
	var leaf := _material(Color("#5f8b50"))
	var cream := _material(Color("#f5e6cc"))
	var eye_dark := _material(Color("#342a35"))
	var mouth_dark := _material(Color("#392a31"))

	# Oversized, chamfered shoes and cuffs keep the friendly package-toy silhouette.
	_box("Left Sole", Vector3(-0.15, 0.055, -0.045), Vector3(0.29, 0.11, 0.39), sole, 0.035)
	_box("Right Sole", Vector3(0.15, 0.055, -0.045), Vector3(0.29, 0.11, 0.39), sole, 0.035)
	_box("Left Shoe", Vector3(-0.15, 0.17, -0.075), Vector3(0.29, 0.19, 0.39), shoes, 0.055)
	_box("Right Shoe", Vector3(0.15, 0.17, -0.075), Vector3(0.29, 0.19, 0.39), shoes, 0.055)
	_box("Left Trouser Cuff", Vector3(-0.15, 0.32, 0.015), Vector3(0.22, 0.16, 0.23), pants, 0.035)
	_box("Right Trouser Cuff", Vector3(0.15, 0.32, 0.015), Vector3(0.22, 0.16, 0.23), pants, 0.035)
	_box("Left Leg", Vector3(-0.15, 0.53, 0.02), Vector3(0.21, 0.34, 0.24), pants, 0.045)
	_box("Right Leg", Vector3(0.15, 0.53, 0.02), Vector3(0.21, 0.34, 0.24), pants, 0.045)

	# Boxy shirt is treated like a large, readable package panel. Decoration is geometric, not text.
	_box("Body", Vector3(0, 0.91, 0.02), Vector3(0.57, 0.70, 0.35), shirt, 0.085)
	_box("Left Sleeve", Vector3(-0.32, 1.06, 0.005), Vector3(0.18, 0.43, 0.22), shirt, 0.04, deg_to_rad(-5))
	_box("Right Sleeve", Vector3(0.32, 1.06, 0.005), Vector3(0.18, 0.43, 0.22), shirt, 0.04, deg_to_rad(5))
	_box("Left Hand", Vector3(-0.34, 0.785, -0.015), Vector3(0.19, 0.19, 0.18), skin, 0.055)
	_box("Right Hand", Vector3(0.34, 0.785, -0.015), Vector3(0.19, 0.19, 0.18), skin, 0.055)
	_box("Front Chevron", Vector3(0.025, 0.79, -0.168), Vector3(0.41, 0.062, 0.028), cream, 0.012, deg_to_rad(-24), false)
	_box("Package Mark", Vector3(-0.14, 1.00, -0.174), Vector3(0.13, 0.13, 0.025), accent, 0.025, deg_to_rad(45), false)
	_box("Package Mark Leaf", Vector3(-0.09, 1.085, -0.178), Vector3(0.07, 0.045, 0.022), leaf, 0.012, deg_to_rad(-20), false)

	# Broad, faceted head with polygonal eyes; local -Z is the face direction.
	_box("Neck", Vector3(0, 1.34, 0.02), Vector3(0.20, 0.15, 0.20), skin, 0.035)
	_box("Head", Vector3(0, 1.55, 0.005), Vector3(0.59, 0.64, 0.50), skin, 0.095)
	_box("Left Ear", Vector3(-0.315, 1.55, 0.005), Vector3(0.14, 0.20, 0.17), skin, 0.04)
	_box("Right Ear", Vector3(0.315, 1.55, 0.005), Vector3(0.14, 0.20, 0.17), skin, 0.04)
	_box("Hair Cap", Vector3(0, 1.79, -0.025), Vector3(0.66, 0.22, 0.55), hair, 0.075)
	_box("Hair Side", Vector3(0.23, 1.71, 0.11), Vector3(0.17, 0.16, 0.23), hair, 0.035)
	for eye_x in [-0.125, 0.125]:
		_box("Eye Sclera", Vector3(eye_x, 1.59, -0.251), Vector3(0.155, 0.17, 0.052), cream, 0.035, 0.0, false)
		_box("Eye Iris", Vector3(eye_x, 1.585, -0.287), Vector3(0.096, 0.11, 0.038), eye_dark, 0.025, 0.0, false)
		_box("Eye Glint", Vector3(eye_x - 0.018, 1.615, -0.313), Vector3(0.028, 0.032, 0.018), cream, 0.008, 0.0, false)
	_box("Nose", Vector3(0, 1.505, -0.286), Vector3(0.105, 0.09, 0.105), accent, 0.028, 0.0, false)
	_box("Mouth", Vector3(0, 1.425, -0.26), Vector3(0.13, 0.045, 0.025), mouth_dark, 0.012, 0.0, false)
	_box("Left Brow", Vector3(-0.125, 1.715, -0.33), Vector3(0.14, 0.035, 0.035), hair, 0.01, deg_to_rad(5), false)
	_box("Right Brow", Vector3(0.125, 1.715, -0.33), Vector3(0.14, 0.035, 0.035), hair, 0.01, deg_to_rad(-5), false)

	# Match the existing 1.65m customer capsule and its center-pivot knockdown pose.
	for node in get_children():
		if node is MeshInstance3D:
			node.add_to_group("customer_visual_part")
			node.position.y = node.position.y * 0.83 - 0.825
			node.scale.y *= 0.83
	scale = Vector3.ONE * body_scale

func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.92
	result.metallic = 0.0
	return result

func _box(label: String, at: Vector3, dimensions: Vector3, material: Material, bevel: float, tilt: float = 0.0, casts_shadow: bool = true) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = _chamfered_box(dimensions, bevel)
	part.position = at
	part.rotation.z = tilt
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func _chamfered_box(dimensions: Vector3, bevel: float) -> ArrayMesh:
	var key := "%.4f,%.4f,%.4f:%.4f" % [dimensions.x, dimensions.y, dimensions.z, bevel]
	if _box_mesh_cache.has(key): return _box_mesh_cache[key]
	var mesh := _build_chamfered_box(dimensions, bevel)
	_box_mesh_cache[key] = mesh
	return mesh

static func _build_chamfered_box(dimensions: Vector3, requested_bevel: float) -> ArrayMesh:
	var half := dimensions * 0.5
	var bevel := clampf(requested_bevel, 0.001, minf(half.x, minf(half.y, half.z)) * 0.42)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Six broad, flat octagonal faces with their clipped-corner planes.
	for axis in range(3):
		var u_axis := (axis + 1) % 3
		var v_axis := (axis + 2) % 3
		var hu: float = half[u_axis]
		var hv: float = half[v_axis]
		var outline: Array[Vector2] = [
			Vector2(-hu + bevel, -hv), Vector2(hu - bevel, -hv),
			Vector2(hu, -hv + bevel), Vector2(hu, hv - bevel),
			Vector2(hu - bevel, hv), Vector2(-hu + bevel, hv),
			Vector2(-hu, hv - bevel), Vector2(-hu, -hv + bevel)
		]
		for face_sign in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = face_sign
			var center := Vector3.ZERO
			center[axis] = face_sign * half[axis]
			for index in range(outline.size()):
				var p1 := center
				var p2 := center
				p1[u_axis] = outline[index].x
				p1[v_axis] = outline[index].y
				p2[u_axis] = outline[(index + 1) % outline.size()].x
				p2[v_axis] = outline[(index + 1) % outline.size()].y
				_add_flat_triangle(surface, center, p1, p2, normal)
	# Eight triangular bevels where the three clipped edges meet at each box corner.
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var a := Vector3(sx * (half.x - bevel), sy * half.y, sz * half.z)
				var b := Vector3(sx * half.x, sy * (half.y - bevel), sz * half.z)
				var c := Vector3(sx * half.x, sy * half.y, sz * (half.z - bevel))
				var normal := Vector3(sx, sy, sz).normalized()
				_add_flat_triangle(surface, a, b, c, normal)
	var result := surface.commit() as ArrayMesh
	return result

static func _add_flat_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	if (b - a).cross(c - a).dot(normal) < 0.0:
		var swap := b
		b = c
		c = swap
	surface.set_normal(normal)
	surface.add_vertex(a)
	surface.set_normal(normal)
	surface.add_vertex(b)
	surface.set_normal(normal)
	surface.add_vertex(c)
