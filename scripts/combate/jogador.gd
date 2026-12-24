class_name Jogador
extends Node2D
## Um mago. O do próprio PC lê os controles; os dos amigos seguem o que chega pela rede.

const RAIO := 15.0
const QUADRO := 176.0
const TIRO := -2 # origem do golpe: projétil (pode ser aparado, mas não abre a guarda)
const TAMANHO_ESTADO := 12

const ESTAMINA := 100.0
const CUSTO_ESQUIVA := 35.0
const CUSTO_APARO := 15.0
const RECARGA_ESTAMINA := 22.0
const TEMPO_REVIVER := 3.0
const CURA_POCAO := 0.4

const COMBO := [
	{"dano": 1.0, "arco": 0.0, "alc": 0.0, "empurra": 10.0, "avanco": 8.0},
	{"dano": 1.0, "arco": 0.0, "alc": 0.0, "empurra": 10.0, "avanco": 8.0},
	{"dano": 1.45, "arco": 1.0, "alc": 14.0, "empurra": 36.0, "avanco": 18.0},
]

# marcas do estado enviado pela rede
const M_CAIDO := 1
const M_APARANDO := 2
const M_PRONTA := 4
const M_PAUSA := 8
const M_INVULN := 16
const M_CARREGANDO := 32

var mundo: Mundo
var peer := 1
var meu := false
var ficha := {}
var robo = null # usado pelos testes no lugar do teclado

var angulo := PI / 2
var hp := 100.0
var max_hp := 100.0
var mana := 50.0
var estamina := ESTAMINA
var caido := false
var reviver := 0.0
var pose := Vector3i.ZERO # linha, coluna e espelhado
var marcas := 0
var carga := 0.0 # 0 a 1 enquanto está na postura

var build := {}
var bloqueio_mouse := false
var ferido_na_luta := false
var skill_atual := -1 # vaga da skill na postura
var tempo_carga := 0.0
var pausa := 0.0
var pausa_total := 1.0
var recargas := [0.0, 0.0]
var recarga_especial := 0.0
var _execucao := {} # skill sendo executada
var _uso := 0
var _t := {"golpe": 0.0, "magia": 0.0, "esquiva": 0.0, "rapido": 0.0, "invuln": 0.0, "aparo": 0.0, "aparando": 0.0, "dor": 0.0, "agir": 0.0, "aura": 0.0, "pocao": 0.0}
var _combo := 0
var _ultimo_golpe := -9.0
var _tipo_pose := 1
var _esquivou := false
var _mov := Vector2.ZERO
var _alvo_pos := Vector2.ZERO
var _envio := 0.0
var _luz := PointLight2D.new()


func _ready() -> void:
	_luz.texture = Arte.img("efeitos/glow")
	_luz.texture_scale = 7.0
	_luz.color = Color(1.0, 0.9, 0.78)
	add_child(_luz)
	if meu:
		recalcular()
		hp = max_hp


# ---------- Build e salas ----------
func recalcular() -> void:
	var antes := max_hp
	build = Progresso.build()
	max_hp = build.max_hp
	if mundo.na_vila():
		hp = max_hp
	elif not caido:
		hp = clampf(hp + maxf(0.0, max_hp - antes), 1.0, max_hp)


func nova_sala(pos: Vector2) -> void:
	position = pos
	_alvo_pos = pos
	_execucao = {}
	skill_atual = -1
	pausa = 0.0
	carga = 0.0
	reviver = 0.0
	marcas = 0
	_luz.enabled = mundo.tema.get("luz", 1.0) < 0.95
	if meu:
		var tinha_caido := caido
		caido = false
		recalcular()
		if tinha_caido and not mundo.na_vila():
			hp = max_hp * 0.4
		_t.invuln = 1.0
		estamina = ESTAMINA
	else:
		caido = false


# ---------- Comandos ----------
func _comandos() -> Dictionary:
	if robo:
		return robo.comandos(self)
	if mundo.bloqueado:
		return {}
	var mouse_livre := get_viewport().gui_get_hovered_control() == null
	return {
		"mover": Input.get_vector("esquerda", "direita", "cima", "baixo"),
		"mira": get_global_mouse_position(),
		"atacar": Input.is_action_pressed("atacar") and mouse_livre,
		"magia": Input.is_action_pressed("magia") and mouse_livre,
		"skills": [Input.is_action_pressed("skill1"), Input.is_action_pressed("skill2")],
		"aparar": Input.is_action_just_pressed("aparar"),
		"esquivar": Input.is_action_just_pressed("esquivar"),
		"especial": Input.is_action_just_pressed("especial"),
		"pocao": Input.is_action_just_pressed("pocao"),
		"interagir": Input.is_action_just_pressed("interagir"),
	}


func _process(dt: float) -> void:
	if mundo.mapa == null:
		return
	if meu:
		_atualizar(dt)
		_envio -= dt
		if _envio <= 0.0:
			_envio = 0.05
			mundo.mandar_estado(PackedFloat32Array([position.x, position.y, angulo, hp, max_hp, mana, pose.x, pose.y, pose.z, marcas, carga, reviver]))
	else:
		position = _alvo_pos if position.distance_to(_alvo_pos) > 200.0 else position.lerp(_alvo_pos, 1.0 - exp(-16.0 * dt))
	queue_redraw()


func receber_estado(f: PackedFloat32Array) -> void:
	_alvo_pos = Vector2(f[0], f[1])
	angulo = f[2]
	hp = f[3]
	max_hp = maxf(1.0, f[4])
	mana = f[5]
	pose = Vector3i(int(f[6]), int(f[7]), int(f[8]))
	marcas = int(f[9])
	carga = f[10]
	reviver = f[11]
	caido = marcas & M_CAIDO != 0


func _atualizar(dt: float) -> void:
	for k in _t:
		_t[k] = maxf(0.0, _t[k] - dt)
	for i in 2:
		recargas[i] = maxf(0.0, recargas[i] - dt)
	recarga_especial = maxf(0.0, recarga_especial - dt)
	estamina = minf(ESTAMINA, estamina + RECARGA_ESTAMINA * dt)
	if caido:
		_esperar_ajuda(dt)
		_atualizar_marcas()
		return

	var c := _comandos()
	_mov = c.get("mover", Vector2.ZERO)
	var mira: Vector2 = c.get("mira", position + Vector2.from_angle(angulo) * 50.0)
	var na_vila := mundo.na_vila()

	if not _execucao.is_empty():
		_mov = Vector2.ZERO
		_executar(dt)
	elif pausa > 0.0:
		_mov = Vector2.ZERO # a pausa depois da Sword Skill: só um Switch tira você daqui
		pausa -= dt
	else:
		if mira.distance_to(position) > 4.0:
			angulo = (mira - position).angle()
		_mover(dt)
		if na_vila:
			if c.get("interagir", false):
				var ponto := mundo.ponto_perto()
				if not ponto.is_empty():
					mundo.interagiu.emit(ponto.abre)
			if c.get("esquivar", false):
				_esquivar()
		else:
			_agir(c, dt)
	var parado: bool = _mov == Vector2.ZERO and _t.agir <= 0.0 and skill_atual < 0
	mana = minf(100.0, mana + build.mana * (3.0 if parado else 1.0) * dt)
	_aura()
	_escolher_pose()
	_atualizar_marcas()


func _mover(dt: float) -> void:
	var dir := _mov
	if _t.rapido > 0.0 and dir == Vector2.ZERO:
		dir = Vector2.from_angle(angulo)
	var vel: float = build.vel * (3.5 if _t.rapido > 0.0 else 0.45 if skill_atual >= 0 else 1.0)
	position = mundo.mapa.mover(position, dir.limit_length(1.0) * vel * dt, RAIO)


func _agir(c: Dictionary, dt: float) -> void:
	var teclas: Array = c.get("skills", [false, false])
	if skill_atual >= 0:
		_segurar_postura(dt, teclas[skill_atual])
	if c.get("esquivar", false):
		_esquivar()
	if c.get("aparar", false):
		_aparar()
	if c.get("pocao", false):
		_beber()
	if skill_atual >= 0:
		return
	for i in 2:
		if teclas[i] and _comecar_postura(i):
			return
	if c.get("especial", false):
		_especial()
	elif c.get("atacar", false) and _t.golpe <= 0.0:
		_golpe_comum()
	elif c.get("magia", false) and _t.magia <= 0.0:
		_magia()


# ---------- Montagem dos golpes ----------
func _golpe(forma: String, mult: float, magico: bool, marca: String) -> Dictionary:
	var base: float = build.dano * (build.magico if magico else build.fisico * Progresso.classe().fisico)
	var g := {
		"forma": forma, "pos": position, "ang": angulo, "dano": base * mult, "crit": build.crit,
		"marca": marca, "quebra": 0.0, "empurra": 0.0,
	}
	if magico or marca == "skill":
		g.elem = Progresso.dados.elemento
		g.queima = build.dano * build.magico * 0.5
		g.prende = Progresso.bonus_elemento("prende", 0.0)
		g.lento = Progresso.bonus_elemento("lento", 0.0)
	if magico:
		g.area = Progresso.bonus_elemento("area", 0.0)
	return g


func _cor() -> Color:
	return Elementos.LISTA[Progresso.dados.elemento].cor


func _golpe_comum() -> void:
	var tipo: Dictionary = Armas.TIPOS[Progresso.arma().tipo]
	_combo = (_combo + 1) % 3 if mundo.relogio - _ultimo_golpe < build.cd_golpe + 0.45 and mundo.relogio > _ultimo_golpe else 0
	_ultimo_golpe = mundo.relogio
	var passo: Dictionary = COMBO[_combo]
	_t.golpe = build.cd_golpe * (1.6 if _combo == 2 else 0.8)
	_t.agir = 0.18
	_tipo_pose = 1
	position = mundo.mapa.empurrar(position, angulo, passo.avanco, RAIO)
	var g := _golpe("arco", 0.85 * tipo.dano * passo.dano, false, "golpe")
	g.alc = tipo.alcance + passo.alc
	g.arco = tipo.arco + passo.arco
	g.empurra = passo.empurra
	g.quebra = 5.0 * build.quebra * (2.0 if _combo == 2 else 1.0)
	mundo.combate.golpear(g)
	_corte(150.0 if _combo == 2 else 104.0, Color.WHITE)
	Som.tocar("golpe")


func _corte(largura: float, cor: Color) -> void:
	mundo.mostrar.rpc("slash", position + Vector2.from_angle(angulo) * 26.0 - Vector2(0, 8), largura, 0.16, angulo + PI, cor)


func _pagar_mana(custo: float) -> bool:
	if mana < custo:
		mundo.avisar("Mana insuficiente")
		return false
	mana -= custo
	return true


func _magia() -> void:
	_t.magia = 0.45 * build.recarga
	if not _pagar_mana(Progresso.classe().custo_magia):
		_t.magia = 1.0
		return
	_t.agir = 0.3
	_tipo_pose = 2
	Som.tocar("magia")
	match int(Progresso.dados.classe):
		0:
			var g := _golpe("arco", 1.8, true, "magia")
			g.alc = 190.0
			g.arco = 1.0
			g.quebra = 10.0 * build.quebra
			mundo.combate.golpear(g)
			mundo.mostrar.rpc("slash", position + Vector2.from_angle(angulo) * 80.0, 250.0, 0.22, angulo + PI, _cor())
		1:
			_atirar(_golpe("tiro", 0.9, true, "magia"), 5, 0.14, 5.0)
		2:
			_invocar(1)


func _atirar(g: Dictionary, n: int, leque: float, quebra: float) -> void:
	g.angs = range(n).map(func(i): return angulo + (i - (n - 1) / 2.0) * leque)
	g.cor = _cor()
	g.quebra = quebra * build.quebra
	mundo.combate.golpear(g)


func _invocar(n: int) -> void:
	var g := _golpe("invocar", 1.7, true, "criatura")
	g.num = n
	g.raio = 40.0
	g.quebra = 6.0
	mundo.combate.golpear(g)
	mundo.mostrar_anel.rpc(position, 60.0, Color("b48cff"))


func _especial() -> void:
	if recarga_especial > 0.0:
		mundo.avisar("Especial pronto em %ds" % ceili(recarga_especial))
		return
	if not _pagar_mana(Classes.CUSTO_ESPECIAL):
		return
	recarga_especial = Classes.RECARGA_ESPECIAL * build.recarga
	_t.agir = 0.3
	_t.invuln = maxf(_t.invuln, 0.6)
	_tipo_pose = 2
	mundo.efeitos.tremer(16.0)
	mundo.gritar.rpc(Progresso.classe().especial, _cor())
	match int(Progresso.dados.classe):
		0:
			var g := _golpe("circulo", 5.0, true, "magia")
			g.raio = 230.0
			g.empurra = 60.0
			g.quebra = 40.0 * build.quebra
			mundo.combate.golpear(g)
			for i in 9:
				var r := 0.0 if i == 8 else 130.0
				mundo.mostrar.rpc("fire", position + Vector2.from_angle(i * TAU / 8.0) * r, 170.0, 0.45, 0.0, Color.WHITE)
			mundo.mostrar_anel.rpc(position, 230.0, _cor())
			Som.tocar("explosao")
		1:
			var g := _golpe("raios", 5.0, true, "magia")
			g.num = 8
			g.quebra = 40.0 * build.quebra
			mundo.combate.golpear(g)
		2:
			_invocar(3)
			curar(max_hp * 0.3)


## Arcanista de fogo: chamas em volta ferem quem se aproxima
func _aura() -> void:
	var raio: float = Progresso.bonus_elemento("aura", 0.0)
	if raio <= 0.0 or _t.aura > 0.0 or mundo.na_vila():
		return
	_t.aura = 0.5
	var g := {"forma": "circulo", "pos": position, "ang": 0.0, "raio": raio, "dano": build.dano * build.magico * 0.3, "marca": ""}
	if mundo.combate.monstros.values().any(func(m): return m.position.distance_to(position) < raio + m.r):
		mundo.combate.golpear(g)


# ---------- Sword Skills ----------
func _comecar_postura(vaga: int) -> bool:
	var skills := Progresso.skills()
	if vaga >= skills.size() or recargas[vaga] > 0.0:
		return false
	if mana < SwordSkills.LISTA[skills[vaga]].mana:
		return false
	skill_atual = vaga
	tempo_carga = 0.0
	return true


func _segurar_postura(dt: float, segurando: bool) -> void:
	var skills := Progresso.skills()
	if skill_atual >= skills.size():
		_cancelar_postura()
		return
	var s: Dictionary = SwordSkills.LISTA[skills[skill_atual]]
	if segurando:
		var antes := tempo_carga
		tempo_carga += dt
		if antes < s.postura and tempo_carga >= s.postura:
			Som.tocar("postura")
		carga = clampf(tempo_carga / s.postura, 0.0, 1.0)
		return
	if tempo_carga < s.postura or not _pagar_mana(s.mana):
		_cancelar_postura() # soltou cedo: a postura se desfaz sem gastar nada
		return
	var perfeita: bool = tempo_carga - s.postura <= SwordSkills.JANELA_PERFEITA
	recargas[skill_atual] = s.cd * build.recarga
	_uso += 1
	_execucao = {"id": skills[skill_atual], "t": 0.0, "passo": 0, "mult": SwordSkills.BONUS_PERFEITO if perfeita else 1.0}
	if perfeita:
		Progresso.contar("perfeitas")
	mundo.gritar.rpc(s.nome + (" ★" if perfeita else ""), Color("7fe3ff") if perfeita else Color("d8ecff"))
	_cancelar_postura()


func _cancelar_postura() -> void:
	skill_atual = -1
	tempo_carga = 0.0
	carga = 0.0


func _executar(dt: float) -> void:
	var s: Dictionary = SwordSkills.LISTA[_execucao.id]
	while _execucao.passo < s.passos.size() and _execucao.t >= s.passos[_execucao.passo].t:
		_dar_passo(s, s.passos[_execucao.passo])
		_execucao.passo += 1
	_execucao.t += dt
	if _execucao.passo >= s.passos.size():
		_execucao = {}
		pausa = s.pausa
		pausa_total = s.pausa


func _dar_passo(s: Dictionary, p: Dictionary) -> void:
	_t.agir = 0.18
	_tipo_pose = 2 if s.tipo == "magico" else 1
	_combo = (_combo + 1) % 3
	if p.get("avanco", 0.0) > 0.0:
		position = _avancar(p.avanco)
	var g := _golpe(p.forma, p.dano * _execucao.mult, s.tipo == "magico", "skill")
	g.skill = _execucao.id
	g.uso = _uso
	g.quebra = s.quebra * build.quebra
	g.empurra = p.get("empurra", 0.0)
	g.prende = g.prende + s.get("prende", 0.0)
	var frente := Vector2.from_angle(angulo)
	match p.forma:
		"arco":
			if p.dano <= 0.0:
				return
			g.alc = p.alc
			g.arco = p.arco
			mundo.combate.golpear(g)
			_corte(p.alc * 2.1, _cor().lightened(0.3))
			Som.tocar("golpe")
		"circulo":
			g.pos = position + frente * p.dist
			g.raio = p.raio
			mundo.combate.golpear(g)
			mundo.mostrar_anel.rpc(g.pos, p.raio, _cor())
			mundo.mostrar.rpc("fire", g.pos, p.raio * 1.8, 0.4, 0.0, Color.WHITE)
			mundo.efeitos.tremer(8.0)
			Som.tocar("explosao")
		"tiro":
			_atirar(g, p.n, p.leque, s.quebra)
			Som.tocar("magia")
		"zona":
			g.pos = position + frente * p.dist
			g.raio = p.raio
			g.espera = p.espera
			mundo.combate.golpear(g)
			Som.tocar("magia")
		"invocar":
			_invocar(p.n)
		"cura":
			curar(max_hp * p.parte)


## Avança até encostar no primeiro monstro do caminho, sem atravessar
func _avancar(distancia: float) -> Vector2:
	var p := position
	for i in int(distancia / 8.0):
		p = mundo.mapa.empurrar(p, angulo, 8.0, RAIO)
		for m: Monstro in mundo.combate.monstros.values():
			if m.hp > 0.0 and m.position.distance_to(p) < m.r + RAIO + 6.0:
				return p
	return p


func acertou(marca: String, quantos: int) -> void:
	if marca == "golpe":
		mana = minf(100.0, mana + 9.0)
		var cura: float = Progresso.bonus_elemento("cura_golpe", 0)
		if cura > 0.0:
			curar(cura, false)
	var pontos: int = {"golpe": 1, "skill": 3, "magia": 1}.get(marca, 0)
	if pontos > 0:
		for id in Progresso.treinar(Progresso.arma().tipo, pontos * mini(quantos, 3)):
			mundo.avisar("Nova Sword Skill: %s (tecla C para equipar)" % SwordSkills.LISTA[id].nome)
			Som.tocar("nivel")


func fez_switch(saiu: bool) -> void:
	Progresso.contar("switches")
	mana = minf(100.0, mana + 20.0)
	for i in 2:
		recargas[i] *= 0.75
	if saiu: # quem abriu a guarda fica livre para sair de perto
		pausa = 0.0
		_t.invuln = maxf(_t.invuln, 0.5)


# ---------- Defesa ----------
func _esquivar() -> void:
	if _t.esquiva > 0.0:
		return
	if not mundo.na_vila():
		if estamina < CUSTO_ESQUIVA:
			mundo.avisar("Sem estamina")
			return
		estamina -= CUSTO_ESQUIVA
	_cancelar_postura()
	_t.esquiva = 0.3
	_t.rapido = 0.15
	_t.invuln = maxf(_t.invuln, 0.3)
	_esquivou = false
	Som.tocar("dash")


func _aparar() -> void:
	if _t.aparo > 0.0 or estamina < CUSTO_APARO:
		return
	estamina -= CUSTO_APARO
	_cancelar_postura()
	_t.aparo = 0.7
	_t.aparando = build.aparo
	Som.tocar("golpe")


func _beber() -> void:
	if _t.pocao > 0.0 or hp >= max_hp:
		return
	if Progresso.dados.pocoes <= 0:
		mundo.avisar("Sem poções: compre no Alquimista")
		return
	_t.pocao = 1.0
	Progresso.dados.pocoes -= 1
	Progresso.salvar()
	curar(max_hp * CURA_POCAO)


func curar(quanto: float, mostrar := true) -> void:
	var cura := minf(max_hp - hp, quanto)
	if cura <= 0.0 or caido:
		return
	hp += cura
	if mostrar:
		mundo.efeitos.numero(position - Vector2(0, 60), "+%d" % roundi(cura), Color("8dff7a"), 18)
		mundo.efeitos.faiscas(position, Color("8dff7a"), 10, 70.0)
		Som.tocar("cura")


## origem: id do monstro, TIRO ou -1 (armadilhas e explosões, que não podem ser aparadas)
func receber_golpe(base: float, origem := -1) -> void:
	if caido or mundo.na_vila():
		return
	if _t.aparando > 0.0 and origem != -1:
		_t.invuln = maxf(_t.invuln, 0.45)
		_t.aparo = 0.0
		mundo.mostrar.rpc("hit", position + Vector2.from_angle(angulo) * 24.0, 90.0, 0.2, 0.0, Color("ffe27a"))
		Som.tocar("aparo")
		if origem == TIRO:
			mana = minf(100.0, mana + 4.0)
			return
		mana = minf(100.0, mana + 15.0)
		Progresso.contar("aparos")
		mundo.combate.pedir_abertura(origem)
		return
	if _t.rapido > 0.0 and not _esquivou:
		_esquivou = true
		mana = minf(100.0, mana + 15.0)
		Progresso.contar("esquivas")
		mundo.efeitos.numero(position - Vector2(0, 60), "Esquiva perfeita!", Color("bfe6ff"), 16)
	if _t.invuln > 0.0:
		return
	var dano: float = base * build.recebe
	hp = maxf(0.0, hp - dano)
	ferido_na_luta = true
	_t.invuln = 0.5
	_t.dor = 0.2
	_cancelar_postura() # levar dano quebra a postura
	mundo.efeitos.tremer(8.0)
	mundo.efeitos.numero(position - Vector2(0, 56), "-%d" % roundi(dano), Color("ff6b6b"), 20)
	mundo.efeitos.faiscas(position, Color("ff5d6c"), 10, 160.0)
	Som.tocar("ferido")
	if hp <= 0.0:
		_cair()


func _cair() -> void:
	caido = true
	reviver = 0.0
	_execucao = {}
	pausa = 0.0
	var perdido := ceili(Progresso.dados.ouro * 0.15)
	Progresso.dados.ouro -= perdido
	Progresso.contar("quedas")
	Progresso.salvar()
	Som.tocar("derrota")
	mundo.gritar.rpc("Preciso de ajuda!", Color("ff8a8a"))
	mundo.avisar("Você caiu e perdeu %d de ouro." % perdido + (" Um amigo pode te levantar" if mundo.jogadores.size() > 1 else ""))


func _esperar_ajuda(dt: float) -> void:
	var ajuda := mundo.vivos().any(func(j): return j.position.distance_to(position) < 70.0)
	reviver = clampf(reviver + (dt / TEMPO_REVIVER if ajuda else -dt / 4.0), 0.0, 1.0)
	if reviver >= 1.0:
		caido = false
		reviver = 0.0
		hp = max_hp * 0.4
		_t.invuln = 1.5
		mundo.gritar.rpc("De volta!", Color("8dff7a"))
		Som.tocar("cura")


# ---------- Prêmios ----------
func premio(m: Monstro, fui_eu: bool) -> void:
	var base: Dictionary = Monstros.TIPOS[m.tipo]
	var mult: float = 1.0 + (mundo.info.andar - 1) * 0.25
	Progresso.dados.ouro += roundi(base.ouro * mult)
	mana = minf(100.0, mana + 10.0)
	Progresso.contar("mortes")
	if fui_eu and build.sede > 0.0:
		curar(build.sede, false)
	var material: String = Monstros.TEMAS[m.tema].material
	match m.tipo:
		Monstros.CHEFE:
			Progresso.contar("chefes")
			_achar(m.position, material, 3)
			_achar(m.position - Vector2(0, 22), "nucleo", 1)
		Monstros.GUARDIAO:
			Progresso.contar("guardioes")
			if not ferido_na_luta:
				Progresso.contar("ilesos")
			_achar(m.position, "alma", 1)
			_achar(m.position - Vector2(0, 22), "nucleo", 2)
		_:
			if randf() < 0.35 + build.achado:
				_achar(m.position, material, 1)
	var subiu := Progresso.ganhar_xp(roundi(base.xp * mult))
	if subiu > 0:
		recalcular()
		curar(max_hp * 0.2)
		mundo.mostrar.rpc("levelup", position + Vector2(0, 26), 90.0, 0.7, 0.0, Color.WHITE)
		mundo.avisar("Nível %d! +%d pontos de atributo (tecla C)" % [Progresso.heroi().nivel, subiu * Classes.PONTOS_POR_NIVEL])
		Som.tocar("nivel")
		Progresso.mudou.emit()
	Progresso.salvar()


func _achar(pos: Vector2, id: String, quanto: int) -> void:
	Progresso.guardar_material(id, quanto)
	mundo.efeitos.numero(pos - Vector2(0, 10), "+%d %s" % [quanto, Armas.MATERIAIS[id]], Color("bfe6ff"), 14, 1.5)


# ---------- Desenho ----------
func _atualizar_marcas() -> void:
	marcas = (M_CAIDO if caido else 0) | (M_APARANDO if _t.aparando > 0.0 else 0) | (M_PRONTA if carga >= 1.0 else 0) \
		| (M_PAUSA if pausa > 0.0 else 0) | (M_INVULN if _t.invuln > 0.0 else 0) | (M_CARREGANDO if skill_atual >= 0 else 0)


## Linha e coluna da folha de sprites conforme a ação (igual ao jogo antigo)
func _escolher_pose() -> void:
	var lutador: bool = Progresso.dados.classe == 0
	var esq := 1 if cos(angulo) < 0.0 else 0
	var t: float = _t.agir
	if t > 0.0:
		if _tipo_pose == 2 and (Progresso.dados.elemento == 0 or not lutador):
			pose = Vector3i(5, 1 if t > 0.2 else 2 if t > 0.1 else 3, esq)
		elif _tipo_pose == 2:
			pose = Vector3i(4, 2 if t > 0.18 else 0, esq)
		elif lutador:
			pose = Vector3i(4, _combo, esq)
		else:
			pose = Vector3i(4, 1 if t > 0.12 else 2 if t > 0.06 else 0, esq)
	elif skill_atual >= 0:
		pose = Vector3i(4, 0, esq)
	elif _t.rapido > 0.0:
		var sobe := _mov.y < 0.0 and absf(_mov.y) >= absf(_mov.x)
		pose = Vector3i(8, (2 if sobe else 0) + (1 if _t.rapido < 0.08 else 0), 1 if _mov.x < 0.0 or (_mov.x == 0.0 and esq) else 0)
	elif _t.dor > 0.0:
		pose = Vector3i(6, 0, esq)
	elif _mov != Vector2.ZERO:
		var col := int(mundo.relogio * 8.0) % 4
		pose = Vector3i(3, col, 1 if _mov.x < 0.0 else 0) if absf(_mov.x) > absf(_mov.y) else Vector3i(1 if _mov.y > 0.0 else 2, col, 0)
	else:
		var s := sin(angulo)
		pose = Vector3i(0, 0 if s > 0.75 else 1 if s < -0.75 else 2, esq if absf(s) <= 0.75 else 0)


func _draw() -> void:
	var classe: Dictionary = Classes.LISTA[clampi(ficha.get("classe", 0), 0, 2)]
	var folha := Arte.img(classe.sprite)
	Arte.sombra(self, Vector2(0, 22), 17)
	if caido:
		draw_set_transform(Vector2(0, 14), PI / 2)
		draw_texture_rect_region(folha, Rect2(-44, -44, 88, 88), Rect2(0, 6 * QUADRO, QUADRO, QUADRO), Color(0.6, 0.6, 0.7))
		draw_set_transform(Vector2.ZERO)
		draw_arc(Vector2(0, 6), 34, -PI / 2, -PI / 2 + TAU, 40, Color(1, 0.4, 0.4, 0.5), 3.0)
		if reviver > 0.0:
			draw_arc(Vector2(0, 6), 34, -PI / 2, -PI / 2 + TAU * reviver, 40, Color("8dff7a"), 5.0)
	else:
		if marcas & M_CARREGANDO:
			var cor := Color("7fe3ff") if marcas & M_PRONTA else Color("d8ecff")
			draw_arc(Vector2(0, 2), 30, -PI / 2, -PI / 2 + TAU * carga, 40, cor, 4.0)
			if marcas & M_PRONTA:
				draw_circle(Vector2(0, 2), 30, Color(cor, 0.22))
		var pisca := marcas & M_INVULN and not (marcas & M_APARANDO) and Time.get_ticks_msec() % 100 < 45
		var tinta := Color(0.65, 0.7, 0.95) if marcas & M_PAUSA else Color.WHITE
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1 if pose.z else 1, 1))
		draw_texture_rect_region(folha, Rect2(-44, -64, 88, 88), Rect2(pose.y * QUADRO, pose.x * QUADRO, QUADRO, QUADRO), Color(tinta, 0.45 if pisca else 1.0))
		draw_set_transform(Vector2.ZERO)
		if marcas & M_APARANDO:
			draw_arc(Vector2(0, -4), 32, angulo - 1.0, angulo + 1.0, 20, Color("ffe27a"), 5.0)
	if mundo.jogadores.size() > 1 or mundo.na_vila():
		Arte.texto(self, str(ficha.get("nome", "")), Vector2(0, -66), 14, classe.cor.lightened(0.35))
		if str(ficha.get("titulo", "")) != "":
			Arte.texto(self, str(ficha.titulo), Vector2(0, -81), 11, Color("ffe2ad"))
