class_name RpgHud
extends CanvasLayer
## Informações na tela, seguindo o GDD DE HUD: status em cima à esquerda, chefe no topo, armas e habilidades embaixo.

const NOME_MES := ["E", "R", "F"]

var campo: RpgCampo
var _c: Control
var _f := ThemeDB.fallback_font
var _rastro := 1.0
var _alfa := 1.0
var _t := 0.0
var _tex := {}
var _pecas := {}
var _p: Control ## por cima: armas e poções em pixel art, e os números delas
var _em: Control ## onde estou desenhando agora


func _ready() -> void:
	layer = 5
	_c = Control.new()
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_c.draw.connect(func(): _em = _c; _desenhar())
	add_child(_c)
	_p = Control.new()
	_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_p.draw.connect(func():
		if campo.eu and not RpgToque.ativo(): # no toque, os botões assumem este lugar
			_em = _p
			_armas(_p.size, campo.eu)
			_skills(_p.size, campo.eu)
			_em = _c)
	add_child(_p)


## Deixa outra tela (os botões de toque) usar as placas, letras e ícones daqui.
func desenhar_em(onde: Control, f: Callable) -> void:
	var antes := _em
	_em = onde
	f.call()
	_em = antes


func _process(delta: float) -> void:
	_t += delta
	var area := RpgToque.area_segura(self)
	for t: Control in [_c, _p]:
		t.position = area.position
		t.size = area.size
	if campo.eu:
		var v: float = campo.eu.hp / maxf(campo.eu.hp_max, 1.0)
		_rastro = maxf(v, move_toward(_rastro, v, delta * 0.6))
		_alfa = move_toward(_alfa, 0.6 if campo.eu.fora_combate > 5.0 and campo.eu.hp >= campo.eu.hp_max else 1.0, delta * 3.0)
	_c.queue_redraw()
	_p.queue_redraw()


## A partir do tamanho 16 usa a fonte pixel, em tamanhos nítidos; abaixo disso, a letra comum.
func _tam(tam: int) -> int:
	return tam if tam < 16 else (24 if tam < 26 else (36 if tam < 40 else 48))


func _largura(s: String, tam: int) -> float:
	return (_f if tam < 16 else RpgVisual.FONTE).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, _tam(tam)).x


func _txt(p: Vector2, s: String, tam := 15, cor := Color.WHITE, larg := -1.0, meio := false) -> void:
	var al := HORIZONTAL_ALIGNMENT_CENTER if meio else HORIZONTAL_ALIGNMENT_LEFT
	if tam < 16:
		_em.draw_string_outline(_f, p, s, al, larg, tam, 5, Color(0.03, 0.04, 0.1, 0.8 * cor.a))
		_em.draw_string(_f, p, s, al, larg, tam, cor)
		return
	# a fonte pixel não tem contorno próprio: ele é a mesma letra desenhada em volta
	var n := _tam(tam)
	var u := n / 12.0
	p = p.round()
	for q in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 2)]:
		_em.draw_string(RpgVisual.FONTE, p + q * u, s, al, larg, n, Color(0.04, 0.05, 0.08, cor.a))
	_em.draw_string(RpgVisual.FONTE, p, s, al, larg, n, cor)


## Uma placa do tema (tipo "Hud": placa, topo, destaque, vaga ou vaga_ativa) do tamanho que for preciso.
func _peca(nome: String, r: Rect2, a := 1.0) -> void:
	if not _pecas.has(nome):
		var o := RpgVisual.tema().get_stylebox(nome, "Hud")
		_pecas[nome] = [o, o.duplicate()]
	var s: StyleBox = _pecas[nome][1]
	if s is StyleBoxFlat:
		s.bg_color.a = _pecas[nome][0].bg_color.a * a
		s.border_color.a = a
	elif s is StyleBoxTexture:
		s.modulate_color.a = a
	_em.draw_style_box(s, r)


func _icone(nome: String, r: Rect2, cor := Color.WHITE) -> void:
	_em.draw_texture_rect(RpgVisual.icone(nome), r, false, cor)


func _barra(r: Rect2, v: float, cor: Color, rastro := -1.0) -> void:
	_c.draw_rect(r.grow(3), Color(0.04, 0.05, 0.08, _alfa))
	_c.draw_rect(r, Color(0.14, 0.18, 0.29, _alfa))
	if rastro > v:
		_c.draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * rastro), r.size.y)), Color(1, 0.85, 0.8, 0.75))
	var l := roundf(r.size.x * clampf(v, 0.0, 1.0))
	var faixa := maxf(2.0, roundf(r.size.y * 0.25))
	_c.draw_rect(Rect2(r.position, Vector2(l, r.size.y)), Color(cor, _alfa))
	_c.draw_rect(Rect2(r.position, Vector2(l, faixa)), Color(cor.lightened(0.4), _alfa))
	if r.size.y > 6.0:
		_c.draw_rect(Rect2(r.position + Vector2(0, r.size.y - faixa), Vector2(l, faixa)), Color(cor.darkened(0.3), _alfa))


func icone_arma(it: Dictionary) -> Texture2D:
	var n := RpgRegras.visual_arma(it)
	if not _tex.has(n):
		_tex[n] = load("res://assets/armas/%s.png" % n)
	return _tex[n]


func _desenhar() -> void:
	var e := campo.eu
	if e == null:
		return
	var tela := _c.size
	var d := RpgFicha.d
	# status
	_peca("placa", Rect2(16, 40, 326, 84 if e.postura <= 0.0 else 94), 0.92 * _alfa)
	_peca("topo", Rect2(16, 12, 326, 34), _alfa)
	_peca("destaque", Rect2(16, 12, 76, 34), _alfa)
	_txt(Vector2(16, 36), "Nv.%d" % int(d.nivel), 16, Color(RpgVisual.CLARO, _alfa), 76, true)
	_txt(Vector2(102, 36), d.nome, 17, Color(RpgVisual.CLARO, _alfa), 230)
	if int(d.pontos) > 0 and campo.chefe_perto() == null:
		_icone("mais", Rect2(346, 18, 22, 22), Color("ffd76a"))
		_txt(Vector2(372, 35), RpgToque.dica("%d pontos (Tab)", "%d pontos") % int(d.pontos), 14, Color("ffd76a"))
	var v: float = e.hp / maxf(e.hp_max, 1.0)
	var cor := Color("5fd66a") if v > 0.5 else (Color("f0d040") if v > 0.25 else Color("f0503c"))
	_barra(Rect2(28, 54, 302, 18), v, cor, _rastro)
	_txt(Vector2(28, 68), "%d / %d" % [mini(ceili(maxf(e.hp, 0.0)), roundi(e.hp_max)), roundi(e.hp_max)], 13, Color(1, 1, 1, _alfa), 302, true)
	_barra(Rect2(28, 79, 302, 9), e.mp / RpgFicha.mp_max(), Color("22b8d6"))
	var treme := Vector2(sin(_t * 70.0) * 4.0, 0) if e.falta_est > 0.0 else Vector2.ZERO
	_barra(Rect2(Vector2(28, 95) + treme, Vector2(302, 9)), e.est / RpgFicha.est_max(), Color("8a8f99") if e.falta_est > 0.0 else Color("dfe87a"))
	_barra(Rect2(28, 111, 302, 4), float(d.xp) / RpgFicha.xp_proximo(), Color("b8a0ff"))
	if e.postura > 0.0:
		_barra(Rect2(28, 121, 302, 5), e.postura / 100.0, Color("ffb03c"))
	var y := 142.0
	for j: RpgJogador in campo.jogadores.values():
		if j != e and campo.duelo.is_empty(): # no duelo, todos aparecem no placar
			_peca("placa", Rect2(16, y, 190, 40), 0.9 * _alfa)
			_txt(Vector2(26, y + 18), j.nome + ("  CAIU!" if j.caido else ""), 13, Color("ff8a7a") if j.caido else Color.WHITE)
			_barra(Rect2(26, y + 25, 170, 7), j.hp / maxf(j.hp_max, 1.0), Color("5fd66a"))
			y += 44.0
	_relogio(tela)
	if campo.duelo.is_empty():
		_chefe(tela)
	else:
		_placar(tela)
	_resumo(tela)
	_mapa(tela, e)
	# recados
	var ry: float = 190.0 if campo.duelos.resumo.is_empty() else 306.0 + 24.0 * campo.duelos.resumo.nomes.size() # embaixo do resumo
	for r in campo.recados:
		_txt(Vector2(0, ry), r[0], 17, Color(r[1], minf(1.0, r[2])), tela.x, true)
		ry += 24.0
	var no_toque := RpgToque.ativo()
	var gy := 330.0 if no_toque else tela.y - 230.0
	for i in campo.ganhos.size():
		var g: Array = campo.ganhos[campo.ganhos.size() - 1 - i]
		_txt(Vector2(tela.x - (230 if no_toque else 330), gy - i * 21.0), g[0], 14, Color(g[1], minf(1.0, g[2])))
	if campo.faixa[1] > 0.0:
		var a := minf(1.0, minf(campo.faixa[1], (3.0 - campo.faixa[1]) * 4.0))
		var lf := _largura(campo.faixa[0], 26) + 90.0
		_peca("topo", Rect2((tela.x - lf) / 2.0, 106, lf, 52), 0.95 * a)
		_txt(Vector2(0, 143), campo.faixa[0], 26, Color(RpgVisual.OURO, a), tela.x, true)
	if not campo.perto.is_empty() and not campo.travado and not no_toque:
		var lp := _largura(campo.perto.txt, 17) + 44.0
		_peca("topo", Rect2((tela.x - lp) / 2.0, tela.y * 0.68 - 26, lp, 40))
		_txt(Vector2(0, tela.y * 0.68 + 1), campo.perto.txt, 17, RpgVisual.CLARO, tela.x, true)
	if e.caido:
		_c.draw_rect(Rect2(-_c.position, _c.get_viewport_rect().size), Color(0.25, 0.0, 0.05, 0.35))
		_txt(Vector2(0, tela.y * 0.45), "VOCÊ CAIU", 42, Color("ff8a7a"), tela.x, true)
		_txt(Vector2(0, tela.y * 0.45 + 36), campo.duelos.texto_caido() if not campo.duelo.is_empty() else "Voltando ao acampamento..." if campo.jogadores.size() == 1 else RpgToque.dica("Um amigo pode levantar você segurando G", "Um amigo pode levantar você"), 17, Color.WHITE, tela.x, true)
	if not campo.duelo.is_empty() and campo.duelo.espera > 0.0:
		_txt(Vector2(0, tela.y * 0.45), "Prepare-se...", 30, Color("ffd76a"), tela.x, true)
	if not campo.travado and not no_toque:
		_c.draw_arc(_c.get_local_mouse_position(), 7.0, 0, TAU, 20, Color(1, 1, 1, 0.8), 1.5)


## Os dois times, com a vida de cada um. O meu fica sempre em azul.
func _placar(tela: Vector2) -> void:
	var d := campo.duelo
	var a := _alfa
	_alfa = 1.0
	for t in 2:
		var ids: Array = d.times[t]
		var meu: bool = t == int(d.meu)
		var x := tela.x / 2.0 + (-292.0 if t == 0 else 42.0)
		_peca("placa", Rect2(x, 12, 250, 10 + 38 * ids.size()), 0.92)
		for i in ids.size():
			var id: int = ids[i]
			var j: RpgJogador = campo.jogadores.get(id)
			var fora: bool = j == null or id in d.caidos
			var y := 30.0 + i * 38.0
			_txt(Vector2(x + 12, y), str(d.nomes[id]) + ("  saiu" if j == null else ("  caiu" if fora else "")), 14, Color("8a93b0") if fora else (Color("9fdcff") if meu else Color("ffa79a")))
			_barra(Rect2(x + 12, y + 7, 226, 8), 0.0 if fora else j.hp / maxf(j.hp_max, 1.0), Color("4aa8ff") if meu else Color("f0503c"))
	var s := int(d.t)
	_txt(Vector2(tela.x / 2.0 - 42, 40), "%d:%02d" % [s / 60, s % 60], 16, RpgVisual.OURO, 84, true)
	_alfa = a


## Quem venceu, em quanto tempo, e o que cada um fez.
func _resumo(tela: Vector2) -> void:
	var r := campo.duelos.resumo
	if r.is_empty():
		return
	var a := minf(1.0, float(r.mostra))
	var ids: Array = r.times[0] + r.times[1]
	var l := 470.0
	var p := Vector2((tela.x - l) / 2.0, 172)
	_peca("placa", Rect2(p + Vector2(0, 28), Vector2(l, 66 + 24 * ids.size())), 0.95 * a)
	_peca("topo", Rect2(p, Vector2(l, 38)), a)
	_txt(p + Vector2(0, 27), r.titulo, 18, Color(RpgVisual.OURO, a), l, true)
	_txt(p + Vector2(18, 60), r.texto, 14, Color(RpgVisual.CLARO, a))
	_txt(p + Vector2(300, 82), "Dano", 13, Color(RpgVisual.APAGADO, a), 70, true)
	_txt(p + Vector2(380, 82), "Parries", 13, Color(RpgVisual.APAGADO, a), 70, true)
	for i in ids.size():
		var y := 104.0 + i * 22.0
		var cor := Color("9fdcff") if ids[i] in r.times[r.meu] else Color("ffa79a")
		_txt(p + Vector2(18, y), str(r.nomes[ids[i]]), 14, Color(cor, a))
		_txt(p + Vector2(300, y), str(roundi(r.dano.get(ids[i], 0.0))), 14, Color(RpgVisual.CLARO, a), 70, true)
		_txt(p + Vector2(380, y), str(int(r.parries.get(ids[i], 0))), 14, Color(RpgVisual.CLARO, a), 70, true)


func _relogio(tela: Vector2) -> void:
	var h := int(campo.hora)
	var noite := h < 120
	_peca("destaque" if noite else "topo", Rect2(tela.x - 150, 154, 90, 34), _alfa)
	_txt(Vector2(tela.x - 150, 178), "%02d:%02d" % [h / 60, h % 60], 16, Color(RpgVisual.CLARO if noite else RpgVisual.OURO, _alfa), 90, true)


func _chefe(tela: Vector2) -> void:
	var alvo := campo.chefe_perto()
	if alvo == null:
		return
	var l := minf(560.0, tela.x * 0.45)
	var x := (tela.x - l) / 2.0
	var a := _alfa
	_alfa = 1.0
	_peca("placa", Rect2(x - 12, 38, l + 24, 42), 0.92)
	_peca("topo", Rect2(x - 12, 10, l + 24, 34))
	_icone("caveira", Rect2(x - 2, 16, 21, 21), Color("ff8a7a"))
	_txt(Vector2(0, 34), "%s   Nv.%d" % [alvo.info.nome + (" (eco)" if alvo.eco else ""), alvo.nivel], 17, RpgVisual.CLARO, tela.x, true)
	_barra(Rect2(x, 49, l, 13), alvo.hp / alvo.hp_max, Color("e0483c"), alvo.dano_mostrado / alvo.hp_max)
	if RpgRegras.CHEFES.has(alvo.tipo):
		for m in [0.6, 0.25]:
			_c.draw_line(Vector2(x + l * m, 48), Vector2(x + l * m, 63), Color.WHITE, 2.0)
	if alvo.atordoado > 0.0:
		_barra(Rect2(x, 67, l, 6), alvo.atordoado / RpgRegras.STAGGER_TEMPO, Color("fff0a0"))
		_txt(Vector2(0, 99), "ATORDOADO!  %.1f" % alvo.atordoado, 18, Color("ffd23c"), tela.x, true)
	else:
		_barra(Rect2(x, 67, l, 6), alvo.postura / alvo.postura_max, Color("ffb03c"))
	_alfa = a


func _armas(tela: Vector2, e: RpgJogador) -> void:
	for i in 3:
		var it := RpgFicha.arma(i)
		var usa := i == e.vaga
		var t := 66.0 if usa else 54.0
		var pulo: float = -10.0 * sin(campo.hud_pulo / 0.4 * PI) if usa else 0.0
		var r := Rect2(24 + i * 74, tela.y - 24 - t + pulo, t, t)
		var pode: bool = e.acao.get("swap", false) and e.acao.t >= e.acao.livre_swap and not usa
		_peca("vaga_ativa" if usa else "vaga", r, (0.95 if usa else 0.85) * _alfa)
		if pode:
			_em.draw_rect(r.grow(1), Color("7dff9a"), false, 3.0)
		if not it.is_empty():
			var tx := icone_arma(it)
			var esc := (t - 12.0) / maxf(tx.get_width(), tx.get_height()) * 1.15
			_em.draw_set_transform(r.get_center(), PI / 4, Vector2(esc, esc))
			_em.draw_texture(tx, -tx.get_size() / 2.0, Color(1, 1, 1, _alfa if usa else 0.65 * _alfa))
			_em.draw_set_transform(Vector2.ZERO)
		_txt(r.position + Vector2(8, 19), str(i + 1), 14, Color(RpgVisual.CLARO, _alfa))
	var a := e.arma()
	if not a.is_empty():
		var m: Dictionary = RpgFicha.d.maestria[a.arma]
		_txt(Vector2(24, tela.y - 98), "%s   Maestria %d" % [RpgRegras.nome_item(a), int(m.nivel)], 14, Color(1, 1, 1, _alfa))


func _skills(tela: Vector2, e: RpgJogador) -> void:
	var it := e.arma()
	if it.is_empty():
		return
	var ativas := RpgFicha.ativas(it.arma)
	var brilha: bool = e.chain_t > 0.0 or e.acao.get("abre_chain", false)
	for i in 3:
		var r := Rect2(tela.x - 24 - (3 - i) * 74, tela.y - 90, 66, 66)
		var sid: String = ativas[i]
		if sid != "":
			var s: Dictionary = RpgRegras.SKILLS[sid]
			var cd: float = e.recargas.get(sid, 0.0)
			_peca("vaga", r, 0.9 * _alfa)
			if brilha and cd <= 0.0:
				_em.draw_rect(r.grow(1), Color("35e0ff").lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 18.0)), false, 3.0)
			_icone_skill(r.get_center(), s, Color(1, 1, 1, _alfa) if cd <= 0.0 else Color(0.5, 0.55, 0.65, _alfa), sid)
			if cd > 0.0:
				var x: float = cd / float(s.cd)
				var d := r.grow(-4)
				_em.draw_rect(Rect2(d.position + Vector2(0, d.size.y * (1.0 - x)), Vector2(d.size.x, d.size.y * x)), Color(0, 0, 0, 0.5))
				_em.draw_arc(r.get_center(), 27.0, -PI / 2, -PI / 2 + TAU * (1.0 - x), 32, Color("35e0ff"), 3.0)
				_txt(r.position + Vector2(0, 42), "%.1f" % cd if cd < 10.0 else str(ceili(cd)), 19, Color.WHITE, 66, true)
		else:
			_peca("vaga", r, 0.7 * _alfa)
			_icone("trancado", Rect2(r.position + Vector2(24, 14), Vector2(20, 20)), Color(0.75, 0.79, 0.9, _alfa))
			_txt(r.position + Vector2(0, 52), "Maestria %d" % [1, 10, 25][i], 10, Color(0.75, 0.79, 0.9, _alfa), 66, true)
		_txt(r.position + Vector2(7, 18), NOME_MES[i], 13, Color(1, 1, 1, _alfa))
	for k in 3:
		var p: String = RpgFicha.d.atalhos[k]
		var r := Rect2(tela.x - 24 - (3 - k) * 56, tela.y - 146, 50, 50)
		_peca("vaga", r, 0.9 * _alfa)
		var n := int(RpgFicha.d.pocoes[p])
		_em.draw_texture_rect(RpgVisual.icone_item({"tipo": "pocao", "k": p}), r.grow(-9), false, Color(1, 1, 1, (1.0 if n > 0 else 0.25) * _alfa))
		if e.pocao_t > 0.0:
			_em.draw_rect(Rect2(r.position + Vector2(4, 4 + 42.0 * (1.0 - e.pocao_t / 6.0)), Vector2(42, 42.0 * e.pocao_t / 6.0)), Color(0, 0, 0, 0.55))
		_txt(r.position + Vector2(6, 16), str(4 + k), 12, Color(1, 1, 1, _alfa))
		_txt(r.position + Vector2(6, 45), str(n), 13, Color(1, 1, 1, _alfa), 39, false)


## O ícone em pixel art da habilidade. Sem arquivo (ou sem "sid"), usa um desenho simples conforme o tipo.
func _icone_skill(c: Vector2, s: Dictionary, cor: Color, sid := "") -> void:
	var tx := RpgVisual.icone_skill(sid) if sid != "" else null
	if tx:
		_em.draw_texture_rect(tx, Rect2((c - Vector2(24, 24)).round(), Vector2(48, 48)), false, cor)
		return
	var tom := Color("8fd8ff") if s.tier == 1 else (Color("ffd76a") if s.tier == 2 else Color("ff8a5a"))
	tom = Color(tom.r * cor.r, tom.g * cor.g, tom.b * cor.b, cor.a)
	match s.tipo:
		"cone":
			for i in mini(int(s.hits), 3):
				_em.draw_arc(c + Vector2(-6 + i * 5, 6), 19.0 - i * 3, -1.9, 0.5, 14, tom, 4.0)
		"linha":
			for i in mini(int(s.hits), 3):
				var o := Vector2(0, (i - (mini(int(s.hits), 3) - 1) * 0.5) * 11.0)
				_em.draw_line(c + o + Vector2(-19, 6), c + o + Vector2(15, -5), tom, 4.0)
				_em.draw_circle(c + o + Vector2(16, -5), 4.0, cor)
		"area":
			_em.draw_arc(c, 18, 0.3, 2.8, 16, tom, 4.0)
			_em.draw_arc(c, 18, 3.4, 5.9, 16, tom, 4.0)
		"alvo":
			_em.draw_arc(c + Vector2(0, 8), 16, 0, TAU, 24, tom, 3.0)
			_em.draw_line(c + Vector2(0, -20), c + Vector2(0, 8), cor, 4.0)
		"proj":
			_em.draw_line(c + Vector2(-18, 12), c + Vector2(14, -10), tom, 4.0)
			_em.draw_circle(c + Vector2(15, -11), 7.0 if s.get("magia", false) else 4.0, cor)
		"aparar":
			_em.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -14), c + Vector2(14, -14), c + Vector2(12, 6), c + Vector2(0, 19), c + Vector2(-12, 6)]), tom)
		_:
			for i in 3:
				_em.draw_circle(c + Vector2(-14 + i * 14, 8 - i * 8), 4.0 + i * 3.0, Color(tom, tom.a * (0.4 + i * 0.3)))


func _mapa(tela: Vector2, e: RpgJogador) -> void:
	var r := Rect2(tela.x - 190, 20, 170, 134)
	_peca("topo", r.grow(5), maxf(_alfa, 0.8))
	_c.draw_rect(r.grow(-1), Color(0.05, 0.09, 0.1, 0.95))
	var esc := 0.075
	var c := r.get_center()
	var dentro := r.grow(-2)
	var ponto := func(p: Vector2, cor: Color, raio: float, preso := false) -> void:
		var q: Vector2 = c + (p - e.position) * esc
		if preso:
			q = q.clamp(dentro.position, dentro.end)
		if dentro.has_point(q) or preso:
			_c.draw_circle(q, raio, cor)
	_c.draw_rect(dentro, Color(RpgChao.REGIOES[RpgChao.regiao(e.position.x)].luz.darkened(0.72), 0.5))
	for a in campo.chao.agua:
		var q: Vector2 = c + (a[0] - e.position) * esc
		if dentro.grow(-4).has_point(q):
			_c.draw_circle(q, a[1] * esc, Color(RpgChao.REGIOES[RpgChao.regiao(a[0].x)].luz.darkened(0.35), 0.75))
	for i in range(-28, 29):
		var x := e.position.x + i * 40.0
		if x > 600.0 and x < RpgChao.TRONO.x:
			ponto.call(Vector2(x, RpgChao.caminho_y(x)), Color("a08860", 0.6), 2.5)
	ponto.call(RpgChao.FOGUEIRA, Color("ffb060"), 5.0, true)
	for i: RpgInimigo in campo.inimigos.values():
		if i.tipo != "boneco" and i.tipo != "kaelen":
			ponto.call(i.position, Color("ff5a4a"), 5.0 if i.chefe() else 2.5)
	for j: RpgJogador in campo.jogadores.values():
		if j != e:
			ponto.call(j.position, Color("ff5a4a") if campo.eh_rival(j.id) else Color("7ff0ff"), 4.0, true)
	_c.draw_circle(c, 4.0, Color.WHITE)
	_c.draw_line(c, c + e.olhar * 9.0, Color.WHITE, 2.0)
