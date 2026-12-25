class_name RpgJogo
extends Node
## Começo do jogo: tela inicial e partida.

const TECLAS := {"cima": KEY_W, "baixo": KEY_S, "esquerda": KEY_A, "direita": KEY_D, "esquiva": KEY_SPACE, "skill1": KEY_E, "skill2": KEY_R, "skill3": KEY_F,
	"arma1": KEY_1, "arma2": KEY_2, "arma3": KEY_3, "proxima": KEY_Q, "pocao1": KEY_4, "pocao2": KEY_5, "pocao3": KEY_6, "falar": KEY_G, "menu": KEY_TAB}

var campo: RpgCampo
var hud: RpgHud
var painel: RpgPainel
var toque: RpgToque
var menu: CanvasLayer
var vista: Node2D ## o mundo passando atrás da tela inicial
var _camera: Camera2D
var _clima: RpgClima
var _t := 0.0
var tela: RpgTelaInicial


func _ready() -> void:
	for a in TECLAS:
		InputMap.add_action("r_" + a)
		var e := InputEventKey.new()
		e.physical_keycode = TECLAS[a]
		InputMap.action_add_event("r_" + a, e)
	for a in [["atacar", MOUSE_BUTTON_LEFT], ["parry", MOUSE_BUTTON_RIGHT]]:
		InputMap.add_action("r_" + a[0])
		var e := InputEventMouseButton.new()
		e.button_index = a[1]
		InputMap.action_add_event("r_" + a[0], e)
	RpgFicha.carregar()
	Heroi.carregar_dados()
	Rede.entrou.connect(func(): _comecar(); campo.apresentar_me())
	Rede.falhou.connect(func(m): mostrar_menu(m))
	Rede.caiu.connect(func(m): mostrar_menu(m))
	mostrar_menu("")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--teste="):
			var t: Node = load("res://testes/robo_rpg.gd").new()
			t.parte = arg.trim_prefix("--teste=")
			t.jogo = self
			add_child(t)


func _notification(o: int) -> void:
	match o:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_guardar()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			voltar()


## O Android pode fechar o jogo minimizado sem avisar de novo: guarda tudo antes.
func _guardar() -> void:
	if not RpgFicha.d.is_empty():
		RpgFicha.salvar()
		Progresso.salvar()


## Botão Voltar do Android: fecha a janela aberta, ou abre as opções no meio da partida.
func voltar() -> void:
	if campo:
		painel.voltar()
	elif is_instance_valid(tela) and not tela.voltar():
		_guardar()
		get_tree().quit()


func _limpar() -> void:
	Engine.time_scale = 1.0
	RpgFicha.nivelado = false
	for n in [toque, hud, painel, campo, menu, vista]:
		if is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	campo = null


func mostrar_menu(motivo: String) -> void:
	if campo:
		RpgFicha.salvar()
	_limpar()
	_montar_vista()
	menu = CanvasLayer.new()
	menu.layer = 5
	add_child(menu)
	tela = preload("res://cenas/tela_inicial.tscn").instantiate()
	tela.jogar_sozinho.connect(jogar_sozinho)
	tela.hospedar.connect(hospedar)
	tela.entrar.connect(entrar)
	menu.add_child(tela)
	tela.mostrar_aviso(motivo, true)
	Som.musica("acampamento")
	Som.ambiente({"vento": 0.4})


func _montar_vista() -> void:
	vista = Node2D.new()
	add_child(vista)
	var chao := RpgChao.new()
	chao.name = "Chao"
	chao.camada = Node2D.new()
	chao.camada.y_sort_enabled = true
	vista.add_child(chao)
	vista.add_child(chao.camada)
	_camera = Camera2D.new()
	_camera.position = Vector2(1300, 820)
	vista.add_child(_camera)
	_clima = RpgClima.new()
	vista.add_child(_clima)


func _process(delta: float) -> void:
	if campo or not is_instance_valid(vista):
		return
	_t += delta
	var x := 4450.0 - 3300.0 * cos(_t * 0.012)
	_camera.position = Vector2(x, RpgChao.caminho_y(x) - 60.0)
	vista.get_node("Chao").animar(delta, 0.6, Vector2(-999, 0))
	_clima.atualizar(delta, _camera.position, 1.0)


func jogar_sozinho() -> void:
	RpgFicha.salvar()
	Rede.jogar_sozinho()
	_comecar()
	campo.iniciar_como_host()
	campo.avisar("Fale com o Treinador, ou siga o caminho para leste")


func hospedar() -> void:
	RpgFicha.salvar()
	if Rede.criar_sala():
		_comecar()
		campo.iniciar_como_host()
		campo.avisar("Mundo aberto! Seu IP está em %s > Grupo" % RpgToque.dica("Tab", "Menu"))


func entrar(ip: String) -> void:
	RpgFicha.d.ip = ip.strip_edges()
	RpgFicha.salvar()
	tela.mostrar_aviso("Procurando o mundo do amigo...")
	Rede.entrar(ip)


func _comecar() -> void:
	_limpar()
	campo = RpgCampo.new()
	campo.name = "Campo" # precisa ser igual em todos os PCs
	add_child(campo)
	hud = RpgHud.new()
	hud.campo = campo
	add_child(hud)
	painel = RpgPainel.new()
	painel.campo = campo
	painel.sair.connect(func(): Rede.sair(); mostrar_menu(""))
	add_child(painel)
	toque = RpgToque.new()
	toque.campo = campo
	toque.hud = hud
	toque.painel = painel
	campo.toque = toque
	add_child(toque)
