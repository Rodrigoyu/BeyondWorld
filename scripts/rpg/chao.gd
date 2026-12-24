class_name RpgChao
extends Node2D
## O mapa: chão, água, trilha, árvores, ruínas e o acampamento. É sempre igual em todos os PCs.
## A arte vem de assets/mundo/mundo.png (feita por jogo/ferramentas/mundo/criar.js).

const TAM := Vector2(8900, 1800)
const FOGUEIRA := Vector2(560, 900)
const FERREIRO := Vector2(330, 800)
const MERCADOR := Vector2(840, 770)
const TREINADOR := Vector2(420, 1130)
const BONECO := Vector2(680, 1180)
const ARENA := Vector2(640, 1480)
const PORTAO := 4440.0
const GUARDIAO := Vector2(4180, 900)
const ALTAR := Vector2(6050, 900)
const RIO1 := 2900.0
const RIO2 := 6750.0
const TRONO := Vector2(8250, 900) ## onde Mordekaiser espera
const PEDACO := 700.0

const REGIOES := [
	{"ate": 2900.0, "nome": "FLORESTA LUNAR", "k": "a", "luz": Color("6ff0ff"), "borda": Color("061430")},
	{"ate": 4440.0, "nome": "MATA RUBRA", "k": "b", "luz": Color("ffa040"), "borda": Color("300a08")},
	{"ate": 6750.0, "nome": "RUÍNAS DO CREPÚSCULO", "k": "c", "luz": Color("c080ff"), "borda": Color("12082c")},
	{"ate": 99999.0, "nome": "REINO DA MORTE", "k": "d", "luz": Color("50ffc8"), "borda": Color("001412")},
]

var solidos: Array = [] ## [posição, raio]
var camada: Node2D
var agua: Array = [] ## [centro, raio]
var _grade := {}
var _tex: Texture2D
var _rec := {}
var _pedacos := {} ## pedaço -> {"chao": [], "luz": []}
var _altas: Array = [] ## árvores e casas que ficam transparentes quando alguém passa atrás
var _brilhos: Array = []
var _balanco: ShaderMaterial
var _t := 0.0


static func regiao(x: float) -> int:
	for i in REGIOES.size():
		if x < REGIOES[i].ate:
			return i
	return 3


static func caminho_y(x: float) -> float:
	return 900.0 + sin(x / 420.0) * 130.0 * clampf((x - 900.0) / 500.0, 0.0, 1.0) * clampf((absf(x - ALTAR.x) - 150.0) / 450.0, 0.0, 1.0) * clampf((TRONO.x - x) / 500.0, 0.0, 1.0)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tex = load("res://assets/mundo/mundo.png")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mundo/mundo.json"))
	for k in j:
		_rec[k] = Rect2(j[k][0], j[k][1], j[k][2], j[k][3])
	_balanco = ShaderMaterial.new()
	_balanco.shader = load("res://assets/mundo/arvore.gdshader")
	var r := RandomNumberGenerator.new()
	r.seed = 7
	_aguas(r)
	_acampamento(r)
	_marcos(r)
	_mata(r)
	_miudezas(r)
	_pintar_chao()
	_montar_pedacos()


# ------------------------------------------------------------ água e chão

func _aguas(r: RandomNumberGenerator) -> void:
	for rio in [RIO1, RIO2]: # dois rios cortam o mapa, com uma ponte cada
		var y := -40.0
		while y < TAM.y + 60.0:
			var x: float = rio + sin(y / 210.0) * 75.0 * clampf((absf(y - caminho_y(rio)) - 60.0) / 200.0, 0.0, 1.0)
			agua.append([Vector2(x, y), 62.0 + r.randf_range(-6, 14)])
			y += 42.0
	for i in 60:
		var c := Vector2(r.randf_range(1350, TAM.x - 250), r.randf_range(230, TAM.y - 200))
		if not _longe(c, 230.0) or absf(c.x - PORTAO) < 260.0 or absf(c.x - RIO1) < 260.0 or absf(c.x - RIO2) < 260.0:
			continue
		var livre := true
		for a in agua:
			if a[0].distance_to(c) < 420.0:
				livre = false
		if not livre:
			continue
		var p := c
		for k in r.randi_range(3, 7):
			agua.append([p, r.randf_range(48, 88)])
			p = c + Vector2.from_angle(r.randf() * TAU) * Vector2(r.randf_range(40, 120), r.randf_range(20, 70))
			if not _longe(p, 170.0):
				p = c
	agua.append([Vector2(1010, 1290), 80.0]) # lago do acampamento
	agua.append([Vector2(1090, 1330), 92.0])
	agua.append([Vector2(1170, 1290), 70.0])
	for a in agua:
		if absf(a[0].y - caminho_y(a[0].x)) > 58.0 + a[1] or (absf(a[0].x - RIO1) > 40.0 and absf(a[0].x - RIO2) > 40.0):
			_solido(a[0], a[1] - 12.0)
	for rio in [RIO1, RIO2]: # beiradas da ponte
		for lado in [-1, 1]:
			for k in 5:
				_solido(Vector2(rio - 60 + k * 30, caminho_y(rio) + lado * 84.0), 26.0)


## Longe da trilha e dos lugares importantes.
func _longe(p: Vector2, d: float) -> bool:
	return absf(p.y - caminho_y(p.x)) > d and p.distance_to(FOGUEIRA) > 560.0 + d * 0.3 and p.distance_to(ARENA) > 330.0 + d * 0.5 and p.distance_to(ALTAR) > 520.0 + d * 0.5 and p.distance_to(TRONO) > 500.0 + d * 0.5


func _pintar_chao() -> void:
	var e := 10.0
	var w := int(TAM.x / e)
	var h := int(TAM.y / e)
	var dados := PackedByteArray()
	dados.resize(w * h * 3)
	for x in w:
		var cy := caminho_y(x * e)
		if x * e < 640.0 or x * e > TRONO.x:
			continue
		for y in range(maxi(0, int((cy - 110) / e)), mini(h, int((cy + 110) / e))):
			dados[(y * w + x) * 3] = int(255 * clampf(0.5 + (58.0 - absf(y * e - cy)) / 70.0, 0.0, 1.0))
	var marcar := func(c: Vector2, raio: Vector2, canal: int, borda: float) -> void:
		for y in range(maxi(0, int((c.y - raio.y - borda) / e)), mini(h, int((c.y + raio.y + borda) / e) + 1)):
			for x in range(maxi(0, int((c.x - raio.x - borda) / e)), mini(w, int((c.x + raio.x + borda) / e) + 1)):
				var v := (Vector2(x, y) * e - c) / raio
				var i := (y * w + x) * 3 + canal
				dados[i] = maxi(dados[i], int(255 * clampf(0.5 + (1.0 - v.length()) * raio.y / borda, 0.0, 1.0)))
	marcar.call(FOGUEIRA, Vector2(400, 260), 0, 70.0)
	marcar.call(FOGUEIRA, Vector2(135, 105), 2, 60.0)
	marcar.call(FERREIRO + Vector2(-10, 10), Vector2(120, 70), 2, 60.0)
	marcar.call(MERCADOR + Vector2(0, 10), Vector2(120, 70), 2, 60.0)
	marcar.call(ARENA, Vector2(300, 235), 2, 60.0)
	marcar.call(ALTAR, Vector2(470, 440), 2, 80.0)
	marcar.call(TRONO, Vector2(500, 440), 2, 80.0)
	marcar.call(Vector2(PORTAO, caminho_y(PORTAO)), Vector2(170, 130), 2, 70.0)
	for q in [Vector2(4980, 520), Vector2(5320, 1330), Vector2(6480, 1400), Vector2(5120, 1500), Vector2(6420, 380), Vector2(7350, 480), Vector2(7500, 1400)]:
		marcar.call(q, Vector2(210, 130), 2, 90.0)
	for a in agua:
		marcar.call(a[0], Vector2(a[1], a[1]), 1, 90.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/mundo/chao.gdshader")
	m.set_shader_parameter("mapa", ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGB8, dados)))
	for t in [["grama", "chao_grama"], ["laje", "piso_laje"], ["osso", "piso_osso"], ["caverna", "piso_caverna"]]:
		m.set_shader_parameter(t[0], load("res://assets/mundo/%s.png" % t[1]))
	m.set_shader_parameter("tam", TAM)
	var pl := Polygon2D.new()
	pl.polygon = PackedVector2Array([Vector2.ZERO, Vector2(TAM.x, 0), TAM, Vector2(0, TAM.y)])
	pl.material = m
	add_child(pl)


# ------------------------------------------------------------ objetos

func _pedaco(x: float) -> Dictionary:
	var i := clampi(int(x / PEDACO), 0, int(TAM.x / PEDACO))
	if not _pedacos.has(i):
		_pedacos[i] = {"chao": [], "luz": []}
	return _pedacos[i]


## Põe um objeto de pé no mapa. raio = quanto ele bloqueia; brilho = luz em volta.
func _por(p: Vector2, nome: String, raio := 0.0, vira := false, brilho := 0.0, cor := Color.WHITE, esc := 2.0) -> Sprite2D:
	var rec: Rect2 = _rec[nome]
	var s := Sprite2D.new()
	s.texture = _tex
	s.region_enabled = true
	s.region_rect = rec
	s.scale = Vector2(-esc if vira else esc, esc)
	s.centered = false
	s.offset = Vector2(-roundf(rec.size.x / 2.0), -rec.size.y + 3)
	s.position = p
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	camada.add_child(s)
	var alto := rec.size.y * esc
	if rec.size.y > 90.0:
		_altas.append([s, rec.size.x * esc * 0.42, alto])
	var larga := rec.size.x * esc
	_pedaco(p.x).chao.append(["sombra", p, minf(larga * 0.42, 74.0)])
	if raio > 0.0:
		_solido(p, raio)
	if brilho > 0.0:
		_luz(p + Vector2(0, -alto * 0.45), brilho, cor)
	return s


func _luz(p: Vector2, raio: float, cor: Color) -> void:
	_pedaco(p.x).luz.append([p, raio, cor])


func _rente(p: Vector2, nome: String, vira := false) -> void:
	_pedaco(p.x).chao.append(["peca", p, _rec[nome], vira])


func _acampamento(r: RandomNumberGenerator) -> void:
	for c in [[Vector2(250, 640), "casa1"], [Vector2(560, 600), "casa2"], [Vector2(860, 650), "casa3"]]:
		_por(c[0], c[1])
		for k in [-70, -25, 25, 70]:
			_solido(c[0] + Vector2(k, -34), 36.0)
		_luz(c[0] + Vector2(-62, -48), 70.0, Color("ffc060"))
		_luz(c[0] + Vector2(62, -48), 70.0, Color("ffc060"))
	_por(FERREIRO + Vector2(-56, 10), "bigorna", 24.0)
	_por(FERREIRO + Vector2(-112, -20), "armas", 26.0)
	_por(FERREIRO + Vector2(-108, 50), "barril", 22.0)
	_por(FERREIRO + Vector2(82, -26), "lanterna", 8.0, false, 120.0, Color("ffb050"))
	_por(MERCADOR + Vector2(82, -6), "alquimia", 34.0)
	_por(MERCADOR + Vector2(150, -44), "pocoes", 26.0)
	_por(MERCADOR + Vector2(-66, -12), "saco", 16.0)
	_por(MERCADOR + Vector2(168, 40), "caixa", 22.0)
	_por(MERCADOR + Vector2(-100, 20), "jarro", 14.0)
	_por(MERCADOR + Vector2(118, 44), "lanterna", 8.0, false, 120.0, Color("ffb050"))
	_por(TREINADOR + Vector2(-90, -10), "armas", 26.0)
	_por(TREINADOR + Vector2(-140, 40), "caixa", 22.0)
	_por(Vector2(200, 960), "bau", 24.0)
	_por(Vector2(255, 1010), "saco", 14.0)
	for q in [Vector2(985, 800), Vector2(985, 1050)]:
		_por(q, "a_cristal2", 20.0, q.y > 900, 130.0, Color("6ff0ff"))
	for i in 9: # cristais em volta da arena
		var p := ARENA + Vector2.from_angle(TAU * i / 9.0 + 0.2) * Vector2(340, 250)
		if p.y < TAM.y - 40.0 and p.distance_to(BONECO) > 90.0:
			_por(p, "a_cristais", 16.0, i % 2 == 0, 80.0, Color("6ff0ff"))
	_solido(FOGUEIRA, 20.0)
	_solido(BONECO, 16.0)
	_luz(FOGUEIRA + Vector2(0, -20), 230.0, Color("ff9a40"))
	for i in 7:
		var p := Vector2(r.randf_range(60, 1050), r.randf_range(180, 470))
		if not _perto(p, 80.0):
			_por(p, "a_cogumelo" if i % 2 == 0 else "a_cogumelo2", 16.0, false, 110.0, Color("6ff0ff") if i % 2 == 0 else Color("ff70e0"))


func _marcos(r: RandomNumberGenerator) -> void:
	# muralha entre a Mata Rubra e as Ruínas
	var y := 60.0
	while y < TAM.y:
		if absf(y - caminho_y(PORTAO)) > 118.0:
			_por(Vector2(PORTAO + r.randf_range(-14, 14), y), "c_rocha" if r.randf() < 0.75 else "c_rocha2", 40.0, r.randf() < 0.5, 0.0, Color.WHITE, 3.0)
		y += 48.0
	for lado in [-1, 1]:
		_por(Vector2(PORTAO, caminho_y(PORTAO) + lado * 112.0 + 6), "c_cristal", 30.0, lado > 0, 210.0, Color("c080ff"))
	# altar do relógio
	for a in 10:
		var p := ALTAR + Vector2.from_angle(TAU * a / 10.0 + 0.31) * Vector2(500, 470)
		if absf(p.y - caminho_y(p.x)) > 90.0:
			if a % 2 == 0:
				_por(p, "c_cristal" if a % 4 == 0 else "c_cristal2", 28.0, a > 5, 190.0, Color("c080ff"))
			else:
				_por(p, "pilar_bacia" if r.randf() < 0.5 else "pilar", 16.0, false, 0.0, Color.WHITE, 3.0)
	# trono de Mordekaiser
	for a in 14:
		var p := TRONO + Vector2.from_angle(TAU * a / 14.0 + 0.22) * Vector2(545, 480)
		if absf(p.y - caminho_y(p.x)) < 95.0 and p.x < TRONO.x:
			continue
		match a % 3:
			0: _por(p, "d_cristal", 30.0, a % 2 == 0, 230.0, Color("50ffc8"))
			1: _por(p, "tocha", 14.0, false, 170.0, Color("50ffc8"), 3.0)
			_: _por(p, "caveiras", 34.0)
	_por(TRONO + Vector2(430, -40), "d_cristal", 34.0, false, 260.0, Color("50ffc8"), 3.0)
	_por(TRONO + Vector2(430, 90), "d_cristal2", 34.0, true, 260.0, Color("50ffc8"), 3.0)
	# ruínas e cemitérios
	for q in [[Vector2(4980, 520), 0], [Vector2(5320, 1330), 1], [Vector2(6480, 1400), 0], [Vector2(5120, 1500), 1], [Vector2(6420, 380), 1], [Vector2(7350, 480), 1], [Vector2(7500, 1400), 1]]:
		for i in 6:
			var p: Vector2 = q[0] + Vector2((i % 3 - 1) * 125.0, -70.0 if i < 3 else 75.0) + Vector2(r.randf_range(-12, 12), r.randf_range(-10, 10))
			if _perto(p, 50.0) or not _longe(p, 60.0):
				continue
			if q[1] == 1:
				var n: String = ["lapide", "lapide_quebrada", "tumulo", "tumulo_quebrado"][r.randi() % 4]
				_por(p, n, 26.0 if n.begins_with("tumulo") else 16.0)
			else:
				var n: String = ["pilar", "pilar_quebrado", "pilar_bacia", "coluna_caida"][r.randi() % 4]
				_por(p, n, 18.0, false, 0.0, Color.WHITE, 3.0 if n.begins_with("pilar") else 2.0)
		_por(q[0] + Vector2(0, 8), "tesouro" if q[1] == 0 else "vaso_verde", 20.0, false, 90.0, Color("ffd060") if q[1] == 0 else Color("50ffc8"))
	# lanternas e tochas na trilha
	var x := 1150.0
	var lado := 1.0
	while x < TRONO.x - 650.0:
		var p := Vector2(x, caminho_y(x) + lado * 86.0)
		if absf(x - RIO1) > 130.0 and absf(x - RIO2) > 130.0 and absf(x - PORTAO) > 120.0 and p.distance_to(ALTAR) > 520.0:
			var g: Dictionary = REGIOES[regiao(x)]
			if x < PORTAO:
				_por(p, "lanterna", 7.0, false, 130.0, Color("ffc468"))
			else:
				_por(p, "tocha", 9.0, false, 120.0, g.luz)
		x += 330.0
		lado = -lado


func _mata(r: RandomNumberGenerator) -> void:
	var bosque := FastNoiseLite.new()
	bosque.seed = 11
	bosque.frequency = 0.0016
	var tipos := {
		"a": ["a_copa_ciano", "a_copa_ciano", "a_copa_violeta", "a_copa_rosa", "a_pinho_ciano", "a_pinho_violeta", "a_gigante", "a_gigante2"],
		"b": ["b_alta_rubra", "b_alta_rubra", "b_alta_ouro", "b_alta_vinho", "b_copa_rubra", "b_copa_ouro"],
		"c": ["c_seca", "c_gelo", "c_gelo", "c_pinho", "c_rocha", "pilar_quebrado"],
		"d": ["d_seca", "d_seca", "d_pinho", "d_rocha", "d_rocha2"],
	}
	for i in 3600:
		var p := Vector2(r.randf_range(20, TAM.x - 20), r.randf_range(70, TAM.y - 6))
		var borda: bool = p.y < 210 or p.y > TAM.y - 95 or p.x < 90 or p.x > TAM.x - 100
		var k: String = REGIOES[regiao(p.x)].k
		if not borda and (bosque.get_noise_2dv(p) < 0.08 or r.randf() > (0.45 if k in ["a", "b"] else 0.25)):
			continue
		if not _longe(p, 150.0) and not (borda and _longe(p, 60.0)) or absf(p.x - PORTAO) < 110.0:
			continue
		if _perto(p, 74.0):
			continue
		var n: String = tipos[k][r.randi() % tipos[k].size()]
		var s := _por(p, n, 17.0 if n.contains("rocha") == false else 30.0, r.randf() < 0.5, 90.0 if n == "c_gelo" else 0.0, Color("d070ff"))
		if not n.contains("rocha") and not n.begins_with("pilar"):
			s.material = _balanco
	# cristais, cogumelos gigantes, rochas e moitas nas clareiras
	for i in 900:
		var p := Vector2(r.randf_range(60, TAM.x - 60), r.randf_range(160, TAM.y - 60))
		if not _longe(p, 105.0) or absf(p.x - PORTAO) < 100.0 or _perto(p, 78.0):
			continue
		if r.randf() > 0.42:
			continue
		var g: Dictionary = REGIOES[regiao(p.x)]
		var k: String = g.k
		var v := r.randf() < 0.5
		match r.randi() % 9:
			0: _por(p, k + "_cristal", 26.0, v, 190.0, g.luz)
			1: _por(p, k + "_cristal2", 20.0, v, 130.0, g.luz)
			2: _por(p, k + "_cristais", 14.0, v, 80.0, g.luz)
			3, 4: _por(p, "a_cogumelo2" if k == "a" and v else k + "_cogumelo", 16.0, v, 110.0, Color("ff70e0") if k == "a" and v else g.luz)
			5: _por(p, k + "_rocha2", 26.0, v)
			6: _por(p, "caveiras" if k == "d" else k + "_moita", 24.0, v)
			_: _por(p, k + "_moita2" if k in ["a", "b"] else ("ossos" if k == "d" else "coluna_caida"), 24.0, v)


func _miudezas(r: RandomNumberGenerator) -> void:
	var tufos := FastNoiseLite.new()
	tufos.seed = 5
	tufos.frequency = 0.004
	for i in 5200:
		var p := Vector2(r.randf_range(0, TAM.x), r.randf_range(20, TAM.y))
		if tufos.get_noise_2dv(p) < r.randf_range(-0.25, 0.3) or absf(p.y - caminho_y(p.x)) < 74.0 or p.distance_to(ALTAR) < 470.0 or p.distance_to(TRONO) < 500.0 or p.distance_to(ARENA) < 300.0:
			continue
		if ((p - FOGUEIRA) / Vector2(430, 290)).length() < 1.0 or _na_agua(p, 16.0):
			continue
		var k: String = REGIOES[regiao(p.x)].k
		var n: String = k + "_p_" + ["fol", "grande", "taboa", "samambaia", "tufo", "trevo", "tufo", "fol"][r.randi() % 8]
		var sorte := r.randf()
		if k != "d" and sorte < 0.17:
			n = k + "_flor%d" % r.randi_range(0, 2)
		elif sorte < 0.21:
			n = k + "_pedra"
		elif k == "b" and sorte < 0.36:
			n = "b_folhas"
		elif k in ["a", "b"] and sorte < 0.26:
			n = k + "_ovo"
		elif k == "a" and sorte < 0.33:
			n = "margarida%d" % r.randi_range(0, 3)
		elif k == "d" and sorte < 0.27:
			n = "ossos"
		_rente(p, n, r.randf() < 0.5)
		if n.contains("_flor") and r.randf() < 0.3:
			_luz(p + Vector2(0, -20), 46.0, REGIOES[regiao(p.x)].luz)
	for a in agua:
		if r.randf() < 0.45:
			_luz(a[0], a[1] * 1.9, Color(REGIOES[regiao(a[0].x)].luz, 0.55))


func _na_agua(p: Vector2, folga: float) -> bool:
	for a in agua:
		if absf(a[0].x - p.x) < 130.0 and a[0].distance_to(p) < a[1] + folga:
			return true
	return false


# ------------------------------------------------------------ desenho por pedaços

func _montar_pedacos() -> void:
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	soma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 128
	g.height = 128
	for i in _pedacos:
		var d: Dictionary = _pedacos[i]
		var base := Node2D.new()
		base.draw.connect(func():
			for q in d.chao:
				if q[0] == "sombra":
					base.draw_set_transform(q[1], 0.0, Vector2(1, 0.38))
					base.draw_circle(Vector2.ZERO, q[2], Color(0.02, 0.02, 0.08, 0.32))
					base.draw_set_transform(Vector2.ZERO)
			for q in d.chao:
				if q[0] == "peca":
					var t: Vector2 = q[2].size * 2.0
					base.draw_texture_rect_region(_tex, Rect2(q[1] - Vector2(t.x / 2.0, t.y), Vector2(-t.x if q[3] else t.x, t.y)), q[2]))
		add_child(base)
		var luz := Node2D.new()
		luz.material = soma
		luz.z_index = 1
		luz.draw.connect(func():
			for q in d.luz:
				luz.draw_texture_rect(g, Rect2(q[0] - Vector2.ONE * q[1], Vector2.ONE * q[1] * 2.0), false, q[2]))
		add_child(luz)
		_brilhos.append([luz, i * 1.7])
	var piso := Node2D.new()
	piso.draw.connect(_desenhar_marcos.bind(piso))
	add_child(piso)


func _desenhar_marcos(n: Node2D) -> void:
	var tabua: Texture2D = load("res://assets/mundo/piso_tabua.png")
	for rio in [RIO1, RIO2]: # pontes
		var y := caminho_y(rio)
		var cor := Color("e8c8a0") if rio == RIO1 else Color("8a9a98")
		n.draw_rect(Rect2(rio - 112, y - 50, 224, 116), Color(0, 0, 0, 0.45))
		for i in 14:
			var x: float = rio - 112 + i * 16
			n.draw_texture_rect_region(tabua, Rect2(x, y - 56, 15, 112), Rect2(4 + i % 4 * 28, 0, 15, 112), cor * (0.86 + (i * 7 % 4) * 0.06))
			n.draw_rect(Rect2(x + 14, y - 56, 2, 112), Color(0, 0, 0, 0.45))
		for lado in [-60, 52]:
			n.draw_rect(Rect2(rio - 118, y + lado, 236, 9), cor * Color(0.42, 0.32, 0.3))
			n.draw_rect(Rect2(rio - 118, y + lado, 236, 3), cor * Color(0.75, 0.6, 0.5))
			for k in 4:
				n.draw_rect(Rect2(rio - 118 + k * 75, y + lado - 12, 11, 24), cor * Color(0.5, 0.38, 0.34))
				n.draw_rect(Rect2(rio - 118 + k * 75, y + lado - 12, 11, 5), cor * Color(0.9, 0.72, 0.6))
	# círculos de runas
	for q in [[ARENA, 205.0, Color("6ff0ff")], [ALTAR, 400.0, Color("c090ff")], [TRONO, 410.0, Color("50ffc8")]]:
		var c: Color = q[2]
		n.draw_arc(q[0], q[1], 0, TAU, 90, Color(c, 0.4), 4.0)
		n.draw_arc(q[0], q[1] - 26.0, 0, TAU, 90, Color(c, 0.2), 2.0)
		for i in 24:
			var a := TAU * i / 24.0
			var p: Vector2 = q[0] + Vector2.from_angle(a) * (q[1] - 13.0)
			var d := Vector2.from_angle(a)
			var l := d.orthogonal()
			n.draw_polyline(PackedVector2Array([p - d * 7 - l * 4, p + d * 7, p - d * 7 + l * 4, p + l * (6 if i % 2 == 0 else -6)]), Color(c, 0.45), 2.0)
	for i in 5: # pentagrama do trono
		var a := TRONO + Vector2.from_angle(TAU * i / 5.0 - PI / 2) * 384.0
		var b := TRONO + Vector2.from_angle(TAU * (i + 2) / 5.0 - PI / 2) * 384.0
		n.draw_line(a, b, Color("50ffc8", 0.13), 5.0)
	# altar do Relógio Quebrado
	n.draw_circle(ALTAR, 52, Color("15102a"))
	n.draw_circle(ALTAR, 46, Color("2b2350"))
	n.draw_arc(ALTAR, 48, 0, TAU, 40, Color("a890e8"), 5.0)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		n.draw_line(ALTAR + d * 34, ALTAR + d * 41, Color("d8c8ff"), 3.0)
	n.draw_line(ALTAR, ALTAR + Vector2(0, -30), Color("7ff0ff"), 4.0)
	n.draw_line(ALTAR, ALTAR + Vector2(5, -20), Color("7ff0ff"), 5.0)


## noite: 0 = dia claro, 1 = noite. quem: posição de quem está jogando.
func animar(delta: float, noite: float, quem: Vector2) -> void:
	_t += delta
	for b in _brilhos:
		b[0].modulate.a = lerpf(0.42, 1.0, noite) * (0.9 + 0.1 * sin(_t * 1.8 + b[1]))
	for a in _altas:
		var s: Sprite2D = a[0]
		var v := quem - s.position
		var some: bool = v.y < 4.0 and v.y > -a[2] + 10.0 and absf(v.x) < a[1]
		var alvo := 0.38 if some else 1.0
		if s.modulate.a != alvo:
			s.modulate.a = move_toward(s.modulate.a, alvo, delta * 4.0)


# ------------------------------------------------------------ colisão

func _solido(p: Vector2, raio: float) -> void:
	solidos.append([p, raio])
	var c := Vector2i(p / 160.0)
	if not _grade.has(c):
		_grade[c] = []
	_grade[c].append([p, raio])


func _perto(p: Vector2, d: float) -> bool:
	for s in vizinhos(p):
		if s[0].distance_to(p) < maxf(d, s[1] + 30.0):
			return true
	return false


func vizinhos(p: Vector2) -> Array:
	var c := Vector2i(p / 160.0)
	var saida := []
	for x in range(-1, 2):
		for y in range(-1, 2):
			saida.append_array(_grade.get(c + Vector2i(x, y), []))
	return saida
