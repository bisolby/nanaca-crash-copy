extends CanvasLayer

class_name GameUI

# UI element references
@onready var distance_label = $MarginContainer/VBoxContainer/DistanceLabel
@onready var height_label = $MarginContainer/VBoxContainer/HeightLabel
@onready var speed_label = $MarginContainer/VBoxContainer/SpeedLabel
@onready var aerial_label = $MarginContainer/VBoxContainer/AerialLabel

# Reference to player
var player: Player

func _ready():
	# Find player in parent's tree
	await get_tree().process_frame
	player = get_parent().get_node_or_null("Player")

func _process(_delta):
	if not player:
		return

	# Update labels
	distance_label.text = "Distance: %.1fm" % (player.total_distance / 20.0)
	height_label.text = "Height: %.1fm" % (player.max_height / 20.0)
	speed_label.text = "Speed: %.1fm/s" % (player.velocity.length() / 20.0)
	aerial_label.text = "Aerial Crashes: %d" % player.aerial_crashes_remaining
