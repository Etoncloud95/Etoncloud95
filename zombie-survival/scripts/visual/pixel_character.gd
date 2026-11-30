## Representação visual pixelada (sprite com billboard) de um personagem 3D.
## Escolhe a vista (frente / costas / lado) a partir da direção do personagem
## em relação à câmera, preservando o efeito 2.5D.
class_name PixelCharacter
extends Node3D


## Opcional: SpriteFrames final (arte definitiva) substitui o gerado.
@export var frames_override: SpriteFrames

var sprite: AnimatedSprite3D
var state := "idle"
## Direção para onde o personagem olha (mundo, plano XZ).
var facing := Vector3.FORWARD
var _view := "back"
var _flash := 0.0
var _locked := false  # animações não-loop (ataque, dano, morte) em andamento
var _dead := false


func setup(sheet_id: String, scale_factor := 1.0) -> void:
	sprite = AnimatedSprite3D.new()
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.double_sided = true
	sprite.layers = 2  # fora do mapa/minimapa
	sprite.animation_finished.connect(_on_finished)
	add_child(sprite)
	set_sheet(sheet_id, scale_factor)


## Troca a folha (usado ao reaproveitar zumbis do pool com outro tipo).
func set_sheet(sheet_id: String, scale_factor := 1.0) -> void:
	sprite.sprite_frames = frames_override if frames_override else PixelSpriteFactory.get_frames(sheet_id)
	sprite.pixel_size = PixelSpriteFactory.pixel_size(sheet_id, scale_factor)
	var m := PixelSpriteFactory.meta(sheet_id)
	var cell := float(m.get("cell", 128))
	# pés (linha de base da folha) na origem do nó
	sprite.position.y = (float(m.get("baseline", cell - 3)) - cell / 2.0) * sprite.pixel_size
	_apply(true)


func play(new_state: String) -> void:
	if _dead or (_locked and new_state in ["idle", "walk", "run"]):
		return
	if new_state == state and sprite.is_playing():
		return
	state = new_state
	_locked = new_state in ["attack", "hurt", "death", "wake"]
	if new_state == "death":
		_dead = true
	_apply(true)


## Dano: pisca em vermelho (3 piscadas) e recua; o personagem não cai.
## Velocidade da animação (andar mais rápido = passos mais rápidos).
func set_speed(k: float) -> void:
	if sprite:
		sprite.speed_scale = k


func play_hurt() -> void:
	_flash = HURT_BLINK
	if state not in ["attack", "death", "wake"]:
		play("hurt")


const HURT_BLINK := 0.36


func reset_state() -> void:
	_dead = false
	_locked = false
	state = "idle"
	_apply(true)


func set_paused(paused: bool) -> void:
	if paused:
		sprite.pause()
	else:
		sprite.play()


func _process(delta: float) -> void:
	if sprite == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		var to_cam := cam.global_position - global_position
		to_cam.y = 0.0
		var f := Vector3(facing.x, 0.0, facing.z)
		if to_cam.length() > 0.01 and f.length() > 0.01:
			to_cam = to_cam.normalized()
			f = f.normalized()
			var d := f.dot(to_cam)
			var v := "side"
			if d > 0.55:
				v = "front"
			elif d < -0.55:
				v = "back"
			if state in ["climb", "swim"]:
				v = "back" if d < 0.0 else "front"
			if state in ["death", "wake"]:
				v = "side"
			sprite.flip_h = v == "side" and f.dot(cam.global_transform.basis.x) < 0.0
			if v != _view:
				_view = v
				_apply()
	if _flash > 0.0:
		_flash -= delta
		var on := _flash > 0.0 and int(_flash / 0.06) % 2 == 0
		sprite.modulate = Color(1.0, 0.25, 0.25) if on else Color.WHITE


func _apply(restart := false) -> void:
	var anim := "%s_%s" % [state, _view]
	if not sprite.sprite_frames.has_animation(anim):
		return
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(anim)
	if not restart:
		sprite.set_frame_and_progress(mini(frame, sprite.sprite_frames.get_frame_count(anim) - 1), progress)


func _on_finished() -> void:
	if state == "death":
		return
	_locked = false
	state = "idle"
	_apply(true)
