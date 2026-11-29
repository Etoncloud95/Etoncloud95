## Barramento global de sinais. Evita dependências diretas entre módulos.
extends Node

@warning_ignore_start("unused_signal")
## Ruído no mundo (tiros, passos de corrida, gritos). Zumbis escutam.
signal noise_emitted(position: Vector3, radius: float, source: Node)
signal player_damaged(amount: float)
signal player_died(player: Node)
signal enemy_killed(enemy: Node, killer: Node)
## Mensagem curta para o HUD. key = chave de tradução; args = valores para format().
signal hud_message(key: String, args: Array)
signal time_of_day_changed(hour: float, is_night: bool)
signal night_state_changed(is_night: bool)
signal item_picked(item_id: String, amount: int)
signal camera_shake(strength: float)
@warning_ignore_restore("unused_signal")


func message(key: String, args: Array = []) -> void:
	hud_message.emit(key, args)


func noise(position: Vector3, radius: float, source: Node = null) -> void:
	if radius > 0.0:
		noise_emitted.emit(position, radius, source)
