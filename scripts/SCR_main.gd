
extends Node2D


# ---------------------------------------------------------------------------
# Node references
# ---------------------------------------------------------------------------

@onready var dartboard: Dartboard = $Dartboard

@onready var player_throw: PlayerThrow = (
	$Dartboard/PlayerThrow
)

@onready var dart_presentation: DartPresentation = (
	$Dartboard/DartPresentation
)

@onready var debug_label: Label = $DebugLabel


# ---------------------------------------------------------------------------
# Temporary visit tracking
# ---------------------------------------------------------------------------

const DARTS_PER_VISIT: int = 3

var _darts_thrown: int = 0
var _visit_score: int = 0


# ---------------------------------------------------------------------------
# Initialisation
# ---------------------------------------------------------------------------

func _ready() -> void:

	player_throw.dart_thrown.connect(
		_on_player_dart_thrown
	)

	debug_label.text = (
		"First click: Lock aim\n"
		+ "Second click: Throw dart"
	)


# ---------------------------------------------------------------------------
# Player throwing
# ---------------------------------------------------------------------------

func _on_player_dart_thrown(
	landing_point: Vector2
) -> void:

	# Temporary prototype behaviour:
	# Clear the previous visit before the next dart.
	if _darts_thrown >= DARTS_PER_VISIT:
		_reset_visit()

	# Play the dart's flight animation.
	await dart_presentation.play_throw(landing_point)

	# Read the score once the dart has landed.
	var result: Dictionary = (
		dartboard.score_at(landing_point)
	)

	_darts_thrown += 1
	_visit_score += int(result["score"])

	_update_debug_label(result)

	print(
		"Landing point: ", landing_point,
		" | Result: ", result
	)

	# Allow the player to begin aiming again.
	player_throw.set_throw_enabled(true)


# ---------------------------------------------------------------------------
# Temporary visit management
# ---------------------------------------------------------------------------

func _reset_visit() -> void:

	dart_presentation.clear_darts()

	_darts_thrown = 0
	_visit_score = 0


# ---------------------------------------------------------------------------
# Debug UI
# ---------------------------------------------------------------------------

func _update_debug_label(result: Dictionary) -> void:

	debug_label.text = (
		"Segment: %s\n"
		+ "Score: %d\n"
		+ "Double: %s\n\n"
		+ "Darts: %d / %d\n"
		+ "Visit score: %d"
	) % [
		result["label"],
		result["score"],
		str(result["is_double"]),
		_darts_thrown,
		DARTS_PER_VISIT,
		_visit_score
	]
