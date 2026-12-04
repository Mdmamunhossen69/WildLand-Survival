extends Control
## Multi-touch HUD: floating joystick on the left, drag-to-look elsewhere,
## and Jump / Run / Crouch / Pause buttons. Drawn in code.

signal look_dragged(drag: Vector2)
signal pause_requested

const STICK_RADIUS = 95.0

var move_vector = Vector2.ZERO
var run_active = false
var crouch_active = false

var _jump_queued = false
var _stick_finger = -1
var _look_finger = -1
var _jump_finger = -1
var _stick_origin = Vector2.ZERO
var _stick_knob = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## Button layout, measured from the screen edges: name -> [centre, radius].
func buttons() -> Dictionary:
	var s: Vector2 = size
	return {
		"jump": [Vector2(s.x - 130.0, s.y - 140.0), 66.0],
		"run": [Vector2(s.x - 285.0, s.y - 95.0), 52.0],
		"crouch": [Vector2(s.x - 110.0, s.y - 300.0), 48.0],
		"pause": [Vector2(s.x - 56.0, 56.0), 34.0],
	}


func consume_jump() -> bool:
	var queued: bool = _jump_queued
	_jump_queued = false
	return queued


func release_all() -> void:
	_stick_finger = -1
	_look_finger = -1
	_jump_finger = -1
	_jump_queued = false
	move_vector = Vector2.ZERO
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		handle_touch(event.index, _local(event.position), event.pressed)
	elif event is InputEventScreenDrag:
		handle_drag(event.index, _local(event.position), event.relative)


func _local(screen_position: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * screen_position


func handle_touch(finger: int, at: Vector2, pressed: bool) -> void:
	if not pressed:
		if finger == _stick_finger:
			_stick_finger = -1
			move_vector = Vector2.ZERO
		elif finger == _look_finger:
			_look_finger = -1
		elif finger == _jump_finger:
			_jump_finger = -1
		queue_redraw()
		return

	var layout: Dictionary = buttons()
	for id in layout:
		var centre: Vector2 = layout[id][0]
		var radius: float = layout[id][1]
		if at.distance_to(centre) <= radius * 1.15:
			_press(id, finger)
			queue_redraw()
			return

	if at.x < size.x * 0.45 and _stick_finger == -1:
		_stick_finger = finger
		_stick_origin = at
		_stick_knob = at
	elif _look_finger == -1:
		_look_finger = finger
	queue_redraw()


func handle_drag(finger: int, at: Vector2, relative: Vector2) -> void:
	if finger == _stick_finger:
		var offset: Vector2 = (at - _stick_origin).limit_length(STICK_RADIUS)
		_stick_knob = _stick_origin + offset
		move_vector = offset / STICK_RADIUS
		if move_vector.length() < 0.12:
			move_vector = Vector2.ZERO
		queue_redraw()
	elif finger == _look_finger:
		look_dragged.emit(relative)


func _press(id: String, finger: int) -> void:
	match id:
		"jump":
			_jump_finger = finger
			_jump_queued = true
		"run":
			run_active = not run_active
			if run_active:
				crouch_active = false
		"crouch":
			crouch_active = not crouch_active
			if crouch_active:
				run_active = false
		"pause":
			pause_requested.emit()


func _draw() -> void:
	var rest = Vector2(170.0, size.y - 170.0)
	var base: Vector2 = _stick_origin if _stick_finger != -1 else rest
	var knob: Vector2 = _stick_knob if _stick_finger != -1 else rest
	draw_circle(base, STICK_RADIUS, Color(0, 0, 0, 0.28))
	draw_arc(base, STICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 3.0)
	draw_circle(knob, 40.0, Color(1, 1, 1, 0.55))

	var layout: Dictionary = buttons()
	_draw_button(layout["jump"], "JUMP", _jump_finger != -1)
	_draw_button(layout["run"], "RUN", run_active)
	_draw_button(layout["crouch"], "CROUCH", crouch_active)
	_draw_button(layout["pause"], "II", false)


func _draw_button(spec: Array, text: String, active: bool) -> void:
	var centre: Vector2 = spec[0]
	var radius: float = spec[1]
	var fill: Color = Color(0.95, 0.66, 0.2, 0.75) if active else Color(0, 0, 0, 0.35)
	draw_circle(centre, radius, fill)
	draw_arc(centre, radius, 0.0, TAU, 40, Color(1, 1, 1, 0.55), 3.0)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, centre + Vector2(-radius, 7.0), text,
			HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 20, Color.WHITE)
