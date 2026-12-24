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
