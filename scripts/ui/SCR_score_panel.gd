
class_name ScorePanel
extends PanelContainer


# ---------------------------------------------------------------------------
# Appearance
# ---------------------------------------------------------------------------

@export var panel_colour: Color = Color("#34343C")
@export var inactive_colour: Color = Color("#52525B")
@export var active_colour: Color = Color("#53B98A")
@export var bust_colour: Color = Color("#FF8585")


# ---------------------------------------------------------------------------
# Node references
# ---------------------------------------------------------------------------

@onready var name_label: Label = $Margin/Content/NameLabel
@onready var score_label: Label = $Margin/Content/ScoreLabel
@onready var legs_label: Label = $Margin/Content/LegsLabel
@onready var turn_label: Label = $Margin/Content/TurnLabel
@onready var visit_label: Label = $Margin/Content/VisitLabel

@onready var dart_labels: Array[Label] = [
	$Margin/Content/DartsRow/Dart1,
	$Margin/Content/DartsRow/Dart2,
	$Margin/Content/DartsRow/Dart3
]


# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

var _panel_style := StyleBoxFlat.new()

var _has_darts: bool = false


# ---------------------------------------------------------------------------
# Initialisation
# ---------------------------------------------------------------------------

func _ready() -> void:

	# Configure the participant panel.
	_panel_style.bg_color = panel_colour
	_panel_style.border_color = inactive_colour

	_panel_style.set_border_width_all(2)
	_panel_style.set_corner_radius_all(8)

	add_theme_stylebox_override(
		"panel",
		_panel_style
	)

	# Configure the individual dart slots.
	var dart_style := StyleBoxFlat.new()

	dart_style.bg_color = Color("#232329")
	dart_style.set_corner_radius_all(4)

	for dart_label in dart_labels:

		dart_label.add_theme_stylebox_override(
			"normal",
			dart_style
		)

	reset_visit()


# ---------------------------------------------------------------------------
# Score display
# ---------------------------------------------------------------------------

## Updates this participant's score and match information.
func update_score(
	display_name: String,
	remaining_score: int,
	legs_won: int,
	legs_required: int,
	is_active: bool
) -> void:

	name_label.text = display_name

	score_label.text = str(remaining_score)

	legs_label.text = "Legs: %d / %d" % [
		legs_won,
		legs_required
	]

	# Highlight the currently active participant.
	_panel_style.border_color = (
		active_colour if is_active else inactive_colour
	)

	if is_active:

		turn_label.text = "CURRENT VISIT"

		turn_label.add_theme_color_override(
			"font_color",
			active_colour
		)

	else:

		turn_label.text = (
			"LAST VISIT" if _has_darts else " "
		)

		turn_label.remove_theme_color_override(
			"font_color"
		)


# ---------------------------------------------------------------------------
# Visit display
# ---------------------------------------------------------------------------

## Clears individual dart values for a new visit.
func reset_visit() -> void:

	_has_darts = false

	for dart_label in dart_labels:

		dart_label.text = "—"

	visit_label.text = "Visit: 0"

	visit_label.remove_theme_color_override(
		"font_color"
	)


## Displays an individual dart and the current visit total.
func record_dart(
	dart_index: int,
	result: Dictionary,
	visit_score: int,
	is_bust: bool
) -> void:

	if dart_index < 0 or dart_index >= dart_labels.size():

		return

	_has_darts = true

	dart_labels[dart_index].text = "%s\n%d" % [
		result["label"],
		result["score"]
	]

	# Clearly distinguish a busted visit from a valid visit.
	if is_bust:

		visit_label.text = "BUST — 0 counted"

		visit_label.add_theme_color_override(
			"font_color",
			bust_colour
		)

	else:

		visit_label.text = "Visit: %d" % visit_score

		visit_label.remove_theme_color_override(
			"font_color"
		)
