extends Node
## Autoload "Progresso": o que cada jogador guarda no próprio computador, e o cálculo da build.
##
## O arquivo fica na pasta de dados do Godot (Projeto > Abrir pasta de dados do usuário).
## Para testar com duas janelas no mesmo PC, rode com: -- --perfil=outro

signal mudou
signal titulo_ganho(id: String)

const MAX_POCOES := 3
const VAGAS_SKILL := 2

var perfil := "jogador"
var dados := {}
## Bênçãos da subida atual (posições em Bencaos.LISTA)
var bencaos: Array[int] = []
var refeicao := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--perfil="):
			perfil = arg.trim_prefix("--perfil=").validate_filename()
	carregar()


func _caminho() -> String:
	return "user://%s.json" % perfil


func _novo() -> Dictionary:
	return {
		"nome": "Mago", "classe": 0, "elemento": 0, "ouro": 0, "pocoes": 0, "andar": 1, "ip": "127.0.0.1",
		"som": true, "vol_geral": 100, "vol_efeitos": 100, "vol_musica": 70, "vol_ambiente": 70, "toque": 0, "toque_tam": 100, "toque_opac": 70, "titulo": "", "titulos": [], "contas": {}, "materiais": {},
		"armas": {"manopla1": 0, "cajado1": 0, "grimorio1": 0},
		"prof": {"espada": 0, "manopla": 0, "cajado": 0, "grimorio": 0},
		"skills": {}, "herois": [],
	}


func carregar() -> void:
	dados = _novo()
	if FileAccess.file_exists(_caminho()):
		var lido = JSON.parse_string(FileAccess.get_file_as_string(_caminho()))
		if lido is Dictionary:
			dados.merge(_inteiros(lido), true)
		else:
			# não apaga: guarda o arquivo estragado ao lado e começa outro
			DirAccess.rename_absolute(ProjectSettings.globalize_path(_caminho()), ProjectSettings.globalize_path(_caminho() + ".estragado"))
	dados.classe = clampi(dados.classe, 0, 2)
	dados.elemento = clampi(dados.elemento, 0, 3)
	dados.andar = clampi(dados.andar, 1, Monstros.TOTAL_ANDARES + 1)
	for tipo in Armas.TIPOS:
		if not dados.prof.has(tipo):
			dados.prof[tipo] = 0
	while dados.herois.size() < 3:
		dados.herois.append({})
	for i in 3:
		var heroi := {"nivel": 0, "xp": 0, "pontos": 0, "attrs": [0, 0, 0, 0, 0, 0], "sub": -1, "arma": Classes.LISTA[i].arma}
		heroi.merge(dados.herois[i], true)
		if not dados.armas.has(heroi.arma):
			heroi.arma = Classes.LISTA[i].arma
		dados.herois[i] = heroi


## O JSON devolve todo número como decimal; aqui voltam a ser inteiros
func _inteiros(v):
	if v is float:
		return int(v)
	if v is Array:
		return v.map(_inteiros)
	if v is Dictionary:
		var novo := {}
		for k in v:
			novo[k] = _inteiros(v[k])
		return novo
	return v


func salvar() -> void:
	# grava em outro arquivo primeiro: se faltar luz no meio, o progresso antigo continua inteiro
	var temp := _caminho() + ".tmp"
	var arquivo := FileAccess.open(temp, FileAccess.WRITE)
	if arquivo == null:
		push_warning("Não consegui gravar o progresso")
		return
	arquivo.store_string(JSON.stringify(dados))
	arquivo.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(_caminho()))


func alterado() -> void:
	salvar()
	mudou.emit()


# ---------- Consultas ----------
func classe() -> Dictionary:
	return Classes.LISTA[dados.classe]


func heroi() -> Dictionary:
	return dados.herois[dados.classe]


func arma() -> Dictionary:
	return Armas.LISTA[heroi().arma]


func bonus_elemento(chave: String, padrao):
	return Elementos.BONUS[dados.classe][dados.elemento].get(chave, padrao)


## Soma de um bônus vindo da arma, título, subclasse e bênçãos
func soma(chave: String) -> float:
	var total := float(arma().bonus.get(chave, 0))
	if Titulos.LISTA.has(dados.titulo):
		total += float(Titulos.LISTA[dados.titulo].bonus.get(chave, 0))
	for i in bencaos:
		total += float(Bencaos.LISTA[i].bonus.get(chave, 0))
	var sub: int = heroi().sub
	if sub >= 0 and chave in ["fis", "mag", "hp", "sede"]:
		total += float(Classes.SUBCLASSES[sub].get(chave, 0))
	return total


## Todos os números da build atual, já somados
func build() -> Dictionary:
	var c := classe()
	var h := heroi()
	var a: Array = h.attrs
	var tipo: Dictionary = Armas.TIPOS[arma().tipo]
	var sub: Dictionary = Classes.SUBCLASSES[h.sub] if h.sub >= 0 else {}
	var sorte: float = a[5] + soma("sorte")
	var agil: float = 1.0 + a[0] * 0.01
	return {
		"max_hp": c.hp + h.nivel * Classes.VIDA_POR_NIVEL + a[4] * 6 + soma("hp") + refeicao,
		"dano": c.dano * arma().dano * (1.0 + dados.armas[h.arma] * Armas.DANO_POR_MELHORIA),
		"fisico": 1.0 + a[1] * 0.04 + soma("fis"),
		"magico": (1.0 + a[2] * 0.04 + soma("mag")) * bonus_elemento("dano", 1.0),
		"recebe": pow(0.98, a[3]) * maxf(0.3, 1.0 - soma("defesa")) * bonus_elemento("defesa", 1.0),
		"vel": c.vel * agil * (1.0 + soma("vel")) * bonus_elemento("vel", 1.0),
		"cd_golpe": c.cd * tipo.cd / agil * (1.0 - minf(0.5, soma("ataque"))) * bonus_elemento("ataque", 1.0),
		"recarga": maxf(0.4, 1.0 - soma("recarga")) * sub.get("recarga", 1.0) * bonus_elemento("recarga", 1.0),
		"crit": 0.05 + sorte * 0.006 + soma("crit"),
		"achado": sorte * 0.03,
		"mana": 5.0 * (1.0 + soma("mana")) * sub.get("mana", 1.0),
		"sede": soma("sede") + bonus_elemento("cura_morte", 0),
		"quebra": 1.0 + soma("quebra"),
		"aparo": 0.24 * sub.get("aparo", 1.0),
	}


## As duas Sword Skills levadas para a luta com a arma atual
func skills() -> Array:
	var tipo: String = arma().tipo
	var livres := SwordSkills.da_arma(tipo).filter(func(id): return liberada(id))
	var levadas: Array = dados.skills.get(tipo, []).filter(func(id): return id in livres)
	for id in livres:
		if levadas.size() < VAGAS_SKILL and not id in levadas:
			levadas.append(id)
	return levadas.slice(0, VAGAS_SKILL)


func liberada(id: String) -> bool:
	var s: Dictionary = SwordSkills.LISTA[id]
	return dados.prof[s.arma] >= s.prof


func levar_skill(id: String, vaga: int) -> void:
	var atuais := skills()
	if not liberada(id):
		return
	var outra := atuais.find(id)
	if outra >= 0 and vaga < atuais.size():
		atuais[outra] = atuais[vaga]
		atuais[vaga] = id
	elif vaga < atuais.size():
		atuais[vaga] = id
	dados.skills[SwordSkills.LISTA[id].arma] = atuais
	alterado()


# ---------- Ganhos ----------
## Devolve quantos níveis subiu
func ganhar_xp(quanto: int) -> int:
	var h := heroi()
	var subiu := 0
	h.xp += quanto
	while h.xp >= Classes.xp_para_subir(h.nivel):
		h.xp -= Classes.xp_para_subir(h.nivel)
		h.nivel += 1
		h.pontos += Classes.PONTOS_POR_NIVEL
		subiu += 1
	return subiu


## Devolve as skills liberadas agora
func treinar(tipo: String, pontos: int) -> Array:
	var antes: int = dados.prof[tipo]
	dados.prof[tipo] = mini(SwordSkills.PROFICIENCIA_MAX, antes + pontos)
	return SwordSkills.da_arma(tipo).filter(func(id):
		var alvo: int = SwordSkills.LISTA[id].prof
		return antes < alvo and dados.prof[tipo] >= alvo)


func contar(chave: String, quanto := 1) -> void:
	dados.contas[chave] = dados.contas.get(chave, 0) + quanto
	for id in Titulos.LISTA:
		var t: Dictionary = Titulos.LISTA[id]
		if t.conta == chave and dados.contas[chave] >= t.alvo and not id in dados.titulos:
			dados.titulos.append(id)
			if dados.titulo == "":
				dados.titulo = id
			titulo_ganho.emit(id)


func guardar_material(id: String, quanto: int) -> void:
	dados.materiais[id] = dados.materiais.get(id, 0) + quanto


# ---------- Vila ----------
func gastar_ponto(i: int) -> void:
	var h := heroi()
	if h.pontos <= 0:
		return
	h.pontos -= 1
	h.attrs[i] += 1
	alterado()


func custo_refazer() -> int:
	return 20 + heroi().nivel * 5


func refazer_pontos() -> bool:
	var h := heroi()
	var gastos := 0
	for v in h.attrs:
		gastos += v
	if gastos == 0 or dados.ouro < custo_refazer():
		return false
	dados.ouro -= custo_refazer()
	h.pontos += gastos
	h.attrs = [0, 0, 0, 0, 0, 0]
	alterado()
	return true


func tem_materiais(custo: Dictionary, ouro: int) -> bool:
	if dados.ouro < ouro:
		return false
	for id in custo:
		if dados.materiais.get(id, 0) < custo[id]:
			return false
	return true


func _pagar(custo: Dictionary, ouro: int) -> void:
	dados.ouro -= ouro
	for id in custo:
		dados.materiais[id] -= custo[id]


func forjar(id: String) -> bool:
	var a: Dictionary = Armas.LISTA[id]
	if dados.armas.has(id) or not tem_materiais(a.custo, a.ouro):
		return false
	_pagar(a.custo, a.ouro)
	dados.armas[id] = 0
	contar("forjas")
	alterado()
	return true


func melhorar(id: String) -> bool:
	if not dados.armas.has(id) or dados.armas[id] >= Armas.MELHORIA_MAX:
		return false
	var nivel: int = dados.armas[id]
	var custo := Armas.custo_melhoria(id, nivel)
	if not tem_materiais(custo, Armas.ouro_melhoria(nivel)):
		return false
	_pagar(custo, Armas.ouro_melhoria(nivel))
	dados.armas[id] = nivel + 1
	contar("forjas")
	alterado()
	return true


func equipar(id: String) -> void:
	if dados.armas.has(id):
		heroi().arma = id
		alterado()


## O que os amigos precisam saber para desenhar você
func ficha() -> Dictionary:
	return {
		"nome": dados.nome, "classe": dados.classe, "nivel": heroi().nivel, "elemento": dados.elemento,
		"titulo": Titulos.LISTA[dados.titulo].nome if Titulos.LISTA.has(dados.titulo) else "",
		"arma": heroi().arma,
	}
