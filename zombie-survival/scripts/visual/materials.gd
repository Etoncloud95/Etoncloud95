## Materiais do cenário em pixel art 2.5D: texturas pintadas de 64 px
## (assets/textures, geradas por tools/generate_environment_art.py), filtro
## "nearest" e projeção triplanar no espaço do mundo (densidade de pixels
## coerente com os personagens). ASSETS PROVISÓRIOS: troque os PNGs ou crie
## res://assets/materials/<id>.tres para substituir.
class_name Materials
extends RefCounted

const TEX_DIR := "res://assets/textures/"
## metros cobertos por uma repetição da textura (64 px)
const TILE_M := 2.0

## id -> [textura, cor multiplicadora, metros por repetição]
const SPECS := {
	"grass": ["grass", "#ffffff", 2.0], "grass_dark": ["grass_dark", "#ffffff", 2.0],
	"dirt": ["dirt", "#ffffff", 2.0], "sand": ["sand", "#ffffff", 2.0],
	"asphalt": ["asphalt", "#ffffff", 2.5], "road": ["road", "#ffffff", 4.0],
	"concrete": ["concrete", "#ffffff", 2.0], "brick": ["brick", "#ffffff", 1.6],
	"wood": ["wood", "#ffffff", 1.6], "wood_white": ["wood_white", "#ffffff", 1.6], "wood_red": ["wood_red", "#ffffff", 1.6],
	"roof_red": ["roof_red", "#ffffff", 1.6], "roof_gray": ["roof_gray", "#ffffff", 1.6], "roof_green": ["roof_green", "#ffffff", 1.6],
	"metal": ["metal", "#ffffff", 1.6], "rust": ["rust", "#ffffff", 1.6], "palisade": ["palisade", "#ffffff", 2.0],
	"rock": ["rock", "#ffffff", 2.0], "hay": ["hay", "#ffffff", 1.2], "leaves": ["leaves", "#ffffff", 2.0],
	"canvas": ["canvas", "#ffffff", 2.0], "bark": ["wood", "#8a7a6a", 1.0], "barricade": ["wood", "#c9b9a0", 1.2],
	"car_red": ["car_paint", "#b8463a", 2.0], "car_blue": ["car_paint", "#4f6f9e", 2.0], "car_white": ["car_paint", "#e6e2d6", 2.0],
	"glass": ["car_paint", "#26313b", 2.0], "tire": ["asphalt", "#7a7a7a", 1.0], "cloth_bag": ["canvas", "#5a7aa0", 1.0], "trim": ["wood_white", "#ffffff", 1.0],
	"paint_orange": ["car_paint", "#e0752a", 1.0], "paint_green": ["car_paint", "#3f6e3a", 1.0],
	"paint_yellow": ["car_paint", "#e8c43a", 1.0], "plastic_black": ["asphalt", "#4a4a4a", 1.0],
	"paper": ["wood_white", "#f2efe4", 1.0], "ash": ["asphalt", "#5a554f", 1.0],
	"crate_supply": ["wood", "#d8b06a", 1.0], "crate_military": ["metal", "#6f8a4a", 1.0], "crate_medical": ["wood_white", "#ffffff", 1.0],
	"snow": ["concrete", "#eef3f6", 4.0], "mountain": ["rock", "#8f9aa3", 8.0],
}

static var _cache: Dictionary = {}


static func texture(name: String) -> Texture2D:
	var path := TEX_DIR + name + ".png"
	return load(path) if ResourceLoader.exists(path) else null


static func get_mat(id: String) -> Material:
	if _cache.has(id):
		return _cache[id]
	var override := "res://assets/materials/%s.tres" % id
	if ResourceLoader.exists(override):
		_cache[id] = load(override)
		return _cache[id]
	var m := StandardMaterial3D.new()
	match id:
		"water":
			_cache[id] = water_material()
			return _cache[id]
		"lamp_glow":
			m.albedo_color = Color(1.0, 0.9, 0.6)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"tracer":
			m.albedo_color = Color(1.0, 0.85, 0.4)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"muzzle":
			m.albedo_color = Color(1.0, 0.7, 0.2)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"blood":
			m.albedo_color = Color(0.55, 0.05, 0.05)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"deposit_beam":
			m.albedo_color = Color(0.35, 0.9, 1.0, 0.45)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"core_glow":
			m.albedo_color = Color(0.4, 1.0, 0.5)
			m.emission_enabled = true
			m.emission = Color(0.2, 0.9, 0.3)
		"window_glow":
			m.albedo_color = Color(1.0, 0.82, 0.45)
			m.emission_enabled = true
			m.emission = Color(0.9, 0.6, 0.25)
		_:
			var spec: Array = SPECS.get(id, ["concrete", "#ff00ff", 2.0])
			m.albedo_texture = texture(spec[0])
			m.albedo_color = Color(spec[1])
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE / float(spec[2])
			m.roughness = 1.0
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_cache[id] = m
	return m


## Terreno: mistura pontilhada (pixel art) de grama, grama escura, terra e areia.
## Pesos nas cores dos vértices: R = terra, G = areia, B = grama escura.
static func terrain_material() -> ShaderMaterial:
	if _cache.has("_terrain"):
		return _cache["_terrain"]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D grass_tex : filter_nearest_mipmap, repeat_enable;
uniform sampler2D grass2_tex : filter_nearest_mipmap, repeat_enable;
uniform sampler2D dirt_tex : filter_nearest_mipmap, repeat_enable;
uniform sampler2D sand_tex : filter_nearest_mipmap, repeat_enable;
uniform float tile_m = 2.0;
varying vec3 wpos;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wpos.xz / tile_m;
	float th = h21(floor(uv * 64.0));
	vec3 c = texture(grass_tex, uv).rgb;
	if (COLOR.b > th) c = texture(grass2_tex, uv + vec2(0.37, 0.11)).rgb;
	if (COLOR.r > th) c = texture(dirt_tex, uv).rgb;
	if (COLOR.g > th) c = texture(sand_tex, uv).rgb;
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("grass_tex", texture("grass"))
	m.set_shader_parameter("grass2_tex", texture("grass_dark"))
	m.set_shader_parameter("dirt_tex", texture("dirt"))
	m.set_shader_parameter("sand_tex", texture("sand"))
	m.set_shader_parameter("tile_m", TILE_M)
	_cache["_terrain"] = m
	return m


## Água estilizada: textura pixelada que corre devagar + brilhos em pixels.
static func water_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert;
uniform sampler2D water_tex : filter_nearest, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wpos.xz / 3.0 + vec2(TIME * 0.015, TIME * 0.008);
	vec2 q = floor(uv * 64.0) / 64.0;
	vec3 c = texture(water_tex, q).rgb;
	float glint = step(0.985, sin(q.x * 41.0 + TIME * 1.3) * sin(q.y * 37.0 - TIME * 0.9));
	ALBEDO = c + glint * 0.35;
	ALPHA = 0.86;
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("water_tex", texture("water"))
	return m


## Material de sprite billboard (vegetação), compartilhado por textura.
static func sprite_material(sprite_name: String) -> StandardMaterial3D:
	var key := "_sprite_" + sprite_name
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/sprites/environment/%s.png" % sprite_name)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# some em pontilhado quando a câmera chega perto (não bloqueia a visão)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 2.5
	m.distance_fade_max_distance = 6.0
	_cache[key] = m
	return m
