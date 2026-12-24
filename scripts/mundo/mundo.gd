class_name Mundo
extends Node2D
## A sala atual e quem está nela. O host decide as mudanças de sala; todos montam a mesma sala pela semente.

signal avisou(texto: String)
signal sala_mudou
signal interagiu(o_que: String)
signal escolher_bencao(opcoes: Array)

const RAIO_PORTAL := 62.0
const CICLO_ESPINHO := 3.2

var mapa: Mapa
var info := {}
var tema := {}
var jogadores := {} # id na rede -> Jogador
var fichas := {}
var eu: Jogador = null
var portais := []
var pontos := [] # lojas e pessoas da vila
var baus := []
var espinhos := []
var explorado := PackedByteArray()
var relogio := 0.0
## Ligado quando uma janela está aberta: o mago não recebe comandos
var bloqueado := false

# só o host usa
var andar := 1
var temas_andar: Array = []
var limpos: Array = []
var dicas: Array = []
var lab_guardiao := -1
var andar_alvo := 1
var _derrota := 0.0
var _numero_sala := 0

var cenario := Cenario.new()
var chao := ChaoVivo.new()
var camada := Node2D.new()
var combate := Combate.new()
var efeitos := Efeitos.new()
var camera := Camera2D.new()
var _sombra := CanvasModulate.new()


func _ready() -> void:
	cenario.name = "Cenario"
	combate.name = "Combate"
	camada.name = "Camada"
	camada.y_sort_enabled = true
	cenario.camada = camada
	for no in [cenario, chao, camada, combate, efeitos, camera, _sombra]:
		add_child(no)
	camera.zoom = Vector2.ONE * 1.15
	camera.make_current()
	RenderingServer.set_default_clear_color(Color("0d0f1c"))
	# carrega já o que aparece no meio da luta, para não travar no primeiro uso
	for nome in Efeitos.TIRAS:
		Arte.img("efeitos/" + nome)
	for classe in Classes.LISTA:
		Arte.img(classe.sprite)
	multiplayer.peer_disconnected.connect(_saiu)
	Progresso.mudou.connect(_mandar_ficha)
	Progresso.titulo_ganho.connect(func(id):
		avisar("Título conquistado: %s" % Titulos.LISTA[id].nome)
		Som.tocar("nivel"))


# ---------- Entrar na partida ----------
func iniciar_como_host() -> void:
	andar_alvo = mini(Progresso.dados.andar, Monstros.TOTAL_ANDARES)
	fichas = {multiplayer.get_unique_id(): Progresso.ficha()}
	_montar_jogadores()
	ir_vila()


func pedir_entrada() -> void:
	_entrar.rpc_id(1, Progresso.ficha())


@rpc("any_peer", "reliable")
func _entrar(ficha: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	fichas[peer] = ficha
	_receber_fichas.rpc(fichas)
	_carregar_sala.rpc_id(peer, info, combate.foto())
	avisar_todos("%s entrou no grupo" % str(ficha.get("nome", "Mago")))


@rpc("authority", "call_local", "reliable")
func _receber_fichas(todas: Dictionary) -> void:
	fichas = todas
	_montar_jogadores()


func _mandar_ficha() -> void:
	if eu:
		eu.recalcular()
		_atualizar_ficha.rpc(Progresso.ficha())


@rpc("any_peer", "call_local", "reliable")
func _atualizar_ficha(ficha: Dictionary) -> void:
	var peer := multiplayer.get_remote_sender_id()
	fichas[peer] = ficha
	if jogadores.has(peer):
		jogadores[peer].ficha = ficha


func _montar_jogadores() -> void:
	for peer in fichas:
		if jogadores.has(peer):
			jogadores[peer].ficha = fichas[peer]
			continue
		var j := Jogador.new()
		j.mundo = self
		j.peer = peer
		j.ficha = fichas[peer]
		j.meu = peer == multiplayer.get_unique_id()
		jogadores[peer] = j
		camada.add_child(j)
		if j.meu:
			eu = j
		if mapa:
			j.position = _lugar_inicial(peer)


func _saiu(peer: int) -> void:
	if jogadores.has(peer):
		avisar("%s saiu do grupo" % jogadores[peer].ficha.get("nome", "Mago"))
		jogadores[peer].queue_free()
	jogadores.erase(peer)
	fichas.erase(peer)


# ---------- Avisos ----------
func avisar(texto: String) -> void:
	avisou.emit(texto)


func avisar_todos(texto: String) -> void:
	_aviso.rpc(texto)


@rpc("authority", "call_local", "reliable")
func _aviso(texto: String) -> void:
	avisar(texto)


# ---------- Troca de sala (host) ----------
func _mudar(tipo: String, extra := {}) -> void:
	_numero_sala += 1
	_derrota = 0.0
	var nova := {
		"n": _numero_sala, "tipo": tipo, "semente": randi() & 0x7fffffff, "andar": andar, "andar_alvo": andar_alvo,
		"max_andar": mini(Progresso.dados.andar, Monstros.TOTAL_ANDARES),
		"temas": temas_andar, "limpos": limpos, "dicas": dicas, "portao": lab_guardiao < 0, "abertos": [], "saida": Vector2.ZERO,
	}
	nova.merge(extra, true)
	_carregar_sala.rpc(nova, [])
	if tipo == "labirinto":
		combate.povoar(nova)


func ir_vila() -> void:
	_mudar("vila")


func iniciar_andar(numero: int) -> void:
	andar = clampi(numero, 1, Monstros.TOTAL_ANDARES)
	# o guardião de cada andar só pode ser derrotado uma vez; depois o portão fica aberto
	lab_guardiao = -1 if andar < Progresso.dados.andar else randi() % Monstros.LABIRINTOS_POR_ANDAR
	temas_andar = range(Monstros.TEMAS.size())
	temas_andar.shuffle()
	temas_andar = temas_andar.slice(0, Monstros.LABIRINTOS_POR_ANDAR)
	limpos = [false, false, false, false, false]
	dicas = [false, false, false, false, false]
	_mudar("salao")
	avisar_todos("Andar %d: %s" % [andar, "o portão está aberto" if lab_guardiao < 0 else "escolham um labirinto"])


@rpc("any_peer", "call_local", "reliable")
func escolher_andar(numero: int) -> void:
	if not multiplayer.is_server() or info.tipo != "vila":
		return
	andar_alvo = clampi(numero, 1, info.max_andar)
	info.andar_alvo = andar_alvo
	_andar_escolhido.rpc(andar_alvo)
	avisar_todos("Destino: andar %d. Reúnam o grupo na porta da torre" % andar_alvo)


@rpc("authority", "call_local", "reliable")
func _andar_escolhido(numero: int) -> void:
	info.andar_alvo = numero
	for p in portais:
		if p.acao == "torre":
			p.nome = "Subir ao andar %d" % numero


func _usar_portal(acao: String) -> void:
	match acao:
		"torre": iniciar_andar(andar_alvo)
		"vila": ir_vila()
		"salao": _mudar("salao")
		"subir": iniciar_andar(andar + 1)
		_: _mudar("labirinto", {"lab": int(acao), "tema": temas_andar[int(acao)]})


## O chefe derrotado revela mais um labirinto sem o guardião
func revelar_pista() -> String:
	var errados := []
	for i in temas_andar.size():
		if i != lab_guardiao and not limpos[i] and not dicas[i]:
			errados.append(i)
	if lab_guardiao < 0 or errados.is_empty():
		return ""
	var i: int = errados.pick_random()
	dicas[i] = true
	return Monstros.TEMAS[temas_andar[i]].nome


@rpc("authority", "call_local", "reliable")
func abrir_saida(pos: Vector2, acao: String, nome: String) -> void:
	info.saida = pos
	info.saida_acao = acao
	info.saida_nome = nome
	_portal(pos, "portao" if acao == "subir" else "saida", nome, acao)


# ---------- Montar a sala (todos) ----------
@rpc("authority", "call_local", "reliable")
func _carregar_sala(nova: Dictionary, monstros: Array) -> void:
	var veio_da_vila: bool = info.get("tipo", "vila") == "vila"
	info = nova.duplicate(true)
	portais.clear()
	pontos.clear()
	baus.clear()
	espinhos.clear()
	efeitos.limpar()
	relogio = 0.0
	match info.tipo:
		"vila": _montar_vila()
		"salao": _montar_salao(veio_da_vila)
		"labirinto": _montar_labirinto()
	_sombra.color = Color.WHITE.lerp(Color(0.12, 0.1, 0.2), 1.0 - float(tema.get("luz", 1.0)))
	explorado.resize(mapa.w * mapa.h)
	explorado.fill(0)
	for peer in jogadores:
		jogadores[peer].nova_sala(_lugar_inicial(peer))
	combate.nova_sala(monstros)
	sala_mudou.emit()


func _lugar_inicial(peer: int) -> Vector2:
	var ordem := fichas.keys()
	ordem.sort()
	var i := maxi(0, ordem.find(peer))
	var base := Mapa.centro(1, 1)
	if info.get("tipo") == "vila":
		base = Vila.INICIO * Mapa.BLOCO
	elif info.get("tipo") == "salao":
		base = Vector2(8.5, 6) * Mapa.BLOCO
	var desvio: Vector2 = [Vector2.ZERO, Vector2(14, 0), Vector2(0, 14), Vector2(14, 14)][i % 4]
	return base + desvio * (1.0 if info.get("tipo") == "labirinto" else 2.6)


func _portal(pos: Vector2, tipo: String, nome: String, acao: String, extra := {}) -> void:
	var p := {"pos": pos, "tipo": tipo, "nome": nome, "acao": acao, "espera": true, "fechado": false, "nota": ""}
	p.merge(extra, true)
	portais.append(p)


func _montar_vila() -> void:
	tema = {"nome": "Vila de Arkaroti", "luz": 1.0}
	mapa = Vila.mapa()
	pontos = Vila.pontos()
	Progresso.bencaos.clear()
	Progresso.refeicao = 0
	_portal(Vector2(13.5, 5.5) * Mapa.BLOCO, "torre", "Subir ao andar %d" % info.andar_alvo, "torre")
	cenario.montar(mapa, tema, "vila", [])
	avisar("Vila de Arkaroti")


func _montar_salao(veio_da_vila: bool) -> void:
	if veio_da_vila and Progresso.dados.get("refeicao", false):
		Progresso.refeicao = 25
		Progresso.dados.refeicao = false
		Progresso.salvar()
	tema = Monstros.TEMA_SALAO
	mapa = Mapa.vazio(17, 10)
	for i in info.temas.size():
		var limpo: bool = info.limpos[i]
		_portal(Vector2(2.5 + i * 3, 2.1) * Mapa.BLOCO, "porta", "Explorado" if limpo else Monstros.TEMAS[info.temas[i]].nome, str(i), {
			"fechado": limpo, "nota": "O guardião não está aqui" if info.dicas[i] and not limpo else "",
		})
	_portal(Vector2(8.5, 8.4) * Mapa.BLOCO, "saida", "Voltar à vila", "vila")
	if info.portao and info.andar < Monstros.TOTAL_ANDARES:
		_portal(Vector2(14.5, 6.5) * Mapa.BLOCO, "portao", "Subir ao andar %d" % (info.andar + 1), "subir")
	cenario.montar(mapa, tema, "masmorra", portais.map(func(p): return p.pos))


func _montar_labirinto() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = info.semente
	tema = Monstros.TEMAS[info.tema]
	for quem in [tema.corpo, tema.atirador, tema.chefe, Monstros.GUARDIOES[info.andar - 1]]:
		Arte.img("inimigos/" + quem.sprite)
	mapa = Mapa.labirinto(rng)
	_portal(Mapa.centro(1, 1), "saida", "Sair do labirinto", "salao")
	if info.saida != Vector2.ZERO: # quem entra depois do chefe morto também vê a saída
		_portal(info.saida, "portao" if info.saida_acao == "subir" else "saida", info.saida_nome, info.saida_acao)
	var livres := blocos_livres()
	Mapa.embaralhar(livres, rng)
	for i in 4:
		baus.append({"pos": Mapa.centro(livres[i].x, livres[i].y), "aberto": 0.0 if i in info.abertos else -1.0})
	for i in range(4, 20):
		espinhos.append({"b": livres[i], "atraso": rng.randf() * CICLO_ESPINHO, "ferido": {}})
	var ocupados := portais.map(func(p): return p.pos) + baus.map(func(b): return b.pos)
	ocupados += espinhos.map(func(e): return Mapa.centro(e.b.x, e.b.y))
	cenario.montar(mapa, tema, "floresta" if tema.get("ar_livre", false) else "masmorra", ocupados)
	avisar("%s: encontrem o chefe" % tema.nome)


## Blocos alcançáveis, longe da entrada e do covil do chefe
func blocos_livres() -> Array:
	var campo := mapa.campo(Mapa.centro(1, 1))
	var lista := []
	for y in mapa.h:
		for x in mapa.w:
			if campo[y * mapa.w + x] < Mapa.LONGE and x + y > 7 and x + y < (mapa.w - 2) * 2 - 2:
				lista.append(Vector2i(x, y))
	return lista


# ---------- A cada quadro ----------
func vivos() -> Array:
	return jogadores.values().filter(func(j): return not j.caido)


func na_vila() -> bool:
	return info.get("tipo", "vila") == "vila"


func _process(dt: float) -> void:
	if eu == null or mapa == null:
		return
	relogio += dt
	camera.position = eu.position
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * efeitos.tremor
	_explorar()
	_pisar_espinhos()
	if multiplayer.is_server():
		_verificar_portais()
		_verificar_baus()
		_verificar_derrota(dt)


func ponto_perto() -> Dictionary:
	for p in pontos:
		if p.pos.distance_to(eu.position) < 50.0:
			return p
	return {}


func dentro_do_portal(p: Dictionary) -> int:
	return vivos().filter(func(j): return j.position.distance_to(p.pos) < RAIO_PORTAL).size()


## O portal só abre com o grupo inteiro (quem está de pé) em cima dele
func _verificar_portais() -> void:
	var grupo := vivos().size()
	for p in portais:
		var n := dentro_do_portal(p)
		if p.espera:
			p.espera = n > 0
		elif not p.fechado and grupo > 0 and n == grupo:
			_usar_portal(p.acao)
			return


func _verificar_baus() -> void:
	for i in baus.size():
		if baus[i].aberto < 0.0 and vivos().any(func(j): return j.position.distance_to(baus[i].pos) < 46.0):
			info.abertos.append(i)
			_abrir_bau.rpc(i)


@rpc("authority", "call_local", "reliable")
func _abrir_bau(i: int) -> void:
	if i >= baus.size():
		return
	baus[i].aberto = relogio
	var ouro: int = 10 + randi() % 12 + info.andar * 5
	Progresso.dados.ouro += ouro
	var achou := 1 + randi() % 2
	Progresso.guardar_material(tema.material, achou)
	Progresso.salvar()
	efeitos.numero(baus[i].pos - Vector2(0, 40), "+%d de ouro" % ouro, Color("ffd76a"), 17, 1.4)
	efeitos.numero(baus[i].pos - Vector2(0, 20), "+%d %s" % [achou, Armas.MATERIAIS[tema.material]], Color("bfe6ff"), 15, 1.6)
	efeitos.faiscas(baus[i].pos, Color("ffd76a"), 16, 150.0)
	Som.tocar("moeda")


func _verificar_derrota(dt: float) -> void:
	if na_vila() or jogadores.is_empty() or not vivos().is_empty():
		_derrota = 0.0
		return
	if _derrota == 0.0:
		avisar_todos("O grupo caiu... voltando para a vila")
	_derrota += dt
	if _derrota > 3.0:
		ir_vila()


## 0: recolhidos, 1: avisando, 2: levantados
func fase_espinho(e: Dictionary) -> int:
	var t := fmod(relogio + e.atraso, CICLO_ESPINHO)
	return 0 if t < 1.7 else 1 if t < 2.3 else 2


func _pisar_espinhos() -> void:
	for e in espinhos:
		if fase_espinho(e) != 2:
			e.ferido.clear()
			continue
		if Mapa.bloco(eu.position) == e.b and not e.ferido.has(0):
			e.ferido[0] = true
			eu.receber_golpe(16.0 * (1.0 + (info.andar - 1) * Monstros.DANO_POR_ANDAR))
		if multiplayer.is_server():
			combate.espetar(e)


func _explorar() -> void:
	for j in jogadores.values():
		var b := Mapa.bloco(j.position)
		for y in range(maxi(0, b.y - 5), mini(mapa.h, b.y + 6)):
			for x in range(maxi(0, b.x - 6), mini(mapa.w, b.x + 7)):
				explorado[y * mapa.w + x] = 1


# ---------- O que os amigos veem do seu mago ----------
func mandar_estado(f: PackedFloat32Array) -> void:
	if not multiplayer.get_peers().is_empty():
		_estado.rpc(info.n, f)


@rpc("any_peer", "unreliable_ordered", "call_remote", 2)
func _estado(n: int, f: PackedFloat32Array) -> void:
	var j: Jogador = jogadores.get(multiplayer.get_remote_sender_id())
	if j and n == info.get("n", -1) and f.size() == Jogador.TAMANHO_ESTADO:
		j.receber_estado(f)


@rpc("any_peer", "call_local", "unreliable")
func mostrar(tira: String, pos: Vector2, largura: float, dura: float, angulo: float, cor: Color) -> void:
	if Efeitos.TIRAS.has(tira):
		efeitos.animar(tira, pos, largura, dura, angulo, cor)


@rpc("any_peer", "call_local", "unreliable")
func mostrar_anel(pos: Vector2, raio: float, cor: Color) -> void:
	efeitos.anel(pos, raio, cor)


@rpc("any_peer", "call_local", "reliable")
func gritar(texto: String, cor: Color) -> void:
	var j: Jogador = jogadores.get(multiplayer.get_remote_sender_id())
	if j:
		efeitos.numero(j.position - Vector2(0, 74), texto, cor, 17, 1.1)
