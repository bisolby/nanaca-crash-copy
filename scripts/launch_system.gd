extends Node2D

class_name LaunchSystem

# Launch settings
const MIN_ANGLE = 10.0  # degrees (shallow angle)
const MAX_ANGLE = 80.0  # degrees (steep angle)
const MIN_POWER = 100.0
const MAX_POWER = 3000.0
const ANGLE_SPEED = 60.0  # degrees per second
const POWER_SPEED = 2000.0  # units per second (similar oscillation speed)

# State
enum LaunchState { ADJUSTING_ANGLE, ADJUSTING_POWER, LAUNCHED }
var current_state = LaunchState.ADJUSTING_ANGLE

var current_angle = 45.0  # Start at 45 degrees
var current_power = 100.0  # Start at minimum
var angle_direction = 1  # 1 or -1
var power_direction = 1

signal launch_complete(velocity: Vector2)

# Visual references
@onready var angle_indicator = $AngleIndicator
@onready var power_bar = $PowerBar

func _ready():
	current_state = LaunchState.ADJUSTING_ANGLE

	# Hide power bar during angle adjustment
	if power_bar:
		power_bar.visible = false

func _process(delta):
	match current_state:
		LaunchState.ADJUSTING_ANGLE:
			_update_angle(delta)
		LaunchState.ADJUSTING_POWER:
			_update_power(delta)

func _update_angle(delta):
	# Oscillate angle
	current_angle += ANGLE_SPEED * angle_direction * delta

	# Reverse direction at bounds
	if current_angle >= MAX_ANGLE:
		current_angle = MAX_ANGLE
		angle_direction = -1
	elif current_angle <= MIN_ANGLE:
		current_angle = MIN_ANGLE
		angle_direction = 1

	# Update visual (rotate to show upward angle)
	if angle_indicator:
		angle_indicator.rotation_degrees = -current_angle  # Negate for visual display

func _update_power(delta):
	# Oscillate power
	current_power += POWER_SPEED * power_direction * delta

	# Reverse direction at bounds
	if current_power >= MAX_POWER:
		current_power = MAX_POWER
		power_direction = -1
	elif current_power <= MIN_POWER:
		current_power = MIN_POWER
		power_direction = 1

	# Update visual
	if power_bar:
		var power_ratio = (current_power - MIN_POWER) / (MAX_POWER - MIN_POWER)
		power_bar.scale.x = power_ratio

func _input(event):
	if event is InputEventMouseButton and event.pressed:
		_handle_click()

func _handle_click():
	match current_state:
		LaunchState.ADJUSTING_ANGLE:
			# Lock angle, move to power selection
			current_state = LaunchState.ADJUSTING_POWER
			# Show power bar
			if power_bar:
				power_bar.visible = true

		LaunchState.ADJUSTING_POWER:
			# Lock power and launch
			_launch()

func _launch():
	current_state = LaunchState.LAUNCHED

	# Calculate velocity from angle and power
	# Use negative sin for upward launch (Godot Y+ is down)
	var angle_rad = deg_to_rad(current_angle)
	var velocity = Vector2(
		cos(angle_rad) * current_power,
		-sin(angle_rad) * current_power  # Negative for upward trajectory
	)

	print("Launch! Angle: %.1f°, Power: %.0f" % [current_angle, current_power])
	print("Velocity: ", velocity)

	launch_complete.emit(velocity)

	# Hide launch UI
	visible = false

func reset():
	"""Reset for new game"""
	current_state = LaunchState.ADJUSTING_ANGLE
	current_angle = 45.0
	current_power = 100.0
	angle_direction = 1
	power_direction = 1
	visible = true
