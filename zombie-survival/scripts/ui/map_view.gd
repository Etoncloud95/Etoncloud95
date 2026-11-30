## Desenha o mapa da região (minimapa centrado no jogador ou mapa completo).
## Marcadores: jogador, base, depósitos de morte, locais (descobertos / "?"),
## área bloqueada, chefe e zumbis próximos (só no minimapa).
class_name MapView
extends Control

var world: Node  # GameWorld
var full := false
## Metros visíveis do centro até a borda no minimapa.
var mini_range := 45.0
## Ilustração do mapa do mundo (assets/ui/world_map.jpg) usada no mapa completo.
var world_map_tex: Texture2D = preload("res://assets/ui/world_map.jpg")
## Âncoras: mundo (x, z) -> pixel na ilustração (1024x765). Base Segura, ponte oeste,
## ponte leste e rio sul alinhados ao desenho (aproximado; o desenho é artístico).
const IMG_ORIGIN := Vector2(500, 382)
const IMG_SCALE := Vector2(1.64, 1.07)
const WORLD_ORIGIN := Vector2(8, -10)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Imagem do mapa estático (desenhada uma vez): 1 pixel = 1 metro.
const STATIC_RECT := Rect2(-150, -160, 300, 320)
static var _static_tex: ImageTexture
static var _static_owner: Object
var _redraw_left := 0.0


## Rasteriza as formas da região numa imagem (uma vez por região carregada).
func _ensure_static() -> void:
	if _static_tex and _static_owner == world.region:
		return
	var img := Image.create_empty(int(STATIC_RECT.size.x), int(STATIC_RECT.size.y), false, Image.FORMAT_RGBA8)
	img.fill(Color(0.05, 0.07, 0.05))
	for sh in world.region.map_shapes:
		if sh.has("rect"):
			var r: Rect2 = sh.rect
			var ri := Rect2i(Vector2i(r.position - STATIC_RECT.position), Vector2i(r.size.ceil())).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			if ri.size.x > 0 and ri.size.y > 0:
				img.fill_rect(ri, sh.color)
		elif sh.radius > 0.0:
			var c: Vector2 = sh.dot - STATIC_RECT.position
			var rad := int(ceil(sh.radius))
			for y in range(-rad, rad + 1):
				for x in range(-rad, rad + 1):
					var p := Vector2i(int(c.x) + x, int(c.y) + y)
					if x * x + y * y <= rad * rad and p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
						img.set_pixelv(p, sh.color)
	_static_tex = ImageTexture.create_from_image(img)
	_static_owner = world.region


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = 0.066  # ~15 vezes por segundo bastam para o mapa
		queue_redraw()


func _scale() -> float:
	return minf(size.x, size.y) / (mini_range * 2.0)


## Retângulo onde a ilustração é desenhada (proporção preservada).
func _img_rect() -> Rect2:
	var ts := world_map_tex.get_size()
	var k := minf(size.x / ts.x, size.y / ts.y)
	var s2 := ts * k
	return Rect2((size - s2) / 2.0, s2)


func _center() -> Vector2:
	if full or world == null or world.player == null:
		return Vector2.ZERO
	return Vector2(world.player.global_position.x, world.player.global_position.z)


## Mundo (x, z) -> coordenadas locais do controle.
func to_local_map(p: Vector2) -> Vector2:
	if full:
		var r := _img_rect()
		var img_px := IMG_ORIGIN + (p - WORLD_ORIGIN) * IMG_SCALE
		return r.position + img_px * (r.size.x / world_map_tex.get_size().x)
	return size / 2.0 + (p - _center()) * _scale()


func _draw() -> void:
	if world == null or world.region == null:
		return
	var sc := _scale()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.05, 0.85))
	if full:
		draw_texture_rect(world_map_tex, _img_rect(), false)
		# contorno da área explorável atual
		var b := RegionDemo.BOUNDS
		var a := to_local_map(b.position)
		var c := to_local_map(b.end)
		draw_rect(Rect2(a, c - a), Color(1, 1, 0.6, 0.9), false, 2.0)
	else:
		# um único desenho: recorte da imagem estática ao redor do jogador
		_ensure_static()
		var c := _center()
		var half := size / 2.0 / sc
		var src := Rect2(c - half - STATIC_RECT.position, half * 2.0)
		draw_texture_rect_region(_static_tex, Rect2(Vector2.ZERO, size), src)
	var font := ThemeDB.fallback_font
	var fs := 18 if full else 12
	# área bloqueada
	var ws: WorldState = Session.world_state
	for la in world.region.locked_areas:
		if ws.is_region_unlocked(la.region):
			continue
		var e: Rect2 = la.rect
		var p0 := to_local_map(e.position)
		var rr := Rect2(p0, to_local_map(e.end) - p0)
		draw_rect(rr, Color(0.8, 0.1, 0.1, 0.35))
		draw_rect(rr, Color(0.9, 0.2, 0.2), false, 2.0)
	# locais
	for id in world.region.pois:
		var p3: Vector3 = world.region.pois[id]
		var lp := to_local_map(Vector2(p3.x, p3.z))
		if ws.is_discovered(id):
			draw_circle(lp, 5.0, Color(1, 0.9, 0.4))
			if full:
				var name_txt := tr(Config.world.pois[id].name_key)
				draw_string_outline(font, lp + Vector2(8, 6), name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
				draw_string(font, lp + Vector2(8, 6), name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		else:
			draw_string_outline(font, lp + Vector2(-4, 6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 4, 4, Color.BLACK)
			draw_string(font, lp + Vector2(-4, 6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 4, Color(1, 1, 1, 0.8))
	# bases
	for b in world.get_tree().get_nodes_in_group("bases"):
		var bp := to_local_map(Vector2(b.global_position.x, b.global_position.z))
		var col := Color(0.3, 1.0, 0.4) if b.is_active() else Color(0.6, 0.6, 0.6)
		draw_rect(Rect2(bp - Vector2(7, 7), Vector2(14, 14)), col)
		draw_rect(Rect2(bp - Vector2(7, 7), Vector2(14, 14)), Color.BLACK, false, 2.0)
	# depósitos de morte
	for d in world.get_tree().get_nodes_in_group("deposits"):
		var dp := to_local_map(Vector2(d.global_position.x, d.global_position.z))
		draw_circle(dp, 7.0, Color(0.3, 0.9, 1.0))
		draw_arc(dp, 7.0, 0, TAU, 16, Color.BLACK, 2.0)
		if full:
			draw_string(font, dp + Vector2(10, 6), "#%d" % d.death_number, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.3, 0.9, 1.0))
	# zumbis próximos (minimapa) e chefe (sempre)
	if world.spawner:
		for z in world.spawner.active:
			if not z.is_alive():
				continue
			var boss: bool = z.def.get("category") == "boss"
			if not full or boss:
				var zp := to_local_map(Vector2(z.global_position.x, z.global_position.z))
				if Rect2(Vector2.ZERO, size).has_point(zp):
					draw_circle(zp, 6.0 if boss else 3.0, Color(0.9, 0.15, 0.1))
	# objetivo final: ponto amarelo pulsando (na borda do minimapa se estiver longe)
	var op: Variant = world.objective_position() if world.has_method("objective_position") else null
	if op is Vector3:
		var o2 := to_local_map(Vector2(op.x, op.z))
		var inside := Rect2(Vector2(10, 10), size - Vector2(20, 20)).has_point(o2)
		if not inside and not full:
			var c0 := size / 2.0
			var d := o2 - c0
			var k := minf((size.x / 2.0 - 10.0) / maxf(absf(d.x), 0.01), (size.y / 2.0 - 10.0) / maxf(absf(d.y), 0.01))
			o2 = c0 + d * minf(k, 1.0)
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
		var rr := (10.0 if full else 6.5) + pulse * 2.0
		draw_circle(o2, rr + 2.5, Color.BLACK)
		draw_circle(o2, rr, Color(1.0, 0.85, 0.1))
		draw_string(font, o2 + Vector2(-3.5, 5.5) * (1.4 if full else 1.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if full else 13, Color.BLACK)
		if full:
			var oname := tr("OBJ_" + Session.world_state.objective)
			draw_string_outline(font, o2 + Vector2(16, 6), oname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 2, 5, Color.BLACK)
			draw_string(font, o2 + Vector2(16, 6), oname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 2, Color(1.0, 0.88, 0.25))
	# jogador (seta)
	var pl: Node3D = world.player
	var pp := to_local_map(Vector2(pl.global_position.x, pl.global_position.z))
	var f := -pl.global_transform.basis.z
	var dir := Vector2(f.x, f.z).normalized()
	var side := Vector2(-dir.y, dir.x)
	var s := 9.0 if full else 7.0
	draw_colored_polygon(PackedVector2Array([pp + dir * s * 1.4, pp - dir * s + side * s, pp - dir * s * 0.4, pp - dir * s - side * s]), Color.WHITE)
	draw_polyline(PackedVector2Array([pp + dir * s * 1.4, pp - dir * s + side * s, pp - dir * s * 0.4, pp - dir * s - side * s, pp + dir * s * 1.4]), Color.BLACK, 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.ACCENT.darkened(0.3), false, 3.0)
