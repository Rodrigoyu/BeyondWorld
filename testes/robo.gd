extends Node
## Teste automático: joga sozinho e confere as regras. Não faz parte do jogo.
## Partes de um jogador (rodam ao mesmo tempo, cada uma com o seu perfil):
##   -- --robo=salas | luta | skills0 | skills1 | skills2 | andar1 ... andar5 | teclado | quadros   --perfil=nome
## Duas janelas: -- --robo=host --perfil=teste1   e   -- --robo=amigo --perfil=teste2

var papel := ""
var principal: Principal
var falhas := 0

var _mover := Vector2.ZERO
var _mira = null
var _segurar := [false, false]
var _um_toque := {}
var _fotos := false


func comandos(_j: Jogador) -> Dictionary:
	var c := {"mover": _mover, "skills": _segurar.duplicate()}
	if _mira != null:
		c.mira = _mira
	c.merge(_um_toque)
	_um_toque = {}
	return c


func _ready() -> void:
	_fotos = "--fotos" in OS.get_cmdline_user_args()
	if Progresso.perfil == "jogador":
		print("Use --perfil=algum_nome: o robô não mexe no progresso de verdade")
		get_tree().quit(1)
		return
	Progresso.dados = Progresso._novo()
	Progresso.salvar()
	Progresso.carregar()
	await get_tree().create_timer(0.5).timeout
	match papel:
		"host": await _host()
		"amigo": await _amigo()
		_: await _um_jogador()
	print("[%s] FIM falhas=%d" % [papel, falhas])
	await _espera(0.5)
	get_tree().quit(1 if falhas else 0)


func _ok(nome: String, certo: bool, extra = "") -> void:
	print("[%s] %s %s %s" % [papel, "ok   " if certo else "FALHA", nome, extra])
	if not certo:
		falhas += 1


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ate(condicao: Callable, limite := 10.0) -> bool:
	var fim := Time.get_ticks_msec() + limite * 1000.0
	while Time.get_ticks_msec() < fim:
		if condicao.call():
			return true
		await get_tree().process_frame
	return false


func _foto(nome: String) -> void:
	if _fotos:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://foto_%s_%s.png" % [papel, nome])


func _m() -> Mundo:
	return principal.mundo


func _ligar_robo() -> void:
	_m().eu.robo = self


func _ir(pos: Vector2) -> void:
	# anda de verdade, pelo mesmo caminho que os monstros usam
	var m := _m()
	var campo := m.mapa.campo(pos)
	var n: int = m.info.n
	var fim := Time.get_ticks_msec() + 40000
	while m.info.n == n and m.eu.position.distance_to(pos) > 12.0 and Time.get_ticks_msec() < fim:
		_mover = (m.mapa.rumo(m.eu.position, pos, campo) - m.eu.position).normalized()
		await get_tree().process_frame
	_mover = Vector2.ZERO


func _skill(vaga: int, segundos: float) -> void:
	_segurar[vaga] = true
	await _espera(segundos)
	if segundos > 0.25: # num PC ocupado os quadros atrasam: espera o anel brilhar
		await _ate(func(): return _m().eu.carga >= 1.0, 2.0)
	_segurar[vaga] = false


func _portal(acao: String) -> Vector2:
	for p in _m().portais:
		if p.acao == acao:
			return p.pos
	return Vector2.ZERO


## Um monstro parado e resistente ao lado do jogador
func _boneco(tipo: int, longe: float, hp := 100000.0) -> Monstro:
	var c := _m().combate
	var dados := c._novo(tipo, _m().info.get("tema", 0), _m().mapa.empurrar(_m().eu.position, 0.0, longe, 26.0))
	dados[5] = hp
	dados[6] = hp
	c._criar_monstros.rpc(_m().info.n, [dados])
	return c.monstros[dados[0]]


func _limpar_monstros() -> void:
	for m in _m().combate.monstros.values():
		if m.tipo != Monstros.CHEFE:
			m.hp = 0.0
			_m().combate._morreu.rpc(_m().info.n, m.id, m.position, 0)


func _tecla(codigo: Key, segundos := 0.08) -> void:
	for apertada in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = codigo
		e.keycode = codigo
		e.pressed = apertada
		Input.parse_input_event(e)
		if apertada:
			await _espera(segundos)
	await _espera(0.1)


func _clique(botao: MouseButton) -> void:
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = botao
		e.pressed = apertado
		e.position = Vector2(900, 330)
		Input.parse_input_event(e)
		await _espera(0.1)


## Usa eventos de teclado e mouse, como uma pessoa
func _testar_teclado() -> void:
	await _foto("menu")
	principal.menu.sozinho.emit()
	await _espera(0.5)
	var m := _m()
	var x := m.eu.position.x
	await _tecla(KEY_D, 0.5)
	_ok("D anda para a direita", m.eu.position.x > x + 40.0)
	await _tecla(KEY_C)
	_ok("C abre a build", principal.painel.aba == "status" and m.bloqueado)
	x = m.eu.position.x
	await _tecla(KEY_A, 0.2)
	_ok("com a janela aberta o mago não anda", m.eu.position.x == x)
	await _tecla(KEY_ESCAPE)
	_ok("Esc fecha", principal.painel.aba == "" and not m.bloqueado)
	m.eu.position = m.pontos[0].pos
	await _tecla(KEY_E)
	_ok("E abre a escolha do andar", principal.painel.aba == "torre")
	principal.painel.fechar()
	m.iniciar_andar(1)
	m._usar_portal("0")
	await _espera(0.4)
	_limpar_monstros()
	await _clique(MOUSE_BUTTON_LEFT)
	_ok("botão esquerdo golpeia", m.eu._ultimo_golpe > 0.0)
	var mana := m.eu.mana
	await _clique(MOUSE_BUTTON_RIGHT)
	_ok("botão direito usa magia", m.eu.mana < mana)
	m.eu.mana = 100.0
	await _tecla(KEY_Q, 0.6)
	_ok("Q solta a Sword Skill", m.eu.recargas[0] > 0.0)
	await _espera(0.8)
	await _tecla(KEY_SHIFT)
	_ok("Shift apara", m.eu._t.aparo > 0.0)
	await _tecla(KEY_SPACE)
	_ok("Espaço esquiva", m.eu._t.esquiva > 0.0 or m.eu.estamina < 70.0)
	principal.painel.sair_da_partida.emit()
	await _espera(0.3)
	_ok("sair volta ao menu", principal.mundo == null)
	principal.menu.sozinho.emit()
	await _espera(0.4)
	_ok("dá para jogar de novo", _m().info.tipo == "vila")


func _um_jogador() -> void:
	if papel == "teclado":
		await _testar_teclado()
		return
	Rede.jogar_sozinho()
	principal._comecar()
	_m().iniciar_como_host()
	_ligar_robo()
	await _espera(0.3)
	if papel == "salas":
		_testar_dados()
		await _testar_salas()
		return
	_m().andar = 1
	_m()._mudar("labirinto", {"lab": 0, "tema": 1})
	await _espera(0.3)
	for y in range(1, 4): # clareira para o boneco de treino nunca cair em uma parede
		for x in range(1, 9):
			_m().mapa.por(x, y, 0)
	if papel == "luta":
		await _testar_luta()
	elif papel == "quadros":
		await _medir_quadros()
	elif papel.begins_with("skills"):
		await _testar_skills(int(papel.right(1)))
	elif papel.begins_with("andar"):
		await _testar_andar(int(papel.right(1)))


## Pior caso: labirinto da floresta com vários monstros acordados em volta
func _medir_quadros() -> void:
	for tema in [5, 6]:
		_m()._mudar("labirinto", {"lab": 0, "tema": tema})
		await _espera(1.0)
		for i in 15:
			_boneco(Monstros.CORPO, 100.0 + i * 8.0).acordado = true
		var n := 0
		var fim := Time.get_ticks_usec() + 3000000
		var ini := Time.get_ticks_usec()
		var logica := 0.0
		while Time.get_ticks_usec() < fim:
			_m().eu.hp = 1000.0
			await get_tree().process_frame
			logica += Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			n += 1
		print("[quadros] %s: %.1f ms por quadro, script %.2f ms, objetos %d" % [_m().tema.nome, (Time.get_ticks_usec() - ini) / 1000.0 / n, logica * 1000.0 / n, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


func _testar_salas() -> void:
	_ok("começa na vila", _m().info.tipo == "vila")
	await _foto("vila")
	for aba in ["status", "skills", "forja", "titulos", "menu", "torre", "bar", "alquimista", "elementos"]:
		principal.painel.abrir(aba)
		await _espera(0.15)
		if aba in ["status", "skills", "forja"]:
			await _foto(aba)
	principal.painel.fechar()
	await _ir(_portal("torre"))
	_ok("sozinho entra na torre", await _ate(func(): return _m().info.tipo == "salao", 3.0))
	await _espera(0.4)
	await _foto("salao")
	for i in Monstros.TEMAS.size():
		_m()._mudar("labirinto", {"lab": 0, "tema": i})
		await _espera(0.5)
		_ok("labirinto " + _m().tema.nome, _m().combate.monstros.size() > 25, _m().combate.monstros.size())
		await _foto("tema%d" % i)
	_m().eu.hp = 1.0
	_m().eu._t.invuln = 0.0
	_m().eu.receber_golpe(999.0)
	_ok("cair volta para a vila", await _ate(func(): return _m().info.tipo == "vila", 6.0))
	_ok("na vila levanta curado", not _m().eu.caido and _m().eu.hp == _m().eu.max_hp)


func _testar_dados() -> void:
	for id in Armas.LISTA:
		for mat in Armas.LISTA[id].custo:
			if not Armas.MATERIAIS.has(mat):
				_ok("material de " + id, false, mat)
	for lista in [Classes.ATRIBUTOS, Elementos.LISTA, Bencaos.LISTA, SwordSkills.LISTA.values()]:
		for item in lista:
			if not ResourceLoader.exists("res://assets/icones/%s.webp" % item.icone):
				_ok("ícone", false, item.icone)
	Progresso.dados.ouro = 1000
	Progresso.dados.materiais = {"osso": 20, "presa": 10, "nucleo": 5}
	_ok("forja a Lâmina de Osso", Progresso.forjar("espada2") and Progresso.dados.materiais.osso == 12)
	_ok("não forja sem material", not Progresso.forjar("espada3"))
	var antes: float = Progresso.build().dano
	Progresso.equipar("espada2")
	_ok("arma melhor dá mais dano", Progresso.build().dano > antes)
	antes = Progresso.build().dano
	_ok("melhora a arma", Progresso.melhorar("espada2") and Progresso.build().dano > antes)
	Progresso.heroi().pontos = 2
	var vida: float = Progresso.build().max_hp
	Progresso.gastar_ponto(4)
	_ok("ponto em Vigor dá vida", Progresso.build().max_hp == vida + 6)
	_ok("refaz os pontos", Progresso.refazer_pontos() and Progresso.heroi().pontos == 2)
	var guardado: Dictionary = Progresso.dados.duplicate(true)
	Progresso.carregar()
	_ok("progresso salvo volta igual", Progresso.dados == guardado)


func _testar_luta() -> void:
	var m := _m()
	var eu := m.eu
	_limpar_monstros()
	var alvo := _boneco(Monstros.CORPO, 45.0)
	alvo.atordoado = 5.0
	alvo.acordado = true
	_mira = alvo.position
	await _espera(0.1)
	_um_toque = {"atacar": true}
	await _espera(0.2)
	_ok("golpe comum fere", alvo.hp < alvo.max_hp, alvo.max_hp - alvo.hp)

	eu.mana = 100.0
	var antes := alvo.hp
	_mira = alvo.position
	await _skill(0, 0.1)
	await _espera(0.1)
	_ok("soltar cedo não gasta", eu.recargas[0] == 0.0 and alvo.hp == antes)
	var s: Dictionary = SwordSkills.LISTA[Progresso.skills()[0]]
	await _skill(0, s.postura + 0.08)
	await _espera(0.1)
	await _foto("skill")
	_ok("Sword Skill fere mais", antes - alvo.hp > 20.0, antes - alvo.hp)
	_ok("depois vem a pausa", eu.pausa > 0.0, eu.pausa)
	_ok("contou postura perfeita", Progresso.dados.contas.get("perfeitas", 0) == 1)
	await _espera(1.5)

	# aparar um golpe de verdade
	alvo.atordoado = 0.0
	alvo.preso = 30.0
	eu.hp = eu.max_hp
	alvo.position = m.mapa.empurrar(eu.position, 0.0, 40.0, 13.0)
	_ok("monstro prepara o golpe", await _ate(func(): return alvo.preparo > 0.0, 6.0))
	await _ate(func(): return alvo.preparo < 0.1, 2.0)
	eu._t.invuln = 0.0
	_um_toque = {"aparar": true}
	_ok("aparo abre a guarda", await _ate(func(): return alvo.abertura > 0.0, 1.0))
	_ok("aparo evita o dano", eu.hp == eu.max_hp)
	await _foto("aparo")
	alvo.hp = 0.5
	_mira = alvo.position
	await _ate(func(): return eu._t.golpe <= 0.0)
	var mortes: int = Progresso.dados.contas.get("mortes", 0)
	_um_toque = {"atacar": true}
	await _espera(0.3)
	_ok("matar conta e dá xp", Progresso.dados.contas.mortes == mortes + 1)

	# quebra de postura de um chefe
	var chefe := _boneco(Monstros.CHEFE, 70.0)
	m.combate._ferir([chefe], {"dano": 1.0, "quebra": 500.0, "pos": eu.position, "forma": "arco", "ang": 0.0}, eu.peer)
	_ok("quebra abre a guarda do chefe", chefe.abertura > 0.0)
	chefe.hp = 0.0
	m.combate._morreu.rpc(m.info.n, chefe.id, chefe.position, 0)


func _testar_skills(so_esta: int) -> void:
	var m := _m()
	var eu := m.eu
	_limpar_monstros()
	for c in [so_esta]:
		Progresso.dados.classe = c
		Progresso.alterado()
		var b := _boneco(Monstros.CORPO, 60.0)
		b.acordado = true
		for arma in ["espada1", "manopla1", "cajado1", "grimorio1"]:
			Progresso.dados.armas[arma] = 0
			Progresso.dados.prof[Armas.LISTA[arma].tipo] = 1000
			Progresso.equipar(arma)
			for id in SwordSkills.da_arma(Armas.LISTA[arma].tipo):
				Progresso.levar_skill(id, 0)
				_ok("equipa " + id, Progresso.skills()[0] == id) if Progresso.skills()[0] != id else null
				b.atordoado = 9.0
				b.guarda = 99.0
				b.position = m.mapa.empurrar(eu.position, 0.0, 60.0 if arma != "cajado1" else 90.0, 13.0)
				_mira = b.position
				if id == "juizo" or id == "chuva_estrelas":
					b.position = eu.position + Vector2(100, 0)
				eu.mana = 100.0
				eu.hp = eu.max_hp
				eu.recargas = [0.0, 0.0]
				eu.pausa = 0.0
				b.hp = 100000.0
				await _skill(0, SwordSkills.LISTA[id].postura + 0.08)
				await _espera(1.3)
				if id != "pacto_menor":
					if b.hp >= 100000.0:
						_ok("skill %s acerta" % id, false)
				elif m.combate.criaturas.is_empty():
					_ok("pacto invoca", false)
		eu.mana = 100.0
		b.hp = 100000.0
		b.position = m.mapa.empurrar(eu.position, 0.0, 60.0, 13.0)
		_mira = b.position
		_um_toque = {"especial": true}
		await _espera(1.8)
		_ok("especial do " + Classes.LISTA[c].nome, b.hp < 100000.0)
		eu.recarga_especial = 0.0
		eu.mana = 100.0
		b.hp = 100000.0
		_um_toque = {"magia": true}
		await _espera(1.5)
		_ok("magia do " + Classes.LISTA[c].nome, b.hp < 100000.0)
		b.hp = 0.0
		m.combate._morreu.rpc(m.info.n, b.id, b.position, 0)


func _testar_andar(so_este: int) -> void:
	var m := _m()
	Progresso.dados.andar = so_este
	for n in [so_este]:
		m.iniciar_andar(n)
		await _espera(0.2)
		m._usar_portal(str(m.lab_guardiao))
		await _espera(0.3)
		m.eu.robo = self
		_limpar_monstros()
		var chefe: Monstro = m.combate.monstros.values()[0]
		m.eu.position = m.mapa.empurrar(chefe.position, PI, 90.0, 15.0)
		m.combate._ferir([chefe], {"dano": 1e6, "pos": m.eu.position, "forma": "circulo"}, 1)
		_ok("andar %d: chefe oferece bênção" % n, await _ate(func(): return not principal.hud._bencaos.is_empty(), 1.0))
		principal.hud.pegar_bencao(0)
		var veio := await _ate(func(): return m.combate.monstros.values().any(func(x): return x.tipo == Monstros.GUARDIAO), 7.0)
		_ok("andar %d: guardião aparece" % n, veio)
		if not veio:
			return
		var g: Monstro = m.combate.monstros.values().filter(func(x): return x.tipo == Monstros.GUARDIAO)[0]
		# deixa o guardião usar todos os ataques
		for k in 14:
			m.eu.hp = m.eu.max_hp
			m.eu._t.invuln = 1.0
			# fica longe, para o guardião usar os ataques à distância
			m.eu.position = m.mapa.empurrar(g.position, PI, 200.0, 15.0)
			g.descanso = 0.6
			if g.espiral == 0 and g.investida <= 0.0:
				g.timer = minf(g.timer, 0.1)
			await _espera(0.5)
			if k == 7:
				await _foto("guardiao%d" % n)
		_ok("andar %d: %s atacou" % [n, g.nome], g.usados >= g.ataques.size(), g.usados)
		m.combate._ferir([g], {"dano": 1e6, "pos": m.eu.position, "forma": "circulo"}, 1)
		await _espera(0.2)
		_ok("andar %d: libera o próximo" % n, Progresso.dados.andar == n + 1)
		_ok("andar %d: abre a saída" % n, m.info.saida != Vector2.ZERO)


# ---------- Dois jogadores ----------
func _host() -> void:
	Progresso.dados.nome = "Kiro"
	if not Rede.criar_sala():
		_ok("abre a sala", false)
		return
	principal._comecar()
	var m := _m()
	m.iniciar_como_host()
	_ligar_robo()
	_ok("amigo entrou", await _ate(func(): return m.jogadores.size() == 2, 25.0))
	await _espera(1.0)
	var outro: Jogador = m.jogadores.values().filter(func(j): return j != m.eu)[0]
	_ok("vê a ficha do amigo", outro.ficha.nome == "Asa" and outro.ficha.classe == 1, outro.ficha)

	await _ir(_portal("torre"))
	await _foto("grupo")
	_ok("grupo entra junto na torre", await _ate(func(): return m.info.tipo == "salao", 15.0))
	await _espera(1.5)
	var lab := (m.lab_guardiao + 1) % 5
	await _ir(_portal(str(lab)))
	_ok("grupo entra junto no labirinto", await _ate(func(): return m.info.tipo == "labirinto", 15.0))
	await _espera(1.0)
	_ok("amigo na mesma sala", outro.position.distance_to(m.eu.position) < 200.0)

	# Switch: o host apara, o amigo entra com a Sword Skill
	_limpar_monstros()
	var chefe := _boneco(Monstros.CHEFE, 110.0)
	chefe.preso = 60.0
	chefe.timer = 99.0
	chefe.acordado = true
	await _espera(1.0)
	chefe.angulo = PI
	chefe.position = m.eu.position + Vector2(50, 0)
	_ok("chefe prepara o golpe", await _ate(func(): return chefe.preparo > 0.0, 6.0))
	await _ate(func(): return chefe.preparo < 0.1, 2.0)
	m.eu._t.invuln = 0.0
	_um_toque = {"aparar": true}
	_ok("aparo abre a guarda do chefe", await _ate(func(): return chefe.abertura > 0.0, 1.0))
	m.eu.pausa = 5.0
	_ok("aconteceu o SWITCH", await _ate(func(): return Progresso.dados.contas.get("switches", 0) == 1, 5.0))
	await _foto("switch")
	_ok("switch tira da pausa", m.eu.pausa <= 0.0)
	_ok("cadeia do switch", chefe.cadeia == 1, chefe.cadeia)
	await _espera(2.0)

	# queda e resgate
	chefe.hp = 0.0
	m.combate._morreu.rpc(m.info.n, chefe.id, chefe.position, 0)
	m.eu._t.invuln = 0.0
	m.eu._t.aparando = 0.0
	m.eu.receber_golpe(9999.0)
	_ok("caiu", m.eu.caido)
	_ok("amigo levanta quem caiu", await _ate(func(): return not m.eu.caido, 15.0))
	_ok("continua no labirinto", m.info.tipo == "labirinto")

	# prêmio do chefe para os dois
	var real: Monstro = m.combate.monstros.values().filter(func(x): return x.tipo == Monstros.CHEFE)[0]
	m.combate._ferir([real], {"dano": 1e6, "pos": real.position, "forma": "circulo"}, m.eu.peer)
	await _espera(3.0)
	_ok("chefe dá núcleo", Progresso.dados.materiais.get("nucleo", 0) >= 1)
	_ok("amigo saiu e o jogo segue", await _ate(func(): return m.jogadores.size() == 1, 15.0))


func _amigo() -> void:
	Progresso.dados.nome = "Asa"
	Progresso.dados.classe = 1
	await _espera(1.5)
	Rede.entrar("127.0.0.1")
	_ok("conectou", await _ate(func(): return principal.mundo != null and principal.mundo.eu != null and principal.mundo.mapa != null, 15.0))
	if falhas:
		return
	var m := _m()
	_ligar_robo()
	_ok("vê o host", m.jogadores.size() == 2)
	await _espera(1.5)
	await _ir(_portal("torre"))
	_ok("chegou no salão", await _ate(func(): return m.info.tipo == "salao", 15.0))
	await _espera(1.5)
	# segue o host até a porta que ele escolher
	var host: Jogador = m.jogadores[1]
	await _espera(3.0)
	await _ir(host.position)
	_ok("chegou no labirinto", await _ate(func(): return m.info.tipo == "labirinto", 20.0))
	_ok("mesmos monstros", await _ate(func(): return m.combate.monstros.size() > 0, 3.0), m.combate.monstros.size())
	_ok("recebe a posição do chefe", await _ate(func(): return m.combate.monstros.values().any(func(x): return x.acordado and x.tipo == Monstros.CHEFE), 15.0))
	var chefe: Monstro = m.combate.monstros.values().filter(func(x): return x.acordado and x.tipo == Monstros.CHEFE)[0]
	m.eu.mana = 100.0
	_ok("vê a guarda aberta", await _ate(func():
		_mira = chefe.position
		return chefe.tem(Monstro.ABERTO), 15.0))
	_mira = chefe.position
	await _skill(0, 0.48)
	_ok("participou do SWITCH", await _ate(func(): return Progresso.dados.contas.get("switches", 0) == 1, 3.0))
	_ok("treinou o cajado", Progresso.dados.prof.cajado > 0, Progresso.dados.prof.cajado)
	_ok("vê o host cair", await _ate(func(): return host.caido, 10.0))
	await _ir(host.position)
	_ok("vê o host de volta", await _ate(func(): return not host.caido, 8.0))
	_ok("também ganha o núcleo do chefe", await _ate(func(): return Progresso.dados.materiais.get("nucleo", 0) >= 1, 10.0))
	await _espera(1.0)
	Rede.sair()
	principal._voltar_ao_menu("")
	await _espera(0.5)
	_ok("volta ao menu", principal.mundo == null)
