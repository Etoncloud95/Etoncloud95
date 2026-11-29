## Pré-calcula o navmesh da Planície Central e salva em data/navmesh_central.res,
## para o celular não precisar calcular ao carregar.
## Uso: godot --headless --path . res://scenes/tests/bake_navmesh.tscn
## Rode de novo (e aumente RegionDemo.LAYOUT_VERSION) sempre que o layout mudar.
extends Node


func _ready() -> void:
	Session.new_game("marcos", "normal")
	var w: GameWorld = load("res://scenes/world/demo_region.tscn").instantiate()
	w.with_ui = false
	w.dynamic_spawns = false
	w.spawn_fixed = false
	w.autosave = false
	w.use_prebaked_navmesh = false
	add_child(w)
	var nm: NavigationMesh = w.nav_region.navigation_mesh
	nm.set_meta("layout_version", RegionDemo.LAYOUT_VERSION)
	var err := ResourceSaver.save(nm, GameWorld.NAVMESH_PATH, ResourceSaver.FLAG_COMPRESS)
	print("navmesh: %d polígonos, versão %d, salvo=%s" % [nm.get_polygon_count(), RegionDemo.LAYOUT_VERSION, err == OK])
	get_tree().quit(0 if err == OK else 1)
