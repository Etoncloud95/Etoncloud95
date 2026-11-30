## Superfície escalável (escada, muro baixo). climb_normal aponta PARA FORA da parede.
## O jogador escala ao empurrar o joystick contra a parede dentro desta área;
## ao sair pelo topo recebe um impulso para subir na borda.
class_name ClimbArea
extends Area3D

@export var climb_normal := Vector3.BACK


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	body_entered.connect(func(b): if b.has_method("enter_climb"): b.enter_climb(self))
	body_exited.connect(func(b): if b.has_method("exit_climb"): b.exit_climb(self))


func get_climb_normal() -> Vector3:
	return (global_transform.basis * climb_normal).normalized()
