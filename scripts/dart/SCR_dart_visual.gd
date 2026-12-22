
extends Node2D


# ---------------------------------------------------------------------------
# Appearance
# ---------------------------------------------------------------------------

@export var flight_colour: Color = Color("#BD4144")
@export var barrel_colour: Color = Color("#BFBFC3")
@export var shaft_colour: Color = Color("#88888C")
@export var tip_colour: Color = Color("#EEEEEE")
@export var outline_colour: Color = Color("#18181A")


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:

	# The dart tip is always at Vector2.ZERO.

	# Shaft
	draw_line(
		Vector2(10, -10),
		Vector2(24, -24),
		outline_colour,
		2.5,
		true
	)

	draw_line(
		Vector2(10, -10),
		Vector2(24, -24),
		shaft_colour,
		1.5,
		true
	)

	# Flight
	var flight_points := PackedVector2Array([
		Vector2(18, -18),
		Vector2(16, -29),
		Vector2(28, -28),
		Vector2(29, -16)
	])

	draw_colored_polygon(
		flight_points,
		flight_colour
	)

	draw_line(
		Vector2(18, -18),
		Vector2(28, -28),
		flight_colour.lightened(0.3),
		1.0,
		true
	)

	# Barrel outline
	draw_line(
		Vector2(4, -4),
		Vector2(13, -13),
		outline_colour,
		5.0,
		true
	)

	# Barrel
	draw_line(
		Vector2(4, -4),
		Vector2(13, -13),
		barrel_colour,
		3.5,
		true
	)

	# Barrel grip
	for i in range(6, 13, 2):

		var offset: float = float(i)

		draw_line(
			Vector2(offset - 1, -offset - 1),
			Vector2(offset + 1, -offset + 1),
			barrel_colour.darkened(0.4),
			0.8,
			true
		)

	# Tip
	draw_line(
		Vector2.ZERO,
		Vector2(4, -4),
		tip_colour,
		1.3,
		true
	)
