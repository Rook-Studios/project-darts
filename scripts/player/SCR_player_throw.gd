
class_name PlayerThrow
extends Node2D


signal dart_thrown(landing_point: Vector2)


# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

@export_category("Aim Sway")

## Maximum horizontal displacement from the cursor.
@export_range(0.0, 100.0, 0.1)
var sway_width: float = 16.0

## Maximum vertical displacement from the cursor.
@export_range(0.0, 100.0, 0.1)
var sway_height: float = 8.0

## Complete figure-eight cycles per second.
@export_range(0.0, 5.0, 0.01)
var sway_frequency: float = 0.5


@export_category("Accuracy Circle")

## Radius of the circle before locking aim.
@export_range(0.5, 100.0, 0.1)
var max_radius: float = 30.0

## Smallest possible radius during locked aim.
@export_range(0.0, 100.0, 0.1)
var min_radius: float = 1.0

## Time taken to shrink from maximum to minimum.
@export_range(0.05, 5.0, 0.05)
var shrink_duration: float = 1.0

## Time taken to grow from minimum to maximum.
@export_range(0.05, 5.0, 0.05)
var grow_duration: float = 0.5

## Higher values produce a shorter optimal throwing window.
@export_range(1.0, 10.0, 0.1)
var easing_exponent: float = 3.0


@export_category("Reticle Appearance")

@export var free_aim_colour: Color = Color("#53B98A")
@export var locked_aim_colour: Color = Color("#F4CE59")

@export var reticle_line_width: float = 1.0
@export var reticle_centre_radius: float = 1.0

@export_range(0.0, 1.0, 0.01)
var reticle_fill_opacity: float = 0.08





# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

enum AimState {
	FREE_AIM,
	LOCKED_AIM
}

var _aim_state: AimState = AimState.FREE_AIM

var _aim_centre: Vector2 = Vector2.ZERO
var _current_radius: float = 0.0

var _sway_phase: float = 0.0
var _pulse_elapsed: float = 0.0

var _throw_enabled: bool = true

var _rng := RandomNumberGenerator.new()


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	_rng.randomize()
	_update_free_aim(0.0)
	queue_redraw()



func _process(delta: float) -> void:

	if not _throw_enabled:
		return

	match _aim_state:
		AimState.FREE_AIM:
			_update_free_aim(delta)

		AimState.LOCKED_AIM:
			_update_locked_aim(delta)

	queue_redraw()



# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:

	if not _throw_enabled:
		return

	if not event.is_action_pressed("throw_dart"):
		return

	match _aim_state:
		AimState.FREE_AIM:
			_lock_aim()

		AimState.LOCKED_AIM:
			_throw_dart()

	get_viewport().set_input_as_handled()



# ---------------------------------------------------------------------------
# Free aiming
# ---------------------------------------------------------------------------

func _update_free_aim(delta: float) -> void:

	# Advance the figure-eight oscillation.
	_sway_phase = fposmod(
		_sway_phase + delta * sway_frequency * TAU,
		TAU
	)

	# Horizontal figure-eight movement.
	var sway_offset := Vector2(
		sin(_sway_phase) * sway_width,
		sin(_sway_phase * 2.0) * sway_height
	)

	_aim_centre = get_local_mouse_position() + sway_offset

	_current_radius = maxf(max_radius, 0.5)


# ---------------------------------------------------------------------------
# Locked aiming
# ---------------------------------------------------------------------------

func _lock_aim() -> void:

	_aim_state = AimState.LOCKED_AIM

	# Preserve the currently displayed aim centre.
	# Only the radius will change from this point onwards.
	_pulse_elapsed = 0.0
	_current_radius = maxf(max_radius, 0.5)

	queue_redraw()


func _update_locked_aim(delta: float) -> void:

	# Prevent invalid durations if modified during gameplay.
	var shrink_time: float = maxf(shrink_duration, 0.01)
	var grow_time: float = maxf(grow_duration, 0.01)

	var cycle_duration: float = shrink_time + grow_time

	# Repeat the shrink/grow cycle indefinitely.
	_pulse_elapsed = fposmod(
		_pulse_elapsed + delta,
		cycle_duration
	)

	var progress: float

	if _pulse_elapsed < shrink_time:

		# Shrinking: progress moves from 0 to 1.
		progress = _pulse_elapsed / shrink_time

	else:

		# Growing: progress moves from 1 to 0.
		progress = 1.0 - (
			(_pulse_elapsed - shrink_time) / grow_time
		)

	# Cosine easing creates smooth direction changes.
	var eased_progress: float = (
		1.0 - cos(progress * PI)
	) / 2.0

	# Bias the circle towards larger sizes.
	eased_progress = pow(
		eased_progress,
		maxf(easing_exponent, 1.0)
	)

	var largest_radius: float = maxf(max_radius, 0.5)

	var smallest_radius: float = clampf(
		min_radius,
		0.0,
		largest_radius
	)

	_current_radius = lerpf(
		largest_radius,
		smallest_radius,
		eased_progress
	)


# ---------------------------------------------------------------------------
# Throwing
# ---------------------------------------------------------------------------

func _throw_dart() -> void:

	var landing_point: Vector2 = (
		_aim_centre
		+ _random_point_in_circle(_current_radius)
	)

	# Disable further throws until the controlling
	# system explicitly enables them again.
	set_throw_enabled(false)

	# Notify other systems where the dart will land.
	dart_thrown.emit(landing_point)



## Returns a uniformly distributed point within a circle.
func _random_point_in_circle(radius: float) -> Vector2:

	var angle: float = _rng.randf_range(0.0, TAU)

	var distance: float = sqrt(_rng.randf()) * radius

	return Vector2.from_angle(angle) * distance


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:

	if not _throw_enabled:
		return

	# Choose a colour based on the current aiming state.
	var reticle_colour: Color = free_aim_colour

	if _aim_state == AimState.LOCKED_AIM:
		reticle_colour = locked_aim_colour

	var fill_colour: Color = reticle_colour
	fill_colour.a = reticle_fill_opacity

	# Accuracy region.
	if _current_radius > 0.0:

		draw_circle(
			_aim_centre,
			_current_radius,
			fill_colour
		)

		draw_arc(
			_aim_centre,
			_current_radius,
			0.0,
			TAU,
			64,
			reticle_colour,
			reticle_line_width,
			true
		)

	# Centre point.
	draw_circle(
		_aim_centre,
		reticle_centre_radius,
		reticle_colour
	)

# ---------------------------------------------------------------------------
# Throw permissions
# ---------------------------------------------------------------------------

## Enables or disables player aiming and throwing.
func set_throw_enabled(enabled: bool) -> void:

	_throw_enabled = enabled

	# Always return to free aim when changing permissions.
	_aim_state = AimState.FREE_AIM
	_pulse_elapsed = 0.0

	# Hide the reticle whenever throwing is unavailable.
	visible = enabled

	if enabled:
		_update_free_aim(0.0)

	queue_redraw()
