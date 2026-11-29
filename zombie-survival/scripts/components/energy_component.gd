## Energia: gasta por corrida, natação, escalada, esquiva e ataques corpo a corpo.
## Recupera naturalmente após um intervalo sem gasto (seção 7).
class_name EnergyComponent
extends Node

signal changed(current: float, maximum: float)
signal depleted

var max_energy: float = 100.0
var current: float = 100.0
var regen_per_sec: float = 14.0
var regen_delay: float = 1.2
## Multiplicador de recuperação (ex.: descanso em base aumenta).
var regen_mult: float = 1.0
var _since_use: float = 999.0


func setup(maximum: float, regen: float, delay: float) -> void:
	max_energy = maximum
	current = maximum
	regen_per_sec = regen
	regen_delay = delay
	changed.emit(current, max_energy)


func has(amount: float) -> bool:
	return current >= amount


## Gasto instantâneo. Retorna false (sem gastar) se não houver energia suficiente.
func consume(amount: float) -> bool:
	if current < amount:
		return false
	current -= amount
	_since_use = 0.0
	changed.emit(current, max_energy)
	if current <= 0.0:
		depleted.emit()
	return true


## Gasto contínuo (por segundo). Retorna false quando a energia acabou.
func drain(rate: float, delta: float) -> bool:
	_since_use = 0.0
	if current <= 0.0:
		return false
	current = maxf(current - rate * delta, 0.0)
	changed.emit(current, max_energy)
	if current <= 0.0:
		depleted.emit()
		return false
	return true


func restore(amount: float) -> float:
	var real := minf(amount, max_energy - current)
	current += real
	changed.emit(current, max_energy)
	return real


func tick(delta: float) -> void:
	_since_use += delta
	if _since_use >= regen_delay and current < max_energy:
		current = minf(current + regen_per_sec * regen_mult * delta, max_energy)
		changed.emit(current, max_energy)


func _process(delta: float) -> void:
	tick(delta)
