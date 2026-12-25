class_name RpgTrocas
extends Node
## Troca segura entre dois jogadores. Cada um guarda o próprio personagem, então a conclusão tem duas fases:
##  1. Os dois confirmam a mesma versão da oferta. Cada aparelho tira os itens da mochila, guarda em
##     RpgFicha.d.troca, salva, e diz ao host que está pronto.
##  2. Com os dois prontos, o host anota a troca como feita, salva, e só então manda entregar.
## Se alguém cair no meio, a reserva continua salva. Ao voltar para esse mundo, o host diz se a troca
## valeu (recebe os itens novos) ou não (recebe os seus de volta). Nada duplica e nada some.

signal convidou(nome: String)
signal abriu
signal mudou

const MAX_ITENS := 8
const TEMPO_CONVITE := 30.0
const TEMPO_FECHAR := 10.0

var campo: RpgCampo
var atual := {} ## a troca aberta, do meu lado: {n, nome, minha, dele, ok: [eu, ele], versao, fase}
var _convite := "" ## convite que recebi
var _oferecer := {} ## item que eu já queria mostrar quando pedi a troca
var _abertas := {} ## só no host
var _conta := 0


func _process(delta: float) -> void:
	for n in _abertas.keys():
		var t: Dictionary = _abertas[n]
		t.t += delta
		if t.fase == "convite" and t.t > TEMPO_CONVITE:
			_desfazer(n, "O convite de troca expirou")
		elif t.fase == "fechando" and t.t > TEMPO_FECHAR:
			_desfazer(n, "A troca demorou demais e foi cancelada. Nada mudou de dono.")


# ------------------------------------------------------------ o que o jogador faz

func pedir(id: int, it := {}) -> void:
	if not atual.is_empty() or not campo.duelo.is_empty() or not campo.jogadores.has(id):
		return
	_oferecer = it
	campo.avisar("Convite de troca enviado para %s" % campo.jogadores[id].nome)
	pedir_troca.rpc_id(1, id)


func responder(sim: bool) -> void:
	if _convite != "":
		responder_troca.rpc_id(1, _convite, sim)
		_convite = ""


func por_ou_tirar(it: Dictionary) -> void:
	var lista: Array = atual.minha.itens.duplicate()
	for q in lista:
		if q.uid == it.uid:
			lista.erase(q)
			_propor(lista, int(atual.minha.ouro))
			return
	if not RpgFicha.pode_descartar(it):
		campo.avisar("Itens em uso, trancados ou únicos não podem ser trocados")
	elif lista.size() >= MAX_ITENS:
		campo.avisar("Cabem %d itens por troca" % MAX_ITENS)
	else:
		lista.append(_limpo(it))
		_propor(lista, int(atual.minha.ouro))


func por_ouro(v: int) -> void:
	_propor(atual.minha.itens, clampi(v, 0, int(RpgFicha.d.ouro)))


func _propor(itens: Array, ouro: int) -> void:
	if atual.get("fase", "") == "aberta":
		atual.minha = {"itens": itens, "ouro": ouro} # já aparece; o host devolve a versão que vale
		atual.ok = [false, false]
		mudar_oferta.rpc_id(1, atual.n, itens, ouro)


func vazia() -> bool:
	return atual.minha.itens.is_empty() and atual.dele.itens.is_empty() and int(atual.minha.ouro) == 0 and int(atual.dele.ouro) == 0


func confirmar(sim: bool) -> void:
	if atual.get("fase", "") == "aberta":
		confirmar_troca.rpc_id(1, atual.n, int(atual.versao), sim)


func cancelar() -> void:
	if atual.get("fase", "") == "aberta":
		cancelar_troca.rpc_id(1, atual.n)


static func _limpo(it: Dictionary) -> Dictionary:
	var c := it.duplicate(true)
	c.erase("pos")
	c.erase("trancado")
	return c


# ------------------------------------------------------------ host: regras

func ocupado(id: int) -> bool:
	for t in _abertas.values():
		if id in t.quem:
			return true
	return false


## A troca "n", se quem chamou faz parte dela e ela está nesta fase.
func _minha_parte(n: String, fase: String) -> Dictionary:
	var t: Dictionary = _abertas.get(n, {})
	return t if campo.sou_host() and not t.is_empty() and t.fase == fase and campo._quem() in t.quem else {}


@rpc("any_peer", "call_local", "reliable")
func pedir_troca(id: int) -> void:
	if not campo.sou_host():
		return
	var de := campo._quem()
	var erro := ""
	if id == de or not campo.jogadores.has(id) or not campo.jogadores.has(de):
		erro = "Esse jogador não está mais no mundo"
	elif ocupado(id) or ocupado(de):
		erro = "Um de vocês já está em outra troca"
	elif campo.duelistas.has(id) or campo.duelistas.has(de):
		erro = "Não dá para trocar durante um duelo"
	if erro != "":
		campo.falar.rpc_id(de, erro)
		return
	_conta += 1
	var n := "%s-%d-%d" % [RpgFicha.mundo_id(), int(Time.get_unix_time_from_system()), _conta]
	_abertas[n] = {"quem": [de, id], "fase": "convite", "t": 0.0, "versao": 0, "ok": {de: false, id: false}, "pronto": {},
		"oferta": {de: {"itens": [], "ouro": 0}, id: {"itens": [], "ouro": 0}}}
	convite_troca.rpc_id(id, n, campo.jogadores[de].nome)


@rpc("any_peer", "call_local", "reliable")
func responder_troca(n: String, sim: bool) -> void:
	var t := _minha_parte(n, "convite")
	if t.is_empty() or campo._quem() != t.quem[1]:
		return
	if not sim:
		_desfazer(n, "%s recusou a troca" % campo.jogadores[t.quem[1]].nome)
		return
	t.fase = "aberta"
	for i in 2:
		troca_abriu.rpc_id(t.quem[i], n, campo.jogadores[t.quem[1 - i]].nome)


@rpc("any_peer", "call_local", "reliable")
func mudar_oferta(n: String, itens: Array, ouro: int) -> void:
	var t := _minha_parte(n, "aberta")
	if t.is_empty() or itens.size() > MAX_ITENS or ouro < 0:
		return
	var vistos := []
	for it in itens:
		if not it is Dictionary or not it.get("tipo", "") in ["arma", "armadura", "acessorio"] or it.get("uid", "") in vistos or RpgRegras.raridade(it) >= 5:
			return
		vistos.append(it.uid)
	t.oferta[campo._quem()] = {"itens": itens, "ouro": ouro}
	t.versao += 1
	for id in t.quem: # mudou alguma coisa: ninguém está de acordo ainda
		t.ok[id] = false
	_mostrar(n)


func _mostrar(n: String) -> void:
	var t: Dictionary = _abertas[n]
	for i in 2:
		var a: int = t.quem[i]
		var b: int = t.quem[1 - i]
		troca_estado.rpc_id(a, n, t.versao, t.oferta[a], t.oferta[b], [t.ok[a], t.ok[b]])


## "versao" garante que a pessoa confirmou a oferta que está valendo, e não a que ela via um instante antes.
@rpc("any_peer", "call_local", "reliable")
func confirmar_troca(n: String, versao: int, sim: bool) -> void:
	var t := _minha_parte(n, "aberta")
	if t.is_empty() or t.versao != versao:
		return
	var algo := false
	for o in t.oferta.values():
		algo = algo or not o.itens.is_empty() or int(o.ouro) > 0
	t.ok[campo._quem()] = sim and algo
	_mostrar(n)
	if t.ok[t.quem[0]] and t.ok[t.quem[1]]:
		t.fase = "fechando"
		t.t = 0.0
		for id in t.quem:
			preparar_troca.rpc_id(id, n, versao)


@rpc("any_peer", "call_local", "reliable")
func pronto_troca(n: String, problema: String) -> void:
	var t := _minha_parte(n, "fechando")
	if t.is_empty():
		return
	if problema != "":
		_desfazer(n, problema)
		return
	t.pronto[campo._quem()] = true
	if t.pronto.size() < 2:
		return
	RpgFicha.d.trocas.append(n) # a partir daqui a troca valeu, aconteça o que acontecer
	while RpgFicha.d.trocas.size() > 200:
		RpgFicha.d.trocas.pop_front()
	if not RpgFicha.salvar():
		RpgFicha.d.trocas.erase(n)
		_desfazer(n, "Não consegui salvar a troca. Nada mudou de dono.")
		return
	_abertas.erase(n)
	for id in t.quem:
		concluir_troca.rpc_id(id, n)


@rpc("any_peer", "call_local", "reliable")
func cancelar_troca(n: String) -> void:
	var t := _minha_parte(n, "aberta")
	if not t.is_empty():
		_desfazer(n, "%s cancelou a troca" % campo.jogadores[campo._quem()].nome)


func _desfazer(n: String, motivo: String) -> void:
	var t: Dictionary = _abertas[n]
	_abertas.erase(n)
	for id in t.quem:
		if campo.jogadores.has(id):
			troca_cancelada.rpc_id(id, n, motivo)


func saiu(id: int) -> void:
	for n in _abertas.keys():
		if id in _abertas[n].quem:
			_desfazer(n, "A troca foi cancelada: o outro jogador saiu")


# ------------------------------------------------------------ o que chega do host

@rpc("authority", "call_local", "reliable")
func convite_troca(n: String, nome: String) -> void:
	_convite = n
	convidou.emit(nome)


@rpc("authority", "call_local", "reliable")
func troca_abriu(n: String, nome: String) -> void:
	atual = {"n": n, "nome": nome, "minha": {"itens": [], "ouro": 0}, "dele": {"itens": [], "ouro": 0}, "ok": [false, false], "versao": 0, "fase": "aberta"}
	abriu.emit()
	var it := _oferecer
	_oferecer = {}
	if not it.is_empty() and not RpgFicha.item(it.uid).is_empty():
		por_ou_tirar(it)


@rpc("authority", "call_local", "reliable")
func troca_estado(n: String, versao: int, minha: Dictionary, dele: Dictionary, ok: Array) -> void:
	if atual.get("n", "") != n:
		return
	atual.versao = versao
	atual.minha = minha.duplicate(true)
	atual.dele = dele.duplicate(true)
	atual.ok = ok
	mudou.emit()


## Fase 1: tira da mochila o que vou dar e guarda na reserva, já salva no aparelho.
@rpc("authority", "call_local", "reliable")
func preparar_troca(n: String, versao: int) -> void:
	var problema := "A oferta mudou. Nada mudou de dono."
	if atual.get("n", "") == n and int(atual.versao) == versao:
		problema = _reservar()
	if problema == "":
		atual.fase = "fechando"
		mudou.emit()
	pronto_troca.rpc_id(1, n, problema)


func _reservar() -> String:
	var d := RpgFicha.d
	var eu_dou: Array = []
	for q: Dictionary in atual.minha.itens:
		var it := RpgFicha.item(q.uid)
		if it.is_empty() or not RpgFicha.pode_descartar(it) or _limpo(it) != q:
			return "Um item da oferta não pode mais ser trocado"
		eu_dou.append(it)
	var ouro := int(atual.minha.ouro)
	if int(d.ouro) < ouro:
		return "%s não tem mais esse ouro" % d.nome
	if d.itens.size() - eu_dou.size() + atual.dele.itens.size() > RpgFicha.espacos():
		return "Falta espaço na mochila de %s" % d.nome
	if not d.troca.is_empty():
		return "%s tem outra troca esperando para ser concluída" % d.nome
	for it in eu_dou:
		d.itens.erase(it)
	d.ouro = int(d.ouro) - ouro
	d.troca = {"n": atual.n, "nome": atual.nome, "dou": eu_dou, "ouro": ouro, "recebo": atual.dele.itens, "recebo_ouro": int(atual.dele.ouro)}
	if not RpgFicha.salvar():
		_soltar_reserva(false)
		return "Não consegui salvar a troca"
	return ""


## Fase 2: a reserva vira os itens novos (sim) ou volta a ser os meus (não).
func _soltar_reserva(sim: bool) -> void:
	var d := RpgFicha.d
	var t: Dictionary = d.troca
	d.troca = {}
	for it: Dictionary in (t.recebo if sim else t.dou):
		if not RpgFicha.item(it.uid).is_empty():
			it.uid = RpgRegras.novo_id()
		d.itens.append(it)
	d.ouro = int(d.ouro) + int(t.recebo_ouro if sim else t.ouro)
	RpgFicha.salvar()
	if sim:
		campo.avisar("Você entregou: %s" % _texto(t.dou, int(t.ouro)))
		campo.avisar("Você recebeu: %s" % _texto(t.recebo, int(t.recebo_ouro)), Color("ffd76a"))
		Som.tocar("moeda")


static func _texto(itens: Array, ouro: int) -> String:
	var l := itens.map(func(it): return RpgRegras.nome_item(it))
	if ouro > 0:
		l.append("%d de ouro" % ouro)
	return ", ".join(l) if not l.is_empty() else "nada"


@rpc("authority", "call_local", "reliable")
func concluir_troca(n: String) -> void:
	if RpgFicha.d.troca.get("n", "") == n:
		_soltar_reserva(true)
	_acabou(n)


@rpc("authority", "call_local", "reliable")
func troca_cancelada(n: String, motivo: String) -> void:
	if RpgFicha.d.troca.get("n", "") == n:
		_soltar_reserva(false)
	if _convite == n:
		_convite = ""
		campo.convite_sumiu.emit()
	_oferecer = {}
	campo.avisar(motivo)
	_acabou(n)


func _acabou(n: String) -> void:
	if atual.get("n", "") == n:
		atual = {}
		mudou.emit()


# ------------------------------------------------------------ troca interrompida

## Ao entrar em um mundo: se ficou uma troca pela metade, pergunta ao host como ela terminou.
func conferir() -> void:
	var t: Dictionary = RpgFicha.d.troca
	if not t.is_empty():
		conferir_troca.rpc_id(1, str(t.n))


@rpc("any_peer", "call_local", "reliable")
func conferir_troca(n: String) -> void:
	if campo.sou_host() and n.begins_with(RpgFicha.mundo_id() + "-") and not _abertas.has(n):
		troca_conferida.rpc_id(campo._quem(), n, n in RpgFicha.d.trocas)


@rpc("authority", "call_local", "reliable")
func troca_conferida(n: String, valeu: bool) -> void:
	if RpgFicha.d.troca.get("n", "") != n:
		return
	_soltar_reserva(valeu)
	campo.avisar("A troca interrompida foi concluída" if valeu else "A troca interrompida foi desfeita: seus itens voltaram")
