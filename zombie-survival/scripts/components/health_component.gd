## Vida reutilizável por jogador, zumbis e futuros NPCs.
class_name HealthComponent
extends Node

signal damaged(amount: float, source: Node)
signal healed(amount: float)
signal died(source: Node)
signal changed(current: float, maximum: float)

@export var max_health: float = 100.0
var current: float = 100.0
var invulnerable := false


func setup(maximum: float) -> void:
	max_health = maximum
	current = maximum
	changed.emit(current, max_health)


func is_dead() -> bool:
	return current <= 0.0


## Aplica dano e devolve o dano efetivo.
func apply_damage(amount: float, source: Node = null) -> float:
	if amount <= 0.0 or invulnerable or is_dead():
		return 0.0
	var real := minf(amount, current)
	current -= real
	damaged.emit(real, source)
	changed.emit(current, max_health)
	if current <= 0.0:
		current = 0.0
		died.emit(source)
	return real


func heal(amount: float) -> float:
	if amount <= 0.0 or is_dead():
		return 0.0
	var real := minf(amount, max_health - current)
	current += real
	if real > 0.0:
		healed.emit(real)
		changed.emit(current, max_health)
	return real


func revive(fraction: float = 1.0) -> void:
	current = max_health * clampf(fraction, 0.01, 1.0)
	changed.emit(current, max_health)
