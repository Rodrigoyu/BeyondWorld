class_name RpgJogador
extends Node2D
## Um jogador. O dono controla o dele; os outros PCs só mostram o que chega pela rede.

const VEL := 205.0

var campo: RpgCampo
var id := 1
var local := false
var nome := ""
var nivel := 1
var heroi: Heroi
var raio := 13.0
var olhar := Vector2.DOWN
var mira := Vector2.RIGHT
var hp := 1.0
var hp_max := 1.0
var mp := 0.0
var est := 0.0
var caido := false
var n_anim := 0
var destino := Vector2.ZERO

# só no dono
var vaga := 0
var acao := {}
var recargas := {}
var chain := 0
var chain_t := 0.0
var esquiva_t := 99.0
var esquiva_dir := Vector2.ZERO
var parry_t := 99.0
var invuln := 0.0
var descanso := 0.0 ## tempo sem gastar estamina
var presa := {} ## inimigo -> tempo com crítico garantido (esquiva perfeita)
var prox_crit := false
var alterna := false
var arco_t := -1.0
var segura_t := 0.0
var espera_basico := 0.0
var pocao_t := 0.0
var caido_t := 0.0
var fora_combate := 0.0
var falta_est := 0.0
var velocidade := Vector2.ZERO
var postura := 0.0 ## só em duelo


func _ready() -> void:
	heroi = Heroi.new()
	heroi.scale = Vector2(2, 2)
	add_child(heroi)
	if local:
		nome = RpgFicha.d.nome
		heroi.vestir(RpgFicha.d.aparencia)
		encher()
		mostrar_arma()


func encher() -> void:
	hp_max = RpgFicha.hp_max()
	hp = hp_max
	mp = RpgFicha.mp_max()
	est = RpgFicha.est_max()
	nivel = int(RpgFicha.d.nivel)


func arma() -> Dictionary:
	var it := RpgFicha.arma(vaga)
	if it.is_empty(): # vaga vazia: usa a primeira arma que existir
		for i in 3:
			if not RpgFicha.arma(i).is_empty():
				return RpgFicha.arma(i)
	return it


func mostrar_arma() -> void:
	heroi.equipar(RpgRegras.visual_arma(arma()))


func animar(a: String, ritmo := 0.0, de_novo := true) -> void:
	if de_novo or heroi.animacao != a:
		n_anim += 1
	heroi.tocar(a, de_novo, ritmo)


func _process(delta: float) -> void:
	if local:
		_dono(delta)
	else:
		position = position.lerp(destino, minf(1.0, delta * 14.0))
	heroi.modulate.a = 0.55 if local and (esquiva_t < RpgRegras.ESQUIVA_TOTAL or invuln > 0.0) else 1.0
	queue_redraw()


func _dono(delta: float) -> void:
	hp_max = RpgFicha.hp_max()
	hp = minf(hp, hp_max)
	invuln = maxf(0.0, invuln - delta)
	esquiva_t += delta
	parry_t += delta
	descanso += delta
	pocao_t = maxf(0.0, pocao_t - delta)
	falta_est = maxf(0.0, falta_est - delta)
	espera_basico = maxf(0.0, espera_basico - delta)
	fora_combate += delta
	for k in recargas.keys():
		recargas[k] = maxf(0.0, recargas[k] - delta)
	for k in presa.keys():
		presa[k] -= delta
		if presa[k] <= 0.0:
			presa.erase(k)
	if chain_t > 0.0:
		chain_t -= delta
		if chain_t <= 0.0 and acao.is_empty():
			chain = 0
	if descanso > 0.6:
		est = minf(RpgFicha.est_max(), est + 22.0 * delta * (1.0 + RpgFicha.passiva("regen") / 100.0))
	mp = minf(RpgFicha.mp_max(), mp + RpgFicha.mp_max() * 0.012 * delta)
	if fora_combate > 6.0 and not caido:
		hp = minf(hp_max, hp + hp_max * 0.03 * delta)
	if postura > 0.0:
		postura = maxf(0.0, postura - 5.0 * delta)
	heroi.brilho = _brilho()
	if caido:
		caido_t += delta
		var limite := 3.0 if campo.jogadores.size() == 1 else 15.0
		if caido_t > limite and campo.duelo.is_empty():
			campo.voltar_ao_acampamento()
		return
	mira = campo.mira_de(self)
	velocidade = Vector2.ZERO
	var mov := campo.direcao_andar()
	_avancar_acao(delta)
	if acao.is_empty():
		if mov != Vector2.ZERO:
			velocidade = mov * VEL * (1.0 + (RpgFicha.atr("AGI") - 10.0) * 0.001)
			if arco_t >= 0.0:
				velocidade *= 0.5
			else:
				olhar = mov
	elif acao.get("movel", 0.0) > 0.0:
		velocidade = mov * VEL * acao.movel
	if esquiva_t < RpgRegras.ESQUIVA_TOTAL:
		velocidade = esquiva_dir * 560.0
	elif acao.has("impulso") and acao.t >= acao.imp_de and acao.t < acao.imp_ate:
		velocidade = acao.impulso
	position = campo.andar(position, position + velocidade * delta, raio)
	if acao.is_empty() and esquiva_t >= RpgRegras.ESQUIVA_TOTAL and arco_t < 0.0:
		heroi.olhar(olhar)
		animar("correr" if velocidade != Vector2.ZERO else "parado", 0.0, false)
	_carregar_arco(delta)


func _brilho() -> Color:
	if parry_t < RpgFicha.janela_parry(arma()):
		return Color(1.0, 0.9, 0.5, 1.0)
	if chain_t > 0.0 or acao.get("abre_chain", false):
		return Color("5fc8ff").lerp(Color("ff9d3c"), chain / 4.0) * Color(1, 1, 1, 0.95)
	if arco_t >= 0.6:
		return Color(1.0, 0.85, 0.3, 1.0)
	return Color(0, 0, 0, 0)


# ------------------------------------------------------------ ações

func agir(tipo: String, dur: float, marcas: Array, extra := {}) -> void:
	acao = {"tipo": tipo, "t": 0.0, "dur": dur, "marcas": marcas, "i": 0, "livre": dur}
	acao.merge(extra, true)


func _avancar_acao(delta: float) -> void:
	if acao.is_empty():
		return
	var a := acao
	a.t += delta
	while a.i < a.marcas.size() and a.t >= a.marcas[a.i][0]:
		var f: Callable = a.marcas[a.i][1]
		a.i += 1
		f.call()
		if not is_same(acao, a): # o próprio golpe pode trocar a ação (contra-ataque, por exemplo)
			return
	if a.has("skill") and a.t >= a.livre:
		a.abre_chain = not a.get("errou", false)
	if a.t >= a.dur:
		_terminar_acao()


func _terminar_acao() -> void:
	if acao.has("skill"):
		if acao.get("errou", false):
			chain = 0
			chain_t = 0.0
		else:
			chain_t = RpgRegras.CHAIN_JANELA
	acao = {}
	heroi.pose = -1


## Pode começar outra coisa agora? (livre, ou no fim da animação do golpe anterior)
func livre() -> bool:
	return not caido and esquiva_t >= 0.2 and (acao.is_empty() or acao.t >= acao.livre) and parry_t > 0.32


func gastar(e: float, m := 0.0) -> bool:
	if est < e or mp < m:
		falta_est = 0.4
		return false
	est -= e
	mp -= m
	descanso = 0.0
	return true


func apertou(tecla: String) -> void:
	if caido:
		return
	match tecla:
		"atacar":
			var a := arma()
			if not a.is_empty() and a.arma == "arco":
				if livre() and espera_basico <= 0.0:
					arco_t = 0.0
			else:
				basico()
		"parry": aparar()
		"esquiva": esquivar()
		"skill1": usar_skill(0)
		"skill2": usar_skill(1)
		"skill3": usar_skill(2)
		"arma1": trocar_arma(0)
		"arma2": trocar_arma(1)
		"arma3": trocar_arma(2)
		"proxima":
			for i in 2:
				var v := (vaga + 1 + i) % 3
				if not RpgFicha.arma(v).is_empty():
					trocar_arma(v)
					break
		"pocao1": beber(RpgFicha.d.atalhos[0])
		"pocao2": beber(RpgFicha.d.atalhos[1])
		"pocao3": beber(RpgFicha.d.atalhos[2])


func basico(pesado := false) -> void:
	if not livre() or espera_basico > 0.0:
		return
	var it := arma()
	if it.is_empty():
		return
	var a: Dictionary = RpgRegras.ARMAS[it.arma]
	if not gastar(20.0 if pesado else float(a.est)):
		return
	var periodo := 1.0 / RpgFicha.velocidade(it) * (1.7 if pesado else 1.0)
	alterna = not alterna
	_virar(mira)
	var anim := "pesado" if pesado else ("estocada" if it.arma in ["lanca", "cajado"] or (alterna and it.arma == "adagas") else "corte")
	animar(anim, 0.8 / periodo)
	Som.tocar("golpe")
	var g := {"mult": float(a.dano) * (2.0 if pesado else 1.0), "pos": float(a.postura) * (3.0 if pesado else 1.0)}
	var passo := mira * 90.0
	var marca: Callable
	if a.get("proj", false):
		marca = func(): atirar(mira, 620.0, a.r * RpgRegras.M, g, {"magia": it.arma == "cajado", "grande": pesado})
	else:
		marca = func():
			var forma := {"forma": "cone", "p": position, "d": mira, "r": a.r * RpgRegras.M * (1.15 if pesado else 1.0), "ang": a.ang}
			campo.fx.corte.rpc(position, mira.angle(), forma.r, forma.ang, Color(1, 1, 1, 0.85) if not pesado else Color("ffd9a0"))
			acertar(forma, g)
	agir("basico", periodo, [[periodo * 0.36, marca]], {"livre": periodo * 0.62, "movel": 0.35, "impulso": passo, "imp_de": periodo * 0.2, "imp_ate": periodo * 0.4})
	fora_combate = 0.0


func _virar(d: Vector2) -> void:
	if d != Vector2.ZERO:
		olhar = d
		heroi.olhar(d)


func _carregar_arco(delta: float) -> void:
	if arco_t < 0.0:
		return
	if not acao.is_empty() or caido:
		arco_t = -1.0
		heroi.pose = -1
		return
	arco_t += delta
	_virar(mira)
	if heroi.animacao != "estocada":
		animar("estocada")
	heroi.pose = 1
	if campo.segurando("atacar"):
		return
	var perfeito := arco_t >= 0.6
	arco_t = -1.0
	heroi.pose = -1
	var it := arma()
	var a: Dictionary = RpgRegras.ARMAS.arco
	if not gastar(float(a.est)):
		return
	var periodo := 1.0 / RpgFicha.velocidade(it)
	espera_basico = periodo * 0.6
	animar("estocada", 2.4)
	heroi.tempo = 0.3
	atirar(mira, 820.0 * (1.3 if perfeito else 1.0), a.r * RpgRegras.M, {"mult": 1.15 * (1.25 if perfeito else 1.0), "pos": 2.0, "puxada": perfeito}, {"grande": perfeito})
	Som.tocar("dash")
	agir("basico", periodo * 0.4, [], {"livre": periodo * 0.2, "movel": 0.6})


func esquivar() -> void:
	# a esquiva cancela quase tudo, menos o meio de outra esquiva
	if caido or esquiva_t < 0.38 or acao.get("preso", false) or parry_t < 0.2:
		return
	if not gastar(RpgFicha.custo_esquiva()):
		return
	if acao.has("skill"):
		_terminar_acao()
	acao = {}
	arco_t = -1.0
	heroi.pose = -1
	esquiva_t = 0.0
	var mov := campo.direcao_andar()
	esquiva_dir = mov if mov != Vector2.ZERO else -mira
	_virar(esquiva_dir)
	animar("correr", 2.5)
	campo.fx.rastro.rpc(position, heroi.id, esquiva_dir)
	Som.tocar("dash")


func aparar() -> void:
	if not livre() or parry_t < 0.4:
		return
	if not gastar(10.0):
		return
	if acao.has("skill"):
		_terminar_acao()
	arco_t = -1.0
	parry_t = 0.0
	_virar(mira)
	animar("estocada")
	heroi.pose = 0
	agir("parry", 0.34, [], {"livre": 0.32})


func trocar_arma(i: int) -> void:
	if i == vaga or RpgFicha.arma(i).is_empty() or caido or esquiva_t < 0.1:
		return
	var instantanea: bool = acao.get("swap", false) and acao.t >= acao.livre_swap
	if not acao.is_empty() and not instantanea and acao.t < acao.livre:
		return
	var antes := arma()
	if RpgRegras.MATERIAIS[antes.cabo].get("troca", false):
		instantanea = true
	var veio_de_skill: bool = acao.has("skill") or chain_t > 0.0
	if acao.has("skill"):
		_terminar_acao()
	acao = {}
	arco_t = -1.0
	heroi.pose = -1
	vaga = i
	espera_basico = 0.0
	mostrar_arma()
	Som.tocar("postura")
	if instantanea:
		campo.fx.texto(position + Vector2(0, -74), "SWAP!", Color("7dff9a"), 18)
		campo.hud_pulo = 0.4
	else:
		var t := 0.25 * clampf(1.0 - RpgFicha.atr("DES") * 0.003, 0.4, 1.0)
		if veio_de_skill:
			chain_t = RpgRegras.CHAIN_JANELA
		agir("troca", t, [], {"movel": 1.0})


func beber(k: String) -> void:
	if pocao_t > 0.0 or int(RpgFicha.d.pocoes[k]) < 1 or RpgFicha.nivelado:
		return
	RpgFicha.d.pocoes[k] = int(RpgFicha.d.pocoes[k]) - 1
	pocao_t = 6.0
	match k:
		"hp": hp = minf(hp_max, hp + hp_max * 0.4)
		"mp": mp = minf(RpgFicha.mp_max(), mp + RpgFicha.mp_max() * 0.5)
		"est": est = RpgFicha.est_max()
	Som.tocar("cura")
	campo.fx.anel.rpc(position, 40.0, RpgRegras.POCOES[k].cor)


# ------------------------------------------------------------ habilidades

func usar_skill(i: int) -> void:
	var it := arma()
	if it.is_empty():
		return
	var sid: String = RpgFicha.ativas(it.arma)[i]
	if sid == "":
		campo.avisar("Essa habilidade abre na Maestria %d desta arma" % [1, 10, 25][i])
		return
	fazer_skill(sid)


func fazer_skill(sid: String) -> bool:
	var s: Dictionary = RpgRegras.SKILLS[sid]
	if not livre() or recargas.get(sid, 0.0) > 0.0:
		return false
	var em_chain: bool = chain_t > 0.0 or acao.get("abre_chain", false)
	if not gastar(float(s.est) * (0.5 if em_chain else 1.0), float(s.mp)):
		return false
	acao = {}
	arco_t = -1.0
	heroi.pose = -1
	chain = mini(chain + 1, 4) if em_chain else 0
	chain_t = 0.0
	recargas[sid] = s.cd
	fora_combate = 0.0
	if chain > 0:
		campo.fx.texto(position + Vector2(0, -78), "CHAIN x%d" % (chain + 1), Color("5fc8ff").lerp(Color("ff9d3c"), chain / 4.0), 20)
		Som.tocar("switch")
		if arma().arma == "cajado" and chain == 2: # Ressonância Arcana
			mp = minf(RpgFicha.mp_max(), mp + 12.0)
	else:
		Som.tocar("magia" if s.get("magia", false) else "golpe")
	_virar(mira)
	var hits: int = maxi(1, int(s.hits))
	var g := {"mult": float(s.mult) / hits, "pos": float(s.pos) / hits, "skill": sid, "chain": chain}
	for k in ["sangra", "estoura", "ignora", "lento", "empurra", "bonus_stagger", "bonus_longe"]:
		if s.has(k):
			g[k] = s[k]
	var m := RpgRegras.M
	var ini: float = s.get("atraso", 0.14) if s.tipo == "proj" else 0.14
	var gap := 0.075
	var marcas := []
	var fim: float = ini + gap * (hits - 1)
	var extra := {"skill": sid, "livre": fim + 0.07, "livre_swap": fim, "swap": s.get("swap", false), "errou": s.tipo in ["cone", "linha", "area", "atravessa"]}
	if s.get("movel", false):
		extra.movel = 0.9
	if s.has("avanco"):
		var dist: float = s.avanco * m
		extra.impulso = mira * dist / 0.16
		extra.imp_de = maxf(0.0, ini - 0.12)
		extra.imp_ate = extra.imp_de + 0.16
	if s.has("invuln"):
		invuln = s.invuln
	var d := mira
	match s.tipo:
		"cone", "area", "linha":
			animar("pesado" if s.mult >= 1.7 and hits == 1 else ("estocada" if s.tipo == "linha" else "corte"), 0.8 / (fim + 0.22))
			for h in hits:
				marcas.append([ini + gap * h, func():
					var f := {"forma": "circulo" if s.tipo == "area" else s.tipo, "p": position, "d": d, "r": s.r * m, "ang": s.get("ang", 360.0), "larg": s.get("larg", 1.0) * m}
					if s.tipo == "linha":
						f.p = position - d * (float(s.get("avanco", 0.0)) * m * 0.6)
						campo.fx.estocada.rpc(f.p, d.angle() + randf_range(-0.12, 0.12) * float(hits > 1), f.r, f.larg, _cor_skill())
					else:
						campo.fx.corte.rpc(position, d.angle() + h * 0.9, f.r, minf(f.ang, 200.0), _cor_skill())
					acertar(f, g)])
			agir("skill", fim + 0.3, marcas, extra)
		"atravessa":
			animar("estocada", 2.4)
			var alvo := campo.alvo_na_mira(self, s.r * m)
			invuln = 0.25
			if alvo == null:
				extra.impulso = d * 900.0
				extra.imp_de = 0.0
				extra.imp_ate = 0.16
			else:
				campo.fx.rastro.rpc(position, heroi.id, d)
				var lado: Vector2 = -alvo.olhar if alvo.olhar != Vector2.ZERO else d
				position = campo.andar(alvo.position, alvo.position + lado * (alvo.raio + 30.0), raio)
				d = -lado
				_virar(d)
				marcas.append([0.1, func():
					campo.fx.corte.rpc(position, d.angle(), 90.0, 120.0, _cor_skill())
					acertar({"forma": "cone", "p": position, "d": d, "r": 2.2 * m, "ang": 160.0}, g)
					prox_crit = true])
			agir("skill", 0.34, marcas, extra)
		"proj":
			animar("estocada", 0.8 / (ini + 0.3))
			var leque := 0.13 if hits > 1 else 0.0
			for h in hits:
				marcas.append([ini + (0.03 * h), func(): atirar(d.rotated(leque * (h - (hits - 1) * 0.5)), s.vel, s.r * m, g, {"magia": s.get("magia", false), "grande": s.get("grande", false), "fura": s.get("atravessa", false), "guiado": s.get("guiado", false)})])
			agir("skill", ini + 0.3, marcas, extra)
		"alvo":
			var centro := position + (campo.ponto_mira() - position).limit_length(s.alcance * m)
			animar("pesado", 1.6)
			var espera: float = s.atraso
			if s.get("instante_stagger", false):
				for e: Node2D in campo.alvos({"forma": "circulo", "p": centro, "d": d, "r": s.r * m}):
					if e is RpgInimigo and e.atordoado > 0.0:
						espera = 0.15
			campo.fx.marca.rpc(centro, s.r * m, espera, _cor_skill())
			if s.get("salta", false):
				invuln = 0.4
				extra.impulso = (centro - position) / 0.4
				extra.imp_de = 0.0
				extra.imp_ate = 0.4
				extra.livre = 0.5
				extra.livre_swap = 0.45
			else:
				extra.livre = 0.25
			var golpes := func():
				for h in hits:
					campo.depois(h * 0.12, func():
						campo.fx.explosao.rpc(centro, s.r * m, _cor_skill())
						acertar({"forma": "circulo", "p": centro, "d": d, "r": s.r * m}, g))
			campo.depois(espera, golpes)
			agir("skill", extra.livre + 0.2, [], extra)
		"aparar":
			animar("estocada")
			heroi.pose = 0
			extra.livre = float(s.janela) + 0.12
			extra.errou = true
			extra.aparando = s.janela
			agir("aparar", float(s.janela) + 0.25, [], extra)
		"blink":
			var mov := campo.direcao_andar()
			var para := mov if mov != Vector2.ZERO else d
			campo.fx.anel.rpc(position, 30.0, Color("b58cff"))
			position = campo.andar(position, position + para * s.r * m, raio, true)
			campo.fx.anel.rpc(position, 45.0, Color("b58cff"))
			agir("skill", 0.18, [], {"skill": sid, "livre": 0.08, "livre_swap": 0.08})
	return true


func _cor_skill() -> Color:
	return Color("8fd8ff").lerp(Color("ffb060"), chain / 4.0)


func atirar(d: Vector2, vel: float, alcance: float, g: Dictionary, op := {}) -> void:
	campo.lancar(self, position + Vector2(0, -22) + d * 26.0, d, vel, alcance, g, op)


## Aplica o golpe em tudo que estiver na forma. Devolve quantos acertou.
func acertar(forma: Dictionary, g: Dictionary) -> int:
	var lista := campo.alvos(forma)
	for e: Node2D in lista:
		var origem: Vector2 = position
		golpear(e, g, (e.position - origem).normalized())
	if not lista.is_empty():
		if acao.has("skill"):
			acao.errou = false
		campo.tremer(2.0 + float(g.mult) * 1.5)
	return lista.size()


func golpear(e: Node2D, g: Dictionary, d: Vector2) -> void:
	var it := arma()
	var costas: bool = d.dot(e.olhar) > 0.35
	var certo: bool = costas or prox_crit or presa.has(e.id) or (g.get("puxada", false) and e is RpgInimigo and e.em_aviso())
	var crit := certo or randf() < RpgFicha.chance_critico()
	prox_crit = false
	if presa.has(e.id):
		presa.erase(e.id)
	var bruto := RpgFicha.bruto(it)
	var dano := bruto * float(g.mult) * (1.0 + 0.15 * int(g.get("chain", 0))) * (RpgFicha.mult_critico() if crit else 1.0)
	if costas and it.arma == "adagas":
		dano *= 1.2
	if g.has("bonus_longe") and position.distance_to(e.position) > 6.0 * RpgRegras.M:
		dano *= 1.0 + float(g.bonus_longe)
	var pos := float(g.pos) * (1.0 + RpgFicha.atr("FOR") / 200.0)
	var ponta: bool = it.arma == "lanca" and position.distance_to(e.position) - e.raio > 1.7 * RpgRegras.M
	if ponta:
		dano *= 1.2
		pos *= 1.2
	var info := {"dano": dano, "pos": pos, "crit": crit, "costas": costas, "d": d, "bruto": bruto, "skill": g.get("skill", ""), "chain": int(g.get("chain", 0))}
	for k in ["ignora", "estoura", "lento", "empurra", "bonus_stagger"]:
		if g.has(k):
			info[k] = g[k]
	var sangra := int(g.get("sangra", 0)) + (1 if costas and it.arma == "adagas" else 0)
	if sangra > 0:
		info.sangra = sangra
	if crit and g.get("skill", "") == "eclipse":
		recargas["eclipse"] = maxf(0.0, recargas.get("eclipse", 0.0) - 1.0)
	if int(g.get("chain", 0)) == 2 and not acao.get("completa", false):
		info.completa = true # Skill Chain completa: +15 de postura, uma vez por habilidade
		if not acao.is_empty():
			acao.completa = true
	fora_combate = 0.0
	Som.tocar("acerto")
	campo.mandar_golpe(e, info)
	if e is RpgInimigo and RpgFicha.ganhar_maestria(it.arma, 1):
		campo.subiu_maestria(it.arma)


# ------------------------------------------------------------ defesa

## Um golpe inimigo chegou em mim. "quem" pode ser um inimigo ou o adversário do duelo.
func receber(g: Dictionary, quem: Node2D) -> String:
	if caido or invuln > 0.0:
		return "nada"
	if esquiva_t < RpgRegras.ESQUIVA_TOTAL:
		if esquiva_t < RpgRegras.ESQUIVA_PERFEITA:
			_esquiva_perfeita(quem)
			return "perfeita"
		return "nada"
	var pode: bool = g.get("parry", true)
	if acao.get("tipo", "") == "aparar" and acao.t < acao.aparando:
		_contra_ataque(quem, g)
		return "parry"
	var noturno: bool = quem is RpgInimigo and quem.tipo == "kaelen"
	if pode and parry_t < RpgFicha.janela_parry(arma(), noturno):
		_parry_perfeito(quem, g)
		return "parry"
	levar_dano(float(g.dano) * RpgRegras.reducao(RpgFicha.defesa()), g.get("forca", "") == "pesado")
	return "dano"


func levar_dano(v: float, forte := false) -> void:
	v = maxf(1.0, v * randf_range(0.95, 1.05))
	hp -= v
	fora_combate = 0.0
	chain = 0
	chain_t = 0.0
	RpgFicha.d.parries_seguidos = 0
	campo.luta.recebido += v
	campo.fx.numero.rpc(position + Vector2(0, -60), v, "ferido")
	campo.tremer(10.0 if forte else 6.0)
	Som.tocar("ferido")
	arco_t = -1.0
	heroi.pose = -1
	if hp <= 0.0:
		campo.derrubado()
		return
	if not acao.has("skill") or forte:
		animar("atingido")
		agir("dor", 0.28 if not forte else 0.5, [], {"livre": 0.22 if not forte else 0.45})
	invuln = 0.35


func cair() -> void:
	hp = 0.0
	caido = true
	caido_t = 0.0
	acao = {}
	animar("morrer")


func levantar(parte: float) -> void:
	caido = false
	hp = hp_max * parte
	est = RpgFicha.est_max()
	invuln = 1.5
	animar("parado")


func _premio_parry() -> void:
	est = minf(RpgFicha.est_max(), est + 25.0 + RpgFicha.passiva("parry_est"))
	campo.luta.parries += 1
	RpgFicha.d.parries_seguidos = int(RpgFicha.d.parries_seguidos) + 1
	if int(RpgFicha.d.parries_seguidos) >= 100 and RpgFicha.dar_titulo("espelho"):
		campo.novo_titulo("espelho")
	Som.tocar("aparo")
	campo.fx.parry.rpc(position)
	campo.tremer(5.0)
	campo.pausa_curta()


func _parry_perfeito(quem: Node2D, g: Dictionary) -> void:
	parry_t = 99.0
	invuln = 0.3
	acao = {}
	heroi.pose = -1
	animar("corte", 2.0)
	_premio_parry()
	campo.mandar_parry(quem, 25.0, g.get("quebra", false))


func _contra_ataque(quem: Node2D, g: Dictionary) -> void:
	var sid: String = acao.skill
	var s: Dictionary = RpgRegras.SKILLS[sid]
	invuln = 0.45
	heroi.pose = -1
	_premio_parry()
	campo.mandar_parry(quem, 0.0, g.get("quebra", false))
	var golpe := {"mult": float(s.mult), "pos": float(s.pos), "skill": sid, "chain": chain}
	if s.get("costas", false) and is_instance_valid(quem) and quem.position.distance_to(position) < 7.0 * RpgRegras.M:
		position = campo.andar(quem.position, quem.position - quem.olhar * (quem.raio + 28.0), raio)
		_virar(quem.position - position)
	animar("corte", 2.2)
	agir("skill", 0.3, [[0.05, func():
		if s.has("area"):
			campo.fx.explosao.rpc(position, s.area * RpgRegras.M, Color("b58cff"))
			acertar({"forma": "circulo", "p": position, "d": olhar, "r": s.area * RpgRegras.M}, golpe)
		elif is_instance_valid(quem) and quem.position.distance_to(position) < 4.0 * RpgRegras.M:
			campo.fx.corte.rpc(position, (quem.position - position).angle(), 100.0, 140.0, Color("ffd76a"))
			golpear(quem, golpe, (quem.position - position).normalized())]], {"skill": sid, "livre": 0.12, "livre_swap": 0.1})


func _esquiva_perfeita(quem: Node2D) -> void:
	esquiva_t = RpgRegras.ESQUIVA_PERFEITA # um golpe só conta uma vez
	invuln = 0.2
	est = minf(RpgFicha.est_max(), est + 12.0)
	if is_instance_valid(quem):
		presa[quem.id] = 3.0
		campo.mandar_lento(quem)
	campo.fx.texto(position + Vector2(0, -78), "ESQUIVA PERFEITA", Color("9fe8ff"), 18)
	campo.fx.anel.rpc(position, 50.0, Color("9fe8ff"))
	Som.tocar("postura")


# ------------------------------------------------------------ rede e desenho

func estado() -> Array:
	return [position, olhar, heroi.animacao, n_anim, heroi.ritmo, heroi.pose, heroi.arma, heroi.brilho, hp, hp_max, caido, int(RpgFicha.d.nivel), heroi.id]


func aplicar(e: Array) -> void:
	destino = e[0]
	if position.distance_to(destino) > 260.0:
		position = destino
	olhar = e[1]
	heroi.olhar(olhar)
	if e[3] != n_anim:
		n_anim = e[3]
		heroi.tocar(e[2], true, e[4])
	heroi.pose = e[5]
	if heroi.arma != e[6]:
		heroi.equipar(e[6])
	heroi.brilho = e[7]
	hp = e[8]
	hp_max = e[9]
	caido = e[10]
	nivel = e[11]
	if heroi.id != e[12]:
		heroi.vestir(e[12])


func _draw() -> void:
	if not local:
		var f := ThemeDB.fallback_font
		var rival := campo.eh_rival(id)
		var aliado := campo.aliado(id)
		var cor_nome := Color("ff8a7a") if rival else (Color("7fc4ff") if aliado else Color("9fe8ff"))
		draw_string_outline(f, Vector2(-80, -74), nome, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 4, Color(0, 0, 0, 0.7))
		draw_string(f, Vector2(-80, -74), nome, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, cor_nome)
		draw_rect(Rect2(-24, -70, 48, 5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-24, -70, 48.0 * clampf(hp / maxf(hp_max, 1.0), 0.0, 1.0), 5), Color("f0503c") if rival else (Color("4aa8ff") if aliado else Color("6fe06f")))
	if caido and not local and campo.duelos.posso_levantar(id):
		draw_string(ThemeDB.fallback_font, Vector2(-80, 24), RpgToque.dica("Segure G para levantar", "Segure para levantar"), HORIZONTAL_ALIGNMENT_CENTER, 160, 13, Color("ffd76a"))
	if arco_t >= 0.0:
		draw_arc(Vector2(0, -28), 30.0, -PI / 2, -PI / 2 + TAU * minf(arco_t / 0.6, 1.0), 24, Color("ffd76a") if arco_t >= 0.6 else Color(1, 1, 1, 0.6), 3.0)
