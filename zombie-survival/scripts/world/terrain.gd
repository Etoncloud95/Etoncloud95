## Terreno suave (não em blocos): malha contínua gerada de uma função de altura,
## com mistura pontilhada de texturas pelas cores dos vértices e colisão por
## HeightMapShape3D (leve para celular). Funções fornecidas pela região.
class_name Terrain
extends Node3D

var height_fn: Callable  # (x, z) -> altura
var color_fn: Callable   # (x, z, h) -> Color (R terra, G areia, B grama escura)
var rect := Rect2(-130, -140, 260, 290)  # x, z, largura, profundidade
var step := 2.0
var boxes := 0  # nº de caixas de colisão geradas (diagnóstico)


func build() -> void:
	var nx := int(rect.size.x / step) + 1
	var nz := int(rect.size.y / step) + 1
	var heights := PackedFloat32Array()
	heights.resize(nx * nz)
	for j in nz:
		for i in nx:
			heights[j * nx + i] = height_fn.call(rect.position.x + i * step, rect.position.y + j * step)
	# malha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz:
		for i in nx:
			var x := rect.position.x + i * step
			var z := rect.position.y + j * step
			var h := heights[j * nx + i]
			st.set_color(color_fn.call(x, z, h))
			st.set_uv(Vector2(x, z) / step)
			st.add_vertex(Vector3(x, h, z))
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			var b := a + 1
			var c := a + nx
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "TerrainMesh"
	mi.mesh = st.commit()
	mi.material_override = Materials.terrain_material()
	add_child(mi)
	_build_collision(heights, nx, nz)


## Colisão otimizada para celular: áreas planas viram poucas caixas mescladas
## (cápsula × caixa é barato) e só o relevo (rios, lago, colinas) usa malha.
func _build_collision(heights: PackedFloat32Array, nx: int, nz: int) -> void:
	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	body.collision_layer = 1
	add_child(body)
	var cw := nx - 1
	var ch := nz - 1
	var flat := PackedByteArray()
	flat.resize(cw * ch)
	for j in ch:
		for i in cw:
			var a := j * nx + i
			flat[j * cw + i] = 1 if (is_zero_approx(heights[a]) and is_zero_approx(heights[a + 1]) and is_zero_approx(heights[a + nx]) and is_zero_approx(heights[a + nx + 1])) else 0
	var used := PackedByteArray()
	used.resize(cw * ch)
	boxes = 0
	for j in ch:
		for i in cw:
			if flat[j * cw + i] == 0 or used[j * cw + i] == 1:
				continue
			var w := 1
			while i + w < cw and flat[j * cw + i + w] == 1 and used[j * cw + i + w] == 0:
				w += 1
			var h := 1
			var grow := true
			while grow and j + h < ch:
				for k in w:
					if flat[(j + h) * cw + i + k] == 0 or used[(j + h) * cw + i + k] == 1:
						grow = false
						break
				if grow:
					h += 1
			for jj in h:
				for ii in w:
					used[(j + jj) * cw + i + ii] = 1
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(w * step, 1.0, h * step)
			cs.shape = bs
			cs.position = Vector3(rect.position.x + (i + w / 2.0) * step, -0.5, rect.position.y + (j + h / 2.0) * step)
			body.add_child(cs)
			boxes += 1
	# relevo: triângulos das células não planas
	var faces := PackedVector3Array()
	for j in ch:
		for i in cw:
			if flat[j * cw + i] == 1:
				continue
			var a := j * nx + i
			var p00 := Vector3(rect.position.x + i * step, heights[a], rect.position.y + j * step)
			var p10 := Vector3(p00.x + step, heights[a + 1], p00.z)
			var p01 := Vector3(p00.x, heights[a + nx], p00.z + step)
			var p11 := Vector3(p00.x + step, heights[a + nx + 1], p00.z + step)
			faces.append_array([p00, p10, p01, p10, p11, p01])
	if faces.size() > 0:
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var cs2 := CollisionShape3D.new()
		cs2.shape = shape
		body.add_child(cs2)
