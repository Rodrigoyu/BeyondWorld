class_name Vila
## Planta da vila de Arkaroti, em blocos (a mesma do jogo antigo).

const TAMANHO := Vector2i(27, 20)
const INICIO := Vector2(13.5, 7.4)
const PREDIOS := [
	{"x": 12, "y": 1, "w": 3, "h": 4, "nome": "Torre dos Labirintos", "torre": true},
	{"x": 5, "y": 3, "w": 4, "h": 3, "nome": "Mestre das Sword Skills", "cor": Color("3f6fa8"), "icone": "pergaminho", "abre": "skills"},
	{"x": 18, "y": 3, "w": 4, "h": 3, "nome": "Forja", "cor": Color("a8583f"), "icone": "bigorna", "abre": "forja"},
	{"x": 3, "y": 10, "w": 4, "h": 3, "nome": "Bar", "cor": Color("8a6a2f"), "icone": "ensopado", "abre": "bar"},
	{"x": 20, "y": 10, "w": 4, "h": 3, "nome": "Alquimista", "cor": Color("4f7d4a"), "icone": "pocao", "abre": "alquimista"},
]
const MESAS := [Vector2i(8, 11), Vector2i(7, 14)]
const FONTE := Vector2i(13, 9)
const BAU := Vector2i(18, 9)
const PEDRA := [Rect2i(10, 8, 7, 4)]
const CAMINHOS := [Rect2i(12, 5, 3, 3), Rect2i(6, 6, 15, 1), Rect2i(12, 12, 3, 1), Rect2i(4, 13, 19, 1), Rect2i(17, 10, 2, 1)]
const LAGO := Rect2i(11, 15, 5, 2)
const ARVORES := [
	["tree_big", 10, 4], ["tree_small", 16, 4], ["tree_small", 3, 5], ["tree_big", 24, 6], ["tree_big", 2, 8],
	["tree_small", 8, 17], ["tree_big", 5, 16], ["tree_small", 18, 17], ["tree_big", 22, 16], ["tree_small", 2, 14],
	["bush", 8, 9], ["bush", 23, 4], ["bush", 4, 7], ["bush", 24, 13], ["bush", 17, 15],
	["rock_big", 9, 15], ["log", 20, 16], ["rock_big", 19, 7],
]
const PLANTAS := [
	["reeds_a", 10.8, 15.6], ["reeds_b", 16.3, 16.2], ["reeds_a", 15.6, 17.4], ["reeds_b", 11.4, 17.5],
	["blade", 10.6, 16.8], ["blade", 16.4, 15.3], ["mushroom_b", 21.3, 17.3], ["mushroom_a", 6.2, 17.2],
	["bush_small", 9.4, 7.7], ["bush_small", 9.5, 12.4], ["bush_small", 17.5, 7.8], ["bush_small", 17.6, 12.4],
]
## imagem, posição do pé em blocos e altura em pixels
const ENFEITES := [
	["barrel", 4.6, 5.9, 46], ["sack", 9.3, 5.95, 38], ["bookshelf", 9.4, 4.9, 62],
	["anvil", 17.5, 5.9, 38], ["weapons", 22.5, 5.95, 56], ["crate", 22.5, 4.8, 46],
	["barrel", 2.6, 12.9, 46], ["barrel", 7.35, 12.9, 46], ["potions", 19.5, 12.9, 56], ["pot", 24.4, 12.1, 36],
	["lantern", 11.4, 5.9, 46], ["lantern", 15.6, 5.9, 46], ["lantern", 10.2, 12, 46], ["lantern", 16.8, 12, 46],
	["lantern", 10.2, 8.3, 46], ["lantern", 16.8, 8.3, 46], ["banner", 12.35, 4.7, 74], ["banner", 14.65, 4.7, 74],
]
## imagem, posição em blocos
const PESSOAS := [["npcs/mage", 11.2, 7.6], ["npcs/villager", 15.5, 11.6], ["npcs/merchant", 21.4, 6.75]]


static func mapa() -> Mapa:
	var m := Mapa.vazio(TAMANHO.x, TAMANHO.y)
	var areas: Array = [LAGO]
	for p in PREDIOS:
		areas.append(Rect2i(p.x, p.y, p.w, p.h))
	for a: Rect2i in areas:
		for y in range(a.position.y, a.end.y):
			for x in range(a.position.x, a.end.x):
				m.por(x, y, 1)
	for b in MESAS + [FONTE, BAU]:
		m.por(b.x, b.y, 1)
	for a in ARVORES:
		m.por(a[1], a[2], 1)
	return m


## Lugares onde se aperta E
static func pontos() -> Array:
	var lista := []
	# a porta da torre é um portal do grupo; a escolha do andar fica ao lado
	lista.append({"pos": Vector2(16.2, 6.6) * Mapa.BLOCO, "nome": "Escolher andar", "abre": "torre"})
	for p in PREDIOS:
		if p.get("torre", false):
			continue
		lista.append({"pos": Vector2(p.x + p.w / 2.0, p.y + p.h + 0.4) * Mapa.BLOCO, "nome": p.nome, "abre": p.abre})
	lista.append({"pos": Vector2(BAU.x + 0.5, BAU.y + 1.4) * Mapa.BLOCO, "nome": "Baú de elementos", "abre": "elementos"})
	lista.append({"pos": Vector2(11.2, 7.6) * Mapa.BLOCO, "nome": "Ancião", "abre": "status", "alto": 92.0})
	return lista


static func dentro(areas: Array, x: int, y: int) -> bool:
	return areas.any(func(a: Rect2i): return a.has_point(Vector2i(x, y)))
