## Vegetação em sprites pixel art (billboard) desenhada com MultiMesh por bloco
## do mapa: poucas chamadas de desenho e corte por distância (seção 26).
## Árvores ganham um tronco com colisão.
class_name Vegetation
extends Node3D

const CHUNK := 48.0

## sprite -> chunk -> Array[Transform3D]
var _items: Dictionary = {}
var _sizes: Dictionary = {}  # sprite -> Vector2 (largura, altura em m)
var view_distance := 90.0
var count := 0


func add(sprite_name: String, pos: Vector3, height_m: float, trunk_radius := 0.0, scale_factor := 1.0) -> void:
	if not _sizes.has(sprite_name):
		var tex: Texture2D = load("res://assets/sprites/environment/%s.png" % sprite_name)
		var aspect := float(tex.get_width()) / float(tex.get_height())
		_sizes[sprite_name] = Vector2(height_m * aspect, height_m)
	var s: float = scale_factor * height_m / _sizes[sprite_name].y
	var key := Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))
	if not _items.has(sprite_name):
		_items[sprite_name] = {}
	if not _items[sprite_name].has(key):
		_items[sprite_name][key] = []
	_items[sprite_name][key].append(Transform3D(Basis.from_scale(Vector3.ONE * s), pos))
	count += 1
	if trunk_radius > 0.0:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = trunk_radius * s
		cyl.height = 3.0
		cs.shape = cyl
		cs.position.y = 1.5
		body.add_child(cs)
		add_child(body)
		body.position = pos


func build() -> void:
	for sprite_name in _items:
		var size: Vector2 = _sizes[sprite_name]
		var quad := QuadMesh.new()
		quad.size = size
		quad.center_offset = Vector3(0, size.y / 2.0 - 0.05, 0)
		var mat := Materials.sprite_material(sprite_name)
		for key in _items[sprite_name]:
			var xs: Array = _items[sprite_name][key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = quad
			mm.instance_count = xs.size()
			for i in xs.size():
				mm.set_instance_transform(i, xs[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = mat
			mmi.visibility_range_end = view_distance * (1.0 if size.y > 2.0 else 0.45)
			mmi.visibility_range_end_margin = 6.0
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if size.y > 2.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)
