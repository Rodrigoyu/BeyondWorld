class_name Mapa
extends RefCounted
## Grade de blocos da sala: paredes, movimento e caminho até os jogadores.
## Com a mesma semente, todos os computadores geram o mesmo labirinto.

const BLOCO := 64.0
const LADO_LABIRINTO := 33
const PAREDES_ABERTAS := 0.75 # parte das paredes internas removida para dar espaço à luta
const LONGE := 9999
const RAIO_MAX := 26.0
const VIZINHOS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var w := 0
var h := 0
var celulas := PackedByteArray()


static func vazio(largura: int, altura: int) -> Mapa:
	var m := Mapa.new()
	m.w = largura
	m.h = altura
	m.celulas.resize(largura * altura)
	for y in altura:
		for x in largura:
			m.celulas[y * largura + x] = 1 if m.borda(x, y) else 0
	return m


static func labirinto(rng: RandomNumberGenerator) -> Mapa:
	var m := Mapa.new()
	m.w = LADO_LABIRINTO
	m.h = LADO_LABIRINTO
	m.celulas.resize(m.w * m.h)
	m.celulas.fill(1)
	var pilha: Array[Vector2i] = [Vector2i(1, 1)]
	m.por(1, 1, 0)
	while not pilha.is_empty():
		var p: Vector2i = pilha.back()
		var opcoes: Array[Vector2i] = []
		for d in VIZINHOS:
			var q := p + d * 2
			if q.x > 0 and q.y > 0 and q.x < m.w and q.y < m.h and m.solido(q.x, q.y):
				opcoes.append(d)
		if opcoes.is_empty():
			pilha.pop_back()
			continue
		var dir := opcoes[rng.randi() % opcoes.size()]
		m.por(p.x + dir.x, p.y + dir.y, 0)
		m.por(p.x + dir.x * 2, p.y + dir.y * 2, 0)
		pilha.append(p + dir * 2)
	var paredes := []
	for y in range(1, m.h - 1):
		for x in range(1, m.w - 1):
			if m.solido(x, y):
				paredes.append(Vector2i(x, y))
	embaralhar(paredes, rng)
	for p in paredes.slice(0, int(paredes.size() * PAREDES_ABERTAS)):
		m.por(p.x, p.y, 0)
	return m


static func embaralhar(lista: Array, rng: RandomNumberGenerator) -> void:
	for i in range(lista.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = lista[i]
		lista[i] = lista[j]
		lista[j] = t


## Número fixo entre 0 e 1 para cada bloco: a decoração é igual para todos
static func sorte(x: float, y: float, semente := 0.0) -> float:
	var n := sin(x * 127.1 + y * 311.7 + semente * 74.7) * 43758.5453
	return n - floorf(n)


static func centro(x: float, y: float) -> Vector2:
	return Vector2(x + 0.5, y + 0.5) * BLOCO


static func bloco(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / BLOCO), floori(p.y / BLOCO))


func por(x: int, y: int, v: int) -> void:
	celulas[y * w + x] = v


func borda(x: int, y: int) -> bool:
	return x <= 0 or y <= 0 or x >= w - 1 or y >= h - 1


func solido(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= w or y >= h or celulas[y * w + x] != 0


func parede(p: Vector2) -> bool:
	return solido(floori(p.x / BLOCO), floori(p.y / BLOCO))


func colide(p: Vector2, r: float) -> bool:
	return parede(p + Vector2(-r, -r)) or parede(p + Vector2(r, -r)) or parede(p + Vector2(-r, r)) or parede(p + Vector2(r, r))


func mover(p: Vector2, passo: Vector2, r: float) -> Vector2:
	r = minf(r, RAIO_MAX)
	if not colide(p + Vector2(passo.x, 0), r):
		p.x += passo.x
	if not colide(p + Vector2(0, passo.y), r):
		p.y += passo.y
	return p


## Anda em passos curtos para não atravessar paredes
func empurrar(p: Vector2, angulo: float, distancia: float, r: float) -> Vector2:
	var n := maxi(1, ceili(distancia / 10.0))
	for i in n:
		p = mover(p, Vector2.from_angle(angulo) * distancia / n, r)
	return p


func visao(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 20.0)
	for i in range(1, n):
		if parede(a.lerp(b, float(i) / n)):
			return false
	return true


## Distância de cada bloco até o alvo: os monstros descem esse "relevo"
func campo(alvo: Vector2) -> PackedInt32Array:
	var f := PackedInt32Array()
	f.resize(w * h)
	f.fill(LONGE)
	var b := bloco(alvo)
	if solido(b.x, b.y):
		return f
	var fila := PackedInt32Array([b.y * w + b.x])
	f[fila[0]] = 0
	var i := 0
	while i < fila.size():
		var c := fila[i]
		i += 1
		var prox := f[c] + 1
		# a borda é sempre parede, então os vizinhos nunca saem da grade
		for v in [c + 1, c - 1, c + w, c - w]:
			if celulas[v] == 0 and f[v] > prox:
				f[v] = prox
				fila.append(v)
	return f


## Próximo ponto para onde ir até chegar ao alvo
func rumo(de: Vector2, alvo: Vector2, f: PackedInt32Array) -> Vector2:
	if f.is_empty() or visao(de, alvo):
		return alvo
	var b := bloco(de)
	if solido(b.x, b.y):
		return alvo
	var melhor := f[b.y * w + b.x]
	var d := Vector2i.ZERO
	for v in VIZINHOS:
		var q := b + v
		if not solido(q.x, q.y) and f[q.y * w + q.x] < melhor:
			melhor = f[q.y * w + q.x]
			d = v
	if d == Vector2i.ZERO:
		return alvo
	# alinha ao centro do bloco antes de virar, para não travar em quinas
	var c := centro(b.x, b.y)
	if (d.x != 0 and absf(de.y - c.y) > 6.0) or (d.y != 0 and absf(de.x - c.x) > 6.0):
		return c
	return c + Vector2(d) * BLOCO
