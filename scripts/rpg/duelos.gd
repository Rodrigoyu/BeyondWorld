class_name RpgDuelos
extends Node
## Duelos de um contra um e em times (até 2 contra 2). O host decide: confere os times, conta quem caiu e
## anuncia o fim. Cada aparelho cuida só da vida do próprio jogador, como no resto do jogo.

const TEMPO_CONVITE := 30.0

var campo: RpgCampo
var convidado := {} ## convite que recebi: {n, times, nivelado}
var resumo := {} ## o que aparece na tela depois do duelo
var _atual := {} ## times e nomes do duelo em andamento, mesmo que eu só esteja olhando
var _proposta := {} ## só no host
var _luta := {} ## só no host
var _n := 0


func _process(delta: float) -> void:
	if not campo.duelo.is_empty() and campo.duelo.espera <= 0.0:
		campo.duelo.t += delta
	if not resumo.is_empty():
		resumo.mostra -= delta
		if resumo.mostra <= 0.0:
			resumo = {}
	if not _luta.is_empty():
		_luta.t += delta
	if not _proposta.is_empty():
		_proposta.t += delta
		if _proposta.t > TEMPO_CONVITE:
			_desfazer("O convite de duelo expirou")


func _nome(id: int) -> String:
	return campo.jogadores[id].nome if campo.jogadores.has(id) else str(_atual.get("nomes", {}).get(id, "Alguém"))


# ------------------------------------------------------------ convite

func pedir(times: Array, nivelado: bool) -> void:
	campo.avisar("Convite de duelo enviado")
	pedir_duelo.rpc_id(1, times, nivelado)


@rpc("any_peer", "call_local", "reliable")
func pedir_duelo(times: Array, nivelado: bool) -> void:
	if not campo.sou_host():
		return
	var de := campo._quem()
	var erro := _problema(times)
	if erro != "":
		campo.falar.rpc_id(de, erro)
		return
	_n += 1
	_proposta = {"n": _n, "times": times, "nivelado": nivelado, "de": de, "faltam": (times[0] + times[1]).filter(func(id): return id != de), "t": 0.0}
	for id in _proposta.faltam:
		convite_duelo.rpc_id(id, _n, de, times, nivelado)


## "" se o duelo pode acontecer; senão, o motivo.
func _problema(times: Array) -> String:
	if times.size() != 2:
		return "Times inválidos"
	var vistos := []
	for t in times:
		if not t is Array or t.is_empty() or t.size() > 2:
			return "Cada time precisa ter 1 ou 2 jogadores"
		for id in t:
			if not campo.jogadores.has(id) or id in vistos:
				return "Alguém desse duelo não está mais no mundo"
			vistos.append(id)
			if campo.jogadores[id].caido:
				return "%s está caído" % _nome(id)
			if campo.trocas.ocupado(id):
				return "%s está no meio de uma troca" % _nome(id)
	if not _luta.is_empty():
		return "Já existe um duelo acontecendo"
	if not _proposta.is_empty():
		return "Já existe um convite de duelo esperando resposta"
	return ""


@rpc("authority", "call_local", "reliable")
func convite_duelo(n: int, de: int, times: Array, nivelado: bool) -> void:
	convidado = {"n": n, "times": times, "nivelado": nivelado}
	if campo.eu.caido or not campo.duelo.is_empty():
		responder(false)
		return
	campo.convite.emit(de, _nome(de), nivelado)


func texto_times() -> String:
	if convidado.is_empty() or convidado.times[0].size() + convidado.times[1].size() < 3:
		return ""
	var s := ""
	for t in 2:
		s += "\nTime %s: %s" % ["AB"[t], " e ".join(convidado.times[t].map(_nome))]
	return s


func responder(sim: bool) -> void:
	if convidado.is_empty():
		return
	var n: int = convidado.n
	convidado = {}
	responder_duelo.rpc_id(1, n, sim)


@rpc("any_peer", "call_local", "reliable")
func responder_duelo(n: int, sim: bool) -> void:
	var q := campo._quem()
	if not campo.sou_host() or _proposta.is_empty() or _proposta.n != n or not q in _proposta.faltam:
		return
	if not sim:
		_desfazer("%s recusou o duelo" % _nome(q))
		return
	_proposta.faltam.erase(q)
	if not _proposta.faltam.is_empty():
		return
	var p := _proposta
	_proposta = {}
	var erro := _problema(p.times) # algo pode ter mudado enquanto esperavam
	if erro != "":
		_proposta = p
		_desfazer(erro)
		return
	_luta = {"n": n, "times": p.times, "t": -3.0, "caidos": [], "levantados": [], "dano": {}, "parries": {}, "saiu": ""}
	duelo_comecou.rpc(n, p.times, p.nivelado)


func _desfazer(motivo: String) -> void:
	var p := _proposta
	_proposta = {}
	var quem: Array = p.times[0] + p.times[1]
	if not p.de in quem:
		quem.append(p.de)
	for id in quem:
		if campo.jogadores.has(id):
			convite_desfeito.rpc_id(id, p.n, motivo)


@rpc("authority", "call_local", "reliable")
func convite_desfeito(n: int, motivo: String) -> void:
	if convidado.get("n", -1) == n:
		convidado = {}
		campo.convite_sumiu.emit()
	campo.avisar(motivo)


# ------------------------------------------------------------ a luta

@rpc("authority", "call_local", "reliable")
func duelo_comecou(n: int, times: Array, nivelado: bool) -> void:
	var eu := campo.eu
	if eu == null: # ainda estou entrando no mundo
		return
	var nomes := {}
	campo.duelistas = {}
	for t in 2:
		for id in times[t]:
			nomes[id] = _nome(id)
			campo.duelistas[id] = t
	_atual = {"n": n, "times": times, "nomes": nomes}
	campo.grupo_mudou.emit()
	campo.mostrar_faixa("DUELO: %s x %s" % [_lista(times[0]), _lista(times[1])])
	Som.tocar("chefe")
	if not campo.duelistas.has(eu.id):
		return
	campo.fechar_menu.emit()
	var meu: int = campo.duelistas[eu.id]
	resumo = {}
	campo.duelo = {"n": n, "times": times, "nomes": nomes, "meu": meu, "nivelado": nivelado, "espera": 3.0, "t": 0.0, "caidos": [], "levantados": [], "antes": [eu.hp, eu.mp, eu.est]}
	RpgFicha.nivelado = nivelado
	eu.encher()
	eu.postura = 0.0
	eu.acao = {}
	var y: float = (times[meu].find(eu.id) - (times[meu].size() - 1) / 2.0) * 120.0
	eu.position = RpgChao.ARENA + Vector2(-150 if meu == 0 else 150, y)
	campo._camera.position = eu.position
	campo.depois(3.0, func():
		if campo.duelo.get("n", -1) == n:
			campo.duelo.espera = 0.0
			campo.mostrar_faixa("COMEÇOU!"))


func _lista(ids: Array) -> String:
	return " e ".join(ids.map(func(id): return str(_atual.nomes.get(id, "?"))))


@rpc("any_peer", "call_local", "reliable")
func golpe_duelo(dano: float, pos: float, crit: bool) -> void:
	var q := campo._quem()
	var eu := campo.eu
	if campo.duelo.is_empty() or campo.duelo.espera > 0.0 or not campo.eh_rival(q) or not campo.jogadores.has(q) or eu.caido:
		return
	var n: int = campo.duelo.n
	var antes := eu.hp
	if eu.receber({"dano": dano * (2.0 if eu.acao.get("tonto", false) else 1.0), "forca": "leve"}, campo.jogadores[q]) != "dano":
		return
	anotar.rpc_id(1, n, "dano", q, antes - maxf(eu.hp, 0.0))
	if eu.caido:
		return
	eu.invuln = 0.08 # em duelo, combos precisam funcionar
	eu.postura += pos
	if crit:
		campo.tremer(8.0)
	if eu.postura >= 100.0:
		eu.postura = 0.0
		eu.animar("atingido")
		eu.agir("dor", 1.5, [], {"livre": 1.5, "preso": true, "tonto": true})
		campo.fx.texto_todos.rpc(eu.position + Vector2(0, -80), "ATORDOADO!", Color("ffd23c"))


## Aparei o golpe deste adversário.
func aparou(id: int, pos: float) -> void:
	if campo.duelo.is_empty():
		return
	aparado_duelo.rpc_id(id, pos)
	anotar.rpc_id(1, campo.duelo.n, "parries", campo.eu.id, 1.0)


@rpc("any_peer", "call_local", "reliable")
func aparado_duelo(pos: float) -> void:
	if not campo.eh_rival(campo._quem()) or campo.eu.caido:
		return
	campo.eu.postura = minf(99.0, campo.eu.postura + pos)
	campo.eu.animar("atingido")
	campo.eu.agir("dor", 0.6, [], {"livre": 0.6, "preso": true})


## O host guarda os números do resumo.
@rpc("any_peer", "call_local", "reliable")
func anotar(n: int, o_que: String, id: int, v: float) -> void:
	if _luta.get("n", -1) == n and o_que in ["dano", "parries"]:
		_luta[o_que][id] = float(_luta[o_que].get(id, 0.0)) + v


# ------------------------------------------------------------ cair, levantar e desistir

func cai() -> void:
	campo.eu.cair()
	Som.tocar("derrota")
	var n: int = campo.duelo.n
	(func(): caiu.rpc_id(1, n)).call_deferred() # depois de anotar o último golpe


func desistir() -> void:
	if not campo.duelo.is_empty():
		campo.eu.cair()
		desistiu.rpc_id(1, campo.duelo.n)


@rpc("any_peer", "call_local", "reliable")
func caiu(n: int) -> void:
	_fora(n, campo._quem(), false)


@rpc("any_peer", "call_local", "reliable")
func desistiu(n: int) -> void:
	_fora(n, campo._quem(), true)


func _fora(n: int, id: int, de_vez: bool) -> void:
	if not campo.sou_host() or _luta.get("n", -1) != n or not id in _luta.times[0] + _luta.times[1]:
		return
	if not id in _luta.caidos:
		_luta.caidos.append(id)
	if de_vez and not id in _luta.levantados:
		_luta.levantados.append(id)
	placar.rpc(n, _luta.caidos, _luta.levantados)
	var de_pe := [0, 0]
	for t in 2:
		for q in _luta.times[t]:
			if not q in _luta.caidos:
				de_pe[t] += 1
	if de_pe[0] > 0 and de_pe[1] > 0:
		return
	var l := _luta
	_luta = {}
	duelo_acabou.rpc(n, 0 if de_pe[0] > 0 else (1 if de_pe[1] > 0 else -1), maxf(l.t, 0.0), l.dano, l.parries, l.saiu)


@rpc("authority", "call_local", "reliable")
func placar(n: int, caidos: Array, levantados: Array) -> void:
	if campo.duelo.get("n", -1) == n:
		campo.duelo.caidos = caidos.duplicate()
		campo.duelo.levantados = levantados.duplicate()


## Fora de duelo, qualquer amigo. Em duelo, só o parceiro, e uma vez cada um.
func posso_levantar(id: int) -> bool:
	if campo.duelo.is_empty():
		return not campo.em_duelo(id)
	return campo.aliado(id) and id in campo.duelo.caidos and not id in campo.duelo.levantados


func texto_caido() -> String:
	var d := campo.duelo
	if d.times[d.meu].size() < 2 or campo.eu.id in d.levantados:
		return "Você está fora desta luta"
	return RpgToque.dica("Seu parceiro pode levantar você segurando G", "Seu parceiro pode levantar você")


@rpc("any_peer", "call_local", "reliable")
func pedir_levantar(n: int, id: int) -> void:
	var q := campo._quem()
	if not campo.sou_host() or _luta.get("n", -1) != n or not id in _luta.caidos or id in _luta.levantados or q in _luta.caidos:
		return
	if campo.duelistas.get(q, -1) != campo.duelistas.get(id, -2):
		return
	_luta.caidos.erase(id)
	_luta.levantados.append(id)
	levantou.rpc(n, id, _luta.caidos, _luta.levantados)


@rpc("authority", "call_local", "reliable")
func levantou(n: int, id: int, caidos: Array, levantados: Array) -> void:
	placar(n, caidos, levantados)
	if campo.duelo.get("n", -1) == n and id == campo.eu.id:
		campo.eu.levantar(0.4)
		campo.avisar("Seu parceiro levantou você! Só dá uma vez.")


# ------------------------------------------------------------ fim

@rpc("authority", "call_local", "reliable")
func duelo_acabou(n: int, venc: int, t: float, dano: Dictionary, parries: Dictionary, saiu_nome: String) -> void:
	if _atual.get("n", -1) != n:
		return
	var a := _atual
	campo.duelistas = {}
	var em_time: bool = a.times[0].size() + a.times[1].size() > 2
	var ganhou := _lista(a.times[venc]) if venc >= 0 else ""
	if venc < 0:
		campo.mostrar_faixa("EMPATE")
	else:
		campo.mostrar_faixa("TIME %s VENCEU" % "AB"[venc] if em_time else "%s VENCEU O DUELO" % ganhou.to_upper())
	Som.tocar("nivel")
	if campo.duelo.get("n", -1) == n:
		var meu: int = campo.duelo.meu
		resumo = {"times": a.times, "nomes": a.nomes, "meu": meu, "venc": venc, "dano": dano, "parries": parries, "t": t, "mostra": 9.0,
			"titulo": "EMPATE" if venc < 0 else ("VITÓRIA" if venc == meu else "DERROTA"),
			"texto": "%s   Tempo: %d:%02d%s" % ["Vencedores: " + ganhou if em_time and venc >= 0 else ("Vencedor: " + ganhou if venc >= 0 else "Ninguém ficou de pé"), int(t) / 60, int(t) % 60, "   (%s saiu)" % saiu_nome if saiu_nome != "" else ""]}
		_fechar()
	campo.grupo_mudou.emit()


## Tudo volta a ser como era antes do duelo.
func _fechar() -> void:
	var eu := campo.eu
	var antes: Array = campo.duelo.antes
	campo.duelo = {}
	RpgFicha.nivelado = false
	eu.caido = false
	eu.acao = {}
	eu.postura = 0.0
	eu.heroi.pose = -1
	eu.animar("parado")
	eu.hp_max = RpgFicha.hp_max()
	eu.hp = clampf(antes[0], 1.0, eu.hp_max)
	eu.mp = minf(antes[1], RpgFicha.mp_max())
	eu.est = minf(antes[2], RpgFicha.est_max())
	eu.invuln = 1.5


## Alguém caiu da conexão ou fechou o jogo (chamado em todos os aparelhos; só o host decide).
func saiu(id: int) -> void:
	if not campo.sou_host():
		return
	if not _proposta.is_empty() and (id == _proposta.de or id in _proposta.times[0] + _proposta.times[1]):
		_desfazer("O duelo foi cancelado: alguém saiu")
	if not _luta.is_empty() and campo.duelistas.has(id):
		_luta.saiu = str(_atual.nomes.get(id, ""))
		_fora(_luta.n, id, true)
