class_name RpgInimigo
extends Node2D
## Um inimigo. Só o host pensa por ele; os outros PCs mostram o que chega pela rede.

var campo: RpgCampo
var id := 0
var tipo := "orc"
var nivel := 1
var eco := false ## versão de treino do Kaelen, no nível do jogador
var info: Dictionary
var raio := 16.0
var olhar := Vector2.DOWN
var hp := 1.0
var hp_max := 1.0
var postura := 0.0
var postura_max := 50.0
var atordoado := 0.0
var espelho := 0.0
var fase := 1
var morto := false
var andando := false
var destino := Vector2.ZERO
var pisca := 0.0
var aviso := {} ## golpe que está sendo preparado (para desenhar)
var dano_mostrado := 1.0
var _sprites := {}
var _tempo := 0.0

# só no host
var origem := Vector2.ZERO
var ponto := -1
var alvo: RpgJogador
var fila: Array = []
var passo := {}
var passo_t := 0.0
var espera := 1.0
var lento_t := 0.0
var lento_f := 1.0
var sangue: Array = [] ## [tempo, dano por segundo, dono]
var sem_golpe := 0.0
var passeio := Vector2.ZERO
var canal := false
var vezes := 0
var nome_ataque := ""
var sozinho_t := 0.0
var participantes := {}
var grupo := 0 ## para quantos jogadores a vida do chefe está ajustada (0 = ainda não ajustou)
var heroi: Heroi
var folha := {} ## chefes com folha de quadros própria: animação -> {tex, w, h, col, n, acerto, ox, oy}
var _anim := "parado"
var _quadro := 0.0


func preparar(t: String, n: int, pessoas := 1, treino := false) -> void:
	tipo = t
	nivel = n
	eco = treino
	info = RpgRegras.INIMIGOS[t]
	raio = info.raio
	var chefe: bool = info.get("chefe", false)
	hp_max = RpgRegras.tab(RpgRegras.T_HP_CHEFE if chefe else RpgRegras.T_HP_COMUM, n) * float(info.get("hp", 1.0))
	postura_max = 100.0 if chefe else 50.0
	if chefe:
		var i := clampi(pessoas, 1, 4) - 1
		hp_max *= RpgRegras.HP_POR_GRUPO[i]
		postura_max *= RpgRegras.POSTURA_POR_GRUPO[i]
	if t == "boneco":
		hp_max = 100000.0
		postura_max = 100.0
	hp = hp_max
	dano_mostrado = hp


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	origem = position
	destino = position
	if info.has("heroi"):
		heroi = Heroi.new()
		heroi.id = info.heroi
		heroi.scale = Vector2.ONE * info.esc
		add_child(heroi)
	elif info.has("folha"):
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/chefe/%s.json" % info.folha))
		for a in j:
			folha[a] = j[a]
			folha[a].tex = load("res://assets/chefe/%s_%s.png" % [info.folha, a])
	elif info.spr != "":
		for a in ["parado", "correr"]:
			_sprites[a] = load("res://assets/mundo/%s_%s.png" % [info.spr, a])
	if info.has("arma"):
		_sprites.arma = load("res://assets/armas/%s.png" % info.arma)


func chefe() -> bool:
	return info.get("chefe", false)


func comum() -> bool:
	return not chefe() and tipo != "boneco"


func atacando() -> bool:
	return not passo.is_empty() or not fila.is_empty()


func velocidade() -> float:
	return float(info.vel) * (RpgRegras.AGILIDADE if comum() else 1.0)


func em_aviso() -> bool:
	return not aviso.is_empty()


func defesa() -> float:
	if tipo == "boneco":
		return 15.0
	var d := RpgRegras.tab(RpgRegras.T_DEF_CHEFE if chefe() else RpgRegras.T_DEF_COMUM, nivel)
	return d * 0.5 if tipo == "kaelen" and fase == 3 else d


func ataque(g: Dictionary) -> float:
	var t: Array = {"comum": RpgRegras.T_ATQ_COMUM, "leve": RpgRegras.T_ATQ_LEVE, "pesado": RpgRegras.T_ATQ_PESADO}[g.forca]
	return RpgRegras.tab(t, nivel) * float(g.get("x", 1.0))


func _process(delta: float) -> void:
	_tempo += delta
	pisca = maxf(0.0, pisca - delta)
	dano_mostrado = move_toward(dano_mostrado, hp, hp_max * delta * 0.8)
	if not aviso.is_empty():
		aviso.t += delta
		if aviso.t > aviso.aviso + 0.25:
			aviso = {}
	if campo.sou_host():
		if not morto:
			_pensar(delta)
	else:
		position = position.lerp(destino, minf(1.0, delta * 12.0))
		atordoado = maxf(0.0, atordoado - delta)
		espelho = maxf(0.0, espelho - delta)
	if heroi:
		_animar_heroi()
	elif not folha.is_empty():
		_animar_folha(delta)
	queue_redraw()


# ------------------------------------------------------------ cérebro (host)

func _pensar(delta: float) -> void:
	_sangrar(delta)
	if morto:
		return
	if atordoado > 0.0:
		atordoado -= delta
		if atordoado <= 0.0:
			postura = 0.0
			espera = 0.6
		return
	sem_golpe += delta
	if sem_golpe > 4.0 and postura > 0.0:
		postura = maxf(0.0, postura - 5.0 * delta)
	if tipo == "boneco":
		hp = minf(hp_max, hp + hp_max * delta * 0.2) if sem_golpe > 3.0 else hp
		return
	var ritmo := 1.0
	if lento_t > 0.0:
		lento_t -= delta
		ritmo = lento_f
	espelho = maxf(0.0, espelho - delta)
	_ajustar_ao_grupo()
	_escolher_alvo(delta)
	if not passo.is_empty():
		_executar(delta)
		return
	if alvo == null:
		_passear(delta)
		return
	if not fila.is_empty():
		espera -= delta * ritmo * (RpgRegras.RITMO_ATAQUE if comum() else 1.0)
		if espera <= 0.0:
			_preparar_passo(fila.pop_front())
		return
	var v: Vector2 = alvo.position - position
	olhar = v.normalized() if v != Vector2.ZERO else olhar
	espera -= delta * ritmo * (1.4 if fase == 3 else 1.0) * (RpgRegras.RITMO_ATAQUE if comum() else 1.0)
	if espelho > 0.0:
		andando = false
		return
	var perto: float = info.alcance * RpgRegras.M
	var minha_vez := not comum() or campo.tem_vez(self)
	if not minha_vez:
		perto += 60.0 # espera a vez um pouco mais longe
	var longe: bool = v.length() > perto
	if longe:
		var para := v.normalized()
		for o: RpgInimigo in campo.inimigos.values():
			if o != self and not o.morto and o.position.distance_squared_to(position) < 1900.0:
				para += (position - o.position).normalized() * 0.7
		position = campo.andar(position, position + para.normalized() * velocidade() * ritmo * (1.4 if fase == 3 else 1.0) * delta, raio)
	andando = longe
	if minha_vez and espera <= 0.0 and (not longe or (chefe() and v.length() < 9.0 * RpgRegras.M)):
		_escolher_ataque(v.length() / RpgRegras.M)


## O Guardião e o Mordekaiser já estão no mapa quando os amigos chegam. Até o primeiro golpe,
## a vida deles acompanha quantos jogadores estão por perto.
func _ajustar_ao_grupo() -> void:
	if not chefe() or eco or tipo == "kaelen" or hp < hp_max or postura > 0.0:
		return
	var n := 0
	for j: RpgJogador in campo.jogadores.values():
		if j.position.distance_to(position) < 1500.0 and not campo.em_duelo(j.id):
			n += 1
	if n == 0 or n == grupo:
		return
	grupo = n
	preparar(tipo, nivel, n)
	campo.resultado.rpc(id, 0.0, "normal", hp, 0.0, postura_max, 0.0)


func _escolher_alvo(delta: float) -> void:
	var melhor: RpgJogador = null
	var limite: float = (11.0 if chefe() else 5.5) * RpgRegras.M
	if alvo != null:
		limite = (20.0 if chefe() else 10.0) * RpgRegras.M
	for j: RpgJogador in campo.jogadores.values():
		if j.caido or campo.em_duelo(j.id):
			continue
		var d := j.position.distance_to(position)
		if d < limite and j.position.distance_to(origem) < 24.0 * RpgRegras.M:
			limite = d
			melhor = j
	if melhor != null:
		sozinho_t = 0.0
		if alvo == null:
			espera = randf_range(0.3, 0.8)
		alvo = melhor
		return
	if alvo != null or hp < hp_max:
		sozinho_t += delta
		if sozinho_t > 2.0:
			alvo = null
			fila = []
			if chefe():
				campo.chefe_desistiu(self)
			else:
				hp = minf(hp_max, hp + hp_max * 0.25 * delta)


func _passear(delta: float) -> void:
	espera -= delta
	if espera <= 0.0:
		espera = randf_range(1.5, 4.0)
		passeio = origem + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 90.0) if randf() < 0.6 else position
	var v := passeio - position
	andando = passeio != Vector2.ZERO and v.length() > 6.0
	if andando:
		olhar = v.normalized()
		position = campo.andar(position, position + olhar * velocidade() * 0.45 * delta, raio)


func _escolher_ataque(dist: float) -> void:
	if not RpgRegras.CHEFES.has(tipo):
		var opcoes: Array = info.ataques
		var ataque_novo: Array = opcoes.pick_random()
		if tipo == "guardiao" and dist > 3.6:
			ataque_novo = opcoes[1]
		elif tipo == "guardiao" and dist <= 3.6:
			ataque_novo = opcoes[[0, 0, 2].pick_random()]
		fila = ataque_novo.duplicate()
		_preparar_passo(fila.pop_front())
		return
	var nomes := []
	var golpes: Dictionary = RpgRegras.CHEFES[tipo]
	for k: String in golpes:
		var a: Dictionary = golpes[k]
		if not fase in a.fases or k == nome_ataque:
			continue
		if dist > 4.5 and a.get("perto", false) or dist < 3.0 and a.passos.size() > 0 and a.passos[0].get("puxa", false):
			continue
		if dist > 4.5 and k in ["arco_duplo", "espelho", "quatro_tempos", "guilhotina"]:
			continue
		nomes.append(k)
	usar(nomes.pick_random() if not nomes.is_empty() else golpes.keys()[1 if tipo == "kaelen" else 3])


func usar(k: String) -> void:
	nome_ataque = k
	var a: Dictionary = RpgRegras.CHEFES[tipo][k]
	if a.has("espelho"):
		espelho = a.espelho
		espera = 0.4
		campo.fx.som.rpc("postura")
		return
	fila = a.passos.duplicate()
	_preparar_passo(fila.pop_front())


func _preparar_passo(p: Dictionary) -> void:
	if alvo == null:
		fila = []
		return
	andando = false
	var m := RpgRegras.M
	if p.get("tele", false):
		var volta := Vector2.from_angle(randf() * TAU)
		campo.fx.anel.rpc(position, 30.0, Color("7ff0ff"))
		position = campo.andar(alvo.position, alvo.position + volta * 2.0 * m, raio, true)
		campo.fx.anel.rpc(position, 45.0, Color("7ff0ff"))
	olhar = (alvo.position - position).normalized()
	passo = p
	passo_t = 0.0
	var ritmo := (1.15 if fase == 3 else 1.0) * (lento_f if lento_t > 0.0 else 1.0) * (RpgRegras.RITMO_ATAQUE if comum() else 1.0)
	var g := {"i": id, "n": campo.novo_numero(), "forma": p.forma, "p": alvo.position if p.get("no_alvo", false) else position, "d": olhar, "r": float(p.r) * m,
		"ang": p.get("ang", 360.0), "larg": float(p.get("larg", 0.4)) * m, "aviso": float(p.aviso) / ritmo, "dano": ataque(p), "forca": p.forca, "parry": p.get("parry", true)}
	for k in ["dourado", "quebra", "canal", "vel", "anim", "arma", "puxa"]:
		if p.has(k):
			g[k] = p[k]
	if g.has("vel") and comum():
		g.vel = float(g.vel) * RpgRegras.AGILIDADE
	if comum():
		campo.vai_atacar(self, float(g.aviso))
	canal = p.get("canal", false)
	passo = p.duplicate()
	passo.g = g
	for i in int(p.get("multi", 0)): # círculos extras em volta do alvo
		var extra := g.duplicate()
		extra.n = campo.novo_numero()
		extra.p = alvo.position + Vector2.from_angle(TAU * (i + randf() * 0.6) / float(p.multi)) * randf_range(2.6, 5.6) * m
		campo.novo_golpe.rpc(extra)
	if p.get("multi", 0) > 0:
		g.n = campo.novo_numero()
	campo.novo_golpe.rpc(g)


func _executar(delta: float) -> void:
	passo_t += delta
	var g: Dictionary = passo.g
	var m: float = float(passo.get("mover", 0.0)) * RpgRegras.M * (RpgRegras.AGILIDADE if comum() else 1.0)
	if m > 0.0 and passo_t > g.aviso - 0.1 and passo_t < g.aviso + 0.06:
		position = campo.andar(position, position + g.d * m * delta / 0.16, raio, true)
	if passo.get("salta", false) and passo_t >= g.aviso - 0.2:
		position = position.lerp(g.p, minf(1.0, delta * 14.0))
	if passo_t >= g.aviso + 0.06:
		espera = float(passo.depois)
		canal = false
		passo = {}


func interromper(tempo := 0.5) -> void:
	if not passo.is_empty() and passo_t < float(passo.g.aviso):
		campo.cancelar_golpe.rpc(int(passo.g.n))
	passo = {}
	fila = []
	canal = false
	espera = tempo


func _sangrar(delta: float) -> void:
	if sangue.is_empty():
		return
	var antes := int(_tempo * 2.0 - delta * 2.0)
	var soma := 0.0
	for s in sangue:
		s[0] -= delta
		soma += s[1] * delta
	sangue = sangue.filter(func(s): return s[0] > 0.0)
	hp -= soma
	if int(_tempo * 2.0) != antes and soma > 0.0:
		campo.fx.numero.rpc(position + Vector2(randf_range(-14, 14), -46 * info.esc / 2.0), soma / delta * 0.5, "sangue")
	if hp <= 0.0:
		campo.matar(self)


## Resolve no host um golpe que um jogador acertou.
func levar(g: Dictionary, quem: int) -> void:
	if morto:
		return
	participantes[quem] = true
	sem_golpe = 0.0
	var frente: bool = g.d.dot(olhar) < -0.2
	if espelho > 0.0:
		if g.get("ignora", false) or g.pos >= 14.0:
			espelho = 0.0
			campo.fx.texto_todos.rpc(position + Vector2(0, -100), "GUARDA QUEBRADA", Color("ffd76a"))
		elif frente and campo.jogadores.has(quem):
			espelho = 0.0
			alvo = campo.jogadores[quem]
			campo.fx.texto_todos.rpc(position + Vector2(0, -100), "CONTRA-ATAQUE", Color("7ff0ff"))
			interromper(0.0)
			_preparar_passo({"forma": "cone", "r": 3.0, "ang": 120.0, "aviso": 0.38, "depois": 0.6, "forca": "leve", "anim": "corte"})
			return
	var dano: float = g.dano * RpgRegras.reducao(defesa()) * randf_range(0.95, 1.05)
	var tonto := atordoado > 0.0
	if tonto:
		dano *= 2.0 * (1.0 + float(g.get("bonus_stagger", 0.0)))
	if g.get("estoura", false) and not sangue.is_empty():
		var resto := 0.0
		for s in sangue:
			resto += s[0] * s[1]
		dano += resto * 1.5
		sangue = []
	for i in int(g.get("sangra", 0)):
		if sangue.size() < 5:
			sangue.append([5.0, g.bruto * 0.1 * RpgRegras.reducao(defesa()) / 5.0, quem])
	if g.has("lento"):
		lento_t = 3.0
		lento_f = 1.0 - float(g.lento)
	if g.has("empurra") and not chefe() and tipo != "boneco":
		position = campo.andar(position, position + g.d * float(g.empurra) * RpgRegras.M, raio)
		interromper(0.6)
	hp -= dano
	if alvo == null and campo.jogadores.has(quem):
		alvo = campo.jogadores[quem]
	var pos: float = g.pos + (15.0 if g.get("completa", false) else 0.0)
	if canal and g.skill != "" and g.chain >= 1:
		interromper(1.2)
		pos += 50.0
		campo.fx.texto_todos.rpc(position + Vector2(0, -110), "PULSO CANCELADO", Color("ffd76a"))
	if not tonto:
		somar_postura(pos)
	elif not chefe() and g.skill != "":
		pass
	campo.resultado.rpc(id, dano, "tonto" if tonto else ("crit" if g.crit else "normal"), hp, postura, postura_max, atordoado)
	if hp <= 0.0:
		campo.matar(self)
	elif RpgRegras.CHEFES.has(tipo):
		var nova := 1 if hp > hp_max * 0.6 else (2 if hp > hp_max * 0.25 else 3)
		if nova > fase:
			fase = nova
			interromper(1.4)
			campo.mudou_fase.rpc(id, fase)


func somar_postura(v: float) -> void:
	if atordoado > 0.0 or morto:
		return
	postura += v
	if postura >= postura_max:
		postura = 0.0
		vezes += 1
		postura_max += (30.0 if chefe() or tipo == "boneco" else 15.0)
		atordoado = RpgRegras.STAGGER_TEMPO if chefe() or tipo == "boneco" else 2.2
		espelho = 0.0
		interromper(0.5)
		campo.atordoou.rpc(id, atordoado)


func aparado(pos: float, quebra: bool) -> void:
	if morto:
		return
	somar_postura(postura_max if quebra else pos)
	if not chefe() and atordoado <= 0.0:
		interromper(0.9)


func ficar_lento() -> void:
	lento_t = 1.5
	lento_f = 0.5


# ------------------------------------------------------------ rede e desenho

func estado() -> Array:
	return [id, position, olhar, hp, postura, postura_max, atordoado, andando, espelho]


func aplicar(e: Array) -> void:
	destino = e[1]
	if position.distance_to(destino) > 220.0:
		position = destino
	olhar = e[2]
	hp = e[3]
	postura = e[4]
	postura_max = e[5]
	atordoado = e[6]
	andando = e[7]
	espelho = e[8]


func _animar_heroi() -> void:
	heroi.olhar(olhar)
	heroi.brilho = Color(0, 0, 0, 0)
	heroi.pose = -1
	if atordoado > 0.0:
		heroi.tocar("atingido")
		heroi.pose = 2
	elif espelho > 0.0:
		heroi.tocar("estocada")
		heroi.pose = 0
		heroi.brilho = Color("5aa9ff")
	elif not aviso.is_empty() and aviso.has("anim"):
		if aviso.has("arma") and heroi.arma != aviso.arma:
			heroi.equipar(aviso.arma)
		heroi.tocar(aviso.anim)
		heroi.pose = 1 if aviso.t < aviso.aviso - 0.06 else (3 if aviso.t < aviso.aviso + 0.05 else 4)
		var falta: float = aviso.aviso - aviso.t
		heroi.brilho = Color("ffd23c") if aviso.get("dourado", false) and falta < 0.45 else Color(0.5, 0.9, 1.0, 0.7)
	else:
		if heroi.arma != "espada_ferro":
			heroi.equipar("espada_ferro")
		heroi.tocar("correr" if andando else "parado")
	heroi.modulate = Color(2, 2, 2) if pisca > 0.0 else Color.WHITE


func _animar_folha(delta: float) -> void:
	if atordoado > 0.0:
		_anim = "provoca"
		_quadro = 0.0
		return
	if not aviso.is_empty() and folha.has(aviso.get("anim", "")):
		_anim = aviso.anim
		var f: Dictionary = folha[_anim]
		var x: float = aviso.t / aviso.aviso
		_quadro = minf(x * f.acerto, f.acerto - 0.1) if x < 1.0 else f.acerto + (aviso.t - aviso.aviso) * 14.0
	elif not _anim in ["parado", "correr"] and _quadro < folha[_anim].n - 1.0:
		_quadro += delta * (22.0 if andando else 14.0)
		if andando and _quadro > folha[_anim].acerto + 6.0 and _anim != "provoca":
			_anim = "correr"
	else:
		var nova := "correr" if andando else "parado"
		if nova != _anim:
			_anim = nova
			_quadro = 0.0
		_quadro = fmod(_quadro + delta * (15.0 if andando else 9.0), folha[_anim].n)


func provocar() -> void:
	if not folha.is_empty() and aviso.is_empty():
		_anim = "provoca"
		_quadro = 0.0


func _desenhar_folha() -> void:
	var f: Dictionary = folha[_anim]
	var q := clampi(int(_quadro), 0, int(f.n) - 1)
	var e: float = info.folha_esc
	var vira := 1.0 if olhar.x < 0.0 else -1.0 # a arte olha para a esquerda
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.38))
	draw_circle(Vector2.ZERO, 62.0, Color(0, 0, 0, 0.4))
	draw_arc(Vector2.ZERO, 70.0 + sin(_tempo * 3.0) * 4.0, 0, TAU, 40, Color(0.3, 1.0, 0.8, 0.45 if fase > 1 else 0.2), 5.0)
	var cor: Color = Color(2.0, 2.0, 2.0) if pisca > 0.0 else (Color(0.75, 0.8, 1.2) if atordoado > 0.0 else Color(1.12, 1.12, 1.12))
	var treme := Vector2(sin(_tempo * 50.0) * 3.0, 0) if atordoado > 0.0 else Vector2.ZERO
	var ret := Rect2(f.ox, f.oy, f.w, f.h)
	var reg := Rect2(q % int(f.col) * int(f.w), q / int(f.col) * int(f.h), f.w, f.h)
	if fase > 1: # sombra espectral que segue o corpo
		draw_set_transform(Vector2(sin(_tempo * 2.0) * 9.0, -4), 0.0, Vector2(e * vira, e) * 1.05)
		draw_texture_rect_region(f.tex, ret, reg, Color(0.2, 1.6, 1.2, 0.22))
	draw_set_transform(treme, 0.0, Vector2(e * vira, e))
	draw_texture_rect_region(f.tex, ret, reg, cor)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var esc: float = info.esc
	var alto := -36.0 * esc
	if tipo == "boneco":
		draw_set_transform(Vector2.ZERO, sin(_tempo * 40.0) * pisca * 0.6)
		draw_rect(Rect2(-4, -40, 8, 42), Color("6b4226"))
		draw_rect(Rect2(-26, -44, 52, 8), Color("8a5a34"))
		draw_rect(Rect2(-15, -50, 30, 28), Color("d8b56a"))
		draw_rect(Rect2(-15, -50, 30, 28), Color("5a3a20"), false, 2.0)
		draw_circle(Vector2(0, -62), 13, Color("e6c884"))
		draw_arc(Vector2(0, -62), 13, 0, TAU, 20, Color("5a3a20"), 2.0)
		draw_line(Vector2(-6, -65), Vector2(-2, -61), Color("5a3a20"), 2.0)
		draw_line(Vector2(6, -65), Vector2(2, -61), Color("5a3a20"), 2.0)
		draw_set_transform(Vector2.ZERO)
	elif not folha.is_empty():
		_desenhar_folha()
	elif not heroi:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, 9.0 * esc, Color(0, 0, 0, 0.3))
		var cor: Color = Color(2.2, 2.2, 2.2) if pisca > 0.0 else (Color(0.75, 0.8, 1.2) if atordoado > 0.0 else info.get("cor", Color.WHITE))
		var treme := Vector2(sin(_tempo * 50.0) * 2.0, 0) if atordoado > 0.0 else Vector2.ZERO
		var prep := 0.0
		if not aviso.is_empty():
			prep = clampf(aviso.t / aviso.aviso, 0.0, 1.0)
			treme -= aviso.d * 5.0 * prep if aviso.t < aviso.aviso else -aviso.d * 9.0
		var vira := -1.0 if olhar.x < 0.0 else 1.0
		draw_set_transform(treme, 0.0, Vector2(esc * vira, esc))
		if andando:
			draw_texture_rect_region(_sprites.correr, Rect2(-32, -64, 64, 64), Rect2(int(_tempo * 10.0) % 6 * 64, 0, 64, 64), cor)
		else:
			draw_texture_rect_region(_sprites.parado, Rect2(-16, -32, 32, 32), Rect2(int(_tempo * 6.0) % 4 * 32, 0, 32, 32), cor)
		if _sprites.has("arma"):
			var a: Texture2D = _sprites.arma
			var ang := 0.35
			var mao := Vector2(9, -9)
			if not aviso.is_empty():
				var dir: float = (aviso.d * Vector2(vira, 1)).angle() + PI / 2
				ang = dir - 2.0 * prep if aviso.t < aviso.aviso else dir + 0.5
			draw_set_transform(treme + mao * Vector2(esc * vira, esc), ang * vira, Vector2(esc * vira, esc) * 0.8)
			draw_texture(a, Vector2(-a.get_width() / 2.0, -a.get_height() + 6), cor)
		draw_set_transform(Vector2.ZERO)
	if not aviso.is_empty() and aviso.get("parry", true):
		var falta: float = aviso.aviso - aviso.t
		if falta > 0.0 and falta < 0.35: # estrela que avisa a hora do parry
			var b := 1.0 - falta / 0.35
			var c := Color("ffd23c") if aviso.get("dourado", false) else Color.WHITE
			var p: Vector2 = Vector2(0, alto * 0.62) + aviso.d * 14.0
			for k in 4:
				draw_line(p, p + Vector2.from_angle(PI / 2 * k + _tempo * 3.0) * (6.0 + 16.0 * (1.0 - absf(b - 0.5) * 2.0)), c, 3.0)
	if atordoado > 0.0:
		for k in 3:
			var p := Vector2(cos(_tempo * 5.0 + k * TAU / 3.0) * 20.0, alto + 4.0 + sin(_tempo * 5.0 + k * TAU / 3.0) * 6.0)
			draw_circle(p, 4.0, Color("ffd23c"))
	if chefe() or tipo == "boneco" and hp >= hp_max and postura <= 0.0:
		return
	var f := ThemeDB.fallback_font
	var larg := 46.0
	if hp < hp_max or postura > 0.0 or alvo != null:
		draw_rect(Rect2(-larg / 2, alto - 2, larg, 5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-larg / 2, alto - 2, larg * clampf(dano_mostrado / hp_max, 0.0, 1.0), 5), Color(1, 1, 1, 0.7))
		draw_rect(Rect2(-larg / 2, alto - 2, larg * clampf(hp / hp_max, 0.0, 1.0), 5), Color("e8544a"))
		draw_rect(Rect2(-larg / 2, alto + 4, larg * clampf(postura / postura_max, 0.0, 1.0), 3), Color("ffc23c"))
	if tipo != "boneco":
		draw_string_outline(f, Vector2(-120, alto - 6), "Nv.%d %s" % [nivel, info.nome], HORIZONTAL_ALIGNMENT_CENTER, 240, 12, 4, Color(0, 0, 0, 0.6))
		draw_string(f, Vector2(-120, alto - 6), "Nv.%d %s" % [nivel, info.nome], HORIZONTAL_ALIGNMENT_CENTER, 240, 12, Color("f2e6d8"))
