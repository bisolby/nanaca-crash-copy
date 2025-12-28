extends CharacterBody2D

class_name Player

# Player physics constants
const GRAVITY = 980.0
const INITIAL_VELOCITY = Vector2(600, -400)
const AERIAL_BOOST_FORCE = 500.0
const GROUND_DAMPING = 0.97
const AIR_DAMPING = 0.998
const BOUNCE_DAMPING = 0.5  # 반발 계수 (0=안튕김, 1=완전탄성)
const MIN_BOUNCE_VELOCITY = 50.0  # 최소 튕김 속도

# Player state
var is_grounded = false
var is_blocked = false
var aerial_crashes_remaining = 3
var total_distance = 0.0
var max_height = 0.0
var game_is_over = false
var frame_count = 0

# Aerial Crash state
var is_ascending: bool = false  # 상승 중인지 하강 중인지
var aerial_gauge: float = 0.0  # 게이지 (0.0 ~ 100.0)

# Reference to sprite
@onready var sprite = $Sprite2D

func _ready():
	# Start with initial kick
	pass

func _physics_process(delta):
	frame_count += 1

	# Debug: print first 3 frames
	if frame_count <= 3:
		print("Frame %d - Velocity: %s, Pos: (%.1f, %.1f)" % [frame_count, velocity, global_position.x, global_position.y])

	# Update ascending/descending state
	is_ascending = velocity.y < 0

	# Check aerial gauge - if 100%, force descend
	if is_ascending and aerial_gauge >= 100.0:
		velocity.y = abs(velocity.y)  # 하강으로 강제 전환
		aerial_gauge = 0.0  # 게이지 리셋
		print("게이지 100% 도달! 자동 하강 전환")

	# Apply gravity
	velocity.y += GRAVITY * delta

	# Apply damping
	if is_grounded:
		velocity.x *= GROUND_DAMPING
	else:
		velocity.x *= AIR_DAMPING
		# No Y damping - let gravity handle vertical motion

	# Save velocity before move_and_slide (for bounce detection)
	var velocity_before_collision = velocity.y

	# Update position
	move_and_slide()

	# Check if grounded
	var was_grounded = is_grounded
	is_grounded = is_on_floor()

	# Bounce on ground (check velocity BEFORE collision)
	if is_grounded and not was_grounded and velocity_before_collision > MIN_BOUNCE_VELOCITY:
		velocity.y = -velocity_before_collision * BOUNCE_DAMPING  # 튕김
		print("Bounce! velocity_before: %.1f, velocity_after: %.1f" % [velocity_before_collision, velocity.y])
	elif is_grounded and velocity.y > 0:
		velocity.y = 0

	# Update stats
	total_distance = max(total_distance, global_position.x)
	# Height is measured from ground (580)
	var current_height = 580 - global_position.y
	max_height = max(max_height, current_height)

	# Game over if too slow and on ground (but only after moving a bit)
	if is_grounded and abs(velocity.x) < 10 and total_distance > 50:
		call_deferred("game_over")

func aerial_crash():
	"""Aerial crash mechanic - 원작 기획에 따른 상승/하강 전환"""
	# 지면에 있으면 발동 불가
	if is_grounded:
		return

	if is_ascending:
		# 상승 중: 게이지만 충전 (하강 전환은 100% 도달 시 자동)
		aerial_gauge += 33.3
		aerial_gauge = min(aerial_gauge, 100.0)

		print("Aerial (상승 중 게이지 충전): 게이지 %.1f%%" % aerial_gauge)
	else:
		# 하강 중: 상승으로 전환 (3회 제한)
		if aerial_crashes_remaining <= 0:
			return

		aerial_crashes_remaining -= 1

		# 상승으로 전환 + 부스트
		var current_speed = velocity.length()
		velocity.y = -AERIAL_BOOST_FORCE
		velocity.x += 150

		print("Aerial (하강→상승): 남은 횟수 %d" % aerial_crashes_remaining)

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
