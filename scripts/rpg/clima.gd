class_name RpgClima
extends CanvasLayer
## O ar de cada região: vaga-lumes, folhas, poeira de cristal e almas subindo; e a moldura escura da tela.

const N := 70

var regiao := 0
var _p: Array = []
var _no: Node2D
var _moldura: ShaderMaterial
var _t := 0.0
var _antes := Vector2.ZERO


func _ready() -> void:
	layer = 1
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_no = Node2D.new()
	_no.draw.connect(_desenhar)
	add_child(_no)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moldura = ShaderMaterial.new()
	_moldura.shader = load("res://assets/mundo/moldura.gdshader")
	r.material = _moldura
	add_child(r)
	for i in N:
		_p.append([Vector2(randf() * 1920.0, randf() * 1080.0), randf(), randf_range(0.5, 1.3)])


func atualizar(delta: float, camera: Vector2, zoom: float) -> void:
	_t += delta
	regiao = RpgChao.regiao(camera.x)
	var tela := _no.get_viewport_rect().size + Vector2(80, 80)
	var anda := (camera - _antes) * zoom
	_antes = camera
	for q in _p:
		var v := Vector2.ZERO
		match regiao:
			0: v = Vector2(sin(_t * 0.8 + q[1] * 40.0) * 22.0, cos(_t * 0.6 + q[1] * 70.0) * 18.0 - 6.0)
			1: v = Vector2(-46.0 + sin(_t * 1.6 + q[1] * 40.0) * 38.0, 48.0)
			2: v = Vector2(sin(_t * 0.4 + q[1] * 40.0) * 12.0, -12.0)
			_: v = Vector2(sin(_t * 1.3 + q[1] * 40.0) * 20.0, -58.0)
		q[0] = (q[0] + v * q[2] * delta - (anda * q[2] if anda.length() < 300.0 else Vector2.ZERO)).posmodv(tela)
	var cor: Color = RpgChao.REGIOES[regiao].borda
	var atual: Color = _moldura.get_shader_parameter("cor") if _moldura.get_shader_parameter("cor") != null else cor
	_moldura.set_shader_parameter("cor", atual.lerp(Color(cor, 0.72), minf(1.0, delta * 1.5)))
	_no.queue_redraw()


func _desenhar() -> void:
	var luz: Color = RpgChao.REGIOES[regiao].luz
	for q in _p:
		var p: Vector2 = q[0] - Vector2(40, 40)
		var pulsa := 0.5 + 0.5 * sin(_t * 2.4 + q[1] * 90.0)
		match regiao:
			0:
				var c := luz if q[1] < 0.7 else Color("ff90f0")
				_no.draw_circle(p, 7.0 * q[2], Color(c, 0.1 * pulsa))
				_no.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(c, 0.85 * pulsa))
			1:
				_no.draw_set_transform(p, _t * 1.5 * q[2] + q[1] * 9.0, Vector2(1.0, 0.35 + 0.65 * pulsa))
				_no.draw_rect(Rect2(-4, -3, 8, 6), Color("d8402c", 0.8) if q[1] < 0.6 else Color("ffb040", 0.8))
				_no.draw_set_transform(Vector2.ZERO)
			2:
				_no.draw_set_transform(p, PI / 4)
				_no.draw_rect(Rect2(-2, -2, 4, 4), Color(luz.lightened(0.3), 0.75 * pulsa))
				_no.draw_set_transform(Vector2.ZERO)
			_:
				_no.draw_line(p, p + Vector2(0, 14.0 * q[2]), Color(luz, 0.22 * pulsa), 3.0)
				_no.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(luz.lightened(0.4), 0.8 * pulsa))
