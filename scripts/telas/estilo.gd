class_name Estilo
## Aparência das janelas do jogo.

const FUNDO := Color(0.07, 0.08, 0.15, 0.93)
const BORDA := Color("5b86b8")
const DESTAQUE := Color("7fe3ff")
const OURO := Color("ffd76a")
const APAGADO := Color("9aa3bd")


static func caixa(fundo: Color, borda: Color, raio := 8, margem := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(1)
	s.set_corner_radius_all(raio)
	s.set_content_margin_all(margem)
	return s


static func tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	t.set_stylebox("panel", "PanelContainer", caixa(FUNDO, BORDA, 10, 18))
	t.set_stylebox("normal", "Button", caixa(Color(0.16, 0.2, 0.33), Color("3a4d73"), 6, 9))
	t.set_stylebox("hover", "Button", caixa(Color(0.22, 0.3, 0.48), DESTAQUE, 6, 9))
	t.set_stylebox("pressed", "Button", caixa(Color(0.12, 0.34, 0.5), DESTAQUE, 6, 9))
	t.set_stylebox("disabled", "Button", caixa(Color(0.11, 0.12, 0.18), Color("2a3047"), 6, 9))
	t.set_stylebox("focus", "Button", caixa(Color(0, 0, 0, 0), DESTAQUE, 6, 9))
	t.set_color("font_disabled_color", "Button", Color("6d7590"))
	t.set_stylebox("normal", "LineEdit", caixa(Color(0.04, 0.05, 0.1), Color("3a4d73"), 6, 9))
	return t


static func rotulo(texto: String, tam := 16, cor := Color("eef3ff"), quebra := false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if quebra:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func botao(texto: String, acao: Callable, desligado := false) -> Button:
	var b := Button.new()
	b.text = texto
	b.disabled = desligado
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Som.tocar("clique"); acao.call())
	return b


static func imagem(textura: Texture2D, tam: float) -> TextureRect:
	var i := TextureRect.new()
	i.texture = textura
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.custom_minimum_size = Vector2(tam, tam)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i
