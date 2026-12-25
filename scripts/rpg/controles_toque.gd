class_name RpgToque
extends CanvasLayer
## Controles de toque: joystick, ataque, habilidades, armas, poções, falar e menu.
## Cada dedo é seguido pelo próprio número, então dá para andar, mirar e atacar ao mesmo tempo.
## Só avisa o campo.gd e chama eu.apertou(); as regras da luta são as mesmas do teclado.

const MODOS := ["Automático", "Ligado", "Desligado"]
const TAMANHOS := [80, 90, 100, 115, 130]
const OPACIDADES := [40, 55, 70, 85, 100]
const RATO := 1000 ## número do "dedo" quando se usa o mouse, para testar no PC
const RAIO_ANEL := 78.0
const ZONA_MORTA := 0.16
const ARRASTE := 24.0 ## quanto o dedo precisa andar para virar mira manual
const MIRA_CHEIA := 95.0 ## arraste que leva a habilidade de área até o alcance máximo

## nome: [de que canto (-1 esquerda, 1 direita), x e y a partir desse canto de baixo, raio]
const LUGARES := {
	"atacar": [1, 125.0, 130.0, 62.0], "esquiva": [1, 235.0, 58.0, 42.0], "parry": [1, 262.0, 158.0, 38.0],
	"skill1": [1, 238.0, 254.0, 40.0], "skill2": [1, 145.0, 262.0, 40.0], "skill3": [1, 52.0, 240.0, 40.0],
	"pocao1": [1, 190.0, 338.0, 29.0], "pocao2": [1, 120.0, 338.0, 29.0], "pocao3": [1, 50.0, 338.0, 29.0],
	"arma1": [-1, 300.0, 56.0, 36.0], "arma2": [-1, 380.0, 56.0, 36.0], "arma3": [-1, 460.0, 56.0, 36.0]}
const FALAR := Vector2(250, 56)

static var forcado := -1 ## usado pelos testes: 1 = ligado, 2 = desligado
static var margens := Vector4.ZERO ## usado pelos testes: recorte de tela (esquerda, cima, direita, baixo)

var campo: RpgCampo
var hud: RpgHud
var painel: RpgPainel
var andar := Vector2.ZERO
var _tela: Control
var _dedos := {} ## número do dedo -> {"b": botão, "ini", "pos", "mira"}
var _base := Vector2.ZERO ## centro do anel do joystick
var _pino := Vector2.ZERO
var _manual := Vector2.ZERO ## mira escolhida com o dedo, em distância no mundo
var _manual_t := 0.0 ## continua valendo um instante depois de soltar, para a flecha sair certa
var _alvo: Node2D
var _t := 0.0


# ------------------------------------------------------------ quando usar e onde cabe

static func modo() -> int:
	return forcado if forcado >= 0 else int(Progresso.dados.get("toque", 0))


static func ativo() -> bool:
	match modo():
		1: return true
		2: return false
	return celular() or DisplayServer.is_touchscreen_available()


static func celular() -> bool:
	return OS.has_feature("mobile")


## Escolhe o texto certo para quem joga no teclado ou no toque.
static func dica(teclado: String, toque: String) -> String:
	return toque if ativo() else teclado


## Próximo valor de uma lista de opções.
static func proximo(lista: Array, atual: int) -> int:
	return lista[(lista.find(atual) + 1) % lista.size()]


## Parte da tela sem recorte da câmera nem barra de gestos, na medida da interface.
static func area_segura(no: Node) -> Rect2:
	var v := no.get_viewport()
	var tudo := v.get_visible_rect()
	if celular():
		var janela := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
		var livre := Rect2(DisplayServer.get_display_safe_area()).intersection(janela)
		if livre.size.x > 0.0 and livre.size.y > 0.0:
			livre.position -= janela.position
			tudo = tudo.intersection(v.get_final_transform().affine_inverse() * livre)
	return tudo.grow_individual(-margens.x, -margens.y, -margens.z, -margens.w)


# ------------------------------------------------------------ montar

func _ready() -> void:
	layer = 6 # acima do hud, abaixo dos menus
	process_priority = -10 # o dedo é lido antes de o jogador andar
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tela.draw.connect(_desenhar)
	add_child(_tela)


func mostrando() -> bool:
	return ativo() and campo.eu != null and not campo.travado and not campo.eu.caido


func _process(delta: float) -> void:
	_t += delta
	visible = mostrando()
	if not visible:
		soltar_tudo()
		return
	if _manual_t > 0.0:
		_manual_t -= delta
		if _manual_t <= 0.0:
			_manual = Vector2.ZERO
	_alvo = _achar_alvo()
	if not _tem("andar"):
		_base = _base_parada()
		_pino = _pino.lerp(Vector2.ZERO, minf(1.0, delta * 18.0))
	_tela.queue_redraw()


func _notification(o: int) -> void:
	if o == NOTIFICATION_APPLICATION_FOCUS_OUT or o == NOTIFICATION_APPLICATION_PAUSED:
		soltar_tudo()


func soltar_tudo() -> void:
	_dedos.clear()
	andar = Vector2.ZERO
	_pino = Vector2.ZERO
	_manual = Vector2.ZERO
	_manual_t = 0.0
	_alvo = null


func tamanho() -> float:
	return float(Progresso.dados.get("toque_tam", 100)) / 100.0


## [centro, raio] de um botão. O raio é metade do lado da placa, com uma folga para o dedo.
func lugar(b: String) -> Array:
	var a := area_segura(self)
	var k := tamanho()
	if b == "menu":
		return [Vector2(a.end.x - 238.0, a.position.y + 43.0), 32.0]
	var l: Array = LUGARES[b]
	var x: float = a.end.x - l[1] * k if l[0] > 0 else a.position.x + l[1] * k
	return [Vector2(x, a.end.y - l[2] * k), l[3] * k]


func placa_falar() -> Rect2:
	var a := area_segura(self)
	var k := tamanho()
	return Rect2(Vector2(a.end.x - 300.0 * k - FALAR.x, a.end.y - 262.0 * k), FALAR)


func _base_parada() -> Vector2:
	var a := area_segura(self)
	return Vector2(a.position.x + 135.0 * tamanho(), a.end.y - 140.0 * tamanho())


# ------------------------------------------------------------ dedos

func _input(ev: InputEvent) -> void:
	var i := -1
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		i = ev.index
	elif ev is InputEventMouse and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if ev is InputEventMouseMotion or ev.button_index == MOUSE_BUTTON_LEFT:
			i = RATO
	if i < 0:
		return
	if ev is InputEventScreenDrag or ev is InputEventMouseMotion:
		if _dedos.has(i):
			_mover(i, ev.position)
			get_viewport().set_input_as_handled()
	elif ev.pressed:
		if mostrando() and _apertar(i, ev.position):
			get_viewport().set_input_as_handled()
	elif _dedos.has(i):
		_soltar(i, ev.is_canceled())
		get_viewport().set_input_as_handled()


func _tem(b: String) -> bool:
	return _dedos.values().any(func(d): return d.b == b)


## Usado pelo campo no lugar de Input.is_action_pressed.
func segurando(a: String) -> bool:
	return _tem(a)


func usando_mouse() -> bool:
	return _dedos.has(RATO)


func botao_em(p: Vector2) -> String:
	if not campo.perto.is_empty() and placa_falar().grow(8).has_point(p):
		return "falar"
	var melhor := ""
	var nota := 1.18 # um pouco de folga em volta do desenho
	for b in LUGARES.keys() + ["menu"]:
		var l := lugar(b)
		var n: float = p.distance_to(l[0]) / l[1]
		if n < nota:
			nota = n
			melhor = b
	return melhor


func _apertar(i: int, p: Vector2) -> bool:
	var b := botao_em(p)
	if b == "":
		var a := area_segura(self)
		if p.x > a.position.x + a.size.x * 0.42 or p.y < a.position.y + a.size.y * 0.36 or _tem("andar"):
			return false
		b = "andar"
		# o anel nasce embaixo do dedo, sem sair da tela
		var r := RAIO_ANEL * tamanho()
		_base = p.clamp(a.position + Vector2(r, r), a.end - Vector2(r, r))
	elif _tem(b):
		return true
	_dedos[i] = {"b": b, "ini": p, "pos": p, "mira": false}
	var eu := campo.eu
	match b:
		"andar": _mover(i, p)
		"menu":
			_dedos.erase(i)
			painel.abrir("mochila")
		"falar":
			if campo.perto.k != "amigo": # para levantar um amigo é só continuar segurando
				_dedos.erase(i)
				campo.interagir()
		"skill1", "skill2", "skill3":
			if not _skill_de_area(b):
				_agir(b)
		"atacar":
			_manual = Vector2.ZERO
			_manual_t = 0.0
			_agir(b)
		_: eu.apertou(b)
	return true


func _agir(b: String) -> void:
	campo.eu.mira = campo.mira_de(campo.eu)
	campo.eu.apertou(b)


func _mover(i: int, p: Vector2) -> void:
	var d: Dictionary = _dedos[i]
	d.pos = p
	if d.b == "andar":
		var r := RAIO_ANEL * tamanho()
		_pino = (p - _base).limit_length(r)
		var f := _pino.length() / r
		andar = _pino.normalized() * clampf((f - ZONA_MORTA) / (0.75 - ZONA_MORTA), 0.0, 1.0)
		return
	var v: Vector2 = p - d.ini
	if d.b == "atacar" and (d.mira or v.length() > ARRASTE):
		d.mira = true
		if v.length() > 6.0:
			_manual = v.normalized() * 300.0
	elif d.b.begins_with("skill") and _skill_de_area(d.b):
		d.mira = v.length() > ARRASTE # voltar o dedo ao botão devolve a mira automática
		_manual = v.limit_length(MIRA_CHEIA) / MIRA_CHEIA * float(_skill(d.b).alcance) * RpgRegras.M if d.mira else Vector2.ZERO


func _soltar(i: int, cancelado := false) -> void:
	var d: Dictionary = _dedos[i]
	_dedos.erase(i)
	if d.b == "andar":
		andar = Vector2.ZERO
	elif d.b.begins_with("skill") and _skill_de_area(d.b) and not cancelado and mostrando():
		if not d.mira:
			var s := _skill(d.b)
			var perto := _mais_perto((float(s.alcance) + float(s.r)) * RpgRegras.M)
			_manual = perto.position - campo.eu.position if perto else Vector2.ZERO
		_agir(d.b)
	if d.b == "atacar" or d.b.begins_with("skill"):
		_manual_t = 0.2 if _manual != Vector2.ZERO else 0.0


func _skill(b: String) -> Dictionary:
	var it := campo.eu.arma()
	if it.is_empty():
		return {}
	var sid: String = RpgFicha.ativas(it.arma)[int(b.right(1)) - 1]
	return RpgRegras.SKILLS[sid] if sid != "" else {}


func _skill_de_area(b: String) -> bool:
	return _skill(b).get("tipo", "") == "alvo"


# ------------------------------------------------------------ mira

## Para onde mirar, a partir do jogador: o dedo, senão o inimigo mais perto, senão para onde ele anda.
func vetor_mira() -> Vector2:
	if _manual != Vector2.ZERO:
		return _manual
	var eu := campo.eu
	if is_instance_valid(_alvo) and _alvo.position != eu.position:
		return _alvo.position - eu.position
	return (andar.normalized() if andar != Vector2.ZERO else eu.olhar) * 120.0


func _alcance() -> float:
	var it := campo.eu.arma()
	if it.is_empty():
		return 200.0
	return maxf(float(RpgRegras.ARMAS[it.arma].r) * RpgRegras.M + 60.0, 210.0)


func _mais_perto(alcance: float) -> Node2D:
	var eu := campo.eu
	var melhor: Node2D = null
	var nota := 1e9
	for e: Node2D in campo.alvos({"forma": "circulo", "p": eu.position, "d": eu.mira, "r": alcance}):
		var n := e.position.distance_to(eu.position)
		if e == _alvo:
			n *= 0.75 # não fica pulando entre dois inimigos na mesma distância
		if n < nota:
			nota = n
			melhor = e
	return melhor


func _achar_alvo() -> Node2D:
	if not is_instance_valid(_alvo):
		_alvo = null
	return _mais_perto(_alcance())


## Tem um golpe que dá para aparar chegando agora?
func _hora_do_parry() -> bool:
	for g in campo.golpes:
		if g.get("parry", true) and float(g.aviso) - float(g.t) < 0.45 and campo.inimigos.has(g.i):
			if campo.inimigos[g.i].position.distance_to(campo.eu.position) < 260.0:
				return true
	return false


# ------------------------------------------------------------ desenho

func _desenhar() -> void:
	if not mostrando(): # ao entrar no mundo de um amigo, o personagem demora um pouco a chegar
		return
	hud.desenhar_em(_tela, _botoes)


func _placa(b: String, a: float, aceso := false) -> Rect2:
	var l := lugar(b)
	var lado: float = roundf(l[1] * (0.86 if _tem(b) else 0.92))
	var r := Rect2(l[0] - Vector2(lado, lado), Vector2(lado, lado) * 2.0)
	hud._peca("vaga_ativa" if aceso or _tem(b) else "vaga", r, a)
	return r


## Escurece a parte da placa que ainda está recarregando.
func _recarga(r: Rect2, parte: float) -> void:
	var d := r.grow(-4)
	var h := d.size.y * clampf(parte, 0.0, 1.0)
	_tela.draw_rect(Rect2(d.position + Vector2(0, d.size.y - h), Vector2(d.size.x, h)), Color(0, 0, 0, 0.55))


func _borda(r: Rect2, cor: Color) -> void:
	_tela.draw_rect(r.grow(1), cor, false, 4.0)


func _figura(tx: Texture2D, r: Rect2, cor: Color, giro := 0.0) -> void:
	var esc := r.size.x / maxf(tx.get_width(), tx.get_height())
	_tela.draw_set_transform(r.get_center(), giro, Vector2(esc, esc))
	_tela.draw_texture(tx, -tx.get_size() / 2.0, cor)
	_tela.draw_set_transform(Vector2.ZERO)


func _botoes() -> void:
	var eu := campo.eu
	var k := tamanho()
	var op := float(Progresso.dados.get("toque_opac", 70)) / 100.0
	var forca := func(b: String) -> float: return 1.0 if _tem(b) else op
	_desenhar_mira()
	# joystick
	var a: float = forca.call("andar")
	var anel := Rect2(_base - Vector2.ONE * RAIO_ANEL * k, Vector2.ONE * RAIO_ANEL * k * 2.0)
	_tela.draw_circle(_base, RAIO_ANEL * k, Color(0.07, 0.1, 0.18, 0.55 * a), true, -1.0, false)
	_tela.draw_circle(_base, RAIO_ANEL * k, Color(0.04, 0.05, 0.08, a), false, 5.0, false)
	_tela.draw_circle(_base, RAIO_ANEL * k - 5.0, Color(0.24, 0.31, 0.45, a), false, 4.0, false)
	_tela.draw_circle(_base + _pino, 34.0 * k, Color(0.04, 0.05, 0.08, a), true, -1.0, false)
	_tela.draw_circle(_base + _pino, 29.0 * k, Color(Color("00b8d4") if _tem("andar") else Color("3d4f73"), a), true, -1.0, false)
	# armas
	var it := eu.arma()
	for i in 3:
		var b := "arma%d" % (i + 1)
		var arma := RpgFicha.arma(i)
		var usa := i == eu.vaga
		a = forca.call(b)
		var r := _placa(b, a, usa)
		if not arma.is_empty():
			_figura(hud.icone_arma(arma), r.grow(-10.0 * k), Color(1, 1, 1, a if usa else 0.75 * a), PI / 4)
			if not usa and eu.acao.get("swap", false) and eu.acao.t >= eu.acao.livre_swap:
				_borda(r, Color("7dff9a").lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 22.0)))
	if not it.is_empty():
		var l := lugar("arma1")
		hud._txt(l[0] + Vector2(-l[1], -l[1] - 8.0), "%s   Maestria %d" % [RpgRegras.nome_item(it), int(RpgFicha.d.maestria[it.arma].nivel)], 14, Color(1, 1, 1, op))
	# atacar
	a = forca.call("atacar")
	var r := _placa("atacar", a)
	if not it.is_empty():
		_figura(hud.icone_arma(it), r.grow(-18.0 * k), Color(1, 1, 1, a), PI / 4)
	var puxou := eu.arco_t / 0.6 if eu.arco_t >= 0.0 else (campo.carga() if it.get("arma", "") != "arco" else 0.0)
	if puxou > 0.0:
		_tela.draw_arc(r.get_center(), r.size.x * 0.4, -PI / 2, -PI / 2 + TAU * minf(puxou, 1.0), 32, Color("ffd76a") if puxou >= 1.0 else Color.WHITE, 5.0)
	# parry
	a = forca.call("parry")
	var agora := _hora_do_parry()
	r = _placa("parry", 1.0 if agora else a)
	_simbolo(r.get_center(), {"tipo": "aparar", "tier": 2 if agora else 1}, Color(1, 1, 1, 1.0 if agora else a), k)
	if agora:
		_borda(r, Color("ffd76a").lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 26.0)))
	# esquiva
	a = forca.call("esquiva")
	r = _placa("esquiva", a)
	var sem := eu.est < RpgFicha.custo_esquiva()
	var treme := Vector2(sin(_t * 70.0) * 4.0, 0) if eu.falta_est > 0.0 else Vector2.ZERO
	_figura(RpgVisual.icone_item({"tipo": "armadura", "peca": "botas"}), Rect2(r.position + treme, r.size).grow(-14.0 * k), Color(0.55, 0.55, 0.6, a) if sem else Color(1, 1, 1, a))
	if sem:
		_borda(r, Color("ff8a7a"))
	_habilidades(forca, k)
	_pocoes(forca, k)
	# menu
	a = forca.call("menu")
	r = _placa("menu", a)
	hud._icone("grade", r.grow(-14.0), Color(1, 1, 1, a))
	if int(RpgFicha.d.pontos) > 0:
		_tela.draw_rect(Rect2(r.end.x - 14.0, r.position.y - 2.0, 16, 16), Color("0a0c14"))
		_tela.draw_rect(Rect2(r.end.x - 11.0, r.position.y + 1.0, 10, 10), Color("ffd76a"))
	_falar()


func _simbolo(c: Vector2, s: Dictionary, cor: Color, k: float, sid := "") -> void:
	_tela.draw_set_transform(c, 0.0, Vector2(k, k))
	hud._icone_skill(Vector2.ZERO, s, cor, sid)
	_tela.draw_set_transform(Vector2.ZERO)


func _habilidades(forca: Callable, k: float) -> void:
	var eu := campo.eu
	if eu.arma().is_empty():
		return
	var brilha: bool = eu.chain_t > 0.0 or eu.acao.get("abre_chain", false)
	var ativas := RpgFicha.ativas(eu.arma().arma)
	for i in 3:
		var b := "skill%d" % (i + 1)
		var a: float = forca.call(b)
		var r := _placa(b, a)
		var meio := r.get_center()
		if ativas[i] == "":
			hud._icone("trancado", Rect2(meio + Vector2(-10, -20), Vector2(20, 20)), Color(0.75, 0.79, 0.9, a))
			hud._txt(Vector2(r.position.x, meio.y + 17.0), "Maestria %d" % [1, 10, 25][i], 11, Color(0.75, 0.79, 0.9, a), r.size.x, true)
			continue
		var s: Dictionary = RpgRegras.SKILLS[ativas[i]]
		var cd: float = eu.recargas.get(ativas[i], 0.0)
		_simbolo(meio, s, Color(1, 1, 1, a) if cd <= 0.0 else Color(0.5, 0.55, 0.65, a), k, ativas[i])
		if cd > 0.0:
			_recarga(r, cd / float(s.cd))
			_tela.draw_arc(meio, r.size.x * 0.4, -PI / 2, -PI / 2 + TAU * (1.0 - cd / float(s.cd)), 32, Color("35e0ff"), 3.0)
			hud._txt(Vector2(r.position.x, meio.y + 9.0), "%.1f" % cd if cd < 10.0 else str(ceili(cd)), 19, Color.WHITE, r.size.x, true)
		elif brilha:
			_borda(r, Color("35e0ff").lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 18.0)))
		elif eu.mp < float(s.mp) or eu.est < float(s.est):
			_recarga(r, 1.0)


func _pocoes(forca: Callable, k: float) -> void:
	for i in 3:
		var b := "pocao%d" % (i + 1)
		var a: float = forca.call(b)
		var r := _placa(b, a)
		var p: String = RpgFicha.d.atalhos[i]
		var n := int(RpgFicha.d.pocoes[p])
		_figura(RpgVisual.icone_item({"tipo": "pocao", "k": p}), r.grow(-9.0 * k), Color(1, 1, 1, a if n > 0 else 0.25 * a))
		if campo.eu.pocao_t > 0.0:
			_recarga(r, campo.eu.pocao_t / 6.0)
		hud._txt(Vector2(r.position.x + 6.0, r.end.y - 6.0), str(n), 14, Color(1, 1, 1, a))


func _falar() -> void:
	if campo.perto.is_empty():
		return
	var r := placa_falar()
	hud._peca("vaga_ativa" if _tem("falar") else "topo", r, 0.95)
	var s: String = {"ferreiro": "Forja", "mercador": "Loja", "treinador": "Treinador", "fogueira": "Descansar", "altar": "Relógio", "amigo": "Segure: levantar"}[campo.perto.k]
	if campo.perto.k == "amigo":
		var f := campo.levantando()
		_tela.draw_rect(Rect2(r.position + Vector2(8, r.size.y - 14.0), Vector2((r.size.x - 16.0) * f, 7)), Color("7dff9a"))
	hud._txt(r.position + Vector2(0, 35), s, 17, RpgVisual.CLARO, r.size.x, true)


## Marca o alvo da mira automática, ou o lugar escolhido com o dedo.
func _desenhar_mira() -> void:
	var eu := campo.eu
	var t := campo.get_viewport().get_canvas_transform()
	var z := t.get_scale().x
	var skill := ""
	for d in _dedos.values():
		if d.b.begins_with("skill"):
			skill = d.b
	if skill != "" and _skill_de_area(skill):
		var s := _skill(skill)
		var alcance := float(s.alcance) * RpgRegras.M
		var perto := _mais_perto(alcance + float(s.r) * RpgRegras.M)
		var onde := _manual if _manual != Vector2.ZERO else (perto.position - eu.position if perto else vetor_mira())
		_tela.draw_arc(t * eu.position, alcance * z, 0, TAU, 64, Color(0.2, 0.88, 1.0, 0.45), 2.0)
		_tela.draw_circle(t * (eu.position + onde.limit_length(alcance)), float(s.r) * RpgRegras.M * z, Color(0.2, 0.88, 1.0, 0.28))
	elif _manual != Vector2.ZERO:
		var de := t * (eu.position + Vector2(0, -22))
		var d := _manual.normalized()
		_tela.draw_dashed_line(de + d * 34.0, de + d * minf(_alcance() * z, 420.0), Color(1, 1, 1, 0.7), 4.0, 14.0)
	elif is_instance_valid(_alvo):
		var p := t * _alvo.position
		for q in [-1.0, 1.0]: # duas cantoneiras nos pés do alvo
			_tela.draw_polyline(PackedVector2Array([p + Vector2(q * 16.0, 12), p + Vector2(q * 28.0, 12), p + Vector2(q * 28.0, 0)]), Color("ffd76a"), 3.0)
