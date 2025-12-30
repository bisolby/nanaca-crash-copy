extends CharacterBody2D

class_name Player

const GRAVITY = 980.0
const INITIAL_VELOCITY = Vector2(600, -400)
const AERIAL_BOOST_FORCE = 3000.0
const GROUND_DAMPING = 0.97
const AIR_DAMPING = 0.998
const BOUNCE_DAMPING = 0.5
const MIN_BOUNCE_VELOCITY = 50.0
const GAUGE_CHARGE_RATE = 50.0
const MIN_HEIGHT_ABOVE_GROUND = 150.0

var is_grounded = false
var has_shield = false
var aerial_crashes_remaining = 3
var total_distance = 0.0
var max_height = 0.0
var game_is_over = false
var frame_count = 0
var is_ascending: bool = false
var aerial_gauge: float = 0.0

@onready var sprite = $Sprite2D

func _ready():
	pass

func _physics_process(delta):
	frame_count += 1

	if frame_count <= 3:
		print("Frame %d - Velocity: %s, Pos: (%.1f, %.1f)" % [frame_count, velocity, global_position.x, global_position.y])

	is_ascending = velocity.y < 0

	if is_ascending and aerial_gauge < 100.0:
		aerial_gauge += GAUGE_CHARGE_RATE * delta
		aerial_gauge = min(aerial_gauge, 100.0)

	velocity.y += GRAVITY * delta

	if is_grounded:
		velocity.x *= GROUND_DAMPING
	else:
		velocity.x *= AIR_DAMPING

	var velocity_before_collision = velocity.y

	move_and_slide()

	var was_grounded = is_grounded
	is_grounded = is_on_floor()

	if is_grounded and not was_grounded and velocity_before_collision > MIN_BOUNCE_VELOCITY:
		velocity.y = -velocity_before_collision * BOUNCE_DAMPING
		print("Bounce! velocity_before: %.1f, velocity_after: %.1f" % [velocity_before_collision, velocity.y])
	elif is_grounded and velocity.y > 0:
		velocity.y = 0

	total_distance = max(total_distance, global_position.x)
	var current_height = GameWorld.GROUND_Y - global_position.y
	max_height = max(max_height, current_height)

	if is_grounded and abs(velocity.x) < 10 and total_distance > 50:
		call_deferred("game_over")

func is_on_screen() -> bool:
	var camera = get_viewport().get_camera_2d()
	if not camera:
		return false

	var viewport_rect = get_viewport_rect()
	var camera_center = camera.get_screen_center_position()
	var half_width = (viewport_rect.size.x / camera.zoom.x) / 2
	var half_height = (viewport_rect.size.y / camera.zoom.y) / 2

	var visible_left = camera_center.x - half_width
	var visible_right = camera_center.x + half_width
	var visible_top = camera_center.y - half_height
	var visible_bottom = camera_center.y + half_height

	return global_position.x >= visible_left and global_position.x <= visible_right and \
		   global_position.y >= visible_top and global_position.y <= visible_bottom

func can_descend() -> bool:
	if is_grounded:
		return false
	if not is_ascending:
		return false
	if aerial_gauge < 100.0:
		return false
	if global_position.y > GameWorld.GROUND_Y - MIN_HEIGHT_ABOVE_GROUND:
		return false
	if not is_on_screen():
		return false
	return true

func can_ascend() -> bool:
	if is_grounded:
		return false
	if is_ascending:
		return false
	if aerial_crashes_remaining <= 0:
		return false
	if global_position.y > GameWorld.GROUND_Y - MIN_HEIGHT_ABOVE_GROUND:
		return false
	if not is_on_screen():
		return false
	return true

func aerial_crash():
	if is_grounded:
		return

	if is_ascending:
		if aerial_gauge >= 100.0:
			if global_position.y > GameWorld.GROUND_Y - MIN_HEIGHT_ABOVE_GROUND:
				print("하강 불가: 너무 낮음 (y: %.1f, 필요: < %.1f)" % [global_position.y, GameWorld.GROUND_Y - MIN_HEIGHT_ABOVE_GROUND])
				return

			if not is_on_screen():
				print("하강 불가: 화면 밖")
				return

			_aerial_descend_async()
	else:
		if aerial_crashes_remaining <= 0:
			return

		if global_position.y > GameWorld.GROUND_Y - MIN_HEIGHT_ABOVE_GROUND:
			print("상승 불가: 너무 낮음 (y: %.1f, 필요: < %.1f)" % [global_position.y, GameWorld.GROUND_Y - MIN_HEIGHT_ABOVE_GROUND])
			return

		if not is_on_screen():
			print("상승 불가: 화면 밖")
			return

		_aerial_ascend_async()

func _aerial_descend_async():
	var game_world = get_tree().get_first_node_in_group("game_world")
	if game_world and game_world.has_method("play_aerial_action_event"):
		await game_world.play_aerial_action_event("descend", self)

	var current_speed = velocity.length()
	var force = AERIAL_BOOST_FORCE
	if current_speed > 3000:
		force = current_speed * 1.2

	var angle = deg_to_rad(45)
	velocity.x = cos(angle) * force
	velocity.y = sin(angle) * force
	aerial_gauge = 0.0
	print("하강 발동: 속도 %.1f -> force %.1f" % [current_speed, force])

func _aerial_ascend_async():
	aerial_crashes_remaining -= 1

	var game_world = get_tree().get_first_node_in_group("game_world")
	if game_world and game_world.has_method("play_aerial_action_event"):
		await game_world.play_aerial_action_event("ascend", self)

	var current_speed = velocity.length()
	var force = AERIAL_BOOST_FORCE
	if current_speed > 3000:
		force = current_speed * 1.2

	var angle = deg_to_rad(-45)
	velocity.x = cos(angle) * force
	velocity.y = sin(angle) * force

	print("Aerial (하강→상승): 속도 %.1f -> force %.1f, 남은 횟수 %d" % [current_speed, force, aerial_crashes_remaining])

func activate_shield():
	has_shield = true
	print("Shield 획득!")

func game_over():
	"""게임 오버 처리"""
	if game_is_over:
		return

	game_is_over = true
	velocity = Vector2.ZERO

	print("Game Over!")
	print("Distance: ", total_distance / 20.0, "m")
	print("Max Height: ", max_height / 20.0, "m")

	await get_tree().create_timer(2.0).timeout
	get_tree().reload_current_scene()
