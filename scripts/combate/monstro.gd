class_name Monstro
extends Node2D
## Um monstro. No host ele guarda também o que a inteligência usa; nos outros PCs só segue o que chega pela rede.

const QUADRO := 192.0
const ANIMACAO := {"idle": 0, "walk": 1, "attack": 2, "hurt": 3, "death": 4}

# marcas enviadas pela rede
const ANDANDO := 1
const INVESTINDO := 2
const PREPARANDO := 4
const FURIOSO := 8
const ABERTO := 16
const ATORDOADO := 32
const LENTO := 64
const PRESO := 128
const DESCANSO := 256
const ACORDADO := 512

var id := 0
var tipo := 0
var sprite := ""
var nome := ""
var barras := 1
var hp := 100.0
var max_hp := 100.0
var r := 13.0
var tam := 92.0
var angulo := PI / 2
var marcas := 0
var golpe := 0.0 # de 1 até 0 enquanto prepara o golpe
var parte_quebra := 0.0
var clarao := 0.0
var semente := randf() * 9.0
var morto := -1.0 # segundos desde a morte
var alvo_pos := Vector2.ZERO # para onde deslizar nos PCs que não são host
var remoto := false

# só o host usa
var vel := 100.0
var dano := 10.0
var ataques: Array = []
var cor_tiro := Color.RED
var lacaio := -1
var tema := 0
var acordado := false
var timer := 2.0
var usados := 0
var preparo := 0.0
var descanso := 0.0
var investida := 0.0
var angulo_investida := 0.0
var espiral := 0
var espiral_t := 0.0
var atordoado := 0.0
var preso := 0.0
var lento := 0.0
var queima := 0.0
var queima_dano := 0.0
var queima_autor := 0
var queima_t := 0.0
var furioso := false
var quebra := 0.0
var quebra_max := 100.0
var abertura := 0.0
var guarda := 0.0 # tempo sem poder abrir de novo
var abridor := 0
var cadeia := 0
var usos := {} # uso de skill -> multiplicador já decidido


func configurar(dados: Array, andar: int) -> void:
	id = dados[0]
	tipo = dados[1]
	tema = dados[2]
	position = Vector2(dados[3], dados[4])
	alvo_pos = position
	hp = dados[5]
	max_hp = dados[6]
	var base: Dictionary = Monstros.TIPOS[tipo]
	var v := Monstros.variante(tipo, tema, andar)
	sprite = v.sprite
	nome = v.get("nome", "")
	barras = v.get("barras", 1)
	r = base.r
	tam = base.tam * v.get("tam", 1.0)
	vel = base.vel * v.get("vel", 1.0)
	dano = base.dano * v.get("dano", 1.0) * (1.0 + (andar - 1) * Monstros.DANO_POR_ANDAR)
	ataques = v.get("ataques", [])
	cor_tiro = Color(v.get("tiro", "ff5d8f"))
	lacaio = v.get("lacaio", tema)
	quebra_max = base.quebra
	acordado = tipo == Monstros.GUARDIAO


func alcance() -> float:
	return r + Jogador.RAIO + 30.0


func tempo_preparo() -> float:
	return 0.7 if tipo > 1 else 0.5


func lancando() -> bool:
	return tipo > 0 and acordado and timer < (0.8 if tipo == Monstros.GUARDIAO else 0.5)


func tem(marca: int) -> bool:
	return marcas & marca != 0


## Chamado no host antes de desenhar e de enviar
func atualizar_marcas(andando: bool) -> void:
	marcas = 0
	for par in [
		[andando, ANDANDO], [investida > 0.0, INVESTINDO], [espiral > 0 or lancando(), PREPARANDO], [furioso, FURIOSO],
		[abertura > 0.0, ABERTO], [atordoado > 0.0, ATORDOADO], [lento > 0.0, LENTO], [preso > 0.0, PRESO],
		[descanso > 0.45, DESCANSO], [acordado, ACORDADO],
	]:
		if par[0]:
			marcas |= par[1]
	golpe = preparo / tempo_preparo()
	parte_quebra = quebra / quebra_max


func _process(dt: float) -> void:
	clarao = maxf(0.0, clarao - dt)
	if morto >= 0.0:
		morto += dt
		modulate.a = clampf((2.5 - morto) * 2.0, 0.0, 1.0)
		if morto > 2.5:
			queue_free()
	elif remoto:
		position = alvo_pos if position.distance_to(alvo_pos) > 160.0 else position.lerp(alvo_pos, 1.0 - exp(-14.0 * dt))
	queue_redraw()


func _linha() -> int:
	var c := cos(angulo)
	var s := sin(angulo)
	var dir := (2 if c < 0 else 3) if absf(c) > absf(s) else (1 if s < 0 else 0)
	# os morcegos vieram em outra ordem: baixo, direita, cima, esquerda
	return [0, 2, 3, 1][dir] if sprite.ends_with("bat") else dir


func _quadro(t: float) -> Array:
	if golpe > 0.0:
		return ["attack", 0 if golpe > 0.4 else 1]
	if tem(ABERTO) or tem(ATORDOADO):
		return ["hurt", 1]
	if tem(DESCANSO):
		return ["attack", 3]
	if tem(INVESTINDO):
		return ["walk", int(t * 16) % 4]
	if tem(PREPARANDO):
		return ["attack", 1]
	if clarao > 0.0 and tipo < 2:
		return ["hurt", 1]
	return ["walk", int(t * 8) % 4] if tem(ANDANDO) else ["idle", int(t * 5) % 4]


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0 + semente
	var y := r * 0.9 - tam * 0.93
	var folha := Arte.img("inimigos/" + sprite)
	if morto >= 0.0:
		# a folha de morte do cavaleiro só tem a primeira linha completa
		var linha_morte := 0 if sprite == "hero" else _linha()
		draw_texture_rect_region(folha, Rect2(-tam / 2, y, tam, tam), Rect2(mini(3, int(morto * 9)) * QUADRO, (16 + linha_morte) * QUADRO, QUADRO, QUADRO))
		return
	if sprite.ends_with("bat"):
		y += sin(t * 5.0) * 4.0 - 8.0
	Arte.sombra(self, Vector2(0, r * 0.8), r * 1.2)
	if golpe > 0.0:
		draw_circle(Vector2.ZERO, alcance(), Color(1, 0.2, 0.2, 0.12))
		draw_circle(Vector2.ZERO, alcance() * (1.0 - golpe), Color(1, 0.3, 0.2, 0.2))
		draw_arc(Vector2.ZERO, alcance(), 0, TAU, 40, Color(1, 0.4, 0.3, 0.8), 2.0)
		if golpe < 0.36: # hora de aparar
			draw_arc(Vector2.ZERO, alcance() + 4.0, 0, TAU, 40, Color(1, 0.95, 0.6, 0.95), 4.0)
	if tem(PRESO) or tem(LENTO):
		Arte.contorno(self, Vector2(0, r * 0.8), r * 1.3, r * 0.5, Color("c9a05a") if tem(PRESO) else Color("4db4ff"))
	var q := _quadro(t)
	var cor := Color(1.8, 1.8, 1.8) if clarao > 0.0 else Color(1.25, 0.8, 0.8) if tem(FURIOSO) else Color.WHITE
	draw_texture_rect_region(folha, Rect2(-tam / 2, y, tam, tam), Rect2(q[1] * QUADRO, (ANIMACAO[q[0]] * 4 + _linha()) * QUADRO, QUADRO, QUADRO), cor)
	var topo := -tam * 0.62
	if tem(ABERTO):
		for i in 3:
			var a := t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * r * 1.2, topo + 8 + sin(a) * 5.0), 4.0, Color("ffe27a"))
		Arte.contorno(self, Vector2(0, r * 0.8), r * 1.9, r * 0.8, Color(1, 0.88, 0.45, 0.6 + sin(t * 12.0) * 0.4), 4.0)
	if tipo < 2 and hp < max_hp:
		Arte.barra(self, Vector2(-18, topo), Vector2(36, 4), hp / max_hp, Arte.cor_da_vida(hp / max_hp))
	if parte_quebra > 0.02 and not tem(ABERTO):
		var larg := 60.0 if tipo > 1 else 36.0
		Arte.barra(self, Vector2(-larg / 2, topo + 7), Vector2(larg, 3), parte_quebra, Color("ffe27a"))


func morrer() -> void:
	morto = 0.0
	hp = 0.0
