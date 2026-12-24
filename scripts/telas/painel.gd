class_name Painel
extends CanvasLayer
## A janela do jogo: build, Sword Skills, forja, títulos, lojas da vila e menu. O jogo não para enquanto ela está aberta.

signal sair_da_partida

const ABAS := [["status", "Build"], ["skills", "Sword Skills"], ["forja", "Armas e forja"], ["titulos", "Títulos"], ["menu", "Grupo e menu"]]

var mundo: Mundo
var aba := ""
var _raiz := CenterContainer.new()
var _corpo: VBoxContainer
var _rolagem := 0


func _ready() -> void:
	layer = 5
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = Estilo.tema()
	_raiz.visible = false
	add_child(_raiz)
	mundo.interagiu.connect(abrir)
	mundo.sala_mudou.connect(fechar)


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("menu"):
		if aba == "":
			abrir("menu")
		else:
			fechar()
	elif evento.is_action_pressed("painel"):
		if aba == "":
			abrir("status")
		else:
			fechar()


func abrir(qual: String) -> void:
	if qual != aba:
		_rolagem = 0
	aba = qual
	mundo.bloqueado = true
	_montar()


func fechar() -> void:
	aba = ""
	_raiz.visible = false
	mundo.bloqueado = false


func _montar() -> void:
	for no in _raiz.get_children():
		no.queue_free()
	_raiz.visible = true
	var janela := PanelContainer.new()
	janela.custom_minimum_size = Vector2(860, 560)
	_raiz.add_child(janela)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	janela.add_child(v)

	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 8)
	v.add_child(topo)
	for a in ABAS:
		var b := Estilo.botao(a[1], abrir.bind(a[0]))
		if a[0] == aba:
			b.add_theme_stylebox_override("normal", Estilo.caixa(Color(0.12, 0.34, 0.5), Estilo.DESTAQUE, 6, 9))
		topo.add_child(b)
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	topo.add_child(Estilo.botao("Fechar", fechar))

	var rolo := ScrollContainer.new()
	rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolo.custom_minimum_size.y = 470
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolo)
	_corpo = VBoxContainer.new()
	_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corpo.add_theme_constant_override("separation", 8)
	rolo.add_child(_corpo)
	call("_aba_" + aba)
	rolo.get_v_scroll_bar().value_changed.connect(func(valor): _rolagem = int(valor))
	var volta := _rolagem
	await get_tree().process_frame
	if is_instance_valid(rolo):
		rolo.scroll_vertical = volta


# ---------- Peças ----------
func _titulo(t: String) -> void:
	_corpo.add_child(Estilo.rotulo(t, 20, Color("ffe2ad")))


func _texto(t: String, cor := Estilo.APAGADO) -> void:
	_corpo.add_child(Estilo.rotulo(t, 14, cor, true))


## Linha com ícone, nome, descrição e botões
func _linha(icone: Texture2D, nome: String, desc: String, botoes: Array, destaque := false) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.11, 0.15, 0.26, 0.9), Estilo.DESTAQUE if destaque else Color("2a3654"), 6, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	if icone:
		h.add_child(Estilo.imagem(icone, 42))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Estilo.rotulo(nome, 16, Estilo.DESTAQUE if destaque else Color("eef3ff")))
	v.add_child(Estilo.rotulo(desc, 13, Color("b7c1d9"), true))
	h.add_child(v)
	for b: Button in botoes:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	_corpo.add_child(p)


func _fazer(acao: Callable) -> Callable:
	return func():
		acao.call()
		_montar()


# ---------- Abas ----------
func _aba_status() -> void:
	var c := Progresso.classe()
	var h := Progresso.heroi()
	var b := Progresso.build()
	_titulo("%s, nível %d" % [c.nome, h.nivel])
	_texto("Vida %d   |   Dano físico %d   |   Dano mágico %d   |   Recebe %d%% do dano   |   Crítico %d%%   |   Velocidade %d   |   Recarga %d%%" % [
		b.max_hp, roundi(b.dano * b.fisico * c.fisico), roundi(b.dano * b.magico), roundi(b.recebe * 100), roundi(b.crit * 100), roundi(b.vel), roundi(b.recarga * 100)], Color("cdd6ea"))
	_titulo("Pontos livres: %d" % h.pontos)
	for i in Classes.ATRIBUTOS.size():
		var a: Dictionary = Classes.ATRIBUTOS[i]
		var base := "%d + " % c.base[i] if i < 4 else ""
		_linha(Arte.icone(a.icone), "%s: %s%d" % [a.nome, base, h.attrs[i]], a.desc + " por ponto", [Estilo.botao("+1", _fazer(Progresso.gastar_ponto.bind(i)), h.pontos <= 0)])
	if mundo.na_vila():
		_corpo.add_child(Estilo.botao("Refazer a build e recuperar os pontos (%d de ouro)" % Progresso.custo_refazer(), _fazer(Progresso.refazer_pontos), Progresso.dados.ouro < Progresso.custo_refazer()))
	_titulo("Subclasse")
	if h.nivel < Classes.NIVEL_SUBCLASSE:
		_texto("Liberada no nível %d." % Classes.NIVEL_SUBCLASSE)
	else:
		if not mundo.na_vila():
			_texto("Só dá para trocar na vila.")
		for i in 3:
			var s: Dictionary = Classes.SUBCLASSES[i]
			_linha(Arte.icone("especial%d" % i), s.nome, s.desc, [Estilo.botao("Ativa" if h.sub == i else "Escolher", _fazer(func():
				h.sub = i
				Progresso.alterado()), h.sub == i or not mundo.na_vila())], h.sub == i)


func _aba_skills() -> void:
	_texto("Segure a tecla até o anel brilhar e solte: isso é a postura. Soltar logo no brilho dá +25% de dano (★). Depois do golpe vem a pausa, em que você fica parado. Quando a guarda do inimigo abre, um amigo que entrar com uma Sword Skill faz o SWITCH: dano dobrado, e você sai da pausa.", Color("cdd6ea"))
	for tipo in Armas.TIPOS:
		var atual: bool = Progresso.arma().tipo == tipo
		_titulo("%s: proficiência %d / %d%s" % [Armas.TIPOS[tipo].nome, Progresso.dados.prof[tipo], SwordSkills.PROFICIENCIA_MAX, "  (equipada)" if atual else ""])
		var levadas := Progresso.skills() if atual else []
		for id in SwordSkills.da_arma(tipo):
			var s: Dictionary = SwordSkills.LISTA[id]
			var livre := Progresso.liberada(id)
			var botoes := []
			if atual and livre:
				for i in Progresso.VAGAS_SKILL:
					botoes.append(Estilo.botao("QE"[i], _fazer(Progresso.levar_skill.bind(id, i)), i >= levadas.size() or levadas[i] == id))
			var numeros := "Mana %d, recarga %ds, postura %.1fs, pausa %.1fs" % [s.mana, roundi(s.cd), s.postura, s.pausa]
			_linha(Arte.icone(s.icone), s.nome if livre else "%s (libera com %d de proficiência)" % [s.nome, s.prof], s.desc + ". " + numeros, botoes, id in levadas)


func _custo(custo: Dictionary, ouro: int) -> String:
	var partes := ["%d/%d ouro" % [Progresso.dados.ouro, ouro]]
	for id in custo:
		partes.append("%d/%d %s" % [Progresso.dados.materiais.get(id, 0), custo[id], Armas.MATERIAIS[id]])
	return ", ".join(partes)


func _aba_forja() -> void:
	var tenho := []
	for id in Armas.MATERIAIS:
		if Progresso.dados.materiais.get(id, 0) > 0:
			tenho.append("%s %d" % [Armas.MATERIAIS[id], Progresso.dados.materiais[id]])
	_texto("Materiais: " + (", ".join(tenho) if tenho else "nenhum ainda. Eles caem dos monstros e dos baús"), Estilo.OURO)
	var na_vila := mundo.na_vila()
	if not na_vila:
		_texto("Fora da vila você só pode ver as armas.")
	for tipo in Armas.TIPOS:
		_titulo(Armas.TIPOS[tipo].nome)
		for id in Armas.LISTA:
			var a: Dictionary = Armas.LISTA[id]
			if a.tipo != tipo:
				continue
			var icone := Arte.icone({"espada": "especial2", "manopla": "fisico", "cajado": "cajado", "grimorio": "grimorio"}[tipo])
			var texto := "Dano x%.2f. %s." % [a.dano, a.desc]
			if not Progresso.dados.armas.has(id):
				_linha(icone, a.nome, texto + "\nForjar: " + _custo(a.custo, a.ouro), [Estilo.botao("Forjar", _fazer(func():
					if Progresso.forjar(id):
						Som.tocar("forja")), not na_vila or not Progresso.tem_materiais(a.custo, a.ouro))])
				continue
			var nivel: int = Progresso.dados.armas[id]
			var usando: bool = Progresso.heroi().arma == id
			var botoes := [Estilo.botao("Em uso" if usando else "Equipar", _fazer(Progresso.equipar.bind(id)), usando or not na_vila)]
			if nivel < Armas.MELHORIA_MAX:
				var custo := Armas.custo_melhoria(id, nivel)
				var ouro := Armas.ouro_melhoria(nivel)
				texto += "\nMelhorar para +%d (+8%% de dano): %s" % [nivel + 1, _custo(custo, ouro)]
				botoes.append(Estilo.botao("Melhorar", _fazer(func():
					if Progresso.melhorar(id):
						Som.tocar("forja")), not na_vila or not Progresso.tem_materiais(custo, ouro)))
			_linha(icone, "%s +%d" % [a.nome, nivel], texto, botoes, usando)


func _aba_titulos() -> void:
	_texto("Títulos aparecem em cima do seu nome e dão um bônus. Só um fica ativo por vez.")
	for id in Titulos.LISTA:
		var t: Dictionary = Titulos.LISTA[id]
		var tem: bool = id in Progresso.dados.titulos
		var ativo: bool = Progresso.dados.titulo == id
		var andamento := "" if tem else "  (%d/%d)" % [mini(Progresso.dados.contas.get(t.conta, 0), t.alvo), t.alvo]
		_linha(Arte.icone("brasao"), t.nome, "%s%s. Bônus: %s" % [t.como, andamento, t.desc], [Estilo.botao("Ativo" if ativo else "Usar" if tem else "Bloqueado", _fazer(func():
			Progresso.dados.titulo = id
			Progresso.alterado()), ativo or not tem)], ativo)


func _aba_menu() -> void:
	_titulo("Grupo (%d de %d)" % [mundo.jogadores.size(), Rede.MAX_JOGADORES])
	for j in mundo.jogadores.values():
		_texto("%s, %s nível %d" % [j.ficha.get("nome", "Mago"), Classes.LISTA[j.ficha.get("classe", 0)].nome, j.ficha.get("nivel", 0)], Color("eef3ff"))
	if Rede.online() and multiplayer.is_server():
		_titulo("Convidar amigos")
		_texto("Eles escrevem um destes IPs em \"Entrar na sala\":", Color("cdd6ea"))
		var ips := LineEdit.new()
		ips.editable = false
		ips.text = "   ".join(Rede.meus_ips())
		_corpo.add_child(ips)
		_texto("Na mesma casa, use o que começa com 192.168. Pela internet, o jeito mais fácil é todos instalarem o Radmin VPN ou o Tailscale e usarem o IP que ele mostra. Sem isso, é preciso liberar a porta %d UDP no roteador. Se o Windows perguntar, permita o jogo no firewall." % Rede.PORTA)
	_titulo("Controles")
	_texto("WASD anda, mouse mira. Botão esquerdo: golpe. Botão direito: magia. Q e E: Sword Skills (segure e solte). Shift: aparar. Espaço: esquivar. R: especial. F: poção. C: build. E na vila: falar e comprar.", Color("cdd6ea"))
	_corpo.add_child(Estilo.botao("Som: %s" % ("ligado" if Progresso.dados.som else "desligado"), _fazer(func():
		Progresso.dados.som = not Progresso.dados.som
		Progresso.salvar())))
	_texto("Arte: Assets by Nika Studio (nikastudio.itch.io), Szadi art e TopDownFantasy-Forest.")
	_corpo.add_child(Estilo.botao("Sair da partida", func(): sair_da_partida.emit()))


# ---------- Lojas da vila ----------
func _aba_torre() -> void:
	_titulo("Escolher o andar")
	_texto("Vale para o grupo todo. Depois, reúnam-se na porta da torre.")
	for n in range(1, mundo.info.max_andar + 1):
		_linha(Arte.icone("mapa"), "Andar %d" % n, "Guardião: %s" % Monstros.GUARDIOES[n - 1].nome, [Estilo.botao("Ir", func():
			mundo.escolher_andar.rpc_id(1, n)
			fechar())], n == mundo.info.andar_alvo)


func _aba_bar() -> void:
	_titulo("Bar de Arkaroti")
	var tem: bool = Progresso.dados.get("refeicao", false)
	_linha(Arte.icone("ensopado"), "Ensopado", "+25 de vida na próxima subida", [Estilo.botao("Servido" if tem else "15 de ouro", _fazer(func():
		Progresso.dados.ouro -= 15
		Progresso.dados["refeicao"] = true
		Progresso.alterado()), tem or Progresso.dados.ouro < 15)])


func _aba_alquimista() -> void:
	_titulo("Alquimista")
	_linha(Arte.icone("pocao"), "Poção de vida (%d/%d)" % [Progresso.dados.pocoes, Progresso.MAX_POCOES], "Recupera 40% da vida. Tecla F", [Estilo.botao("25 de ouro", _fazer(func():
		Progresso.dados.ouro -= 25
		Progresso.dados.pocoes += 1
		Progresso.alterado()), Progresso.dados.pocoes >= Progresso.MAX_POCOES or Progresso.dados.ouro < 25)])


func _aba_elementos() -> void:
	_titulo("Baú de elementos")
	for i in 4:
		var e: Dictionary = Elementos.LISTA[i]
		var atual: bool = Progresso.dados.elemento == i
		_linha(Arte.icone(e.icone), e.nome, "%s. Com o seu mago: %s" % [e.desc, Elementos.BONUS[Progresso.dados.classe][i].desc], [Estilo.botao("Ativo" if atual else "Usar", _fazer(func():
			Progresso.dados.elemento = i
			Progresso.alterado()), atual)], atual)
