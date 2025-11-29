extends CanvasLayer

class_name LaunchUI

@onready var instruction_label = $MarginContainer/VBoxContainer/InstructionLabel
@onready var angle_label = $MarginContainer/VBoxContainer/AngleLabel
@onready var power_label = $MarginContainer/VBoxContainer/PowerLabel

var launch_system: LaunchSystem

func _ready():
	await get_tree().process_frame
	# Find launch system in parent
	if get_parent().has_node("LaunchSystem"):
		launch_system = get_parent().get_node("LaunchSystem")

func _process(_delta):
	if not launch_system:
		return

	match launch_system.current_state:
		LaunchSystem.LaunchState.ADJUSTING_ANGLE:
			instruction_label.text = "클릭하여 각도 선택"
			angle_label.text = "각도: %.1f°" % abs(launch_system.current_angle)
			power_label.text = "파워: ---"
			angle_label.add_theme_color_override("font_color", Color.YELLOW)
			power_label.add_theme_color_override("font_color", Color.WHITE)

		LaunchSystem.LaunchState.ADJUSTING_POWER:
			instruction_label.text = "클릭하여 파워 선택"
			angle_label.text = "각도: %.1f°" % abs(launch_system.current_angle)
			power_label.text = "파워: %.0f" % launch_system.current_power
			angle_label.add_theme_color_override("font_color", Color.WHITE)
			power_label.add_theme_color_override("font_color", Color.YELLOW)

		LaunchSystem.LaunchState.LAUNCHED:
			visible = false
