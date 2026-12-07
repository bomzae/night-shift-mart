class_name CustomerToyVisual
extends Node3D
## Reusable, gameplay-free toy-style adult customer visual. All geometry is decorative.
@export var skin_color := Color("#d9a782")
@export var hair_color := Color("#49372f")
@export var shirt_color := Color("#648184")
@export var trouser_color := Color("#405264")
@export var shoe_color := Color("#332f35")
@export var accent_color := Color("#d58b4c")
@export_range(0.9, 1.1, 0.01) var body_scale := 1.0

func _ready() -> void:
	build_model()

func build_model() -> void:
	for child in get_children():
		child.queue_free()
	var clothes := _material(shirt_color)
	var pants := _material(trouser_color)
	var skin := _material(skin_color)
	var hair := _material(hair_color)
	var shoes := _material(shoe_color)
	var accent := _material(accent_color)
	var dark := _material(Color("#382e2b"))
	var eye_white := _material(Color("#fff2d9"))
	_sphere("Left Shoe", Vector3(-0.16, 0.105, -0.035), Vector3(0.16, 0.105, 0.23), shoes)
	_sphere("Right Shoe", Vector3(0.16, 0.105, -0.035), Vector3(0.16, 0.105, 0.23), shoes)
	_capsule("Left Leg", Vector3(-0.16, 0.39, 0.015), 0.105, 0.48, pants, deg_to_rad(-3))
	_capsule("Right Leg", Vector3(0.16, 0.39, 0.015), 0.105, 0.48, pants, deg_to_rad(3))
	_sphere("Left Knee", Vector3(-0.16, 0.43, -0.04), Vector3(0.11, 0.12, 0.115), pants)
	_sphere("Right Knee", Vector3(0.16, 0.43, -0.04), Vector3(0.11, 0.12, 0.115), pants)
	_capsule("Body", Vector3(0, 0.91, 0.025), 0.285, 0.76, clothes)
	_sphere("Shoulders", Vector3(0, 1.18, 0.015), Vector3(0.33, 0.19, 0.25), clothes)
	_capsule("Left Upper Arm", Vector3(-0.27, 1.05, 0.015), 0.085, 0.42, clothes, deg_to_rad(-12))
	_capsule("Right Upper Arm", Vector3(0.27, 1.05, 0.015), 0.085, 0.42, clothes, deg_to_rad(12))
	_sphere("Left Hand", Vector3(-0.29, 0.79, -0.015), Vector3(0.085, 0.105, 0.10), skin)
	_sphere("Right Hand", Vector3(0.29, 0.79, -0.015), Vector3(0.085, 0.105, 0.10), skin)
	_sphere("Collar", Vector3(0, 1.285, -0.005), Vector3(0.15, 0.075, 0.1), accent)
	_sphere("Pocket", Vector3(0.17, 0.99, -0.245), Vector3(0.09, 0.105, 0.025), accent)
	_sphere("Neck", Vector3(0, 1.34, 0.025), Vector3(0.13, 0.12, 0.13), skin)
	_sphere("Head", Vector3(0, 1.55, 0.005), Vector3(0.31, 0.33, 0.29), skin)
	_sphere("Left Ear", Vector3(-0.3, 1.54, 0.005), Vector3(0.075, 0.105, 0.09), skin)
	_sphere("Right Ear", Vector3(0.3, 1.54, 0.005), Vector3(0.075, 0.105, 0.09), skin)
	_sphere("Hair Cap", Vector3(0, 1.77, 0.035), Vector3(0.305, 0.145, 0.28), hair)
	_sphere("Hair Tuft", Vector3(-0.12, 1.87, -0.005), Vector3(0.13, 0.09, 0.16), hair)
	for eye_x in [-0.115, 0.115]:
		_sphere("Eye White", Vector3(eye_x, 1.585, -0.252), Vector3(0.069, 0.082, 0.038), eye_white)
		_sphere("Eye", Vector3(eye_x, 1.58, -0.283), Vector3(0.033, 0.047, 0.021), dark)
		_sphere("Eye Glint", Vector3(eye_x - 0.01, 1.598, -0.301), Vector3(0.011, 0.014, 0.008), eye_white)
	_sphere("Nose", Vector3(0, 1.51, -0.29), Vector3(0.045, 0.052, 0.035), accent)
	_capsule("Smile", Vector3(0, 1.445, -0.273), 0.018, 0.105, dark, PI * 0.5)
	for node in get_children():
		if node is MeshInstance3D:
			node.add_to_group("customer_visual_part")
			# Preserve the legacy 1.65m silhouette and its center-pivot knockdown pose.
			node.position.y = node.position.y * 0.83 - 0.825
			node.scale.y *= 0.83
	scale = Vector3.ONE * body_scale

func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.88
	return result

func _sphere(label: String, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.radius = 0.5
	mesh.height = 1.0
	part.mesh = mesh
	part.scale = dimensions * 2.0
	part.position = at
	part.material_override = material
	add_child(part)
	return part

func _capsule(label: String, at: Vector3, radius: float, height: float, material: Material, tilt: float = 0.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := CapsuleMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 4
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = at
	part.rotation.z = tilt
	part.material_override = material
	add_child(part)
	return part
