class_name VisitorParts
extends RefCounted

const LIBRARY := preload("res://assets/characters/visitors/resort.glb")
static var _parts := {}

static func attach(socket: Node3D, label: StringName) -> MeshInstance3D:
	if _parts.is_empty():
		var source := LIBRARY.instantiate()
		for item: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
			_parts[item.name] = item.mesh
		source.free()
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = _parts[label]
	socket.add_child(piece)
	return piece
