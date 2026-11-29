## Efeitos visuais de combate leves (ASSETS PROVISÓRIOS: malhas simples).
class_name CombatFx
extends RefCounted


static func tracer(parent: Node, from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.1:
		return
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.03, 0.03, length)
	m.mesh = box
	m.material_override = Materials.get_mat("tracer")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_position = (from + to) * 0.5
	if not from.is_equal_approx(to):
		m.look_at_from_position(m.global_position, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	_expire(m, 0.06)


static func muzzle(parent: Node, pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.3)
	l.light_energy = 3.0
	l.omni_range = 5.0
	parent.add_child(l)
	l.global_position = pos
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.12
	s.height = 0.24
	s.radial_segments = 6
	s.rings = 3
	m.mesh = s
	m.material_override = Materials.get_mat("muzzle")
	parent.add_child(m)
	m.global_position = pos
	_expire(l, 0.05)
	_expire(m, 0.05)


static func hit(parent: Node, pos: Vector3, flesh: bool) -> void:
	for i in 4:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3.ONE * 0.08
		m.mesh = b
		m.material_override = Materials.get_mat("blood" if flesh else "concrete")
		parent.add_child(m)
		m.global_position = pos
		var dir := Vector3(cos(i * 1.7), 0.8, sin(i * 1.7)) * 0.6
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", pos + dir, 0.25)
		tw.parallel().tween_property(m, "scale", Vector3.ONE * 0.1, 0.25)
		tw.tween_callback(m.queue_free)


static func _expire(n: Node, t: float) -> void:
	n.get_tree().create_timer(t).timeout.connect(n.queue_free)
