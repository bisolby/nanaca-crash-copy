extends Area2D

class_name Character

# Character types
enum CharacterType {
	KICK,    # High vertical, good horizontal
	PUNCH,   # Balanced boost
	BLOCK,   # Blocks player
	STOP     # Stops player completely
}

@export var character_type: CharacterType = CharacterType.KICK
@export var spawn_distance: float = 0.0

# Force values for each character type
const FORCES = {
	CharacterType.KICK: Vector2(600, -500),
	CharacterType.PUNCH: Vector2(550, -450),
	CharacterType.BLOCK: Vector2(0, 0),
	CharacterType.STOP: Vector2(0, 0)
}

var activated = false
@onready var sprite = $Sprite2D

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body is CharacterBody2D and body.has_method("hit_by_character") and not activated:
		activated = true
		_activate_effect_async(body)

func _activate_effect_async(player):
	"""Apply character effect to player (async for action events)"""
	match character_type:
		CharacterType.KICK:
			# Trigger action event at character position
			var game_world = get_tree().get_first_node_in_group("game_world")
			if game_world and game_world.has_method("play_action_event"):
				await game_world.play_action_event(CharacterType.KICK, global_position)

			var current_velocity = player.velocity
			var current_speed = current_velocity.length()

			# 새 속도: 기존의 2배, 최소 3000 보장
			var new_speed = max(current_speed * 2, 3000.0)
			# 고정 각도: -45도 (위쪽으로 45도)
			var new_angle = deg_to_rad(-45)

			player.velocity = Vector2(
				cos(new_angle) * new_speed,
				sin(new_angle) * new_speed
			)
			_show_effect("kick")

		CharacterType.PUNCH:
			# Trigger action event at character position
			var game_world = get_tree().get_first_node_in_group("game_world")
			if game_world and game_world.has_method("play_action_event"):
				await game_world.play_action_event(CharacterType.PUNCH, global_position)

			var current_velocity = player.velocity
			var current_speed = current_velocity.length()

			# 새 속도: 기존의 2.5배, 최소 3000 보장
			var new_speed = max(current_speed * 2.5, 3000.0)
			# 고정 각도: -60도 (위쪽으로 60도)
			var new_angle = deg_to_rad(-60)

			player.velocity = Vector2(
				cos(new_angle) * new_speed,
				sin(new_angle) * new_speed
			)
			_show_effect("punch")

		CharacterType.BLOCK:
			player.hit_by_character("block", Vector2.ZERO)
			_show_effect("block")
		CharacterType.STOP:
			player.velocity = Vector2.ZERO
			_show_effect("stop")

func _show_effect(effect_type: String):
	"""Visual feedback when character is hit"""
	# Flash effect
	var tween = create_tween()
	tween.set_parallel(true)

	# Color flash based on type
	var flash_color = Color.WHITE
	match effect_type:
		"kick":
			flash_color = Color(1, 1, 0.5)  # Yellow
		"punch":
			flash_color = Color(1, 0.5, 0.5)  # Red
		"block":
			flash_color = Color(0.5, 0.5, 1)  # Blue
		"stop":
			flash_color = Color(1, 0, 0)  # Bright Red

	sprite.modulate = flash_color
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)
	tween.tween_property(sprite, "scale", Vector2(1.2, 1.2), 0.2)

	tween.chain()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.3)
	tween.tween_property(sprite, "scale", Vector2(1, 1), 0.3)
	tween.tween_callback(queue_free)
