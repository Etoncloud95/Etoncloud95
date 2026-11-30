## Barramento global de sinais. Evita dependências diretas entre módulos.
extends Node

@warning_ignore_start("unused_signal")
## Ruído no mundo (tiros, passos de corrida, gritos). Zumbis escutam.
signal noise_emitted(position: Vector3, radius: float, source: Node)
signal player_damaged(amount: float)
## Posição de quem causou o dano (indicador de direção no HUD).
signal player_hit_from(source_pos: Vector3)
signal player_died(player: Node)
signal enemy_killed(enemy: Node, killer: Node)
## Mensagem curta para o HUD. key = chave de tradução; args = valores para format().
signal hud_message(key: String, args: Array)
signal time_of_day_changed(hour: float, is_night: bool)
signal night_state_changed(is_night: bool)
signal item_picked(item_id: String, amount: int)
signal camera_shake(strength: float)
## Pede à interface para abrir a tela de recuperação de um depósito.
signal open_recovery(deposit: Node)
## Pede à interface para abrir o menu de uma base.
signal open_base(base: Node)
signal xp_gained(amount: int, reason: String)
signal location_discovered(poi_id: String)
signal region_unlocked(region_id: String)
signal mission_updated(mission_id: String)
signal mission_completed(mission_id: String)
signal horde_warning(seconds: float)
@warning_ignore_restore("unused_signal")


func message(key: String, args: Array = []) -> void:
	hud_message.emit(key, args)


func noise(position: Vector3, radius: float, source: Node = null) -> void:
	if radius > 0.0:
		noise_emitted.emit(position, radius, source)

## O jogador chegou ao objetivo final (vitória).
signal objective_reached(objective_id: String)
