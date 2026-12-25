extends Node
## Teste automático do RPG novo: joga sozinho e confere se cada regra funciona.
## Uso: godot --path . res://cenas/jogo.tscn -- --teste=combate --perfil=teste

var parte := ""
var jogo: RpgJogo
var falhas := 0
var c: RpgCampo:
	get: return jogo.campo
var eu: RpgJogador:
	get: return jogo.campo.eu


func _ready() -> void:
	if not RpgFicha.arquivo.contains("rpg_t_") and not RpgFicha.arquivo.contains("rpg_teste"):
		print("Use --perfil=teste para não mexer no jogo salvo de verdade")
		get_tree().quit(1)
		return
	RpgFicha.d = RpgFicha.novo()
	RpgToque.forcado = 1 if parte.begins_with("dedos") or "--toque" in OS.get_cmdline_user_args() else 2 # não depende da tela deste computador
	seed(5)
	await get_tree().process_frame
	await call(parte)
	print("[%s] FIM falhas=%d" % [parte, falhas])
	get_tree().quit()


func ok(cond: bool, nome: String, extra: Variant = "") -> void:
	if not cond:
		falhas += 1
	print("[%s] %s %s %s" % [parte, " ok " if cond else "FALHA", nome, extra])


func esperar(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func ate(f: Callable, limite := 5.0) -> bool:
	var t := 0.0
	while t < limite:
		if f.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
	return false


func foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://rpg_%s.png" % nome)


func forte(nivel := 30) -> void:
	RpgFicha.d.nivel = nivel
	for k in ["FOR", "AGI", "DES", "VIT", "INT"]:
		RpgFicha.d.atr[k] = 45
	for k in RpgFicha.d.maestria:
		RpgFicha.d.maestria[k].nivel = 25
	for p in RpgRegras.PECAS:
		var it := RpgRegras.nova_armadura(p, "media", nivel)
		RpgFicha.d.itens.append(it)
		RpgFicha.d.equip[p] = it.uid


func boneco() -> RpgInimigo:
	for e: RpgInimigo in c.inimigos.values():
		if e.tipo == "boneco":
			return e
	return null


func limpar_inimigos() -> void:
	c._vagas = []
	for e: RpgInimigo in c.inimigos.values():
		if e.tipo != "boneco":
			c.inimigos.erase(e.id)
			e.queue_free()


func combate() -> void:
	forte()
	jogo.jogar_sozinho()
	await esperar(0.3)
	ok(c.inimigos.size() >= 28, "mapa com inimigos", c.inimigos.size())
	limpar_inimigos()
	var b := boneco()
	b.olhar = Vector2.LEFT
	for i in 5: # cada arma na sua vez, com o golpe básico e as 5 habilidades
		var tipo: String = RpgRegras.ARMAS.keys()[i]
		RpgFicha.d.loadout[0] = RpgFicha.d.itens[i].uid
		eu.vaga = 0
		eu.mostrar_arma()
		for sid: String in ["", "pesado"] + RpgRegras.ARMAS[tipo].skills:
			b.hp = b.hp_max
			b.postura = 0.0
			b.atordoado = 0.0
			b.espelho = 0.0
			b.vezes = 0
			eu.encher()
			eu.acao = {}
			eu.chain = 0
			eu.chain_t = 0.0
			eu.esquiva_t = 9.0
			eu.invuln = 0.0
			eu.espera_basico = 0.0
			eu.position = b.position + Vector2(70, 0)
			c.mira_fixa = Vector2(-70, 0)
			var tem_dano := true
			if sid == "" and tipo == "arco":
				c.segura_fixo.atacar = true
				eu.apertou("atacar")
				await esperar(0.7)
				c.segura_fixo.atacar = false
			elif sid == "":
				eu.apertou("atacar")
			elif sid == "pesado":
				if tipo == "arco":
					continue
				eu.basico(true)
			else:
				eu.recargas = {}
				eu.fazer_skill(sid)
				if RpgRegras.SKILLS[sid].tipo == "aparar":
					await esperar(0.05)
					eu.receber({"dano": 100.0, "forca": "leve"}, b)
				tem_dano = RpgRegras.SKILLS[sid].tipo != "blink"
			if tem_dano:
				var deu: bool = await ate(func(): return b.hp < b.hp_max, 3.0)
				ok(deu, "%s %s acerta" % [tipo, sid if sid != "" else "basico"], roundi(b.hp_max - b.hp))
			else:
				ok(eu.position.distance_to(b.position + Vector2(70, 0)) > 60.0, "passo de éter move")
			await esperar(0.35)
	c.mira_fixa = Vector2.ZERO


func corrente() -> void:
	forte()
	RpgFicha.d.loadout = [RpgFicha.d.itens[0].uid, RpgFicha.d.itens[2].uid, RpgFicha.d.itens[1].uid]
	jogo.jogar_sozinho()
	await esperar(0.2)
	limpar_inimigos()
	var b := boneco()
	b.olhar = Vector2.RIGHT
	c.mira_fixa = Vector2(-60, 0)
	eu.position = b.position + Vector2(70, 0)
	eu.vaga = 2
	eu.mostrar_arma()
	var est0 := eu.est
	eu.usar_skill(0)
	await ate(func(): return eu.acao.get("abre_chain", false) or eu.chain_t > 0.0, 1.0)
	ok(eu.chain == 0, "primeira skill não tem bônus")
	var gasto1 := est0 - eu.est
	eu.usar_skill(1)
	ok(eu.chain == 1, "segunda skill no tempo vira CHAIN x2", eu.chain)
	ok(is_equal_approx(gasto1, 15.0) and eu.est >= est0 - 15.0 - 11.1, "chain gasta metade da estamina", est0 - eu.est)
	eu.acao = {}
	eu.chain_t = 0.4
	b.postura = 0.0
	eu.recargas = {}
	eu.usar_skill(0)
	ok(eu.chain == 2, "terceira vira CHAIN x3")
	await ate(func(): return b.postura >= 15.0, 1.0)
	ok(b.postura >= 25.0, "corrente completa dá +15 de postura", snappedf(b.postura, 0.1))
	await esperar(1.2)
	ok(eu.chain == 0, "perdeu o tempo, a corrente acaba")
	# troca de arma no combo
	eu.encher()
	eu.recargas = {}
	eu.usar_skill(0) # Corte Vertical tem [Swap]
	await ate(func(): return eu.acao.get("swap", false) and eu.acao.t >= eu.acao.livre_swap, 1.0)
	eu.trocar_arma(0)
	ok(eu.vaga == 0 and eu.acao.is_empty() and eu.chain_t > 0.0, "swap cancel é instantâneo e mantém a corrente")
	eu.usar_skill(0)
	ok(eu.chain == 1, "skill da outra arma continua a corrente")
	await esperar(0.6)
	eu.trocar_arma(1)
	ok(eu.acao.get("tipo", "") == "troca", "troca fora do combo demora um pouco")
	# costas e postura
	await esperar(0.5)
	b.hp = b.hp_max
	b.sangue = []
	b.olhar = Vector2.LEFT # de costas para mim
	b.atordoado = 0.0
	b.postura = 0.0
	var fora := {"mult": 1.0, "pos": 1.0}
	eu.golpear(b, fora, Vector2.LEFT)
	var costas := b.hp_max - b.hp
	b.hp = b.hp_max
	b.olhar = Vector2.RIGHT
	RpgFicha.d.atr.DES = 0
	RpgFicha.d.atr.SOR = -60
	eu.golpear(b, fora, Vector2.LEFT)
	var frente := b.hp_max - b.hp
	ok(costas > (b.hp_max - b.hp) * 1.35, "pelas costas é crítico", [roundi(costas), roundi(b.hp_max - b.hp)])
	b.postura_max = 100.0
	b.somar_postura(100.0)
	ok(b.atordoado > 3.9 and b.postura_max == 130.0, "atordoa por 4s e a barra cresce 30", b.postura_max)
	var v := b.hp
	eu.golpear(b, fora, Vector2.LEFT)
	ok(absf((v - b.hp) / frente - 2.0) < 0.25, "atordoado recebe o dobro", snappedf((v - b.hp) / frente, 0.01))
	b.somar_postura(50.0)
	ok(b.postura == 0.0, "atordoado não acumula postura")


func ataque_teste(e: RpgInimigo, aviso := 0.4) -> void:
	e.fila = []
	e.passo = {}
	e.alvo = eu
	e.espera = 9.0
	if e.comum(): # o teste diz o tempo final, já com o ritmo dos monstros
		aviso *= RpgRegras.RITMO_ATAQUE
	e._preparar_passo({"forma": "cone", "r": 3.0, "ang": 140.0, "aviso": aviso, "depois": 9.0, "forca": "comum"})


func defesa() -> void:
	RpgFicha.d.nivel = 5
	jogo.jogar_sozinho()
	await esperar(0.2)
	limpar_inimigos()
	eu.position = Vector2(1500, 900)
	var e: RpgInimigo = c.inimigos[c.criar_inimigo("orc", 5, Vector2(1550, 900))]
	e.set_meta("x", 1)
	c.mira_fixa = Vector2(50, 0)
	ataque_teste(e)
	var antes := eu.hp
	await ate(func(): return eu.hp < antes, 2.0)
	ok(eu.hp < antes, "golpe sem defesa machuca", roundi(antes - eu.hp))
	await esperar(0.6)
	antes = eu.hp
	ataque_teste(e)
	await ate(func(): return e.passo.is_empty() or e.passo_t > 0.32)
	eu.est = 50.0
	eu.apertou("parry")
	await ate(func(): return c.luta.parries > 0, 0.4)
	ok(c.luta.parries == 1 and eu.hp >= antes, "parry perfeito não toma dano")
	ok(eu.est >= 64.0, "parry devolve estamina", eu.est)
	ok(e.postura >= 25.0, "parry dá 25 de postura", e.postura)
	await esperar(0.8)
	ataque_teste(e)
	eu.apertou("parry") # cedo demais
	antes = eu.hp
	await esperar(0.6)
	ok(eu.hp < antes and c.luta.parries == 1, "parry cedo demais falha")
	await esperar(0.7)
	eu.hp = eu.hp_max
	eu.position = Vector2(1500, 900)
	e.position = Vector2(1550, 900)
	ataque_teste(e)
	await ate(func(): return e.passo_t > 0.32)
	antes = eu.hp
	eu.est = 60.0
	eu.apertou("esquiva")
	await esperar(0.25)
	ok(eu.hp >= antes and eu.presa.has(e.id), "esquiva perfeita não toma dano e marca o inimigo")
	ok(e.lento_t > 0.0, "o inimigo fica lento")
	ok(is_equal_approx(Engine.time_scale, 1.0), "o tempo do jogo não para")
	# queda e volta
	eu.invuln = 0.0
	eu.esquiva_t = 9.0
	eu.levar_dano(99999.0)
	ok(eu.caido, "cai com vida zero")
	var ouro := int(RpgFicha.d.ouro)
	await ate(func(): return not eu.caido, 5.0)
	ok(not eu.caido and eu.position.distance_to(RpgChao.FOGUEIRA) < 150.0 and int(RpgFicha.d.ouro) == ouro, "volta ao acampamento sem perder nada")


func kaelen() -> void:
	forte()
	jogo.jogar_sozinho()
	await esperar(0.2)
	limpar_inimigos()
	c.mundo.guardiao = true
	RpgFicha.d.mundo.guardiao = true
	eu.position = RpgChao.ALTAR + Vector2(0, 80)
	c.pedir_kaelen.rpc_id(1)
	ok(not is_instance_valid(c.chefe), "de dia ele não aparece")
	c.hora = 30.0
	c.pedir_kaelen.rpc_id(1)
	ok(is_instance_valid(c.chefe) and c.chefe.hp_max == 12000.0, "aparece à meia-noite com 12.000 de vida")
	var k := c.chefe
	await esperar(0.1)
	Engine.time_scale = 1.0
	for nome: String in RpgRegras.KAELEN:
		k.fase = RpgRegras.KAELEN[nome].fases[0]
		k.interromper(9.0)
		k.alvo = eu
		eu.position = k.position + Vector2(0, 90)
		eu.encher()
		eu.invuln = 0.0
		var n0 := c._numero
		var v0 := eu.hp
		k.usar(nome)
		if nome == "espelho":
			eu.mira = Vector2.UP
			k.olhar = Vector2.DOWN
			eu.golpear(k, {"mult": 1.0, "pos": 2.0}, Vector2.UP)
			ok(k.espelho == 0.0 and not k.passo.is_empty(), "espelho contra-ataca golpe de frente")
			continue
		await ate(func(): return k.passo.is_empty() and k.fila.is_empty(), 8.0)
		await esperar(0.3)
		ok(c._numero - n0 >= RpgRegras.KAELEN[nome].passos.size() and eu.hp < v0, "%s: %d golpes, tirou %d" % [nome, c._numero - n0, roundi(v0 - eu.hp)])
		if eu.caido:
			eu.levantar(1.0)
	# espelho com habilidade que ignora a guarda
	k.espelho = 1.5
	k.olhar = Vector2.DOWN
	var h0 := k.hp
	eu.golpear(k, {"mult": 1.5, "pos": 25.0, "ignora": true}, Vector2.UP)
	ok(k.hp < h0 and k.espelho == 0.0, "Quebra-Escudo passa pelo espelho")
	k.fase = 2
	k.hp = k.hp_max * 0.5
	k.interromper(9.0)
	k.usar("pulso")
	k.postura = 0.0
	k.atordoado = 0.0
	eu.golpear(k, {"mult": 1.0, "pos": 5.0, "skill": "corte_vertical", "chain": 1}, Vector2.UP)
	ok(not k.canal and k.postura >= 50.0, "Skill Chain cancela o Pulso e dá +50", roundi(k.postura))
	k.atordoado = 0.0
	k.postura = 0.0
	k.aparado(25.0, true)
	ok(k.atordoado > 3.0, "aparar a Guillotine atordoa na hora")
	k.fase = 1
	k.hp = k.hp_max * 0.601
	k.atordoado = 0.0
	eu.golpear(k, {"mult": 4.0, "pos": 0.0}, Vector2.UP)
	ok(k.fase == 2, "entra na fase 2")
	k.hp = k.hp_max * 0.251
	eu.golpear(k, {"mult": 4.0, "pos": 0.0}, Vector2.UP)
	ok(k.fase == 3 and k.defesa() == 60.0, "entra na fase 3 com metade da defesa")
	c.luta.parries = 3
	c.luta.t = 60.0
	k.hp = 1.0
	eu.golpear(k, {"mult": 4.0, "pos": 0.0}, Vector2.UP)
	await esperar(0.1)
	ok(RpgFicha.mat("cristal") == 1 and RpgFicha.mat("aegis") == 1 and RpgFicha.mat("fio_sombra") == 1 and RpgFicha.mat("coracao") == 0, "prêmios por desempenho")
	ok(RpgFicha.tem_titulo("desbravador") and RpgFicha.d.mundo.kaelen, "título e mundo atualizados")
	c.pedir_kaelen.rpc_id(1)
	await esperar(0.1)
	ok(is_instance_valid(c.chefe) and not c.chefe.morto, "tem revanche")


func mundo() -> void:
	jogo.jogar_sozinho()
	await esperar(0.2)
	var x := eu.position.x
	c.andar_fixo = Vector2.RIGHT
	await esperar(0.5)
	c.andar_fixo = Vector2.ZERO
	ok(eu.position.x > x + 50.0, "anda")
	var g: RpgInimigo
	var o: RpgInimigo
	for e: RpgInimigo in c.inimigos.values():
		if e.tipo == "guardiao":
			g = e
		elif e.tipo == "orc" and o == null:
			o = e
	ok(c.andar(Vector2(4390, 900), Vector2(4700, 900), 13.0).x < RpgChao.PORTAO, "portão fechado antes do Guardião")
	eu.position = o.position + Vector2(60, 0)
	o.hp = 1.0
	c.mira_fixa = Vector2(-60, 0)
	eu.golpear(o, {"mult": 1.0, "pos": 1.0}, Vector2.LEFT)
	await esperar(0.1)
	ok(int(RpgFicha.d.xp) > 0 and int(RpgFicha.d.abates) == 1, "derrotar dá XP", RpgFicha.d.xp)
	var antes := int(RpgFicha.d.itens.size())
	g.participantes[1] = true
	g.hp = 1.0
	eu.position = g.position + Vector2(-90, 0)
	eu.golpear(g, {"mult": 1.0, "pos": 1.0}, Vector2.RIGHT)
	await esperar(0.1)
	ok(c.mundo.guardiao and c.andar(Vector2(4390, 900), Vector2(4500, 900), 13.0).x > RpgChao.PORTAO, "Guardião abre a Região 2")
	ok(int(RpgFicha.d.nivel) >= 2 and int(RpgFicha.d.pontos) >= 5, "sobe de nível e ganha pontos", [RpgFicha.d.nivel, RpgFicha.d.pontos])
	ok(RpgFicha.d.itens.size() == antes + 2 and RpgFicha.mat("nucleo_furia") == 1, "chefe dá itens")
	RpgFicha.salvar()
	var copia := RpgFicha.d.duplicate(true)
	RpgFicha.carregar()
	ok(int(RpgFicha.d.nivel) == int(copia.nivel) and RpgFicha.d.itens.size() == copia.itens.size() and RpgFicha.d.mundo.guardiao, "salvar e carregar")
	ok(RpgFicha.hp_max() > 100.0 and not RpgFicha.arma(0).is_empty(), "ficha carregada funciona")
	# luta de verdade: um inimigo que me vê, chega perto e ataca
	var perto: RpgInimigo
	eu.encher()
	for e: RpgInimigo in c.inimigos.values():
		if e.tipo == "orc":
			perto = e
			break
	eu.position = perto.position + Vector2(200, 0)
	eu.invuln = 0.0
	var v := eu.hp
	var bateu: bool = await ate(func(): return eu.hp < v, 8.0)
	ok(bateu, "inimigo persegue e ataca sozinho")


func botoes(n: Node) -> Array:
	var saida := []
	for b in n.find_children("*", "Button", true, false):
		if not b.disabled:
			saida.append(b)
	return saida


func apertar(texto: String) -> bool:
	for b: Button in botoes(jogo.painel._corpo):
		if b.text.begins_with(texto):
			b.pressed.emit()
			return true
	return false


func telas() -> void:
	RpgFicha.d.pontos = 6
	RpgFicha.d.ouro = 500
	jogo.jogar_sozinho()
	await esperar(0.2)
	var p := jogo.painel
	for a in ["personagem", "mochila", "habilidades", "grupo", "opcoes", "ferreiro", "mercador", "treinador", "fogueira"]:
		p.abrir(a)
		await get_tree().process_frame
		ok(p._corpo.get_child_count() > 0 and c.travado, "abre " + a)
	p.abrir("personagem")
	apertar("+5")
	ok(int(RpgFicha.d.atr.FOR) == 15 and int(RpgFicha.d.pontos) == 1, "distribui pontos")
	var novo := RpgRegras.nova_armadura("peito", "pesada", 10, 3)
	RpgFicha.d.itens.append(novo)
	p._escolher(novo.uid)
	p.abrir("mochila")
	var def := RpgFicha.defesa()
	RpgFicha.mover(novo, "equip", "peito")
	ok(RpgFicha.d.equip.peito == novo.uid and RpgFicha.defesa() > def, "equipa armadura")
	p.abrir("ferreiro")
	var n: int = RpgFicha.d.itens.size()
	apertar("Forjar")
	ok(RpgFicha.d.itens.size() == n + 1, "forja uma arma nova")
	for b: Button in botoes(p._corpo):
		if b.text.contains("Para +1"):
			b.pressed.emit()
			break
	ok(RpgFicha.d.loadout.any(func(u): return int(RpgFicha.item(u).tempera) == 1), "têmpera +1")
	p.abrir("mercador")
	apertar("Poção de Vida")
	ok(int(RpgFicha.d.pocoes.hp) == 6 and int(RpgFicha.d.ouro) == 475, "compra poção")
	var arma_nova: Dictionary = RpgFicha.d.itens[-1]
	p._escolher(arma_nova.uid)
	p.abrir("mochila")
	RpgFicha.mover(arma_nova, "arma", 1)
	ok(RpgFicha.d.loadout[1] == arma_nova.uid, "põe a arma na vaga 2")
	RpgFicha.d.maestria.espada.nivel = 10
	p.abrir("habilidades")
	eu.fora_combate = 9.0
	for b: Button in botoes(p._corpo):
		if b.text == "Usar":
			b.pressed.emit()
			break
	ok(RpgFicha.d.escolhas.adagas[0] == "corte_x", "troca a habilidade escolhida")
	p.fechar()
	ok(not c.travado, "fechar devolve o controle")
	p.abrir("treinador")
	apertar("Enfrentar")
	await esperar(1.0)
	ok(is_instance_valid(c.chefe) and c.chefe.eco and c.chefe.nivel == 1 and c.chefe.hp_max == 1200.0, "eco no nível do jogador")
	c.chefe.hp = 1.0
	eu.position = c.chefe.position + Vector2(0, 60)
	var xp: int = RpgFicha.d.xp
	eu.golpear(c.chefe, {"mult": 1.0, "pos": 0.0, "ignora": true}, Vector2.UP)
	await esperar(0.1)
	ok(int(RpgFicha.d.xp) == xp, "eco não dá prêmio")
	jogo.mostrar_menu("")
	ok(jogo.campo == null, "volta ao menu")


# ------------------------------------------------------------ dois jogos conversando

func host() -> void:
	RpgFicha.d.nome = "Host"
	forte(20)
	jogo.hospedar()
	c.mundo.guardiao = true
	await ate(func(): return c.jogadores.size() == 2, 25.0)
	ok(c.jogadores.size() == 2, "amigo entrou")
	var outro: RpgJogador = c.jogadores.values().filter(func(j): return j != eu)[0]
	limpar_host()
	eu.position = Vector2(1500, 900)
	await ate(func(): return outro.position.distance_to(Vector2(1560, 900)) < 40.0, 8.0)
	ok(outro.nome == "Amigo" and outro.position.distance_to(Vector2(1560, 900)) < 40.0, "vejo o amigo andar")
	var e: RpgInimigo = c.inimigos[c.criar_inimigo("orc_guerreiro", 20, Vector2(1620, 900))]
	e.alvo = outro
	var vida := e.hp_max
	await ate(func(): return not is_instance_valid(e) or e.hp < vida, 10.0)
	ok(not is_instance_valid(e) or e.hp < vida, "golpe do amigo chega no host")
	await ate(func(): return not c.inimigos.has(e.id) if is_instance_valid(e) else true, 15.0)
	ok(int(RpgFicha.d.abates) == 1, "host também ganha o prêmio", RpgFicha.d.abates)
	await ate(func(): return outro.caido, 10.0)
	ok(outro.caido, "vejo o amigo cair")
	eu.position = outro.position + Vector2(30, 0)
	c.segura_fixo.falar = true
	await ate(func(): return not outro.caido, 6.0)
	c.segura_fixo.falar = false
	ok(not outro.caido, "levantei o amigo")
	var item: Dictionary = RpgFicha.d.itens[4]
	c.trocas.pedir(outro.id, item)
	await ate(func(): return not c.trocas.atual.is_empty() and c.trocas.atual.minha.itens.size() == 1 and int(c.trocas.atual.versao) == 1, 6.0)
	c.trocas.confirmar(true)
	await ate(func(): return RpgFicha.item(item.uid).is_empty(), 6.0)
	ok(RpgFicha.item(item.uid).is_empty(), "dei um item pela troca")
	await esperar(0.5)
	c.convidar(outro.id, true)
	await ate(func(): return not c.duelo.is_empty(), 6.0)
	ok(not c.duelo.is_empty() and RpgFicha.nivelado and eu.hp_max == 1350.0, "duelo nivelado começou")
	await ate(func(): return not c.duelo.is_empty() and c.duelo.espera <= 0.0, 5.0)
	eu.vaga = 2
	eu.mostrar_arma()
	eu.position = RpgChao.ARENA + Vector2(-40, 0)
	await ate(func():
		if c.duelo.is_empty():
			return true
		c.mira_fixa = outro.position - eu.position
		eu.est = 200.0
		eu.apertou("atacar")
		return false, 30.0)
	ok(c.duelo.is_empty() and not RpgFicha.nivelado and eu.hp_max > 1350.0 or eu.hp_max != 1350.0, "duelo acabou e os números voltaram", roundi(eu.hp_max))
	eu.position = RpgChao.ARENA + Vector2(0, 170)
	await esperar(0.5)
	c.pedir_eco.rpc_id(1, 20)
	await esperar(0.3)
	ok(is_instance_valid(c.chefe) and is_equal_approx(c.chefe.hp_max, 8500.0 * 1.8), "chefe com 1,8x de vida para dois", c.chefe.hp_max if is_instance_valid(c.chefe) else 0)
	await ate(func(): return c.jogadores.size() == 1, 15.0)
	ok(c.jogadores.size() == 1, "amigo saiu")


func limpar_host() -> void:
	c._vagas = []
	for e: RpgInimigo in c.inimigos.values():
		c.inimigo_sumiu.rpc(e.id)


func amigo() -> void:
	RpgFicha.d.nome = "Amigo"
	forte(20)
	await esperar(2.0)
	jogo.entrar("127.0.0.1")
	await ate(func(): return jogo.campo != null and jogo.campo.eu != null, 15.0)
	ok(jogo.campo != null and c.jogadores.size() == 2 and c.jogadores[1].nome == "Host", "entrei no mundo do host")
	ok(c.mundo.guardiao and not RpgFicha.d.mundo.guardiao, "vejo as regiões do host sem mudar as minhas")
	await ate(func(): return c.inimigos.is_empty(), 5.0)
	eu.position = Vector2(1560, 900)
	await ate(func(): return not c.inimigos.is_empty(), 10.0)
	ok(c.inimigos.size() == 1, "vejo o inimigo criado pelo host")
	var e: RpgInimigo = c.inimigos.values()[0]
	var v := eu.hp
	await ate(func(): return eu.hp < v, 8.0)
	ok(eu.hp < v, "inimigo do host me acerta", roundi(v - eu.hp))
	c.luta.parries = 0
	await ate(func():
		if is_instance_valid(e) and not e.aviso.is_empty() and e.aviso.aviso - e.aviso.t < 0.1:
			eu.est = 200.0
			eu.invuln = 0.0
			eu.apertou("parry")
		return c.luta.parries > 0, 12.0)
	ok(c.luta.parries > 0, "parry funciona pela rede")
	eu.vaga = 2
	eu.mostrar_arma()
	await ate(func():
		if not is_instance_valid(e) or not c.inimigos.has(e.id):
			return true
		eu.hp = eu.hp_max
		eu.est = 200.0
		if eu.position.distance_to(e.position) > 80.0:
			eu.position = e.position + Vector2(-60, 0)
		c.mira_fixa = e.position - eu.position
		eu.apertou("atacar")
		return false, 14.0)
	ok(int(RpgFicha.d.abates) == 1, "ganhei o prêmio no meu personagem", RpgFicha.d.abates)
	await esperar(0.6)
	eu.invuln = 0.0
	eu.esquiva_t = 9.0
	eu.levar_dano(999999.0)
	var n: int = RpgFicha.d.itens.size()
	await ate(func(): return not eu.caido, 14.0)
	ok(not eu.caido and eu.position.x > 1200.0, "o amigo me levantou")
	await ate(func(): return c.trocas._convite != "", 6.0)
	c.trocas.responder(true)
	await ate(func(): return not c.trocas.atual.is_empty() and c.trocas.atual.ok[1], 6.0)
	c.trocas.confirmar(true)
	await ate(func(): return RpgFicha.d.itens.size() > n, 5.0)
	ok(RpgFicha.d.itens.size() == n + 1, "recebi o item")
	var conv := []
	c.convite.connect(func(de, _nm, niv): conv.append([de, niv]))
	await ate(func(): return not conv.is_empty(), 8.0)
	ok(not conv.is_empty(), "recebi o convite de duelo")
	jogo.painel._convite.queue_free()
	c.travado = false
	eu.hp = 700.0
	c.aceitar_duelo(conv[0][0], conv[0][1])
	await ate(func(): return not c.duelo.is_empty() and c.duelo.espera <= 0.0, 6.0)
	ok(eu.hp == 1350.0, "vida cheia e nivelada no duelo", eu.hp)
	eu.position = RpgChao.ARENA + Vector2(20, 0)
	await ate(func(): return c.duelo.is_empty(), 32.0)
	ok(not eu.caido and absf(eu.hp - 700.0) < 60.0, "perdi o duelo sem cair, e a vida de antes voltou", roundi(eu.hp))
	eu.position = RpgChao.ARENA + Vector2(60, 170)
	await esperar(2.0)
	ok(is_instance_valid(c.chefe) and c.chefe.eco, "vejo o chefe do host")
	Rede.sair()
	jogo.mostrar_menu("")
	ok(FileAccess.file_exists(RpgFicha.arquivo), "personagem salvo no meu PC")


# ------------------------------------------------------------ com janela

func fotos() -> void:
	forte(30)
	RpgFicha.d.pontos = 5
	await foto("menu")
	jogo.jogar_sozinho()
	await esperar(0.8)
	await foto("vila")
	limpar_inimigos_perto()
	eu.position = Vector2(1800, RpgChao.caminho_y(1800))
	await esperar(0.6)
	c._camera.position = eu.position
	await foto("floresta")
	for a in ["personagem", "mochila", "habilidades", "ferreiro", "mercador", "opcoes"]:
		for i in 6:
			RpgFicha.d.itens.append(RpgRegras.nova_armadura(RpgRegras.PECAS.keys().pick_random(), "leve", 12, i % 5))
		jogo.painel.abrir(a)
		await esperar(0.15)
		await foto("tela_" + a)
	jogo.painel.fechar()
	eu.position = Vector2(3500, RpgChao.caminho_y(3500))
	c._camera.position = eu.position
	c.criar_inimigo("orc_guerreiro", 9, eu.position + Vector2(120, 20))
	c.criar_inimigo("orc_xama", 9, eu.position + Vector2(230, -80))
	await esperar(1.3)
	await foto("orcs")
	eu.position = RpgChao.GUARDIAO + Vector2(-190, 30)
	c._camera.position = eu.position
	await esperar(1.6)
	await foto("guardiao")
	c.mundo.guardiao = true
	c.hora = 60.0
	eu.encher()
	eu.position = RpgChao.ALTAR + Vector2(0, 60)
	c._camera.position = eu.position
	await esperar(1.5)
	await foto("altar")
	c.pedir_kaelen.rpc_id(1)
	var k := c.chefe
	await esperar(0.4)
	eu.invuln = 99.0
	k.interromper(9.0)
	k.alvo = eu
	k.usar("arco_duplo")
	await esperar(0.6)
	eu.invuln = 0.0
	await foto("kaelen1")
	eu.invuln = 99.0
	await esperar(2.2)
	k.hp = k.hp_max * 0.5
	k.fase = 2
	k.interromper(9.0)
	eu.position = k.position + Vector2(-80, 40)
	k.usar("quatro_tempos")
	await esperar(1.6)
	c.mira_fixa = k.position - eu.position
	eu.vaga = 2
	eu.mostrar_arma()
	eu.usar_skill(0)
	await esperar(0.2)
	eu.usar_skill(1)
	await esperar(0.17)
	await foto("kaelen2")
	k.somar_postura(999.0)
	await esperar(0.3)
	await foto("tonto")
	k.hp = 1.0
	eu.golpear(k, {"mult": 1.0, "pos": 0.0, "ignora": true}, Vector2.RIGHT)
	await esperar(0.25)
	await foto("vitoria")


func limpar_inimigos_perto() -> void:
	for e: RpgInimigo in c.inimigos.values():
		if absf(e.position.x - 3500.0) < 500.0 and e.tipo != "guardiao":
			c.inimigos.erase(e.id)
			e.queue_free()


func quadros() -> void:
	forte(30)
	var t1 := Time.get_ticks_msec()
	jogo.jogar_sozinho()
	var demora := Time.get_ticks_msec() - t1
	ok(demora < 2500, "o mundo abre em", str(demora) + " ms (quadros)")
	await esperar(1.0)
	for x in [560, 1900, 3500, 5200, 7350, 8150]:
		c.hora = 30.0 if x == 5200 else 480.0
		if x > 4400:
			c.mundo.guardiao = true
		eu.position = Vector2(x, RpgChao.caminho_y(x))
		eu.invuln = 99.0
		await esperar(0.7)
		var pior := 0.0
		var t0 := Time.get_ticks_usec()
		var n := 0
		while Time.get_ticks_usec() - t0 < 2000000:
			var a := Time.get_ticks_usec()
			await get_tree().process_frame
			pior = maxf(pior, (Time.get_ticks_usec() - a) / 1000.0)
			n += 1
		ok(2000.0 / n < 17.5, "quadros em x=%d: média %.1f ms, pior %.1f ms" % [x, 2000.0 / n, pior])


# ------------------------------------------------------------ teclado e mouse de verdade

func tecla(k: Key, baixo := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = baixo
	Input.parse_input_event(e)


func toque(k: Key) -> void:
	tecla(k)
	await esperar(0.06)
	tecla(k, false)
	await esperar(0.06)


func clique(b: MouseButton, baixo := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = baixo
	e.position = Vector2(640, 360)
	Input.parse_input_event(e)


func teclas() -> void:
	jogo.jogar_sozinho()
	await esperar(0.3)
	limpar_inimigos()
	var p := eu.position
	tecla(KEY_D)
	await esperar(0.4)
	tecla(KEY_D, false)
	ok(eu.position.x > p.x + 30.0, "D anda para a direita")
	await toque(KEY_2)
	await esperar(0.5)
	ok(eu.vaga == 1, "2 troca de arma")
	await toque(KEY_Q)
	await esperar(0.5)
	ok(eu.vaga == 2, "Q vai para a próxima")
	var n := c._numero
	clique(MOUSE_BUTTON_LEFT)
	await esperar(0.08)
	ok(eu.acao.get("tipo", "") != "" , "clique ataca", eu.acao.get("tipo", ""))
	clique(MOUSE_BUTTON_LEFT, false)
	await esperar(0.8)
	await toque(KEY_E)
	ok(eu.recargas.size() == 1, "E usa a habilidade")
	await esperar(1.0)
	var est := eu.est
	await toque(KEY_SPACE)
	ok(eu.est < est, "Espaço esquiva")
	await esperar(0.8)
	clique(MOUSE_BUTTON_RIGHT)
	await esperar(0.05)
	ok(eu.acao.get("tipo", "") == "parry", "botão direito apara", eu.acao.get("tipo", ""))
	clique(MOUSE_BUTTON_RIGHT, false)
	eu.hp = 10.0
	await esperar(0.8)
	await toque(KEY_4)
	ok(eu.hp > 20.0, "4 bebe poção")
	await toque(KEY_TAB)
	ok(jogo.painel.aba == "mochila", "Tab abre o menu")
	p = eu.position
	tecla(KEY_A)
	await esperar(0.3)
	tecla(KEY_A, false)
	ok(eu.position.distance_to(p) < 2.0, "não anda com o menu aberto")
	await toque(KEY_TAB)
	ok(jogo.painel.aba == "", "Tab fecha")
	eu.position = RpgChao.FERREIRO + Vector2(0, 50)
	await esperar(0.1)
	await toque(KEY_G)
	ok(jogo.painel.aba == "ferreiro", "G abre a forja")
	await toque(KEY_ESCAPE)
	ok(jogo.painel.aba == "", "Esc fecha")


## Um jogador nível 1 bem simples: chega perto, ataca e desvia de alguns golpes. Serve para medir a dificuldade.
func novato() -> void:
	jogo.jogar_sozinho()
	await esperar(0.2)
	eu.vaga = 2
	eu.mostrar_arma()
	var t := 0.0
	var quedas := 0
	var onde := eu.position
	var parado := 0.0
	var desvio := 0.0
	var lado := 1.4
	var estava := false
	while t < 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if eu.caido and not estava:
			quedas += 1
		estava = eu.caido
		if eu.caido:
			continue
		var alvo: RpgInimigo = null
		for e: RpgInimigo in c.inimigos.values():
			if e.tipo != "boneco" and (alvo == null or e.position.distance_to(eu.position) < alvo.position.distance_to(eu.position)):
				alvo = e
		if alvo == null:
			break
		var d := alvo.position - eu.position
		c.mira_fixa = d
		# preso em uma pedra: anda um pouco de lado, para contornar
		if eu.position.distance_to(onde) > 25.0 or d.length() <= 75.0:
			onde = eu.position
			parado = 0.0
		parado += get_process_delta_time()
		if parado > 0.6:
			parado = 0.0
			lado = -lado
			desvio = 0.9
		desvio -= get_process_delta_time()
		c.andar_fixo = d.normalized().rotated(lado if desvio > 0.0 else 0.0) if d.length() > 75.0 else Vector2.ZERO
		if alvo.em_aviso() and alvo.aviso.aviso - alvo.aviso.t < 0.15 and randf() < 0.1:
			eu.apertou("esquiva")
		elif d.length() < 85.0:
			eu.apertou("skill1" if randf() < 0.1 else "atacar")
		if eu.hp < eu.hp_max * 0.35:
			eu.apertou("pocao1")
	print("[novato] em 60s: %d derrotados, %d quedas, nível %d, poções %d" % [int(RpgFicha.d.abates), quedas, int(RpgFicha.d.nivel), int(RpgFicha.d.pocoes.hp)])
	ok(int(RpgFicha.d.abates) >= 3, "um novato consegue vencer os primeiros inimigos")


# ------------------------------------------------------------ mundo novo e Mordekaiser

func ir(p: Vector2) -> void:
	eu.position = p
	eu.invuln = 99.0
	c._camera.position = p


func paisagens() -> void:
	RpgFicha.d.aparencia = "lanceira"
	await esperar(1.0)
	await foto("p0menu")
	jogo.jogar_sozinho()
	c.mundo.guardiao = true
	c.recados.clear()
	await esperar(0.5)
	var lugares := [["1vila", Vector2(600, 860), 480.0], ["2lunar", Vector2(1750, RpgChao.caminho_y(1750) + 90), 480.0], ["3ponte", Vector2(2900, RpgChao.caminho_y(2900)), 480.0], ["4rubra", Vector2(3450, 700), 480.0],
		["5ruinas", Vector2(5000, 620), 480.0], ["6altar", Vector2(6050, 1010), 30.0], ["7ponte2", Vector2(6800, RpgChao.caminho_y(6800)), 480.0], ["8reino", Vector2(7350, 620), 480.0], ["9noite", Vector2(1900, 600), 30.0]]
	for q in lugares:
		c.hora = q[2]
		ir(q[1])
		await esperar(2.3)
		await foto("p" + q[0])


func fotos_chefe() -> void:
	forte(30)
	jogo.jogar_sozinho()
	c.mundo.guardiao = true
	await esperar(0.4)
	c.recados.clear()
	ir(RpgChao.TRONO + Vector2(-150, 60))
	await esperar(1.0)
	await foto("m1")
	var m: RpgInimigo
	for e: RpgInimigo in c.inimigos.values():
		if e.tipo == "mordekaiser":
			m = e
	await esperar(2.2)
	for q in [["martelada", 0.7, "m2"], ["obliterar", 1.38, "m3"], ["garra", 0.85, "m4"], ["reino", 1.0, "m5"], ["varrida", 0.95, "m6"]]:
		eu.invuln = 99.0
		m.fase = 2 if q[0] == "reino" or q[0] == "varrida" else 1
		m.interromper(9.0)
		m.alvo = eu
		eu.position = m.position + Vector2(-170, 30)
		m.usar(q[0])
		await esperar(q[1])
		await foto(q[2])
		await esperar(0.8)


func mordekaiser() -> void:
	forte()
	jogo.jogar_sozinho()
	await esperar(0.2)
	var m: RpgInimigo
	for e: RpgInimigo in c.inimigos.values():
		if e.tipo == "mordekaiser":
			m = e
	ok(m != null and is_equal_approx(m.hp_max, 13200.0), "Mordekaiser espera no trono", m.hp_max if m else 0)
	ok(c.andar(m.position, m.position, m.raio).distance_to(m.position) < 1.0, "o lugar dele está livre")
	c.mundo.guardiao = true
	for nome: String in RpgRegras.MORDEKAISER:
		m.fase = RpgRegras.MORDEKAISER[nome].fases[0]
		m.interromper(9.0)
		m.position = m.origem
		m.alvo = eu
		eu.position = m.position + Vector2(-190 if nome == "garra" else -110, 0)
		eu.encher()
		if eu.caido:
			eu.levantar(1.0)
		eu.invuln = 0.0
		var v0 := eu.hp
		var n0 := c._numero
		m.usar(nome)
		if nome == "garra":
			await ate(func(): return eu.hp < v0, 3.0)
			await get_tree().process_frame
			ok(eu.position.distance_to(m.position) < 120.0, "a garra puxa para perto", roundi(eu.position.distance_to(m.position)))
		await ate(func(): return m.passo.is_empty() and m.fila.is_empty(), 9.0)
		await esperar(0.25)
		var golpes: int = RpgRegras.MORDEKAISER[nome].passos.size() + (16 if nome == "reino" else 0)
		ok(c._numero - n0 >= golpes and eu.hp < v0, "%s: %d golpes, tirou %d" % [nome, c._numero - n0, roundi(v0 - eu.hp)])
	eu.encher()
	eu.invuln = 99.0
	m.fase = 1
	m.interromper(9.0)
	m.position = m.origem
	eu.position = m.position + Vector2(-90, 0)
	m.hp = m.hp_max * 0.601
	eu.golpear(m, {"mult": 4.0, "pos": 0.0}, Vector2.RIGHT)
	ok(m.fase == 2, "fase 2")
	m.hp = m.hp_max * 0.251
	eu.golpear(m, {"mult": 4.0, "pos": 0.0}, Vector2.RIGHT)
	ok(m.fase == 3, "fase 3")
	c.chefe_desistiu(m)
	ok(m.fase == 1 and m.hp == m.hp_max, "se todos fogem, ele volta ao começo")
	m.participantes[1] = true
	m.hp = 1.0
	eu.golpear(m, {"mult": 4.0, "pos": 0.0}, Vector2.RIGHT)
	await esperar(0.1)
	ok(RpgFicha.tem_titulo("ferro") and RpgFicha.mat("aegis") == 1, "título e material")
	eu.position = RpgChao.ARENA + Vector2(0, 170)
	c.pedir_eco.rpc_id(1, 5, "mordekaiser")
	await esperar(0.2)
	ok(is_instance_valid(c.chefe) and c.chefe.eco and c.chefe.tipo == "mordekaiser" and c.chefe.nivel == 5, "eco no treino")


## O mapa precisa ser atravessável de ponta a ponta, e nada pode nascer preso.
func caminho() -> void:
	jogo.jogar_sozinho()
	await esperar(0.2)
	c.mundo.guardiao = true
	var p := RpgChao.FOGUEIRA + Vector2(120, 0)
	var preso := 0
	while p.x < RpgChao.TRONO.x - 60.0 and preso < 200:
		var alvo := Vector2(p.x + 30.0, RpgChao.caminho_y(p.x + 30.0))
		var q := c.andar(p, p + (alvo - p).normalized() * 6.0, 13.0)
		preso = preso + 1 if q.x < p.x + 0.5 else 0
		p = q
	ok(p.x >= RpgChao.TRONO.x - 60.0, "dá para andar da vila ao trono", roundi(p.x))
	var ruins := 0
	for v in c._vagas:
		var e: RpgInimigo = c.inimigos[v.id]
		if v.tipo != "boneco" and c.andar(v.p, v.p, e.raio).distance_to(v.p) > 20.0:
			ruins += 1
	ok(ruins == 0, "nenhum inimigo nasce dentro de pedra ou água", ruins)
	for n in [RpgChao.FERREIRO, RpgChao.MERCADOR, RpgChao.TREINADOR]:
		var perto_dele := c.andar(n + Vector2(0, 40), n + Vector2(0, 40), 13.0)
		ok(perto_dele.distance_to(n) < 90.0, "dá para falar com quem está em", n)
	var fora := 0
	for y in range(100, 1780, 20): # o rio não pode ter buracos fora da ponte
		if absf(y - RpgChao.caminho_y(RpgChao.RIO1)) < 110.0:
			continue
		var a := Vector2(RpgChao.RIO1 - 260, y)
		for k in 90:
			a = c.andar(a, a + Vector2(6, 0), 13.0)
		if a.x > RpgChao.RIO1 + 200.0:
			fora += 1
	ok(fora == 0, "só se cruza o rio pela ponte", fora)


# ------------------------------------------------------------ arrastar itens e monstros mais calmos

func vaga(lugar: String, chave: Variant) -> RpgVaga:
	for v: RpgVaga in jogo.painel._corpo.find_children("*", "RpgVaga", true, false):
		if v.lugar == lugar and str(v.chave) == str(chave):
			return v
	return null


func na_tela(v: Control) -> Vector2:
	return v.get_viewport().get_final_transform() * v.get_global_rect().get_center()


func toque_em(p: Vector2, baixo: bool, dedo: bool) -> void:
	if dedo:
		var t := InputEventScreenTouch.new()
		t.position = p
		t.pressed = baixo
		Input.parse_input_event(t)
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = baixo
	e.position = p
	e.global_position = p
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if baixo else 0
	Input.parse_input_event(e)


## Arrasta de verdade, com eventos de mouse ou de dedo. "meio" roda com o item ainda na mão.
func arrastar(de: Control, para: Control, dedo := false, meio := "") -> void:
	var a := na_tela(de)
	var b := na_tela(para)
	toque_em(a, true, dedo)
	await esperar(0.04)
	var antes := a
	for i in 8:
		var p := a.lerp(b, (i + 1) / 8.0)
		var m: InputEvent
		if dedo:
			m = InputEventScreenDrag.new()
		else:
			m = InputEventMouseMotion.new()
			m.button_mask = MOUSE_BUTTON_MASK_LEFT
			m.global_position = p
		m.position = p
		m.relative = p - antes
		antes = p
		Input.parse_input_event(m)
		await esperar(0.02)
	if meio != "":
		await esperar(0.1)
		await foto(meio)
		print("[arraste] cursor do teste ", b, "  cursor real que o Godot vê ", get_viewport().get_mouse_position())
	toque_em(b, false, dedo)
	await esperar(0.08)


func arrastes() -> void:
	jogo.jogar_sozinho()
	await esperar(0.2)
	limpar_inimigos()
	var d := RpgFicha.d
	var pesado := RpgRegras.nova_armadura("peito", "pesada", 10, 3)
	var elmo := RpgRegras.nova_armadura("cabeca", "leve", 12, 1)
	var anel := RpgRegras.novo_acessorio("vida", 2)
	d.itens.append_array([pesado, elmo, anel])
	var p := jogo.painel
	p.abrir("mochila")
	await esperar(0.1)
	var velho: String = d.equip.peito
	var casa: int = pesado.pos
	await arrastar(vaga("mochila", casa), vaga("equip", "peito"), false, "arrasta")
	ok(d.equip.peito == pesado.uid, "mouse: item vai para a vaga de equipar")
	ok(int(RpgFicha.item(velho).pos) == casa, "o item antigo volta para o lugar de onde o novo saiu")
	await arrastar(vaga("mochila", elmo.pos), vaga("equip", "peito"))
	ok(d.equip.peito == pesado.uid and not RpgFicha.equipado(elmo.uid), "elmo não entra na vaga do peitoral")
	var hp := RpgFicha.hp_max()
	await arrastar(vaga("mochila", anel.pos), vaga("equip", "ac1"), true)
	ok(d.equip.ac1 == anel.uid and RpgFicha.hp_max() > hp, "dedo: acessório em vaga vazia")
	await arrastar(vaga("equip", "ac1"), vaga("equip", "ac2"), true)
	ok(d.equip.ac1 == "" and d.equip.ac2 == anel.uid, "dedo: muda de uma vaga para outra")
	await arrastar(vaga("equip", "ac2"), vaga("mochila", 40))
	ok(d.equip.ac2 == "" and int(anel.pos) == 40, "tira o equipamento para uma vaga vazia da mochila")
	await arrastar(vaga("mochila", 40), vaga("mochila", int(elmo.pos)))
	ok(int(elmo.pos) == 40 and int(anel.pos) != 40, "dois itens da mochila trocam de lugar")
	var l: Array = d.loadout.duplicate()
	await arrastar(vaga("arma", 0), vaga("arma", 2))
	ok(d.loadout[0] == l[2] and d.loadout[2] == l[0], "armas trocam de vaga")
	await arrastar(vaga("arma", 0), vaga("mochila", 41))
	await arrastar(vaga("arma", 1), vaga("mochila", 42))
	ok(d.loadout[0] == "" and d.loadout[1] == "" and eu.vaga == 2, "guardar armas passa para a que sobrou")
	await arrastar(vaga("arma", 2), vaga("mochila", 43))
	ok(d.loadout[2] != "", "não deixa guardar a última arma")
	await arrastar(vaga("arma", 2), vaga("mochila", 41))
	ok(d.loadout[2] == l[2] and eu.arma().uid == l[2], "mas deixa trocar por outra arma")
	await arrastar(vaga("equip", "peito"), vaga("lixo", 0))
	ok(d.equip.peito == pesado.uid, "não joga fora o que está em uso")
	elmo.trancado = true
	await arrastar(vaga("mochila", 40), vaga("lixo", 0))
	ok(not RpgFicha.item(elmo.uid).is_empty(), "não joga fora item trancado")
	elmo.trancado = false
	var n: int = d.itens.size()
	await arrastar(vaga("mochila", 40), vaga("lixo", 0), true)
	ok(d.itens.size() == n - 1 and RpgFicha.item(elmo.uid).is_empty(), "joga fora")
	apertar("Trazer de volta")
	ok(d.itens.size() == n and int(RpgFicha.item(elmo.uid).get("pos", -1)) == 40, "e dá para trazer de volta")
	await esperar(0.05)
	var m := RpgFicha.mat("minerio")
	await arrastar(vaga("mochila", 40), vaga("desmontar", 0))
	ok(d.itens.size() == n - 1 and RpgFicha.mat("minerio") > m, "desmonta em material")
	await arrastar(vaga("pocao", 0), vaga("pocao", 1))
	ok(d.atalhos == ["mp", "hp", "est"], "poções trocam de tecla")
	eu.mp = 1.0
	eu.apertou("pocao1")
	ok(eu.mp > 20.0, "a tecla 4 agora bebe mana")
	await arrastar(vaga("mochila", 41), p._titulo)
	ok(not vaga("mochila", 41).item.is_empty(), "soltar fora das vagas não faz nada")
	toque_em(na_tela(vaga("mochila", 41)), true, false)
	await esperar(0.04)
	toque_em(na_tela(vaga("mochila", 41)), false, false)
	await esperar(0.08)
	ok(p.escolhido == vaga("mochila", 41).item.uid, "um toque mostra os detalhes")
	RpgFicha.salvar()
	RpgFicha.carregar()
	ok(RpgFicha.mochila()[41].uid == p.escolhido and RpgFicha.d.atalhos[0] == "mp", "a arrumação fica salva")
	var uids := {}
	for it in RpgFicha.d.itens:
		uids[it.uid] = true
	ok(uids.size() == RpgFicha.d.itens.size() and uids.size() == n - 1, "nenhum item sumiu ou duplicou", uids.size())


func calmos() -> void:
	jogo.jogar_sozinho()
	await esperar(0.2)
	var comuns := c.inimigos.values().filter(func(e): return e.comum())
	ok(comuns.size() >= 46 and comuns.size() <= 54, "80% dos monstros no mapa (eram 63)", comuns.size())
	var menor := 9999.0
	for a in comuns:
		for b in comuns:
			if a != b:
				menor = minf(menor, a.position.distance_to(b.position))
	ok(menor > 150.0, "nascem espalhados: menor distância", roundi(menor))
	for grupo in [[4, 1], [20, 2]]:
		limpar_inimigos()
		c.golpes.clear()
		forte(30)
		eu.position = Vector2(2200, 900)
		eu.encher()
		var lista := []
		for i in 6:
			lista.append(c.inimigos[c.criar_inimigo("orc", grupo[0], eu.position + Vector2.from_angle(i) * 150.0)])
		var juntos := 0
		var ataques := 0
		var antes := {}
		var t := 0.0
		while t < 14.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			eu.invuln = 9.0
			eu.hp = eu.hp_max
			var k := 0
			for e: RpgInimigo in lista:
				if e.atacando():
					k += 1
					if not antes.get(e.id, false):
						ataques += 1
				antes[e.id] = e.atacando()
			juntos = maxi(juntos, k)
		ok(juntos <= grupo[1] and ataques >= 4, "6 orcs em volta: no máximo %d atacando junto" % grupo[1], "%d ataques em 14s" % ataques)
	var o: RpgInimigo = c.inimigos.values().filter(func(e): return e.comum())[0]
	ataque_teste(o)
	o._preparar_passo(o.info.ataques[0][0])
	ok(is_equal_approx(o.passo.g.aviso, 1.0), "golpe avisa por mais tempo", o.passo.g.aviso)
	ok(is_equal_approx(o.velocidade(), 105.0 * 0.7), "orc anda mais devagar", o.velocidade())
	RpgFicha.d.nivel = 1
	RpgFicha.d.xp = 0
	c._premio("orc", 1, false, 90.0)
	ok(int(RpgFicha.d.xp) == 12, "orc nível 1 dá 12 XP (dava 20)", RpgFicha.d.xp)
	var k: RpgInimigo = c.inimigos[c.criar_inimigo("guardiao", 10, eu.position + Vector2(300, 0))]
	ok(k.velocidade() == 105.0, "chefes continuam iguais")


func fotos_ui() -> void:
	forte(12)
	RpgFicha.d.pontos = 5
	RpgFicha.d.xp = 700
	RpgFicha.d.titulos = ["guardiao"]
	for i in 14:
		RpgFicha.d.itens.append(RpgRegras.nova_armadura(RpgRegras.PECAS.keys()[i % 4], "leve", 12, i % 5))
	for k in RpgRegras.ACESSORIOS:
		RpgFicha.d.itens.append(RpgRegras.novo_acessorio(k, 3))
	for k in RpgRegras.MATERIAIS:
		RpgFicha.d.mat[k] = 3
	RpgFicha.d.itens[5].trancado = true
	await esperar(0.6)
	await foto("u_menu")
	jogo.jogar_sozinho()
	await esperar(0.6)
	eu.fora_combate = 0.0
	await foto("u_vila")
	var p := jogo.painel
	for a in ["personagem", "mochila", "habilidades", "grupo", "opcoes", "ferreiro", "mercador", "treinador", "fogueira"]:
		p.escolhido = RpgFicha.d.itens[-9].uid if a == "mochila" else ""
		p.abrir(a)
		await esperar(0.15)
		await foto("u_" + a)
	p.abrir("mochila")
	await esperar(0.1)
	var de: RpgVaga
	for v: RpgVaga in p._corpo.find_children("*", "RpgVaga", true, false):
		if v.lugar == "mochila" and not v.item.is_empty() and v.item.tipo == "acessorio":
			de = v
	await arrastar(de, vaga("equip", "ac1"), false, "u_arrasta")
	p.filtro = "mat"
	p.refazer()
	await esperar(0.1)
	await foto("u_materiais")
	p.fechar()
	p._mostrar_convite(2, "Amigo", true)
	await esperar(0.1)
	await foto("u_convite")
	p._convite.queue_free()
	c.travado = false
	limpar_inimigos()
	eu.position = Vector2(1900, RpgChao.caminho_y(1900))
	c._camera.position = eu.position
	for i in 5:
		c.criar_inimigo("orc", 4, eu.position + Vector2.from_angle(i * 1.25) * 170.0)
	eu.apertou("skill1")
	await esperar(2.6)
	await foto("u_luta")
	ir(RpgChao.TRONO + Vector2(-150, 60))
	eu.fora_combate = 0.0
	jogo.campo.criar_inimigo("mordekaiser", 30, RpgChao.TRONO + Vector2(130, 0))
	await esperar(0.8)
	await foto("u_chefe")


# ------------------------------------------------------------ tela inicial

func foco() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return str(f.name) if f else ""


## Usa a porta 7777: não rode junto com host e amigo.
func inicial() -> void:
	jogo.mostrar_menu("") # refaz a tela com a ficha limpa do teste
	await esperar(0.3)
	var t := jogo.tela
	ok(foco() == "JogarSozinho", "o foco começa em Jogar sozinho", foco())
	ok(t._cartas.size() == 6 and t._cartas.andarilho.button_pressed, "6 personagens, Andarilho escolhido")
	await foto("i_tela")
	await toque(KEY_UP)
	ok(foco() == "Andarilho", "seta para cima vai ao personagem escolhido", foco())
	await toque(KEY_RIGHT)
	await toque(KEY_ENTER)
	await esperar(0.2)
	ok(RpgFicha.d.aparencia == "lanceira" and not t._cartas.andarilho.button_pressed, "teclado escolhe a Lanceira", RpgFicha.d.aparencia)
	ok(t._cartas.lanceira.scale.x > 1.04 and is_equal_approx(t._cartas.andarilho.scale.x, 1.0), "a escolhida fica maior")
	await toque(KEY_LEFT)
	await toque(KEY_LEFT)
	ok(foco() == "Bruto", "a fila de personagens dá a volta", foco())
	await toque(KEY_UP)
	ok(foco() == "Nome", "sobe para o nome", foco())
	var passos := []
	t._sozinho.grab_focus()
	for k in [KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_RIGHT]:
		await toque(k)
		passos.append(foco())
	ok(passos == ["Hospedar", "Ip", "Opcoes", "Creditos", "Sair"], "setas passam por todas as ações", passos)
	var a := na_tela(t._cartas.arcana)
	toque_em(a, true, false)
	await esperar(0.05)
	toque_em(a, false, false)
	await esperar(0.2)
	ok(RpgFicha.d.aparencia == "arcana", "mouse escolhe a Arcana")
	t._cartas.arcana.release_focus()
	await foto("i_arcana")
	t.get_node("%Creditos").pressed.emit()
	await esperar(0.2)
	ok(t._janela.visible and foco() == "Fechar", "abre os créditos")
	await foto("i_creditos")
	await toque(KEY_ESCAPE)
	ok(not t._janela.visible, "Esc fecha")
	t.get_node("%Opcoes").pressed.emit()
	await esperar(0.2)
	await foto("i_opcoes")
	var som: bool = Progresso.dados.som
	t._som.pressed.emit()
	ok(Progresso.dados.som != som and t._som.text.begins_with("Som"), "liga e desliga o som", t._som.text)
	t._som.pressed.emit()
	t._fechar.pressed.emit()
	t._nome.text = "Ação Ñandú"
	t._nome.text_changed.emit(t._nome.text)
	ok(RpgFicha.d.nome == "Ação Ñandú", "guarda o nome")
	t._ip.text = "  "
	t._entrar.pressed.emit()
	ok(t._aviso.text.contains("IP") and c == null, "sem IP, avisa e não tenta entrar")
	await foto("i_aviso")
	var pedido := []
	t.entrar.disconnect(jogo.entrar)
	t.entrar.connect(func(ip): pedido.append(ip))
	t._ip.text = "10.0.0.5"
	t._entrar.pressed.emit()
	ok(pedido == ["10.0.0.5"], "Entrar manda o IP digitado")
	t._hospedar.pressed.emit()
	await esperar(0.3)
	ok(c != null and Rede.online() and c.sou_host(), "Abrir meu mundo cria a sala")
	Rede.sair()
	jogo.mostrar_menu("O host encerrou a sala.")
	await esperar(0.2)
	ok(jogo.tela._aviso.text == "O host encerrou a sala." and jogo.tela._cartas.arcana.button_pressed, "volta ao menu com o aviso e o personagem")
	await toque(KEY_ENTER)
	await esperar(0.3)
	ok(c != null and not Rede.online() and eu != null, "Enter começa o jogo sozinho")


## Fotos dos casos raros do HUD.
func fotos_hud() -> void:
	jogo.jogar_sozinho()
	await esperar(0.5)
	RpgFicha.d.nivel = 100
	RpgFicha.d.nome = "MMMMMMMMMMMMMMMM"
	c.hora = 30.0
	eu.fora_combate = 0.0
	eu.hp = eu.hp_max * 0.2
	eu.postura = 60.0
	var amigo := RpgJogador.new()
	amigo.nome = "Amigo"
	amigo.hp = 50.0
	amigo.hp_max = 100.0
	c.jogadores[99] = amigo
	await esperar(0.1)
	await foto("h_noite")
	c.jogadores.erase(99)
	amigo.free()
	limpar_inimigos()
	ir(RpgChao.TRONO + Vector2(-150, 60))
	c.criar_inimigo("mordekaiser", 30, RpgChao.TRONO + Vector2(130, 0))
	await esperar(0.2)
	for i: RpgInimigo in c.inimigos.values():
		if i.chefe():
			i.atordoado = 3.0
	eu.caido = true
	await esperar(0.1)
	await foto("h_caido")


# ------------------------------------------------------------ controles de toque (dedos simulados)

func dedo(n: int, p: Vector2, baixo := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index = n
	e.position = get_viewport().get_final_transform() * p
	e.pressed = baixo
	Input.parse_input_event(e)
	await esperar(0.05)


func desliza(n: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = n
	e.position = get_viewport().get_final_transform() * p
	Input.parse_input_event(e)
	await esperar(0.05)


func no_botao(b: String) -> Vector2:
	return jogo.toque.lugar(b)[0]


func tocar_botao(b: String, n := 3) -> void:
	await dedo(n, no_botao(b))
	await dedo(n, no_botao(b), false)


func dedos() -> void:
	forte(30)
	jogo.jogar_sozinho()
	await esperar(0.4)
	limpar_inimigos()
	eu.position = RpgChao.FOGUEIRA + Vector2(-160, 60)
	await esperar(0.1)
	var t := jogo.toque
	ok(t.visible, "botões de toque aparecem")
	# nada se sobrepõe, em várias telas e tamanhos
	for tam in RpgToque.TAMANHOS:
		Progresso.dados.toque_tam = tam
		var placas := []
		for b in RpgToque.LUGARES.keys() + ["menu"]:
			var l := t.lugar(b)
			placas.append([b, Rect2(l[0] - Vector2.ONE * l[1] * 0.92, Vector2.ONE * l[1] * 1.84)])
		placas.append(["falar", t.placa_falar()])
		placas.append(["status", Rect2(16, 12, 326, 122)])
		placas.append(["mapa e relógio", Rect2(get_viewport().get_visible_rect().size.x - 195, 15, 180, 173)])
		var batidas := []
		for i in placas.size():
			for j in i:
				if placas[i][1].intersects(placas[j][1]):
					batidas.append([placas[i][0], placas[j][0]])
		ok(batidas.is_empty(), "nada se sobrepõe no tamanho %d%%" % tam, batidas)
	Progresso.dados.toque_tam = 100
	await foto("d_vila")
	# andar
	var p := eu.position
	await dedo(0, Vector2(200, 520))
	await desliza(0, Vector2(270, 520))
	await esperar(0.3)
	ok(eu.position.x > p.x + 30.0 and absf(eu.position.y - p.y) < 8.0, "joystick anda para a direita", eu.position - p)
	# andar + atacar juntos
	var b := boneco()
	eu.position = b.position + Vector2(-75, 0)
	await desliza(0, Vector2(200, 450))
	b.hp = b.hp_max
	await dedo(1, no_botao("atacar"))
	ok(eu.acao.get("tipo", "") == "basico" and t.andar.y < -0.5, "anda e ataca ao mesmo tempo")
	ok(eu.mira.dot((b.position - eu.position).normalized()) > 0.95, "mira sozinha no inimigo mais perto")
	await dedo(1, no_botao("atacar"), false)
	ok(t.andar.y < -0.5, "soltar o ataque não para o joystick")
	await dedo(0, Vector2(200, 450), false)
	ok(c.direcao_andar() == Vector2.ZERO, "soltar o joystick para")
	ok(await ate(func(): return b.hp < b.hp_max, 1.0), "o golpe acerta", roundi(b.hp_max - b.hp))
	await esperar(0.8)
	# segurar = golpe pesado
	eu.position = b.position + Vector2(-75, 0)
	eu.encher()
	await dedo(1, no_botao("atacar"))
	ok(await ate(func(): return eu.acao.get("tipo", "") == "basico" and eu.acao.dur > 1.5 / RpgFicha.velocidade(eu.arma()), 3.0), "segurar dá o golpe pesado")
	await dedo(1, no_botao("atacar"), false)
	await esperar(1.2)
	# toque fora dos botões não ataca, mesmo com o mouse que o Godot inventa
	eu.acao = {}
	await dedo(0, Vector2(700, 300))
	ok(eu.acao.is_empty() and not c.segurando("atacar"), "tocar no mapa não ataca")
	await dedo(0, Vector2(700, 300), false)
	# esquiva, parry, poção, armas
	var est := eu.est
	await tocar_botao("esquiva")
	ok(eu.est < est, "botão de esquiva")
	await esperar(0.8)
	await tocar_botao("parry")
	ok(eu.acao.get("tipo", "") == "parry", "botão de parry")
	await esperar(0.8)
	eu.hp = 10.0
	await tocar_botao("pocao1")
	ok(eu.hp > 20.0 and eu.pocao_t > 5.0, "botão de poção")
	await tocar_botao("arma2")
	ok(eu.vaga == 1, "botão da arma 2")
	await esperar(0.6)
	await tocar_botao("skill1")
	ok(eu.recargas.size() == 1, "botão de habilidade")
	await foto("d_recarga")
	await esperar(1.2)
	# arco: segurar, arrastar para mirar e soltar
	var arco: Dictionary = RpgFicha.d.itens.filter(func(i): return i.get("arma", "") == "arco")[0]
	RpgFicha.d.loadout[0] = arco.uid
	eu.vaga = 0
	eu.mostrar_arma()
	eu.encher()
	eu.recargas = {}
	eu.acao = {}
	eu.position = b.position + Vector2(-200, 0)
	await dedo(1, no_botao("atacar"))
	await desliza(1, no_botao("atacar") + Vector2(0, -90))
	await esperar(0.65)
	ok(eu.arco_t >= 0.6 and eu.mira.dot(Vector2.UP) > 0.98, "segura e arrasta para mirar o arco", eu.mira)
	await foto("d_arco")
	var tiros := c.tiros.size()
	await dedo(1, no_botao("atacar") + Vector2(0, -90), false)
	ok(c.tiros.size() > tiros and c.tiros[-1].d.dot(Vector2.UP) > 0.98, "a flecha sai para onde o dedo mirou")
	await esperar(0.7)
	# habilidade de área
	RpgFicha.d.escolhas.arco[1] = "chuva"
	var nome := "skill2"
	ok(t._skill_de_area(nome), "chuva de flechas é de área")
	eu.position = b.position + Vector2(-150, 0)
	b.hp = b.hp_max
	await dedo(2, no_botao(nome))
	ok(eu.recargas.is_empty(), "habilidade de área espera soltar o dedo")
	await foto("d_area")
	await dedo(2, no_botao(nome), false)
	ok(eu.recargas.has("chuva") and await ate(func(): return b.hp < b.hp_max, 2.0), "soltar sem arrastar cai no inimigo mais perto")
	await esperar(1.2)
	eu.recargas = {}
	eu.encher()
	b.hp = b.hp_max
	await dedo(2, no_botao(nome))
	await desliza(2, no_botao(nome) + Vector2(-90, 0))
	await dedo(2, no_botao(nome) + Vector2(-90, 0), false)
	await esperar(1.5)
	ok(eu.recargas.has("chuva") and b.hp == b.hp_max, "arrastar escolhe outro lugar")
	# falar, menu e Voltar
	eu.position = RpgChao.FERREIRO + Vector2(0, 50)
	await esperar(0.1)
	await foto("d_falar")
	await dedo(0, Vector2(200, 520))
	await dedo(1, t.placa_falar().get_center())
	ok(jogo.painel.aba == "ferreiro", "botão Forja abre a forja")
	ok(not t.visible and t.andar == Vector2.ZERO and t._dedos.is_empty(), "os botões somem com o menu aberto")
	await dedo(1, t.placa_falar().get_center(), false)
	await dedo(0, Vector2(200, 520), false)
	jogo.voltar()
	ok(jogo.painel.aba == "" and not c.travado, "Voltar fecha o menu")
	jogo.voltar()
	ok(jogo.painel.aba == "opcoes", "Voltar na partida abre as opções")
	jogo.voltar()
	jogo.painel._mostrar_convite(2, "Amigo", true)
	jogo.voltar()
	ok(not c.travado, "Voltar recusa o convite")
	await esperar(0.1)
	await tocar_botao("menu")
	ok(jogo.painel.aba == "mochila", "botão da mochila")
	jogo.painel.fechar()
	eu.caido = true
	await esperar(0.1)
	ok(not t.visible, "os botões somem quando você cai")
	eu.caido = false
	# mouse no PC com o toque ligado
	await esperar(0.1)
	eu.acao = {}
	eu.encher()
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	m.position = get_viewport().get_final_transform() * no_botao("esquiva")
	est = eu.est
	Input.parse_input_event(m)
	await esperar(0.05)
	ok(eu.est < est and not c.segurando("atacar"), "mouse no botão de esquiva não vira ataque")
	m = m.duplicate()
	m.pressed = false
	Input.parse_input_event(m)
	await esperar(0.05)
	# salvar ao minimizar, com um dedo na tela
	await dedo(0, Vector2(200, 520))
	await desliza(0, Vector2(260, 520))
	RpgFicha.d.ouro = 777
	jogo.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	ok(FileAccess.get_file_as_string(RpgFicha.arquivo).contains("777") and t.andar == Vector2.ZERO, "minimizar salva e solta os dedos")
	ok(Rede.ips_uteis(["127.0.0.1", "10.0.0.4", "fe80::1", "169.254.3.3", "192.168.0.9", "192.168.0.9"]) == ["192.168.0.9", "10.0.0.4"], "lista de IPs limpa")


func dedos_ui() -> void:
	jogo.mostrar_menu("")
	await esperar(0.2)
	ok(foco() == "", "tela inicial sem foco forçado no toque", foco())
	var ti := jogo.tela
	await foto("d_inicial")
	ti._ip.grab_focus()
	ti.subir_para_teclado(380.0)
	await get_tree().process_frame
	ok(ti._ip.get_global_rect().end.y < get_viewport().get_visible_rect().size.y - 380.0, "o campo do IP sobe com o teclado aberto", ti._ip.get_global_rect().end.y)
	ti.subir_para_teclado(0.0)
	ti.get_node("%Opcoes").pressed.emit()
	ok(ti._toque.visible and ti.voltar() and not ti._janela.visible, "opção de toque na tela inicial, e Voltar fecha")
	var modo := int(Progresso.dados.toque)
	ti._toque.pressed.emit()
	ok(int(Progresso.dados.toque) == (modo + 1) % 3 and ti._toque.text.contains(RpgToque.MODOS[(modo + 1) % 3]), "troca o modo de toque", ti._toque.text)
	Progresso.dados.toque = 0
	RpgToque.forcado = -1
	Progresso.dados.toque = 2
	ok(not RpgToque.ativo(), "Desligado desliga")
	Progresso.dados.toque = 1
	ok(RpgToque.ativo(), "Ligado liga")
	RpgToque.forcado = 1
	RpgFicha.d.ouro = 5000
	RpgFicha.d.pontos = 5
	for k in RpgRegras.MATERIAIS:
		RpgFicha.d.mat[k] = 3
	jogo.jogar_sozinho()
	await esperar(0.3)
	limpar_inimigos()
	var p := jogo.painel
	var tela := get_viewport().get_visible_rect()
	for recorte in [Vector4.ZERO, Vector4(90, 0, 50, 24)]:
		RpgToque.margens = recorte
		for a in ["personagem", "mochila", "habilidades", "grupo", "opcoes", "ferreiro", "mercador", "treinador", "fogueira"]:
			p.abrir(a)
			await esperar(0.1)
			var livre := tela.grow_individual(-recorte.x, -recorte.y, -recorte.z, -recorte.w)
			ok(livre.grow(1).encloses(p._janela.get_global_rect()), "%s cabe na tela" % a, p._janela.get_global_rect())
			if recorte == Vector4.ZERO:
				await foto("d_" + a)
	p.fechar()
	await esperar(0.1)
	await foto("d_recorte")
	RpgToque.margens = Vector4.ZERO
	# botões rápidos, com o dedo
	var peito := RpgRegras.nova_armadura("peito", "pesada", 5, 2)
	RpgFicha.d.itens.append(peito)
	p.abrir("mochila")
	await esperar(0.1)
	var v := na_tela(vaga("mochila", int(peito.pos)))
	toque_em(v, true, true)
	await esperar(0.05)
	toque_em(v, false, true)
	await esperar(0.1)
	ok(p.escolhido == peito.uid, "tocar no item mostra os detalhes")
	await foto("d_detalhes")
	await toca_texto("Trocar")
	ok(RpgFicha.d.equip.peito == peito.uid, "botão Trocar equipa")
	await toca_texto("Tirar")
	ok(RpgFicha.d.equip.peito == "", "botão Tirar guarda na mochila")
	await toca_texto("Trancar")
	ok(peito.get("trancado", false), "botão Trancar")
	var n: int = RpgFicha.d.itens.size()
	await toca_texto("Jogar fora")
	ok(RpgFicha.d.itens.size() == n, "item trancado não vai para o lixo")
	await toca_texto("Destrancar")
	await toca_texto("Jogar fora")
	ok(RpgFicha.d.itens.size() == n - 1, "botão Jogar fora")
	await toca_texto("Trazer")
	ok(RpgFicha.d.itens.size() == n, "traz de volta")
	p._escolher(peito.uid)
	await esperar(0.05)
	await toca_texto("Desmontar")
	ok(RpgFicha.d.itens.size() == n - 1, "botão Desmontar")
	# rolar a lista com o dedo
	p.abrir("habilidades")
	await esperar(0.1)
	var rol: ScrollContainer = p._corpo.find_children("*", "ScrollContainer", true, false)[0]
	await dedo(0, Vector2(500, 560))
	for y in range(540, 260, -20):
		await desliza_rel(0, Vector2(500, y), Vector2(0, -20))
	await dedo(0, Vector2(500, 260), false)
	ok(rol.scroll_vertical > 60, "a lista rola com o dedo", rol.scroll_vertical)
	p.fechar()


func desliza_rel(n: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = n
	e.position = p
	e.relative = rel
	Input.parse_input_event(e)
	await get_tree().process_frame


func toca_texto(texto: String) -> void:
	for b: Button in jogo.painel._corpo.find_children("*", "Button", true, false):
		if b.text.begins_with(texto):
			var p := na_tela(b)
			toque_em(p, true, true)
			await esperar(0.05)
			toque_em(p, false, true)
			await esperar(0.1)
			return
	print("não achei o botão ", texto)


# ------------------------------------------------------------ atributos, som e ícones

func seis() -> void:
	# redistribuir atributos
	RpgFicha.d.nivel = 20
	RpgFicha.d.ouro = 1000
	RpgFicha.d.pontos = 3
	RpgFicha.d.atr = {"FOR": 30, "AGI": 15, "DES": 10, "VIT": 40, "INT": 22, "SOR": 11}
	ok(RpgFicha.custo_respec() == 0, "a primeira vez é grátis")
	jogo.jogar_sozinho()
	await esperar(0.2)
	limpar_inimigos()
	eu.encher()
	var antes := eu.hp_max
	c.duelo = {"n": 1, "times": [[1], [2]], "meu": 0, "espera": 9.0, "t": 0.0, "caidos": [], "levantados": [], "nomes": {1: "Eu", 2: "Outro"}}
	ok(not c.redistribuir() and int(RpgFicha.d.pontos) == 3, "bloqueado durante o duelo")
	c.duelo = {}
	jogo.painel.abrir("treinador")
	await esperar(0.1)
	await _clicar("Redistribuir")
	ok(jogo.painel._perguntando() and int(RpgFicha.d.pontos) == 3, "pede confirmação antes")
	jogo.painel.voltar()
	ok(not jogo.painel._perguntando() and jogo.painel.aba == "treinador" and int(RpgFicha.d.pontos) == 3, "cancelar não muda nada")
	await _clicar("Redistribuir")
	await _clicar("Redistribuir", jogo.painel._convite)
	ok(int(RpgFicha.d.pontos) == 3 + 68 and RpgFicha.d.atr.values().all(func(v): return v == 10), "devolve exatamente os 68 pontos gastos", RpgFicha.d.pontos)
	ok(int(RpgFicha.d.ouro) == 1000, "não cobrou a primeira vez")
	ok(eu.hp_max < antes and eu.hp <= RpgFicha.hp_max() and eu.mp <= RpgFicha.mp_max() and eu.est <= RpgFicha.est_max(), "vida, mana e estamina nos novos limites")
	ok(int(JSON.parse_string(FileAccess.get_file_as_string(RpgFicha.arquivo)).pontos) == 71, "já está salvo")
	ok(RpgFicha.custo_respec() == 600, "a próxima custa 100 + nível x 25", RpgFicha.custo_respec())
	RpgFicha.d.atr.FOR = 20
	RpgFicha.d.ouro = 599
	ok(not c.redistribuir(), "sem ouro não redistribui")
	RpgFicha.d.ouro = 600
	ok(c.redistribuir() and int(RpgFicha.d.ouro) == 0, "cobra o preço")
	jogo.painel.fechar()
	# ícones
	var faltam := RpgRegras.SKILLS.keys().filter(func(s): return RpgVisual.icone_skill(s) == null or RpgVisual.icone_skill(s).get_size() != Vector2(24, 24))
	ok(RpgRegras.SKILLS.size() == 25 and faltam.is_empty(), "25 ícones de habilidade", faltam)
	ok(RpgVisual.icone_skill("nao_existe") == null, "sem arquivo, usa o desenho antigo")
	# volumes
	var i_sfx := AudioServer.get_bus_index("SFX")
	var i_mus := AudioServer.get_bus_index("Musica")
	ok(i_sfx > 0 and i_mus > 0 and AudioServer.get_bus_index("Ambiente") > 0, "canais de áudio criados")
	var caixa := VBoxContainer.new()
	add_child(caixa)
	var barras := RpgVisual.volumes(caixa)
	var db := AudioServer.get_bus_volume_db(i_sfx)
	barras.vol_musica.value = 0
	ok(AudioServer.is_bus_mute(i_mus) and AudioServer.get_bus_volume_db(i_sfx) == db, "cada barra mexe só no próprio canal")
	barras.vol_musica.value = 70
	ok(not AudioServer.is_bus_mute(i_mus), "a música volta")
	caixa.queue_free()
	Progresso.dados.som = false
	Som.aplicar_volumes()
	ok(AudioServer.is_bus_mute(0), "Som desligado cala tudo")
	Progresso.dados.som = true
	Som.aplicar_volumes()
	# variação
	var tons := {}
	for i in 8:
		Som._ultimo.clear()
		Som.tocar("golpe")
		tons[snappedf(Som._tocadores[Som._vez].pitch_scale, 0.001)] = true
	ok(tons.size() > 4, "o golpe muda de tom", tons.keys())
	# música por lugar e por chefe
	for q in [[RpgChao.FOGUEIRA + Vector2(0, 90), "acampamento"], [Vector2(2000, 900), "floresta"], [Vector2(3600, 900), "mata"], [Vector2(5200, 900), "ruinas"], [Vector2(7200, 900), "morte"]]:
		eu.position = q[0]
		await esperar(0.35)
		ok(Som.musica_atual() == q[1], "música: " + q[1], Som.musica_atual())
	ok(Som._alvo.eco > 0.5 and Som._alvo.fogo == 0.0, "eco no Reino da Morte, sem fogueira")
	eu.position = Vector2(RpgChao.RIO1 + 60, 500)
	await esperar(0.35)
	ok(Som._alvo.agua > 0.5, "água perto do rio", Som._alvo.agua)
	eu.position = RpgChao.FOGUEIRA + Vector2(0, 60)
	await esperar(0.35)
	ok(Som._alvo.fogo > 0.5, "brasas perto da fogueira", Som._alvo.fogo)
	eu.position = RpgChao.ARENA + Vector2(0, 170)
	c.pedir_eco.rpc_id(1, 20, "kaelen")
	await esperar(0.4)
	ok(Som.musica_atual() == "kaelen", "música do chefe", Som.musica_atual())
	limpar_inimigos()
	await ate(func(): return Som._fazendo.is_empty() and Som._mus[Som._ativo].playing and Som._nomes[Som._ativo] == Som.musica_atual(), 25.0)
	ok(Som._mus[Som._ativo].playing and Som._nomes[Som._ativo] == Som.musica_atual(), "a música gerada está tocando", Som._nomes)
	await ate(func(): return Som._forca[1 - Som._ativo] == 0.0 and Som._forca[Som._ativo] == 1.0, 5.0)
	ok(Som._forca[Som._ativo] == 1.0 and Som._nomes[1 - Som._ativo] == "", "a anterior sumiu aos poucos")
	# no Android, repetir sem sobra no fim fecha o jogo (godotengine/godot#124849)
	for nome in Som.TRILHAS.keys() + Som.AMBIENTES:
		Som._preparar("musica" if Som.TRILHAS.has(nome) else "ambiente", nome)
	await ate(func(): return Som._fazendo.is_empty(), 25.0)
	var sem_sobra := []
	for nome in Som._fundos:
		var w := Som._fundos[nome] as AudioStreamWAV
		if w and (w.data.size() / 2 <= w.loop_end or w.data.decode_s16(w.loop_end * 2) != w.data.decode_s16(0)):
			sem_sobra.append(nome)
	ok(Som._fundos.size() == 13 and sem_sobra.is_empty(), "todo som que repete tem sobra no fim", sem_sobra)
	Som.notification(NOTIFICATION_APPLICATION_PAUSED)
	ok(Som._mus[Som._ativo].stream_paused, "minimizar pausa a música")
	Som.notification(NOTIFICATION_APPLICATION_RESUMED)
	ok(not Som._mus[Som._ativo].stream_paused, "e voltar continua")


func _clicar(texto: String, onde: Node = null) -> void:
	for b: Button in (onde if onde else jogo.painel._corpo).find_children("*", "Button", true, false):
		if b.text.begins_with(texto):
			b.pressed.emit()
			await esperar(0.05)
			return
	print("não achei o botão ", texto)


## Gera cada música e som de fundo: mede o tempo e o volume, e grava em .wav para ouvir.
func ouvir() -> void:
	for nome in Som.TRILHAS.keys() + Som.AMBIENTES:
		var t := Time.get_ticks_msec()
		var b: PackedFloat32Array = Som.compor(Som.TRILHAS[nome]) if Som.TRILHAS.has(nome) else Som.criar_ambiente(nome)
		t = Time.get_ticks_msec() - t
		var pico := 0.0
		var soma := 0.0
		for v in b:
			pico = maxf(pico, absf(v))
			soma += v * v
		ok(pico < 1.0 and pico > 0.05, nome, "%.1fs, pico %.2f, média %.3f, emenda %.3f, gerado em %d ms" % [b.size() / float(Som.TAXA_FUNDO), pico, sqrt(soma / b.size()), absf(b[0] - b[-1]), t])
		Som._wav(b, Som.TAXA_FUNDO, false).save_to_wav("user://som_%s.wav" % nome)


# ------------------------------------------------------------ troca (rodar trocar_a e trocar_b juntos)

func _tem(uid: String) -> bool:
	return not RpgFicha.item(uid).is_empty()


func trocar_a() -> void:
	RpgFicha.d.nome = "Host"
	RpgFicha.d.ouro = 100
	jogo.hospedar()
	limpar_host()
	await ate(func(): return c.jogadores.size() == 2, 20.0)
	var id: int = c.jogadores.keys().filter(func(k): return k != 1)[0]
	var t := c.trocas
	var solto: Dictionary = RpgFicha.d.itens[3]
	t.pedir(id)
	await ate(func(): return not t.ocupado(id), 6.0)
	ok(t.atual.is_empty() and not t.ocupado(id), "o amigo recusou o convite")
	t.pedir(id, solto)
	await ate(func(): return not t.atual.is_empty() and t.atual.versao >= 1, 6.0)
	ok(jogo.painel.aba == "troca" and t.atual.minha.itens.size() == 1, "a janela abriu com o item arrastado")
	t.por_ou_tirar(RpgFicha.arma(0))
	ok(t.atual.minha.itens.size() == 1, "item em uso não entra")
	RpgFicha.d.itens[4].trancado = true
	t.por_ou_tirar(RpgFicha.d.itens[4])
	ok(t.atual.minha.itens.size() == 1, "item trancado não entra")
	RpgFicha.d.itens[4].erase("trancado")
	t.por_ouro(999)
	ok(int(t.atual.minha.ouro) == 100, "não oferece mais ouro do que tem", t.atual.minha.ouro)
	t.por_ouro(30)
	await ate(func(): return t.atual.dele.itens.size() == 1, 6.0)
	ok(t.atual.dele.itens.size() == 1, "vejo a oferta do amigo na hora")
	t.confirmar(true)
	ok(t.atual.ok == [true, false], "confirmei", t.atual.ok)
	await ate(func(): return int(t.atual.dele.ouro) == 5, 6.0)
	ok(t.atual.ok == [false, false], "ele mudou a oferta: a minha confirmação caiu", t.atual.ok)
	var velha: int = t.atual.versao
	t.confirmar_troca.rpc_id(1, t.atual.n, velha - 1, true)
	ok(t.atual.ok == [false, false], "confirmar uma versão antiga não vale")
	var dele: Dictionary = t.atual.dele.itens[0]
	t.confirmar(true)
	await ate(func(): return t.atual.is_empty(), 8.0)
	ok(not _tem(solto.uid) and _tem(dele.uid) and int(RpgFicha.d.ouro) == 75, "troca concluída: item e ouro certos", RpgFicha.d.ouro)
	ok(jogo.painel.aba == "" and not c.travado, "a janela fechou")
	var salvo: String = FileAccess.get_file_as_string(RpgFicha.arquivo)
	ok(salvo.contains(dele.uid) and not salvo.contains(solto.uid), "já está salvo")
	# o amigo cancela
	var outro: Dictionary = RpgFicha.d.itens[3]
	var n: int = RpgFicha.d.itens.size()
	await esperar(0.5)
	t.pedir(id, outro)
	await ate(func(): return not t.atual.is_empty() and t.atual.versao >= 1, 6.0)
	t.confirmar(true)
	await ate(func(): return t.atual.is_empty(), 6.0)
	ok(_tem(outro.uid) and RpgFicha.d.itens.size() == n and jogo.painel.aba == "", "cancelar não muda nada")
	# o amigo cai no meio da conclusão, duas vezes: a primeira não vale, a segunda sim
	for valeu in [false, true]:
		await esperar(0.5)
		id = c.jogadores.keys().filter(func(k): return k != 1)[0]
		t.pedir(id, outro)
		await ate(func(): return not t.atual.is_empty() and t.atual.versao >= 1 and t.atual.dele.itens.size() == 1, 8.0)
		var num: String = t.atual.n
		t.confirmar(true)
		await ate(func(): return c.jogadores.size() == 1, 10.0)
		await esperar(0.1)
		ok(t.atual.is_empty() and _tem(outro.uid) and RpgFicha.d.troca.is_empty(), "ele caiu: fiquei com o meu item")
		if valeu:
			RpgFicha.d.trocas.append(num) # como se o host já tivesse concluído quando ele caiu
		await ate(func(): return c.jogadores.size() == 2, 15.0)
	await ate(func(): return c.jogadores.size() == 1, 10.0)


func trocar_b() -> void:
	RpgFicha.d.nome = "Amigo"
	RpgFicha.d.ouro = 50
	for it in RpgFicha.d.itens: # no teste os dois sorteiam os mesmos números
		var novo := "b_" + str(it.uid)
		for i in 3:
			if RpgFicha.d.loadout[i] == it.uid:
				RpgFicha.d.loadout[i] = novo
		for k in RpgFicha.d.equip:
			if RpgFicha.d.equip[k] == it.uid:
				RpgFicha.d.equip[k] = novo
		it.uid = novo
	await esperar(1.5)
	jogo.entrar("127.0.0.1")
	await ate(func(): return jogo.campo != null and jogo.campo.eu != null, 15.0)
	var t := c.trocas
	await ate(func(): return t._convite != "", 8.0)
	ok(jogo.painel._perguntando(), "recebi o convite de troca")
	jogo.painel.voltar()
	ok(t._convite == "", "Voltar recusa")
	await ate(func(): return t._convite != "", 8.0)
	await _clicar("Aceitar", jogo.painel._convite)
	await ate(func(): return not t.atual.is_empty() and int(t.atual.dele.ouro) == 30, 8.0)
	ok(jogo.painel.aba == "troca" and t.atual.dele.itens.size() == 1, "vejo a oferta do host")
	var recebo: Dictionary = t.atual.dele.itens[0]
	var meu: Dictionary = RpgFicha.d.itens[3]
	t.por_ou_tirar(meu)
	await ate(func(): return t.atual.ok[1], 8.0)
	t.por_ouro(5)
	await ate(func(): return t.atual.ok[1] and int(t.atual.minha.ouro) == 5, 8.0)
	ok(not t.atual.ok[0] and int(t.atual.minha.ouro) == 5, "o host confirmou de novo a oferta nova")
	await _clicar("Confirmar")
	await ate(func(): return t.atual.is_empty(), 8.0)
	ok(_tem(recebo.uid) and not _tem(meu.uid) and int(RpgFicha.d.ouro) == 75, "recebi o item e o ouro", RpgFicha.d.ouro)
	ok(RpgFicha.d.troca.is_empty(), "nada ficou na reserva")
	await ate(func(): return t._convite != "", 8.0)
	await _clicar("Aceitar", jogo.painel._convite)
	await ate(func(): return not t.atual.is_empty() and t.atual.ok[1], 8.0)
	jogo.painel.fechar() # Esc, Tab, Voltar e Fechar passam por aqui
	await ate(func(): return t.atual.is_empty(), 5.0)
	ok(t.atual.is_empty(), "fechar a janela cancela a troca")
	meu = RpgFicha.d.itens[2 if not RpgFicha.equipado(RpgFicha.d.itens[2].uid) else 3]
	if RpgFicha.equipado(meu.uid):
		meu = RpgFicha.d.itens.filter(func(i): return RpgFicha.pode_descartar(i))[0]
	for valeu in [false, true]:
		meu = RpgFicha.item(meu.uid)
		await ate(func(): return t._convite != "", 10.0)
		await _clicar("Aceitar", jogo.painel._convite)
		await ate(func(): return not t.atual.is_empty() and t.atual.dele.itens.size() == 1, 8.0)
		t.por_ou_tirar(meu)
		await ate(func(): return t.atual.ok[1], 8.0)
		recebo = t.atual.dele.itens[0]
		ok(t._reservar() == "" and not _tem(meu.uid), "meu item foi para a reserva")
		Rede.sair() # caiu antes de saber o resultado
		jogo.mostrar_menu("")
		RpgFicha.carregar() # como abrir o jogo de novo
		ok(RpgFicha.d.troca.get("dou", []).size() == 1, "a reserva está salva no aparelho")
		await esperar(0.8)
		jogo.entrar("127.0.0.1")
		await ate(func(): return jogo.campo != null and jogo.campo.eu != null and RpgFicha.d.troca.is_empty(), 15.0)
		t = c.trocas
		if valeu:
			ok(not _tem(meu.uid) and _tem(recebo.uid), "a troca valia: recebi o item ao voltar")
		else:
			ok(_tem(meu.uid) and not _tem(recebo.uid), "a troca não valia: meu item voltou")
	await esperar(0.5)
	Rede.sair()


# ------------------------------------------------------------ duelo em times (rodar time1, time2, time3 e time4 juntos)

func time1() -> void: await _time(1)
func time2() -> void: await _time(2)
func time3() -> void: await _time(3)
func time4() -> void: await _time(4)


func _j(n: int) -> RpgJogador:
	for j: RpgJogador in c.jogadores.values():
		if (RpgFicha.d.nome if j == eu else j.nome) == "J%d" % n:
			return j
	return null


func _comecou(n: int) -> bool:
	return c.duelo.get("n", 0) >= n and c.duelo.espera <= 0.0


func _time(eu_sou: int) -> void:
	RpgFicha.d.nome = "J%d" % eu_sou
	RpgFicha.d.ouro = 321
	if eu_sou == 1:
		jogo.hospedar()
		limpar_host()
	else:
		await esperar(1.0 + eu_sou * 0.3)
		jogo.entrar("127.0.0.1")
		await ate(func(): return jogo.campo != null and jogo.campo.eu != null, 15.0)
	var convites := [0]
	c.convite.connect(func(_a, _b, _c): convites[0] += 1)
	await ate(func(): return c.jogadores.size() == 4, 20.0)
	ok(c.jogadores.size() == 4, "quatro no mundo")
	await esperar(0.5)
	eu.hp = 200.0
	eu.fora_combate = -99.0
	var times := []
	if eu_sou == 1:
		times = [[_j(1).id, _j(2).id], [_j(3).id, _j(4).id]]
		c.duelos.pedir([[_j(1).id, _j(1).id], [_j(3).id]], true)
		ok(c.duelos._proposta.is_empty(), "time repetido não vale")
		c.duelos.pedir(times, true)
		await ate(func(): return c.duelos._proposta.is_empty(), 6.0)
		ok(c.duelo.is_empty(), "um recusou: não tem duelo")
		await esperar(0.3)
		jogo.painel.abrir("grupo") # agora pela tela
		await esperar(0.1)
		var iguais: bool = jogo.painel._times.values().count(0) == 2 and jogo.painel._times.values().count(1) == 2
		ok(iguais, "a aba Grupo já separa 2 contra 2", jogo.painel._times)
		for k in 4:
			jogo.painel._times[_j(k + 1).id] = 0 if k < 2 else 1
		jogo.painel.refazer()
		await _clicar("2 contra 2 nivelado")
	else:
		await ate(func(): return convites[0] == 1, 8.0)
		ok(convites[0] == 1 and c.texto_times().contains("Time A: "), "convite mostra os times", c.texto_times().replace("\n", " | "))
		if eu_sou == 4:
			jogo.painel.voltar()
		await ate(func(): return convites[0] == 2, 8.0)
		await _clicar("Aceitar", jogo.painel._convite)
	await ate(func(): return not c.duelo.is_empty(), 10.0)
	ok(not c.duelo.is_empty() and eu.hp == 1350.0 and c.rivais().is_empty(), "duelo nivelado, com contagem antes de valer")
	await ate(func(): return _comecou(1), 6.0)
	await esperar(0.3)
	var parceiro := _j([0, 2, 1, 4, 3][eu_sou])
	ok(c.rivais().size() == 2 and c.aliado(parceiro.id) and not c.eh_rival(parceiro.id), "dois rivais e um parceiro")
	ok(eu.position.distance_to(parceiro.position) > 80.0 and (eu.position.x < RpgChao.ARENA.x) == (eu_sou < 3), "cada time do seu lado, sem nascer um sobre o outro")
	var perto_de := {"forma": "circulo", "p": parceiro.position, "d": Vector2.RIGHT, "r": 30.0}
	ok(not parceiro in c.alvos(perto_de), "não acerto o parceiro")
	var golpe := func(quem: RpgJogador, dano: float):
		c.mandar_golpe(quem, {"dano": dano / RpgRegras.DUELO_MULT, "pos": 0.0, "crit": false, "skill": ""})
	if eu_sou == 2: # tenta machucar o parceiro direto pela rede
		golpe.call(parceiro, 9999.0)
	await esperar(0.3)
	if eu_sou == 1:
		ok(eu.hp == 1350.0, "fogo amigo desligado", eu.hp)
		golpe.call(_j(3), 99999.0)
	await ate(func(): return not c.duelo.is_empty() and _j(3).id in c.duelo.caidos, 5.0)
	ok(_j(3).id in c.duelo.caidos and not c.duelo.is_empty(), "J3 caiu e a luta continua")
	if eu_sou == 1:
		ok(not c.duelos.posso_levantar(_j(3).id), "rival não levanta rival")
	if eu_sou == 4:
		eu.position = _j(3).position + Vector2(30, 0)
		c.segura_fixo.falar = true
	await ate(func(): return not c.duelo.is_empty() and c.duelo.caidos.is_empty(), 7.0)
	c.segura_fixo.falar = false
	ok(c.duelo.caidos.is_empty() and _j(3).id in c.duelo.levantados, "o parceiro levantou J3")
	await esperar(0.4)
	if eu_sou == 3:
		ok(not eu.caido and absf(eu.hp - 540.0) < 45.0, "voltei com 40% da vida", roundi(eu.hp))
	await esperar(1.4) # passa a proteção de quem levantou
	if eu_sou == 1:
		golpe.call(_j(3), 99999.0)
	await ate(func(): return not c.duelo.is_empty() and _j(3).id in c.duelo.caidos, 5.0)
	if eu_sou == 4:
		ok(not c.duelos.posso_levantar(_j(3).id), "só dá para levantar uma vez")
	await esperar(0.5)
	if eu_sou == 2:
		golpe.call(_j(4), 99999.0)
	await ate(func(): return c.duelo.is_empty(), 6.0)
	var r := c.duelos.resumo
	ok(c.duelo.is_empty() and r.get("venc", -9) == 0 and r.titulo == ("VITÓRIA" if eu_sou < 3 else "DERROTA"), "o time A venceu", r.get("texto", ""))
	ok(r.dano.get(_j(1).id, 0.0) > 1000.0 and r.dano.get(_j(2).id, 0.0) > 1000.0, "o resumo conta o dano", r.dano.values().map(func(v): return roundi(v)))
	ok(not eu.caido and absf(eu.hp - 200.0) < 1.0 and int(RpgFicha.d.ouro) == 321 and not RpgFicha.nivelado, "a vida de antes voltou, e ninguém perdeu nada", roundi(eu.hp))
	# segunda luta: J4 perde a conexão no meio
	await esperar(0.5)
	if eu_sou == 1:
		c.duelos.pedir(times, false)
	else:
		await ate(func(): return convites[0] == 3, 8.0)
		await _clicar("Aceitar", jogo.painel._convite)
	await ate(func(): return _comecou(3), 10.0)
	ok(_comecou(3), "segunda luta, livre")
	if eu_sou == 4:
		await esperar(0.3)
		Rede.sair()
		jogo.mostrar_menu("")
		ok(not RpgFicha.nivelado and RpgFicha.d.itens.size() > 5, "saí da luta sem perder nada")
		return
	await ate(func(): return c.jogadores.size() == 3, 6.0)
	await esperar(0.3)
	ok(not c.duelo.is_empty() and c.duelo.caidos.size() == 1, "J4 saiu e a luta continua 2 contra 1")
	if eu_sou == 3:
		c.duelos.desistir()
	await ate(func(): return c.duelo.is_empty(), 6.0)
	ok(c.duelo.is_empty() and c.duelos.resumo.texto.contains("J4 saiu") and c.duelistas.is_empty(), "desistir encerra", c.duelos.resumo.get("texto", ""))
	await esperar(0.5 if eu_sou > 1 else 1.5)
	Rede.sair()


# ------------------------------------------------------------ fotos das telas novas (com janela)

func fotos_seis() -> void:
	await _fotos_seis("p")


func dedos_seis() -> void:
	await _fotos_seis("t")


func _fotos_seis(x: String) -> void:
	forte(30)
	RpgFicha.d.ouro = 2500
	jogo.tela._abrir_janela("OPÇÕES", "", true)
	await esperar(0.3)
	await foto(x + "_inicial")
	jogo.jogar_sozinho()
	await esperar(0.3)
	limpar_inimigos()
	for i in 3:
		var j := c._criar_jogador(50 + i, false, ["Mariana", "Pedro", "Lucas"][i], ["lanceira", "cavaleira", "bruto"][i])
		j.hp_max = 1350.0
		j.hp = [900.0, 1200.0, 0.0][i]
		j.position = RpgChao.ARENA + [Vector2(-150, 60), Vector2(150, -60), Vector2(150, 60)][i]
		j.destino = j.position
	eu.position = RpgChao.ARENA + Vector2(-150, -60)
	var p := jogo.painel
	var livre := get_viewport().get_visible_rect().grow(1)
	for a in ["personagem", "habilidades", "opcoes", "grupo", "treinador", "mochila"]:
		p.abrir(a)
		await esperar(0.15)
		ok(livre.encloses(p._janela.get_global_rect()), a + " cabe na tela", p._janela.get_global_rect())
		await foto("%s_%s" % [x, a])
	p.abrir("treinador")
	RpgFicha.d.respecs = 1
	p.refazer()
	await _clicar("Redistribuir")
	await esperar(0.1)
	await foto(x + "_pergunta")
	p.voltar()
	p.fechar()
	c.trocas.troca_abriu("x", "Mariana")
	var livres: Array = RpgFicha.d.itens.filter(func(i): return RpgFicha.pode_descartar(i))
	c.trocas.troca_estado("x", 3, {"itens": livres.slice(0, 2).map(RpgTrocas._limpo), "ouro": 150},
		{"itens": [RpgRegras.nova_arma("espada", "cristal", "nucleo_furia", "couro"), RpgRegras.nova_armadura("peito", "pesada", 20, 3)], "ouro": 40}, [false, true])
	p._ver = c.trocas.atual.dele.itens[0]
	p.refazer()
	await esperar(0.15)
	ok(livre.encloses(p._janela.get_global_rect()), "troca cabe na tela", p._janela.get_global_rect())
	await foto(x + "_troca")
	c.trocas._acabou("x")
	ok(p.aba == "", "a janela de troca fecha sozinha")
	c.jogadores[52].caido = true
	c.duelistas = {1: 0, 50: 0, 51: 1, 52: 1}
	c.duelo = {"n": 9, "times": [[1, 50], [51, 52]], "meu": 0, "nivelado": true, "espera": 0.0, "t": 47.0, "caidos": [52], "levantados": [52], "antes": [100.0, 50.0, 50.0], "nomes": {1: "Rodrigo", 50: "Mariana", 51: "Pedro", 52: "Lucas"}}
	c.faixa[1] = 0.0
	await esperar(0.5)
	await foto(x + "_duelo")
	c.duelos._atual = {"n": 9, "times": c.duelo.times, "nomes": c.duelo.nomes}
	c.duelos.duelo_acabou(9, 0, 83.0, {1: 1840.0, 50: 1204.0, 51: 990.0, 52: 655.0}, {1: 4.0, 51: 2.0}, "")
	await esperar(0.5)
	await foto(x + "_resumo")


# ------------------------------------------------------------ lutas inteiras contra os chefes
# Um robô anda, desvia, apara, usa habilidades e poções como uma pessoa. Rode com --fixed-fps 60 para acelerar
# e com --semente=N para sortear outra luta.

func luta_guardiao() -> void: await _chefe("guardiao")
func luta_kaelen() -> void: await _chefe("kaelen")
func luta_mordekaiser() -> void: await _chefe("mordekaiser")
func dedos_guardiao() -> void: await _chefe("guardiao")
func dedos_kaelen() -> void: await _chefe("kaelen")
func dedos_mordekaiser() -> void: await _chefe("mordekaiser")


func _pronto_para(tipo: String) -> void:
	var n := 10 if tipo == "guardiao" else 30
	forte(n)
	for k in RpgFicha.d.maestria:
		RpgFicha.d.maestria[k].nivel = 10 if n == 10 else 25
	for k in RpgFicha.d.atr:
		RpgFicha.d.atr[k] = 10
	RpgFicha.d.atr.FOR = 30 if n == 10 else 70
	RpgFicha.d.atr.VIT = 35 if n == 10 else 65
	RpgFicha.d.atr.DES = 10 if n == 10 else 40
	var tipos := ["espada", "adagas", "arco"]
	for i in 3:
		var a := RpgRegras.nova_arma(tipos[i], "osso" if n == 10 else "ferro", "nenhum", "couro") if RpgRegras.MATERIAIS.has("nenhum") else RpgRegras.nova_arma(tipos[i], "osso" if n == 10 else "ferro", RpgFicha.d.itens[0].nucleo, "couro")
		RpgFicha.d.itens.append(a)
		RpgFicha.d.loadout[i] = a.uid
	for k in RpgFicha.d.pocoes:
		RpgFicha.d.pocoes[k] = 12


func _chefe_vivo(tipo: String) -> RpgInimigo:
	for e: RpgInimigo in c.inimigos.values():
		if e.tipo == tipo and not e.morto:
			return e
	return null


## Leva o jogador até o chefe do jeito normal do jogo.
func _chegar(tipo: String) -> RpgInimigo:
	eu.encher()
	match tipo:
		"guardiao": eu.position = RpgChao.GUARDIAO + Vector2(-620, 0)
		"mordekaiser": eu.position = RpgChao.TRONO + Vector2(-480, 0)
		"kaelen":
			c.hora = 5.0
			eu.position = RpgChao.ALTAR + Vector2(0, 70)
			await esperar(0.1)
			ok(c.perto.get("k", "") == "altar", "o altar chama de madrugada", c.perto)
			c.interagir()
			await esperar(0.1)
	return _chefe_vivo(tipo)


## Um quadro do robô. habil = chance de reagir direito a cada golpe.
func _jogar(b: RpgInimigo, habil: float, lembra: Dictionary) -> void:
	var v := b.position - eu.position
	c.mira_fixa = v if v.length() > 4.0 else Vector2.DOWN
	c.andar_fixo = Vector2.ZERO
	if eu.hp < eu.hp_max * 0.45:
		eu.apertou("pocao1")
	if eu.est < 25.0:
		eu.apertou("pocao3")
	var foge := Vector2.ZERO
	for g in c.golpes:
		var falta: float = g.aviso - g.t
		var pega: bool = RpgGolpe.dentro(eu.position, eu.raio, g) or g.forma == "proj"
		if not pega or falta > 0.6:
			continue
		if not lembra.has(g.n):
			lembra[g.n] = randf() < habil
		if not lembra[g.n]:
			continue
		if g.get("parry", true) and g.forma != "proj":
			if falta < 0.09:
				eu.apertou("parry")
			elif falta < 0.35:
				return # segura os ataques para poder aparar
		else:
			foge = (eu.position - g.p).normalized() if g.forma == "circulo" else g.d.orthogonal()
			if foge == Vector2.ZERO:
				foge = Vector2.LEFT
			if falta < 0.12:
				c.andar_fixo = foge
				eu.apertou("esquiva")
	for t in c.tiros:
		if t.has("inimigo") and t.p.distance_to(eu.position) < 70.0 and randf() < habil * 0.2:
			eu.apertou("parry")
	if foge != Vector2.ZERO:
		c.andar_fixo = foge
		return
	if v.length() > b.raio + 52.0:
		c.andar_fixo = v
	elif b.espelho <= 0.0:
		for s in ["skill3", "skill2", "skill1"]:
			eu.apertou(s)
		eu.apertou("atacar")


## Luta até alguém cair. Devolve o que aconteceu e confere o que nunca pode dar errado.
func _lutar(b: RpgInimigo, habil: float, limite := 420.0) -> Dictionary:
	var r := {"fim": "tempo", "t": 0.0, "ataques": {}, "fases": [1], "parado": 0.0, "fora": 0.0, "musica": {}, "golpes": 0}
	var lembra := {}
	var sem_atacar := 0.0
	var id := b.id
	var tipo := b.tipo
	var total := 0
	while r.t < limite:
		await get_tree().process_frame
		var d := get_process_delta_time()
		r.t += d
		if not is_instance_valid(b) or not c.inimigos.has(id):
			r.fim = "venci" if not eu.caido else "sumiu"
			break
		if eu.caido:
			r.fim = "perdi"
			break
		r.vida = b.hp / b.hp_max
		if b.fase != r.fases[-1]:
			r.fases.append(b.fase)
		if b.nome_ataque != "":
			r.ataques[b.nome_ataque] = true
		var tonto := b.atordoado > 0.0 or b.espelho > 0.0
		sem_atacar = 0.0 if b.atacando() or tonto or b.alvo == null else sem_atacar + d
		r.parado = maxf(r.parado, sem_atacar)
		if not b.position.is_finite() or not Rect2(Vector2.ZERO, RpgChao.TAM).has_point(b.position):
			r.fora += d
		if c.andar(b.position, b.position, b.raio).distance_to(b.position) > 12.0 and not b.atacando():
			r.fora += d
		total = maxi(total, c.golpes.size() + c.tiros.size())
		if r.t > 2.0:
			r.musica[Som.musica_atual()] = true
		_jogar(b, habil, lembra)
	c.andar_fixo = Vector2.ZERO
	r.golpes = total
	r.tipo = tipo
	return r


func _resumo_luta(r: Dictionary) -> String:
	return "%s em %.0fs, vida do chefe %d%%, fases %s, ataques %s, parries %d, dano levado %d, maior pausa %.1fs, preso %.1fs, golpes juntos %d, música %s" % [r.fim, r.t, roundi(r.get("vida", 0.0) * 100.0), r.fases, r.ataques.keys(), c.luta.parries, roundi(c.luta.recebido), r.parado, r.fora, r.golpes, r.musica.keys()]


func _chefe(tipo: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--semente="):
			seed(int(a.trim_prefix("--semente=")))
	_pronto_para(tipo)
	if tipo != "guardiao":
		RpgFicha.d.mundo.guardiao = true
	jogo.jogar_sozinho()
	await esperar(0.3)
	# 1) perder: o robô não reage a nada
	var b := await _chegar(tipo)
	ok(b != null, "o chefe está lá")
	if b == null:
		return
	var id := b.id
	RpgFicha.d.pocoes.hp = 0
	var r := await _lutar(b, 0.0)
	if r.fim != "perdi": # venceu sem se defender: fraco demais para a derrota aparecer
		print("[%s] sem defesa: %s" % [parte, _resumo_luta(r)])
	else:
		ok(true, "sem se defender, perde", _resumo_luta(r))
		await ate(func(): return not eu.caido, 6.0)
		ok(not eu.caido and eu.position.distance_to(RpgChao.FOGUEIRA) < 200.0 and eu.hp == eu.hp_max, "acorda no acampamento com vida cheia")
		await esperar(3.0)
		if tipo == "kaelen":
			ok(not c.inimigos.has(id) and not is_instance_valid(c.chefe), "Kaelen vai embora")
		else:
			b = _chefe_vivo(tipo)
			ok(b != null and b.id == id and b.hp == b.hp_max and b.fase == 1 and b.position.distance_to(b.origem) < 120.0 and not b.atacando(), "o chefe volta ao começo", [b.hp, b.fase, b.position.distance_to(b.origem)] if b else [])
	ok(c.golpes.is_empty() and Engine.time_scale == 1.0, "nada ficou para trás", [c.golpes.size(), Engine.time_scale])
	# 2) vencer, com novas tentativas. Sem os monstros em volta, para contar só o chefe
	for e: RpgInimigo in c.inimigos.values():
		if not e.chefe():
			c.inimigos.erase(e.id)
			e.queue_free()
	c._vagas = []
	RpgFicha.d.pocoes.hp = 12
	var antes := {"abates": int(RpgFicha.d.abates), "itens": RpgFicha.d.itens.size(), "xp": int(RpgFicha.d.xp), "nivel": int(RpgFicha.d.nivel)}
	for vez in 6:
		b = await _chegar(tipo)
		if b == null:
			ok(false, "o chefe voltou para outra tentativa")
			return
		ok(b.hp == b.hp_max and b.fase == 1, "tentativa %d começa do zero" % (vez + 1))
		r = await _lutar(b, 0.85)
		print("[%s] tentativa %d: %s" % [parte, vez + 1, _resumo_luta(r)])
		ok(r.fora < 0.5, "o chefe não fica preso nem sai do mapa", r.fora)
		ok(r.parado < 9.0, "o chefe não para de lutar", r.parado)
		ok(r.musica.keys() == [tipo], "música do chefe a luta toda", r.musica.keys())
		if r.fim != "perdi":
			break
		await ate(func(): return not eu.caido, 6.0)
		await esperar(3.0)
		RpgFicha.d.pocoes.hp = 12
	ok(r.fim == "venci", "venci a luta", r.fim)
	if r.fim != "venci":
		return
	if tipo != "guardiao":
		ok(r.fases == [1, 2, 3], "passou pelas três fases", r.fases)
	await esperar(0.3)
	ok(int(RpgFicha.d.abates) == antes.abates + 1 and (int(RpgFicha.d.xp) > antes.xp or int(RpgFicha.d.nivel) > antes.nivel), "ganhei experiência, uma vez só")
	ok(RpgFicha.tem_titulo({"guardiao": "guardiao", "kaelen": "desbravador", "mordekaiser": "ferro"}[tipo]), "ganhei o título")
	ok(FileAccess.get_file_as_string(RpgFicha.arquivo).contains('"abates":%d' % (antes.abates + 1)) or FileAccess.get_file_as_string(RpgFicha.arquivo).contains('"abates": %d' % (antes.abates + 1)), "a vitória já está salva")
	ok(c.golpes.is_empty() and Engine.time_scale == 1.0 and not eu.caido, "a luta terminou limpa")
	await esperar(1.0)
	ok(Som.musica_atual() != tipo, "a música volta à da região", Som.musica_atual())
	if tipo == "guardiao":
		eu.position = Vector2(RpgChao.PORTAO - 120.0, RpgChao.caminho_y(RpgChao.PORTAO))
		c.andar_fixo = Vector2.RIGHT
		await ate(func(): return eu.position.x > RpgChao.PORTAO + 80.0, 5.0)
		c.andar_fixo = Vector2.ZERO
		ok(eu.position.x > RpgChao.PORTAO + 80.0, "atravesso o portão andando", roundi(eu.position.x))


## O eco da arena de treino: no nível do jogador e sem prêmio.
func luta_eco() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--semente="):
			seed(int(a.trim_prefix("--semente=")))
	_pronto_para("kaelen")
	jogo.jogar_sozinho()
	await esperar(0.3)
	for tipo in ["kaelen", "mordekaiser"]:
		eu.position = RpgChao.ARENA + Vector2(0, 170)
		eu.encher()
		RpgFicha.d.pocoes.hp = 12
		var n := int(RpgFicha.d.abates)
		c.pedir_eco.rpc_id(1, 20, tipo)
		await esperar(0.1)
		var b := c.chefe
		var r := await _lutar(b, 0.95)
		print("[%s] tentativa 1: eco %s %s" % [parte, tipo, _resumo_luta(r)])
		ok(r.fim == "venci" and r.fases == [1, 2, 3], "venci o eco de " + tipo, r.fim)
		ok(r.parado < 9.0 and r.fora < 0.5 and int(RpgFicha.d.abates) == n, "eco sem travar e sem prêmio", [r.parado, r.fora])
		await ate(func(): return not eu.caido, 6.0)
		await esperar(4.0)


## Dois jogadores contra o Guardião e o Mordekaiser (rodar chefe_a e chefe_b juntos).
func chefe_a() -> void: await _chefe_dupla(true)
func chefe_b() -> void: await _chefe_dupla(false)


func _chefe_dupla(host: bool) -> void:
	RpgFicha.d.nome = "A" if host else "B"
	_pronto_para("kaelen")
	if host:
		jogo.hospedar()
		c._vagas = c._vagas.filter(func(v): return v.tipo in ["guardiao", "mordekaiser"])
		for e: RpgInimigo in c.inimigos.values():
			if not e.chefe():
				c.inimigos.erase(e.id)
				e.queue_free()
	else:
		await esperar(1.5)
		jogo.entrar("127.0.0.1")
		await ate(func(): return jogo.campo != null and jogo.campo.eu != null, 15.0)
	await ate(func(): return c.jogadores.size() == 2, 15.0)
	await esperar(0.5)
	var outro: RpgJogador = c.jogadores.values().filter(func(j): return j != eu)[0]
	for tipo in ["guardiao", "mordekaiser"]:
		var b := _chefe_vivo(tipo)
		var um := RpgInimigo.new() # quanto ele teria contra uma pessoa só
		um.preparar(tipo, b.nivel, 1)
		var base := um.hp_max
		um.free()
		eu.encher()
		RpgFicha.d.pocoes.hp = 30
		eu.position = b.origem + Vector2(-300, 60 if host else -60)
		await ate(func(): return outro.position.distance_to(b.position) < 700.0, 5.0)
		await ate(func(): return b.hp_max > base * 1.5, 3.0)
		ok(is_equal_approx(b.hp_max, base * 1.8), tipo + ": mais vida contra dois jogadores", [roundi(b.hp_max), roundi(base * 1.8)])
		var id := b.id
		if not host and tipo == "mordekaiser": # caio de propósito, e o amigo me levanta no meio da luta
			await esperar(1.0)
			eu.levar_dano(99999.0)
			ok(eu.caido, "caí na luta")
			await ate(func(): return not eu.caido, 14.0)
			ok(not eu.caido and eu.position.distance_to(b.origem) < 1200.0, "o amigo me levantou no meio da luta")
		elif host and tipo == "mordekaiser":
			await ate(func(): return outro.caido, 5.0)
			var fim := Time.get_ticks_msec() + 12000
			while outro.caido and Time.get_ticks_msec() < fim:
				if eu.caido:
					eu.levantar(1.0)
				eu.hp = eu.hp_max
				eu.position = outro.position + Vector2(20, 0)
				c.segura_fixo.falar = true
				await get_tree().process_frame
			c.segura_fixo.falar = false
		var r := {}
		for vez in 8: # quem cai se levanta e volta, para a luta chegar ao fim
			r = await _lutar(b, 0.9, 40.0)
			if r.fim != "perdi":
				break
			await esperar(0.5)
			if eu.caido:
				eu.levantar(1.0)
			if not c.inimigos.has(id):
				r.fim = "venci"
				break
		print("[%s] tentativa 1: %s %s" % [parte, tipo, _resumo_luta(r)])
		ok(r.fim == "venci", "vencemos " + tipo, r.fim)
		await esperar(0.6)
		ok(RpgFicha.tem_titulo("guardiao" if tipo == "guardiao" else "ferro"), "os dois ganham o título de " + tipo)
		if tipo == "guardiao":
			ok(c.mundo.guardiao, "o portão abre para os dois")
		if eu.caido:
			eu.levantar(1.0)
	await esperar(1.0 if host else 0.3)
	Rede.sair()


## Os golpes de área grande são rápidos, mas ainda dá para sair: reage em 0,35 s, anda para fora e esquiva uma vez.
func escapar() -> void:
	_pronto_para("kaelen")
	jogo.jogar_sozinho()
	await esperar(0.2)
	limpar_inimigos()
	for q in [["kaelen", "pulso", 2], ["mordekaiser", "obliterar", 3], ["mordekaiser", "reino", 3]]:
		var livrou := 0
		for vez in 10:
			eu.position = RpgChao.ARENA + Vector2(0, 60)
			c.pedir_eco.rpc_id(1, 30, q[0])
			await esperar(0.05)
			var b := c.chefe
			b.position = RpgChao.ARENA
			b.fase = q[2]
			b.interromper(9.0)
			b.alvo = eu
			eu.encher()
			eu.invuln = 0.0
			eu.esquiva_t = 9.0
			c.golpes.clear()
			b.usar(q[1])
			await esperar(0.35)
			var g: Dictionary = b.aviso
			var sai: Vector2 = g.d.orthogonal() if g.forma == "linha" else (Vector2.from_angle(randf() * TAU) if q[1] == "reino" else Vector2.DOWN)
			while not b.passo.is_empty():
				c.andar_fixo = sai
				if c.golpes.any(func(x): return x.aviso - x.t < 0.1 and RpgGolpe.dentro(eu.position, eu.raio, x)):
					eu.apertou("esquiva")
				await get_tree().process_frame
			c.andar_fixo = Vector2.ZERO
			if eu.hp >= eu.hp_max:
				livrou += 1
			b.fila = []
			c.inimigo_sumiu(b.id)
			await esperar(0.6)
		ok(livrou >= 9, "dá para escapar: " + q[1], "%d de 10" % livrou)
