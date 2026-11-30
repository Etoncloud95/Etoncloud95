## Carrega as folhas de animação pixel art (assets/sprites/sheets/<id>.png + .json),
## geradas por tools/build_character_sheets.py a partir da arte de referência.
## Animações "<anim>_<vista>": idle, walk, run, attack, hurt, death, climb, swim ×
## front, back, side. Para trocar a arte, gere uma nova folha com o mesmo formato.
class_name PixelSpriteFactory
extends RefCounted

const SHEET_DIR := "res://assets/sprites/sheets/"
const VIEWS := ["front", "back", "side"]
const ANIMS := ["idle", "walk", "run", "attack", "hurt", "death", "climb", "swim"]

static var _cache: Dictionary = {}
static var _meta: Dictionary = {}


static func meta(sheet_id: String) -> Dictionary:
	if not _meta.has(sheet_id):
		var path := SHEET_DIR + sheet_id + ".json"
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not (data is Dictionary):
			push_error("PixelSpriteFactory: folha ausente " + path)
			data = {}
		_meta[sheet_id] = data
	return _meta[sheet_id]


## SpriteFrames compartilhado (cache) para uma folha.
static func get_frames(sheet_id: String) -> SpriteFrames:
	if _cache.has(sheet_id):
		return _cache[sheet_id]
	var m := meta(sheet_id)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var tex: Texture2D = load(SHEET_DIR + sheet_id + ".png")
	var cell := int(m.get("cell", 128))
	for name in m.get("anims", {}):
		var a: Dictionary = m.anims[name]
		frames.add_animation(name)
		frames.set_animation_speed(name, float(a.fps))
		frames.set_animation_loop(name, bool(a.loop))
		for i in int(a.frames):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * cell, int(a.row) * cell, cell, cell)
			frames.add_frame(name, at)
	_cache[sheet_id] = frames
	return frames


## Tamanho do pixel (m/px) para que o sprite tenha a altura da folha (height_m) × escala.
static func pixel_size(sheet_id: String, scale_factor := 1.0) -> float:
	var m := meta(sheet_id)
	return float(m.get("height_m", 1.8)) / maxf(float(m.get("sprite_height", 120)), 1.0) * scale_factor


static func portrait(sheet_id: String) -> Texture2D:
	var path := SHEET_DIR + sheet_id + "_portrait.png"
	return load(path) if ResourceLoader.exists(path) else null
