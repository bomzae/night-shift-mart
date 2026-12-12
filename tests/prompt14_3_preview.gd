extends "res://tests/fixture_customer_preview.gd"

func _init() -> void:
	model_path = "res://artifacts/prompt14_3/source/normal_customer.glb"
	output_dir = "res://artifacts/prompt14_3/godot"
	capture_store = false

func _check_revision(_customer: Node3D, bounds: AABB) -> void:
	_check(bounds.size.x > 0.60 and bounds.size.x < 0.72, "14.3 visual width stays close to the 0.64m capsule; measured %.3fm" % bounds.size.x)
