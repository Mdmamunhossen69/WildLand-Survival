extends Control
## Multi-touch HUD: floating joystick on the left, drag-to-look elsewhere,
## and Jump / Run / Crouch / Pause buttons. Drawn in code.

signal look_dragged(drag: Vector2)
signal pause_requested

const HudLayout = preload("res://scripts/ui/hud_layout.gd")
const HudArt = preload("res://scripts/ui/hud_art.gd")

const STICK_RADIUS = 95.0
const INK = Color(1.0, 1.0, 1.0, 0.92)

var move_vector = Vector2.ZERO
var run_active = false
var crouch_active = false
var insets = Vector4.ZERO

var _jump_queued = false
var _stick_finger = -1
var _look_finger = -1
var _jump_finger = -1
var _stick_origin = Vector2.ZERO
var _stick_knob = Vector2.ZERO
var _art: ImageTexture


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art = HudArt.build()
	resized.connect(queue_redraw)


func set_insets(value: Vector4) -> void:
	if value.is_equal_approx(insets):
		return
	insets = value
	queue_redraw()


## The part of the screen free of notches and rounded corners.
func safe_area() -> Rect2:
	return HudLayout.safe_rect(size, insets)


## Button name -> [centre, radius].
func buttons() -> Dictionary:
	return HudLayout.buttons(safe_area())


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

	var area: Rect2 = safe_area()
	if at.x < area.position.x + area.size.x * 0.45 and _stick_finger == -1:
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
	var rest: Vector2 = HudLayout.joystick_rest(safe_area())
	var base: Vector2 = _stick_origin if _stick_finger != -1 else rest
	var knob: Vector2 = _stick_knob if _stick_finger != -1 else rest
	_shape(HudArt.DISC, base, STICK_RADIUS, Color(0.03, 0.07, 0.08, 0.30))
	_shape(HudArt.RING, base, STICK_RADIUS, Color(1, 1, 1, 0.55))
	_shape(HudArt.ARROWS, base, STICK_RADIUS, Color(1, 1, 1, 0.55))
	_shape(HudArt.DISC, knob + Vector2(0, 4), 43.0, Color(0, 0, 0, 0.22))
	_shape(HudArt.DISC, knob, 41.0, Color(0.95, 0.97, 0.96, 0.78))
	_shape(HudArt.RING, knob, 28.0, Color(0.15, 0.25, 0.27, 0.35))

	var layout: Dictionary = buttons()
	_draw_button(layout["jump"], HudArt.JUMP, _jump_finger != -1)
	_draw_button(layout["run"], HudArt.RUN, run_active)
	_draw_button(layout["crouch"], HudArt.CROUCH, crouch_active)
	_draw_button(layout["pause"], HudArt.PAUSE, false)
	# All text comes after all shapes, so each kind is drawn in one batch.
	for caption in [["jump", "JUMP"], ["run", "RUN"], ["crouch", "CROUCH"]]:
		var centre: Vector2 = layout[caption[0]][0]
		var radius: float = layout[caption[0]][1]
		draw_string(ThemeDB.fallback_font, centre + Vector2(-radius, radius * 0.60), caption[1],
				HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 17, INK)


func _draw_button(spec: Array, icon: int, active: bool) -> void:
	var centre: Vector2 = spec[0]
	var radius: float = spec[1]
	var fill: Color = Color(0.93, 0.62, 0.16, 0.82) if active else Color(0.03, 0.07, 0.08, 0.42)
	_shape(HudArt.DISC, centre + Vector2(0, 4), radius, Color(0, 0, 0, 0.18))
	_shape(HudArt.DISC, centre, radius, fill)
	_shape(HudArt.RING, centre, radius, Color(1, 1, 1, 0.65))
	_shape(icon, centre, radius, INK)


## Draws one cell of the shared art, scaled to the given radius and tinted.
func _shape(cell: int, centre: Vector2, radius: float, color: Color) -> void:
	var half: float = radius * HudArt.CELL * 0.5 / HudArt.RADIUS
	draw_texture_rect_region(_art,
			Rect2(centre - Vector2(half, half), Vector2(half, half) * 2.0),
			HudArt.region(cell), color)
