class_name Cenario
extends Node2D
## Desenha o chão e as paredes da sala, e espalha os objetos na camada que ordena por altura.

const B := Mapa.BLOCO
const FORA := 3 # blocos extras em volta das áreas abertas
const ALTURA_ENFEITE := {
	"cobweb": 38, "bones": 24, "skulls": 30, "mushroom": 26, "pot": 32, "sack": 32,
	"candles": 24, "jar_red": 38, "jar_red_broken": 24, "jar_green": 38, "jar_green_broken": 24,
}
const ALTURA_BLOCO := {
	"statue": 84, "coffin": 84, "sarcophagus": 90, "sarcophagus_broken": 78, "tomb": 54, "tomb_broken": 48,
	"column": 140, "pedestal": 104, "torch_post": 92, "old_crate": 58,
}
const DA_CATACUMBA := [
	"candles", "jar_red", "jar_red_broken", "jar_green", "jar_green_broken", "sarcophagus", "sarcophagus_broken",
	"tomb", "tomb_broken", "column", "pedestal", "torch_post", "old_crate",
]

var mapa: Mapa
var tema := {}
var modo := "" # "vila", "floresta" ou "masmorra"
var camada: Node2D
var livre_de := [] # posições que não podem ter enfeite em cima
var arvores: Array[Sprite2D] = []
var _objetos: Array[Node] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func montar(novo_mapa: Mapa, novo_tema: Dictionary, novo_modo: String, ocupados: Array) -> void:
	mapa = novo_mapa
	tema = novo_tema
	modo = novo_modo
	livre_de = ocupados
	for o in _objetos:
		o.queue_free()
	_objetos.clear()
	arvores.clear()
	match modo:
		"vila": _objetos_vila()
		"floresta": _objetos_floresta()
		_: _objetos_masmorra()
	queue_redraw()


func _process(_dt: float) -> void:
	# árvores ficam transparentes quando você está atrás delas
	var mundo: Mundo = get_parent()
	if mundo.eu == null:
		return
	var p := mundo.eu.position
	for a in arvores:
		if absf(a.position.x - p.x) > 90.0 and a.modulate.a >= 1.0:
			continue
		var tam := a.texture.get_size() * a.scale
		var cobre := absf(a.position.x - p.x) < tam.x / 2.0 + 6.0 and p.y < a.position.y and p.y > a.position.y - tam.y - 10.0
		a.modulate.a = move_toward(a.modulate.a, 0.38 if cobre else 1.0, _dt * 4.0)


func _por(no: Node2D) -> void:
	camada.add_child(no)
	_objetos.append(no)


func _objeto(nome: String, pos: Vector2, altura: float) -> void:
	_por(Arte.em_pe(("catacumba/" if nome in DA_CATACUMBA else "objetos/") + nome, pos, altura))


func _planta(nome: String, pos: Vector2) -> void:
	var altura := Arte.img("natureza/" + nome).get_height() / 2.0
	var s := Arte.em_pe("natureza/" + nome, pos, altura)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_por(s)
	if altura > 90.0:
		arvores.append(s)


func _ocupado(x: int, y: int) -> bool:
	return livre_de.any(func(p: Vector2): return absf(p.x / B - x - 0.5) < 1.2 and absf(p.y / B - y - 0.5) < 1.2)


func _luz(pos: Vector2, raio: float, cor := Color(1.0, 0.75, 0.45)) -> void:
	var l := PointLight2D.new()
	l.texture = Arte.img("efeitos/glow")
	l.texture_scale = raio / 64.0
	l.color = cor
	l.energy = 0.8
	l.position = pos
	_por(l)


# ---------- Masmorra ----------
## Parede sozinha pode virar um objeto (caixa, estátua, pilar...)
func _bloco_solto(x: int, y: int) -> String:
	if mapa.borda(x, y):
		return ""
	for v in Mapa.VIZINHOS:
		if mapa.solido(x + v.x, y + v.y):
			return ""
	if Mapa.sorte(x, y, 3) >= 0.65:
		return ""
	return tema.blocos[int(Mapa.sorte(x, y, 4) * tema.blocos.size())]


func _objetos_masmorra() -> void:
	for y in mapa.h:
		for x in mapa.w:
			if mapa.solido(x, y):
				var nome := _bloco_solto(x, y)
				if nome != "":
					_objeto(nome, Vector2(x + 0.5, y + 1) * B - Vector2(0, 6), ALTURA_BLOCO.get(nome, 60))
					if nome == "torch_post":
						_luz(Vector2(x + 0.5, y) * B, 150.0)
			elif Mapa.sorte(x, y, 5) < 0.05 and not _ocupado(x, y):
				var enfeite: String = tema.enfeites[int(Mapa.sorte(x, y, 6) * tema.enfeites.size())]
				var pos := Vector2((x + 0.5) * B, y * B + 20 + Mapa.sorte(x, y, 7) * 34)
				_objeto(enfeite, pos, ALTURA_ENFEITE[enfeite])
				if enfeite == "candles":
					_luz(pos, 110.0)


func _peca(nome: String, x: float, y: float, cor := Color.WHITE) -> void:
	draw_texture_rect(Arte.img("cenario/" + nome), Rect2(x * B, y * B, B, B), false, cor)


func _draw() -> void:
	if mapa == null:
		return
	if modo == "masmorra":
		_desenhar_masmorra()
	else:
		_desenhar_natureza()


func _desenhar_masmorra() -> void:
	var topo := Color(tema.topo)
	for y in mapa.h:
		for x in mapa.w:
			var s := Mapa.sorte(x, y)
			var r := Rect2(x * B, y * B, B, B)
			if not mapa.solido(x, y) or _bloco_solto(x, y) != "":
				_peca(tema.chao_raro if s < 0.1 else tema.chao[int(s * 97) % tema.chao.size()], x, y)
				draw_rect(r, Color(0.04, 0.02, 0.09, 0.12 + Mapa.sorte(x, y, 1) * 0.14))
				if not mapa.solido(x, y) and mapa.solido(x, y - 1):
					draw_rect(Rect2(x * B, y * B, B, 14), Color(0, 0, 0, 0.33))
				continue
			if y + 1 < mapa.h and not mapa.solido(x, y + 1):
				_peca(tema.detalhes[int(s * tema.detalhes.size())] if Mapa.sorte(x, y, 2) < 0.16 else tema.parede, x, y)
			else:
				_peca(tema.parede, x, y)
				draw_rect(r, Color(topo, 0.75 if mapa.borda(x, y) else 0.5))
			var fio := Color(1, 1, 1, 0.12)
			if y > 0 and not mapa.solido(x, y - 1):
				draw_rect(Rect2(x * B, y * B, B, 4), fio)
			if x > 0 and not mapa.solido(x - 1, y):
				draw_rect(Rect2(x * B, y * B, 3, B), fio)
			if x + 1 < mapa.w and not mapa.solido(x + 1, y):
				draw_rect(Rect2((x + 1) * B - 3, y * B, 3, B), fio)


# ---------- Áreas abertas ----------
func _caminho(x: int, y: int) -> bool:
	if modo == "vila":
		return Vila.dentro(Vila.CAMINHOS, x, y)
	return not mapa.solido(x, y) and sin(x * 0.55 + Mapa.sorte(1, 1) * 6.0) + sin(y * 0.6 + x * 0.2) > 0.75


func _pedra(x: int, y: int) -> bool:
	return modo == "vila" and Vila.dentro(Vila.PEDRA, x, y)


func _grama(x: int, y: int) -> bool:
	return not _caminho(x, y) and not _pedra(x, y)


func _escura(x: int, y: int) -> bool:
	if modo == "vila":
		return mapa.borda(x, y) or Vila.ARVORES.any(func(a): return a[0].begins_with("tree") and a[1] == x and a[2] == y)
	return mapa.solido(x, y)


## Desenha uma área com bordas e cantos. "origem" é onde o conjunto começa no tileset.
func _area(dentro: Callable, origem: Vector2, folha: Texture2D, extra := "") -> void:
	for y in range(-FORA, mapa.h + FORA):
		for x in range(-FORA, mapa.w + FORA):
			if not dentro.call(x, y):
				continue
			for q in 4:
				var qx := q % 2
				@warning_ignore("integer_division")
				var qy := q / 2
				var nx := x + (1 if qx else -1)
				var ny := y + (1 if qy else -1)
				var lado: bool = dentro.call(nx, y)
				var vert: bool = dentro.call(x, ny)
				var peca := origem + Vector2(1 if lado else qx * 2, 1 if vert else qy * 2) * 16.0
				var acaso := Mapa.sorte(x * 2 + qx, y * 2 + qy, 12)
				if extra == "grama" and lado and vert:
					if not dentro.call(nx, ny):
						peca = Vector2(48 if qx else 64, 0 if qy else 16)
					elif acaso < 0.09:
						peca = Vector2(80, (int(acaso * 33) % 3) * 16)
				elif extra == "agua" and lado and vert and acaso < 0.4:
					peca = Vector2(112, 208 if acaso < 0.15 else 224)
				draw_texture_rect_region(folha, Rect2(x * B + qx * 32, y * B + qy * 32, 32, 32), Rect2(peca, Vector2(16, 16)))


func _desenhar_natureza() -> void:
	var folha := Arte.img("natureza/tileset")
	# terra por baixo dos caminhos e das bordas da grama
	for y in range(-FORA, mapa.h + FORA):
		for x in range(-FORA, mapa.w + FORA):
			var perto := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					perto = perto or not _grama(x + dx, y + dy)
			if not perto:
				continue
			for q in 4:
				@warning_ignore("integer_division")
				draw_texture_rect_region(folha, Rect2(x * B + (q % 2) * 32, y * B + (q / 2) * 32, 32, 32), Rect2(96, 0, 16, 16))
			if _pedra(x, y):
				_peca("cave_floor", x, y)
				draw_rect(Rect2(x * B, y * B, B, B), Color(0.84, 0.75, 0.63, 0.16 + Mapa.sorte(x, y) * 0.12))
	_area(_grama, Vector2.ZERO, folha, "grama")
	_area(_escura, Vector2(0, 48), folha)
	if modo == "vila":
		_area(func(x, y): return Vila.LAGO.has_point(Vector2i(x, y)), Vector2(0, 160), folha, "agua")
	draw_rect(Rect2(-FORA * B, -FORA * B, (mapa.w + FORA * 2) * B, (mapa.h + FORA * 2) * B), Color(0.11, 0.17, 0.29, 0.24))
	if modo == "vila":
		for p in Vila.PREDIOS:
			if p.get("torre", false):
				_torre(p)
			else:
				_casa(p)
		_fonte()


func _borda_de_arvores() -> void:
	for y in range(-FORA, mapa.h + FORA):
		for x in range(-FORA, mapa.w + FORA):
			if not mapa.borda(x, y) or (modo == "vila" and x >= 11 and x <= 15 and y < 3):
				continue
			var s := Mapa.sorte(x, y, 21)
			_planta("tree_big" if s < 0.3 else "tree_small" if s < 0.85 else "bush",
				Vector2(x + 0.5 + (Mapa.sorte(x, y, 22) - 0.5) * 0.4, y + 0.85 + (Mapa.sorte(x, y, 23) - 0.5) * 0.25) * B)


func _espalhar(permitido: Callable, chance: float) -> void:
	var nomes := ["blade", "mushroom_a", "blade", "mushroom_c", "stones", "bush_small", "mushroom_b", "blade"]
	for y in range(1, mapa.h - 1):
		for x in range(1, mapa.w - 1):
			if Mapa.sorte(x, y, 24) <= chance and permitido.call(x, y):
				_planta(nomes[int(Mapa.sorte(x, y, 25) * nomes.size())],
					Vector2(x + 0.2 + Mapa.sorte(x, y, 26) * 0.6, y + 0.3 + Mapa.sorte(x, y, 27) * 0.6) * B)


func _objetos_floresta() -> void:
	_borda_de_arvores()
	for y in range(1, mapa.h - 1):
		for x in range(1, mapa.w - 1):
			if mapa.solido(x, y):
				var s := Mapa.sorte(x, y, 31)
				var nome := "tree_small" if s < 0.38 else "tree_big" if s < 0.46 else "bush" if s < 0.72 else "rock_big" if s < 0.88 else "log"
				_planta(nome, Vector2(x + 0.5, y + 0.9) * B)
	_espalhar(func(x, y): return not mapa.solido(x, y) and not _caminho(x, y) and not _ocupado(x, y), 0.14)


# ---------- Vila ----------
func _objetos_vila() -> void:
	_borda_de_arvores()
	for a in Vila.ARVORES:
		_planta(a[0], Vector2(a[1] + 0.5, a[2] + 0.9) * B)
	for p in Vila.PLANTAS:
		_planta(p[0], Vector2(p[1], p[2]) * B)
	_espalhar(func(x, y): return not mapa.solido(x, y) and _grama(x, y), 0.13)
	for e in Vila.ENFEITES:
		_objeto(e[0], Vector2(e[1], e[2]) * B, e[3])
	for m in Vila.MESAS:
		_objeto("table", Vector2(m.x + 0.5, m.y + 1) * B - Vector2(0, 4), 52)
	_objeto("chest", Vector2(Vila.BAU.x + 0.5, Vila.BAU.y + 1) * B - Vector2(0, 4), 62)
	for p in Vila.PESSOAS:
		var npc := Sprite2D.new()
		npc.texture = Arte.img(p[0])
		npc.hframes = 4
		npc.offset = Vector2(0, -79)
		npc.scale = Vector2.ONE * 92.0 / 192.0
		npc.position = Vector2(p[1], p[2]) * B
		_por(npc)
		var anima := npc.create_tween().set_loops()
		anima.tween_method(func(f: float): npc.frame = int(f) % 4, 0.0, 4.0, 1.0)


func _casa(p: Dictionary) -> void:
	var o := Vector2(p.x, p.y) * B
	var tam := Vector2(p.w, p.h) * B
	var telhado := tam.y * 0.6 + 18.0
	draw_rect(Rect2(o + Vector2(4, tam.y - 4), Vector2(tam.x + 4, 12)), Color(0, 0, 0, 0.33))
	for i in p.w:
		for j in range(1, p.h):
			_peca("wall_wood", p.x + i, p.y + j)
	draw_rect(Rect2(o + Vector2(tam.x - 60, -40), Vector2(24, 44)), Color("4a4252"))
	draw_rect(Rect2(o + Vector2(tam.x - 63, -44), Vector2(30, 8)), Color("6d6478"))
	var alt := telhado / 7.0
	for r in 7:
		var y := o.y - 18 + r * alt
		var margem := (7 - r) * 3 - 8
		draw_rect(Rect2(o.x + margem, y, tam.x - margem * 2, alt + 1), Color("241a22"))
		var sx := o.x + margem - (r % 2) * 8
		while sx < o.x + tam.x - margem:
			var esq := maxf(sx, o.x + margem)
			var dir := minf(sx + 15, o.x + tam.x - margem)
			if dir > esq:
				draw_rect(Rect2(esq, y, dir - esq, alt - 2), (p.cor as Color).darkened(0.08 + Mapa.sorte(sx, r) * 0.22))
			sx += 16
	draw_texture_rect(Arte.img("cenario/door_wood_closed"), Rect2(o + Vector2(tam.x / 2 - 34, tam.y - 70), Vector2(68, 70)), false)
	for jx in [26.0, tam.x - 62.0]:
		draw_rect(Rect2(o + Vector2(jx, tam.y - 56), Vector2(36, 32)), Color("2d1d14"))
		draw_rect(Rect2(o + Vector2(jx + 4, tam.y - 52), Vector2(13, 24)), Color("ffcf75"))
		draw_rect(Rect2(o + Vector2(jx + 19, tam.y - 52), Vector2(13, 24)), Color("ffcf75"))
	draw_rect(Rect2(o + Vector2(tam.x / 2 - 25, 14), Vector2(50, 50)), Color("2d1d14"))
	draw_rect(Rect2(o + Vector2(tam.x / 2 - 22, 17), Vector2(44, 44)), Color("6b4a2c"))
	draw_texture_rect(Arte.icone(p.icone), Rect2(o + Vector2(tam.x / 2 - 19, 20), Vector2(38, 38)), false)


func _torre(p: Dictionary) -> void:
	draw_rect(Rect2(p.x * B - 6, (p.y + p.h) * B - 6, p.w * B + 14, 16), Color(0, 0, 0, 0.4))
	for y in range(-FORA, p.y + p.h):
		for x in range(p.x, p.x + p.w):
			var tocha: bool = (y == 2 or y == -1) and x != p.x + 1
			_peca("wall_torch" if tocha else "wall_a", x, y)
	draw_rect(Rect2(p.x * B, -FORA * B, p.w * B, (p.y + p.h + FORA) * B), Color(0.42, 0.34, 0.64, 0.15))
	draw_rect(Rect2(p.x * B, -FORA * B, 18, (p.y + p.h + FORA) * B), Color(0, 0, 0, 0.35))
	draw_rect(Rect2((p.x + p.w) * B - 18, -FORA * B, 18, (p.y + p.h + FORA) * B), Color(0, 0, 0, 0.35))
	draw_texture_rect(Arte.img("cenario/archway"), Rect2((p.x + 0.5) * B, (p.y + p.h - 2) * B, B * 2, B * 2), false)


func _fonte() -> void:
	var c := Mapa.centro(Vila.FONTE.x, Vila.FONTE.y)
	draw_circle(c + Vector2(0, 5), 47, Color(0, 0, 0, 0.33))
	draw_circle(c, 45, Color("5f5a70"))
	draw_circle(c, 40, Color("a39bb5"))
	draw_circle(c, 33, Color("2f74b8"))
	draw_arc(c, 24, 0, TAU, 32, Color("7fc0ee"), 2.0)
	draw_circle(c, 11, Color("8b849c"))
	draw_circle(c - Vector2(0, 2), 7, Color("c9c2d8"))
