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
		activate_effect(body)

func activate_effect(player):
	"""Apply character effect to player"""
	var force = FORCES[character_type]

	match character_type:
		CharacterType.KICK:
			player.hit_by_character("kick", force)
			_show_effect("kick")
		CharacterType.PUNCH:
			player.hit_by_character("punch", force)
			_show_effect("punch")
		CharacterType.BLOCK:
			player.hit_by_character("block", force)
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
