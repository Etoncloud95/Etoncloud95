## Seleção de alvo para a mira automática (seção 9).
class_name AutoAim
extends RefCounted


## Escolhe o melhor alvo dentro do cone, com linha de visão livre.
## Pontuação favorece alvos próximos e centralizados.
static func find_target(origin: Vector3, forward: Vector3, max_range: float, cone_deg: float,
		candidates: Array, space: PhysicsDirectSpaceState3D, exclude: Array = []) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	var fwd := Vector3(forward.x, 0.0, forward.z).normalized()
	var half := deg_to_rad(cone_deg) * 0.5
	for c in candidates:
		if not is_instance_valid(c) or not c.is_inside_tree() or not c.has_method("is_alive") or not c.is_alive():
			continue
		var to: Vector3 = aim_point(c) - origin
		var dist := to.length()
		if dist > max_range or dist < 0.05:
			continue
		var flat := Vector3(to.x, 0.0, to.z).normalized()
		var ang := fwd.angle_to(flat)
		if ang > half:
			continue
		if space and not has_line_of_sight(space, origin, aim_point(c), exclude + [c]):
			continue
		var score := dist * (1.0 + 2.0 * ang / maxf(half, 0.01))
		if score < best_score:
			best_score = score
			best = c
	return best


static func aim_point(target: Node3D) -> Vector3:
	if target.has_method("get_aim_point"):
		return target.get_aim_point()
	return target.global_position + Vector3(0, 1.0, 0)


static func has_line_of_sight(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)  # só "world" bloqueia
	var rids: Array[RID] = []
	for e in exclude:
		if e is CollisionObject3D:
			rids.append(e.get_rid())
	q.exclude = rids
	return space.intersect_ray(q).is_empty()
