extends CanvasLayer

class_name GameUI

# UI element references
@onready var distance_label = $MarginContainer/VBoxContainer/DistanceLabel
@onready var height_label = $MarginContainer/VBoxContainer/HeightLabel
@onready var speed_label = $MarginContainer/VBoxContainer/SpeedLabel
@onready var aerial_label = $MarginContainer/VBoxContainer/AerialLabel
@onready var action_label = $AerialGauge/VBoxContainer/ActionLabel
@onready var gauge_bar = $AerialGauge/VBoxContainer/GaugeBackground/GaugeBar
@onready var next1_label = $NextCharacters/VBoxContainer/HBoxContainer/Next1
@onready var next2_label = $NextCharacters/VBoxContainer/HBoxContainer/Next2
@onready var next3_label = $NextCharacters/VBoxContainer/HBoxContainer/Next3

# Reference to player and game world
var player: Player
var game_world

# Character textures
var character_textures = {
	0: preload("res://assets/sprites/kicker-kick.png"),
	1: preload("res://assets/sprites/kicker-punch.png"),
	2: preload("res://assets/sprites/kicker-block.png"),
	3: preload("res://assets/sprites/kicker-stop.png")
}

func _ready():
	# Find player and game world in parent's tree
	await get_tree().process_frame
	player = get_parent().get_node_or_null("Player")
	game_world = get_parent()

func _process(_delta):
	if not player:
		return

	# Update labels
	distance_label.text = "Distance: %.1fm" % (player.total_distance / 20.0)
	height_label.text = "Height: %.1fm" % (player.max_height / 20.0)
	speed_label.text = "Speed: %.1fm/s" % (player.velocity.length() / 20.0)
	aerial_label.text = "Aerial Crashes: %d" % player.aerial_crashes_remaining

	# Update aerial gauge bar
	var gauge_width = (player.aerial_gauge / 100.0) * 300.0  # 300 = max width
	gauge_bar.custom_minimum_size.x = gauge_width
	gauge_bar.size.x = gauge_width

	# Update action label based on player state
	if player.is_grounded:
		action_label.text = "지면"
	elif player.is_ascending:
		if player.aerial_gauge >= 100.0:
			action_label.text = "게이지 MAX! (자동 하강)"
		else:
			action_label.text = "클릭: 게이지 충전 (%.0f%%)" % player.aerial_gauge
	else:
		if player.aerial_crashes_remaining > 0:
			action_label.text = "클릭: 상승 ↑ (남은 횟수: %d)" % player.aerial_crashes_remaining
		else:
			action_label.text = "Aerial 횟수 소진"

	# Update next characters preview (always update, even before game starts)
	_update_next_characters()

func _update_next_characters():
	"""Update next characters preview"""
	if not game_world or not game_world.has_method("get_next_characters"):
		return

	var next_chars = game_world.get_next_characters()

	# Reset to default
	next1_label.texture = null
	next2_label.texture = null
	next3_label.texture = null

	# Update with actual values
	if next_chars.size() >= 1:
		next1_label.texture = character_textures[next_chars[0]]
	if next_chars.size() >= 2:
		next2_label.texture = character_textures[next_chars[1]]
	if next_chars.size() >= 3:
		next3_label.texture = character_textures[next_chars[2]]
