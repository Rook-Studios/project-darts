
extends Node2D


# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

@export_category("Match Settings")

## Number of legs required to win the match.
@export_range(1, 10, 1)
var legs_to_win: int = 2


@export_category("Prototype Settings")

## Temporary starting score override for testing.
@export_range(2, 501, 1)
var practice_start_score: int = 501

## Delay before clearing completed visits.
@export_range(0.0, 5.0, 0.1)
var visit_end_delay: float = 1.2

## Delay before each CPU dart is thrown.
@export_range(0.0, 5.0, 0.05)
var cpu_throw_delay: float = 0.65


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

@onready var match_controller: MatchController = (
	$MatchController
)

@onready var cpu_throw: CPUThrow = $CPUThrow

@onready var debug_label: Label = $DebugLabel
@onready var match_hud: MatchHUD = $MatchHUD


# ---------------------------------------------------------------------------
# Initialisation
# ---------------------------------------------------------------------------

func _ready() -> void:

	player_throw.dart_thrown.connect(
		_on_player_dart_thrown
	)

	match_hud.action_requested.connect(
		_on_hud_action
	)

	await _start_match()


# ---------------------------------------------------------------------------
# Match management
# ---------------------------------------------------------------------------

func _start_match() -> void:

	match_controller.start_match(
		legs_to_win,
		practice_start_score
	)

	await _begin_current_leg()


# ---------------------------------------------------------------------------
# Leg management
# ---------------------------------------------------------------------------

## Prepares the board and begins the appropriate participant's visit.
func _begin_current_leg() -> void:

	player_throw.set_throw_enabled(false)

	dart_presentation.clear_darts()

	match_hud.reset_leg()

	if match_controller.leg_starter == MatchController.Participant.PLAYER:

		_start_player_visit()

	else:

		await _play_cpu_visit()


# ---------------------------------------------------------------------------
# Player visit
# ---------------------------------------------------------------------------

func _start_player_visit() -> void:

	match_controller.start_visit(
		MatchController.Participant.PLAYER
	)

	match_hud.begin_visit(
		MatchController.Participant.PLAYER
	)

	match_hud.refresh(
		match_controller,
		"Your visit.\nClick to aim.\nClick again to throw."
	)

	player_throw.set_throw_enabled(true)


func _on_player_dart_thrown(
	landing_point: Vector2
) -> void:

	if match_controller.phase != MatchController.Phase.IN_VISIT:
		return

	if match_controller.active_side != MatchController.Participant.PLAYER:
		return

	var outcome: MatchController.Outcome = (
		await _resolve_dart(landing_point)
	)

	match outcome:

		MatchController.Outcome.CONTINUE:

			player_throw.set_throw_enabled(true)

		MatchController.Outcome.VISIT_END, \
		MatchController.Outcome.BUST:

			await _finish_visit()

			await _play_cpu_visit()

		MatchController.Outcome.CHECKOUT, \
		MatchController.Outcome.IGNORED:

			pass


# ---------------------------------------------------------------------------
# CPU visit
# ---------------------------------------------------------------------------

func _play_cpu_visit() -> void:

	player_throw.set_throw_enabled(false)

	match_controller.start_visit(
		MatchController.Participant.CPU
	)

	match_hud.begin_visit(
		MatchController.Participant.CPU
	)

	match_hud.refresh(
		match_controller,
		"CPU is aiming..."
	)

	while match_controller.phase == MatchController.Phase.IN_VISIT:

		# CPU preparation delay.
		await get_tree().create_timer(cpu_throw_delay).timeout

		var remaining: int = (
			match_controller.get_remaining_score(
				MatchController.Participant.CPU
			)
		)

		# Number of darts available for checkout planning.
		var darts_left: int = (
			MatchController.DARTS_PER_VISIT
			- match_controller.darts_thrown
		)

		var landing_point: Vector2 = (
			cpu_throw.calculate_landing_point(
				remaining,
				darts_left
			)
		)

		var outcome: MatchController.Outcome = (
			await _resolve_dart(landing_point)
		)

		match outcome:

			MatchController.Outcome.CONTINUE:

				continue

			MatchController.Outcome.VISIT_END, \
			MatchController.Outcome.BUST:

				await _finish_visit()

				_start_player_visit()

				return

			MatchController.Outcome.CHECKOUT, \
			MatchController.Outcome.IGNORED:

				return


# ---------------------------------------------------------------------------
# Shared throw resolution
# ---------------------------------------------------------------------------

func _resolve_dart(
	landing_point: Vector2
) -> MatchController.Outcome:

	await dart_presentation.play_throw(landing_point)

	var result: Dictionary = (
		dartboard.score_at(landing_point)
	)

	var outcome: MatchController.Outcome = (
		match_controller.apply_dart(result)
	)

	# Display the individual dart and visit total.
	match_hud.record_dart(
		match_controller,
		result,
		outcome
	)

	var participant_name: String = (
		_participant_name(match_controller.active_side)
	)

	var message: String = ""

	match outcome:

		MatchController.Outcome.CONTINUE:

			message = "%s continues their visit." % (
				participant_name
			)

		MatchController.Outcome.VISIT_END:

			message = "%s visit complete: %d points." % [
				participant_name,
				match_controller.get_visit_score()
			]

		MatchController.Outcome.BUST:

			message = "%s BUST! Score restored to %d." % [
				participant_name,
				match_controller.visit_start_score
			]

		MatchController.Outcome.CHECKOUT:

			if match_controller.phase == MatchController.Phase.MATCH_OVER:

				if match_controller.active_side == MatchController.Participant.PLAYER:

					message = "VICTORY!\nYou won the match."

				else:

					message = "DEFEAT!\nCPU won the match."

			else:

				message = "%s WINS LEG %d!" % [
					participant_name.to_upper(),
					match_controller.leg_number
				]

		MatchController.Outcome.IGNORED:

			message = "Unexpected dart outcome."

			push_error(
				"Dart submitted outside an active visit."
			)

	# Refresh both participant panels and match status.
	match_hud.refresh(
		match_controller,
		message
	)

	return outcome



# ---------------------------------------------------------------------------
# Shared visit transitions
# ---------------------------------------------------------------------------

func _finish_visit() -> void:

	await get_tree().create_timer(visit_end_delay).timeout

	dart_presentation.clear_darts()


# ---------------------------------------------------------------------------
# Match progression
# ---------------------------------------------------------------------------

## Responds to the HUD's contextual action button.
func _on_hud_action() -> void:

	if match_controller.phase == MatchController.Phase.LEG_OVER:

		if match_controller.start_next_leg():

			await _begin_current_leg()

	elif match_controller.phase == MatchController.Phase.MATCH_OVER:

		await _start_match()


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:

	if event.is_action_pressed("continue_match"):

		if match_controller.phase == MatchController.Phase.LEG_OVER:

			get_viewport().set_input_as_handled()

			await _on_hud_action()

	elif event.is_action_pressed("restart_leg"):

		if match_controller.phase == MatchController.Phase.MATCH_OVER:

			get_viewport().set_input_as_handled()

			await _on_hud_action()



# ---------------------------------------------------------------------------
# Debug UI
# ---------------------------------------------------------------------------

func _participant_name(
	side: MatchController.Participant
) -> String:

	if side == MatchController.Participant.PLAYER:

		return "Player"

	return "CPU"


func _update_debug_label(
	last_dart: String,
	message: String
) -> void:

	debug_label.text = (
		"501 | Player vs CPU\n"
		+ "Leg %d | Best of %d\n"
		+ "Leg starter: %s\n\n"
		+ "Player: %d | Legs: %d\n"
		+ "CPU: %d | Legs: %d\n\n"
		+ "Current visit: %s\n"
		+ "Darts: %d / %d\n"
		+ "Visit score: %d\n"
		+ "Last dart: %s\n\n"
		+ "%s"
	) % [
		match_controller.leg_number,
		match_controller.get_best_of(),
		_participant_name(match_controller.leg_starter),
		match_controller.get_remaining_score(
			MatchController.Participant.PLAYER
		),
		match_controller.get_legs_won(
			MatchController.Participant.PLAYER
		),
		match_controller.get_remaining_score(
			MatchController.Participant.CPU
		),
		match_controller.get_legs_won(
			MatchController.Participant.CPU
		),
		_participant_name(match_controller.active_side),
		match_controller.darts_thrown,
		MatchController.DARTS_PER_VISIT,
		match_controller.get_visit_score(),
		last_dart,
		message
	]
