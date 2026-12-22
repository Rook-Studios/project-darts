
class_name Dartboard
extends Node2D


# ---------------------------------------------------------------------------
# Visual settings
# ---------------------------------------------------------------------------

@export_category("Board Colours")

@export var dark_single: Color = Color("#29292B")
@export var light_single: Color = Color("#E7DBB8")

@export var red_ring: Color = Color("#BD4144")
@export var green_ring: Color = Color("#347F5B")

@export var surround_colour: Color = Color("#202023")
@export var number_colour: Color = Color.WHITE

@export_category("Board Appearance")

@export var surround_radius: float = 210.0
@export var number_radius: float = 190.0
@export var number_font_size: int = 14

const ARC_STEPS: int = 16


# ---------------------------------------------------------------------------
# Board drawing
# ---------------------------------------------------------------------------

func _draw() -> void:

	# Non-scoring outer surround.
	draw_circle(
		Vector2.ZERO,
		surround_radius,
		surround_colour
	)

	# Draw each numbered segment.
	for i in range(DartboardGeometry.SEGMENT_ORDER.size()):
		_draw_segment(i)

	# Draw the two bull regions.
	draw_circle(
		Vector2.ZERO,
		DartboardGeometry.OUTER_BULL_RADIUS,
		green_ring
	)

	draw_circle(
		Vector2.ZERO,
		DartboardGeometry.BULL_RADIUS,
		red_ring
	)

	_draw_numbers()


## Draws the four scoring bands of one numbered segment.
func _draw_segment(index: int) -> void:

	var centre_angle: float = (
		index * DartboardGeometry.SEGMENT_ANGLE
	)

	var half_angle: float = (
		DartboardGeometry.SEGMENT_ANGLE / 2.0
	)

	var start_angle: float = centre_angle - half_angle
	var end_angle: float = centre_angle + half_angle

	var is_dark: bool = index % 2 == 0

	var single_colour: Color = (
		dark_single if is_dark else light_single
	)

	var ring_colour: Color = (
		red_ring if is_dark else green_ring
	)

	# Double
	_draw_sector(
		DartboardGeometry.DOUBLE_OUTER_RADIUS,
		start_angle,
		end_angle,
		ring_colour
	)

	# Outer single
	_draw_sector(
		DartboardGeometry.DOUBLE_INNER_RADIUS,
		start_angle,
		end_angle,
		single_colour
	)

	# Treble
	_draw_sector(
		DartboardGeometry.TREBLE_OUTER_RADIUS,
		start_angle,
		end_angle,
		ring_colour
	)

	# Inner single
	_draw_sector(
		DartboardGeometry.TREBLE_INNER_RADIUS,
		start_angle,
		end_angle,
		single_colour
	)


## Draws a filled circular sector.
func _draw_sector(
	radius: float,
	start_angle: float,
	end_angle: float,
	colour: Color
) -> void:

	var points := PackedVector2Array()

	points.append(Vector2.ZERO)

	for i in range(ARC_STEPS + 1):

		var weight: float = float(i) / float(ARC_STEPS)

		var angle: float = lerpf(
			start_angle,
			end_angle,
			weight
		)

		var point: Vector2 = (
			DartboardGeometry.direction_from_angle(angle)
			* radius
		)

		points.append(point)

	draw_colored_polygon(points, colour)


## Draws the numbers surrounding the scoring area.
func _draw_numbers() -> void:

	var font: Font = ThemeDB.fallback_font

	for i in range(DartboardGeometry.SEGMENT_ORDER.size()):

		var angle: float = (
			i * DartboardGeometry.SEGMENT_ANGLE
		)

		var text: String = str(
			DartboardGeometry.SEGMENT_ORDER[i]
		)

		var text_position: Vector2 = (
			DartboardGeometry.direction_from_angle(angle)
			* number_radius
		)

		var text_size: Vector2 = font.get_string_size(
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			number_font_size
		)

		text_position.x -= text_size.x / 2.0

		text_position.y += (
			font.get_ascent(number_font_size)
			- font.get_descent(number_font_size)
		) / 2.0

		draw_string(
			font,
			text_position,
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			number_font_size,
			number_colour
		)


# ---------------------------------------------------------------------------
# Scoring interface
# ---------------------------------------------------------------------------

## Reads the score at a board-local landing position.
func score_at(local_point: Vector2) -> Dictionary:
	return DartboardGeometry.score_at(local_point)
