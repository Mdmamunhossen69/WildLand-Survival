extends Control
## Pause overlay: Resume, Graphics profile, FPS Test and Quit.

signal resume_pressed
signal quit_pressed
signal graphics_pressed
signal benchmark_pressed

var graphics_button: Button
var benchmark_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shade = ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.04, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var title = Label.new()
	title.text = "WildLand: Survival"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	box.add_child(title)

	_add_button(box, "Resume", func(): resume_pressed.emit())
	graphics_button = _add_button(box, "Graphics", func(): graphics_pressed.emit())
	benchmark_button = _add_button(box, "FPS Test (45 s)", func(): benchmark_pressed.emit())
	_add_button(box, "Quit Game", func(): quit_pressed.emit())


func set_graphics_name(profile: String) -> void:
	graphics_button.text = "Graphics: " + profile


func _add_button(parent: Node, text: String, action: Callable) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 76)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
