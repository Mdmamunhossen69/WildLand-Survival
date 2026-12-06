extends RefCounted
## Where everything on the screen goes, in UI units (at least 1280 x 720).
## "Insets" are the screen edges lost to notches and rounded corners, stored
## as (left, top, right, bottom).


static func safe_rect(size: Vector2, insets: Vector4) -> Rect2:
	return Rect2(insets.x, insets.y,
			size.x - insets.x - insets.z, size.y - insets.y - insets.w)


## Converts a safe area in screen pixels to insets in UI units.
static func insets_from(safe: Rect2i, window: Vector2i, ui: Vector2) -> Vector4:
	if window.x <= 0 or window.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var unit = Vector2(ui.x / window.x, ui.y / window.y)
	# Capped, so that a wrong report from a device cannot squash the controls.
	return Vector4(
			clampf(safe.position.x * unit.x, 0.0, ui.x * 0.1),
			clampf(safe.position.y * unit.y, 0.0, ui.y * 0.1),
			clampf((window.x - safe.end.x) * unit.x, 0.0, ui.x * 0.1),
			clampf((window.y - safe.end.y) * unit.y, 0.0, ui.y * 0.1))


static func device_insets(ui: Vector2) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	return insets_from(DisplayServer.get_display_safe_area(),
			DisplayServer.window_get_size(), ui)


## Button name -> [centre, radius].
static func buttons(area: Rect2) -> Dictionary:
	var right: float = area.end.x
	var bottom: float = area.end.y
	return {
		"jump": [Vector2(right - 130.0, bottom - 140.0), 70.0],
		"run": [Vector2(right - 292.0, bottom - 100.0), 54.0],
		"crouch": [Vector2(right - 118.0, bottom - 300.0), 52.0],
		"pause": [Vector2(right - 56.0, area.position.y + 56.0), 40.0],
	}


static func joystick_rest(area: Rect2) -> Vector2:
	return Vector2(area.position.x + 175.0, area.end.y - 175.0)


## Space kept free for features that do not exist yet. Nothing is drawn here.
## See docs/UI_DESIGN.md.
static func reserved(area: Rect2) -> Dictionary:
	var left: float = area.position.x
	var top: float = area.position.y
	var middle: float = area.get_center().x
	return {
		"vitals": Rect2(left + 20.0, top + 16.0, 300.0, 140.0),
		"compass": Rect2(middle - 180.0, top + 16.0, 360.0, 40.0),
		"minimap": Rect2(area.end.x - 290.0, top + 16.0, 180.0, 180.0),
		"hotbar": Rect2(middle - 220.0, area.end.y - 96.0, 440.0, 80.0),
	}


static func stats_position(area: Rect2) -> Vector2:
	return area.position + Vector2(20.0, 164.0)
