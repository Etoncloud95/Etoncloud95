## Ponto de interesse: ao entrar pela primeira vez, o local é descoberto (XP).
class_name PointOfInterest
extends Area3D

@export var poi_id := ""
@export var radius := 6.0


func _ready() -> void:
	add_to_group("pois")
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = radius
	cs.shape = sp
	add_child(cs)
	body_entered.connect(_on_body)


func display_name() -> String:
	return tr(Config.world.pois.get(poi_id, {}).get("name_key", poi_id))


func _on_body(b: Node) -> void:
	if b.is_in_group("player") and Session.world_state.discover(poi_id):
		var xp := int(Config.progression.xp.discover_location)
		Session.progression.add_xp(xp)
		Events.xp_gained.emit(xp, "discover")
		Events.location_discovered.emit(poi_id)
		Events.message("MSG_DISCOVERED", [display_name(), xp])
