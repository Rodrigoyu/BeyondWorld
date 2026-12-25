class_name RpgPainel
extends CanvasLayer
## Menu do jogo (Tab): personagem, mochila, habilidades, grupo e opções. Também mostra a forja e a loja.

signal sair

const ABAS := [["personagem", "Personagem", "personagem"], ["mochila", "Mochila", "grade"], ["habilidades", "Habilidades", "estrela"], ["grupo", "Grupo", "grupo"], ["opcoes", "Opções", "opcoes"]]
const LADO := 62.0 ## tamanho de cada vaga

var campo: RpgCampo
var aba := ""
var escolhido := "" ## uid do item selecionado (ou "pocao_hp")
var filtro := "tudo"
var molde := {"arma": "adagas", "lamina": "madeira", "nucleo": "nucleo_simples", "cabo": "couro"}
var _raiz: Control
var _corpo: VBoxContainer
var _titulo: Label
var _abas: HBoxContainer
var _ouro: Label
var _convite: Control
var _recusar: Callable ## fecha a pergunta ou o convite que está na tela
var _meio: CenterContainer
var _janela: VBoxContainer
var _rola: ScrollContainer
var _times := {} ## quem está em cada time, ao montar um duelo: 0 = A, 1 = B, 2 = fora
var _ver := {} ## item que estou olhando na troca
var _jogado := {} ## último item jogado fora, para poder trazer de volta


func _ready() -> void:
	layer = 10
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = RpgVisual.tema()
	_raiz.visible = false
	add_child(_raiz)
	var sombra := ColorRect.new()
	sombra.color = Color(0.02, 0.03, 0.08, 0.6)
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(sombra)
	var meio := CenterContainer.new()
	_raiz.add_child(meio)
	_meio = meio
	var v := VBoxContainer.new()
	_janela = v
	v.add_theme_constant_override("separation", -5) # as bordas pretas se encostam
	meio.add_child(v)
	var recuo := MarginContainer.new()
	recuo.add_theme_constant_override("margin_left", 46)
	recuo.custom_minimum_size.y = 44
	v.add_child(recuo)
	_abas = HBoxContainer.new()
	_abas.add_theme_constant_override("separation", -5)
	recuo.add_child(_abas)
	var topo := PanelContainer.new()
	topo.theme_type_variation = &"Topo"
	v.add_child(topo)
	var lt := _linha(topo, 12)
	_titulo = RpgVisual.rotulo("", 22)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lt.add_child(_titulo)
	lt.add_child(RpgVisual.imagem(RpgVisual.icone_material("ouro"), 26, true))
	_ouro = RpgVisual.rotulo("", 18, RpgVisual.OURO)
	lt.add_child(_ouro)
	lt.add_child(RpgVisual.botao("Fechar", fechar, false, "fechar"))
	var caixa := PanelContainer.new()
	caixa.theme_type_variation = &"Janela"
	caixa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(caixa)
	_corpo = VBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 8)
	_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rola = ScrollContainer.new()
	_rola.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rola.scroll_deadzone = 14
	caixa.add_child(_rola)
	_rola.add_child(_corpo)
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	campo.abrir_loja.connect(abrir)
	campo.convite.connect(_mostrar_convite)
	campo.convite_sumiu.connect(func(): if _perguntando(): _fechar_pergunta())
	campo.fechar_menu.connect(func():
		if _perguntando():
			_recusar.call()
		if aba != "":
			fechar())
	campo.grupo_mudou.connect(func(): if aba == "grupo": refazer())
	campo.trocas.convidou.connect(func(nome):
		_perguntar("TROCA", "%s quer trocar itens com você." % nome, "Aceitar", func(): campo.trocas.responder(true), func(): campo.trocas.responder(false)))
	campo.trocas.abriu.connect(func(): _ver = {}; abrir("troca"))
	campo.trocas.mudou.connect(func():
		if aba == "troca":
			if campo.trocas.atual.is_empty():
				fechar()
			else:
				refazer())


## A janela cabe em qualquer tela: 94% da área livre, sem passar do tamanho do PC.
func _ajustar() -> void:
	var a := RpgToque.area_segura(self)
	_meio.position = a.position
	_meio.size = a.size
	_janela.custom_minimum_size = Vector2(minf(1130.0, a.size.x * 0.94), minf(660.0, a.size.y * 0.94)).floor()
	# no toque os botões são maiores: o que não couber rola com o dedo
	_rola.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if RpgToque.ativo() else ScrollContainer.SCROLL_MODE_DISABLED


func _perguntando() -> bool:
	return is_instance_valid(_convite) and not _convite.is_queued_for_deletion()


func _unhandled_input(ev: InputEvent) -> void:
	if _perguntando():
		if ev.is_action_pressed("ui_cancel"):
			_recusar.call()
			get_viewport().set_input_as_handled()
		return
	if ev.is_action_pressed("r_menu"):
		if aba == "":
			abrir("mochila")
		else:
			fechar()
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_cancel"):
		if aba == "":
			abrir("opcoes")
		else:
			fechar()
		get_viewport().set_input_as_handled()


func abrir(qual: String) -> void:
	aba = qual
	campo.travado = true
	_raiz.visible = true
	_ajustar()
	_rola.scroll_vertical = 0
	refazer()


## Botão Voltar do Android.
func voltar() -> void:
	if _perguntando():
		_recusar.call()
	elif aba == "":
		abrir("opcoes")
	else:
		fechar()


func fechar() -> void:
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	_jogado = {}
	if aba == "troca":
		campo.trocas.cancelar()
	aba = ""
	campo.travado = false
	_raiz.visible = false
	RpgFicha.salvar()
	Progresso.salvar()


func refazer() -> void:
	for n in _corpo.get_children() + _abas.get_children():
		n.get_parent().remove_child(n)
		n.queue_free()
	var normal := false
	for a in ABAS:
		if a[0] == aba:
			normal = true
	for q in ABAS if normal else [[aba, {"ferreiro": "Forja", "mercador": "Loja", "treinador": "Treinador", "fogueira": "Fogueira", "troca": "Troca"}[aba], {"ferreiro": "ferramenta", "mercador": "loja", "treinador": "medalha", "fogueira": "casa", "troca": "grupo"}[aba]]]:
		var sim: bool = q[0] == aba
		var bt := RpgVisual.botao(q[1], abrir.bind(q[0]), false, q[2])
		bt.theme_type_variation = &"AbaAtiva" if sim else &"Aba"
		_abas.add_child(bt)
	_ouro.text = str(int(RpgFicha.d.ouro))
	match aba:
		"personagem": _personagem()
		"mochila": _mochila()
		"habilidades": _habilidades()
		"grupo": _grupo()
		"opcoes": _opcoes()
		"ferreiro": _forja()
		"mercador": _loja()
		"treinador": _treinador()
		"fogueira": _fogueira()
		"troca": _troca()


func _linha(pai: Node, sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	pai.add_child(h)
	return h


func _coluna(pai: Node, larg := 0.0, cheia := false) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = larg
	v.add_theme_constant_override("separation", 7)
	if cheia:
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(v)
	return v


## Botões soltos na página, sem esticar até o fim da janela.
func _botao_solto(b: Button, pai: Node = null) -> void:
	b.custom_minimum_size = Vector2(340, 44)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	(pai if pai else _corpo).add_child(b)


func _cartao(pai: Node, larg := 0.0, cheio := false) -> VBoxContainer:
	var c := PanelContainer.new()
	c.theme_type_variation = &"Cartao"
	if cheio:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(c)
	return _coluna(c, larg, cheio)


func _barra(pai: Node, nome: String, valor: String, parte: float) -> void:
	var v := _coluna(pai)
	v.add_theme_constant_override("separation", 2)
	var l := _linha(v)
	var n := RpgVisual.rotulo(nome, 14)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(n)
	l.add_child(RpgVisual.rotulo(valor, 14))
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	b.value = parte
	b.custom_minimum_size.y = 14
	v.add_child(b)


func _rolagem(pai: Node, alt := 440.0) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size.y = alt
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 14
	pai.add_child(s)
	return _coluna(s, 0.0, true)


# ------------------------------------------------------------ personagem

func _personagem() -> void:
	var d := RpgFicha.d
	_titulo.text = "%s   Nível %d" % [d.nome, int(d.nivel)]
	var h := _linha(_corpo, 30)
	var a := _cartao(h, 560)
	a.add_child(RpgVisual.rotulo("Pontos para distribuir: %d" % int(d.pontos), 17, RpgVisual.OURO))
	for k in RpgRegras.ATRIB:
		var l := _linha(a)
		var n := RpgVisual.rotulo(k, 18, RpgVisual.CLARO)
		n.custom_minimum_size.x = 50
		l.add_child(n)
		var bonus := int(RpgFicha.atr(k)) - int(d.atr[k])
		var v := RpgVisual.rotulo("%d%s" % [int(d.atr[k]), " +%d" % bonus if bonus > 0 else ""], 18, RpgVisual.CLARO)
		v.custom_minimum_size.x = 76
		l.add_child(v)
		for q in [1, 5]:
			l.add_child(RpgVisual.miudo("+%d" % q, _gastar_ponto.bind(k, q), int(d.pontos) < q))
		l.add_child(RpgVisual.rotulo(RpgRegras.ATRIB_DESC[k], 13, RpgVisual.APAGADO))
	_botao_respec(a)
	a.add_child(RpgVisual.rotulo("Títulos", 18, RpgVisual.OURO))
	if d.titulos.is_empty():
		a.add_child(RpgVisual.rotulo("Nenhum ainda. Feitos incomuns dão títulos com bônus.", 14, RpgVisual.APAGADO, true))
	for t in d.titulos:
		a.add_child(RpgVisual.rotulo("%s: %s" % [RpgRegras.TITULOS[t].nome, RpgRegras.TITULOS[t].desc], 13, RpgVisual.CLARO, true))
	var b := _coluna(h, 0, true)
	var eu := campo.eu
	_barra(b, "Experiência", "%d / %d" % [int(d.xp), RpgFicha.xp_proximo()], float(d.xp) / RpgFicha.xp_proximo())
	_barra(b, "Vida", "%d / %d" % [ceili(maxf(eu.hp, 0.0)), roundi(RpgFicha.hp_max())], eu.hp / RpgFicha.hp_max())
	_barra(b, "Mana", "%d / %d" % [int(eu.mp), roundi(RpgFicha.mp_max())], eu.mp / RpgFicha.mp_max())
	_barra(b, "Estamina", "%d / %d" % [int(eu.est), roundi(RpgFicha.est_max())], eu.est / RpgFicha.est_max())
	var it := eu.arma()
	var linhas := [["Defesa", roundi(RpgFicha.defesa())]]
	if not it.is_empty():
		linhas += [["Ataque com %s" % RpgRegras.nome_item(it), roundi(RpgFicha.bruto(it))], ["Golpes por segundo", "%.2f" % RpgFicha.velocidade(it)], ["Janela do Parry", "%.3fs" % RpgFicha.janela_parry(it)]]
	linhas += [["Chance de crítico", "%.1f%%" % (RpgFicha.chance_critico() * 100.0)], ["Dano crítico", "x%.2f" % RpgFicha.mult_critico()], ["Custo da esquiva", roundi(RpgFicha.custo_esquiva())]]
	for q in linhas:
		var l := _linha(b)
		var n := RpgVisual.rotulo(q[0], 16)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(n)
		l.add_child(RpgVisual.rotulo(str(q[1]), 17, RpgVisual.DESTAQUE))


func _gastar_ponto(k: String, q: int) -> void:
	if int(RpgFicha.d.pontos) >= q:
		RpgFicha.d.pontos = int(RpgFicha.d.pontos) - q
		RpgFicha.d.atr[k] = int(RpgFicha.d.atr[k]) + q
	refazer()


func _botao_respec(pai: Node) -> void:
	var n := RpgFicha.pontos_gastos()
	var custo := RpgFicha.custo_respec()
	var preco := "grátis" if custo == 0 else "%d de ouro" % custo
	var b := RpgVisual.miudo("Redistribuir atributos (%s)" % preco, func():
		_perguntar("REDISTRIBUIR", "Devolver os %d pontos gastos e voltar todos os atributos para 10?\nCusto: %s. Equipamento, maestria e títulos não mudam." % [n, preco], "Redistribuir", func():
			campo.redistribuir()
			refazer()), n == 0 or int(RpgFicha.d.ouro) < custo or not campo.duelo.is_empty())
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pai.add_child(b)


# ------------------------------------------------------------ mochila

func _vaga(pai: Node, lugar: String, chave: Variant, it: Dictionary, nome := "", canto := "") -> RpgVaga:
	var v := RpgVaga.new(Vector2(LADO, LADO))
	v.painel = self
	v.lugar = lugar
	v.chave = chave
	v.item = it
	v.nome = nome
	v.canto = canto
	v.marcada = not it.is_empty() and escolhido == (it.uid if it.has("uid") else "pocao_" + it.k)
	v.tocou.connect(func(q: RpgVaga):
		if not q.item.is_empty():
			Som.tocar("clique")
			_escolher(q.item.uid if q.item.has("uid") else "pocao_" + q.item.k))
	pai.add_child(v)
	return v


## Área onde se solta um item para fazer algo com ele.
func _area(pai: Node, lugar: String, chave: Variant, figura: String, texto: String) -> void:
	var v := _vaga(pai, lugar, chave, {}, texto)
	v.figura = figura
	v.custom_minimum_size = Vector2(130, 50)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _escolher(uid: String) -> void:
	escolhido = uid
	refazer()


func pode_soltar(d: Dictionary, v: RpgVaga) -> bool:
	var it: Dictionary = d.rpg_item
	if it.tipo == "pocao":
		return v.lugar == "pocao"
	match v.lugar:
		"pocao": return false
		"lixo", "desmontar": return RpgFicha.pode_descartar(it)
		"amigo": return RpgFicha.pode_descartar(it)
	return RpgFicha.pode_mover(it, v.lugar, v.chave)


func soltar(d: Dictionary, v: RpgVaga) -> void:
	if v.lugar == "pocao":
		var a: Array = RpgFicha.d.atalhos
		a[d.chave] = a[v.chave]
		a[v.chave] = d.rpg_item.k
	levar(d.rpg_item, v.lugar, v.chave)


## Faz o que cada lugar pede. Serve para o arrastar e para os botões rápidos.
func levar(it: Dictionary, lugar: String, chave: Variant) -> void:
	match lugar:
		"pocao": pass
		"lixo":
			_jogado = it
			RpgFicha.d.itens.erase(it)
		"desmontar":
			RpgFicha.desmontar(it)
			campo.avisar("%s virou material" % RpgRegras.nome_item(it))
		"amigo": campo.trocas.pedir(chave, it)
		_:
			RpgFicha.mover(it, lugar, chave)
			escolhido = it.uid
	var eu := campo.eu
	if RpgFicha.arma(eu.vaga).is_empty(): # a vaga em uso ficou vazia: passa para outra arma
		for i in 3:
			if not RpgFicha.arma(i).is_empty():
				eu.vaga = i
				break
	eu.mostrar_arma()
	Som.tocar("postura")
	RpgFicha.salvar()
	refazer.call_deferred() # espera o Godot terminar de soltar


func _mochila() -> void:
	var d := RpgFicha.d
	_titulo.text = "Mochila   %d / %d" % [d.itens.size(), RpgFicha.espacos()]
	var h := _linha(_corpo, 20)
	var eq := _coluna(h, 200)
	eq.add_theme_constant_override("separation", 5)
	eq.add_child(RpgVisual.rotulo("Armas", 14, RpgVisual.APAGADO))
	var la := _linha(eq, 5)
	for i in 3:
		_vaga(la, "arma", i, RpgFicha.arma(i), "arma", str(i + 1))
	eq.add_child(RpgVisual.rotulo("Equipamento", 14, RpgVisual.APAGADO))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	eq.add_child(g)
	for s in [["cabeca", "Elmo"], ["peito", "Peitoral"], ["luvas", "Luvas"], ["botas", "Botas"], ["ac1", "Acessório"], ["ac2", "Acessório"]]:
		_vaga(g, "equip", s[0], RpgFicha.item(d.equip[s[0]]), s[1])
	eq.add_child(RpgVisual.rotulo("Poções", 14, RpgVisual.APAGADO))
	var lp := _linha(eq, 5)
	for i in 3:
		_vaga(lp, "pocao", i, {"tipo": "pocao", "k": d.atalhos[i]}, "", RpgToque.dica("%d   " % (4 + i), "") + "x%d" % int(d.pocoes[d.atalhos[i]]))
	eq.add_child(RpgVisual.rotulo("Vida %d\nDefesa %d" % [roundi(RpgFicha.hp_max()), roundi(RpgFicha.defesa())], 16))
	var meio := _coluna(h)
	var fl := _linha(meio, 5)
	for f in [["tudo", "Tudo"], ["arma", "Armas"], ["armadura", "Armaduras"], ["acessorio", "Acessórios"], ["mat", "Materiais"]]:
		fl.add_child(RpgVisual.miudo(f[1], func(): filtro = f[0]; refazer(), false, filtro == f[0]))
	if filtro == "mat":
		var gm := GridContainer.new()
		gm.columns = 2
		gm.custom_minimum_size = Vector2(LADO * 8 + 35, LADO * 6 + 25)
		gm.add_theme_constant_override("h_separation", 6)
		meio.add_child(gm)
		for k in RpgRegras.MATERIAIS:
			if RpgFicha.mat(k) > 0:
				var c := _linha(gm, 8)
				c.custom_minimum_size.x = 260
				c.tooltip_text = RpgRegras.MATERIAIS[k].desc
				c.add_child(RpgVisual.imagem(RpgVisual.icone_material(k), 40, true))
				c.add_child(RpgVisual.rotulo("%dx %s" % [RpgFicha.mat(k), RpgRegras.MATERIAIS[k].nome], 14, RpgVisual.CLARO, true))
	else:
		var gr := GridContainer.new()
		gr.columns = 8
		gr.add_theme_constant_override("h_separation", 5)
		gr.add_theme_constant_override("v_separation", 5)
		meio.add_child(gr)
		var bolsa := RpgFicha.mochila()
		for i in bolsa.size():
			var v := _vaga(gr, "mochila", i, bolsa[i])
			v.apagada = not bolsa[i].is_empty() and filtro != "tudo" and bolsa[i].tipo != filtro
		var fim := _linha(meio, 5)
		_area(fim, "lixo", 0, "lixo", "Jogar fora")
		_area(fim, "desmontar", 0, "ferramenta", "Desmontar\nem material")
		if campo.jogadores.size() > 2: # não cabem todos na mesma linha
			fim = _linha(meio, 5)
		for j: RpgJogador in campo.jogadores.values():
			if j != campo.eu:
				_area(fim, "amigo", j.id, "grupo", "Oferecer a\n" + j.nome)
	var det := _cartao(h, 0, true)
	_detalhes(det, RpgFicha.item(escolhido))
	if not _jogado.is_empty() and d.itens.size() < RpgFicha.espacos():
		det.add_child(RpgVisual.rotulo("Jogado fora: %s" % RpgRegras.nome_item(_jogado), 13, RpgVisual.APAGADO, true))
		det.add_child(RpgVisual.botao("Trazer de volta", func():
			RpgFicha.d.itens.append(_jogado)
			_jogado = {}
			RpgFicha.salvar()
			refazer(), false, "voltar"))


func _detalhes(det: VBoxContainer, it: Dictionary) -> void:
	if escolhido.begins_with("pocao_"):
		var p: Dictionary = RpgRegras.POCOES[escolhido.trim_prefix("pocao_")]
		det.add_child(RpgVisual.rotulo(p.nome, 18, p.cor.lightened(0.3), true))
		det.add_child(RpgVisual.rotulo(p.desc + ".\nArraste para trocar a ordem" + RpgToque.dica(" das teclas 4, 5 e 6.", " dos botões."), 14, RpgVisual.CLARO, true))
		return
	if it.is_empty():
		det.add_child(RpgVisual.rotulo("Arraste os itens", 18, RpgVisual.OURO, true))
		det.add_child(RpgVisual.rotulo("Leve até uma vaga para equipar. Se ela já tiver um item, os dois trocam de lugar.\n\nAs vagas onde o item serve ficam com a borda acesa.\n\nToque em um item para ver os detalhes.", 14, RpgVisual.CLARO, true))
		return
	det.add_child(RpgVisual.rotulo(RpgRegras.nome_item(it), 18, RpgRegras.CORES[RpgRegras.raridade(it)], true))
	det.add_child(RpgVisual.rotulo(RpgRegras.desc_item(it), 14, RpgVisual.CLARO, true))
	var usado := RpgFicha.equipado(it.uid)
	if it.tipo == "arma" and not usado:
		var atual := campo.eu.arma()
		if not atual.is_empty():
			_comparar(det, "Ataque", RpgFicha.bruto(it) - RpgFicha.bruto(atual))
	elif it.tipo == "armadura" and not usado:
		var atual := RpgFicha.item(RpgFicha.d.equip[it.peca])
		_comparar(det, "Defesa", RpgRegras.defesa_peca(it) - (RpgRegras.defesa_peca(atual) if not atual.is_empty() else 0.0))
	_rapidos(det, it, usado)
	if not usado:
		var tranca: bool = it.get("trancado", false)
		det.add_child(RpgVisual.botao("Destrancar" if tranca else "Trancar", func():
			it.trancado = not tranca
			refazer(), false, "aberto" if tranca else "trancado"))


## Botões para quem prefere tocar em vez de arrastar.
func _rapidos(det: VBoxContainer, it: Dictionary, usado: bool) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	det.add_child(g)
	if usado:
		det.add_child(RpgVisual.rotulo("Em uso.", 13, RpgVisual.APAGADO))
		var livre := RpgFicha.mochila().find({})
		_rapido(g, "Tirar", it, "mochila", livre, livre >= 0 and RpgFicha.pode_mover(it, "mochila", livre))
		return
	var para := _onde_equipar(it)
	var ocupada: bool = (RpgFicha.d.loadout[para[1]] if para[0] == "arma" else RpgFicha.d.equip[para[1]]) != ""
	_rapido(g, "Trocar" if ocupada else "Equipar", it, para[0], para[1], RpgFicha.pode_mover(it, para[0], para[1]))
	_rapido(g, "Desmontar", it, "desmontar", 0, RpgFicha.pode_descartar(it))
	_rapido(g, "Jogar fora", it, "lixo", 0, RpgFicha.pode_descartar(it))
	for j: RpgJogador in campo.jogadores.values():
		if j != campo.eu:
			_rapido(g, "Oferecer: " + j.nome.left(8), it, "amigo", j.id, RpgFicha.pode_descartar(it))


func _rapido(g: Node, texto: String, it: Dictionary, lugar: String, chave: Variant, pode: bool) -> void:
	var b := RpgVisual.miudo(texto, func(): levar(it, lugar, chave), not pode)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(b)


## A vaga vazia que serve; se não houver, a arma na mão ou a peça que já está no corpo.
func _onde_equipar(it: Dictionary) -> Array:
	match it.tipo:
		"arma":
			var v: int = RpgFicha.d.loadout.find("")
			return ["arma", v if v >= 0 else campo.eu.vaga]
		"armadura": return ["equip", it.peca]
	return ["equip", "ac2" if RpgFicha.d.equip.ac1 != "" and RpgFicha.d.equip.ac2 == "" else "ac1"]


func _comparar(det: Node, nome: String, dif: float) -> void:
	var v := roundi(dif)
	det.add_child(RpgVisual.rotulo("%s: %s%d" % [nome, "+" if v >= 0 else "", v], 15, Color("7dff9a") if v >= 0 else Color("ff8a7a")))


# ------------------------------------------------------------ habilidades

func _habilidades() -> void:
	_titulo.text = "Habilidades: escolha uma em cada nível"
	var rol := _rolagem(_corpo, 480)
	for k: String in RpgRegras.ARMAS:
		var m: Dictionary = RpgFicha.d.maestria[k]
		var n := int(m.nivel)
		rol.add_child(RpgVisual.rotulo("%s   Maestria %d%s" % [RpgRegras.ARMAS[k].nome, n, "" if n >= 25 else "   (%d / %d)" % [int(m.xp), RpgFicha.maestria_proxima(k)]], 18, RpgVisual.OURO))
		var l := _linha(rol, 8)
		var lista: Array = RpgRegras.ARMAS[k].skills
		for i in 5:
			var s: Dictionary = RpgRegras.SKILLS[lista[i]]
			var tier: int = s.tier
			var aberta: bool = n >= [1, 10, 25][tier - 1]
			var ativa: bool = tier == 3 or RpgFicha.d.escolhas[k][tier - 1] == lista[i]
			var c := PanelContainer.new()
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c.custom_minimum_size = Vector2(196, 146)
			c.mouse_filter = Control.MOUSE_FILTER_PASS # deixa rolar a lista com o dedo
			c.theme_type_variation = &"Cartao" if ativa and aberta else &"CartaoApagado"
			var v := _coluna(c)
			v.add_theme_constant_override("separation", 3)
			var topo := _linha(v, 8)
			var fig := RpgVisual.icone_skill(lista[i])
			if fig:
				var img := RpgVisual.imagem(fig, 48, true)
				img.modulate = Color.WHITE if aberta else Color(0.5, 0.55, 0.65)
				topo.add_child(img)
			var nome := RpgVisual.rotulo(RpgToque.dica("%s  %s" % [["E", "R", "F"][tier - 1], s.nome], s.nome), 14, RpgVisual.CLARO if aberta else RpgVisual.APAGADO, true)
			nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			topo.add_child(nome)
			v.add_child(RpgVisual.rotulo(s.desc, 12, RpgVisual.CLARO if aberta else RpgVisual.APAGADO, true))
			v.add_child(RpgVisual.rotulo("%d est.%s  x%.2f  %ss%s" % [s.est, "  %d mp" % s.mp if s.mp > 0 else "", s.mult, str(s.cd), "  [Swap]" if s.get("swap", false) else ""], 11, Color("9fd8c0")))
			if not aberta:
				v.add_child(RpgVisual.rotulo("Abre na Maestria %d" % [1, 10, 25][tier - 1], 12, Color("ffb060")))
			elif not ativa:
				v.add_child(RpgVisual.miudo("Usar", func():
					if campo.eu.fora_combate < 3.0:
						campo.avisar("Só dá para trocar fora de combate")
						return
					RpgFicha.d.escolhas[k][tier - 1] = lista[i]
					refazer()))
			l.add_child(c)


# ------------------------------------------------------------ grupo e opções

func _grupo() -> void:
	_titulo.text = "Grupo"
	if campo.jogadores.size() == 1:
		_corpo.add_child(RpgVisual.rotulo("Você está sozinho. Para jogar com amigos, volte ao menu e use \"Abrir meu mundo para amigos\"." if not Rede.online() else "Esperando amigos entrarem...", 16, RpgVisual.CLARO, true))
	if Rede.online() and campo.sou_host():
		_corpo.add_child(RpgVisual.rotulo("Seu IP: %s    Porta %d (UDP)" % ["   ou   ".join(Rede.meus_ips()), Rede.PORTA], 15, RpgVisual.OURO, true))
	_corpo.add_child(RpgVisual.rotulo("PC e celular jogam juntos. No mesmo Wi-Fi, use o IP que começa com 192.168.\nPela internet, todos precisam estar na mesma VPN (por exemplo, Tailscale), ou o dono do mundo libera a porta %d UDP no roteador.\nNo celular, não minimize o jogo durante a partida: a conexão pode cair." % Rede.PORTA, 14, RpgVisual.APAGADO, true))
	for j: RpgJogador in campo.jogadores.values():
		var l := _linha(_corpo)
		var n := RpgVisual.rotulo("%s   Nv.%d" % [j.nome, j.nivel if j != campo.eu else int(RpgFicha.d.nivel)], 18)
		n.custom_minimum_size.x = 280
		l.add_child(n)
		if j != campo.eu:
			var ocupado := campo.duelistas.size() > 0
			l.add_child(RpgVisual.botao("Trocar itens", func(): campo.trocas.pedir(j.id), ocupado or not campo.trocas.atual.is_empty()))
			l.add_child(RpgVisual.botao("Duelo nivelado", func(): campo.convidar(j.id, true); fechar(), ocupado))
			l.add_child(RpgVisual.botao("Duelo livre", func(): campo.convidar(j.id, false); fechar(), ocupado))
	if not campo.duelo.is_empty():
		_botao_solto(RpgVisual.botao("Desistir do duelo", func(): campo.duelos.desistir(); fechar()))
	_montar_times()
	_corpo.add_child(RpgVisual.rotulo("Nivelado: todos com a mesma vida, ataque e defesa. Livre: vale a build completa. Perder não tira nada.\nEm times, um parceiro pode levantar o outro uma vez. A troca só acontece quando os dois confirmam a mesma oferta.", 14, RpgVisual.APAGADO, true))


## Com 3 ou 4 pessoas, qualquer um monta os times: cada toque no nome muda o lado.
func _montar_times() -> void:
	var ids: Array = campo.jogadores.keys()
	if ids.size() < 3:
		return
	for k in _times.keys():
		if not k in ids:
			_times.erase(k)
	var conta := [0, 0, 0]
	for k in _times:
		conta[_times[k]] += 1
	for id in ids: # quem ainda não tem lado completa os times
		if not _times.has(id):
			var t := 0 if conta[0] < 2 else (1 if conta[1] < 2 else 2)
			_times[id] = t
			conta[t] += 1
	var v := _cartao(_corpo)
	v.add_child(RpgVisual.rotulo("Duelo em times: toque em um nome para mudar de lado", 15, RpgVisual.OURO))
	var l := _linha(v)
	for id in ids:
		var t: int = _times[id]
		var b := RpgVisual.miudo("%s\n%s" % [campo.jogadores[id].nome.left(12), ["Time A", "Time B", "Fora"][t]], func(): _times[id] = (t + 1) % 3; refazer())
		b.custom_minimum_size.x = 160
		b.add_theme_color_override("font_color", [Color("9fdcff"), Color("ffa79a"), RpgVisual.APAGADO][t])
		l.add_child(b)
	var times := [[], []]
	for id in ids:
		if _times[id] < 2:
			times[_times[id]].append(id)
	var ruim: bool = campo.duelistas.size() > 0 or times[0].is_empty() or times[1].is_empty() or times[0].size() > 2 or times[1].size() > 2
	l = _linha(v)
	var nome := "%d contra %d" % [times[0].size(), times[1].size()]
	l.add_child(RpgVisual.botao(nome + " nivelado", func(): campo.duelos.pedir(times, true); fechar(), ruim))
	l.add_child(RpgVisual.botao(nome + " livre", func(): campo.duelos.pedir(times, false); fechar(), ruim))


# ------------------------------------------------------------ troca

func _troca() -> void:
	var t := campo.trocas
	var a := t.atual
	if a.is_empty():
		return
	_titulo.text = "Troca com %s" % a.nome
	var preso: bool = a.fase != "aberta"
	var h := _linha(_corpo, 24)
	var e := _coluna(h, 620)
	e.add_theme_constant_override("separation", 5)
	e.add_child(RpgVisual.rotulo("Sua oferta" + ("   (confirmada)" if a.ok[0] else ""), 16, Color("7dff9a") if a.ok[0] else RpgVisual.OURO))
	_vagas_troca(e, a.minha.itens, func(it): if not preso: t.por_ou_tirar(it))
	var lo := _linha(e, 5)
	lo.add_child(RpgVisual.imagem(RpgVisual.icone_material("ouro"), 26, true))
	var q := RpgVisual.rotulo(str(int(a.minha.ouro)), 16, RpgVisual.OURO)
	q.custom_minimum_size.x = 90
	lo.add_child(q)
	for n in [-100, -10, -1, 1, 10, 100]:
		var novo := clampi(int(a.minha.ouro) + n, 0, int(RpgFicha.d.ouro))
		lo.add_child(RpgVisual.miudo("%+d" % n, func(): t.por_ouro(novo), preso or novo == int(a.minha.ouro)))
	e.add_child(RpgVisual.rotulo("Sua mochila: toque em um item para oferecer", 14, RpgVisual.APAGADO))
	var g := GridContainer.new()
	g.columns = 12
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	e.add_child(g)
	var dados: Array = a.minha.itens.map(func(it): return it.uid)
	for it: Dictionary in RpgFicha.mochila():
		var v := _vaga_troca(g, it, func(i): if not preso: t.por_ou_tirar(i))
		v.marcada = not it.is_empty() and it.uid in dados
		v.apagada = not it.is_empty() and not RpgFicha.pode_descartar(it)
	var d := _coluna(h, 0, true)
	d.add_theme_constant_override("separation", 5)
	d.add_child(RpgVisual.rotulo("Oferta de %s%s" % [a.nome, "   (confirmada)" if a.ok[1] else ""], 16, Color("7dff9a") if a.ok[1] else RpgVisual.OURO))
	_vagas_troca(d, a.dele.itens, func(_it): pass)
	var ld := _linha(d, 5)
	ld.custom_minimum_size.y = 44
	ld.add_child(RpgVisual.imagem(RpgVisual.icone_material("ouro"), 26, true))
	ld.add_child(RpgVisual.rotulo(str(int(a.dele.ouro)), 16, RpgVisual.OURO))
	for it: Dictionary in a.dele.itens: # os nomes, para ninguém se enganar com o desenho
		d.add_child(RpgVisual.rotulo(RpgRegras.nome_item(it), 13, RpgRegras.CORES[RpgRegras.raridade(it)].lightened(0.35), true))
	var c := _cartao(d, 0, true)
	if _ver.is_empty():
		c.add_child(RpgVisual.rotulo("Toque em um item para ver os detalhes. Itens em uso, trancados ou únicos não podem ser trocados.", 14, RpgVisual.APAGADO, true))
	else:
		c.add_child(RpgVisual.rotulo(RpgRegras.nome_item(_ver), 16, RpgRegras.CORES[RpgRegras.raridade(_ver)], true))
		c.add_child(RpgVisual.rotulo(RpgRegras.desc_item(_ver), 13, RpgVisual.CLARO, true))
	_corpo.add_child(RpgVisual.rotulo("Concluindo a troca..." if preso else "Confira a oferta. Se alguém mudar qualquer coisa, as duas confirmações são desmarcadas.", 14, RpgVisual.APAGADO, true))
	var fim := _linha(_corpo, 12)
	fim.add_child(RpgVisual.botao("Desmarcar" if a.ok[0] else "Confirmar oferta", func(): t.confirmar(not a.ok[0]), preso or t.vazia()))
	fim.add_child(RpgVisual.botao("Cancelar troca", fechar, preso))


func _vagas_troca(pai: Node, itens: Array, tocou: Callable) -> void:
	var l := _linha(pai, 5)
	for i in RpgTrocas.MAX_ITENS:
		_vaga_troca(l, itens[i] if i < itens.size() else {}, tocou)


func _vaga_troca(pai: Node, it: Dictionary, tocou: Callable) -> RpgVaga:
	var v := RpgVaga.new(Vector2(46, 46))
	v.painel = self
	v.lugar = "troca"
	v.item = it
	v.tocou.connect(func(_v):
		if not it.is_empty():
			Som.tocar("clique")
			_ver = it
			tocou.call(it)
			refazer())
	pai.add_child(v)
	return v


func _opcoes() -> void:
	_titulo.text = "Opções"
	var h := _linha(_corpo, 30)
	var e := _coluna(h, 510)
	RpgVisual.volumes(e)
	var a := _coluna(h, 0, true)
	_botao_solto(RpgVisual.botao("Som: %s" % ("ligado" if Progresso.dados.som else "desligado"), func():
		Progresso.dados.som = not Progresso.dados.som
		Som.aplicar_volumes()
		Progresso.salvar()
		refazer()), a)
	_botao_solto(RpgVisual.botao("Toque: %s" % RpgToque.MODOS[int(Progresso.dados.toque)], func():
		Progresso.dados.toque = (int(Progresso.dados.toque) + 1) % 3
		Progresso.salvar()
		_ajustar()
		refazer()), a)
	if RpgToque.ativo():
		var l := _linha(a)
		for q in [["Tamanho", "toque_tam", RpgToque.TAMANHOS], ["Opacidade", "toque_opac", RpgToque.OPACIDADES]]:
			var b := RpgVisual.botao("%s: %d%%" % [q[0], int(Progresso.dados[q[1]])], func():
				Progresso.dados[q[1]] = RpgToque.proximo(q[2], int(Progresso.dados[q[1]]))
				Progresso.salvar()
				refazer())
			b.custom_minimum_size.x = 250
			l.add_child(b)
	_botao_solto(RpgVisual.botao("Salvar e sair para o menu", func(): fechar(); sair.emit()), a)
	if RpgToque.ativo():
		_corpo.add_child(RpgVisual.rotulo("Lado esquerdo da tela: andar. Ao lado, as três armas.\nBotão grande: atacar. Segure para o golpe pesado ou para puxar o arco, e arraste para mirar.\nEscudo: parry. Bota: esquiva. Acima deles, as três habilidades e as poções.\nHabilidade de área: arraste para escolher o lugar, ou solte para cair no inimigo mais perto.\nSem arrastar, a mira vai sozinha no inimigo mais perto.\n\nSkill Chain: use outra habilidade quando a borda dela brilhar.\nSwap: troque de arma quando a borda da arma piscar em verde.\nParry: toque quando o escudo piscar em dourado. Esquiva perfeita: desvie no último instante.", 15, RpgVisual.CLARO, true))
		return
	_corpo.add_child(RpgVisual.rotulo("WASD andar      Mouse mirar      Botão esquerdo atacar (segure para o golpe pesado, ou para puxar o arco)\nBotão direito parry      Espaço esquiva      E, R, F habilidades      1, 2, 3 ou Q trocar de arma\n4, 5, 6 poções      G falar      Tab menu\n\nSkill Chain: use outra habilidade quando a arma brilhar.\nSwap: depois de uma habilidade com [Swap], troque de arma na hora do acerto.\nParry: aperte quando a estrela aparecer no inimigo. Esquiva perfeita: desvie no último instante.", 15, RpgVisual.CLARO, true))


func _mostrar_convite(de: int, nome: String, nivelado: bool) -> void:
	_perguntar("DUELO", "%s te desafiou para um duelo %s.%s" % [nome, "nivelado" if nivelado else "livre", campo.texto_times()], "Aceitar", func(): campo.aceitar_duelo(de, nivelado), func(): campo.recusar_duelo())


## Uma janela pequena por cima de tudo, com uma resposta a dar.
func _perguntar(titulo: String, texto: String, sim: String, acao: Callable, nao := Callable()) -> void:
	if _perguntando():
		_recusar.call()
	_convite = Control.new()
	_convite.theme = RpgVisual.tema()
	_convite.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_convite)
	var sombra := ColorRect.new() # segura os cliques, para não acertar o que está atrás
	sombra.color = Color(0.02, 0.03, 0.08, 0.45)
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_convite.add_child(sombra)
	var meio := CenterContainer.new()
	var area := RpgToque.area_segura(self)
	meio.position = area.position
	meio.size = area.size
	_convite.add_child(meio)
	var placa := PanelContainer.new()
	meio.add_child(placa)
	var v := _coluna(placa, 520)
	v.add_child(RpgVisual.rotulo(titulo, 22, RpgVisual.DESTAQUE))
	v.add_child(RpgVisual.rotulo(texto, 15, RpgVisual.CLARO, true))
	var l := _linha(v)
	campo.travado = true
	_recusar = func():
		_fechar_pergunta()
		if nao.is_valid():
			nao.call()
	l.add_child(RpgVisual.botao(sim, func(): _fechar_pergunta(); acao.call()))
	l.add_child(RpgVisual.botao("Recusar" if nao.is_valid() else "Cancelar", func(): _recusar.call()))


func _fechar_pergunta() -> void:
	if is_instance_valid(_convite):
		_convite.queue_free()
	campo.travado = aba != ""


# ------------------------------------------------------------ acampamento

func _forja() -> void:
	_titulo.text = "Forja: monte uma arma com lâmina, núcleo e empunhadura"
	var h := _linha(_corpo, 26)
	var a := _coluna(h, 560)
	for parte in [["arma", "Tipo"], ["lamina", "Lâmina"], ["nucleo", "Núcleo"], ["cabo", "Empunhadura"]]:
		a.add_child(RpgVisual.rotulo(parte[1], 15, RpgVisual.APAGADO))
		var f := HFlowContainer.new()
		a.add_child(f)
		var chaves: Array = RpgRegras.ARMAS.keys() if parte[0] == "arma" else RpgRegras.MATERIAIS.keys().filter(func(k): return RpgRegras.MATERIAIS[k].uso == parte[0])
		for k in chaves:
			var t: String = RpgRegras.ARMAS[k].nome if parte[0] == "arma" else "%s (%d)" % [RpgRegras.MATERIAIS[k].nome, RpgFicha.mat(k)]
			var b := RpgVisual.miudo(t, func(): molde[parte[0]] = k; refazer(), parte[0] != "arma" and RpgFicha.mat(k) < 1, molde[parte[0]] == k)
			if parte[0] != "arma":
				b.tooltip_text = RpgRegras.MATERIAIS[k].desc
				b.icon = RpgVisual.icone_material(k)
				b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				b.add_theme_constant_override("icon_max_width", 24)
			f.add_child(b)
	var previa := {"uid": "", "tipo": "arma", "tempera": 0}
	previa.merge(molde)
	var b := _cartao(h, 0, true)
	b.add_child(RpgVisual.rotulo(RpgRegras.nome_item(previa), 18, RpgRegras.CORES[RpgRegras.raridade(previa)]))
	b.add_child(RpgVisual.rotulo(RpgRegras.desc_item(previa), 13, RpgVisual.CLARO, true))
	var atual := campo.eu.arma()
	b.add_child(RpgVisual.rotulo("Ataque com você: %d" % roundi(RpgFicha.bruto(previa)), 15, RpgVisual.CLARO))
	if not atual.is_empty():
		_comparar(b, "Contra a arma atual", RpgFicha.bruto(previa) - RpgFicha.bruto(atual))
	var falta: bool = RpgFicha.mat(molde.lamina) < 1 or RpgFicha.mat(molde.nucleo) < 1 or RpgFicha.mat(molde.cabo) < 1
	b.add_child(RpgVisual.botao("Forjar", func():
		var it := RpgFicha.forjar(molde.arma, molde.lamina, molde.nucleo, molde.cabo)
		if not it.is_empty():
			Som.tocar("forja")
			campo.avisar("Você forjou: %s" % RpgRegras.nome_item(it), Color("ffd76a"))
		refazer(), falta))
	_corpo.add_child(RpgVisual.rotulo("Têmpera: +6%% de dano base por nível, até +5. Nunca falha.   Minério: %d   Fragmento: %d" % [RpgFicha.mat("minerio"), RpgFicha.mat("fragmento")], 15, RpgVisual.APAGADO))
	var l := _linha(_corpo, 8)
	for i in 3:
		var it := RpgFicha.arma(i)
		if it.is_empty():
			continue
		var n := int(it.tempera)
		var custo: Array = RpgRegras.TEMPERA[mini(n, 4)]
		l.add_child(RpgVisual.miudo("%s\n%s" % [RpgRegras.nome_item(it), "No máximo" if n >= 5 else "Para +%d: %d minérios, %d fragmentos" % [n + 1, custo[0], custo[1]]], func():
			if RpgFicha.temperar(it):
				Som.tocar("forja")
			refazer(), n >= 5 or RpgFicha.mat("minerio") < custo[0] or RpgFicha.mat("fragmento") < custo[1]))


func _comprar(preco: int, f: Callable) -> void:
	if int(RpgFicha.d.ouro) >= preco:
		RpgFicha.d.ouro = int(RpgFicha.d.ouro) - preco
		f.call()
		Som.tocar("moeda")
	refazer()


func _loja() -> void:
	_titulo.text = "Mercador"
	var h := _linha(_corpo, 26)
	var a := _coluna(h, 480)
	a.add_child(RpgVisual.rotulo("Comprar", 17, RpgVisual.OURO))
	for k in RpgRegras.POCOES:
		var p: Dictionary = RpgRegras.POCOES[k]
		a.add_child(RpgVisual.miudo("%s   %d de ouro   (%s, você tem %d)" % [p.nome, p.preco, p.desc, int(RpgFicha.d.pocoes[k])], _comprar.bind(p.preco, func(): RpgFicha.d.pocoes[k] = int(RpgFicha.d.pocoes[k]) + 1), int(RpgFicha.d.ouro) < p.preco))
	for q in [["madeira", 12], ["nucleo_simples", 20], ["couro", 12], ["minerio", 18], ["osso", 90]]:
		var m: Dictionary = RpgRegras.MATERIAIS[q[0]]
		a.add_child(RpgVisual.miudo("%s   %d de ouro   (você tem %d)" % [m.nome, q[1], RpgFicha.mat(q[0])], _comprar.bind(q[1], func(): RpgFicha.d.mat[q[0]] = RpgFicha.mat(q[0]) + 1), int(RpgFicha.d.ouro) < q[1]))
	var b := _coluna(h, 0, true)
	b.add_child(RpgVisual.rotulo("Vender", 17, RpgVisual.OURO))
	var rol := _rolagem(b, 400)
	for it: Dictionary in RpgFicha.d.itens:
		if RpgFicha.equipado(it.uid) or it.get("trancado", false) or RpgRegras.raridade(it) >= 5:
			continue
		var bt := RpgVisual.miudo("%s   +%d de ouro" % [RpgRegras.nome_item(it), RpgRegras.preco(it)], func():
			RpgFicha.d.itens.erase(it)
			RpgFicha.d.ouro = int(RpgFicha.d.ouro) + RpgRegras.preco(it)
			refazer())
		bt.add_theme_color_override("font_color", RpgRegras.CORES[RpgRegras.raridade(it)].lightened(0.55))
		bt.icon = RpgVisual.icone_item(it)
		bt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bt.add_theme_constant_override("icon_max_width", 26)
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.tooltip_text = RpgRegras.desc_item(it)
		rol.add_child(bt)


func _treinador() -> void:
	_titulo.text = "Treinador"
	_corpo.add_child(RpgVisual.rotulo("\"Quem luta bem vence quem é mais forte. Treine no boneco, e depois enfrente os ecos dos grandes chefes.\"", 17, RpgVisual.CLARO, true))
	_corpo.add_child(RpgVisual.rotulo("O eco tem todos os golpes e fases do chefe verdadeiro, mas no seu nível. Não dá prêmios. Aparece na arena de pedra, ao sul.", 15, RpgVisual.CLARO, true))
	for q in [["kaelen", "Enfrentar o eco de Kaelen"], ["mordekaiser", "Enfrentar o eco de Mordekaiser"]]:
		_botao_solto(RpgVisual.botao(q[1], func():
			fechar()
			campo.eu.encher()
			campo.eu.position = RpgChao.ARENA + Vector2(0, 170)
			campo.depois(0.6, func(): campo.pedir_eco.rpc_id(1, int(RpgFicha.d.nivel), q[0]))))
	_corpo.add_child(RpgVisual.rotulo("Mudou de ideia sobre os seus atributos? A primeira vez é grátis, e antes do nível 10 também.", 15, RpgVisual.CLARO, true))
	_botao_respec(_corpo)


func _fogueira() -> void:
	_titulo.text = "Fogueira"
	_corpo.add_child(RpgVisual.rotulo("Vida, mana e estamina recuperadas. Jogo salvo.", 17, RpgVisual.CLARO))
	_botao_solto(RpgVisual.botao("Descansar até %s" % ("a manhã" if campo.hora < 100.0 else "a meia-noite"), func():
		fechar()
		campo.esperar_noite.rpc_id(1)))
	_corpo.add_child(RpgVisual.rotulo("Dizem que, nas ruínas a leste, um relógio quebrado volta a andar depois da meia-noite...", 14, RpgVisual.APAGADO, true))
