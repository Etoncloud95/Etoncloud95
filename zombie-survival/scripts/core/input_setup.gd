## Registra as ações de entrada. Teclado/mouse servem para testes no PC;
## no celular as mesmas ações são acionadas pelos controles de toque.
extends Node

const KEYS := {
	"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT], "attack": [KEY_J], "aim": [KEY_K], "interact": [KEY_E],
	"dodge": [KEY_SPACE], "inventory": [KEY_I, KEY_TAB], "switch_weapon": [KEY_Q],
	"reload": [KEY_R], "skill": [KEY_F], "pause": [KEY_ESCAPE, KEY_P], "map": [KEY_M],
}


func _init() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for k in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var rmb := InputEventMouseButton.new()
	rmb.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("aim", rmb)
