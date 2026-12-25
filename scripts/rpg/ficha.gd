class_name RpgFicha
## O personagem do jogador. Fica salvo neste PC e vai junto para o mundo dos amigos.

static var d: Dictionary = {}
static var nivelado := false ## duelo nivelado: todos com os mesmos números
static var arquivo := "user://rpg_jogador.json"


static func novo() -> Dictionary:
	var f := {"versao": 1, "nome": "Jogador", "aparencia": "andarilho", "ip": "", "nivel": 1, "xp": 0, "pontos": 0, "ouro": 60,
		"atr": {}, "itens": [], "loadout": ["", "", ""], "equip": {"cabeca": "", "peito": "", "luvas": "", "botas": "", "ac1": "", "ac2": ""},
		"mat": {"madeira": 6, "nucleo_simples": 4, "couro": 4, "minerio": 3, "fragmento": 2}, "pocoes": {"hp": 5, "mp": 3, "est": 2}, "atalhos": ["hp", "mp", "est"],
		"maestria": {}, "escolhas": {}, "titulos": [], "parries_seguidos": 0, "abates": 0, "respecs": 0,
		"mundo_id": "", "troca": {}, "trocas": [], # troca no meio do caminho e as que este mundo já concluiu (trocas.gd)
		"mundo": {"guardiao": false, "kaelen": false, "hora": 480.0}}
	for a in RpgRegras.ATRIB:
		f.atr[a] = 10
	for k in RpgRegras.ARMAS:
		var it := RpgRegras.nova_arma(k)
		f.itens.append(it)
		f.maestria[k] = {"nivel": 1, "xp": 0}
		var s: Array = RpgRegras.ARMAS[k].skills
		f.escolhas[k] = [s[0], s[2]]
	f.loadout = [f.itens[0].uid, f.itens[2].uid, f.itens[1].uid]
	for p in RpgRegras.PECAS:
		var it := RpgRegras.nova_armadura(p, "media", 1)
		f.itens.append(it)
		f.equip[p] = it.uid
	return f


static func carregar() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--perfil="):
			arquivo = "user://rpg_%s.json" % arg.trim_prefix("--perfil=")
	d = novo()
	if FileAccess.file_exists(arquivo):
		var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(arquivo))
		if lido is Dictionary and lido.has("nivel"):
			d.merge(lido, true)
		else: # não apaga um arquivo que não entendeu
			DirAccess.copy_absolute(arquivo, arquivo + ".com_problema")


static func salvar() -> bool:
	var tmp := arquivo + ".novo"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null or not f.store_string(JSON.stringify(d)):
		return false
	f.close()
	return DirAccess.rename_absolute(tmp, arquivo) == OK


## Identifica o mundo deste jogador, para conferir trocas interrompidas.
static func mundo_id() -> String:
	if str(d.mundo_id) == "":
		var r := RandomNumberGenerator.new()
		r.randomize()
		d.mundo_id = "%08x%08x" % [r.randi(), r.randi()]
	return d.mundo_id


static func item(uid: String) -> Dictionary:
	for it: Dictionary in d.itens:
		if it.uid == uid:
			return it
	return {}


static func arma(i: int) -> Dictionary:
	return item(d.loadout[i])


static func equipado(uid: String) -> bool:
	return uid in d.loadout or uid in d.equip.values()


static func atr(nome: String) -> float:
	var v := float(d.atr[nome])
	for s in d.equip:
		var it := item(d.equip[s])
		if it.has("bonus"):
			v += float(it.bonus.get(nome, 0))
	return v


static func passiva(nome: String) -> float:
	var v := 0.0
	for s in ["ac1", "ac2"]:
		var it := item(d.equip[s])
		if not it.is_empty() and it.passiva == nome:
			v += RpgRegras.valor_acessorio(it)
	return v


static func tem_titulo(t: String) -> bool:
	return t in d.titulos


static func hp_max() -> float:
	if nivelado:
		return 1350.0
	var v := 150.0 + float(d.nivel) * 18.0 + atr("VIT") * 12.0
	return v * (1.0 + passiva("vida") / 100.0 + (0.03 if tem_titulo("guardiao") else 0.0) + (0.05 if tem_titulo("ferro") else 0.0))


static func mp_max() -> float:
	return 50.0 + float(d.nivel) * 6.0 + atr("INT") * 8.0


static func est_max() -> float:
	return 100.0 + float(d.nivel) * 2.0 + atr("AGI") * 1.5 + (10.0 if tem_titulo("espelho") else 0.0)


static func defesa() -> float:
	if nivelado:
		return 100.0
	var v := 0.0
	for p in RpgRegras.PECAS:
		var it := item(d.equip[p])
		if not it.is_empty():
			v += RpgRegras.defesa_peca(it)
	return v * (0.8 if passiva("mascara") > 0.0 else 1.0)


static func custo_esquiva() -> float:
	var it := item(d.equip.peito)
	return float(RpgRegras.PESOS[it.peso].est) if not it.is_empty() else 14.0


static func bruto(it: Dictionary) -> float:
	if nivelado:
		return 242.0
	var a: Dictionary = RpgRegras.ARMAS[it.arma]
	var esc: Array = RpgRegras.MATERIAIS[it.nucleo].esc
	var v := RpgRegras.dano_arma(it)
	for i in 2:
		v += atr(a.esc[i]) * float(RpgRegras.ESCALA[esc[i]])
	return v * (1.05 if tem_titulo("pele_nua") else 1.0)


static func velocidade(it: Dictionary) -> float:
	return float(RpgRegras.ARMAS[it.arma].vel) * (1.0 + (atr("AGI") - 10.0) * 0.002 + float(RpgRegras.MATERIAIS[it.cabo].get("vel", 0.0)))


static func chance_critico() -> float:
	return minf(0.05 + atr("DES") * 0.0015 + atr("SOR") * 0.001 + passiva("crit") / 100.0, 0.5)


static func mult_critico() -> float:
	return 1.5 + atr("DES") * 0.005 + passiva("mascara") / 100.0


static func janela_parry(it: Dictionary, chefe_noturno := false) -> float:
	var v := RpgRegras.PARRY + float(RpgRegras.MATERIAIS[it.cabo].get("parry", 0.0))
	if it.arma == "espada":
		v += 0.02
	if chefe_noturno and tem_titulo("desbravador"):
		v += RpgRegras.PARRY * 0.1
	return minf(v, RpgRegras.PARRY_MAX)


## As 3 habilidades ativas da arma: escolha do Tier 1, escolha do Tier 2 e o Tier 3. "" = ainda bloqueada.
static func ativas(tipo: String) -> Array:
	var m := int(d.maestria[tipo].nivel)
	var e: Array = d.escolhas[tipo]
	return [e[0], e[1] if m >= 10 else "", RpgRegras.ARMAS[tipo].skills[4] if m >= 25 else ""]


static func pontos_gastos() -> int:
	var n := 0
	for k in RpgRegras.ATRIB:
		n += maxi(0, int(d.atr[k]) - 10)
	return n


static func custo_respec() -> int:
	return RpgRegras.custo_respec(int(d.nivel), int(d.respecs))


## Devolve os pontos gastos em atributos. Equipamento, nível, maestria e títulos não mudam.
static func redistribuir() -> int:
	var n := pontos_gastos()
	var custo := custo_respec()
	if n == 0 or int(d.ouro) < custo:
		return 0
	d.ouro = int(d.ouro) - custo
	for k in RpgRegras.ATRIB:
		d.atr[k] = mini(int(d.atr[k]), 10)
	d.pontos = int(d.pontos) + n
	d.respecs = int(d.respecs) + 1
	return n


static func xp_proximo() -> int:
	return roundi(RpgRegras.tab(RpgRegras.T_XP_NIVEL, float(d.nivel)))


static func ganhar_xp(v: int) -> int:
	var subiu := 0
	d.xp = int(d.xp) + v
	while int(d.nivel) < RpgRegras.NIVEL_MAX and int(d.xp) >= xp_proximo():
		d.xp = int(d.xp) - xp_proximo()
		d.nivel = int(d.nivel) + 1
		d.pontos = int(d.pontos) + 5 + (10 if int(d.nivel) % 10 == 0 else 0)
		subiu += 1
	return subiu


static func maestria_proxima(tipo: String) -> int:
	return 8 + 2 * int(d.maestria[tipo].nivel)


static func ganhar_maestria(tipo: String, v: int) -> bool:
	var m: Dictionary = d.maestria[tipo]
	m.xp = int(m.xp) + v
	var subiu := false
	while int(m.nivel) < 25 and int(m.xp) >= maestria_proxima(tipo):
		m.xp = int(m.xp) - maestria_proxima(tipo)
		m.nivel = int(m.nivel) + 1
		subiu = true
	return subiu


static func dar_titulo(t: String) -> bool:
	if tem_titulo(t):
		return false
	d.titulos.append(t)
	return true


static func mat(k: String) -> int:
	return int(d.mat.get(k, 0))


static func receber(premio: Dictionary) -> Array:
	var linhas := []
	var ouro := int(int(premio.get("ouro", 0)) * (1.1 if tem_titulo("cacador") else 1.0))
	if ouro > 0:
		d.ouro = int(d.ouro) + ouro
		linhas.append(["+%d de ouro" % ouro, Color("ffd76a")])
	var mats: Dictionary = premio.get("mat", {})
	for k in mats:
		d.mat[k] = mat(k) + int(mats[k])
		linhas.append(["+%d %s" % [int(mats[k]), RpgRegras.MATERIAIS[k].nome], RpgRegras.CORES[RpgRegras.MATERIAIS[k].cor]])
	var poc: Dictionary = premio.get("pocoes", {})
	for k in poc:
		d.pocoes[k] = int(d.pocoes[k]) + int(poc[k])
		linhas.append(["+%d %s" % [int(poc[k]), RpgRegras.POCOES[k].nome], RpgRegras.POCOES[k].cor])
	for it: Dictionary in premio.get("itens", []):
		if d.itens.size() >= espacos():
			d.ouro = int(d.ouro) + RpgRegras.preco(it)
			linhas.append(["Mochila cheia: %s virou ouro" % RpgRegras.nome_item(it), Color("ff9c8f")])
		else:
			it.erase("pos")
			d.itens.append(it)
			linhas.append([RpgRegras.nome_item(it), RpgRegras.CORES[RpgRegras.raridade(it)]])
	return linhas


static func espacos() -> int:
	return 48


## A mochila como o jogador vê: uma lista de vagas, cada uma com um item ou {}. O que está equipado não ocupa vaga.
static func mochila() -> Array:
	var g := []
	for i in espacos():
		g.append({})
	var soltos := []
	for it: Dictionary in d.itens:
		if equipado(it.uid):
			it.erase("pos")
			continue
		var p := int(it.get("pos", -1))
		if p >= 0 and p < g.size() and g[p].is_empty():
			g[p] = it
		else:
			soltos.append(it)
	for it: Dictionary in soltos:
		var p := g.find({})
		if p < 0:
			break
		g[p] = it
		it.pos = p
	return g


## Onde o item está: ["arma", 0], ["equip", "peito"] ou ["mochila", 12].
static func onde(it: Dictionary) -> Array:
	var a: int = d.loadout.find(it.uid)
	if a >= 0:
		return ["arma", a]
	for s in d.equip:
		if d.equip[s] == it.uid:
			return ["equip", s]
	return ["mochila", int(it.get("pos", -1))]


static func serve(it: Dictionary, lugar: String, chave: Variant) -> bool:
	match lugar:
		"mochila": return true
		"arma": return it.tipo == "arma"
		"equip": return it.tipo == "armadura" and it.peca == chave or it.tipo == "acessorio" and chave in ["ac1", "ac2"]
	return false


## Dá para levar o item até lá? Não deixa guardar a última arma.
static func pode_mover(it: Dictionary, lugar: String, chave: Variant) -> bool:
	if not serve(it, lugar, chave):
		return false
	var de := onde(it)
	if lugar == "mochila" and de[0] == "arma" and d.loadout.count("") >= 2:
		var la: Dictionary = mochila()[chave]
		return not la.is_empty() and la.tipo == "arma"
	return true


static func _por(lugar: Array, uid: String) -> void:
	if lugar[0] == "arma":
		d.loadout[lugar[1]] = uid
	else:
		d.equip[lugar[1]] = uid


## Leva o item para uma vaga. Se ela já tem um item que serve no lugar de onde este saiu, os dois trocam.
static func mover(it: Dictionary, lugar: String, chave: Variant) -> bool:
	var g := mochila()
	var de := onde(it)
	if de == [lugar, chave] or not pode_mover(it, lugar, chave):
		return false
	if lugar == "mochila":
		var la: Dictionary = g[chave]
		if de[0] == "mochila":
			if not la.is_empty():
				la.pos = de[1]
			it.pos = chave
		elif la.is_empty() or serve(la, de[0], de[1]):
			_por(de, la.get("uid", ""))
			la.erase("pos")
			it.pos = chave
		else: # o item de lá não serve no corpo: guarda na primeira vaga livre
			_por(de, "")
			it.pos = g.find({})
		return true
	var antigo: String = d.loadout[chave] if lugar == "arma" else d.equip[chave]
	_por([lugar, chave], it.uid)
	if de[0] == "mochila":
		it.erase("pos")
		if antigo != "":
			item(antigo).pos = de[1]
	else:
		_por(de, antigo)
	return true


## Itens únicos, trancados ou em uso não podem ser jogados fora.
static func pode_descartar(it: Dictionary) -> bool:
	return not equipado(it.uid) and not it.get("trancado", false) and RpgRegras.raridade(it) < 5


static func forjar(tipo: String, lamina: String, nucleo: String, cabo: String) -> Dictionary:
	for k in [lamina, nucleo, cabo]:
		if mat(k) < 1:
			return {}
	if d.itens.size() >= espacos():
		return {}
	for k in [lamina, nucleo, cabo]:
		d.mat[k] = mat(k) - 1
	var it := RpgRegras.nova_arma(tipo, lamina, nucleo, cabo)
	d.itens.append(it)
	return it


static func temperar(it: Dictionary) -> bool:
	var n := int(it.tempera)
	if n >= 5 or mat("minerio") < RpgRegras.TEMPERA[n][0] or mat("fragmento") < RpgRegras.TEMPERA[n][1]:
		return false
	d.mat.minerio = mat("minerio") - int(RpgRegras.TEMPERA[n][0])
	d.mat.fragmento = mat("fragmento") - int(RpgRegras.TEMPERA[n][1])
	it.tempera = n + 1
	return true


## Desmontar devolve o núcleo e metade do refino. A lâmina volta se não for a de madeira.
static func desmontar(it: Dictionary) -> void:
	if not pode_descartar(it):
		return
	if it.tipo == "arma":
		d.mat[it.nucleo] = mat(it.nucleo) + 1
		if it.lamina != "madeira":
			d.mat[it.lamina] = mat(it.lamina) + 1
		for i in int(it.tempera):
			d.mat.minerio = mat("minerio") + int(RpgRegras.TEMPERA[i][0] / 2.0)
	else:
		d.mat.minerio = mat("minerio") + 1 + RpgRegras.raridade(it)
	d.itens.erase(it)
