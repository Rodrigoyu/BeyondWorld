class_name RpgVisual
## Aparência da interface: placas escuras em pixel art na tela inicial, nos menus e durante a partida.
## As placas ficam em assets/interface/tema_retro.tres; os ícones vieram da pasta "FREE VERSION" (jogo/ferramentas/interface/criar.js).

const FONTE: Font = preload("res://assets/fontes/pixel.fnt")
const CLARO := Color("f2f5ff")
const APAGADO := Color("b4bbd0")
const DESTAQUE := Color("5fe3f5")
const OURO := Color("ffd76a")
const PIXEL := 24 ## tamanho nítido da fonte pixel; textos menores usam a letra comum, que se lê melhor

static var _mem := {}


## Guarda cada imagem aberta: se ela fosse solta logo depois do desenho, apareceria um quadrado branco.
static func _abrir(arq: String) -> Texture2D:
	if not _mem.has(arq):
		_mem[arq] = load(arq)
	return _mem[arq]


static func icone(nome: String) -> Texture2D:
	return _abrir("res://assets/interface/ic_%s.png" % nome)


static func icone_item(it: Dictionary) -> Texture2D:
	match it.get("tipo", ""):
		"arma": return _abrir("res://assets/armas/%s.png" % RpgRegras.visual_arma(it))
		"armadura": return _abrir("res://assets/interface/item_%s.png" % it.peca)
		"acessorio": return _abrir("res://assets/interface/item_%s.png" % it.passiva)
		"pocao": return _abrir("res://assets/interface/item_%s.png" % it.k)
	return null


static func icone_material(k: String) -> Texture2D:
	return _abrir("res://assets/interface/item_%s.png" % k)


static func tema() -> Theme:
	return preload("res://assets/interface/tema_retro.tres")


## Textos de tamanho 16 ou mais saem na fonte pixel; os menores, na letra comum.
static func _letra(n: Control, tam: int) -> void:
	n.add_theme_font_size_override("font_size", PIXEL if tam >= 16 else tam)
	if tam < 16:
		n.add_theme_font_override("font", ThemeDB.fallback_font)


static func rotulo(texto: String, tam := 16, cor := CLARO, quebra := false) -> Label:
	var l := Label.new()
	l.text = texto
	_letra(l, tam)
	l.add_theme_color_override("font_color", cor)
	if quebra:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func botao(texto: String, acao: Callable, desligado := false, desenho := "") -> Button:
	var b := Button.new()
	b.text = texto
	b.disabled = desligado
	b.focus_mode = Control.FOCUS_NONE
	if desenho != "":
		b.icon = icone(desenho)
		b.add_theme_constant_override("icon_max_width", 20)
	b.pressed.connect(func(): Som.tocar("clique"); acao.call())
	if RpgToque.ativo(): # mais altos para o dedo, e deixam a lista rolar por cima deles
		b.custom_minimum_size.y = 50
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


## Botão pequeno, para listas e filtros.
static func miudo(texto: String, acao: Callable, desligado := false, escolhido := false) -> Button:
	var b := botao(texto, acao, desligado)
	b.theme_type_variation = &"MiudoEscolhido" if escolhido else &"Miudo"
	_letra(b, 15)
	if RpgToque.ativo():
		b.custom_minimum_size.y = 44
	return b


## Barras de volume, iguais na tela inicial e no menu da partida. A altura toda da linha aceita o toque.
static func volumes(pai: Node) -> Dictionary:
	var barras := {}
	for k: String in Som.CANAIS:
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 12)
		pai.add_child(l)
		var n := rotulo(Som.CANAIS[k][1], 16)
		n.custom_minimum_size.x = 170
		l.add_child(n)
		var s := HSlider.new()
		s.step = 5
		s.value = int(Progresso.dados[k])
		s.custom_minimum_size = Vector2(230, 48 if RpgToque.ativo() else 36)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for q in [["slider", "141c30", 1.0], ["grabber_area", "00b8d4", 1.0], ["grabber_area_highlight", "5fe3f5", 1.0]]:
			var cx := StyleBoxFlat.new()
			cx.bg_color = Color(q[1])
			cx.border_color = Color("0a0c14")
			cx.set_border_width_all(3)
			cx.content_margin_top = 7
			cx.content_margin_bottom = 7
			s.add_theme_stylebox_override(q[0], cx)
		for q in ["grabber", "grabber_highlight", "grabber_disabled"]:
			s.add_theme_icon_override(q, _abrir("res://assets/interface/puxador.png"))
		l.add_child(s)
		var v := rotulo("%d%%" % int(s.value), 16, DESTAQUE)
		v.custom_minimum_size.x = 66
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_child(v)
		s.value_changed.connect(func(x: float):
			Progresso.dados[k] = int(x)
			v.text = "%d%%" % int(x)
			Som.aplicar_volumes())
		s.drag_ended.connect(func(_m):
			Progresso.salvar()
			if k in ["vol_geral", "vol_efeitos"]:
				Som.tocar("moeda"))
		barras[k] = s
	return barras


## Ícone em pixel art de uma habilidade, ou null se o arquivo faltar.
static func icone_skill(sid: String) -> Texture2D:
	var arq := "res://assets/interface/skills/%s.png" % sid
	if not _mem.has(arq):
		_mem[arq] = load(arq) if ResourceLoader.exists(arq) else null
	return _mem[arq]


static func imagem(textura: Texture2D, tam: float, pixel := false) -> TextureRect:
	var i := TextureRect.new()
	i.texture = textura
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.custom_minimum_size = Vector2(tam, tam)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pixel:
		i.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return i
