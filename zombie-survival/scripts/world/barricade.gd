## Barricada que bloqueia uma região até ela ser desbloqueada (seção 10).
class_name Barricade
extends StaticBody3D

@export var region_id := ""
var hint: Area3D


func _ready() -> void:
	collision_layer = 1
	add_to_group("barricades")
	Events.region_unlocked.connect(func(id): if id == region_id: open())
	if Session.world_state.is_region_unlocked(region_id):
		open.call_deferred()


func open() -> void:
	if not is_inside_tree():
		return
	queue_free()


## Interagível ao lado da barricada: explica como desbloquear.
func can_interact(_w: Node) -> bool:
	return true


func get_prompt() -> String:
	return tr("PROMPT_LOCKED") % tr(Config.world.regions.get(region_id, {}).get("name_key", region_id))


func interact(_w: Node) -> void:
	var by := String(Config.world.regions.get(region_id, {}).get("unlock_by", ""))
	Events.message("MSG_REGION_FUTURE" if by == "future" else "MSG_REGION_LOCKED_HINT")
