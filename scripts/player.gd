extends CharacterBody2D

class_name Player

# Player physics constants
const GRAVITY = 980.0
const INITIAL_VELOCITY = Vector2(600, -400)
const AERIAL_BOOST_FORCE = 500.0
const GROUND_DAMPING = 0.97
const AIR_DAMPING = 0.998

# Player state
var is_grounded = false
var is_blocked = false
var aerial_crashes_remaining = 3
var total_distance = 0.0
var max_height = 0.0
var game_is_over = false

# Reference to sprite
@onready var sprite = $Sprite2D

func _ready():
	# Start with initial kick
	pass

func _physics_process(delta):
	# Apply gravity
	velocity.y += GRAVITY * delta

	# Apply damping
	if is_grounded:
		velocity.x *= GROUND_DAMPING
	else:
		velocity.x *= AIR_DAMPING
		velocity.y *= AIR_DAMPING

	# Update position
	move_and_slide()

	# Check if grounded
	is_grounded = is_on_floor()

	# Reset y velocity if on ground
	if is_grounded and velocity.y > 0:
		velocity.y = 0

	# Update stats
	total_distance = max(total_distance, global_position.x)
	# Height is measured from ground (400)
	var current_height = 400 - global_position.y
	max_height = max(max_height, current_height)

	# Game over if too slow and on ground (but only after moving a bit)
	if is_grounded and abs(velocity.x) < 10 and total_distance > 50:
		call_deferred("game_over")

func aerial_crash():
	"""Aerial crash mechanic - reverse vertical direction and boost"""
	if aerial_crashes_remaining <= 0:
		return

	aerial_crashes_remaining -= 1

	# Reverse vertical direction and add boost
	if velocity.y > 0:  # Falling down
		velocity.y = -AERIAL_BOOST_FORCE
		velocity.x += 150
	else:  # Going up
		velocity.y = AERIAL_BOOST_FORCE
		velocity.x += 150

func hit_by_character(character_type: String, force: Vector2):
	"""Called when hit by a character"""
	if is_blocked:
		is_blocked = false
		return

	if character_type == "block":
		is_blocked = true
		velocity = Vector2.ZERO
	else:
		velocity = force

func game_over():
	"""Handle game over"""
	if game_is_over:
		return

	game_is_over = true
	velocity = Vector2.ZERO

	print("Game Over!")
	print("Distance: ", total_distance / 20.0, "m")
	print("Max Height: ", max_height / 20.0, "m")

	# Wait a bit then allow restart
	await get_tree().create_timer(2.0).timeout
	get_tree().reload_current_scene()
