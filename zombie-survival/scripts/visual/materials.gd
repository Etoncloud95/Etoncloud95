## Materiais cartunescos com texturas pixeladas procedurais (ASSETS PROVISÓRIOS).
## Para substituir, coloque res://assets/materials/<id>.tres (StandardMaterial3D):
## ele terá prioridade sobre o material gerado.
class_name Materials
extends RefCounted

const TEX := 16

## id -> [cor base, cor variação, padrão, escala UV (por metro)]
const SPECS := {
	"grass":    ["#5d8c3e", "#4b7532", "noise", 0.35],
	"dirt":     ["#8a6a45", "#735636", "noise", 0.4],
	"sand":     ["#d6c38b", "#c4ae74", "noise", 0.4],
	"asphalt":  ["#4a4a4f", "#3e3e43", "noise", 0.3],
	"concrete": ["#9c9a93", "#8a8881", "noise", 0.5],
	"brick":    ["#a5523a", "#7d3b2a", "brick", 0.6],
	"wood":     ["#8b5a2b", "#6e4520", "planks", 0.6],
	"roof":     ["#5a3a3a", "#472b2b", "planks", 0.8],
	"metal":    ["#7d8790", "#626b73", "noise", 0.6],
	"rust":     ["#8a4b2a", "#6b3a20", "noise", 0.7],
	"leaves":   ["#3f7a34", "#2f5f27", "noise", 0.8],
	"bark":     ["#5c4030", "#4a3326", "planks", 1.0],
	"rock":     ["#7a7a74", "#62625c", "noise", 0.6],
	"car_red":  ["#8a2d22", "#6b2219", "noise", 0.5],
	"car_blue": ["#2d4f7a", "#223d5f", "noise", 0.5],
	"glass":    ["#2a3b45", "#22313a", "noise", 1.0],
	"cloth_bag": ["#4a6b8a", "#3a5570", "planks", 2.0],
	"barricade": ["#6b4a2b", "#4f361f", "planks", 0.8],
}

static var _cache: Dictionary = {}


static func get_mat(id: String) -> Material:
	if _cache.has(id):
		return _cache[id]
	var override := "res://assets/materials/%s.tres" % id
	if ResourceLoader.exists(override):
		_cache[id] = load(override)
		return _cache[id]
	var m: StandardMaterial3D
	if id == "water":
		m = StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.45, 0.6, 0.7)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		m.metallic_specular = 0.8
	elif id == "lamp_glow":
		m = StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.9, 0.6)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif id == "tracer":
		m = StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.85, 0.4)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif id == "muzzle":
		m = StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.7, 0.2)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif id == "deposit_beam":
		m = StandardMaterial3D.new()
		m.albedo_color = Color(0.35, 0.9, 1.0, 0.45)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif id == "core_glow":
		m = StandardMaterial3D.new()
		m.albedo_color = Color(0.4, 1.0, 0.5)
		m.emission_enabled = true
		m.emission = Color(0.2, 0.9, 0.3)
	elif id == "blood":
		m = StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.05, 0.05)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		var spec: Array = SPECS.get(id, ["#ff00ff", "#aa00aa", "noise", 1.0])
		m = StandardMaterial3D.new()
		m.albedo_texture = _texture(id, Color(spec[0]), Color(spec[1]), spec[2])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * float(spec[3])
		m.roughness = 1.0
	_cache[id] = m
	return m


static func _texture(id: String, a: Color, b: Color, pattern: String) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var img := Image.create_empty(TEX, TEX, false, Image.FORMAT_RGB8)
	for y in TEX:
		for x in TEX:
			var c := a
			match pattern:
				"noise":
					if rng.randf() < 0.3:
						c = b
					elif rng.randf() < 0.08:
						c = a.lightened(0.12)
				"brick":
					var row := y / 4
					var off := 4 if row % 2 else 0
					if y % 4 == 3 or (x + off) % 8 == 7:
						c = Color("#cfc6b8").darkened(0.3)
					elif rng.randf() < 0.2:
						c = b
				"planks":
					if y % 4 == 3:
						c = b.darkened(0.25)
					elif rng.randf() < 0.25:
						c = b
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
