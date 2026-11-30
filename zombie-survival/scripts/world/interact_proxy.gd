## Área de interação que repassa para um alvo (ex.: barricada, gerador da base).
class_name InteractProxy
extends Area3D

var target: Node


static func attach(to: Node3D, radius: float, offset := Vector3(0, 0.8, 0)) -> InteractProxy:
	var p := InteractProxy.new()
	p.target = to
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = radius
	cs.shape = sp
	cs.position = offset
	p.add_child(cs)
	to.add_child(p)
	return p


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0


func can_interact(who: Node) -> bool:
	return is_instance_valid(target) and target.can_interact(who)


func get_prompt() -> String:
	return target.get_prompt() if is_instance_valid(target) else ""


func interact(who: Node) -> void:
	if is_instance_valid(target):
		target.interact(who)
