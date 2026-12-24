class_name RpgFx
extends Node2D
## Efeitos: cortes, explosões, números de dano e os cristais da derrota. As funções @rpc aparecem para todos.

var lista: Array = []
var _fonte := ThemeDB.fallback_font


func _process(delta: float) -> void:
	for e in lista:
		e.t += delta
	lista = lista.filter(func(e): return e.t < e.dur)
	queue_redraw()


func por(e: Dictionary) -> void:
	e.t = 0.0
	if lista.size() < 260:
		lista.append(e)


@rpc("any_peer", "call_local", "unreliable")
func corte(p: Vector2, ang: float, r: float, arco: float, cor: Color) -> void:
	por({"k": "corte", "p": p + Vector2(0, -20), "ang": ang, "r": r, "arco": deg_to_rad(arco), "cor": cor, "dur": 0.2})


@rpc("any_peer", "call_local", "unreliable")
func estocada(p: Vector2, ang: float, r: float, larg: float, cor: Color) -> void:
	por({"k": "estocada", "p": p + Vector2(0, -20), "ang": ang, "r": r, "larg": larg, "cor": cor, "dur": 0.2})


@rpc("any_peer", "call_local", "unreliable")
func explosao(p: Vector2, r: float, cor: Color) -> void:
	por({"k": "explosao", "p": p, "r": r, "cor": cor, "dur": 0.35})
	Som.tocar("explosao")


@rpc("any_peer", "call_local", "unreliable")
func marca(p: Vector2, r: float, dur: float, cor: Color) -> void:
	por({"k": "marca", "p": p, "r": r, "cor": cor, "dur": dur})


@rpc("any_peer", "call_local", "unreliable")
func anel(p: Vector2, r: float, cor: Color) -> void:
	por({"k": "anel", "p": p + Vector2(0, -20), "r": r, "cor": cor, "dur": 0.4})


@rpc("any_peer", "call_local", "unreliable")
func parry(p: Vector2) -> void:
	por({"k": "anel", "p": p + Vector2(0, -24), "r": 70.0, "cor": Color("ffd76a"), "dur": 0.35})
	por({"k": "anel", "p": p + Vector2(0, -24), "r": 46.0, "cor": Color("7ff0ff"), "dur": 0.28})
	texto(p + Vector2(0, -80), "PARRY!", Color("ffd76a"), 26)


@rpc("any_peer", "call_local", "unreliable")
func rastro(p: Vector2, _heroi: String, d: Vector2) -> void:
	por({"k": "rastro", "p": p + Vector2(0, -26), "d": d, "dur": 0.3})


@rpc("any_peer", "call_local", "unreliable")
func numero(p: Vector2, v: float, tipo: String) -> void:
	var c: Array = {"normal": [Color.WHITE, 18], "crit": [Color("ffb03c"), 24], "tonto": [Color("ff5a3c"), 28], "ferido": [Color("ff7a7a"), 22], "sangue": [Color("d8506a"), 14]}[tipo]
	por({"k": "texto", "p": p + Vector2(randf_range(-16, 16), randf_range(-8, 8)), "s": str(roundi(v)), "cor": c[0], "tam": c[1], "dur": 0.8, "salto": tipo != "normal"})


@rpc("any_peer", "call_local", "reliable")
func texto_todos(p: Vector2, s: String, cor: Color) -> void:
	texto(p, s, cor, 22)


@rpc("any_peer", "call_local", "unreliable")
func som(nome: String) -> void:
	Som.tocar(nome)


func texto(p: Vector2, s: String, cor: Color, tam: int) -> void:
	por({"k": "texto", "p": p, "s": s, "cor": cor, "tam": tam, "dur": 0.9, "salto": true})


## O inimigo se quebra em cristais, como em SAO.
func cristais(p: Vector2, n: int, cor: Color) -> void:
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(40, 210)
		por({"k": "cristal", "p": p + Vector2(randf_range(-16, 16), randf_range(-60, 0)), "v": v + Vector2(0, -90), "giro": randf_range(-6, 6), "tam": randf_range(4, 12), "cor": cor.lerp(Color.WHITE, randf() * 0.6), "dur": randf_range(0.5, 1.1)})


func _draw() -> void:
	for e in lista:
		var x: float = e.t / e.dur
		var a := 1.0 - x
		match e.k:
			"corte":
				var pts := PackedVector2Array()
				var ini: float = e.ang - e.arco * 0.5
				var ate: float = e.arco * minf(1.0, x * 2.2)
				for i in 15:
					pts.append(e.p + Vector2.from_angle(ini + ate * i / 14.0) * e.r)
				for i in 15:
					var j := 14 - i
					pts.append(e.p + Vector2.from_angle(ini + ate * j / 14.0) * e.r * (1.0 - 0.34 * sin(PI * j / 14.0) - 0.01))
				_poligono(pts, Color(e.cor, a * 0.85))
			"estocada":
				var d := Vector2.from_angle(e.ang)
				var l: Vector2 = d.orthogonal() * e.larg * 0.35 * a
				var fim: Vector2 = e.p + d * e.r * minf(1.0, x * 3.0 + 0.3)
				_poligono(PackedVector2Array([e.p + l * 0.3, fim - d * e.r * 0.25 + l, fim, fim - d * e.r * 0.25 - l, e.p - l * 0.3]), Color(e.cor, a * 0.9))
			"explosao":
				draw_circle(e.p, e.r * (0.4 + 0.6 * sqrt(x)), Color(e.cor, a * 0.45))
				draw_arc(e.p, e.r * sqrt(x), 0, TAU, 40, Color(1, 1, 1, a), 5.0 * a + 1.0)
			"marca":
				draw_circle(e.p, e.r * x, Color(e.cor, 0.22))
				draw_arc(e.p, e.r, 0, TAU, 40, Color(e.cor, 0.8), 2.0)
			"anel":
				draw_arc(e.p, e.r * sqrt(x), 0, TAU, 32, Color(e.cor, a), 5.0 * a + 1.0)
			"rastro":
				for i in 4:
					draw_circle(e.p + e.d * i * 26.0, 15.0 * a, Color(0.7, 0.9, 1.0, a * 0.3))
			"texto":
				var y := -34.0 * x - (sin(minf(x * 3.0, 1.0) * PI) * 12.0 if e.salto else 0.0)
				var p: Vector2 = e.p + Vector2(-150, y)
				var alfa := minf(1.0, a * 2.0)
				draw_string_outline(_fonte, p, e.s, HORIZONTAL_ALIGNMENT_CENTER, 300, e.tam, 6, Color(0.08, 0.05, 0.1, alfa))
				draw_string(_fonte, p, e.s, HORIZONTAL_ALIGNMENT_CENTER, 300, e.tam, Color(e.cor, alfa))
			"cristal":
				var p: Vector2 = e.p + e.v * e.t + Vector2(0, 160.0 * e.t * e.t)
				var g: float = e.giro * e.t
				_poligono(PackedVector2Array([p + Vector2(0, -e.tam).rotated(g), p + Vector2(e.tam * 0.5, 0).rotated(g), p + Vector2(0, e.tam).rotated(g), p + Vector2(-e.tam * 0.5, 0).rotated(g)]), Color(e.cor, a))


func _poligono(p: PackedVector2Array, c: Color) -> void:
	if not Geometry2D.triangulate_polygon(p).is_empty():
		draw_colored_polygon(p, c)
