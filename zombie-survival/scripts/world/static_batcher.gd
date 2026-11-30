## Otimização para celular: junta as malhas estáticas do cenário (caixas, telhados,
## cercas...) em UMA malha por material e por bloco do mapa. Reduz milhares de
## chamadas de desenho (e de sombra) para algumas dezenas. As colisões continuam
## nos corpos originais; só os nós visuais são substituídos.
class_name StaticBatcher
extends RefCounted

const CHUNK := 96.0


## Agrupa as MeshInstance3D sob `root`. Retorna [malhas_antes, malhas_depois].
static func batch(root: Node3D) -> Array:
	var groups := {}  # chave -> {"mat", "st", "far", "shadow"}
	var originals: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if _excluded(mi, root) or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var mat := mi.material_override
		if not (mat is StandardMaterial3D):
			continue  # terreno/água usam shaders próprios e já são malhas únicas
		var gt := mi.global_transform
		var cell := Vector2i(floori(gt.origin.x / CHUNK), floori(gt.origin.z / CHUNK))
		if not RegionDemo.BOUNDS.grow(30.0).has_point(Vector2(gt.origin.x, gt.origin.z)):
			cell = Vector2i(9999, 9999)  # cenário distante (montanhas, cidade): um lote só
		var far := mi.visibility_range_end
		var shadow := mi.cast_shadow
		var key := "%d|%d|%d|%d|%d" % [mat.get_instance_id(), cell.x, cell.y, int(far), shadow]
		if not groups.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key] = {"mat": mat, "st": st, "far": far, "shadow": shadow}
		var g: Dictionary = groups[key]
		for s in mi.mesh.get_surface_count():
			g.st.append_from(mi.mesh, s, gt)
		originals.append(mi)
	var holder := Node3D.new()
	holder.name = "StaticBatches"
	root.add_child(holder)
	for key in groups:
		var g: Dictionary = groups[key]
		var mi := MeshInstance3D.new()
		mi.mesh = g.st.commit()
		mi.material_override = g.mat
		mi.cast_shadow = g.shadow
		if g.far > 0.0:
			# a distância é medida até o centro do bloco: soma meia diagonal para os
			# objetos da borda não sumirem/aparecerem de repente perto do jogador
			mi.visibility_range_end = g.far + CHUNK * 0.71
			mi.visibility_range_end_margin = 10.0
		holder.add_child(mi)
	for mi in originals:
		mi.get_parent().remove_child(mi)
		mi.free()
	return [originals.size(), groups.size()]


## Objetos que mudam durante o jogo ficam fora (itens, base, barricadas, depósitos).
static func _excluded(n: Node, root: Node) -> bool:
	var p := n.get_parent()
	while p and p != root:
		if p is Pickup or p is Base or p is Barricade or p is DeathDeposit or p is Vegetation:
			return true
		p = p.get_parent()
	return false
