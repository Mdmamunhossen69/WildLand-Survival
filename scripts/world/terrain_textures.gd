extends RefCounted
## Original tiling ground textures generated in code: grass, dirt, sand, rock
## and a soft variation map. All of them wrap seamlessly.

const SIZE = 256

var _data = PackedByteArray()
var _rng = RandomNumberGenerator.new()


static func grass() -> ImageTexture:
	var painter = new()
	painter._fill(Color(0.19, 0.31, 0.08), Color(0.34, 0.49, 0.14), 0.035, 11)
	for i in 2600:
		var x: float = painter._rng.randf() * SIZE
		var y: float = painter._rng.randf() * SIZE
		var lean: float = painter._rng.randf_range(-0.7, 0.7)
		var light: float = painter._rng.randf()
		var color: Color = Color(0.16, 0.27, 0.06).lerp(Color(0.52, 0.66, 0.22), light)
		for step in painter._rng.randi_range(3, 7):
			painter._set(int(x + lean * step), int(y - step), color)
	return painter._texture()


static func dirt() -> ImageTexture:
	var painter = new()
	painter._fill(Color(0.29, 0.20, 0.12), Color(0.47, 0.35, 0.22), 0.03, 23)
	for i in 420:
		var tone: float = painter._rng.randf_range(0.28, 0.62)
		painter._pebble(Vector2(painter._rng.randf(), painter._rng.randf()) * SIZE,
				painter._rng.randf_range(1.2, 3.8), Color(tone, tone * 0.88, tone * 0.72))
	return painter._texture()


static func sand() -> ImageTexture:
	var painter = new()
	var noise: PackedByteArray = _noise(0.02, 37)
	painter._rng.seed = 37
	painter._data.resize(SIZE * SIZE * 3)
	for y in SIZE:
		for x in SIZE:
			var n: float = noise[y * SIZE + x] / 255.0
			var ripple: float = sin(TAU * y * 9.0 / SIZE + n * 6.0) * 0.035
			var grain: float = painter._rng.randf_range(-0.045, 0.045)
			var v: float = n * 0.10 + ripple + grain
			painter._set(x, y, Color(0.68 + v, 0.58 + v, 0.40 + v))
	return painter._texture()


static func rock() -> ImageTexture:
	var painter = new()
	var base: PackedByteArray = _noise(0.025, 51)
	var cracks: PackedByteArray = _noise(0.018, 67)
	painter._rng.seed = 51
	painter._data.resize(SIZE * SIZE * 3)
	for y in SIZE:
		for x in SIZE:
			var n: float = base[y * SIZE + x] / 255.0
			var v: float = lerpf(0.26, 0.55, n)
			v += sin(TAU * y * 5.0 / SIZE + n * 8.0) * 0.05
			v += painter._rng.randf_range(-0.025, 0.025)
			if absf(cracks[y * SIZE + x] / 255.0 - 0.5) < 0.022:
				v *= 0.55
			painter._set(x, y, Color(v * 1.04, v, v * 0.93))
	return painter._texture()


static func variation() -> ImageTexture:
	var painter = new()
	painter._fill(Color(0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0), 0.016, 83)
	return painter._texture()


static func _noise(frequency: float, noise_seed: int) -> PackedByteArray:
	var noise = FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	return noise.get_seamless_image(SIZE, SIZE).get_data()


func _fill(low: Color, high: Color, frequency: float, noise_seed: int) -> void:
	_rng.seed = noise_seed
	var noise: PackedByteArray = _noise(frequency, noise_seed)
	_data.resize(SIZE * SIZE * 3)
	for y in SIZE:
		for x in SIZE:
			_set(x, y, low.lerp(high, noise[y * SIZE + x] / 255.0))


func _set(x: int, y: int, color: Color) -> void:
	var at: int = (posmod(y, SIZE) * SIZE + posmod(x, SIZE)) * 3
	_data[at] = clampi(int(color.r * 255.0), 0, 255)
	_data[at + 1] = clampi(int(color.g * 255.0), 0, 255)
	_data[at + 2] = clampi(int(color.b * 255.0), 0, 255)


func _pebble(centre: Vector2, radius: float, color: Color) -> void:
	var reach: int = ceili(radius)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			if dx * dx + dy * dy > radius * radius:
				continue
			# Lit from above, shaded underneath.
			var shade: float = 1.0 - dy / radius * 0.28
			_set(int(centre.x) + dx, int(centre.y) + dy, color * shade)


func _texture() -> ImageTexture:
	var image: Image = Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, _data)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
