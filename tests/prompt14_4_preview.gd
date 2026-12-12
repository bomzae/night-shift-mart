extends "res://tests/fixture_customer_preview.gd"

func _init() -> void:
	model_path = "res://artifacts/prompt14_4/source/normal_customer.glb"
	output_dir = "res://artifacts/prompt14_4/godot"

func _check_revision(customer: Node3D, bounds: AABB) -> void:
	_check(bounds.size.x > 0.62 and bounds.size.x < 0.76, "14.4 widened silhouette measures %.3fm" % bounds.size.x)
	_check(customer.find_child("Hair | Unified swept crown and fringe", true, false) != null, "14.4 GLB contains the unified swept hairstyle")
