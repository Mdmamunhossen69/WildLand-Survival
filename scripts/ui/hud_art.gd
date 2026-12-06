extends RefCounted
## The touch control shapes, painted once into a single texture. Drawing them
## all from one texture lets the renderer batch them; separate lines and
## circles each cost a draw call of their own.

const CELL = 128
const RADIUS = 62.0          # shape radius inside a cell, leaving a clear edge
const COLUMNS = 4

const DISC = 0
const RING = 1
const ARROWS = 2             # direction marks of the joystick
const JUMP = 3
const RUN = 4
const CROUCH = 5
const PAUSE = 6

# Icon strokes as polylines, in fractions of the button radius.
const STROKES = {
	ARROWS: [
		[Vector2(-0.10, -0.78), Vector2(0.0, -0.87), Vector2(0.10, -0.78)],
		[Vector2(-0.10, 0.78), Vector2(0.0, 0.87), Vector2(0.10, 0.78)],
		[Vector2(-0.78, -0.10), Vector2(-0.87, 0.0), Vector2(-0.78, 0.10)],
		[Vector2(0.78, -0.10), Vector2(0.87, 0.0), Vector2(0.78, 0.10)],
	],
	JUMP: [
		[Vector2(-0.28, -0.08), Vector2(0.0, -0.40), Vector2(0.28, -0.08)],
		[Vector2(0.0, -0.38), Vector2(0.0, 0.12)],
	],
	RUN: [
		[Vector2(-0.32, -0.42), Vector2(-0.06, -0.16), Vector2(-0.32, 0.10)],
		[Vector2(0.02, -0.42), Vector2(0.28, -0.16), Vector2(0.02, 0.10)],
	],
	CROUCH: [
		[Vector2(-0.28, -0.34), Vector2(0.0, -0.04), Vector2(0.28, -0.34)],
		[Vector2(-0.32, 0.12), Vector2(0.32, 0.12)],
	],
	PAUSE: [
		[Vector2(-0.24, -0.34), Vector2(-0.24, 0.34)],
		[Vector2(0.24, -0.34), Vector2(0.24, 0.34)],
	],
}


static func region(cell: int) -> Rect2:
	return Rect2((cell % COLUMNS) * CELL, (cell / COLUMNS) * CELL, CELL, CELL)


static func build() -> ImageTexture:
	var image: Image = Image.create_empty(CELL * COLUMNS, CELL * 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	var centre = Vector2(CELL, CELL) * 0.5
	for y in CELL:
		for x in CELL:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(centre)
			_paint(image, DISC, x, y, RADIUS - d + 0.5)
			_paint(image, RING, x, y, 1.5 - absf(d - (RADIUS - 1.5)) + 0.5)
	for cell in STROKES:
		var half: float = 2.0 if cell == ARROWS else 3.2
		for line in STROKES[cell]:
			for i in line.size() - 1:
				_stroke(image, cell, centre + line[i] * RADIUS, centre + line[i + 1] * RADIUS, half)
	return ImageTexture.create_from_image(image)


## Paints a rounded line, touching only the pixels near it.
static func _stroke(image: Image, cell: int, from: Vector2, to: Vector2, half: float) -> void:
	var low: Vector2 = from.min(to) - Vector2(half + 1.0, half + 1.0)
	var high: Vector2 = from.max(to) + Vector2(half + 1.0, half + 1.0)
	for y in range(maxi(0, int(low.y)), mini(CELL, int(high.y) + 1)):
		for x in range(maxi(0, int(low.x)), mini(CELL, int(high.x) + 1)):
			var at = Vector2(x + 0.5, y + 0.5)
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, from, to)
			_paint(image, cell, x, y, half - at.distance_to(near) + 0.5)


static func _paint(image: Image, cell: int, x: int, y: int, coverage: float) -> void:
	if coverage <= 0.0:
		return
	var corner: Vector2 = region(cell).position
	var px: int = int(corner.x) + x
	var py: int = int(corner.y) + y
	var alpha: float = maxf(image.get_pixel(px, py).a, minf(coverage, 1.0))
	image.set_pixel(px, py, Color(1, 1, 1, alpha))
