extends Node2D

class_name GameWorld

# World settings
const GROUND_Y = 400
const CHARACTER_SPAWN_INTERVAL = 300.0  # pixels between characters
const VIEWPORT_OFFSET = 200.0

# References
@onready var player = $Player
@onready var camera = $Camera2D
@onready var ground = $Ground
@onready var characters_container = $Characters
@onready var ui = $UI

# Spawn tracking
var last_spawn_x = 0.0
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
	# Position player
	player.global_position = Vector2(100, GROUND_Y - 40)

	# Initial kick
	player.velocity = player.INITIAL_VELOCITY

	# Spawn initial characters
	for i in range(10):
		spawn_character()

func _process(_delta):
	# Update camera to follow player
	camera.global_position.x = player.global_position.x + VIEWPORT_OFFSET
	camera.global_position.y = lerp(camera.global_position.y, player.global_position.y, 0.1)

	# Spawn new characters as player progresses
	if player.global_position.x > last_spawn_x - 1000:
		spawn_character()

	# Remove characters that are too far behind
	cleanup_characters()

func _input(event):
	if event is InputEventMouseButton and event.pressed:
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

	# Position character
	last_spawn_x += CHARACTER_SPAWN_INTERVAL
	character.global_position = Vector2(last_spawn_x, GROUND_Y - 65)
	character.spawn_distance = last_spawn_x

	characters_container.add_child(character)

func cleanup_characters():
	"""Remove characters that are far behind the player"""
	for character in characters_container.get_children():
		if character.global_position.x < player.global_position.x - 500:
			character.queue_free()
