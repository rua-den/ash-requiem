extends RefCounted
## The existing cemetery's seeded-texel technique, shared between the tread and hammered metal.
const METAL := preload("res://game/campaign/bragor/art/forge_metal.gdshader")
static var _texels: ImageTexture

static func grain() -> ImageTexture:
	if _texels == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 404
		var bytes := PackedByteArray()
		bytes.resize(256 * 256)
		for i: int in range(0, bytes.size(), 4):
			bytes.encode_u32(i, rng.randi())
		_texels = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_R8, bytes))
	return _texels

static func hammered(metres := 1.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = METAL
	mat.set_shader_parameter("grain_map", grain())
	mat.set_shader_parameter("metres", metres)
	return mat
