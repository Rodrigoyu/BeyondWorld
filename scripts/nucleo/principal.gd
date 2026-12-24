class_name Principal
extends Node
## Começo de tudo: mostra o menu e, quando a partida começa, cria o mundo e as telas de jogo.

var mundo: Mundo = null
var hud: Hud = null
var painel: Painel = null
var menu: MenuPrincipal = null


func _ready() -> void:
	Rede.entrou.connect(_entrei_na_sala)
	Rede.falhou.connect(func(motivo): _voltar_ao_menu(motivo))
	Rede.caiu.connect(func(motivo): _voltar_ao_menu(motivo))
	_voltar_ao_menu("")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--robo="): # testes automáticos: veja testes/robo.gd
			var robo: Node = load("res://testes/robo.gd").new()
			robo.papel = arg.trim_prefix("--robo=")
			robo.principal = self
			add_child(robo)


func _voltar_ao_menu(motivo: String) -> void:
	for no in [mundo, hud, painel, menu]:
		if is_instance_valid(no):
			no.queue_free()
			# tira da árvore já, para o nome "Mundo" ficar livre se outra partida começar
			remove_child(no)
	mundo = null
	menu = MenuPrincipal.new()
	menu.mensagem = motivo
	menu.sozinho.connect(func(): Rede.jogar_sozinho(); _comecar(); mundo.iniciar_como_host())
	menu.hospedar.connect(func():
		if Rede.criar_sala():
			_comecar()
			mundo.iniciar_como_host()
			mundo.avisar("Sala aberta! Passe o seu IP para os amigos (Esc mostra)"))
	menu.entrar.connect(func(ip): Rede.entrar(ip))
	add_child(menu)


func _comecar() -> void:
	menu.queue_free()
	mundo = Mundo.new()
	mundo.name = "Mundo" # o nome precisa ser igual em todos os PCs para a rede funcionar
	add_child(mundo)
	hud = Hud.new()
	hud.mundo = mundo
	add_child(hud)
	painel = Painel.new()
	painel.mundo = mundo
	painel.sair_da_partida.connect(func(): Rede.sair(); _voltar_ao_menu(""))
	add_child(painel)


func _entrei_na_sala() -> void:
	_comecar()
	mundo.pedir_entrada()
