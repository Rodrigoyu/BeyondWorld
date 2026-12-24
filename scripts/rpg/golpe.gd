class_name RpgGolpe
## Formas dos golpes: a mesma conta serve para jogadores, inimigos e avisos no chão.

static func dentro(ponto: Vector2, folga: float, g: Dictionary) -> bool:
	var v: Vector2 = ponto - g.p
	match g.forma:
		"circulo":
			return v.length() <= g.r + folga
		"cone":
			if v.length() > g.r + folga:
				return false
			if v.length() < folga + 10.0:
				return true
			var extra := rad_to_deg(asin(clampf(folga / v.length(), 0.0, 1.0)))
			return absf(rad_to_deg(v.angle_to(g.d))) <= g.ang * 0.5 + extra
		"linha":
			var frente := v.dot(g.d)
			return frente >= -folga and frente <= g.r + folga and absf(v.cross(g.d)) <= g.larg * 0.5 + folga
	return false


static func pontos(g: Dictionary, parte := 1.0) -> PackedVector2Array:
	var saida := PackedVector2Array()
	match g.forma:
		"circulo":
			for i in 40:
				saida.append(g.p + Vector2.from_angle(TAU * i / 40.0) * g.r * parte)
		"cone":
			saida.append(g.p)
			var meio: float = g.d.angle()
			for i in 21:
				saida.append(g.p + Vector2.from_angle(meio + deg_to_rad(g.ang) * (i / 20.0 - 0.5)) * g.r * parte)
		"linha", "proj":
			var l: Vector2 = g.d.orthogonal() * g.get("larg", 14.0) * 0.5
			var f: Vector2 = g.d * g.r * parte
			saida = PackedVector2Array([g.p - l, g.p + l, g.p + l + f, g.p - l + f])
	return saida
