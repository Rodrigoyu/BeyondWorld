class_name Hud
extends CanvasLayer
## Informações durante o jogo: vida do grupo, Sword Skills, chefe, minimapa e avisos.

var mundo: Mundo
var _tela := Control.new()
var _avisos := [] # [texto, tempo]
var _bencaos: Array = []
var _fila_bencaos := []


func _ready() -> void:
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_desenhar)
	add_child(_tela)
	mundo.avisou.connect(func(t):
		_avisos.append([t, 4.0])
		if _avisos.size() > 4:
			_avisos.pop_front())
	mundo.escolher_bencao.connect(func(o): _fila_bencaos.append(o))
	mundo.sala_mudou.connect(func():
		if mundo.na_vila():
			_bencaos = []
			_fila_bencaos.clear())


func _process(dt: float) -> void:
	for a in _avisos:
		a[1] -= dt
	_avisos = _avisos.filter(func(a): return a[1] > 0.0)
	if _bencaos.is_empty() and not _fila_bencaos.is_empty():
		_bencaos = _fila_bencaos.pop_front()
	if not _bencaos.is_empty() and not mundo.bloqueado:
		for i in 3:
			if Input.is_action_just_pressed("escolha%d" % (i + 1)):
				pegar_bencao(i)
				break
	_tela.queue_redraw()


func pegar_bencao(i: int) -> void:
	if _bencaos.is_empty():
		return
	var id: int = _bencaos[i]
	_bencaos = []
	Progresso.bencaos.append(id)
	mundo.eu.recalcular()
	if Bencaos.LISTA[id].get("cura", false):
		mundo.eu.curar(mundo.eu.max_hp)
	mundo.avisar("Bênção: %s" % Bencaos.LISTA[id].nome)
	Som.tocar("nivel")


func _esq(t: String, pos: Vector2, tam := 15, cor := Color("eef3ff")) -> void:
	var f := ThemeDB.fallback_font
	_tela.draw_string_outline(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0.05, 0.05, 0.1, 0.85))
	_tela.draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _desenhar() -> void:
	var eu := mundo.eu
	if eu == null or mundo.mapa == null or eu.build.is_empty():
		return
	var tam := _tela.size
	_minha_vida(eu)
	_grupo(eu)
	_barra_de_skills(eu, tam)
	_chefes(tam)
	if not mundo.na_vila():
		_minimapa(tam)
	var y := tam.y * 0.24
	for a in _avisos:
		Arte.texto(_tela, a[0], Vector2(tam.x / 2, y), 20, Color(1, 0.93, 0.78, minf(1.0, a[1])))
		y += 27
	var ponto := mundo.ponto_perto()
	if mundo.na_vila() and not ponto.is_empty() and not mundo.bloqueado:
		Arte.texto(_tela, "[E] " + ponto.nome, Vector2(tam.x / 2, tam.y - 130), 20, Estilo.DESTAQUE)
	if not _bencaos.is_empty():
		_escolha(tam)
	if eu.caido:
		_tela.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.3, 0, 0, 0.25))
		var ajuda := "Espere um amigo chegar perto para te levantar" if mundo.jogadores.size() > 1 else "Voltando para a vila..."
		Arte.texto(_tela, "VOCÊ CAIU", Vector2(tam.x / 2, tam.y * 0.45), 44, Color("ff6b6b"))
		Arte.texto(_tela, ajuda, Vector2(tam.x / 2, tam.y * 0.45 + 34), 18)


## Barra de vida inclinada no canto, com o nome ao lado
func _minha_vida(eu: Jogador) -> void:
	var o := Vector2(20, 18)
	var larg := 330.0
	_tela.draw_rect(Rect2(o - Vector2(6, 6), Vector2(larg + 14, 84)), Color(0.05, 0.07, 0.14, 0.7))
	_esq("%s  Nv. %d" % [Progresso.dados.nome, Progresso.heroi().nivel], o + Vector2(2, 14), 15)
	_inclinada(o + Vector2(0, 20), Vector2(larg, 20), eu.hp / eu.max_hp, Arte.cor_da_vida(eu.hp / eu.max_hp))
	_esq("%d / %d" % [ceili(eu.hp), roundi(eu.max_hp)], o + Vector2(larg - 86, 36), 14)
	_inclinada(o + Vector2(0, 44), Vector2(larg * 0.8, 9), eu.mana / 100.0, Color("4aa3ff"))
	_inclinada(o + Vector2(0, 56), Vector2(larg * 0.6, 6), eu.estamina / Jogador.ESTAMINA, Color("e8d36a"))
	var h := Progresso.heroi()
	_tela.draw_rect(Rect2(o + Vector2(0, 68), Vector2(larg, 3)), Color(0, 0, 0, 0.6))
	_tela.draw_rect(Rect2(o + Vector2(0, 68), Vector2(larg * h.xp / Classes.xp_para_subir(h.nivel), 3)), Color("c59bff"))
	_esq("Ouro %d    Poções %d (F)" % [Progresso.dados.ouro, Progresso.dados.pocoes] + ("    %d pontos livres (C)" % h.pontos if h.pontos > 0 else ""), o + Vector2(0, 94), 14, Estilo.OURO)


func _inclinada(pos: Vector2, tam: Vector2, parte: float, cor: Color) -> void:
	var s := tam.y * 0.6
	parte = clampf(parte, 0.0, 1.0)
	_tela.draw_colored_polygon([pos, pos + Vector2(tam.x, 0), pos + Vector2(tam.x - s, tam.y), pos + Vector2(0, tam.y)], Color(0, 0, 0, 0.65))
	if parte > 0.01:
		var w := maxf(s + 1.0, tam.x * parte)
		_tela.draw_colored_polygon([pos, pos + Vector2(w, 0), pos + Vector2(w - s, tam.y), pos + Vector2(0, tam.y)], cor)


func _grupo(eu: Jogador) -> void:
	var y := 136.0
	for j in mundo.jogadores.values():
		if j == eu:
			continue
		_esq("%s  Nv. %d%s" % [j.ficha.get("nome", "Mago"), j.ficha.get("nivel", 0), "  CAÍDO" if j.caido else ""], Vector2(22, y), 14, Color("ff8a8a") if j.caido else Color("eef3ff"))
		_inclinada(Vector2(20, y + 5), Vector2(190, 10), j.hp / j.max_hp, Arte.cor_da_vida(j.hp / j.max_hp))
		_inclinada(Vector2(20, y + 17), Vector2(150, 5), j.mana / 100.0, Color("4aa3ff"))
		y += 44


func _vaga(centro: Vector2, icone: Texture2D, tecla: String, nome: String, resta: float, total: float, pode: bool, brilho := 0.0) -> void:
	var r := Rect2(centro - Vector2(27, 27), Vector2(54, 54))
	_tela.draw_rect(r, Color(0.07, 0.09, 0.17, 0.85))
	_tela.draw_texture_rect(icone, r.grow(-5), false, Color.WHITE if pode and resta <= 0.0 else Color(0.45, 0.45, 0.55))
	if resta > 0.0:
		_tela.draw_rect(Rect2(r.position, Vector2(54, 54 * clampf(resta / total, 0, 1))), Color(0, 0, 0, 0.55))
		Arte.texto(_tela, str(ceili(resta)), centro + Vector2(0, 8), 22)
	_tela.draw_rect(r, Estilo.DESTAQUE if brilho >= 1.0 else Color("5b86b8") if pode else Color("39415c"), false, 3.0 if brilho >= 1.0 else 1.5)
	if brilho > 0.0:
		_tela.draw_rect(Rect2(r.position + Vector2(0, 50), Vector2(54 * brilho, 4)), Estilo.DESTAQUE)
	Arte.texto(_tela, tecla, centro + Vector2(0, -33), 14, Estilo.OURO)
	Arte.texto(_tela, nome, centro + Vector2(0, 44), 12, Color("cdd6ea"))


func _barra_de_skills(eu: Jogador, tam: Vector2) -> void:
	var y := tam.y - 62
	var x := tam.x / 2 - 210
	var c := Progresso.classe()
	_vaga(Vector2(x, y), Arte.icone("fisico"), "Botão esq.", "Golpe", 0, 1, true)
	_vaga(Vector2(x + 84, y), Arte.icone(Elementos.LISTA[Progresso.dados.elemento].icone), "Botão dir.", "Magia", 0, 1, eu.mana >= c.custo_magia)
	var skills := Progresso.skills()
	for i in Progresso.VAGAS_SKILL:
		var centro := Vector2(x + 178 + i * 92, y)
		if i >= skills.size():
			_vaga(centro, Arte.icone("pergaminho"), "QE"[i], "Treine a arma", 0, 1, false)
			continue
		var s: Dictionary = SwordSkills.LISTA[skills[i]]
		_vaga(centro, Arte.icone(s.icone), "QE"[i] + " (segure)", s.nome, eu.recargas[i], s.cd * eu.build.recarga, eu.mana >= s.mana, eu.carga if eu.skill_atual == i else 0.0)
	_vaga(Vector2(x + 366, y), Arte.icone("especial%d" % Progresso.dados.classe), "R", "Especial", eu.recarga_especial, Classes.RECARGA_ESPECIAL * eu.build.recarga, eu.mana >= Classes.CUSTO_ESPECIAL)
	_vaga(Vector2(x + 450, y), Arte.icone("escudo"), "Shift", "Aparar", eu._t.aparo, 0.7, eu.estamina >= Jogador.CUSTO_APARO)
	if eu.pausa > 0.0:
		var larg := 180.0
		_tela.draw_rect(Rect2(tam.x / 2 - larg / 2, y - 76, larg, 7), Color(0, 0, 0, 0.6))
		_tela.draw_rect(Rect2(tam.x / 2 - larg / 2, y - 76, larg * eu.pausa / eu.pausa_total, 7), Color("9fb0e8"))
		Arte.texto(_tela, "Pausa da Sword Skill", Vector2(tam.x / 2, y - 82), 14, Color("9fb0e8"))


func _chefes(tam: Vector2) -> void:
	var y := 30.0
	for m: Monstro in mundo.combate.monstros.values():
		if m.tipo < 2 or not m.acordado or m.hp <= 0.0:
			continue
		var larg := minf(520.0, tam.x * 0.4)
		var x := tam.x / 2 - larg / 2
		Arte.texto(_tela, m.nome, Vector2(tam.x / 2, y), 20, Color("ffb0a0") if m.tem(Monstro.FURIOSO) else Color("ffe2ad"))
		# o guardião tem várias barras, uma embaixo da outra
		for i in m.barras:
			var parte: float = m.hp / m.max_hp * m.barras - (m.barras - 1 - i)
			_inclinada(Vector2(x, y + 8 + i * 13), Vector2(larg, 10), parte, Arte.cor_da_vida(m.hp / m.max_hp))
		var by := y + 10 + m.barras * 13
		_tela.draw_rect(Rect2(x, by, larg, 4), Color(0, 0, 0, 0.6))
		_tela.draw_rect(Rect2(x, by, larg * clampf(1.0 if m.tem(Monstro.ABERTO) else m.parte_quebra, 0, 1), 4), Color("ffe27a"))
		y += 44 + m.barras * 13


func _minimapa(tam: Vector2) -> void:
	var m := mundo.mapa
	var e := 5.0
	var o := Vector2(tam.x - m.w * e - 18, 34)
	var nome := "Andar %d  %s" % [mundo.info.andar, mundo.tema.nome]
	var larg := ThemeDB.fallback_font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_esq(nome, Vector2(tam.x - larg - 14, 24), 14)
	_tela.draw_rect(Rect2(o - Vector2(4, 4), Vector2(m.w, m.h) * e + Vector2(8, 8)), Color(0.04, 0.05, 0.1, 0.65))
	for y in m.h:
		for x in m.w:
			if mundo.explorado[y * m.w + x] and not m.solido(x, y):
				_tela.draw_rect(Rect2(o + Vector2(x, y) * e, Vector2(e, e)), Color(0.45, 0.55, 0.75, 0.55))
	var ponto := func(pos: Vector2, r: float, cor: Color): _tela.draw_circle(o + pos / Mapa.BLOCO * e, r, cor)
	for p in mundo.portais:
		if _visto(p.pos):
			ponto.call(p.pos, 3.0, Color("ffd76a"))
	for b in mundo.baus:
		if b.aberto < 0.0 and _visto(b.pos):
			ponto.call(b.pos, 2.5, Color("ffb84a"))
	for mo: Monstro in mundo.combate.monstros.values():
		if _visto(mo.position):
			ponto.call(mo.position, 4.5 if mo.tipo > 1 else 2.0, Color("ff5d5d"))
	for j in mundo.jogadores.values():
		ponto.call(j.position, 3.5, Color("8dff7a") if j == mundo.eu else Color("7fe3ff"))


func _visto(pos: Vector2) -> bool:
	var b := Mapa.bloco(pos)
	return not mundo.mapa.solido(b.x, b.y) and mundo.explorado[b.y * mundo.mapa.w + b.x] != 0


func _escolha(tam: Vector2) -> void:
	Arte.texto(_tela, "Escolha uma bênção: 1, 2 ou 3", Vector2(tam.x / 2, tam.y - 250), 18, Estilo.OURO)
	for i in 3:
		var b: Dictionary = Bencaos.LISTA[_bencaos[i]]
		var r := Rect2(tam.x / 2 - 390 + i * 265, tam.y - 236, 250, 74)
		_tela.draw_rect(r, Estilo.FUNDO)
		_tela.draw_rect(r, Estilo.BORDA, false, 1.5)
		_tela.draw_texture_rect(Arte.icone(b.icone), Rect2(r.position + Vector2(8, 13), Vector2(48, 48)), false)
		_esq("%d. %s" % [i + 1, b.nome], r.position + Vector2(64, 28), 16, Estilo.DESTAQUE)
		_tela.draw_multiline_string(ThemeDB.fallback_font, r.position + Vector2(64, 46), b.desc, HORIZONTAL_ALIGNMENT_LEFT, 180, 12, 2)
