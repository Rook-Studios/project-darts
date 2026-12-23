
class_name MatchHUD
extends CanvasLayer


signal action_requested


# ---------------------------------------------------------------------------
# Appearance
# ---------------------------------------------------------------------------

const VICTORY_COLOUR: Color = Color("#53B98A")
const DEFEAT_COLOUR: Color = Color("#FF8585")


# ---------------------------------------------------------------------------
# Node references
# ---------------------------------------------------------------------------

@onready var player_panel: ScorePanel = (
	$Root/LeftColumn/PlayerPanel
)

@onready var cpu_panel: ScorePanel = (
	$Root/RightColumn/CPUPanel
)

@onready var match_label: Label = (
	$Root/LeftColumn/InfoPanel/Margin/Content/MatchLabel
)

@onready var status_label: Label = (
	$Root/LeftColumn/InfoPanel/Margin/Content/StatusLabel
)

@onready var action_button: Button = (
	$Root/LeftColumn/InfoPanel/Margin/Content/ActionButton
)


# ---------------------------------------------------------------------------
# Initialisation
# ---------------------------------------------------------------------------

func _ready() -> void:

	_configure_mouse_input($Root)

	action_button.pressed.connect(
		_on_action_pressed
	)

	action_button.hide()


# ---------------------------------------------------------------------------
# Input handling
# ---------------------------------------------------------------------------

## Keep non-interactive UI from blocking mouse-based gameplay.
func _configure_mouse_input(node: Node) -> void:

	if node is Control:

		var control: Control = node as Control

		if control is Button:

			control.mouse_filter = Control.MOUSE_FILTER_STOP
			control.focus_mode = Control.FOCUS_NONE

		else:

			control.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for child in node.get_children():

		_configure_mouse_input(child)


func _on_action_pressed() -> void:

	action_requested.emit()


# ---------------------------------------------------------------------------
# Presentation management
# ---------------------------------------------------------------------------

## Clears both participants' dart displays for a new leg.
func reset_leg() -> void:

	player_panel.reset_visit()
	cpu_panel.reset_visit()


## Clears only the participant who is beginning a visit.
func begin_visit(
	side: MatchController.Participant
) -> void:

	_panel_for(side).reset_visit()


## Displays an individual scored dart.
func record_dart(
	controller: MatchController,
	result: Dictionary,
	outcome: MatchController.Outcome
) -> void:

	if outcome == MatchController.Outcome.IGNORED:

		return

	var panel: ScorePanel = (
		_panel_for(controller.active_side)
	)

	panel.record_dart(
		controller.darts_thrown - 1,
		result,
		controller.get_visit_score(),
		outcome == MatchController.Outcome.BUST
	)


# ---------------------------------------------------------------------------
# HUD refresh
# ---------------------------------------------------------------------------

## Reads the current match state and updates the interface.
func refresh(
	controller: MatchController,
	message: String
) -> void:

	var visit_active: bool = (
		controller.phase == MatchController.Phase.IN_VISIT
	)

	# Update the player's panel.
	player_panel.update_score(
		"PLAYER",
		controller.get_remaining_score(
			MatchController.Participant.PLAYER
		),
		controller.get_legs_won(
			MatchController.Participant.PLAYER
		),
		controller.legs_to_win,
		visit_active and controller.active_side
		== MatchController.Participant.PLAYER
	)

	# Update the CPU's panel.
	cpu_panel.update_score(
		"CPU",
		controller.get_remaining_score(
			MatchController.Participant.CPU
		),
		controller.get_legs_won(
			MatchController.Participant.CPU
		),
		controller.legs_to_win,
		visit_active and controller.active_side
		== MatchController.Participant.CPU
	)

	# Update the overall match information.
	match_label.text = "Leg %d | Best of %d" % [
		controller.leg_number,
		controller.get_best_of()
	]

	status_label.text = message

	status_label.remove_theme_color_override(
		"font_color"
	)

	# No action button is required during gameplay.
	action_button.hide()

	# Show the appropriate action after a leg or match.
	if controller.phase == MatchController.Phase.LEG_OVER \
	or controller.phase == MatchController.Phase.MATCH_OVER:

		var player_won: bool = (
			controller.active_side
			== MatchController.Participant.PLAYER
		)

		status_label.add_theme_color_override(
			"font_color",
			VICTORY_COLOUR if player_won else DEFEAT_COLOUR
		)

		if controller.phase == MatchController.Phase.LEG_OVER:

			action_button.text = "Next leg (Enter)"

		else:

			action_button.text = "Play again (R)"

		action_button.show()


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _panel_for(
	side: MatchController.Participant
) -> ScorePanel:

	if side == MatchController.Participant.PLAYER:

		return player_panel

	return cpu_panel
