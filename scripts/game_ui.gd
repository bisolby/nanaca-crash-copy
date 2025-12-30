extends CanvasLayer

class_name GameUI

@onready var distance_label = $MarginContainer/VBoxContainer/DistanceLabel
@onready var height_label = $MarginContainer/VBoxContainer/HeightLabel
@onready var speed_label = $MarginContainer/VBoxContainer/SpeedLabel
@onready var aerial_label = $MarginContainer/VBoxContainer/AerialLabel
@onready var action_label = $AerialGauge/VBoxContainer/ActionLabel
@onready var gauge_bar = $AerialGauge/VBoxContainer/GaugeBackground/GaugeBar
@onready var next1_label = $NextCharacters/VBoxContainer/HBoxContainer/Next1
@onready var next2_label = $NextCharacters/VBoxContainer/HBoxContainer/Next2
@onready var next3_label = $NextCharacters/VBoxContainer/HBoxContainer/Next3

var player: Player
var game_world
var arrow_indicator: TextureRect

var character_textures = {
	0: preload("res://assets/sprites/kicker-kick.png"),
	1: preload("res://assets/sprites/kicker-punch.png"),
	2: preload("res://assets/sprites/kicker-block.png"),
	3: preload("res://assets/sprites/kicker-stop.png"),
	4: preload("res://assets/sprites/kicker-up.png"),
	5: preload("res://assets/sprites/kicker-down.png")
}

var arrow_up_texture = preload("res://assets/sprites/arrow-up.png")
var arrow_down_texture = preload("res://assets/sprites/arrow-down.png")

func _ready():
	await get_tree().process_frame
	player = get_parent().get_node_or_null("Player")
	game_world = get_parent()

	arrow_indicator = TextureRect.new()
	arrow_indicator.custom_minimum_size = Vector2(60, 60)
	arrow_indicator.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow_indicator.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arrow_indicator.position = Vector2(100, 270)
	arrow_indicator.visible = false
	add_child(arrow_indicator)

func _process(_delta):
	if not player:
		return

	distance_label.text = "Distance: %.1fm" % (player.total_distance / 20.0)
	height_label.text = "Height: %.1fm" % (player.max_height / 20.0)
	speed_label.text = "Speed: %.1fm/s" % (player.velocity.length() / 20.0)
	var shield_status = " [SHIELD]" if player.has_shield else ""
	aerial_label.text = "Aerial Crashes: %d%s" % [player.aerial_crashes_remaining, shield_status]

	var gauge_width = (player.aerial_gauge / 100.0) * 300.0
	gauge_bar.custom_minimum_size.x = gauge_width
	gauge_bar.size.x = gauge_width

	if player.can_descend():
		arrow_indicator.texture = arrow_down_texture
		arrow_indicator.visible = true
	elif player.can_ascend():
		arrow_indicator.texture = arrow_up_texture
		arrow_indicator.visible = true
	else:
		arrow_indicator.visible = false

	if player.is_grounded:
		action_label.text = "지면"
	elif player.can_descend():
		action_label.text = "클릭: 하강 ↓"
	elif player.can_ascend():
		action_label.text = "클릭: 상승 ↑ (남은 횟수: %d)" % player.aerial_crashes_remaining
	elif player.is_ascending:
		if player.aerial_gauge < 100.0:
			action_label.text = "게이지 충전 중 (%.0f%%)" % player.aerial_gauge
		elif player.global_position.y > GameWorld.GROUND_Y - Player.MIN_HEIGHT_ABOVE_GROUND:
			action_label.text = "높이가 너무 낮음 (더 높이 올라가야 함)"
		elif not player.is_on_screen():
			action_label.text = "화면 안으로 들어오면 하강 가능"
	else:
		if player.aerial_crashes_remaining <= 0:
			action_label.text = "Aerial 횟수 소진"
		elif not player.is_on_screen():
			action_label.text = "화면 안으로 들어오면 상승 가능"
		else:
			if player.global_position.y > GameWorld.GROUND_Y - Player.MIN_HEIGHT_ABOVE_GROUND:
				action_label.text = "높이가 너무 낮음 (더 높이 올라가야 함)"

	_update_next_characters()

func _update_next_characters():
	"""다음 캐릭터 미리보기 업데이트"""
	if not game_world or not game_world.has_method("get_next_characters"):
		return

	var next_chars = game_world.get_next_characters()

	next1_label.texture = null
	next2_label.texture = null
	next3_label.texture = null

	if next_chars.size() >= 1:
		next1_label.texture = character_textures[next_chars[0]]
	if next_chars.size() >= 2:
		next2_label.texture = character_textures[next_chars[1]]
	if next_chars.size() >= 3:
		next3_label.texture = character_textures[next_chars[2]]
