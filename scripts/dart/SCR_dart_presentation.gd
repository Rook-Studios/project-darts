
class_name DartPresentation
extends Node2D


# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

const DART_SCENE: PackedScene = preload(
	"res://scenes/dart/SCN_dart.tscn"
)


@export_category("Throw Animation")

## Starting position in board-local coordinates.
@export var release_position: Vector2 = Vector2(0, 250)

## Time taken for a dart to reach the board.
@export_range(0.05, 2.0, 0.01)
var flight_duration: float = 0.25

## Dart scale at the beginning of the animation.
@export_range(0.1, 10.0, 0.1)
var release_scale: float = 3.0

## Dart scale once it reaches the board.
@export_range(0.1, 5.0, 0.1)
var landed_scale: float = 0.8


# ---------------------------------------------------------------------------
# Throw animation
# ---------------------------------------------------------------------------

## Creates and animates a dart towards its landing point.
## Completes once the dart has reached the board.
func play_throw(landing_point: Vector2) -> void:

	var dart: Node2D = DART_SCENE.instantiate() as Node2D

	# Set the dart's starting transform.
	dart.position = release_position
	dart.scale = Vector2.ONE * release_scale

	add_child(dart)

	# Animate position and scale simultaneously.
	var tween := create_tween()

	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(
		dart,
		"position",
		landing_point,
		flight_duration
	)

	tween.tween_property(
		dart,
		"scale",
		Vector2.ONE * landed_scale,
		flight_duration
	)

	# Wait until the animation has completed.
	await tween.finished

	# Guarantee the final transform.
	dart.position = landing_point
	dart.scale = Vector2.ONE * landed_scale


# ---------------------------------------------------------------------------
# Board management
# ---------------------------------------------------------------------------

## Removes all displayed darts.
## Only call between throws, not during an active flight.
func clear_darts() -> void:

	for dart in get_children():
		remove_child(dart)
		dart.queue_free()
