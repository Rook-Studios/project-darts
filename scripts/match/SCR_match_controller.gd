
class_name MatchController
extends Node


# ---------------------------------------------------------------------------
# Rules
# ---------------------------------------------------------------------------

const STARTING_SCORE: int = 501
const DARTS_PER_VISIT: int = 3


# ---------------------------------------------------------------------------
# Match states
# ---------------------------------------------------------------------------

enum Participant {
	PLAYER,
	CPU
}

enum Phase {
	IDLE,
	BETWEEN_VISITS,
	IN_VISIT,
	LEG_OVER,
	MATCH_OVER
}

enum Outcome {
	CONTINUE,
	VISIT_END,
	BUST,
	CHECKOUT,
	IGNORED
}


# ---------------------------------------------------------------------------
# Match state
# ---------------------------------------------------------------------------

var legs_to_win: int = 2

var legs_won: Array[int] = [
	0,
	0
]

var leg_number: int = 0

var leg_starter: Participant = Participant.PLAYER

var _leg_starting_score: int = STARTING_SCORE


# ---------------------------------------------------------------------------
# Leg state
# ---------------------------------------------------------------------------

var phase: Phase = Phase.IDLE
var active_side: Participant = Participant.PLAYER

var remaining_scores: Array[int] = [
	STARTING_SCORE,
	STARTING_SCORE
]

var visit_start_score: int = STARTING_SCORE
var darts_thrown: int = 0


# ---------------------------------------------------------------------------
# Match management
# ---------------------------------------------------------------------------

## Resets the entire match and prepares its first leg.
func start_match(
	required_legs: int,
	starting_score: int = STARTING_SCORE
) -> void:

	legs_to_win = maxi(required_legs, 1)

	_leg_starting_score = maxi(starting_score, 2)

	legs_won = [0, 0]

	leg_number = 1

	# The player always begins the first leg for now.
	leg_starter = Participant.PLAYER

	_reset_leg()


# ---------------------------------------------------------------------------
# Leg management
# ---------------------------------------------------------------------------

## Advances to the next leg without resetting match progress.
func start_next_leg() -> bool:

	# Only advance after a completed, non-final leg.
	if phase != Phase.LEG_OVER:

		return false

	leg_number += 1

	# Alternate the starting participant.
	if leg_starter == Participant.PLAYER:

		leg_starter = Participant.CPU

	else:

		leg_starter = Participant.PLAYER

	_reset_leg()

	return true


## Resets the information belonging to a single leg.
func _reset_leg() -> void:

	remaining_scores[Participant.PLAYER] = _leg_starting_score
	remaining_scores[Participant.CPU] = _leg_starting_score

	active_side = leg_starter

	visit_start_score = _leg_starting_score

	darts_thrown = 0

	phase = Phase.BETWEEN_VISITS


# ---------------------------------------------------------------------------
# Visit management
# ---------------------------------------------------------------------------

## Begins a visit for the specified participant.
func start_visit(side: Participant) -> void:

	if phase != Phase.BETWEEN_VISITS:

		push_error("Cannot start a visit in the current leg phase.")

		return

	active_side = side

	visit_start_score = remaining_scores[side]

	darts_thrown = 0

	phase = Phase.IN_VISIT


# ---------------------------------------------------------------------------
# Scoring
# ---------------------------------------------------------------------------

## Applies the scoring result of one dart to the active participant.
func apply_dart(result: Dictionary) -> Outcome:

	if phase != Phase.IN_VISIT:

		return Outcome.IGNORED

	var dart_score: int = int(result["score"])
	var is_double: bool = bool(result["is_double"])

	var new_score: int = (
		remaining_scores[active_side] - dart_score
	)

	darts_thrown += 1

	# Check all three bust conditions.
	if new_score < 0 \
	or new_score == 1 \
	or (new_score == 0 and not is_double):

		remaining_scores[active_side] = visit_start_score

		phase = Phase.BETWEEN_VISITS

		return Outcome.BUST

	# Apply the valid score.
	remaining_scores[active_side] = new_score

	# Check for a successful checkout.
	if new_score == 0:

		# Award the completed leg.
		legs_won[active_side] += 1

		# Determine whether the match is also complete.
		if legs_won[active_side] >= legs_to_win:

			phase = Phase.MATCH_OVER

		else:

			phase = Phase.LEG_OVER

		return Outcome.CHECKOUT

	# End the visit after three darts.
	if darts_thrown >= DARTS_PER_VISIT:

		phase = Phase.BETWEEN_VISITS

		return Outcome.VISIT_END

	return Outcome.CONTINUE


# ---------------------------------------------------------------------------
# Information
# ---------------------------------------------------------------------------

## Returns the remaining score of a specified participant.
func get_remaining_score(side: Participant) -> int:

	return remaining_scores[side]


## Returns the number of legs won by a participant.
func get_legs_won(side: Participant) -> int:

	return legs_won[side]


## Returns the valid points scored in the current visit.
func get_visit_score() -> int:

	return visit_start_score - remaining_scores[active_side]


## Returns the maximum number of legs in the current match.
func get_best_of() -> int:

	return legs_to_win * 2 - 1
