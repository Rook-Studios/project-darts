
class_name CPUThrow
extends Node


# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

@export_category("Accuracy")

## Standard deviation when aiming at singles and trebles.
@export_range(0.0, 100.0, 0.1)
var scoring_spread: float = 16.0

## Standard deviation when aiming at doubles or the inner bull.
@export_range(0.0, 100.0, 0.1)
var double_spread: float = 12.0


@export_category("Checkout Preferences")

## Preference for each finishing double, from 0 to 10.
## Key 25 represents the inner bull.
@export var double_weights: Dictionary[int, float] = {
	1: 0.0,
	2: 1.0,
	3: 2.0,
	4: 6.0,
	5: 3.0,
	6: 4.0,
	7: 2.0,
	8: 7.0,
	9: 3.0,
	10: 8.0,
	11: 3.0,
	12: 6.0,
	13: 3.0,
	14: 4.0,
	15: 4.0,
	16: 9.0,
	17: 3.0,
	18: 5.0,
	19: 4.0,
	20: 10.0,
	25: 0.0
}


# ---------------------------------------------------------------------------
# Route evaluation
# ---------------------------------------------------------------------------

## Discourages unnecessarily long checkout routes.
const EXTRA_DART_PENALTY: float = 12.0

## Discourages finishing on the bull when an alternative is available.
const BULL_FINISH_PENALTY: float = 5.0

## Slightly favours singles over trebles when setting up a double.
const TREBLE_SETUP_PENALTY: float = 1.0


# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

var _rng := RandomNumberGenerator.new()

var _setup_targets: Array[Vector2i] = _build_setup_targets()


func _ready() -> void:

	_rng.randomize()


# ---------------------------------------------------------------------------
# Target generation
# ---------------------------------------------------------------------------

## Generates the singles and trebles available for checkout setup.
## Higher numbered targets are listed first for tie-breaking.
func _build_setup_targets() -> Array[Vector2i]:

	var targets: Array[Vector2i] = []

	for number in range(20, 0, -1):

		targets.append(Vector2i(number, 3))

	for number in range(20, 0, -1):

		targets.append(Vector2i(number, 1))

	return targets


# ---------------------------------------------------------------------------
# Target selection
# ---------------------------------------------------------------------------

## Chooses the next intended target.
## x = segment number
## y = multiplier
func choose_target(
	remaining_score: int,
	darts_left: int
) -> Vector2i:

	assert(remaining_score >= 2)

	darts_left = clampi(darts_left, 1, 3)

	# First, look for a checkout within the current visit.
	var route: Array[Vector2i] = find_checkout_route(
		remaining_score,
		darts_left
	)

	if not route.is_empty():

		return route[0]

	# If a checkout is not currently possible, look for
	# a route that can be set up for a future visit.
	if darts_left < 3:

		route = find_checkout_route(
			remaining_score,
			3
		)

		if not route.is_empty():

			return route[0]

	# No checkout route is available.
	# Continue scoring normally.
	return Vector2i(20, 3)


# ---------------------------------------------------------------------------
# Checkout planning
# ---------------------------------------------------------------------------

## Finds the most desirable checkout route within a dart limit.
## Returns an empty array if no valid checkout is available.
func find_checkout_route(
	remaining_score: int,
	darts_left: int
) -> Array[Vector2i]:

	# Reject impossible or invalid checkouts.
	if remaining_score < 2 or darts_left <= 0:

		return []

	# Maximum possible checkout:
	# 50 with one dart, 110 with two, 170 with three.
	if remaining_score > 50 + 60 * (darts_left - 1):

		return []

	# Always attempt an immediately available numbered double.
	if remaining_score <= 40 and remaining_score % 2 == 0:

		return [
			Vector2i(
				int(remaining_score / 2.0),
				2
			)
		]

	var best_route: Array[Vector2i] = []
	var best_merit: float = -INF

	# The bull is a valid immediate checkout, but may be
	# less desirable than an ordinary double with darts to spare.
	if remaining_score == 50:

		best_route = [Vector2i(25, 2)]

		best_merit = _score_route(best_route)

	# With only one dart remaining, no further setup is possible.
	if darts_left == 1:

		return best_route

	# Examine every available setup target.
	for target in _setup_targets:

		var next_score: int = (
			remaining_score - target.x * target.y
		)

		# Reject targets that would deliberately cause a bust.
		if next_score < 2:

			continue

		# Search for a checkout using the remaining darts.
		var suffix: Array[Vector2i] = (
			find_checkout_route(
				next_score,
				darts_left - 1
			)
		)

		if suffix.is_empty():

			continue

		# Combine the first target with the remaining route.
		var candidate: Array[Vector2i] = [target]

		candidate.append_array(suffix)

		# Evaluate the complete checkout.
		var merit: float = _score_route(candidate)

		if merit > best_merit:

			best_merit = merit
			best_route = candidate

	return best_route


# ---------------------------------------------------------------------------
# Checkout evaluation
# ---------------------------------------------------------------------------

## Calculates the desirability of a valid checkout route.
func _score_route(
	route: Array[Vector2i]
) -> float:

	# Identify the finishing double.
	var finisher: Vector2i = route[route.size() - 1]

	# Start with its configured preference weight.
	var merit: float = clampf(
		float(double_weights.get(finisher.x, 3.0)),
		0.0,
		10.0
	)

	# Prefer shorter routes.
	merit -= EXTRA_DART_PENALTY * (route.size() - 1)

	# The bull is generally a harder finishing target.
	if finisher.x == 25:

		merit -= BULL_FINISH_PENALTY

	# Prefer a single over a treble when both can achieve
	# an otherwise equally desirable checkout.
	for i in range(route.size() - 1):

		var target: Vector2i = route[i]

		if target.y == 3:

			merit -= TREBLE_SETUP_PENALTY

	return merit


# ---------------------------------------------------------------------------
# Throw simulation
# ---------------------------------------------------------------------------

## Calculates the actual landing point of a CPU dart.
func calculate_landing_point(
	remaining_score: int,
	darts_left: int
) -> Vector2:

	# Determine the intended target.
	var target: Vector2i = choose_target(
		remaining_score,
		darts_left
	)

	# Convert the target to a board-local coordinate.
	var target_point: Vector2 = (
		DartboardGeometry.get_target_point(
			target.x,
			target.y
		)
	)

	# Select the appropriate accuracy spread.
	var spread: float = scoring_spread

	if target.y == 2:

		spread = double_spread

	spread = maxf(spread, 0.0)

	# Simulate horizontal and vertical inaccuracies.
	var error := Vector2(
		_rng.randfn(0.0, spread),
		_rng.randfn(0.0, spread)
	)

	return target_point + error
