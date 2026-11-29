## Volume de água nadável. surface_y = altura global da superfície.
class_name WaterArea
extends Area3D

var surface_y := 0.0


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	monitoring = true
	body_entered.connect(func(b): if b.has_method("enter_water"): b.enter_water(self))
	body_exited.connect(func(b): if b.has_method("exit_water"): b.exit_water(self))
