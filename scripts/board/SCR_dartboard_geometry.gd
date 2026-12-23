
class_name DartboardGeometry
extends RefCounted


# ---------------------------------------------------------------------------
# Board dimensions
# ---------------------------------------------------------------------------

const BULL_RADIUS: float = 6.35
const OUTER_BULL_RADIUS: float = 13.9

const TREBLE_INNER_RADIUS: float = 99.0
const TREBLE_OUTER_RADIUS: float = 107.0

const DOUBLE_INNER_RADIUS: float = 162.0
const DOUBLE_OUTER_RADIUS: float = 170.0

const SEGMENT_ANGLE: float = 18.0

const SEGMENT_ORDER: Array[int] = [
	20, 1, 18, 4, 13,
	6, 10, 15, 2, 17,
	3, 19, 7, 16, 8,
	11, 14, 9, 12, 5
]


# ---------------------------------------------------------------------------
# Geometry helpers
# ---------------------------------------------------------------------------

## Returns a direction clockwise from the top of the board.
static func direction_from_angle(angle_deg: float) -> Vector2:
	return Vector2.UP.rotated(deg_to_rad(angle_deg))


## Returns the numbered segment at a board-local coordinate.
static func get_segment(point: Vector2) -> int:
	var angle_deg: float = fposmod(
		rad_to_deg(atan2(point.x, -point.y)),
		360.0
	)

	var index: int = floori(
		(angle_deg + SEGMENT_ANGLE / 2.0) / SEGMENT_ANGLE
	) % SEGMENT_ORDER.size()

	return SEGMENT_ORDER[index]


# ---------------------------------------------------------------------------
# Scoring
# ---------------------------------------------------------------------------

## Converts a board-local landing position into a scoring result.
static func score_at(point: Vector2) -> Dictionary:
	var distance: float = point.length()

	# Miss
	if distance > DOUBLE_OUTER_RADIUS:
		return _make_result(0, 0)

	# Bullseye
	if distance <= BULL_RADIUS:
		return _make_result(25, 2)

	# Outer bull
	if distance <= OUTER_BULL_RADIUS:
		return _make_result(25, 1)

	var segment: int = get_segment(point)

	# Double
	if distance >= DOUBLE_INNER_RADIUS:
		return _make_result(segment, 2)

	# Treble
	if distance >= TREBLE_INNER_RADIUS \
	and distance <= TREBLE_OUTER_RADIUS:
		return _make_result(segment, 3)

	# Single
	return _make_result(segment, 1)


## Constructs a consistent scoring result.
static func _make_result(
	segment: int,
	multiplier: int
) -> Dictionary:

	var label: String = ""

	if segment == 0:
		label = "MISS"

	elif segment == 25:
		if multiplier == 2:
			label = "BULL"
		else:
			label = "25"

	else:
		match multiplier:
			1:
				label = "S%d" % segment
			2:
				label = "D%d" % segment
			3:
				label = "T%d" % segment

	return {
		"segment": segment,
		"multiplier": multiplier,
		"score": segment * multiplier,
		"is_double": multiplier == 2,
		"label": label
	}


# ---------------------------------------------------------------------------
# Target coordinates
# ---------------------------------------------------------------------------

## Returns an ideal board-local aiming point for a segment and multiplier.
static func get_target_point(
	segment: int,
	multiplier: int
) -> Vector2:

	assert(multiplier >= 1 and multiplier <= 3)

	# Bull regions are handled separately.
	if segment == 25:

		assert(multiplier != 3)

		if multiplier == 2:
			return Vector2.ZERO

		return Vector2.UP * (
			(BULL_RADIUS + OUTER_BULL_RADIUS) / 2.0
		)

	# Find the angular position of the numbered segment.
	var index: int = SEGMENT_ORDER.find(segment)

	assert(index >= 0)

	var angle: float = index * SEGMENT_ANGLE
	var radius: float

	# Select the midpoint of the appropriate scoring band.
	match multiplier:

		2:
			radius = (
				DOUBLE_INNER_RADIUS + DOUBLE_OUTER_RADIUS
			) / 2.0

		3:
			radius = (
				TREBLE_INNER_RADIUS + TREBLE_OUTER_RADIUS
			) / 2.0

		_:
			radius = (
				TREBLE_OUTER_RADIUS + DOUBLE_INNER_RADIUS
			) / 2.0

	return direction_from_angle(angle) * radius
