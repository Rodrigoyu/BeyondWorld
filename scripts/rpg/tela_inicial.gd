class_name RpgTelaInicial
extends Control
## Tela inicial. Ela só mostra e avisa: quem começa a partida é o jogo.gd, ligado nos três sinais abaixo.
## Para trocar as placas por texturas, abra assets/interface/tema_retro.tres e mude os StyleBox.

signal jogar_sozinho
signal hospedar
signal entrar(ip: String)

const CARTA := Vector2(136, 158)
const CREDITOS := "Mundo e personagens: Pixel Crawler, de Anokolisa\nMonstros, itens e efeitos: Nika Studio\nCatacumbas: Szadi art\nFloresta: TopDownFantasy-Forest\nMordekaiser: arte de fã inspirada em League of Legends"

@onready var _nome: LineEdit = %Nome
@onready var _nivel: Label = %Nivel
@onready var _grade: HBoxContainer = %Grade
@onready var _sozinho: Button = %JogarSozinho
@onready var _hospedar: Button = %Hospedar
@onready var _ip: LineEdit = %Ip
@onready var _entrar: Button = %Entrar
@onready var _aviso: Label = %Aviso
@onready var _janela: Control = %Janela
@onready var _janela_titulo: Label = %JanelaTitulo
@onready var _janela_texto: Label = %JanelaTexto
@onready var _som: Button = %Som
@onready var _tela_cheia: Button = %TelaCheia
@onready var _fechar: Button = %Fechar
@onready var _toque: Button = %Toque
@onready var _centro: Control = $Centro
@onready var _rodape: Control = $Rodape

var _volumes := {}
var _cartas := {} ## id do personagem -> botão
var _volta: Control ## quem tinha o foco antes de abrir a janela


func _ready() -> void:
	_nome.text = RpgFicha.d.nome
	_ip.text = RpgFicha.d.ip
	_nivel.text = "Nível %d" % int(RpgFicha.d.nivel)
	_criar_cartas()
	_nome.text_changed.connect(_mudou_nome)
	_nome.text_submitted.connect(func(_s): _cartas[RpgFicha.d.aparencia].grab_focus())
	_sozinho.pressed.connect(func(): jogar_sozinho.emit())
	_hospedar.pressed.connect(func(): hospedar.emit())
	_entrar.pressed.connect(_pedir_entrada)
	_ip.text_submitted.connect(func(_s): _pedir_entrada())
	%Opcoes.pressed.connect(_abrir_janela.bind("OPÇÕES", "", true))
	%Creditos.pressed.connect(_abrir_janela.bind("CRÉDITOS", CREDITOS, false))
	%Sair.pressed.connect(func(): RpgFicha.salvar(); get_tree().quit())
	_som.pressed.connect(_trocar_som)
	_tela_cheia.pressed.connect(_trocar_tela)
	_fechar.pressed.connect(_fechar_janela)
	_toque.pressed.connect(_trocar_toque)
	_volumes = RpgVisual.volumes(%Volumes)
	RpgVisual._letra(%DicaRede, 14)
	for b: Button in find_children("*", "Button", true, false):
		_animar(b)
	_ligar_foco()
	if not RpgToque.ativo():
		_sozinho.grab_focus.call_deferred() # o teclado e o controle já começam aqui
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


func _process(_d: float) -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var px := float(DisplayServer.virtual_keyboard_get_height())
		subir_para_teclado(px / get_viewport().get_final_transform().get_scale().y)


## Fica longe do recorte da câmera e da barra de gestos.
func _ajustar() -> void:
	var a := RpgToque.area_segura(self)
	var tudo := get_viewport_rect()
	_centro.offset_left = a.position.x
	_centro.offset_right = a.end.x - tudo.size.x
	_rodape.offset_left = a.end.x - tudo.size.x - 16.0
	_rodape.offset_right = _rodape.offset_left
	_rodape.offset_top = a.end.y - tudo.size.y - 14.0
	_rodape.offset_bottom = _rodape.offset_top


## Sobe a tela o bastante para o campo que está sendo escrito aparecer acima do teclado do celular.
func subir_para_teclado(altura: float) -> void:
	var sobe := 0.0
	var campo := get_viewport().gui_get_focus_owner()
	if altura > 0.0 and campo is LineEdit:
		var pe := campo.get_global_rect().end.y - _centro.position.y
		sobe = maxf(0.0, pe + 16.0 - (get_viewport_rect().size.y - altura))
	_centro.offset_top = -sobe
	_centro.offset_bottom = -sobe


## Botão Voltar do Android. Devolve se havia algo para fechar.
func voltar() -> bool:
	if not _janela.visible:
		return false
	_fechar_janela()
	return true


func _unhandled_input(ev: InputEvent) -> void:
	if _janela.visible and ev.is_action_pressed("ui_cancel"):
		_fechar_janela()
		get_viewport().set_input_as_handled()


func mostrar_aviso(texto: String, erro := false) -> void:
	_aviso.text = texto
	_aviso.add_theme_color_override("font_color", Color("ff8a7a") if erro else Color("8fe9f7"))


# ------------------------------------------------------------ perfil e personagens

func _mudou_nome(s: String) -> void:
	RpgFicha.d.nome = s.strip_edges() if s.strip_edges() != "" else "Jogador"


func _criar_cartas() -> void:
	var grupo := ButtonGroup.new()
	for h in Heroi.dados.herois:
		var lugar := Control.new() # guarda o espaço, para a carta poder crescer
		lugar.custom_minimum_size = CARTA
		_grade.add_child(lugar)
		var b := Button.new()
		b.name = h.nome
		b.theme_type_variation = &"Carta"
		b.toggle_mode = true
		b.button_group = grupo
		b.size = CARTA
		lugar.add_child(b)
		var f := Heroi.new()
		f.id = h.id
		f.arma = ""
		f.scale = Vector2(3, 3)
		f.position = Vector2(CARTA.x / 2.0, 118)
		b.add_child(f)
		var r := Label.new()
		r.text = h.nome
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.position = Vector2(0, 124)
		r.size.x = CARTA.x
		b.add_child(r)
		_cartas[h.id] = b
		b.button_pressed = RpgFicha.d.aparencia == h.id
		b.toggled.connect(func(sim: bool):
			if sim:
				RpgFicha.d.aparencia = h.id
			_repouso(b))
	if grupo.get_pressed_button() == null: # personagem salvo que não existe mais
		var primeiro: String = _cartas.keys()[0]
		RpgFicha.d.aparencia = primeiro
		_cartas[primeiro].button_pressed = true


# ------------------------------------------------------------ jogar

func _pedir_entrada() -> void:
	if _ip.text.strip_edges() == "":
		mostrar_aviso("Escreva o IP do amigo primeiro.", true)
		_ip.grab_focus()
		return
	entrar.emit(_ip.text)


# ------------------------------------------------------------ opções e créditos

func _abrir_janela(titulo: String, texto: String, opcoes: bool) -> void:
	_volta = get_viewport().gui_get_focus_owner()
	_janela_titulo.text = titulo
	_janela_texto.text = texto
	_janela_texto.visible = texto != ""
	_som.visible = opcoes
	%Volumes.visible = opcoes
	_tela_cheia.visible = opcoes and not RpgToque.celular() # no celular já é sempre cheia
	_toque.visible = opcoes
	_escrever_opcoes()
	_janela.show()
	if not RpgToque.ativo():
		(_som if opcoes else _fechar).grab_focus()


func _fechar_janela() -> void:
	_janela.hide()
	Progresso.salvar()
	if is_instance_valid(_volta):
		_volta.grab_focus()


func _escrever_opcoes() -> void:
	_som.text = "Som: %s" % ("ligado" if Progresso.dados.som else "desligado")
	_toque.text = "Controles de toque: %s" % RpgToque.MODOS[int(Progresso.dados.toque)]
	_tela_cheia.text = "Tela cheia: %s" % ("sim" if get_window().mode == Window.MODE_FULLSCREEN else "não")


func _trocar_som() -> void:
	Progresso.dados.som = not Progresso.dados.som
	Som.aplicar_volumes()
	Progresso.salvar()
	_escrever_opcoes()


func _trocar_toque() -> void:
	Progresso.dados.toque = (int(Progresso.dados.toque) + 1) % 3
	Progresso.salvar()
	_escrever_opcoes()


func _trocar_tela() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	_escrever_opcoes()


# ------------------------------------------------------------ movimento dos botões e foco

func _animar(b: Button) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.pivot_offset = b.size / 2.0
	b.mouse_entered.connect(_mexer.bind(b, 1.03, 1.12))
	b.focus_entered.connect(_mexer.bind(b, 1.03, 1.12))
	b.mouse_exited.connect(_repouso.bind(b))
	b.focus_exited.connect(_repouso.bind(b))
	b.button_down.connect(_mexer.bind(b, 0.96, 0.9))
	b.button_up.connect(_repouso.bind(b))
	b.pressed.connect(func(): Som.tocar("clique"))
	_repouso(b)


func _repouso(b: Button) -> void:
	var ativo := b.has_focus() or b.is_hovered()
	_mexer(b, 1.03 if ativo else 1.0, 1.12 if ativo else 1.0)


func _mexer(b: Button, escala: float, luz: float) -> void:
	if not b.is_inside_tree():
		return
	var escolhida := b.theme_type_variation == &"Carta" and b.button_pressed
	if escolhida:
		escala += 0.06
	b.z_index = 1 if escolhida else 0
	if b.has_meta("anda"):
		b.get_meta("anda").kill()
	var t := b.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b.set_meta("anda", t)
	t.tween_property(b, "scale", Vector2.ONE * escala, 0.09)
	t.tween_property(b, "self_modulate", Color(luz, luz, luz), 0.09)


func _vizinhos(a: Control, b: Control) -> void: # a em cima, b embaixo
	a.focus_neighbor_bottom = a.get_path_to(b)
	b.focus_neighbor_top = b.get_path_to(a)


func _lado(a: Control, b: Control) -> void: # a na esquerda, b na direita
	a.focus_neighbor_right = a.get_path_to(b)
	b.focus_neighbor_left = b.get_path_to(a)


func _ligar_foco() -> void:
	var c: Array = _cartas.values()
	for i in c.size():
		_lado(c[i], c[(i + 1) % c.size()]) # dá a volta
		_vizinhos(_nome, c[i])
		c[i].focus_neighbor_bottom = c[i].get_path_to(_sozinho)
	var atual: Control = _cartas[RpgFicha.d.aparencia]
	_vizinhos(_nome, atual)
	_vizinhos(atual, _sozinho)
	_vizinhos(_sozinho, _hospedar)
	_vizinhos(_hospedar, _entrar)
	_vizinhos(_hospedar, _ip)
	_lado(_ip, _entrar)
	_vizinhos(_ip, %Opcoes)
	_vizinhos(_entrar, %Opcoes)
	_lado(%Opcoes, %Creditos)
	_lado(%Creditos, %Sair)
	for b: Control in [%Creditos, %Sair]:
		b.focus_neighbor_top = b.get_path_to(_entrar)
	# com a janela aberta, o foco não escapa para trás dela
	_vizinhos(_som, _tela_cheia)
	_vizinhos(_tela_cheia, _toque)
	var antes: Control = _toque
	for s: Control in _volumes.values(): # as setas para os lados mudam o volume
		_vizinhos(antes, s)
		antes = s
	_vizinhos(antes, _fechar)
	_som.focus_neighbor_top = NodePath(".")
	for b: Control in [_som, _tela_cheia, _toque, _fechar]:
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_right = NodePath(".")
	_fechar.focus_neighbor_bottom = NodePath(".")
