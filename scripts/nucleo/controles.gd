extends Node
## Autoload "Controles": cria as ações do teclado e do mouse. Para trocar uma tecla, mude aqui.

const TECLAS := {
	"cima": [KEY_W, KEY_UP], "baixo": [KEY_S, KEY_DOWN], "esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
	"skill1": [KEY_Q], "skill2": [KEY_E], "aparar": [KEY_SHIFT], "esquivar": [KEY_SPACE],
	"especial": [KEY_R], "pocao": [KEY_F], "interagir": [KEY_E], "painel": [KEY_C, KEY_TAB],
	"escolha1": [KEY_1], "escolha2": [KEY_2], "escolha3": [KEY_3], "menu": [KEY_ESCAPE],
}
const MOUSE := {"atacar": MOUSE_BUTTON_LEFT, "magia": MOUSE_BUTTON_RIGHT}


func _ready() -> void:
	for acao in TECLAS:
		InputMap.add_action(acao)
		for tecla in TECLAS[acao]:
			var evento := InputEventKey.new()
			evento.physical_keycode = tecla
			InputMap.action_add_event(acao, evento)
	for acao in MOUSE:
		InputMap.add_action(acao)
		var clique := InputEventMouseButton.new()
		clique.button_index = MOUSE[acao]
		InputMap.action_add_event(acao, clique)
