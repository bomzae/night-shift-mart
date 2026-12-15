class_name FamilyMotion
extends NormalCustomerMotion
## One column per household, two garment cuts. Keep the shopping RNG independent.
const LOOKS := [
	["HairTied", "HairShort", Color("#f4b186"), Color("#803942"), Color("#eb6787"), Color("#993954")],
	["HairParted", "", Color("#c98354"), Color("#482b31"), Color("#127987"), Color("#12475d")],
	["HairCurly", "HairCurly", Color("#94553b"), Color("#382033"), Color("#7555ae"), Color("#392659")],
]
const PARTS := preload("res://assets/characters/normal_customer/customer_parts.glb")
const PRINTS := preload("res://assets/characters/lost_family/prints.png")
static var _pieces := {}
static var _inks := {}
var column := 0
var little := false
var _clock := 0.0
var _celebrate := 0.0
var _happy := false
var _paused := false
var _yaw := PI
@onready var head: Node3D = find_child("HeadMotion",true,false)
@onready var searching: Node3D = head.find_child("Searching",true,false)
@onready var relieved: Node3D = head.find_child("Relieved",true,false)

func _ready() -> void:
	super._ready()
	relieved.hide()
	$NormalCustomer.rotation.y = 0
	_clock = _blink_rng.randf_range(0,6)

func _attach(socket: Node3D, label: String) -> void:
	if _pieces.is_empty():
		var source := PARTS.instantiate()
		for piece: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
			_pieces[piece.name] = piece.mesh
		source.free()
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = _pieces[label]
	if label == "HairCurly":
		part.position.y = .036 # Clear the raised inner brow.
	socket.add_child(part)

func dress(index: int, child: bool) -> void:
	column = index
	little = child
	var style: Array = LOOKS[index]
	var hair: String = style[1 if child else 0]
	if not hair.is_empty():
		for part in head.find_children("Hair |*","MeshInstance3D",true,false):
			part.free()
		_attach(head.get_node("FamilyHead"),hair)
	if child:
		_attach(find_child("BodyMotion",true,false),"Backpack")
	var accent := Color("#ffba86") if index == 0 else Color("#ffca46")
	var cloth: Color = accent if child else style[4]
	var colors := {
		"NSM | Skin":style[2], "NSM | Hair":style[3], "HairBase":style[3],
		"NSM | Hair_Light":(style[3] as Color).lightened(.12),
		"NSM | Shirt":cloth, "NSM | Shirt_Light":cloth.lightened(.12),
		"NSM | Pants":style[5], "NSM | Pants_Light":style[4],
		"PackCanvas":style[4], "PackWebbing":style[5],
	}
	for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		for surface in part.mesh.get_surface_count():
			var original := part.mesh.surface_get_material(surface) as StandardMaterial3D
			var slot := original.resource_name
			if slot == "NSM | Printed shirt and shopper":
				if not _inks.has(index):
					var panel := original.duplicate() as StandardMaterial3D
					panel.albedo_texture = PRINTS
					panel.uv1_offset.x = index / 3.0
					_inks[index] = panel
				part.set_surface_override_material(surface,_inks[index])
			elif colors.has(slot):
				part.set_surface_override_material(surface,CustomerAppearance._colored_material(original,colors[slot]))

func celebrate() -> void:
	_happy = true
	searching.hide()
	relieved.show()
	_celebrate = .76

func pose(delta: float, direction: Vector3, suspend: bool) -> void:
	_celebrate = maxf(0,_celebrate-delta)
	if suspend:
		if not _paused:
			rest_for_knockdown()
		_paused = true
		return
	_paused = false
	_clock += delta
	# Yaw inside the fall pivot. Neither rigid body nor exit steering is rotated.
	if direction.slide(Vector3.UP).length_squared() > .01:
		var target := Vector3.FORWARD.signed_angle_to(direction.slide(Vector3.UP),Vector3.UP)
		_yaw = rotate_toward(_yaw,target,delta*9)
	$NormalCustomer.global_rotation.y = _yaw + PI
	if _celebrate > 0:
		var beat := sin(PI * _celebrate / .76)
		head.rotate_object_local(Vector3.RIGHT,beat*(-.32 if little else .34))
		for side in [-1,1]:
			var arm := find_child("ShoulderL" if side < 0 else "ShoulderR",true,false) as Node3D
			arm.rotate_object_local(Vector3.BACK,side*beat*(.86 if little else .44))
	elif not _happy and locomotion_player.current_animation == &"Idle":
		var phase := _clock * (2.45 if little else 1.76)
		head.rotate_object_local(Vector3.UP, .4*sin(phase)+.12*sin(phase*1.63))
		head.rotate_object_local(Vector3.BACK, .065*cos(phase))
		head.rotate_object_local(Vector3.RIGHT, -.065 if little else .09)
