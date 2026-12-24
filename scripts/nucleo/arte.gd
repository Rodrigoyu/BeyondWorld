class_name Arte
## Atalhos para carregar e desenhar as imagens de res://assets.


## Guarda as imagens já usadas: sem isso o Godot leria o arquivo de novo a cada quadro
static var _imagens := {}


static func img(caminho: String) -> Texture2D:
	if not _imagens.has(caminho):
		_imagens[caminho] = load("res://assets/%s.webp" % caminho)
	return _imagens[caminho]


static func icone(nome: String) -> Texture2D:
	return img("icones/" + nome)


## Sprite com a base da imagem apoiada na posição do nó
static func em_pe(caminho: String, pos: Vector2, altura: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = img(caminho)
	s.centered = false
	var tam := s.texture.get_size()
	s.offset = Vector2(-tam.x / 2.0, -tam.y)
	s.scale = Vector2.ONE * altura / tam.y
	s.position = pos
	return s


static func sombra(no: CanvasItem, centro: Vector2, largura: float) -> void:
	elipse(no, centro, largura, largura * 0.35, Color(0, 0, 0, 0.4))


static func elipse(no: CanvasItem, centro: Vector2, rx: float, ry: float, cor: Color) -> void:
	no.draw_set_transform(centro, 0.0, Vector2(1.0, ry / rx))
	no.draw_circle(Vector2.ZERO, rx, cor)
	no.draw_set_transform(Vector2.ZERO)


static func contorno(no: CanvasItem, centro: Vector2, rx: float, ry: float, cor: Color, grossura := 3.0) -> void:
	no.draw_set_transform(centro, 0.0, Vector2(1.0, ry / rx))
	no.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 32, cor, grossura)
	no.draw_set_transform(Vector2.ZERO)


static func barra(no: CanvasItem, pos: Vector2, tam: Vector2, parte: float, cor: Color) -> void:
	no.draw_rect(Rect2(pos - Vector2.ONE, tam + Vector2.ONE * 2.0), Color(0, 0, 0, 0.6))
	no.draw_rect(Rect2(pos, Vector2(tam.x * clampf(parte, 0.0, 1.0), tam.y)), cor)


static func texto(no: CanvasItem, t: String, centro: Vector2, tam := 16, cor := Color("f1e8d8")) -> void:
	var fonte := ThemeDB.fallback_font
	var largura := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := centro - Vector2(largura / 2.0, 0.0)
	no.draw_string_outline(fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0.07, 0.05, 0.12, 0.85 * cor.a))
	no.draw_string(fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


static func cor_da_vida(parte: float) -> Color:
	return Color("6fdc6a") if parte > 0.5 else Color("f0c84a") if parte > 0.2 else Color("ff5d5d")
