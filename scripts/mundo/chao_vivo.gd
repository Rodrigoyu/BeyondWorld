class_name ChaoVivo
extends Node2D
## Partes do chão que mudam: portais, baús, espinhos e ataques em área.

const DESLOCA_NOME := {"torre": 30.0, "porta": 46.0, "portao": -100.0, "saida": -38.0}


func _process(_dt: float) -> void:
	queue_redraw()


func _img(nome: String, centro: Vector2, tam: Vector2, cor := Color.WHITE) -> void:
	draw_texture_rect(Arte.img(nome), Rect2(centro - tam / 2.0, tam), false, cor)


func _draw() -> void:
	var m: Mundo = get_parent()
	if m.mapa == null:
		return
	for e in m.espinhos:
		var fase := m.fase_espinho(e)
		var centro := Mapa.centro(e.b.x, e.b.y)
		draw_rect(Rect2(centro - Vector2(29, 29), Vector2(58, 58)), [Color(0, 0, 0, 0.2), Color(1, 0.6, 0.24, 0.2), Color(1, 0.23, 0.23, 0.22)][fase])
		for d in [Vector2(-15, -16), Vector2(14, -16), Vector2(-15, 14), Vector2(14, 14)]:
			_img("catacumba/spike_%d" % (fase * 2), centro + d, Vector2(26, 28))
	for b in m.baus:
		var quadro := 0 if b.aberto < 0.0 else mini(3, int((m.relogio - b.aberto) * 10.0))
		draw_texture_rect_region(Arte.img("cenario/chest_anim"), Rect2(b.pos - Vector2(23, 34), Vector2(46, 55)), Rect2(quadro * 112, 0, 112, 134))
	var pulso := 0.6 + sin(m.relogio * 3.0) * 0.2
	for p in m.portais:
		_portal(m, p, pulso)
	for p in m.pontos:
		Arte.contorno(self, p.pos, 24, 12, Color(0.94, 0.72, 0.35, pulso))
		Arte.texto(self, p.nome, p.pos - Vector2(0, p.get("alto", 20.0)), 15, Color("ffe2ad"))
	_zonas(m)


func _portal(m: Mundo, p: Dictionary, pulso: float) -> void:
	var brilho := Color(1, 0.85, 0.55, pulso * 0.6)
	match p.tipo:
		"torre":
			Arte.contorno(self, p.pos, Mundo.RAIO_PORTAL, Mundo.RAIO_PORTAL * 0.6, Color(0.7, 0.6, 1.0, pulso))
		"porta":
			_img("cenario/door_wood_open" if p.fechado else "cenario/door_wood_closed", p.pos - Vector2(0, 26), Vector2(104, 104), Color(1, 1, 1, 0.45 if p.fechado else 1.0))
		"portao":
			_img("cenario/archway", p.pos - Vector2(0, 26), Vector2(130, 130))
			_img("efeitos/glow", p.pos, Vector2(200, 200), Color(0.7, 0.6, 1.0, pulso))
		"saida":
			_img("efeitos/glow", p.pos, Vector2(120, 120), brilho)
			_img("cenario/stairs", p.pos, Vector2(58, 58))
	var onde: Vector2 = p.pos + Vector2(0, DESLOCA_NOME[p.tipo])
	Arte.texto(self, p.nome, onde, 16, Color("9a90b0") if p.fechado else Color("ffe2ad"))
	if p.nota != "":
		Arte.texto(self, p.nota, onde + Vector2(0, 18), 14, Color("ff9c8f"))
	var dentro := m.dentro_do_portal(p)
	if m.jogadores.size() > 1 and dentro > 0 and not p.fechado:
		Arte.texto(self, "Grupo: %d/%d" % [dentro, m.vivos().size()], onde + Vector2(0, 36), 15, Color("bfe6ff"))


func _zonas(m: Mundo) -> void:
	for z in m.combate.zonas:
		var k: float = 1.0 - z.t / z.espera
		var cor := Color(0.45, 0.75, 1.0) if z.autor != 0 else Color(1.0, 0.25, 0.2)
		draw_circle(z.pos, z.raio, Color(cor, 0.16))
		draw_circle(z.pos, z.raio * k, Color(cor, 0.25))
		draw_arc(z.pos, z.raio, 0, TAU, 40, Color(cor, 0.9), 2.5)
