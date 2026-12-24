class_name MenuPrincipal
extends CanvasLayer
## Escolha do mago, do elemento e de como jogar.

signal sozinho
signal hospedar
signal entrar(ip: String)

var mensagem := ""
var _cartoes: HBoxContainer
var _aviso: Label
var _elementos: HBoxContainer


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color("0d0f1c")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var meio := CenterContainer.new()
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	meio.theme = Estilo.tema()
	add_child(meio)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 14)
	meio.add_child(caixa)

	var titulo := Estilo.rotulo("A Torre dos Labirintos", 40, Color("ffe2ad"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(titulo)

	var linha_nome := HBoxContainer.new()
	linha_nome.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_nome.add_child(Estilo.rotulo("Seu nome:"))
	var nome := LineEdit.new()
	nome.text = Progresso.dados.nome
	nome.max_length = 16
	nome.custom_minimum_size.x = 220
	nome.text_changed.connect(func(t: String): Progresso.dados.nome = t.strip_edges() if t.strip_edges() != "" else "Mago")
	linha_nome.add_child(nome)
	caixa.add_child(linha_nome)

	_cartoes = HBoxContainer.new()
	_cartoes.add_theme_constant_override("separation", 14)
	caixa.add_child(_cartoes)
	_elementos = HBoxContainer.new()
	_elementos.alignment = BoxContainer.ALIGNMENT_CENTER
	_elementos.add_theme_constant_override("separation", 10)
	caixa.add_child(_elementos)
	_mostrar_magos()

	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 12)
	linha.add_child(Estilo.botao("Jogar sozinho", func(): Progresso.salvar(); sozinho.emit()))
	linha.add_child(Estilo.botao("Criar sala para amigos", func(): Progresso.salvar(); hospedar.emit()))
	var ip := LineEdit.new()
	ip.text = Progresso.dados.ip
	ip.placeholder_text = "IP do amigo"
	ip.custom_minimum_size.x = 170
	linha.add_child(ip)
	linha.add_child(Estilo.botao("Entrar na sala", func():
		Progresso.dados.ip = ip.text.strip_edges()
		Progresso.salvar()
		_aviso.text = "Procurando a sala..."
		entrar.emit(ip.text)))
	caixa.add_child(linha)

	_aviso = Estilo.rotulo(mensagem, 16, Color("ff9c8f"))
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(_aviso)


func _mostrar_magos() -> void:
	for no in _cartoes.get_children() + _elementos.get_children():
		no.queue_free()
	for i in 3:
		var c: Dictionary = Classes.LISTA[i]
		var h: Dictionary = Progresso.dados.herois[i]
		var escolhido: bool = Progresso.dados.classe == i
		var cartao := PanelContainer.new()
		cartao.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.12, 0.16, 0.28) if escolhido else Estilo.FUNDO, c.cor if escolhido else Color("2a3047"), 10, 14))
		cartao.custom_minimum_size = Vector2(290, 290)
		var v := VBoxContainer.new()
		cartao.add_child(v)
		var recorte := AtlasTexture.new()
		recorte.atlas = Arte.img(c.sprite)
		recorte.region = Rect2(0, 0, 176, 176)
		v.add_child(Estilo.imagem(recorte, 130))
		v.add_child(Estilo.rotulo("%s  (nível %d)" % [c.nome, h.nivel], 18, c.cor))
		v.add_child(Estilo.rotulo(c.desc, 14, Color("cdd6ea"), true))
		v.add_child(Estilo.rotulo("Especial: " + c.especial, 14, Estilo.APAGADO))
		v.add_child(Estilo.botao("Escolhido" if escolhido else "Escolher", func():
			Progresso.dados.classe = i
			_mostrar_magos(), escolhido))
		_cartoes.add_child(cartao)
	for i in 4:
		var e: Dictionary = Elementos.LISTA[i]
		var b := Estilo.botao(e.nome, func():
			Progresso.dados.elemento = i
			_mostrar_magos(), Progresso.dados.elemento == i)
		b.icon = Arte.icone(e.icone)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(120, 40)
		b.tooltip_text = "%s\nCom este mago: %s" % [e.desc, Elementos.BONUS[Progresso.dados.classe][i].desc]
		_elementos.add_child(b)
