class_name NormalCustomerMotion
extends Node3D
## The imported clips move only the model's local pivots. The motor supplies
## measured horizontal speed after its physics move, including blocked steps.

const START_SPEED := 0.15
const STOP_SPEED := 0.08
const BLEND_SECONDS := 0.14

@export var wardrobe_parts: PackedScene
@export var wardrobe_prints: Texture2D
var appearance_preset: StringName = &"approved"

@onready var locomotion_player: AnimationPlayer = $NormalCustomer/AnimationPlayer
@onready var blink_player: AnimationPlayer = $BlinkPlayer
@onready var _stride_metres: float = $NormalCustomer/NormalCustomer_DirectionB.get_meta(&"extras").walk_stride_m
var _blink_rng := RandomNumberGenerator.new()
var _until_blink: float

func _ready() -> void:
	CustomerAppearance.dress($NormalCustomer, appearance_preset, wardrobe_parts, wardrobe_prints)
	locomotion_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	blink_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	blink_player.root_node = blink_player.get_path_to(locomotion_player.get_node(locomotion_player.root_node))
	var eyes := AnimationLibrary.new()
	eyes.add_animation(&"Blink", locomotion_player.get_animation(&"Blink"))
	blink_player.add_animation_library(&"", eyes)
	_until_blink = _blink_rng.randf_range(0.8, 4.5)
	locomotion_player.play(&"Idle")
	locomotion_player.advance(0.0)

func advance_motion(speed: float, delta: float) -> void:
	var was_walking := locomotion_player.current_animation == &"Walk"
	var walking := speed >= (STOP_SPEED if was_walking else START_SPEED)
	var clip := &"Walk" if walking else &"Idle"
	if locomotion_player.current_animation != clip:
		locomotion_player.play(clip, BLEND_SECONDS)
	locomotion_player.speed_scale = speed * locomotion_player.current_animation_length / _stride_metres if walking else 1.0
	locomotion_player.advance(delta)
	advance_blink(delta)

func advance_blink(delta: float) -> void:
	if blink_player.is_playing():
		blink_player.advance(delta)
	else:
		_until_blink -= delta
		if _until_blink <= 0.0:
			blink_player.play(&"Blink")
			blink_player.advance(0.0)
			_until_blink = _blink_rng.randf_range(2.4, 5.2)

func rest_for_knockdown() -> void:
	# Restore the authored pose before the outer knockdown pivot tilts. Freezing
	# a mid-stride arm/foot here would change its clearance above the floor.
	blink_player.stop(true)
	locomotion_player.play(&"RESET", 0.0)
	locomotion_player.advance(0.0)
	locomotion_player.stop(true)
