extends Node2D
## Provador: cena para ver e controlar os personagens novos. Abra cenas/provador.tscn e aperte F6.

const ESCALA := 4.0
const GOLPES := {KEY_J: "corte", KEY_K: "estocada", KEY_L: "pesado", KEY_H: "atingido", KEY_M: "morrer"}

var heroi: Heroi
var fila: Array[Heroi] = []
var armas: Array = []
var n_arma := 0
var texto: Label

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("46604b"))
	var dados := Heroi.carregar_dados()
	armas = dados["armas"].keys()
	var lista: Array = dados["herois"]
	for i in lista.size():
		var h := Heroi.new()
		h.id = lista[i]["id"]
		h.arma = ""
		h.scale = Vector2.ONE * 3.0
		h.position = Vector2(215 + i * 170, 200)
		add_child(h)
		fila.append(h)
		_rotulo("%d  %s" % [i + 1, lista[i]["nome"]], Vector2(135 + i * 170, 212), 160)
	heroi = Heroi.new()
	heroi.scale = Vector2.ONE * ESCALA
	heroi.position = Vector2(640, 500)
	add_child(heroi)
	n_arma = armas.find(heroi.arma)
	texto = _rotulo("", Vector2(0, 660), 1280)
	_atualizar()

func _rotulo(t: String, pos: Vector2, largura: float) -> Label:
	var l := Label.new()
	l.text = t
	l.position = pos
	l.size.x = largura
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l

func _atualizar() -> void:
	texto.text = "Arma: %s     WASD andar | Shift correr | J corte | K estocada | L pesado | H atingido | M morrer | Q trocar arma | 1 a 6 personagem" % heroi.arma.replace("_", " de ")

func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if not k.pressed or k.echo:
		return
	var tecla := k.physical_keycode
	if tecla == KEY_Q:
		n_arma = (n_arma + 1) % armas.size()
		heroi.equipar(armas[n_arma])
	elif tecla >= KEY_1 and tecla < KEY_1 + fila.size():
		heroi.vestir(fila[tecla - KEY_1].id)
	elif GOLPES.has(tecla):
		heroi.tocar(GOLPES[tecla], true)
	_atualizar()

func _process(delta: float) -> void:
	var v := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).normalized()
	if heroi.animacao == "morrer":
		if v == Vector2.ZERO:
			return
	elif heroi.ocupado():
		return
	heroi.olhar(v)
	var correndo := Input.is_physical_key_pressed(KEY_SHIFT)
	heroi.position += v * delta * (340.0 if correndo else 190.0)
	heroi.position = heroi.position.clamp(Vector2(80, 380), Vector2(1200, 640))
	heroi.tocar("parado" if v == Vector2.ZERO else ("correr" if correndo else "andar"))
