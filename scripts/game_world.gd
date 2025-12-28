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

# Game state
var game_started = false

# Spawn tracking
var last_spawn_x = 0.0
var last_ground_x = -2000.0  # Track rightmost ground segment (start from left)
var ground_segments = []  # Track all ground segments
var character_types = [
	Character.CharacterType.KICK,
	Character.CharacterType.PUNCH,
	Character.CharacterType.BLOCK,
	Character.CharacterType.STOP
]

# Probabilities for each character type
var character_probabilities = [0.4, 0.3, 0.2, 0.1]  # KICK, PUNCH, BLOCK, STOP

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

	# Spawn initial ground segments (cover from -2000 to 10000)
	for i in range(7):
		spawn_ground_segment()

	# Spawn initial characters
	for i in range(10):
		spawn_character()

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

	# Update camera to follow player horizontally, keep ground at bottom
	camera.global_position.x = player.global_position.x + VIEWPORT_OFFSET
	# Fix Y at 300 so ground (580) stays at screen bottom (600px screen height)

	# Spawn new characters as player progresses
	if player.global_position.x > last_spawn_x - 1000:
		spawn_character()

	# Spawn new ground segments as player progresses
	if player.global_position.x > last_ground_x - 3000:
		spawn_ground_segment()

	# Remove characters that are too far behind
	cleanup_characters()

	# Remove ground segments that are too far behind
	cleanup_ground()

func _input(event):
	if not game_started:
		return

	# Wait a bit before allowing aerial crash (avoid launch click triggering it)
	if event is InputEventMouseButton and event.pressed:
		if player.frame_count > 5:  # Only after 5 frames
			player.aerial_crash()

func spawn_character():
	"""Spawn a new character ahead of the player"""
	# Random character type based on probabilities
	var rand = randf()
	var cumulative = 0.0
	var selected_index = 0

	for i in range(character_probabilities.size()):
		cumulative += character_probabilities[i]
		if rand <= cumulative:
			selected_index = i
			break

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
