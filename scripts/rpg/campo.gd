class_name RpgCampo
extends Node2D
## A partida: mapa, jogadores, inimigos, golpes e rede. O host cuida dos inimigos e da hora do mundo.

signal abrir_loja(qual: String)
signal convite(de: int, nome: String, nivelado: bool)
signal convite_sumiu ## o convite na tela não vale mais
signal fechar_menu
signal grupo_mudou

const LUZ := [[0, "4a5590"], [300, "4a5590"], [390, "d8a890"], [480, "ffffff"], [1020, "ffffff"], [1140, "f0a880"], [1230, "5a62a0"], [1440, "4a5590"]]

var jogadores := {}
var inimigos := {}
var eu: RpgJogador
var chao: RpgChao
var camada: Node2D
var fx: RpgFx
var mundo := {"guardiao": false, "kaelen": false}
var hora := 480.0
var travado := false ## uma janela está aberta
var golpes: Array = []
var tiros: Array = []
var duelo := {} ## o duelo em que estou (duelos.gd), ou vazio
var duelistas := {} ## quem está lutando agora -> 0 (time A) ou 1 (time B)
var duelos: RpgDuelos
var trocas: RpgTrocas
var luta := {"parries": 0, "recebido": 0.0, "dado": 0.0, "t": 0.0}
var chefe: RpgInimigo
var recados: Array = [] ## [texto, cor, tempo]
var ganhos: Array = []
var faixa := ["", 0.0]
var hud_pulo := 0.0
var perto := {} ## com o que dá para interagir agora
var mira_fixa := Vector2.ZERO ## usado pelos testes
var andar_fixo := Vector2.ZERO
var segura_fixo := {}
var toque: RpgToque ## controles de toque (celular)

var _camera: Camera2D
var _luz: CanvasModulate
var _tochas: Array = [] ## claridade em volta de quem luta, para enxergar à noite
var _treme := 0.0
var _numero := 0
var _ids := 0
var _envio := 0.0
var _vez := 0
var _salvar_t := 0.0
var _agenda: Array = []
var _vagas: Array = [] ## lugares onde nascem inimigos (host)
var _segura_t := 0.0
var _vez_ataque := {} ## jogador -> quando o próximo monstro comum pode atacar (host)
var _g_t := 0.0
var _avisos: Node2D
var _npcs: Array = []
var _clima: RpgClima
var _onde := 0 ## região em que estou
var _anunciado := 0 ## chefe que já foi apresentado
var _t := 0.0
var _som_t := 0.0
var _passo := 0.0
var _passo_de := Vector2.ZERO


func _ready() -> void:
	chao = RpgChao.new()
	camada = Node2D.new()
	camada.y_sort_enabled = true
	chao.camada = camada
	add_child(chao)
	_avisos = Node2D.new()
	_avisos.draw.connect(_desenhar_avisos)
	add_child(_avisos)
	add_child(camada)
	fx = RpgFx.new()
	fx.name = "Fx"
	add_child(fx)
	var sem_luz := CanvasItemMaterial.new() # avisos e efeitos não escurecem à noite
	sem_luz.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_avisos.material = sem_luz
	fx.material = sem_luz
	_luz = CanvasModulate.new()
	add_child(_luz)
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color.WHITE, Color(0, 0, 0, 1)])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 256
	g.height = 256
	for i in 2:
		var l := PointLight2D.new()
		l.texture = g
		l.texture_scale = 2.4
		l.color = [Color("ffe2b8"), Color("a8c4ff")][i]
		add_child(l)
		_tochas.append(l)
	_camera = Camera2D.new()
	_camera.zoom = Vector2(1.25, 1.25)
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(RpgChao.TAM.x)
	_camera.limit_bottom = int(RpgChao.TAM.y)
	add_child(_camera)
	_npcs = [["npc_ferreiro", RpgChao.FERREIRO, "Ferreiro"], ["npc_mercador", RpgChao.MERCADOR, "Mercador"], ["npc_treinador", RpgChao.TREINADOR, "Treinador"]]
	for n in _npcs:
		var s := Sprite2D.new()
		s.texture = load("res://assets/mundo/%s.png" % n[0])
		s.hframes = 4
		s.scale = Vector2(2, 2)
		s.offset = Vector2(0, -16)
		s.position = n[1]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		camada.add_child(s)
		n.append(s)
	var f := Sprite2D.new()
	f.texture = load("res://assets/mundo/fogo.png")
	f.hframes = 4
	f.scale = Vector2(2.4, 2.4)
	f.offset = Vector2(0, -16)
	f.position = RpgChao.FOGUEIRA
	f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	camada.add_child(f)
	_npcs.append(["", RpgChao.FOGUEIRA, "", f])
	_clima = RpgClima.new()
	add_child(_clima)
	duelos = RpgDuelos.new()
	duelos.campo = self
	duelos.name = "Duelos" # os nomes precisam ser iguais em todos os aparelhos
	add_child(duelos)
	trocas = RpgTrocas.new()
	trocas.campo = self
	trocas.name = "Trocas"
	add_child(trocas)
	multiplayer.peer_disconnected.connect(_saiu)


func sou_host() -> bool:
	return multiplayer.is_server()


# ------------------------------------------------------------ começo e entrada de amigos

func iniciar_como_host() -> void:
	mundo = {"guardiao": bool(RpgFicha.d.mundo.guardiao), "kaelen": bool(RpgFicha.d.mundo.kaelen)}
	hora = float(RpgFicha.d.mundo.hora)
	_criar_jogador(1, true)
	trocas.conferir()
	var r := RandomNumberGenerator.new()
	r.seed = 21
	_vagas.append({"p": RpgChao.BONECO, "tipo": "boneco", "nivel": 1, "t": 0.0, "id": 0})
	_semear(r, 15, 1450.0, 2800.0, ["orc", "orc", "orc_ladino"], 1, 5)
	_semear(r, 14, 2950.0, 3900.0, ["orc", "orc_guerreiro", "orc_ladino", "orc_xama"], 6, 10)
	_semear(r, 20, 4650.0, 5500.0, ["esqueleto", "esqueleto", "esq_ladino", "esq_guerreiro", "esq_mago"], 12, 22)
	_semear(r, 14, 6900.0, 7650.0, ["alma", "alma", "alma_lanceira", "alma_cavaleiro", "alma_maga"], 23, 28)
	_vagas.append({"p": RpgChao.TRONO + Vector2(130, 0), "tipo": "mordekaiser", "nivel": 30, "t": 0.0, "id": 0})
	_vagas.append({"p": RpgChao.GUARDIAO, "tipo": "guardiao", "nivel": 10, "t": 0.0, "id": 0})
	for v in _vagas:
		_nascer(v)


func _semear(r: RandomNumberGenerator, n: int, de: float, ate: float, tipos: Array, n1: int, n2: int) -> void:
	n = maxi(1, roundi(n * RpgRegras.QUANTIDADE))
	for i in n:
		var x := lerpf(de, ate, (i + r.randf()) / n)
		var p := Vector2(x, RpgChao.caminho_y(x))
		var folga := -1.0
		for k in 120: # fica com o lugar livre mais longe dos outros, ou o primeiro que já tenha espaço
			var q := Vector2(clampf(x + r.randf_range(-160, 160), de, ate), r.randf_range(280, RpgChao.TAM.y - 220))
			if chao._perto(q, 60.0):
				continue
			var perto := 9999.0
			for v in _vagas:
				perto = minf(perto, v.p.distance_to(q))
			if perto > folga:
				folga = perto
				p = q
			if folga >= RpgRegras.ESPACO:
				break
		var nivel := roundi(lerpf(n1, n2, clampf((x - de) / (ate - de), 0.0, 1.0)))
		_vagas.append({"p": p, "tipo": tipos[r.randi() % tipos.size()], "nivel": nivel, "t": 0.0, "id": 0})


## Os monstros comuns se revezam para atacar cada jogador.
func tem_vez(quem: RpgInimigo) -> bool:
	if _t < float(_vez_ataque.get(quem.alvo.id, 0.0)):
		return false
	var n := 0
	for o: RpgInimigo in inimigos.values():
		if o != quem and not o.morto and not o.chefe() and o.alvo == quem.alvo and o.atacando():
			n += 1
	return n < RpgRegras.atacantes(quem.nivel)


func vai_atacar(quem: RpgInimigo, dura: float) -> void:
	_vez_ataque[quem.alvo.id] = _t + dura + RpgRegras.VEZ


func _nascer(v: Dictionary) -> void:
	var pessoas := 1
	if RpgRegras.INIMIGOS[v.tipo].get("chefe", false):
		pessoas = jogadores.size()
	v.id = criar_inimigo(v.tipo, v.nivel, v.p, pessoas)
	v.t = 0.0


func criar_inimigo(tipo: String, nivel: int, p: Vector2, pessoas := 1, eco := false) -> int:
	_ids += 1
	inimigo_novo.rpc([_ids, tipo, nivel, p, pessoas, eco])
	return _ids


func apresentar_me() -> void:
	apresentar.rpc_id(1, RpgFicha.d.nome, RpgFicha.d.aparencia)


@rpc("any_peer", "reliable")
func apresentar(nome: String, aparencia: String) -> void:
	if not sou_host():
		return
	var quem := multiplayer.get_remote_sender_id()
	if jogadores.has(quem):
		return
	var js := []
	for j: RpgJogador in jogadores.values():
		js.append([j.id, j.nome, j.heroi.id, j.position])
	var es := []
	for e: RpgInimigo in inimigos.values():
		if not e.morto:
			es.append([[e.id, e.tipo, e.nivel, e.position, 1, e.eco], e.hp_max, e.fase, e.estado()])
	receber_mundo.rpc_id(quem, js, es, mundo, hora)
	jogador_entrou.rpc(quem, nome.left(16), aparencia)


@rpc("authority", "reliable")
func receber_mundo(js: Array, es: Array, m: Dictionary, h: float) -> void:
	mundo = m
	hora = h
	_criar_jogador(multiplayer.get_unique_id(), true)
	for j in js:
		var novo := _criar_jogador(j[0], false, j[1], j[2])
		novo.position = j[3]
		novo.destino = j[3]
	for e in es:
		inimigo_novo(e[0])
		var i: RpgInimigo = inimigos[e[0][0]]
		i.hp_max = e[1]
		i.fase = e[2]
		i.aplicar(e[3])
		i.dano_mostrado = i.hp
	avisar("Você entrou no mundo de %s" % jogadores[1].nome)
	trocas.conferir()


@rpc("authority", "call_local", "reliable")
func jogador_entrou(id: int, nome: String, aparencia: String) -> void:
	if id == multiplayer.get_unique_id() or jogadores.has(id):
		return
	_criar_jogador(id, false, nome, aparencia)
	avisar("%s entrou" % nome)
	Som.tocar("cura")


func _criar_jogador(id: int, local: bool, nome := "", aparencia := "andarilho") -> RpgJogador:
	var j := RpgJogador.new()
	j.campo = self
	j.id = id
	j.local = local
	j.nome = nome
	j.position = RpgChao.FOGUEIRA + Vector2(0, 90) + Vector2(35 * (jogadores.size()), 0)
	j.destino = j.position
	jogadores[id] = j
	camada.add_child(j)
	grupo_mudou.emit()
	if local:
		eu = j
		_camera.position = j.position
	else:
		j.heroi.vestir(aparencia)
	return j


func _saiu(id: int) -> void:
	if not jogadores.has(id):
		return
	avisar("%s saiu" % jogadores[id].nome)
	jogadores[id].queue_free()
	jogadores.erase(id)
	duelos.saiu(id)
	trocas.saiu(id)
	grupo_mudou.emit()
	for e: RpgInimigo in inimigos.values():
		e.alvo = null


# ------------------------------------------------------------ laço principal

func _process(delta: float) -> void:
	_t += delta
	hora = fmod(hora + delta, 1440.0)
	_iluminar(delta)
	for a in _agenda.duplicate():
		a[0] -= delta
		if a[0] <= 0.0:
			_agenda.erase(a)
			a[1].call()
	_mover_tiros(delta)
	_resolver_golpes(delta)
	hud_pulo = maxf(0.0, hud_pulo - delta)
	faixa[1] = maxf(0.0, faixa[1] - delta)
	for l in [recados, ganhos]:
		for r in l.duplicate():
			r[2] -= delta
			if r[2] <= 0.0:
				l.erase(r)
	for i in _npcs.size():
		_npcs[i][3].frame = int(_t * (9.0 if i == 3 else 5.0)) % 4
	_avisos.queue_redraw()
	if eu == null:
		return
	luta.t += delta
	_camera.position = _camera.position.lerp(eu.position + Vector2(0, -20), minf(1.0, delta * 9.0))
	_treme = maxf(0.0, _treme - delta * 30.0)
	_camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _treme
	chao.animar(delta, clampf((0.95 - _luz.color.get_luminance()) * 1.8, 0.0, 1.0), eu.position)
	_clima.atualizar(delta, _camera.position, _camera.zoom.x)
	_anunciar()
	_sonoplastia(delta)
	_interacao(delta)
	_segurar(delta)
	_enviar(delta)
	if sou_host():
		_renascer(delta)
		RpgFicha.d.mundo.hora = hora
	_salvar_t += delta
	if _salvar_t > 20.0:
		_salvar_t = 0.0
		RpgFicha.salvar()


func _anunciar() -> void:
	var r := RpgChao.regiao(eu.position.x)
	if r != _onde:
		_onde = r
		mostrar_faixa(RpgChao.REGIOES[r].nome)
	for e: RpgInimigo in inimigos.values():
		if e.id != _anunciado and e.chefe() and e.tipo != "kaelen" and e.position.distance_to(eu.position) < 540.0:
			_anunciado = e.id
			mostrar_faixa(e.info.nome.to_upper() + (" (eco)" if e.eco else ""))
			luta = {"parries": 0, "recebido": 0.0, "dado": 0.0, "t": 0.0}
			e.provocar()
			Som.tocar("chefe")


## O chefe com quem estou lutando, ou que está bem perto.
func chefe_perto() -> RpgInimigo:
	var alvo: RpgInimigo = null
	for i: RpgInimigo in inimigos.values():
		var longe := i.position.distance_to(eu.position)
		if i.chefe() and not i.morto and longe < 1000.0 and (i.hp < i.hp_max or longe < 600.0):
			alvo = i
	return alvo


## Passos, música da região ou do chefe, e os sons do lugar.
func _sonoplastia(delta: float) -> void:
	var p := eu.position
	var andou := p.distance_to(_passo_de)
	_passo_de = p
	if andou < 20.0 and eu.acao.is_empty() and eu.esquiva_t > 0.5: # teletransporte e esquiva não contam
		_passo += andou
		if _passo > 62.0:
			_passo = 0.0
			Som.tocar("passo")
	_som_t -= delta
	if _som_t > 0.0:
		return
	_som_t = 0.25
	var r := RpgChao.regiao(p.x)
	var fogo := p.distance_to(RpgChao.FOGUEIRA)
	var luta_com := chefe_perto()
	if luta_com:
		Som.musica(luta_com.tipo if Som.TRILHAS.has(luta_com.tipo) else "guardiao")
	elif not duelo.is_empty():
		Som.musica("guardiao")
	elif fogo < 700.0:
		Som.musica("acampamento")
	else:
		Som.musica(["floresta", "mata", "ruinas", "morte"][r])
	var agua := minf(absf(p.x - RpgChao.RIO1), absf(p.x - RpgChao.RIO2))
	for a in chao.agua:
		agua = minf(agua, p.distance_to(a[0]) - float(a[1]))
	var noite := clampf((0.9 - _luz.color.get_luminance()) * 1.6, 0.0, 1.0)
	Som.ambiente({"vento": [0.45, 0.4, 0.3, 0.5][r] + 0.25 * noite, "fogo": 1.0 - fogo / 480.0, "agua": 1.0 - agua / 420.0,
		"eco": [0.0, 0.0, 0.7, 0.9][r], "grilos": noite * [0.9, 0.6, 0.0, 0.0][r]})


func _iluminar(delta: float) -> void:
	var c := Color.WHITE
	for i in LUZ.size() - 1:
		if hora >= LUZ[i][0] and hora <= LUZ[i + 1][0]:
			c = Color(LUZ[i][1]).lerp(Color(LUZ[i + 1][1]), (hora - LUZ[i][0]) / float(LUZ[i + 1][0] - LUZ[i][0]))
	if is_instance_valid(chefe) and chefe.tipo == "kaelen" and chefe.fase == 2:
		c = Color("3c4274")
	for e: RpgInimigo in inimigos.values(): # o Reino da Morte engole a luz
		if e.tipo == "mordekaiser" and e.fase > 1 and eu and e.position.distance_to(eu.position) < 1100.0:
			c = Color("4f8f86") if e.fase == 2 else Color("3c6f70")
	_luz.color = _luz.color.lerp(c, minf(1.0, delta * 2.5))
	var falta := clampf((0.9 - _luz.color.get_luminance()) * 1.1, 0.0, 0.75)
	for i in 2:
		var quem: Node2D = eu if i == 0 else (chefe if is_instance_valid(chefe) else null)
		_tochas[i].enabled = quem != null and falta > 0.02
		_tochas[i].energy = falta
		if quem:
			_tochas[i].position = quem.position + Vector2(0, -20)


func _enviar(delta: float) -> void:
	if not Rede.online():
		return
	_envio += delta
	if _envio < 0.05:
		return
	_envio = 0.0
	estado_jogador.rpc(eu.estado())
	if sou_host():
		var lote := []
		var todos := inimigos.values()
		_vez += 1
		for i in todos.size(): # quem está lutando vai sempre; os outros, aos poucos
			var e: RpgInimigo = todos[i]
			if not e.morto and (e.alvo != null or e.atordoado > 0.0 or (i + _vez) % 8 == 0):
				lote.append(e.estado())
			if lote.size() >= 8:
				estado_inimigos.rpc(lote, hora)
				lote = []
		if not lote.is_empty():
			estado_inimigos.rpc(lote, hora)


@rpc("any_peer", "unreliable_ordered")
func estado_jogador(e: Array) -> void:
	var quem := multiplayer.get_remote_sender_id()
	if jogadores.has(quem) and not jogadores[quem].local:
		jogadores[quem].aplicar(e)


@rpc("authority", "unreliable")
func estado_inimigos(lote: Array, h: float) -> void:
	hora = h
	for e in lote:
		if inimigos.has(e[0]):
			inimigos[e[0]].aplicar(e)


func _renascer(delta: float) -> void:
	for v in _vagas:
		if v.id != 0 and inimigos.has(v.id) and not inimigos[v.id].morto:
			continue
		v.t += delta
		if v.t < (180.0 if RpgRegras.INIMIGOS[v.tipo].get("chefe", false) else RpgRegras.RENASCER):
			continue
		var livre := true
		for j: RpgJogador in jogadores.values():
			if j.position.distance_to(v.p) < 420.0:
				livre = false
		if livre:
			_nascer(v)


# ------------------------------------------------------------ mapa e consultas

func andar(de: Vector2, para: Vector2, raio: float, salto := false) -> Vector2:
	var p := para
	if not mundo.guardiao and de.x <= RpgChao.PORTAO:
		p.x = minf(p.x, RpgChao.PORTAO - 30.0)
	p.x = clampf(p.x, 40.0, RpgChao.TAM.x - 40.0)
	p.y = clampf(p.y, 90.0, RpgChao.TAM.y - 30.0)
	for vez in (3 if salto else 1):
		for s in chao.vizinhos(p):
			var v: Vector2 = p - s[0]
			var min_d: float = s[1] + raio
			if v.length_squared() < min_d * min_d:
				p = s[0] + (v.normalized() if v != Vector2.ZERO else Vector2.DOWN) * min_d
	return p


func alvos(forma: Dictionary) -> Array:
	var saida := []
	for e: RpgInimigo in inimigos.values():
		if not e.morto and RpgGolpe.dentro(e.position, e.raio, forma):
			saida.append(e)
	for r: RpgJogador in rivais():
		if RpgGolpe.dentro(r.position, r.raio, forma):
			saida.append(r)
	return saida


## Os adversários do duelo que ainda estão de pé.
func rivais() -> Array:
	if duelo.is_empty() or duelo.espera > 0.0:
		return []
	var v := []
	for id in duelo.times[1 - duelo.meu]:
		if jogadores.has(id) and not jogadores[id].caido and not id in duelo.caidos:
			v.append(jogadores[id])
	return v


func eh_rival(id: int) -> bool:
	return not duelo.is_empty() and id in duelo.times[1 - duelo.meu]


## Está no meu time do duelo?
func aliado(id: int) -> bool:
	return not duelo.is_empty() and id in duelo.times[duelo.meu]


func em_duelo(id: int) -> bool:
	return duelistas.has(id)


func alvo_na_mira(j: RpgJogador, alcance: float) -> Node2D:
	var melhor: Node2D = null
	var nota := 1e9
	for e: Node2D in alvos({"forma": "circulo", "p": j.position, "d": j.mira, "r": alcance}):
		var v := e.position - j.position
		var ang := absf(v.angle_to(j.mira))
		if ang > 1.2:
			continue
		var n := v.length() + ang * 90.0
		if n < nota:
			nota = n
			melhor = e
	return melhor


func ponto_mira() -> Vector2:
	if mira_fixa != Vector2.ZERO:
		return eu.position + mira_fixa
	return eu.position + toque.vetor_mira() if _no_toque() else get_global_mouse_position()


func _no_toque() -> bool:
	return toque != null and RpgToque.ativo()


func mira_de(j: RpgJogador) -> Vector2:
	var v := ponto_mira() - (j.position + (Vector2.ZERO if mira_fixa != Vector2.ZERO or _no_toque() else Vector2(0, -22)))
	return v.normalized() if v.length() > 2.0 else j.mira


func direcao_andar() -> Vector2:
	if andar_fixo != Vector2.ZERO:
		return andar_fixo.normalized()
	if travado:
		return Vector2.ZERO
	if _no_toque() and toque.andar != Vector2.ZERO:
		return toque.andar
	return Input.get_vector("r_esquerda", "r_direita", "r_cima", "r_baixo")


func segurando(a: String) -> bool:
	if segura_fixo.get(a, false):
		return true
	if travado:
		return false
	if _no_toque():
		if toque.segurando(a):
			return true
		if toque.usando_mouse(): # o clique está em um botão de toque, não é um ataque
			return false
	return Input.is_action_pressed("r_" + a)


## Quanto falta para o golpe pesado, de 0 a 1.
func carga() -> float:
	return clampf(_segura_t / 0.4, 0.0, 1.0)


## Quanto falta para levantar o amigo caído, de 0 a 1.
func levantando() -> float:
	return clampf(_g_t / 2.0, 0.0, 1.0)


func depois(t: float, f: Callable) -> void:
	_agenda.append([t, f])


func novo_numero() -> int:
	_numero += 1
	return _numero


func avisar(s: String, cor := Color("eef3ff")) -> void:
	recados.append([s, cor, 4.5])
	if recados.size() > 4:
		recados.pop_front()


func tremer(v: float) -> void:
	_treme = minf(maxf(_treme, v), 12.0)


func pausa_curta() -> void:
	if Rede.online() or Engine.time_scale < 1.0: # com amigos, o tempo não para
		return
	Engine.time_scale = 0.08
	get_tree().create_timer(0.06, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


# ------------------------------------------------------------ controles

func _unhandled_input(ev: InputEvent) -> void:
	if eu == null or travado:
		return
	for a in ["atacar", "parry", "esquiva", "skill1", "skill2", "skill3", "arma1", "arma2", "arma3", "proxima", "pocao1", "pocao2", "pocao3"]:
		if ev.is_action_pressed("r_" + a):
			eu.apertou(a)
			return
	if ev.is_action_pressed("r_falar") and not perto.is_empty() and perto.k != "amigo":
		interagir()


func _segurar(delta: float) -> void:
	if not segurando("atacar") or eu.caido:
		_segura_t = 0.0
		return
	_segura_t += delta
	var it := eu.arma()
	if _segura_t > 0.4 and not it.is_empty() and it.arma != "arco" and eu.livre():
		eu.basico(true)


func _interacao(delta: float) -> void:
	perto = {}
	if eu.caido:
		return
	var p := eu.position
	for j: RpgJogador in jogadores.values():
		if j != eu and j.caido and j.position.distance_to(p) < 80.0 and duelos.posso_levantar(j.id):
			perto = {"k": "amigo", "txt": "Segure G para levantar %s" % j.nome, "id": j.id}
	if perto.is_empty() and duelo.is_empty():
		for n in [["ferreiro", RpgChao.FERREIRO, "G: Forja"], ["mercador", RpgChao.MERCADOR, "G: Loja"], ["treinador", RpgChao.TREINADOR, "G: Treinador"], ["fogueira", RpgChao.FOGUEIRA, "G: Descansar"], ["altar", RpgChao.ALTAR, "G: Tocar no Relógio Quebrado"]]:
			if n[0] == "altar" and is_instance_valid(chefe):
				continue
			if p.distance_to(n[1]) < 95.0:
				perto = {"k": n[0], "txt": n[2]}
	if not perto.is_empty() and perto.k == "amigo" and segurando("falar"):
		_g_t += delta
		perto.txt = "Levantando... %d%%" % int(_g_t / 2.0 * 100.0)
		if _g_t >= 2.0:
			_g_t = 0.0
			if duelo.is_empty():
				levantar_se.rpc_id(perto.id)
			else:
				duelos.pedir_levantar.rpc_id(1, duelo.n, perto.id)
	else:
		_g_t = 0.0


func interagir() -> void:
	match perto.k:
		"fogueira":
			eu.encher()
			RpgFicha.salvar()
			fx.anel.rpc(eu.position, 60.0, Color("ffb060"))
			Som.tocar("cura")
			abrir_loja.emit("fogueira")
		"altar": pedir_kaelen.rpc_id(1)
		_: abrir_loja.emit(perto.k)


@rpc("any_peer", "call_local", "reliable")
func levantar_se() -> void:
	if eu.caido and duelo.is_empty():
		eu.levantar(0.4)
		avisar("Um amigo levantou você!")


@rpc("any_peer", "call_local", "reliable")
func esperar_noite() -> void:
	if not sou_host():
		return
	hora = 0.0 if absf(hora - 0.0) > 100.0 else 480.0
	mudou_hora.rpc(hora)


@rpc("authority", "call_local", "reliable")
func mudou_hora(h: float) -> void:
	hora = h
	avisar("Vocês descansaram até %s" % ("a meia-noite" if h < 1.0 else "a manhã"))


# ------------------------------------------------------------ golpes dos inimigos

@rpc("authority", "call_local", "reliable")
func novo_golpe(g: Dictionary) -> void:
	g.t = 0.0
	golpes.append(g)
	if inimigos.has(g.i):
		inimigos[g.i].aviso = g


@rpc("authority", "call_local", "reliable")
func cancelar_golpe(n: int) -> void:
	golpes = golpes.filter(func(g): return g.n != n)
	for e: RpgInimigo in inimigos.values():
		if not e.aviso.is_empty() and e.aviso.n == n:
			e.aviso = {}


func _resolver_golpes(delta: float) -> void:
	for g in golpes.duplicate():
		var antes: float = g.t
		if not inimigos.has(g.i) or inimigos[g.i].aviso.is_empty() or inimigos[g.i].aviso.n != g.n:
			g.t += delta
		if g.t < g.aviso:
			if g.aviso - g.t < 0.35 and g.aviso - antes >= 0.35 - delta and not g.has("tocou"):
				g.tocou = true
				if g.parry and eu != null and eu.position.distance_to(g.p) < 700.0:
					Som.tocar("postura")
			continue
		golpes.erase(g)
		var dono: RpgInimigo = inimigos.get(g.i)
		if g.forma == "proj":
			tiros.append({"p": g.p + Vector2(0, -24) + g.d * 24.0, "d": g.d, "vel": g.vel, "resta": g.r, "inimigo": g, "raio": 11.0, "cor": Color("7ff0ff") if g.has("anim") or (dono and dono.tipo == "kaelen") else Color("c07bff")})
			continue
		match g.forma:
			"cone": fx.corte(g.p, g.d.angle(), g.r, g.ang, Color("ff9a7a"))
			"linha": fx.estocada(g.p, g.d.angle(), g.r, g.larg, Color("ff9a7a"))
			"circulo": fx.explosao(g.p, g.r, Color("ff7a5a"))
		if eu != null and not em_duelo(eu.id) and RpgGolpe.dentro(eu.position, eu.raio * 0.6, g):
			var r := eu.receber(g, dono)
			if r == "dano" and g.get("puxa", false) and dono and not eu.caido:
				var perto_dele: Vector2 = dono.position + g.d * (dono.raio + 50.0)
				fx.estocada(dono.position, g.d.angle(), g.r, 50.0, Color("50ffc8"))
				eu.position = andar(eu.position, perto_dele, eu.raio, true)
				tremer(12.0)


func _desenhar_avisos() -> void:
	for g in golpes:
		var x: float = clampf(g.t / g.aviso, 0.0, 1.0)
		var cor := Color("ffc23c") if g.get("dourado", false) else Color("ff4a3c")
		if g.forma == "proj":
			_avisos.draw_line(g.p, g.p + g.d * g.r * 0.5, Color(cor, 0.25 * x), 6.0)
			continue
		var pts := RpgGolpe.pontos(g)
		_avisos.draw_colored_polygon(pts, Color(0.12, 0.0, 0.02, 0.28))
		_avisos.draw_colored_polygon(pts, Color(cor, 0.16))
		_avisos.draw_colored_polygon(RpgGolpe.pontos(g, maxf(x, 0.05)), Color(cor, 0.32))
		pts.append(pts[0])
		_avisos.draw_polyline(pts, Color(cor.lightened(0.25), 0.95), 3.0)
	for t in tiros:
		var c: Color = t.cor
		if t.get("flecha", false):
			_avisos.draw_line(t.p - t.d * 30.0, t.p, Color(c, 0.9), 4.0 if not t.get("grande", false) else 9.0)
			_avisos.draw_circle(t.p, 4.0 if not t.get("grande", false) else 9.0, Color.WHITE)
		else:
			_avisos.draw_circle(t.p, t.raio + 5.0, Color(c, 0.35))
			_avisos.draw_circle(t.p, t.raio * 0.7, c.lerp(Color.WHITE, 0.6))
			_avisos.draw_line(t.p - t.d * 34.0, t.p, Color(c, 0.5), t.raio * 0.8)
	if not mundo.guardiao:
		for i in 9:
			var y := RpgChao.caminho_y(RpgChao.PORTAO) - 100 + i * 25
			_avisos.draw_line(Vector2(RpgChao.PORTAO - 8, y), Vector2(RpgChao.PORTAO + 8, y + 25), Color(1.0, 0.7, 0.3, 0.6 + 0.3 * sin(_t * 4.0 + i)), 6.0)
	if hora < 120.0 and not is_instance_valid(chefe):
		_avisos.draw_arc(RpgChao.ALTAR, 60.0 + sin(_t * 3.0) * 6.0, 0, TAU, 40, Color("7ff0ff"), 4.0)


# ------------------------------------------------------------ tiros

func lancar(_dono: RpgJogador, p: Vector2, d: Vector2, vel: float, alcance: float, g: Dictionary, op: Dictionary) -> void:
	tiros.append({"p": p, "d": d, "vel": vel, "resta": alcance, "meu": g, "op": op, "raio": 16.0 if op.get("grande", false) else 9.0, "ja": [], "flecha": not op.get("magia", false), "grande": op.get("grande", false), "cor": Color("b58cff") if op.get("magia", false) else Color("ffe9b0")})
	if Rede.online():
		tiro_visto.rpc(p, d, vel, alcance, op)


@rpc("any_peer", "unreliable")
func tiro_visto(p: Vector2, d: Vector2, vel: float, alcance: float, op: Dictionary) -> void:
	tiros.append({"p": p, "d": d, "vel": vel, "resta": alcance, "op": op, "raio": 9.0, "flecha": not op.get("magia", false), "grande": op.get("grande", false), "cor": Color("b58cff") if op.get("magia", false) else Color("ffe9b0")})


func _mover_tiros(delta: float) -> void:
	for t in tiros.duplicate():
		if t.has("op") and t.op.get("guiado", false):
			var melhor: Node2D = null
			var d2 := 90000.0
			for e: Node2D in inimigos.values() + (rivais() if t.has("meu") else []):
				var q: float = e.position.distance_squared_to(t.p)
				if (e is RpgJogador or not e.morto) and q < d2 and absf((e.position + Vector2(0, -22) - t.p).angle_to(t.d)) < 1.0:
					d2 = q
					melhor = e
			if melhor != null:
				t.d = t.d.slerp((melhor.position + Vector2(0, -22) - t.p).normalized(), minf(1.0, delta * 7.0)).normalized()
		var passo: float = t.vel * delta
		t.p += t.d * passo
		t.resta -= passo
		var fim: bool = t.resta <= 0.0
		var chao_p: Vector2 = t.p + Vector2(0, 22)
		if t.has("meu"):
			var linha := {"forma": "linha", "p": chao_p - t.d * passo, "d": t.d, "r": passo, "larg": t.raio * 2.0}
			for e: Node2D in alvos(linha):
				if e.id in t.ja:
					continue
				t.ja.append(e.id)
				eu.golpear(e, t.meu, t.d)
				fx.explosao(t.p, 34.0 if t.grande else 20.0, t.cor)
				tremer(3.0)
				if not t.op.get("fura", false):
					fim = true
					break
		elif t.has("inimigo") and eu != null and not eu.caido and not em_duelo(eu.id):
			if chao_p.distance_to(eu.position) < t.raio + eu.raio + 4.0:
				var g: Dictionary = t.inimigo
				var r := eu.receber(g, inimigos.get(g.i))
				if r == "parry": # a lâmina volta para quem atirou
					fx.estocada.rpc(eu.position, (-t.d).angle(), 320.0, 26.0, Color("ffd76a"))
				if r != "nada":
					fim = true
		if fim:
			tiros.erase(t)


# ------------------------------------------------------------ dano

func mandar_golpe(e: Node2D, g: Dictionary) -> void:
	if e is RpgJogador:
		duelos.golpe_duelo.rpc_id(e.id, float(g.dano) * RpgRegras.DUELO_MULT, float(g.pos), g.crit)
		return
	if e.chefe():
		luta.dado += float(g.dano) * RpgRegras.reducao(e.defesa())
	golpe.rpc_id(1, e.id, g)


@rpc("any_peer", "call_local", "reliable")
func golpe(id: int, g: Dictionary) -> void:
	if sou_host() and inimigos.has(id):
		inimigos[id].levar(g, _quem())


func _quem() -> int:
	var q := multiplayer.get_remote_sender_id()
	return q if q != 0 else multiplayer.get_unique_id()


@rpc("authority", "call_local", "reliable")
func resultado(id: int, dano: float, como: String, hp: float, postura: float, postura_max: float, tonto: float) -> void:
	if not inimigos.has(id):
		return
	var e: RpgInimigo = inimigos[id]
	e.hp = hp
	e.postura = postura
	e.postura_max = postura_max
	e.atordoado = tonto
	if dano <= 0.0: # o chefe voltou ao começo, ou se ajustou ao tamanho do grupo
		e.hp_max = hp
		e.dano_mostrado = hp
		return
	e.pisca = 0.1
	fx.numero(e.position + Vector2(0, -34 * e.info.esc), dano, como)
	fx.anel(e.position, 22.0, Color(1, 1, 1, 0.8))


func mandar_parry(quem: Node2D, pos: float, quebra: bool) -> void:
	if quem is RpgInimigo:
		aparou.rpc_id(1, quem.id, pos * (1.0 + RpgFicha.atr("FOR") / 200.0), quebra)
	elif quem is RpgJogador:
		duelos.aparou(quem.id, pos)


@rpc("any_peer", "call_local", "reliable")
func aparou(id: int, pos: float, quebra: bool) -> void:
	if sou_host() and inimigos.has(id):
		inimigos[id].participantes[_quem()] = true
		inimigos[id].aparado(pos, quebra)


func mandar_lento(quem: Node2D) -> void:
	if quem is RpgInimigo:
		deixar_lento.rpc_id(1, quem.id)


@rpc("any_peer", "call_local", "reliable")
func deixar_lento(id: int) -> void:
	if sou_host() and inimigos.has(id):
		inimigos[id].ficar_lento()


@rpc("authority", "call_local", "reliable")
func atordoou(id: int, t: float) -> void:
	if not inimigos.has(id):
		return
	var e: RpgInimigo = inimigos[id]
	e.atordoado = t
	e.postura = 0.0
	fx.texto(e.position + Vector2(0, -44 * e.info.esc), "ATORDOADO!", Color("ffd23c"), 26)
	fx.anel(e.position, 80.0, Color("ffd23c"))
	Som.tocar("switch")


@rpc("authority", "call_local", "reliable")
func inimigo_novo(q: Array) -> void:
	var e := RpgInimigo.new()
	e.campo = self
	e.id = q[0]
	e.position = q[3]
	e.preparar(q[1], q[2], q[4], q[5])
	inimigos[e.id] = e
	camada.add_child(e)
	if e.tipo == "kaelen" or e.eco:
		chefe = e
		luta = {"parries": 0, "recebido": 0.0, "dado": 0.0, "t": 0.0}
		mostrar_faixa(e.info.nome.to_upper() + (" (eco)" if e.eco else ""))
		_anunciado = e.id
		e.provocar()
		Som.tocar("chefe")


## Só no host.
func matar(e: RpgInimigo) -> void:
	if e.morto:
		return
	e.morto = true
	e.interromper()
	var quem := []
	for j: RpgJogador in jogadores.values():
		if e.participantes.has(j.id) or j.position.distance_to(e.position) < 900.0:
			quem.append(j.id)
	inimigo_morreu.rpc(e.id, quem)
	if e.eco:
		return
	if e.tipo in ["guardiao", "kaelen"] and not mundo[e.tipo]:
		mundo[e.tipo] = true
		mundo_mudou.rpc(mundo)


@rpc("authority", "call_local", "reliable")
func mundo_mudou(m: Dictionary) -> void:
	mundo = m


@rpc("authority", "call_local", "reliable")
func inimigo_morreu(id: int, quem: Array) -> void:
	if not inimigos.has(id):
		return
	var e: RpgInimigo = inimigos[id]
	e.morto = true
	golpes = golpes.filter(func(g): return g.i != id)
	fx.cristais(e.position, 60 if e.chefe() else 20, Color("7fe3ff"))
	Som.tocar("explosao" if e.chefe() else "morte")
	inimigos.erase(id)
	e.queue_free()
	if multiplayer.get_unique_id() in quem:
		_premio(e.tipo, e.nivel, e.eco, e.hp_max)


@rpc("authority", "call_local", "reliable")
func inimigo_sumiu(id: int) -> void:
	if inimigos.has(id):
		fx.anel(inimigos[id].position, 90.0, Color("7ff0ff"))
		inimigos[id].queue_free()
		inimigos.erase(id)
		golpes = golpes.filter(func(g): return g.i != id)
		avisar("O chefe foi embora")


## Todos caíram ou fugiram.
func chefe_desistiu(e: RpgInimigo) -> void:
	if e.tipo == "kaelen" or e.eco:
		e.morto = true
		inimigo_sumiu.rpc(e.id)
	else:
		e.hp = e.hp_max
		e.postura = 0.0
		e.postura_max = 100.0
		e.position = e.origem
		e.participantes = {}
		e.grupo = 0
		if e.fase > 1:
			mudou_fase.rpc(e.id, 1)
		resultado.rpc(e.id, 0.0, "normal", e.hp, 0.0, 100.0, 0.0)


@rpc("authority", "call_local", "reliable")
func mudou_fase(id: int, f: int) -> void:
	if not inimigos.has(id):
		return
	inimigos[id].fase = f
	if f == 1:
		_anunciado = 0
		return
	var nomes: Array = ["FASE 2: O REINO DA MORTE", "FASE 3: MARCHA DOS MORTOS"] if inimigos[id].tipo == "mordekaiser" else ["FASE 2: QUEBRA DE LIMITE", "FASE 3: FÚRIA SILENCIOSA"]
	mostrar_faixa(nomes[f - 2])
	inimigos[id].provocar()
	Som.tocar("chefe")
	tremer(12.0)


func mostrar_faixa(s: String) -> void:
	faixa = [s, 3.0]


func _premio(tipo: String, nivel: int, eco: bool, hp_total: float) -> void:
	var eh_chefe: bool = RpgRegras.INIMIGOS[tipo].get("chefe", false)
	if eco:
		mostrar_faixa("ECO DERROTADO EM %d:%02d" % [int(luta.t / 60.0), int(luta.t) % 60])
		avisar("Parries: %d    Dano recebido: %d" % [luta.parries, roundi(luta.recebido)], Color("ffd76a"))
		return
	var xp := roundi(RpgRegras.tab(RpgRegras.T_XP_COMUM, nivel) * (10.0 if eh_chefe else RpgRegras.XP_COMUM))
	RpgFicha.d.abates = int(RpgFicha.d.abates) + 1
	ganhos.append(["+%d XP" % xp, Color("9fe8ff"), 4.0])
	var subiu := RpgFicha.ganhar_xp(xp)
	var it := eu.arma()
	if not it.is_empty() and RpgFicha.ganhar_maestria(it.arma, 40 if eh_chefe else 5):
		subiu_maestria(it.arma)
	var p := RpgRegras.sortear(tipo, nivel, RpgFicha.atr("SOR"))
	if tipo == "kaelen":
		p.mat["cristal"] = 1
		if luta.parries >= 3:
			p.mat["aegis"] = 1
		if luta.t < 75.0:
			p.mat["fio_sombra"] = 1
		if luta.recebido <= 0.0 and luta.dado >= hp_total * 0.15:
			p.mat["coracao"] = 1
			p.itens.append(RpgRegras.novo_acessorio("mascara", 5))
		if RpgFicha.dar_titulo("desbravador"):
			novo_titulo("desbravador")
		if RpgFicha.d.mundo.guardiao:
			RpgFicha.d.mundo.kaelen = true
	if tipo == "guardiao":
		RpgFicha.d.mundo.guardiao = true
		mostrar_faixa("REGIÃO 2 ABERTA: RUÍNAS DO CREPÚSCULO")
		if RpgFicha.dar_titulo("guardiao"):
			novo_titulo("guardiao")
	if tipo == "mordekaiser":
		mostrar_faixa("AS ALMAS ESTÃO LIVRES")
		if RpgFicha.dar_titulo("ferro"):
			novo_titulo("ferro")
	if eh_chefe and RpgFicha.defesa() <= 0.0 and RpgFicha.dar_titulo("pele_nua"):
		novo_titulo("pele_nua")
	if int(RpgFicha.d.abates) >= 200 and RpgFicha.dar_titulo("cacador"):
		novo_titulo("cacador")
	for l in RpgFicha.receber(p):
		ganhos.append([l[0], l[1], 5.0])
	while ganhos.size() > 9:
		ganhos.pop_front()
	Som.tocar("moeda")
	if subiu > 0:
		eu.encher()
		mostrar_faixa("NÍVEL %d" % int(RpgFicha.d.nivel))
		avisar(("Você tem %d pontos para distribuir" % int(RpgFicha.d.pontos)) + RpgToque.dica(" (Tab)", ""), Color("ffd76a"))
		fx.anel.rpc(eu.position, 90.0, Color("ffd76a"))
		Som.tocar("nivel")
	RpgFicha.salvar()


func subiu_maestria(tipo: String) -> void:
	var n := int(RpgFicha.d.maestria[tipo].nivel)
	ganhos.append(["Maestria de %s: %d" % [RpgRegras.ARMAS[tipo].nome, n], Color("ffb060"), 4.0])
	if n in [10, 25]:
		avisar("Nova habilidade de %s liberada!" % RpgRegras.ARMAS[tipo].nome, Color("ffd76a"))
		Som.tocar("nivel")


func novo_titulo(t: String) -> void:
	avisar("Título: %s" % RpgRegras.TITULOS[t].nome, Color("ffd76a"))
	Som.tocar("nivel")


# ------------------------------------------------------------ queda

func derrubado() -> void:
	if not duelo.is_empty():
		duelos.cai()
		return
	eu.cair()
	Som.tocar("derrota")


func voltar_ao_acampamento() -> void:
	eu.position = RpgChao.FOGUEIRA + Vector2(0, 90)
	_camera.position = eu.position
	eu.levantar(1.0)
	eu.encher()
	avisar("Você acordou no acampamento")


# ------------------------------------------------------------ Kaelen

@rpc("any_peer", "call_local", "reliable")
func pedir_kaelen() -> void:
	if not sou_host():
		return
	if is_instance_valid(chefe) and not chefe.morto:
		return
	if hora >= 120.0:
		falar.rpc_id(_quem(), "Os ponteiros não se movem. Talvez depois da meia-noite...")
		return
	var perto_dele := 0
	for j: RpgJogador in jogadores.values():
		if j.position.distance_to(RpgChao.ALTAR) < 1000.0:
			perto_dele += 1
	criar_inimigo("kaelen", 30, RpgChao.ALTAR + Vector2(0, -190), perto_dele)


@rpc("any_peer", "call_local", "reliable")
func pedir_eco(nivel: int, qual := "kaelen") -> void:
	if not sou_host() or (is_instance_valid(chefe) and not chefe.morto):
		return
	var perto_dele := 0
	for j: RpgJogador in jogadores.values():
		if j.position.distance_to(RpgChao.ARENA) < 700.0:
			perto_dele += 1
	if not RpgRegras.CHEFES.has(qual):
		return
	criar_inimigo(qual, clampi(nivel, 1, 50), RpgChao.ARENA + Vector2(0, -60), perto_dele, true)


@rpc("authority", "call_local", "reliable")
func falar(s: String) -> void:
	avisar(s, Color("c8d0ff"))


# ------------------------------------------------------------ redistribuir atributos

func redistribuir() -> bool:
	if not duelo.is_empty():
		avisar("Não dá para redistribuir atributos durante um duelo", Color("ff9c8f"))
		return false
	var n := RpgFicha.redistribuir()
	if n == 0:
		return false
	eu.hp_max = RpgFicha.hp_max()
	eu.hp = minf(eu.hp, eu.hp_max)
	eu.mp = minf(eu.mp, RpgFicha.mp_max())
	eu.est = minf(eu.est, RpgFicha.est_max())
	RpgFicha.salvar()
	fx.anel.rpc(eu.position, 90.0, Color("5fc8ff"))
	Som.tocar("nivel")
	avisar("Atributos redistribuídos: %d pontos devolvidos" % n, Color("ffd76a"))
	return true


# ------------------------------------------------------------ duelos (as regras ficam em duelos.gd)

## Convida um jogador para um duelo de um contra um.
func convidar(id: int, nivelado: bool) -> void:
	duelos.pedir([[eu.id], [id]], nivelado)


func aceitar_duelo(_de: int, _nivelado: bool) -> void:
	duelos.responder(true)


func recusar_duelo() -> void:
	duelos.responder(false)


func texto_times() -> String:
	return duelos.texto_times()
