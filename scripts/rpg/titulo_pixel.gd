@tool
class_name RpgTituloPixel
extends Control
## Texto grande em pixel art, com contorno grosso, relevo e sombra. Fontes de imagem não têm contorno próprio, por isso é desenhado aqui.

@export var texto := "BeyondWorld":
	set(v):
		texto = v
		update_minimum_size()
		queue_redraw()
@export var fonte: Font
@export var tamanho := 72 ## múltiplo de 12 para ficar nítido
@export var cor := Color("ffe08a")
@export var cor_relevo := Color("d98324")
@export var cor_contorno := Color("0a0c14")
@export var cor_sombra := Color(0, 0, 0, 0.4)


func _get_minimum_size() -> Vector2:
	if fonte == null:
		return Vector2.ZERO
	var u := tamanho / 12.0
	return fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho) + Vector2(u * 2.0, 0)


func _draw() -> void:
	if fonte == null:
		return
	var u := tamanho / 12.0 # um "pixel" da letra
	var larg := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var p := Vector2(roundf((size.x - larg) / 2.0), roundf(fonte.get_ascent(tamanho) - u))
	for q in [Vector2(-1, 3), Vector2(0, 3), Vector2(1, 3)]:
		_escrever(p + q * u, cor_sombra)
	for y in [-1, 0, 1, 2]:
		for x in [-1, 0, 1]:
			_escrever(p + Vector2(x, y) * u, cor_contorno)
	_escrever(p + Vector2(0, u * 0.5), cor_relevo)
	_escrever(p, cor)


func _escrever(p: Vector2, c: Color) -> void:
	draw_string(fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, c)
