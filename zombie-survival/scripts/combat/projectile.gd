## Projétil visível das armas de munição infinita (flecha, virote, pedra).
## O alvo é decidido no disparo (mesma mira das armas de fogo); o dano só é
## aplicado quando o projétil chega.
class_name Projectile
extends Node3D

const KINDS := {
	"arrow": {"speed": 45.0, "len": 0.75, "color": "#8a6a44", "tip": "#c8c8c8"},
	"bolt": {"speed": 55.0, "len": 0.5, "color": "#5a4a3a", "tip": "#d0d0d0"},
	"stone": {"speed": 34.0, "len": 0.0, "color": "#8c8c86", "tip": "#8c8c86"},
}

var target_pos: Vector3
var collider: Object
var damage := 0.0
var source: Node
var speed := 45.0
var _arc := 0.0
var _total := 1.0
var _start: Vector3


static func fire(parent: Node, kind: String, from: Vector3, to: Vector3, hit: Object, dmg: float, who: Node) -> Projectile:
	var k: Dictionary = KINDS.get(kind, KINDS.arrow)
	var p := Projectile.new()
	p.target_pos = to
	p.collider = hit
	p.damage = dmg
	p.source = who
	p.speed = float(k.speed)
	parent.add_child(p)
	p.global_position = from
	p._start = from
	p._total = maxf(from.distance_to(to), 0.1)
	p._arc = 0.0 if kind != "stone" else minf(p._total * 0.04, 1.0)
	p._build(k)
	return p


func _build(k: Dictionary) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(k.color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if float(k.len) > 0.0:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.035, float(k.len))
		mi.mesh = bm
		mi.material_override = m
		add_child(mi)
		var tip := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.07, 0.07, 0.1)
		tip.mesh = tm
		var t2 := StandardMaterial3D.new()
		t2.albedo_color = Color(k.tip)
		t2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tip.material_override = t2
		tip.position.z = -float(k.len) / 2.0
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tip)
	else:
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		sm.radial_segments = 6
		sm.rings = 3
		mi.mesh = sm
		mi.material_override = m
		add_child(mi)
	_face(target_pos - global_position)


func _face(dir: Vector3) -> void:
	if dir.length() > 0.01:
		look_at(global_position + dir, Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	var to := target_pos - global_position
	var step := speed * delta
	if to.length() <= step:
		_arrive()
		return
	var prev := global_position
	global_position += to.normalized() * step
	# arco leve da pedra
	if _arc > 0.0:
		var t := 1.0 - (target_pos - global_position).length() / _total
		global_position.y += sin(t * PI) * _arc * step / _total * 2.0
	_face(global_position - prev)


func _arrive() -> void:
	global_position = target_pos
	var world := get_parent()
	if collider and is_instance_valid(collider) and collider.has_method("take_damage") \
			and (not collider.has_method("is_alive") or collider.is_alive()):
		collider.take_damage(damage, source if is_instance_valid(source) else null, target_pos)
		CombatFx.hit(world, target_pos, true)
		Audio.play("arrow_hit", target_pos)
	else:
		CombatFx.hit(world, target_pos, false)
	queue_free()
