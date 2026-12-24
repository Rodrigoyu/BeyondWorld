class_name Efeitos
extends Node2D
## Efeitos passageiros: animações, partículas, anéis, números e corpos.

const TIRAS := {
	"fire": {"n": 5, "ini": 2, "tam": Vector2(192, 192)},
	"hit": {"n": 5, "ini": 0, "tam": Vector2(160, 160)},
	"slash": {"n": 4, "ini": 0, "tam": Vector2(256, 256)},
	"lightning": {"n": 4, "ini": 0, "tam": Vector2(224, 700), "em_pe": true},
	"levelup": {"n": 4, "ini": 0, "tam": Vector2(160, 380), "em_pe": true},
}
const MAX_PARTICULAS := 350

var _animacoes := []
var _particulas := []
var _aneis := []
var _numeros := []
var tremor := 0.0


func limpar() -> void:
	_animacoes.clear()
	_particulas.clear()
	_aneis.clear()
	_numeros.clear()


func animar(tira: String, pos: Vector2, largura: float, dura: float, angulo := 0.0, cor := Color.WHITE) -> void:
	_animacoes.append({"tira": tira, "pos": pos, "larg": largura, "dura": dura, "ang": angulo, "cor": cor, "t": 0.0})


func anel(pos: Vector2, raio: float, cor: Color) -> void:
	_aneis.append({"pos": pos, "raio": raio, "cor": cor, "t": 0.0})


func numero(pos: Vector2, texto: String, cor: Color, tam := 17, dura := 0.8) -> void:
	_numeros.append({"pos": pos + Vector2(randf_range(-7, 7), 0), "texto": texto, "cor": cor, "tam": tam, "dura": dura, "t": 0.0})


func faiscas(pos: Vector2, cor: Color, quantas: int, vel: float) -> void:
	for i in quantas:
		if _particulas.size() >= MAX_PARTICULAS:
			return
		var vida := randf_range(0.3, 0.65)
		_particulas.append({"pos": pos, "vel": Vector2.from_angle(randf() * TAU) * vel * randf_range(0.4, 1.0), "vida": vida, "max": vida, "cor": cor, "tam": randf_range(3, 6)})


func tremer(forca: float) -> void:
	tremor = maxf(tremor, forca)


func _process(dt: float) -> void:
	tremor = tremor * pow(0.0001, dt) if tremor > 0.5 else 0.0
	for lista in [_animacoes, _aneis, _numeros]:
		for o in lista:
			o.t += dt
	_animacoes = _animacoes.filter(func(o): return o.t < o.dura)
	_aneis = _aneis.filter(func(o): return o.t < 0.35)
	_numeros = _numeros.filter(func(o): return o.t < o.dura)
	for p in _particulas:
		p.vida -= dt
		p.pos += p.vel * dt
		p.vel *= pow(0.05, dt)
	_particulas = _particulas.filter(func(p): return p.vida > 0.0)
	queue_redraw()


func _draw() -> void:
	for a in _aneis:
		var k: float = a.t / 0.35
		draw_arc(a.pos, a.raio * (0.3 + 0.7 * k), 0, TAU, 48, Color(a.cor, 1.0 - k), 5.0 * (1.0 - k) + 1.0)
	for a in _animacoes:
		var t: Dictionary = TIRAS[a.tira]
		var quadro: int = t.ini + int(a.t / a.dura * (t.n - t.ini))
		var tam := Vector2(a.larg, a.larg * t.tam.y / t.tam.x)
		var base := Vector2(-tam.x / 2, -tam.y) if t.get("em_pe", false) else -tam / 2
		draw_set_transform(a.pos, a.ang)
		draw_texture_rect_region(Arte.img("efeitos/" + a.tira), Rect2(base, tam), Rect2(Vector2(quadro * t.tam.x, 0), t.tam), a.cor)
	draw_set_transform(Vector2.ZERO)
	for p in _particulas:
		var s: float = p.tam * p.vida / p.max
		draw_rect(Rect2(p.pos - Vector2(s, s) / 2, Vector2(s, s)), p.cor)
	for n in _numeros:
		var k: float = n.t / n.dura
		Arte.texto(self, n.texto, n.pos - Vector2(0, 34.0 * k), n.tam, Color(n.cor, 1.0 - k * k))
