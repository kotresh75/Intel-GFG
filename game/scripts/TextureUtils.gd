extends RefCounted
class_name TextureUtils


static func make_noise_material(
	base_color: Color,
	accent_color: Color,
	scale_uv: float = 1.0,
	frequency: float = 0.08,
	roughness: float = 0.82,
	metallic: float = 0.0,
	tex_size: int = 128
) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = int((base_color.r * 997.0 + base_color.g * 571.0) * 100.0)
	noise.frequency = frequency
	noise.fractal_octaves = 3

	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGB8)
	for y in range(tex_size):
		for x in range(tex_size):
			var n := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			img.set_pixel(x, y, base_color.lerp(accent_color, clampf(n, 0.0, 1.0)))

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(scale_uv, scale_uv, scale_uv)
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


static func make_facade_material(wall_color: Color, window_color: Color, tex_size: int = 128) -> StandardMaterial3D:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGB8)
	for y in range(tex_size):
		for x in range(tex_size):
			var gx := x % 16
			var gy := y % 16
			var is_window := gx >= 3 and gx <= 12 and gy >= 4 and gy <= 11
			var col := window_color if is_window else wall_color
			if not is_window and (x + y) % 7 == 0:
				col = col.darkened(0.04)
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.18, 0.18, 0.18)
	mat.roughness = 0.45
	mat.metallic = 0.1
	return mat
