class_name Combate
extends Node2D
## Regras da luta. O host controla os monstros e calcula o dano neles;
## cada jogador decide no próprio PC se foi atingido, esquivou ou aparou (assim a internet lenta não atrapalha o aparo).

const FOTOS_POR_SEGUNDO := 15.0
const ACORDA := 800.0
const DORME := 1000.0
const MAX_PARA_INVOCAR := 14
const MAX_CRIATURAS := 3

## Switch: quem abriu a guarda sai, outro entra com uma Sword Skill
const TEMPO_ABERTURA := 1.7
const TEMPO_ABERTURA_CHEFE := 1.4
const GUARDA_DEPOIS := 3.5
const DANO_ABERTO := 1.3
const DANO_SWITCH := 2.0
const DANO_POR_CADEIA := 0.3
const MAX_CADEIA := 4

var mundo: Mundo
var monstros := {} # id -> Monstro
var tiros := {} # id -> dados do projétil
var zonas := []
var criaturas := {} # id -> dados da invocação

var _proximo_id := 1
var _campos := {} # jogador -> mapa de distâncias
var _campo_t := 0.0
var _foto_t := 0.0
var _guardiao_t := -1.0
var _lugar_guardiao := Vector2.ZERO


func _ready() -> void:
	mundo = get_parent()


func _host() -> bool:
	return multiplayer.is_server()


func _n() -> int:
	return mundo.info.get("n", 0)


func nova_sala(lista: Array) -> void:
	for m in monstros.values():
		m.queue_free()
	monstros.clear()
	tiros.clear()
	zonas.clear()
	criaturas.clear()
	_campos.clear()
	_campo_t = 0.0
	_guardiao_t = -1.0
	_criar(lista)


# ---------- Criação dos monstros (host) ----------
func povoar(info: Dictionary) -> void:
	var lista := []
	var livres := mundo.blocos_livres()
	# o labirinto é dividido em 3 x 3 setores, com um grupo de 5 ou 6 monstros em cada um
	for sy in 3:
		for sx in 3:
			if (sx == 0 and sy == 0) or (sx == 2 and sy == 2):
				continue
			var setor := livres.filter(func(b): return mini(2, b.x / 11) == sx and mini(2, b.y / 11) == sy)
			if setor.is_empty():
				continue
			var c: Vector2i = setor.pick_random()
			var area := setor.filter(func(b): return absi(b.x - c.x) + absi(b.y - c.y) <= 2)
			area.shuffle()
			for k in 5 + randi() % 2:
				var b: Vector2i = area[k % area.size()]
				lista.append(_novo(Monstros.ATIRADOR if k < 2 else Monstros.CORPO, info.tema, Mapa.centro(b.x, b.y)))
	lista.append(_novo(Monstros.CHEFE, info.tema, Mapa.centro(mundo.mapa.w - 2, mundo.mapa.h - 2)))
	_criar_monstros.rpc(_n(), lista)


func _novo(tipo: int, tema: int, pos: Vector2) -> Array:
	var v := Monstros.variante(tipo, tema, mundo.info.andar)
	var amigos := mundo.jogadores.size() - 1
	var hp: float = Monstros.TIPOS[tipo].hp * v.get("hp", 1.0) * (1.0 + (mundo.info.andar - 1) * Monstros.VIDA_POR_ANDAR)
	hp *= 1.0 + amigos * Monstros.VIDA_POR_JOGADOR[tipo]
	_proximo_id += 1
	return [_proximo_id, tipo, tema, pos.x, pos.y, hp, hp]


@rpc("authority", "call_local", "reliable")
func _criar_monstros(n: int, lista: Array) -> void:
	if n == _n():
		_criar(lista)


func _criar(lista: Array) -> void:
	for dados in lista:
		var m := Monstro.new()
		m.configurar(dados, mundo.info.andar)
		m.remoto = not _host()
		monstros[m.id] = m
		mundo.camada.add_child(m)
		if m.tipo == Monstros.GUARDIAO and mundo.eu:
			mundo.eu.ferido_na_luta = false
			mundo.efeitos.tremer(18.0)
			Som.tocar("chefe")
			mundo.avisar("%s despertou!" % m.nome)


## Retrato da sala para quem entra no meio
func foto() -> Array:
	return monstros.values().filter(func(m): return m.hp > 0.0).map(func(m):
		return [m.id, m.tipo, m.tema, m.position.x, m.position.y, m.hp, m.max_hp])


# ---------- A cada quadro ----------
func _physics_process(dt: float) -> void:
	if mundo.mapa == null or mundo.eu == null:
		return
	_mover_tiros(dt)
	_cair_zonas(dt)
	if not _host():
		_encostar_na_investida()
		return
	_campo_t -= dt
	if _campo_t <= 0.0:
		_campo_t = 0.25
		_campos.clear()
		for j in mundo.vivos():
			_campos[j.peer] = mundo.mapa.campo(j.position)
	for m in monstros.values():
		if m.hp > 0.0:
			_pensar(m, dt)
	_separar()
	_mover_criaturas(dt)
	_encostar_na_investida()
	if _guardiao_t > 0.0:
		_guardiao_t -= dt
		if _guardiao_t <= 0.0:
			_criar_monstros.rpc(_n(), [_novo(Monstros.GUARDIAO, mundo.info.tema, _lugar_guardiao)])
	_foto_t -= dt
	if _foto_t <= 0.0:
		_foto_t = 1.0 / FOTOS_POR_SEGUNDO
		_mandar_foto()


func _mandar_foto() -> void:
	if multiplayer.get_peers().is_empty():
		return
	var f := PackedFloat32Array()
	for m in monstros.values():
		if m.hp > 0.0 and m.acordado:
			f.append_array([m.id, m.position.x, m.position.y, m.angulo, m.hp, m.marcas, m.golpe, m.parte_quebra])
	var c := PackedFloat32Array()
	for id in criaturas:
		var a: Dictionary = criaturas[id]
		c.append_array([id, a.pos.x, a.pos.y, a.vida / a.max, 1.0 if a.demonio else 0.0])
	_receber_foto.rpc(_n(), f, c)


@rpc("authority", "unreliable_ordered", "call_remote", 1)
func _receber_foto(n: int, f: PackedFloat32Array, c: PackedFloat32Array) -> void:
	if n != _n():
		return
	for i in range(0, f.size(), 8):
		var m: Monstro = monstros.get(int(f[i]))
		if m == null or m.morto >= 0.0:
			continue
		m.alvo_pos = Vector2(f[i + 1], f[i + 2])
		m.angulo = f[i + 3]
		m.hp = f[i + 4]
		m.marcas = int(f[i + 5])
		m.golpe = f[i + 6]
		m.parte_quebra = f[i + 7]
		m.acordado = true
	criaturas.clear()
	for i in range(0, c.size(), 5):
		criaturas[int(c[i])] = {"pos": Vector2(c[i + 1], c[i + 2]), "vida": c[i + 3], "max": 1.0, "demonio": c[i + 4] > 0.5}


func _alvo(m: Monstro) -> Jogador:
	var melhor: Jogador = null
	for j in mundo.vivos():
		if melhor == null or j.position.distance_squared_to(m.position) < melhor.position.distance_squared_to(m.position):
			melhor = j
	return melhor


# ---------- Inteligência dos monstros (host) ----------
func _pensar(m: Monstro, dt: float) -> void:
	for chave in ["lento", "preso", "descanso", "guarda"]:
		m.set(chave, maxf(0.0, m.get(chave) - dt))
	m.quebra = maxf(0.0, m.quebra - m.quebra_max * 0.06 * dt)
	_queimar(m, dt)
	if m.hp <= 0.0:
		return
	if m.abertura > 0.0:
		m.abertura -= dt
		if m.abertura <= 0.0:
			m.cadeia = 0
			m.usos.clear()
			m.guarda = GUARDA_DEPOIS if m.tipo > 1 else 1.0
		m.atualizar_marcas(false)
		return
	if m.atordoado > 0.0:
		m.atordoado -= dt
		m.atualizar_marcas(false)
		return
	var alvo := _alvo(m)
	if alvo == null:
		m.preparo = 0.0
		m.atualizar_marcas(false)
		return
	var d := m.position.distance_to(alvo.position)
	if not m.acordado:
		if d < 330.0 and mundo.mapa.visao(m.position, alvo.position):
			m.acordado = true
		return
	if d > DORME and m.tipo != Monstros.GUARDIAO:
		m.acordado = false
		return
	m.atualizar_marcas(_agir(m, alvo, d, dt))


## Devolve se o monstro andou
func _agir(m: Monstro, alvo: Jogador, d: float, dt: float) -> bool:
	if m.investida > 0.0:
		m.investida -= dt
		m.angulo = m.angulo_investida
		if m.preso <= 0.0:
			m.position = mundo.mapa.empurrar(m.position, m.angulo_investida, 520.0 * dt, m.r)
		return true
	if m.espiral > 0:
		m.espiral_t -= dt
		if m.espiral_t <= 0.0:
			m.espiral_t = 0.07
			m.espiral -= 1
			var a := m.espiral * 0.42 + m.usados
			_tiros_do_monstro(m, [a, a + PI], 0.5)
		return false
	if m.preparo <= 0.0:
		m.angulo = (alvo.position - m.position).angle()
	# golpe corpo a corpo: avisa no chão e só depois acerta
	if m.preparo > 0.0:
		m.preparo = maxf(0.0, m.preparo - dt)
		if m.preparo == 0.0:
			m.descanso = 0.8
			_bater.rpc(_n(), m.id, m.position, m.alcance(), m.dano)
		return false
	if m.descanso <= 0.0 and d < m.alcance() - 8.0:
		m.preparo = m.tempo_preparo()
		return false
	m.timer -= dt * (1.35 if m.furioso else 1.0)
	var ve := mundo.mapa.visao(m.position, alvo.position)
	var andou := false
	if not m.lancando() and m.preso <= 0.0 and not (m.tipo == Monstros.ATIRADOR and d <= 230.0 and ve):
		var destino := mundo.mapa.rumo(m.position, alvo.position, _campos.get(alvo.peer, PackedInt32Array()))
		var passo := m.vel * dt * (0.5 if m.lento > 0.0 else 1.0)
		m.position = mundo.mapa.mover(m.position, (destino - m.position).limit_length(passo), m.r)
		andou = true
	if m.tipo > 0 and m.timer <= 0.0:
		if m.tipo == Monstros.ATIRADOR:
			m.timer = 2.0
			if ve:
				_tiros_do_monstro(m, [m.angulo], 1.0)
		else:
			_ataque_de_chefe(m, alvo)
	return andou


func _ataque_de_chefe(m: Monstro, alvo: Jogador) -> void:
	var grande := m.tipo == Monstros.GUARDIAO
	m.timer = 2.2 if grande else 2.6
	if not m.furioso and m.hp < m.max_hp / 2.0:
		m.furioso = true
		mundo.avisar_todos("%s ficou furioso!" % m.nome)
	var ataque: String = m.ataques[m.usados % m.ataques.size()]
	if ataque == "invocar" and monstros.size() > MAX_PARA_INVOCAR and monstros.values().filter(func(o): return o.acordado).size() > MAX_PARA_INVOCAR:
		ataque = "anel"
	match ataque:
		"anel":
			var n := 14 if grande else 8
			_tiros_do_monstro(m, range(n).map(func(j): return j * TAU / n + m.usados * 0.3), 0.7)
		"leque":
			var meio := 3 if grande else 2
			_tiros_do_monstro(m, range(-meio, meio + 1).map(func(j): return m.angulo + j * 0.2), 0.6, 280.0)
		"espiral":
			m.espiral = 24 if grande else 14
			m.espiral_t = 0.0
		"investida":
			m.investida = 0.55
			m.angulo_investida = m.angulo
		"invocar":
			var lista := []
			for i in 2:
				lista.append(_novo(Monstros.CORPO, m.lacaio, mundo.mapa.empurrar(m.position, randf() * TAU, 60.0, 13.0)))
			_criar_monstros.rpc(_n(), lista)
			for dados in lista:
				monstros[dados[0]].acordado = true
		"chuva":
			for j in 6 if grande else 4:
				var desvio := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (190.0 if j else 0.0)
				# em grupo, a chuva se divide entre os jogadores
				var quem: Jogador = alvo if j == 0 else mundo.vivos().pick_random()
				_criar_zona.rpc(_n(), quem.position + desvio, 62.0, 0.9 + j * 0.15, m.dano * 0.7, 0, 0)
	m.usados += 1


func _queimar(m: Monstro, dt: float) -> void:
	if m.queima <= 0.0:
		return
	m.queima -= dt
	m.queima_t += dt
	if m.queima_t >= 0.34:
		m.queima_t = 0.0
		var dano: float = m.queima_dano * 0.34
		m.hp -= dano
		_acertos.rpc(_n(), m.queima_autor, [[m.id, dano, false, m.hp]], "queima", "")
		if m.hp <= 0.0:
			_matar(m, m.queima_autor)


## Corpos não se atravessam: os monstros se empurram e desviam dos jogadores
func _separar() -> void:
	var ativos := monstros.values().filter(func(m): return m.hp > 0.0 and m.acordado)
	for i in ativos.size():
		var a: Monstro = ativos[i]
		for k in range(i + 1, ativos.size()):
			var b: Monstro = ativos[k]
			var soma := a.r + b.r
			var v := b.position - a.position
			if v.length_squared() >= soma * soma:
				continue
			var d := v.length()
			var dir := v / d if d > 0.01 else Vector2.from_angle(randf() * TAU)
			a.position = mundo.mapa.mover(a.position, -dir * (soma - d) * 0.5, a.r)
			b.position = mundo.mapa.mover(b.position, dir * (soma - d) * 0.5, b.r)
		for j in mundo.vivos():
			var v: Vector2 = a.position - j.position
			var soma: float = a.r + Jogador.RAIO
			if v.length_squared() < soma * soma and v.length() > 0.01:
				a.position = mundo.mapa.mover(a.position, v.normalized() * (soma - v.length()), a.r)


# ---------- Golpes dos monstros (cada um confere o próprio mago) ----------
@rpc("authority", "call_local", "reliable")
func _bater(n: int, id: int, pos: Vector2, alcance: float, dano: float) -> void:
	if n == _n() and mundo.eu.position.distance_to(pos) < alcance:
		mundo.eu.receber_golpe(dano, id)


func _encostar_na_investida() -> void:
	for m in monstros.values():
		if m.morto < 0.0 and m.tem(Monstro.INVESTINDO) and m.position.distance_to(mundo.eu.position) < m.r + Jogador.RAIO + 8.0:
			mundo.eu.receber_golpe(m.dano * 0.8, m.id)


func espetar(e: Dictionary) -> void:
	for m in monstros.values():
		if m.hp > 0.0 and Mapa.bloco(m.position) == e.b and not e.ferido.has(m.id):
			e.ferido[m.id] = true
			var dano: float = 25.0 + mundo.info.andar * 5.0
			m.hp -= dano
			_acertos.rpc(_n(), 0, [[m.id, dano, false, m.hp]], "espinho", "")
			if m.hp <= 0.0:
				_matar(m, 0)


# ---------- Aberturas e Switch ----------
func pedir_abertura(id: int) -> void:
	_aparado.rpc_id(1, _n(), id)


@rpc("any_peer", "call_local", "reliable")
func _aparado(n: int, id: int) -> void:
	if _host() and n == _n() and monstros.has(id):
		_abrir(monstros[id], multiplayer.get_remote_sender_id())


func _abrir(m: Monstro, autor: int) -> void:
	if m.hp <= 0.0 or m.abertura > 0.0 or m.guarda > 0.0:
		return
	m.abertura = TEMPO_ABERTURA_CHEFE if m.tipo > 1 else TEMPO_ABERTURA
	m.abridor = autor
	m.cadeia = 0
	m.quebra = 0.0
	m.preparo = 0.0
	m.investida = 0.0
	m.espiral = 0
	m.usos.clear()
	m.atualizar_marcas(false)
	_abriu.rpc(_n(), m.id)


@rpc("authority", "call_local", "reliable")
func _abriu(n: int, id: int) -> void:
	var m: Monstro = monstros.get(id)
	if n != _n() or m == null:
		return
	var sozinho := mundo.jogadores.size() == 1
	mundo.efeitos.numero(m.position - Vector2(0, m.tam * 0.7), "GUARDA ABERTA!" if sozinho else "SWITCH AGORA!", Color("ffe27a"), 20, 1.2)
	mundo.efeitos.anel(m.position, 90.0, Color("ffe27a"))
	mundo.efeitos.tremer(8.0)


## Multiplicador de dano enquanto a guarda está aberta
func _bonus_abertura(m: Monstro, g: Dictionary, autor: int) -> float:
	if m.abertura <= 0.0:
		return 1.0
	if g.get("skill", "") == "":
		return DANO_ABERTO
	# todos os golpes de uma mesma Sword Skill usam o mesmo bônus
	var uso := "%d:%d" % [autor, g.uso]
	if m.usos.has(uso):
		return m.usos[uso]
	if autor == m.abridor or m.cadeia >= MAX_CADEIA:
		m.usos[uso] = DANO_ABERTO
		return DANO_ABERTO
	var mult := DANO_SWITCH + DANO_POR_CADEIA * m.cadeia
	var saiu := m.abridor
	m.usos[uso] = mult
	m.cadeia += 1
	m.abridor = autor
	m.abertura = maxf(m.abertura, TEMPO_ABERTURA_CHEFE)
	_switch.rpc(_n(), m.position - Vector2(0, m.tam * 0.6), saiu, autor, m.cadeia)
	return mult


@rpc("authority", "call_local", "reliable")
func _switch(n: int, pos: Vector2, saiu: int, entrou: int, cadeia: int) -> void:
	if n != _n():
		return
	mundo.efeitos.numero(pos - Vector2(0, 24), "SWITCH!" if cadeia == 1 else "SWITCH x%d!" % cadeia, Color("7fe3ff"), 32, 1.3)
	mundo.efeitos.anel(pos, 150.0, Color("7fe3ff"))
	mundo.efeitos.tremer(12.0)
	Som.tocar("switch")
	if mundo.eu.peer in [saiu, entrou]:
		mundo.eu.fez_switch(mundo.eu.peer == saiu)


# ---------- Golpes dos jogadores ----------
## g: forma, pos, ang, dano e os efeitos do golpe (montado em jogador.gd)
func golpear(g: Dictionary) -> void:
	g.n = _n()
	_golpe.rpc_id(1, g)


@rpc("any_peer", "call_local", "reliable")
func _golpe(g: Dictionary) -> void:
	if not _host() or g.n != _n():
		return
	var autor := multiplayer.get_remote_sender_id()
	match g.forma:
		"arco", "circulo":
			_ferir(_dentro(g), g, autor)
		"raios":
			var perto := monstros.values().filter(func(m): return m.hp > 0.0 and m.position.distance_to(g.pos) < 480.0)
			perto.sort_custom(func(a, b): return a.position.distance_squared_to(g.pos) < b.position.distance_squared_to(g.pos))
			_ferir(perto.slice(0, g.num), g, autor, "lightning")
		"tiro":
			var lista := []
			for a in g.angs:
				_proximo_id += 1
				lista.append([_proximo_id, a])
			_criar_tiros.rpc(_n(), autor, g.pos, lista, 520.0, 0.8, 0.0, g.cor)
			for t in lista:
				tiros[t[0]].golpe = g
		"zona":
			_proximo_id += 1
			_criar_zona.rpc(_n(), g.pos, g.raio, g.espera, 0.0, autor, _proximo_id)
			zonas.back().golpe = g
		"invocar":
			_invocar(g, autor)


func _dentro(g: Dictionary) -> Array:
	return monstros.values().filter(func(m):
		if m.hp <= 0.0:
			return false
		var v: Vector2 = m.position - g.pos
		if g.forma != "arco":
			return v.length() < g.raio + m.r
		return v.length() < g.alc + m.r and absf(angle_difference(g.ang, v.angle())) <= g.arco and mundo.mapa.visao(g.pos, m.position))


func _ferir(alvos: Array, g: Dictionary, autor: int, efeito := "hit") -> void:
	var lista := []
	var mortos := []
	for m: Monstro in alvos:
		var dano: float = g.dano * _bonus_abertura(m, g, autor)
		var critico: bool = randf() < g.get("crit", 0.0)
		if critico:
			dano *= 2.0
		m.hp -= dano
		m.acordado = true
		lista.append([m.id, dano, critico, m.hp])
		if g.has("elem"):
			_aplicar_elemento(m, g, autor)
		if g.get("empurra", 0.0) > 0.0:
			var ang: float = (m.position - g.pos).angle() if g.forma != "arco" else g.ang
			m.position = mundo.mapa.empurrar(m.position, ang, g.empurra * (0.2 if m.tipo > 1 else 1.0), m.r)
		if m.abertura <= 0.0 and m.guarda <= 0.0 and g.get("quebra", 0.0) > 0.0:
			m.quebra += g.quebra
			if m.quebra >= m.quebra_max:
				_abrir(m, autor)
		if m.hp <= 0.0:
			mortos.append(m)
		if g.get("area", 0.0) > 0.0:
			for outro: Monstro in monstros.values():
				if outro != m and outro.hp > 0.0 and not outro in alvos and outro.position.distance_to(m.position) < g.area + outro.r:
					outro.hp -= g.dano * 0.4
					lista.append([outro.id, g.dano * 0.4, false, outro.hp])
					if outro.hp <= 0.0:
						mortos.append(outro)
	if lista.is_empty():
		return
	_acertos.rpc(_n(), autor, lista, efeito, g.get("marca", ""))
	for m in mortos:
		_matar(m, autor)


func _aplicar_elemento(m: Monstro, g: Dictionary, autor: int) -> void:
	var fraco := 0.35 if m.tipo == Monstros.GUARDIAO else 1.0 # o guardião resiste a controle
	match int(g.elem):
		0:
			m.queima = 1.0
			m.queima_dano = g.queima
			m.queima_autor = autor
		1: m.lento = maxf(m.lento, 2.0)
		2: m.atordoado = maxf(m.atordoado, 0.3 if m.tipo > 1 else 0.8)
		3: m.position = mundo.mapa.empurrar(m.position, (m.position - g.pos).angle(), 12.0 if m.tipo > 1 else 40.0, m.r)
	m.preso = maxf(m.preso, g.get("prende", 0.0) * fraco)
	m.lento = maxf(m.lento, g.get("lento", 0.0))


## Mostra os números e devolve ao autor o que o golpe rendeu
@rpc("authority", "call_local", "reliable")
func _acertos(n: int, autor: int, lista: Array, efeito: String, marca: String) -> void:
	if n != _n():
		return
	for a in lista:
		var m: Monstro = monstros.get(a[0])
		if m == null:
			continue
		m.hp = a[3]
		m.clarao = 0.12
		var pos := m.position - Vector2(0, m.tam * 0.45)
		mundo.efeitos.numero(pos, str(roundi(a[1])), Color("ffd23d") if a[2] else Color("ff9a3d") if efeito == "queima" else Color.WHITE, 25 if a[2] else 17)
		if efeito == "lightning":
			mundo.efeitos.animar("lightning", m.position + Vector2(0, m.r), 110.0, 0.35)
		elif efeito == "hit":
			mundo.efeitos.animar("hit", m.position - Vector2(0, m.tam * 0.2), 46.0 + m.r, 0.22)
	if efeito != "queima":
		Som.tocar("raio" if efeito == "lightning" else "acerto")
	if autor == mundo.eu.peer and marca != "":
		mundo.eu.acertou(marca, lista.size())


# ---------- Morte e prêmios ----------
func _matar(m: Monstro, autor: int) -> void:
	if m.morto >= 0.0:
		return
	_morreu.rpc(_n(), m.id, m.position, autor)
	if m.tipo == Monstros.CHEFE:
		_chefe_caiu(m)
	elif m.tipo == Monstros.GUARDIAO:
		_guardiao_caiu(m)


@rpc("authority", "call_local", "reliable")
func _morreu(n: int, id: int, pos: Vector2, autor: int) -> void:
	var m: Monstro = monstros.get(id)
	if n != _n() or m == null:
		return
	monstros.erase(id)
	m.position = pos
	m.morrer()
	Som.tocar("morte")
	mundo.eu.premio(m, autor == mundo.eu.peer)


func _limpar_ataques() -> void:
	_apagar_ataques.rpc(_n())


@rpc("authority", "call_local", "reliable")
func _apagar_ataques(n: int) -> void:
	if n == _n():
		tiros.clear()
		zonas.clear()


func _chefe_caiu(m: Monstro) -> void:
	_limpar_ataques()
	var lab: int = mundo.info.lab
	_bencao.rpc()
	if lab == mundo.lab_guardiao:
		_lugar_guardiao = m.position
		_guardiao_t = 5.0
		mundo.avisar_todos("O chão treme... o guardião do andar está vindo!")
		return
	mundo.limpos[lab] = true
	var pista := mundo.revelar_pista()
	mundo.abrir_saida.rpc(m.position, "salao", "Voltar ao salão")
	mundo.avisar_todos("Pista: o guardião não está em %s" % pista if pista != "" else "Este labirinto está limpo")


func _guardiao_caiu(m: Monstro) -> void:
	_limpar_ataques()
	for outro in monstros.values():
		if outro.hp > 0.0 and outro.acordado:
			outro.hp = 0.0
			_morreu.rpc(_n(), outro.id, outro.position, 0)
	mundo.lab_guardiao = -1
	mundo.limpos[mundo.info.lab] = true
	_andar_liberado.rpc(mundo.info.andar + 1)
	_bencao.rpc()
	if mundo.info.andar < Monstros.TOTAL_ANDARES:
		mundo.andar_alvo = mundo.info.andar + 1
		mundo.abrir_saida.rpc(m.position, "subir", "Subir ao andar %d" % (mundo.info.andar + 1))
		mundo.avisar_todos("Guardião derrotado! O portão do andar está aberto para todos")
	else:
		mundo.abrir_saida.rpc(m.position, "vila", "Voltar à vila")
		mundo.avisar_todos("O Senhor da Torre caiu! Vocês conquistaram os cinco primeiros andares")


@rpc("authority", "call_local", "reliable")
func _bencao() -> void:
	var opcoes := range(Bencaos.LISTA.size())
	opcoes.shuffle()
	mundo.escolher_bencao.emit(opcoes.slice(0, 3))


@rpc("authority", "call_local", "reliable")
func _andar_liberado(numero: int) -> void:
	Progresso.dados.andar = maxi(Progresso.dados.andar, numero)
	Progresso.salvar()


# ---------- Projéteis ----------
func _tiros_do_monstro(m: Monstro, angulos: Array, parte: float, vel := 210.0) -> void:
	var lista := []
	for a in angulos:
		_proximo_id += 1
		lista.append([_proximo_id, a])
	_criar_tiros.rpc(_n(), 0, m.position, lista, vel, 3.0, m.dano * parte, m.cor_tiro)


@rpc("authority", "call_local", "reliable")
func _criar_tiros(n: int, autor: int, pos: Vector2, lista: Array, vel: float, vida: float, dano: float, cor: Color) -> void:
	if n != _n():
		return
	for t in lista:
		tiros[t[0]] = {"pos": pos, "vel": Vector2.from_angle(t[1]) * vel, "vida": vida, "dano": dano, "cor": cor, "autor": autor}


func _mover_tiros(dt: float) -> void:
	for id in tiros.keys():
		var t = tiros.get(id)
		if t == null:
			continue
		t.pos += t.vel * dt
		t.vida -= dt
		if t.vida <= 0.0 or mundo.mapa.parede(t.pos):
			mundo.efeitos.faiscas(t.pos, t.cor, 3, 80.0)
			tiros.erase(id)
		elif t.autor == 0:
			if not mundo.eu.caido and t.pos.distance_to(mundo.eu.position) < Jogador.RAIO + 5.0:
				mundo.eu.receber_golpe(t.dano, Jogador.TIRO)
				_tirar_tiro.rpc(id)
		elif _host():
			for m: Monstro in monstros.values():
				if m.hp > 0.0 and m.position.distance_to(t.pos) < m.r + 9.0:
					_tirar_tiro.rpc(id)
					t.golpe.pos = t.pos - t.vel * 0.04
					_ferir([m], t.golpe, t.autor)
					break


@rpc("any_peer", "call_local", "reliable")
func _tirar_tiro(id: int) -> void:
	tiros.erase(id)


# ---------- Ataques em área ----------
@rpc("authority", "call_local", "reliable")
func _criar_zona(n: int, pos: Vector2, raio: float, espera: float, dano: float, autor: int, id: int) -> void:
	if n == _n():
		zonas.append({"id": id, "pos": pos, "raio": raio, "espera": espera, "t": espera, "dano": dano, "autor": autor})


func _cair_zonas(dt: float) -> void:
	for z in zonas:
		z.t -= dt
	var prontas := zonas.filter(func(z): return z.t <= 0.0)
	zonas = zonas.filter(func(z): return z.t > 0.0)
	for z in prontas:
		mundo.efeitos.animar("fire", z.pos, z.raio * 2.4, 0.4)
		mundo.efeitos.tremer(5.0)
		Som.tocar("explosao")
		if z.autor == 0:
			if mundo.eu.position.distance_to(z.pos) < z.raio:
				mundo.eu.receber_golpe(z.dano)
		elif _host():
			_ferir(_dentro(z.golpe), z.golpe, z.autor)


# ---------- Criaturas invocadas ----------
func _invocar(g: Dictionary, autor: int) -> void:
	for i in g.num:
		var minhas := criaturas.keys().filter(func(id): return criaturas[id].dono == autor)
		if minhas.size() >= MAX_CRIATURAS:
			criaturas.erase(minhas[0]) # a mais antiga sai
		_proximo_id += 1
		criaturas[_proximo_id] = {
			"pos": mundo.mapa.empurrar(g.pos, randf() * TAU, 36.0, 14.0), "vida": 20.0, "max": 20.0,
			"demonio": true, "dono": autor, "cd": 0.0, "golpe": g,
		}


func _mover_criaturas(dt: float) -> void:
	for id in criaturas.keys():
		var c: Dictionary = criaturas[id]
		c.vida -= dt
		c.cd -= dt
		var dono: Jogador = mundo.jogadores.get(c.dono)
		if c.vida <= 0.0 or dono == null:
			criaturas.erase(id)
			continue
		var alvo: Monstro = null
		for m: Monstro in monstros.values():
			var d := m.position.distance_to(c.pos)
			if m.hp > 0.0 and d < 280.0 and (alvo == null or d < alvo.position.distance_to(c.pos)) and mundo.mapa.visao(c.pos, m.position):
				alvo = m
		if alvo:
			if c.pos.distance_to(alvo.position) > alvo.r + 26.0:
				c.pos = mundo.mapa.mover(c.pos, (alvo.position - c.pos).normalized() * 190.0 * dt, 14.0)
			elif c.cd <= 0.0:
				c.cd = 0.6
				var g: Dictionary = c.golpe.duplicate()
				g.pos = c.pos
				g.forma = "circulo"
				_ferir([alvo], g, c.dono)
		elif c.pos.distance_to(dono.position) > 400.0:
			c.pos = dono.position # ficou para trás
		elif c.pos.distance_to(dono.position) > 45.0:
			c.pos = mundo.mapa.mover(c.pos, (mundo.mapa.rumo(c.pos, dono.position, _campos.get(c.dono, PackedInt32Array())) - c.pos).normalized() * 260.0 * dt, 14.0)


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for id in criaturas:
		var c: Dictionary = criaturas[id]
		var tam := 112.0 if c.demonio else 88.0
		Arte.sombra(self, c.pos + Vector2(0, 14), 18)
		draw_texture_rect_region(Arte.img("personagens/invocador"),
			Rect2(c.pos + Vector2(-tam / 2, 18 - tam + sin(t * 6.0 + id) * 2.0), Vector2(tam, tam)), Rect2(176 if c.demonio else 0, 7 * 176, 176, 176))
		Arte.barra(self, c.pos + Vector2(-20, -66), Vector2(40, 4), c.vida / c.max, Color("c59bff"))
	for s in tiros.values():
		draw_circle(s.pos, 11.0, Color(s.cor, 0.3))
		draw_circle(s.pos, 7.0, s.cor)
		draw_circle(s.pos, 3.5, Color(1, 1, 1, 0.9))
