## Nuvens pixel art no céu: poucos quadros grandes (billboard), sem neblina,
## andando devagar com o vento e escurecendo à noite. Custo: 1 material, ~10 quadros.
class_name CloudLayer
extends Node3D

const COUNT := 10
const RADIUS := 260.0
const SPEED := 1.6

var day_night: Node
var _mat: StandardMaterial3D
var _clouds: Array[MeshInstance3D] = []


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var textures := ["cloud_a", "cloud_b", "cloud_c"]
	var mats := {}
	for t in textures:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/sprites/environment/%s.png" % t)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.disable_fog = true
		m.disable_receive_shadows = true
		mats[t] = m
	for i in COUNT:
		var t: String = textures[i % textures.size()]
		var tex: Texture2D = mats[t].albedo_texture
		var q := QuadMesh.new()
		var k := r.randf_range(0.45, 0.7)
		q.size = Vector2(tex.get_width(), tex.get_height()) * k
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mats[t]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := r.randf() * TAU
		mi.position = Vector3(cos(a) * RADIUS * r.randf_range(0.6, 1.0), r.randf_range(85.0, 130.0), sin(a) * RADIUS * r.randf_range(0.6, 1.0))
		add_child(mi)
		_clouds.append(mi)
	_mat = null
	set_meta("materials", mats.values())


func _process(delta: float) -> void:
	var night: bool = day_night != null and day_night.is_night()
	var tint := Color(0.42, 0.46, 0.58) if night else Color(1, 1, 1)
	for m in get_meta("materials"):
		(m as StandardMaterial3D).albedo_color = (m as StandardMaterial3D).albedo_color.lerp(tint, minf(delta * 0.5, 1.0))
	for c in _clouds:
		c.position.x += SPEED * delta
		if c.position.x > RADIUS:
			c.position.x = -RADIUS
