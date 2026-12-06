extends Control
## FPS test progress banner and the results screen.

signal stop_pressed
signal close_pressed

var stop_button: Button
var copy_button: Button
var close_button: Button

var _banner: HBoxContainer
var _box: VBoxContainer
var _status: Label
var _results: ColorRect
var _text: Label
var _report = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_banner = HBoxContainer.new()
	_banner.position = Vector2(24, 60)
	_banner.add_theme_constant_override("separation", 20)
	add_child(_banner)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 26)
	_banner.add_child(_status)
	stop_button = _button(_banner, "Stop test", func(): stop_pressed.emit())

	_results = ColorRect.new()
	_results.color = Color(0.02, 0.05, 0.04, 0.94)
	_results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_results)
	var box = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,
			Control.PRESET_MODE_MINSIZE, 36)
	_results.add_child(box)
	_box = box
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 22)
	scroll.add_child(_text)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	copy_button = _button(row, "Copy results", _copy)
	close_button = _button(row, "Close", func(): close_pressed.emit())
	hide_all()


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(240, 64)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func set_insets(insets: Vector4) -> void:
	_banner.position = Vector2(24.0 + insets.x, 60.0 + insets.y)
	_box.offset_left = 36.0 + insets.x
	_box.offset_top = 36.0 + insets.y
	_box.offset_right = -36.0 - insets.z
	_box.offset_bottom = -36.0 - insets.w


func show_progress(text: String) -> void:
	_status.text = text
	_banner.visible = true
	_results.visible = false


func show_report(report: String) -> void:
	_report = report
	_text.text = report
	copy_button.text = "Copy results"
	_banner.visible = false
	_results.visible = true


func hide_all() -> void:
	_banner.visible = false
	_results.visible = false


func report_open() -> bool:
	return _results.visible


func _copy() -> void:
	DisplayServer.clipboard_set(_report)
	copy_button.text = "Copied"
