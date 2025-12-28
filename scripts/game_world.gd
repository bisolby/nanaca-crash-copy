extends Node2D

class_name GameWorld

# World settings
const GROUND_Y = 580  # Near bottom of 600px screen
const CHARACTER_SPAWN_INTERVAL = 800.0  # pixels between characters
const VIEWPORT_OFFSET = 200.0
const GROUND_SEGMENT_WIDTH = 2000.0  # Width of each ground segment

# References
@onready var player = $Player
@onready var camera = $Camera2D
@onready var ground = $Ground
@onready var characters_container = $Characters
@onready var ui = $UI
@onready var launch_system = $LaunchSystem
@onready var launch_ui = $LaunchUI
@onready var parallax_layer = $ParallaxBackground/ParallaxLayer
@onready var background_container = $ParallaxBackground/ParallaxLayer/Background

# Action event references (with null safety)
var action_event_layer = null
var action_image = null

# Game state
var game_started = false
var is_action_event_playing = false

# Spawn tracking
var last_spawn_x = 0.0
var last_ground_x = -2000.0  # Track rightmost ground segment (start from left)
var ground_segments = []  # Track all ground segments
var background_sprites = []  # Track background sprites
var last_background_x = 3584.0  # Track rightmost background position (Sprite5)
var background_texture = null
var character_types = [
	Character.CharacterType.KICK,
	Character.CharacterType.PUNCH,
	Character.CharacterType.BLOCK,
	Character.CharacterType.STOP
]

# Probabilities for each character type
var character_probabilities = [0.4, 0.3, 0.2, 0.1]  # KICK, PUNCH, BLOCK, STOP

# Next characters queue
var next_characters_queue = []

# Character scenes
var character_scenes = [
	preload("res://scenes/character_kick.tscn"),
	preload("res://scenes/character_punch.tscn"),
	preload("res://scenes/character_block.tscn"),
	preload("res://scenes/character_stop.tscn")
]

func _ready():
	# Position player slightly above ground
	player.global_position = Vector2(100, GROUND_Y - 40)

	# Position launch system at player
	if launch_system:
		launch_system.global_position = player.global_position
		launch_system.launch_complete.connect(_on_launch_complete)

	# Don't start yet - wait for launch
	player.set_physics_process(false)

	# Collect existing background sprites and store texture
	if background_container:
		for i in range(1, 6):
			var sprite = background_container.get_node_or_null("Sprite" + str(i))
			if sprite:
				background_sprites.append(sprite)
				if not background_texture:
					background_texture = sprite.texture

	# Spawn initial ground segments (cover from -2000 to 10000)
	for i in range(7):
		spawn_ground_segment()

	# Initialize next characters queue
	for i in range(13):  # 10 initial + 3 preview
		next_characters_queue.append(_get_random_character_type())

	# Spawn initial characters
	for i in range(10):
		spawn_character()

	# Load action event nodes (with null safety)
	action_event_layer = get_node_or_null("ActionEvent")
	if action_event_layer:
		action_image = action_event_layer.get_node_or_null("ActionImage")

func _on_launch_complete(velocity: Vector2):
	"""Called when launch is complete"""
	game_started = true
	player.velocity = velocity
	player.set_physics_process(true)

	# Enable character collision after a brief delay
	await get_tree().create_timer(0.1).timeout
	print("Enabling character collisions...")
	for character in characters_container.get_children():
		var collision = character.get_node_or_null("CollisionShape2D")
		if collision:
			collision.disabled = false
			print("Enabled collision for character at X=", character.global_position.x)

	# Hide game UI during launch selection
	if ui:
		ui.visible = true

func _process(_delta):
	if not game_started:
		return

	# Skip camera update during action event
	if is_action_event_playing:
		return

	# Update camera to follow player horizontally
	camera.global_position.x = player.global_position.x + VIEWPORT_OFFSET

	# Dynamic camera zoom and Y position based on player height
	# 하단(지면)은 고정, 상단만 확장
	var player_height = GROUND_Y - player.global_position.y
	var target_zoom = 1.0
	var target_camera_y = 300.0

	# Height thresholds
	const LOW_HEIGHT = 100.0  # 지면 근처
	const HIGH_HEIGHT = 400.0  # 높은 고도
	const MIN_ZOOM = 0.5  # 가장 줌 아웃 (더 넓게)
	const MAX_ZOOM = 1.0  # 기본 줌
	const VIEWPORT_HEIGHT = 600.0

	if player_height < LOW_HEIGHT:
		# 지면 근처: 기본 줌
		target_zoom = MAX_ZOOM
	elif player_height > HIGH_HEIGHT:
		# 높은 고도: 최대 줌 아웃
		target_zoom = MIN_ZOOM
	else:
		# 중간 고도: 선형 보간
		var t = (player_height - LOW_HEIGHT) / (HIGH_HEIGHT - LOW_HEIGHT)
		target_zoom = lerp(MAX_ZOOM, MIN_ZOOM, t)

	# 지면을 화면 하단에서 20px 위에 고정
	# 화면 하단 = camera.y + (VIEWPORT_HEIGHT / zoom) / 2
	# 580 = camera.y + (600 / zoom) / 2 - 20
	target_camera_y = GROUND_Y - (VIEWPORT_HEIGHT / target_zoom) / 2 + 20

	# 부드럽게 줌 및 카메라 이동
	camera.zoom = camera.zoom.lerp(Vector2(target_zoom, target_zoom), 0.05)
	camera.global_position.y = lerp(camera.global_position.y, target_camera_y, 0.05)

	# Spawn new characters as player progresses
	if player.global_position.x > last_spawn_x - 1000:
		spawn_character()

	# Spawn new ground segments as player progresses
	if player.global_position.x > last_ground_x - 3000:
		spawn_ground_segment()

	# Spawn new background sprites as player progresses (considering parallax 0.5x)
	# Spawn when player reaches 3 screens before the last background
	if player.global_position.x * 0.5 > last_background_x - 3072:
		spawn_background_sprite()

	# Remove characters that are too far behind
	cleanup_characters()

	# Remove ground segments that are too far behind
	cleanup_ground()

	# Remove background sprites that are too far behind
	cleanup_background()

func _input(event):
	if not game_started:
		return

	# Wait a bit before allowing aerial crash (avoid launch click triggering it)
	if event is InputEventMouseButton and event.pressed:
		if player.frame_count > 5:  # Only after 5 frames
			player.aerial_crash()

func _get_random_character_type() -> int:
	"""Get a random character type based on probabilities"""
	var rand = randf()
	var cumulative = 0.0
	var selected_index = 0

	for i in range(character_probabilities.size()):
		cumulative += character_probabilities[i]
		if rand <= cumulative:
			selected_index = i
			break

	return selected_index

func get_next_characters() -> Array:
	"""Get the next 3 characters ahead of player"""
	var result = []

	if not player:
		return result

	# Get all characters ahead of player
	var upcoming_characters = []
	for character in characters_container.get_children():
		if character.global_position.x > player.global_position.x:
			upcoming_characters.append(character)

	# Sort by distance (closest first)
	upcoming_characters.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)

	# Return first 3
	for i in range(min(3, upcoming_characters.size())):
		result.append(upcoming_characters[i].character_type)

	return result

func spawn_character():
	"""Spawn a new character ahead of the player"""
	# Get character type from queue
	if next_characters_queue.is_empty():
		next_characters_queue.append(_get_random_character_type())

	var selected_index = next_characters_queue.pop_front()

	# Add new character to end of queue
	next_characters_queue.append(_get_random_character_type())

	# Instantiate the appropriate character scene
	var character = character_scenes[selected_index].instantiate()

	# Position character ahead of starting position
	last_spawn_x = max(last_spawn_x, 300) + CHARACTER_SPAWN_INTERVAL
	character.global_position = Vector2(last_spawn_x, GROUND_Y - 65)
	character.spawn_distance = last_spawn_x

	characters_container.add_child(character)

	# Disable collision until game starts (will be enabled after launch)
	if not game_started:
		var collision = character.get_node_or_null("CollisionShape2D")
		if collision:
			collision.disabled = true
			print("Disabled collision for character at X=", last_spawn_x)

func cleanup_characters():
	"""Remove characters that are far behind the player"""
	for character in characters_container.get_children():
		if character.global_position.x < player.global_position.x - 500:
			character.queue_free()

func spawn_ground_segment():
	"""Spawn a new ground segment ahead"""
	# Create static body for ground
	var ground_segment = StaticBody2D.new()
	ground_segment.position = Vector2(last_ground_x + GROUND_SEGMENT_WIDTH / 2, GROUND_Y)

	# Create collision shape
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(GROUND_SEGMENT_WIDTH, 100)
	collision.shape = shape
	ground_segment.add_child(collision)

	# Create visual (optional, for debugging)
	var visual = ColorRect.new()
	visual.offset_left = -GROUND_SEGMENT_WIDTH / 2
	visual.offset_top = -10
	visual.offset_right = GROUND_SEGMENT_WIDTH / 2
	visual.offset_bottom = 50
	visual.color = Color(0.4, 0.3, 0.2, 1)
	ground_segment.add_child(visual)

	# Add to scene
	add_child(ground_segment)
	ground_segments.append(ground_segment)

	# Update tracking
	last_ground_x += GROUND_SEGMENT_WIDTH

func cleanup_ground():
	"""Remove ground segments that are far behind the player"""
	for segment in ground_segments:
		if segment.position.x < player.global_position.x - 2000:
			ground_segments.erase(segment)
			segment.queue_free()

func spawn_background_sprite():
	"""Spawn a new background sprite ahead"""
	if not background_container or not background_texture:
		return

	# Calculate next background position
	last_background_x += 1024

	var sprite = Sprite2D.new()
	sprite.texture = background_texture

	# 배경을 최대 줌 아웃(0.5) 기준으로 크게 생성
	var bg_scale_x = 1.34
	var bg_scale_y = 4.0  # 줌 0.5 기준으로 충분히 크게
	var bg_y = 0  # 카메라 중심 기준

	sprite.position = Vector2(last_background_x, bg_y)
	sprite.scale = Vector2(bg_scale_x, bg_scale_y)

	background_container.add_child(sprite)
	background_sprites.append(sprite)

func cleanup_background():
	"""Remove background sprites that are far behind the player"""
	for sprite in background_sprites:
		# Account for parallax effect (motion_scale = 0.5)
		if sprite.position.x < player.global_position.x * 0.5 - 1024:
			background_sprites.erase(sprite)
			sprite.queue_free()

func play_action_event(character_type: int, character_position: Vector2):
	"""Play action event cutscene for KICK or PUNCH"""
	# Safety checks
	if not action_event_layer or not action_image:
		return

	if is_action_event_playing:
		return

	# Only for KICK and PUNCH
	if character_type != Character.CharacterType.KICK and character_type != Character.CharacterType.PUNCH:
		return

	is_action_event_playing = true

	# Load action textures
	var action_textures = {
		Character.CharacterType.KICK: preload("res://assets/sprites/move-kick.png"),
		Character.CharacterType.PUNCH: preload("res://assets/sprites/move-punch.png")
	}

	# Set action image
	action_image.texture = action_textures[character_type]

	# Position action image at character location (world to screen coordinates)
	var viewport_size = get_viewport().get_visible_rect().size

	# Calculate offset from camera center in world space
	var camera_center = camera.get_screen_center_position()
	var world_offset = character_position - camera_center

	# Apply camera zoom to offset
	var screen_offset = world_offset * camera.zoom

	# Set ActionImage offset (it's anchored to center, so we adjust offset)
	action_image.offset_left = -200.0 + screen_offset.x
	action_image.offset_right = 200.0 + screen_offset.x
	action_image.offset_top = -150.0 + screen_offset.y
	action_image.offset_bottom = 150.0 + screen_offset.y

	# Show action event layer
	action_event_layer.visible = true

	# Pause game (but keep processing for this script)
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Pause player physics
	if player:
		player.set_physics_process(false)

	# Store original zoom and camera position
	var original_zoom = camera.zoom
	var original_camera_pos = camera.global_position

	# Zoom in animation
	var zoom_tween = create_tween()
	zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	zoom_tween.tween_property(camera, "zoom", Vector2(1.5, 1.5), 0.2)

	# Wait 0.8 seconds
	await get_tree().create_timer(0.8, true, false, true).timeout

	# Zoom out animation
	var zoom_out_tween = create_tween()
	zoom_out_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	zoom_out_tween.tween_property(camera, "zoom", original_zoom, 0.2)

	await zoom_out_tween.finished

	# Restore camera position
	camera.global_position = original_camera_pos

	# Hide action event layer
	action_event_layer.visible = false

	# Resume player physics
	if player:
		player.set_physics_process(true)

	# Resume game
	get_tree().paused = false
	process_mode = Node.PROCESS_MODE_INHERIT

	is_action_event_playing = false
