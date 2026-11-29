## Gera sprites pixelados (estilo 2.5D) para humanos e zumbis.
##
## ASSET PROVISÓRIO: os quadros são desenhados em código a partir de uma paleta.
## Para arte final, basta fornecer um SpriteFrames com as mesmas animações
## ("<anim>_<vista>": idle, walk, run, attack, hurt, death, climb, swim ×
## front, back, side) — veja PixelCharacter.frames_override.
class_name PixelSpriteFactory
extends RefCounted

const W := 36
const H := 36
const GROUND := 34
const VIEWS := ["front", "back", "side"]
const OUTLINE := Color("#141414")

## anim -> [fps, loop, poses]
const ANIMS := {
	"idle":   [3.0, true,  [{"bob": 0}, {"bob": 1}]],
	"walk":   [8.0, true,  [{"leg": 1.0, "arm": -1.0}, {"leg": 0.0, "bob": 1}, {"leg": -1.0, "arm": 1.0}, {"leg": 0.0, "bob": 1}]],
	"run":    [12.0, true, [{"leg": 1.6, "arm": -1.6, "lean": 1}, {"leg": 0.0, "bob": 1, "lean": 1}, {"leg": -1.6, "arm": 1.6, "lean": 1}, {"leg": 0.0, "bob": 1, "lean": 1}]],
	"attack": [12.0, false, [{"attack": 1}, {"attack": 2}, {"attack": 2}, {"attack": 0}]],
	"hurt":   [10.0, false, [{"flinch": 1, "bob": -1}, {"flinch": 1}]],
	"death":  [6.0, false, [{"flinch": 1}, {"bob": 3, "flinch": 1}, {"lying": 1}, {"lying": 1, "pool": 1}]],
	"climb":  [6.0, true,  [{"climb": 1}, {"climb": -1}]],
	"swim":   [4.0, true,  [{"swim": 1}, {"swim": -1}]],
}

static var _cache: Dictionary = {}


## kind: "human" ou "zombie". Retorna SpriteFrames compartilhado (cache).
static func get_frames(palette: Dictionary, kind: String, bulky := false) -> SpriteFrames:
	var key := "%s|%s|%s" % [kind, bulky, JSON.stringify(palette)]
	if _cache.has(key):
		return _cache[key]
	var pal := _parse_palette(palette)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim in ANIMS:
		var spec: Array = ANIMS[anim]
		for view in VIEWS:
			var name: String = "%s_%s" % [anim, view]
			frames.add_animation(name)
			frames.set_animation_speed(name, spec[0])
			frames.set_animation_loop(name, spec[1])
			for pose in spec[2]:
				var img := draw_frame(pal, kind, bulky, view, pose)
				frames.add_frame(name, ImageTexture.create_from_image(img))
	_cache[key] = frames
	return frames


## Retrato (vista frontal parada) ampliado, para a tela de seleção.
static func portrait(palette: Dictionary, kind: String, scale := 6) -> ImageTexture:
	var img := draw_frame(_parse_palette(palette), kind, false, "front", {})
	img.resize(W * scale, H * scale, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


static func _parse_palette(p: Dictionary) -> Dictionary:
	var out := {}
	for k in ["skin", "hair", "shirt", "pants", "shoes", "accent"]:
		out[k] = Color(p.get(k, "#ff00ff"))
	return out


static func draw_frame(pal: Dictionary, kind: String, bulky: bool, view: String, pose: Dictionary) -> Image:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var zombie := kind == "zombie"
	if pose.get("lying", 0):
		var standing := draw_frame(pal, kind, bulky, "side", {"flinch": 1})
		img = _lay_down(standing)
		if pose.get("pool", 0):
			var blood := Color("#5a0d0d") if not zombie else Color("#2f3d14")
			_rect(img, 6, GROUND, 24, 1, blood)
			_rect(img, 9, GROUND - 1, 16, 1, blood)
		return img
	if view == "side":
		_draw_side(img, pal, zombie, bulky, pose)
	else:
		_draw_front_back(img, pal, zombie, bulky, view == "front", pose)
	if pose.get("swim", 0):
		for y in range(23, H):
			for x in W:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	_outline(img)
	return img


static func _draw_front_back(img: Image, pal: Dictionary, zombie: bool, bulky: bool, front: bool, pose: Dictionary) -> void:
	var cx := W / 2
	var bob: int = pose.get("bob", 0)
	var tw := 14 if bulky else 10
	var x0 := cx - tw / 2
	var leg: float = pose.get("leg", 0.0)
	var arm: float = pose.get("arm", 0.0)
	var climb: float = pose.get("climb", 0.0)
	var swim: float = pose.get("swim", 0.0)
	# pernas (levantam alternadamente)
	var lift_l := int(maxf(leg, 0.0) * 2.0)
	var lift_r := int(maxf(-leg, 0.0) * 2.0)
	if climb != 0.0:
		lift_l = 3 if climb > 0 else 0
		lift_r = 0 if climb > 0 else 3
	var lw := 5 if bulky else 4
	_leg(img, cx - lw - 1, 25 + bob, 9 - lift_l, lw, pal)
	_leg(img, cx + 1, 25 + bob, 9 - lift_r, lw, pal)
	# tronco
	_rect_shaded(img, x0, 15 + bob, tw, 10, pal.shirt)
	_rect(img, x0, 24 + bob, tw, 1, pal.pants.darkened(0.2))
	if zombie:
		for p in [[2, 3], [tw - 3, 6], [4, 8], [tw - 5, 2]]:
			if p[0] < tw:
				img.set_pixel(x0 + p[0], 15 + bob + p[1], pal.accent)
		_rect(img, x0 + 1, 23 + bob, 2, 1, pal.skin)
		_rect(img, x0 + tw - 4, 22 + bob, 2, 2, pal.skin)
	elif front:
		_rect(img, cx - 1, 15 + bob, 2, 4, pal.accent)
	# braços
	var a_dy := int(round(arm * 1.5))
	var flinch: int = pose.get("flinch", 0)
	var attack: int = pose.get("attack", 0)
	for side: int in [-1, 1]:
		var ax := x0 - 3 if side < 0 else x0 + tw
		var dy: int = a_dy * side
		var length := 9
		if zombie:
			length = 6
			dy = -1
		if climb != 0.0 or swim != 0.0:
			var up: bool = (climb if climb != 0.0 else swim) * side > 0
			dy = -7 if up else -3
			length = 8
		if flinch:
			dy = -3
		if attack and side > 0:
			dy = -4 if attack == 1 else -6
			length = 7
		_rect(img, ax, 15 + bob + dy, 3, 3, pal.shirt.darkened(0.1))
		_rect(img, ax, 18 + bob + dy, 3, length - 3, pal.skin)
	# cabeça
	var hx := cx - 4 + (1 if zombie else 0)
	var hy := 6 + bob
	_rect_shaded(img, hx, hy, 8, 9, pal.skin)
	if front:
		_rect(img, hx, hy, 8, 2, pal.hair)
		_rect(img, hx, hy + 2, 1, 2, pal.hair)
		_rect(img, hx + 7, hy + 2, 1, 2, pal.hair)
		var eye := Color("#ff3b2f") if zombie else Color("#1a1a1a")
		img.set_pixel(hx + 2, hy + 4, eye)
		img.set_pixel(hx + 5, hy + 4, eye)
		if zombie:
			_rect(img, hx + 2, hy + 6, 4, 2, Color("#2a0f0f"))
			img.set_pixel(hx + 3, hy + 6, Color("#e8e0c8"))
		else:
			_rect(img, hx + 3, hy + 6, 2, 1, pal.skin.darkened(0.35))
	else:
		_rect(img, hx, hy, 8, 7, pal.hair)
		_rect(img, hx + 1, hy + 7, 6, 2, pal.skin.darkened(0.1))
		if zombie:
			img.set_pixel(hx + 2, hy + 3, pal.skin)
			img.set_pixel(hx + 5, hy + 5, pal.accent)


static func _draw_side(img: Image, pal: Dictionary, zombie: bool, bulky: bool, pose: Dictionary) -> void:
	var cx := W / 2
	var bob: int = pose.get("bob", 0)
	var lean: int = pose.get("lean", 0)
	var tw := 9 if bulky else 6
	var leg: float = pose.get("leg", 0.0)
	var arm: float = pose.get("arm", 0.0)
	var attack: int = pose.get("attack", 0)
	var flinch: int = pose.get("flinch", 0)
	var swim: float = pose.get("swim", 0.0)
	var climb: float = pose.get("climb", 0.0)
	var step := int(round(leg * 2.5))
	var lw := 4 if bulky else 3
	# perna de trás (mais escura) e da frente
	_leg(img, cx - lw / 2 - step, 25 + bob, 9, lw, pal, 0.25)
	_leg(img, cx - lw / 2 + step, 25 + bob, 9, lw, pal)
	var tx := cx - tw / 2 + lean
	# braço de trás
	var swing := int(round(arm * 2.0))
	_rect(img, tx + 1 + swing, 16 + bob, 3, 8, pal.skin.darkened(0.3))
	# tronco
	_rect_shaded(img, tx, 15 + bob, tw, 10, pal.shirt)
	_rect(img, tx, 24 + bob, tw, 1, pal.pants.darkened(0.2))
	if zombie:
		img.set_pixel(tx + 1, 18 + bob, pal.accent)
		img.set_pixel(tx + tw - 2, 21 + bob, pal.accent)
	# braço da frente
	var shoulder_y := 16 + bob
	if zombie or attack == 2 or swim != 0.0 or climb != 0.0:
		var reach := 8 if attack == 2 else 6
		var ay := shoulder_y + (-3 if (swim > 0 or climb > 0) else 0)
		_rect(img, tx + tw - 2, ay, reach, 3, pal.shirt.darkened(0.1))
		_rect(img, tx + tw - 2 + reach, ay, 2, 3, pal.skin)
	elif attack == 1:
		_rect(img, tx + 1, shoulder_y - 5, 3, 7, pal.skin)
	elif flinch:
		_rect(img, tx + tw - 2, shoulder_y - 3, 3, 6, pal.skin)
	else:
		_rect(img, tx + 2 - swing, shoulder_y, 3, 3, pal.shirt.darkened(0.1))
		_rect(img, tx + 2 - swing, shoulder_y + 3, 3, 6, pal.skin)
	# cabeça (olhando para a direita)
	var hx := cx - 3 + lean + (1 if zombie else 0)
	var hy := 6 + bob + (1 if zombie else 0)
	_rect_shaded(img, hx, hy, 7, 9, pal.skin)
	_rect(img, hx, hy, 7, 2, pal.hair)
	_rect(img, hx, hy + 2, 3, 4, pal.hair)
	img.set_pixel(hx + 5, hy + 4, Color("#ff3b2f") if zombie else Color("#1a1a1a"))
	img.set_pixel(hx + 7, hy + 5, pal.skin.darkened(0.15))
	if zombie:
		_rect(img, hx + 4, hy + 6, 3, 2, Color("#2a0f0f"))


static func _leg(img: Image, x: int, y: int, length: int, w: int, pal: Dictionary, dark := 0.0) -> void:
	length = maxi(length, 3)
	var top := y + (9 - length)
	_rect(img, x, top, w, length - 2, pal.pants.darkened(dark))
	_rect(img, x, top + length - 2, w + 1, 2, pal.shoes.darkened(dark))


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < W and yy < H:
				img.set_pixel(xx, yy, c)


## Retângulo com sombreamento em pixel (luz à esquerda, sombra à direita).
static func _rect_shaded(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	_rect(img, x, y, w, h, c)
	_rect(img, x + w - 1, y, 1, h, c.darkened(0.25))
	_rect(img, x, y, 1, h, c.lightened(0.12))


static func _outline(img: Image) -> void:
	var src := img.duplicate()
	for y in H:
		for x in W:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < W and ny < H and src.get_pixel(nx, ny).a > 0.5 and src.get_pixel(nx, ny) != OUTLINE:
					img.set_pixel(x, y, OUTLINE)
					break


## Deita o corpo (para a animação de morte), apoiado no chão.
static func _lay_down(standing: Image) -> Image:
	var rot := standing.duplicate()
	rot.rotate_90(CLOCKWISE)
	var used: Rect2i = rot.get_used_rect()
	var out := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	out.blit_rect(rot, used, Vector2i((W - used.size.x) / 2, GROUND + 1 - used.size.y))
	return out
