extends RefCounted
## Only mesh resources are shared. The Blender lineup transforms are not part of the item.
const LIBRARIES := [
	preload("res://assets/products/products.glb"),
	preload("res://assets/products/pantry.glb"),
	preload("res://assets/products/household.glb"),
	preload("res://assets/products/appliances.glb"),
]
static var packages: Dictionary[StringName, Mesh] = {}
static var envelopes: Dictionary[ProductDefinition, PrimitiveMesh] = {}

static func attach(grip: MeshInstance3D, product: ProductDefinition) -> bool:
	if packages.is_empty():
		for source: PackedScene in LIBRARIES:
			var library := source.instantiate()
			for part: MeshInstance3D in library.find_children("*", "MeshInstance3D"):
				packages[part.name] = part.mesh
			library.free()
	if not packages.has(product.id):
		return false

	# Carry distance and both hand rigs query the original primitive. Keep it
	# out of all render passes and inherit the same transform during theft.
	if not envelopes.has(product):
		envelopes[product] = product.mesh()
	grip.mesh = envelopes[product]
	grip.layers = 0
	grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var package := MeshInstance3D.new()
	package.name = "Package"
	package.mesh = packages[product.id]
	grip.add_child(package)
	return true
