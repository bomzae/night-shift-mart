class_name TouristMotion
extends NormalCustomerMotion

# The order also indexes the six panels of resort_prints.png.
const TRIPS := {
	&"dairy": {"shirt": Color("#089a96"), "pants": Color("#193f5a"), "parts": ["Bucket"]},
	&"paprika": {"shirt": Color("#ec485f"), "pants": Color("#512751"), "parts": ["Shades","Hibiscus"]},
	&"granola": {"shirt": Color("#f79833"), "pants": Color("#126450"), "parts": ["Snap"]},
	&"tide": {"shirt": Color("#3866c2"), "pants": Color("#213969"), "parts": ["Visor"]},
	&"lilac": {"shirt": Color("#733da1"), "pants": Color("#452857"), "parts": ["Hibiscus","Snap"]},
	&"espresso": {"shirt": Color("#166659"), "pants": Color("#523542"), "parts": ["Bucket","Shades"]},
}
const ATLAS := preload("res://assets/characters/visitors/resort_prints.png")
static var _prints := {}
@onready var _head: Node3D = find_child("HeadMotion", true, false)
var _clock := 0.0

func _ready() -> void:
	if not TRIPS.has(appearance_preset):
		appearance_preset = &"dairy"
	super._ready()
	var style: Dictionary = TRIPS[appearance_preset]
	var body := find_child("BodyMotion", true, false) as Node3D
	_head.find_child("Mouth |*", true, false).hide()
	var glasses := _head.get_node_or_null("Glasses")
	if glasses: glasses.free()
	VisitorParts.attach(_head, "Grin")
	for label in style.parts:
		if label == "Snap":
			var snap := VisitorParts.attach(body, label)
			snap.scale = CustomerAppearance.BODY_SCALES[CustomerAppearance.PRESETS[appearance_preset].body]
		else:
			VisitorParts.attach(_head, label)
	var colors := {
		"NSM | Shirt": style.shirt, "NSM | Shirt_Light": (style.shirt as Color).lightened(.08),
		"NSM | Pants": style.pants, "NSM | Pants_Light": style.shirt,
		"PackCanvas": style.pants, "PackWebbing": Color("#ffcb57"), "Ribbon": style.shirt,
		"Straw": Color("#ffeac0") if appearance_preset == &"espresso" else Color("#ffd575")
	}
	for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		for surface in part.mesh.get_surface_count():
			var original := part.mesh.surface_get_material(surface) as StandardMaterial3D
			var slot := original.resource_name
			if slot == "NSM | Printed shirt and shopper" and part.name.begins_with("Torso |"):
				if not _prints.has(appearance_preset):
					var index := TRIPS.keys().find(appearance_preset)
					var panel := original.duplicate() as StandardMaterial3D
					panel.albedo_texture = ATLAS
					panel.uv1_scale = Vector3(.5,.5,1)
					panel.uv1_offset = Vector3((index%3)/3.0,.5 if index>=3 else 0.0,0)
					_prints[appearance_preset] = panel
				part.set_surface_override_material(surface,_prints[appearance_preset])
			elif colors.has(slot):
				part.set_surface_override_material(surface,CustomerAppearance._colored_material(original,colors[slot]))
	_clock = _blink_rng.randf_range(0,9)

func advance_motion(speed: float, delta: float) -> void:
	super.advance_motion(speed,delta)
	_clock += delta
	var shopper := get_parent() as BasicCustomer
	if shopper.state != BasicCustomer.State.STORE or shopper.fire_reaction.active():
		return
	# Idle looks around. A passing display occasionally catches the eye for a beat.
	var stopped := locomotion_player.current_animation == &"Idle"
	var attention := pow(maxf(0,cos(_clock*1.36)),3)
	var yaw := .38*sin(_clock*1.9) if stopped else .33*attention*sin(_clock*.81)
	_head.rotate_object_local(Vector3.UP,yaw)
	_head.rotate_object_local(Vector3.RIGHT,.09*attention)
	_head.rotate_object_local(Vector3.BACK,.09*yaw)
