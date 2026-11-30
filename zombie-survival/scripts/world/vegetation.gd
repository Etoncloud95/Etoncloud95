## Vegetação em sprites pixel art (billboard) otimizada para celular:
## - todos os sprites num ATLAS único (montado ao carregar) e um shader que
##   recorta o sprite de cada instância (INSTANCE_CUSTOM);
## - um MultiMesh por bloco de 96 m para plantas altas (com sombra) e outro para
##   plantas baixas (sem sombra, distância menor): ~2 chamadas de desenho por bloco;
## - desvanece planta a planta com a distância (sem "pipocar" blocos inteiros);
## - a planta entre a câmera e o jogador fica semitransparente (não some toda).
## Árvores ganham um tronco com colisão.
class_name Vegetation
extends Node3D

const CHUNK := 96.0
const SPRITES := ["pine_a", "pine_b", "pine_snow", "tree_round", "tree_autumn", "tree_dead", "tree_oak", "tree_birch",
	"bush", "bush_berry", "fern", "rock_a", "rock_b", "stump", "log", "crop", "tuft_a", "tuft_b", "tuft_flowers", "flowers_purple"]

static var _atlas: ImageTexture
static var _regions: Dictionary = {}  # sprite -> Rect2 (UV normalizado)
static var _px_size: Dictionary = {}  # sprite -> Vector2i (px)
static var _materials: Dictionary = {}

## chunk -> {"tall": [[Transform3D, Color]], "short": [...]}
var _items: Dictionary = {}
var view_distance := 90.0
var count := 0
## Pontos (x, z) e raio sem vegetação (ex.: locais do acidente de início).
var exclusions: Array[Vector2] = []
var exclusion_radius := 9.0


static func _build_atlas() -> void:
	if _atlas:
		return
	var imgs := {}
	var total_w := 0
	var max_h := 0
	for s in SPRITES:
		var img: Image = load("res://assets/sprites/environment/%s.png" % s).get_image()
		img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		imgs[s] = img
		total_w += img.get_width() + 2
		max_h = maxi(max_h, img.get_height())
	var atlas := Image.create_empty(total_w, max_h, false, Image.FORMAT_RGBA8)
	var x := 0
	for s in SPRITES:
		var img: Image = imgs[s]
		atlas.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, 0))
		_regions[s] = Rect2(float(x) / total_w, 0.0, float(img.get_width()) / total_w, float(img.get_height()) / max_h)
		_px_size[s] = img.get_size()
		x += img.get_width() + 2
	_atlas = ImageTexture.create_from_image(atlas)


static func _material(tall: bool) -> ShaderMaterial:
	var key := "tall" if tall else "short"
	if _materials.has(key):
		return _materials[key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, skip_vertex_transform;
uniform sampler2D atlas : source_color, filter_nearest;
// posição da câmera e do jogador (atualizadas pelo GameWorld a cada quadro)
uniform vec3 cam_pos = vec3(0.0);
uniform vec3 player_pos = vec3(0.0);
uniform float far_start = 70.0;
uniform float far_end = 90.0;
uniform float occlude_radius = 2.2;
// posição do jogador na tela (0..1) e raio do "buraco" de visão (fração da altura)
uniform vec2 player_uv = vec2(0.5, 0.6);
uniform float hole_radius = 0.16;
uniform float aspect = 1.777;
varying vec4 region;
varying float keep;
varying float occluder;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	region = INSTANCE_CUSTOM;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	right = normalize(vec3(right.x, 0.0, right.z) + vec3(1e-5, 0.0, 0.0));
	// some aos poucos com a distância (planta a planta, não o bloco inteiro)
	float d = length(origin.xz - cam_pos.xz);
	keep = clamp((far_end - d) / max(far_end - far_start, 0.01), 0.0, 1.0);
	// planta entre a câmera e o jogador fica transparente (não esconde o personagem)
	vec2 a = cam_pos.xz;
	vec2 ab = player_pos.xz - a;
	float t = dot(origin.xz - a, ab) / max(dot(ab, ab), 0.01);
	float lat = length(origin.xz - (a + ab * clamp(t, 0.0, 1.0)));
	occluder = (t > 0.0 && t < 0.92 && lat < occlude_radius * sx) ? 1.0 : 0.0;
	// colada na câmera e tapando o jogador: some aos poucos (não enche a tela)
	if (occluder > 0.5) {
		keep *= clamp((d - 2.0) / 3.5, 0.0, 1.0);
	}
	vec3 world = origin + right * VERTEX.x * sx + vec3(0.0, 1.0, 0.0) * VERTEX.y * sy;
	if (keep <= 0.0) {
		world = origin;  // longe demais: triângulo degenerado (não custa pixels)
	}
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	vec3 to_cam = normalize(vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z) + vec3(1e-5, 0.0, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(to_cam, 0.0)).xyz);
	UV = region.xy + vec2(UV.x, UV.y) * region.zw;
}
void fragment() {
	vec4 c = texture(atlas, UV);
	if (c.a < 0.5) discard;
	if (keep < 0.999 && keep < h21(floor(FRAGCOORD.xy))) discard;
	if (occluder > 0.5) {
		// buraco redondo ao redor do jogador (borda pontilhada), resto da planta normal
		vec2 d = (SCREEN_UV - player_uv) * vec2(aspect, 1.0);
		float r = length(d) / hole_radius;
		if (r < 1.0 && (r < 0.8 || h21(floor(FRAGCOORD.xy)) > (r - 0.8) * 5.0)) discard;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("atlas", _atlas)
	if not tall:
		m.set_shader_parameter("occlude_radius", 0.0)
	_materials[key] = m
	return m


## Atualiza câmera/jogador nos materiais (transparência de quem tapa o jogador
## e desvanecimento por distância). Chamado pelo GameWorld a cada quadro.
static func update_view(cam: Vector3, player: Vector3, player_uv := Vector2(0.5, 0.6), aspect := 1.777) -> void:
	for m in _materials.values():
		m.set_shader_parameter("cam_pos", cam)
		m.set_shader_parameter("player_pos", player)
		m.set_shader_parameter("player_uv", player_uv)
		m.set_shader_parameter("aspect", aspect)


func add(sprite_name: String, pos: Vector3, height_m: float, trunk_radius := 0.0, scale_factor := 1.0) -> void:
	for e in exclusions:
		if e.distance_to(Vector2(pos.x, pos.z)) < exclusion_radius * (1.0 if height_m > 2.0 else 0.6):
			return
	_build_atlas()
	var px: Vector2i = _px_size[sprite_name]
	var h := height_m * scale_factor
	var w := h * float(px.x) / float(px.y)
	var key := Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))
	if not _items.has(key):
		_items[key] = {"tall": [], "short": []}
	var r: Rect2 = _regions[sprite_name]
	var bucket := "tall" if height_m > 2.0 else "short"
	_items[key][bucket].append([Transform3D(Basis.from_scale(Vector3(w, h, 1.0)), pos), Color(r.position.x, r.position.y, r.size.x, r.size.y)])
	count += 1
	if trunk_radius > 0.0:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = trunk_radius * scale_factor
		cyl.height = 3.0
		cs.shape = cyl
		cs.position.y = 1.5
		body.add_child(cs)
		add_child(body)
		body.position = pos


func build() -> void:
	for t in [true, false]:
		var m := _material(t)
		var far := view_distance * (1.0 if t else 0.5)
		m.set_shader_parameter("far_end", far)
		m.set_shader_parameter("far_start", far * 0.75)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0, 0.5 - 0.02, 0)
	for key in _items:
		for bucket in ["tall", "short"]:
			var xs: Array = _items[key][bucket]
			if xs.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = quad
			mm.instance_count = xs.size()
			for i in xs.size():
				mm.set_instance_transform(i, xs[i][0])
				mm.set_instance_custom_data(i, xs[i][1])
			# a caixa de culling precisa considerar o billboard (gira com a câmera)
			var aabb := mm.get_aabb()
			mm.custom_aabb = aabb.grow(4.0)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = _material(bucket == "tall")
			# sem corte por bloco (fazia o bloco inteiro aparecer/sumir): o shader
			# desvanece planta a planta; o corte do bloco só acontece bem depois
			mmi.visibility_range_end = view_distance * (1.0 if bucket == "tall" else 0.5) + CHUNK * 0.75
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bucket == "tall" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)
