extends "res://tests/prompt14_14_film.gd"
## Same Main, cameras, physical products and ABBA sampling as the first five packages.
func run_checks() -> void:
	output_dir = "res://artifacts/prompt14_15/godot/"
	frames_dir = "res://.godot/pantryFilm/"
	goods = ["glass_drink","juice","bread","instant_noodles","cooking_oil","rice_bag"]
	throw_key = "juice"
	scale_positions = [1.13,.82,.37,-.09,-.46,-.95]
	return_shelf = "InstantNoodlesShelf"
	await super.run_checks()

func drop_positions() -> Array:
	return [Vector3(-.52,1.4,-.53),Vector3(.47,1.45,-.49),Vector3(-.1,1.42,-.45),
		Vector3(.47,1.47,.36),Vector3(-.55,1.4,.29),Vector3(-.085,1.43,.33)]

func check_triangle_budget(old_count: int, current_count: int) -> void:
	# The pantry baseline includes plain 12-triangle boxes. Compare finished art at equal count.
	check(old_count > 0 and current_count <= 51648, "240 packages at or below approved 51648-triangle reference")
