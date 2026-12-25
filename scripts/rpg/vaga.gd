class_name RpgVaga
extends Control
## Um quadradinho que guarda um item. Arraste de uma vaga para outra, com o mouse ou com o dedo.
## lugar: mochila, arma, equip, pocao, lixo, desmontar, amigo ou troca. chave: o número ou nome da vaga.
## Na janela de troca não se arrasta: um toque põe ou tira o item da oferta.

signal tocou(vaga: RpgVaga)

var painel: RpgPainel
var item := {}
var lugar := "mochila"
var chave: Variant = 0
var nome := "" ## texto quando está vazia
var figura := "" ## ícone das áreas de soltar (lixo, desmontar, amigo)
var marcada := false
var apagada := false
var canto := ""
var _aceita := 0 ## 0 = nada sendo arrastado, 1 = pode soltar aqui, -1 = não pode
var _saindo := false


func _init(tam := Vector2(58, 58)) -> void:
	custom_minimum_size = tam
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	if not item.is_empty() and item.tipo != "pocao":
		tooltip_text = RpgRegras.nome_item(item) + "\n" + RpgRegras.desc_item(item)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not ev.pressed and Rect2(Vector2.ZERO, size).has_point(ev.position) and not get_viewport().gui_is_dragging():
			tocou.emit(self)


func _get_drag_data(_p: Vector2) -> Variant:
	if item.is_empty() or lugar == "troca":
		return null
	_saindo = true
	var base := Control.new()
	base.z_index = 50
	var img := RpgVisual.imagem(RpgVisual.icone_item(item), 72, true)
	img.size = Vector2(72, 72)
	img.position = Vector2(-36, -50) # um pouco acima, para o dedo não tapar
	base.add_child(img)
	set_drag_preview(base)
	Som.tocar("clique")
	return {"rpg_item": item, "lugar": lugar, "chave": chave}


func _can_drop_data(_p: Vector2, d: Variant) -> bool:
	return d is Dictionary and d.has("rpg_item") and painel.pode_soltar(d, self)


func _drop_data(_p: Vector2, d: Variant) -> void:
	painel.soltar(d, self)


func _notification(o: int) -> void:
	if o == NOTIFICATION_DRAG_BEGIN:
		var d: Variant = get_viewport().gui_get_drag_data()
		_aceita = 1 if _can_drop_data(Vector2.ZERO, d) else -1
		queue_redraw()
	elif o == NOTIFICATION_DRAG_END:
		_aceita = 0
		_saindo = false
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var perto := r.has_point(get_local_mouse_position())
	var a := 0.35 if apagada or (_aceita < 0 and not _saindo) else 1.0
	draw_style_box(get_theme_stylebox("marcada" if marcada else "normal", "Vaga"), r)
	var f := ThemeDB.fallback_font
	if figura != "":
		var t := RpgVisual.icone(figura)
		var claro := Color.WHITE if _aceita >= 0 else Color(1, 1, 1, 0.4)
		draw_texture_rect(t, Rect2(12, size.y / 2 - 14, 28, 28), false, claro)
		draw_multiline_string(f, Vector2(50, size.y / 2 - (5 if nome.contains("\n") else -5)), nome, HORIZONTAL_ALIGNMENT_LEFT, size.x - 56, 13, -1, claro)
	elif item.is_empty():
		if nome != "":
			draw_string(f, Vector2(2, size.y / 2 + 4), nome, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 10, Color("8a93b0"))
	else:
		if item.tipo != "pocao":
			var cor: Color = RpgRegras.CORES[RpgRegras.raridade(item)]
			draw_rect(r.grow(-5), Color(cor, 0.22 * a))
			draw_rect(Rect2(5, size.y - 9, size.x - 10, 4), Color(cor, a))
		var tx := RpgVisual.icone_item(item)
		var esc := (size.x - 18.0) / maxf(tx.get_width(), tx.get_height())
		var arma: bool = item.tipo == "arma"
		draw_set_transform(size / 2.0 + Vector2(0, -2), PI / 4 if arma else 0.0, Vector2.ONE * esc * (1.12 if arma else 1.0))
		draw_texture(tx, -tx.get_size() / 2.0, Color(1, 1, 1, 0.25 if _saindo else a))
		draw_set_transform(Vector2.ZERO)
		if item.get("trancado", false):
			draw_texture_rect(RpgVisual.icone("trancado"), Rect2(size.x - 21, 6, 15, 15), false, Color("ffd76a"))
	if canto != "":
		draw_string_outline(f, Vector2(7, 18), canto, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8))
		draw_string(f, Vector2(7, 18), canto, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	if _aceita > 0 and not _saindo:
		draw_rect(r.grow(-1), Color("35e0ff") if not lugar in ["lixo", "desmontar"] else Color("ff8a6a"), false, 4.0 if perto else 2.0)
	elif perto and _aceita == 0:
		draw_rect(r.grow(-1), Color(1, 1, 1, 0.5), false, 2.0)
