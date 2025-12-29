extends Area2D

class_name Character

enum CharacterType {
	KICK,
	PUNCH,
	BLOCK,
	STOP,
	UP,
	DOWN
}

@export var character_type: CharacterType = CharacterType.KICK
@export var spawn_distance: float = 0.0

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
	if body is Player and not activated:
		activated = true
		_activate_effect_async(body)

func _activate_effect_async(player):
	"""캐릭터 효과 적용 (액션 이벤트 포함)"""
	match character_type:
		CharacterType.KICK:
			var game_world = get_tree().get_first_node_in_group("game_world")
			if game_world and game_world.has_method("play_action_event"):
				await game_world.play_action_event(CharacterType.KICK, self)

			var current_velocity = player.velocity
			var current_speed = current_velocity.length()

			var new_speed = max(current_speed * 2, 3000.0)
			var new_angle = deg_to_rad(-45)

			player.velocity = Vector2(
				cos(new_angle) * new_speed,
				sin(new_angle) * new_speed
			)
			_show_effect("kick")

		CharacterType.PUNCH:
			var game_world = get_tree().get_first_node_in_group("game_world")
			if game_world and game_world.has_method("play_action_event"):
				await game_world.play_action_event(CharacterType.PUNCH, self)

			var current_velocity = player.velocity
			var current_speed = current_velocity.length()

			var new_speed = max(current_speed * 2.5, 3000.0)
			var new_angle = deg_to_rad(-60)

			player.velocity = Vector2(
				cos(new_angle) * new_speed,
				sin(new_angle) * new_speed
			)
			_show_effect("punch")

		CharacterType.BLOCK:
			player.activate_shield()
			_show_effect("block")
		CharacterType.STOP:
			player.velocity = Vector2.ZERO
			_show_effect("stop")
		CharacterType.UP:
			if player.has_shield:
				player.has_shield = false
				_show_shield_block_effect(player)
				print("Shield로 UP 방어!")
			else:
				var current_velocity = player.velocity
				var current_speed = current_velocity.length()
				var current_angle = atan2(current_velocity.y, current_velocity.x)

				var new_speed = current_speed * 0.75
				var target_angle = deg_to_rad(-90)
				var new_angle = (current_angle + target_angle) / 2.0

				player.velocity = Vector2(
					cos(new_angle) * new_speed,
					sin(new_angle) * new_speed
				)
				_show_effect("up")
		CharacterType.DOWN:
			if player.has_shield:
				player.has_shield = false
				_show_shield_block_effect(player)
				print("Shield로 DOWN 방어!")
			else:
				var current_velocity = player.velocity
				var current_speed = current_velocity.length()

				var new_speed = current_speed * 0.5
				var current_angle = atan2(current_velocity.y, current_velocity.x)

				player.velocity = Vector2(
					cos(current_angle) * new_speed,
					sin(current_angle) * new_speed
				)
				_show_effect("down")

func _show_effect(effect_type: String):
	"""캐릭터 충돌 시각 효과"""
	var tween = create_tween()
	tween.set_parallel(true)

	var flash_color = Color.WHITE
	match effect_type:
		"kick":
			flash_color = Color(1, 1, 0.5)
		"punch":
			flash_color = Color(1, 0.5, 0.5)
		"block":
			flash_color = Color(0.5, 0.5, 1)
		"stop":
			flash_color = Color(1, 0, 0)
		"up":
			flash_color = Color(0.5, 1, 0.5)
		"down":
			flash_color = Color(0.5, 0.5, 0.5)

	sprite.modulate = flash_color
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)
	tween.tween_property(sprite, "scale", Vector2(1.2, 1.2), 0.2)

	tween.chain()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.3)
	tween.tween_property(sprite, "scale", Vector2(1, 1), 0.3)
	tween.tween_callback(queue_free)

func _show_shield_block_effect(player_node):
	var shield_sprite = Sprite2D.new()
	shield_sprite.texture = sprite.texture
	shield_sprite.position = Vector2(50, 0)
	shield_sprite.scale = Vector2(1.5, 1.5)
	shield_sprite.modulate = Color(0.5, 0.5, 1, 0.8)
	player_node.add_child(shield_sprite)

	var shield_tween = create_tween()
	shield_tween.set_parallel(true)
	shield_tween.tween_property(shield_sprite, "modulate", Color(1, 1, 1, 1), 0.1)
	shield_tween.tween_property(shield_sprite, "scale", Vector2(2.0, 2.0), 0.1)

	shield_tween.chain()
	shield_tween.tween_property(shield_sprite, "modulate:a", 0.0, 0.2)
	shield_tween.tween_callback(shield_sprite.queue_free)

	_show_effect("block")
