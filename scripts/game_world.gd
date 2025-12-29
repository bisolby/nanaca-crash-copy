extends Node2D

class_name GameWorld

const GROUND_Y = 580
const CHARACTER_SPAWN_INTERVAL = 800.0
const VIEWPORT_OFFSET = 200.0
const GROUND_SEGMENT_WIDTH = 2000.0

@onready var player = $Player
@onready var camera = $Camera2D
@onready var ground = $Ground
@onready var characters_container = $Characters
@onready var ui = $UI
@onready var launch_system = $LaunchSystem
@onready var launch_ui = $LaunchUI
@onready var parallax_layer = $ParallaxBackground/ParallaxLayer
@onready var background_container = $ParallaxBackground/ParallaxLayer/Background

var game_started = false
var is_action_event_playing = false

var last_spawn_x = 0.0
var last_ground_x = -2000.0
var ground_segments = []
var background_sprites = []
var last_background_x = 3584.0
var background_texture = null
var character_types = [
	Character.CharacterType.KICK,
	Character.CharacterType.PUNCH,
	Character.CharacterType.BLOCK,
	Character.CharacterType.STOP,
	Character.CharacterType.UP,
	Character.CharacterType.DOWN
]

var character_probabilities = [0.3, 0.25, 0.15, 0.05, 0.15, 0.1]

var next_characters_queue = []

var character_scenes = [
	preload("res://scenes/character_kick.tscn"),
	preload("res://scenes/character_punch.tscn"),
	preload("res://scenes/character_block.tscn"),
	preload("res://scenes/character_stop.tscn"),
	preload("res://scenes/character_up.tscn"),
	preload("res://scenes/character_down.tscn")
]

func _ready():
	add_to_group("game_world")

	player.global_position = Vector2(100, GROUND_Y)

	if launch_system:
		launch_system.global_position = player.global_position
		launch_system.launch_complete.connect(_on_launch_complete)

	player.set_physics_process(false)

	var viewport_height = get_viewport().get_visible_rect().size.y
	camera.global_position = Vector2(player.global_position.x + VIEWPORT_OFFSET, GROUND_Y - (viewport_height / 1.5) / 2.0)
	camera.zoom = Vector2(1.5, 1.5)

	if background_container:
		for i in range(1, 6):
			var sprite = background_container.get_node_or_null("Sprite" + str(i))
			if sprite:
				background_sprites.append(sprite)
				if not background_texture:
					background_texture = sprite.texture

	for i in range(7):
		spawn_ground_segment()

	for i in range(13):
		next_characters_queue.append(_get_random_character_type())

	for i in range(10):
		spawn_character()

func _on_launch_complete(velocity: Vector2):
	"""발사 완료 시 호출"""
	game_started = true
	player.velocity = velocity
	player.set_physics_process(true)

	await get_tree().create_timer(0.1).timeout
	print("Enabling character collisions...")
	for character in characters_container.get_children():
		var collision = character.get_node_or_null("CollisionShape2D")
		if collision:
			collision.disabled = false
			print("Enabled collision for character at X=", character.global_position.x)

	if ui:
		ui.visible = true

func _process(_delta):
	if is_action_event_playing:
		return

	camera.global_position.x = player.global_position.x + VIEWPORT_OFFSET

	var target_zoom = 1.5
	var viewport_height = get_viewport().get_visible_rect().size.y

	if not game_started:
		target_zoom = 1.5
	else:
		var player_height = GROUND_Y - player.global_position.y
		const LOW_HEIGHT = 100.0
		const HIGH_HEIGHT = 400.0
		const MIN_ZOOM = 0.5
		const MAX_ZOOM = 1.0

		if player_height < LOW_HEIGHT:
			target_zoom = MAX_ZOOM
		elif player_height > HIGH_HEIGHT:
			target_zoom = MIN_ZOOM
		else:
			var t = (player_height - LOW_HEIGHT) / (HIGH_HEIGHT - LOW_HEIGHT)
			target_zoom = lerp(MAX_ZOOM, MIN_ZOOM, t)

	var target_camera_y = GROUND_Y - (viewport_height / target_zoom) / 2.0

	camera.zoom = Vector2(target_zoom, target_zoom)
	camera.global_position.y = target_camera_y

	if not game_started:
		return

	if player.global_position.x > last_spawn_x - 1000:
		spawn_character()

	if player.global_position.x > last_ground_x - 3000:
		spawn_ground_segment()

	if player.global_position.x * 0.5 > last_background_x - 3072:
		spawn_background_sprite()

	cleanup_characters()

	cleanup_ground()

	cleanup_background()

func _input(event):
	if not game_started:
		return

	if event is InputEventMouseButton and event.pressed:
		if player.frame_count > 5:
			player.aerial_crash()

func _get_random_character_type() -> int:
	"""확률 기반 랜덤 캐릭터 타입 반환"""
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
	"""플레이어 앞 3개 캐릭터 반환"""
	var result = []

	if not player:
		return result

	var upcoming_characters = []
	for character in characters_container.get_children():
		if character.global_position.x > player.global_position.x:
			upcoming_characters.append(character)

	upcoming_characters.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)

	for i in range(min(3, upcoming_characters.size())):
		result.append(upcoming_characters[i].character_type)

	return result

func spawn_character():
	"""새로운 캐릭터 스폰"""
	if next_characters_queue.is_empty():
		next_characters_queue.append(_get_random_character_type())

	var selected_index = next_characters_queue.pop_front()

	next_characters_queue.append(_get_random_character_type())

	var character = character_scenes[selected_index].instantiate()

	last_spawn_x = max(last_spawn_x, 300) + CHARACTER_SPAWN_INTERVAL
	character.global_position = Vector2(last_spawn_x, GROUND_Y)
	character.spawn_distance = last_spawn_x

	characters_container.add_child(character)

	if not game_started:
		var collision = character.get_node_or_null("CollisionShape2D")
		if collision:
			collision.disabled = true
			print("Disabled collision for character at X=", last_spawn_x)

func cleanup_characters():
	"""멀리 떨어진 캐릭터 제거"""
	for character in characters_container.get_children():
		if character.global_position.x < player.global_position.x - 500:
			character.queue_free()

func spawn_ground_segment():
	"""새로운 지면 세그먼트 생성"""
	var ground_segment = StaticBody2D.new()
	ground_segment.position = Vector2(last_ground_x + GROUND_SEGMENT_WIDTH / 2, GROUND_Y)

	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(GROUND_SEGMENT_WIDTH, 100)
	collision.shape = shape
	ground_segment.add_child(collision)

	add_child(ground_segment)
	ground_segments.append(ground_segment)

	last_ground_x += GROUND_SEGMENT_WIDTH

func cleanup_ground():
	"""멀리 떨어진 지면 세그먼트 제거"""
	for segment in ground_segments:
		if segment.position.x < player.global_position.x - 2000:
			ground_segments.erase(segment)
			segment.queue_free()

func spawn_background_sprite():
	"""새로운 배경 스프라이트 생성"""
	if not background_container or not background_texture:
		return

	last_background_x += 1024

	var sprite = Sprite2D.new()
	sprite.texture = background_texture

	var bg_scale_x = 1.34
	var bg_scale_y = 4.5
	var bg_y = -399

	sprite.position = Vector2(last_background_x, bg_y)
	sprite.scale = Vector2(bg_scale_x, bg_scale_y)

	background_container.add_child(sprite)
	background_sprites.append(sprite)

func cleanup_background():
	"""멀리 떨어진 배경 스프라이트 제거"""
	for sprite in background_sprites:
		if sprite.position.x < player.global_position.x * 0.5 - 1024:
			background_sprites.erase(sprite)
			sprite.queue_free()

func play_action_event(character_type: int, character):
	"""KICK/PUNCH 액션 이벤트 연출"""
	if is_action_event_playing:
		return

	if character_type != Character.CharacterType.KICK and character_type != Character.CharacterType.PUNCH:
		return

	is_action_event_playing = true

	var action_textures = {
		Character.CharacterType.KICK: preload("res://assets/sprites/move-kick.png"),
		Character.CharacterType.PUNCH: preload("res://assets/sprites/move-punch.png")
	}

	character.sprite.visible = false

	var action_sprite = Sprite2D.new()
	action_sprite.texture = action_textures[character_type]
	action_sprite.position = Vector2(0, -130)
	action_sprite.scale = Vector2(2.0, 2.0)
	character.add_child(action_sprite)

	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS

	if player:
		player.set_physics_process(false)

	var original_zoom = camera.zoom
	var viewport_height = get_viewport().get_visible_rect().size.y

	var zoom_in_camera_y = GROUND_Y - (viewport_height / 1.5) / 2.0
	var zoom_in_camera_pos = Vector2(character.global_position.x, zoom_in_camera_y)

	var zoom_tween = create_tween()
	zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	zoom_tween.set_parallel(true)
	zoom_tween.tween_property(camera, "zoom", Vector2(1.5, 1.5), 0.2)
	zoom_tween.tween_property(camera, "global_position", zoom_in_camera_pos, 0.2)

	await get_tree().create_timer(0.8, true, false, true).timeout

	var target_zoom = original_zoom.x
	var zoom_out_camera_y = GROUND_Y - (viewport_height / target_zoom) / 2.0
	var zoom_out_camera_pos = Vector2(player.global_position.x + VIEWPORT_OFFSET, zoom_out_camera_y)

	var zoom_out_tween = create_tween()
	zoom_out_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	zoom_out_tween.set_parallel(true)
	zoom_out_tween.tween_property(camera, "zoom", original_zoom, 0.2)
	zoom_out_tween.tween_property(camera, "global_position", zoom_out_camera_pos, 0.2)

	await zoom_out_tween.finished

	action_sprite.queue_free()
	character.sprite.visible = true

	if player:
		player.set_physics_process(true)

	get_tree().paused = false
	process_mode = Node.PROCESS_MODE_INHERIT

	is_action_event_playing = false

func play_aerial_action_event(_action_type: String, player_node):
	if is_action_event_playing:
		return

	is_action_event_playing = true

	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS

	if player_node:
		player_node.set_physics_process(false)

	var original_zoom = camera.zoom
	var viewport_height = get_viewport().get_visible_rect().size.y

	var zoom_in_camera_pos = Vector2(player_node.global_position.x, player_node.global_position.y)

	var zoom_tween = create_tween()
	zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	zoom_tween.set_parallel(true)
	zoom_tween.tween_property(camera, "zoom", Vector2(1.5, 1.5), 0.2)
	zoom_tween.tween_property(camera, "global_position", zoom_in_camera_pos, 0.2)

	await get_tree().create_timer(0.8, true, false, true).timeout

	var target_zoom = original_zoom.x
	var zoom_out_camera_y = GROUND_Y - (viewport_height / target_zoom) / 2.0
	var zoom_out_camera_pos = Vector2(player_node.global_position.x + VIEWPORT_OFFSET, zoom_out_camera_y)

	var zoom_out_tween = create_tween()
	zoom_out_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	zoom_out_tween.set_parallel(true)
	zoom_out_tween.tween_property(camera, "zoom", original_zoom, 0.2)
	zoom_out_tween.tween_property(camera, "global_position", zoom_out_camera_pos, 0.2)

	await zoom_out_tween.finished

	if player_node:
		player_node.set_physics_process(true)

	get_tree().paused = false
	process_mode = Node.PROCESS_MODE_INHERIT

	is_action_event_playing = false
