extends Button
class_name ObgSettingsResetButton

func _ready() -> void:
	icon = OneButton.config_system.icon_reset
	add_theme_constant_override("icon_max_width", OneButton.config_system.label_font_size)
