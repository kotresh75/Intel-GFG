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


static func make_quake_brick_material(brick_color: Color, mortar_color: Color, tex_size: int = 128) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = 1996
	noise.frequency = 0.12
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGB8)
	for y in range(tex_size):
		var row := y / 16
		var offset_x := 16 if (row % 2 == 1) else 0
		for x in range(tex_size):
			var bx := (x + offset_x) % 32
			var by := y % 16
			var is_mortar := bx < 2 or by < 2
			var col := mortar_color if is_mortar else brick_color
			if not is_mortar:
				var n := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
				col = col.lerp(col.darkened(0.16), n)
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.24, 0.24, 0.24)
	mat.roughness = 0.85
	return mat


static func make_doom_panel_material(plate_color: Color, seam_color: Color, rivet_color: Color, tex_size: int = 128) -> StandardMaterial3D:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGB8)
	for y in range(tex_size):
		for x in range(tex_size):
			var px := x % 32
			var py := y % 32
			var is_seam := px == 0 or py == 0 or px == 31 or py == 31
			var is_rivet := (px == 4 or px == 27) and (py == 4 or py == 27)
			var col := seam_color if is_seam else (rivet_color if is_rivet else plate_color)
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	mat.roughness = 0.42
	mat.metallic = 0.5
	return mat


static func make_hazard_stripe_material(tex_size: int = 64) -> StandardMaterial3D:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGB8)
	for y in range(tex_size):
		for x in range(tex_size):
			var stripe := ((x + y) / 10) % 2 == 0
			img.set_pixel(x, y, Color(0.95, 0.72, 0.12) if stripe else Color(0.16, 0.18, 0.20))

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	mat.roughness = 0.55
	return mat
