class_name Heroi
extends Node2D
## Desenha um personagem do jogador com a arma separada do corpo.
## As imagens são criadas por jogo/ferramentas/personagens/criar.js

signal acabou(animacao: String)

const PASTA := "res://assets/herois/"
const UNICAS := ["corte", "estocada", "pesado", "atingido", "morrer"]
const VELOCIDADE := {"corte": 1.8, "estocada": 1.8, "pesado": 1.4, "atingido": 1.5}

static var dados: Dictionary = {}

var id := "andarilho"
var arma := "espada_ferro"
var animacao := "parado"
var direcao := "baixo"
var esquerda := false
var tempo := 0.0
var ritmo := 0.0 ## velocidade da animação; 0 usa a padrão
var pose := -1 ## quadro fixo; -1 deixa a animação correr
var brilho := Color(0, 0, 0, 0) ## luz da arma (Skill Chain, parry)
var pes := true ## desenhar a sombra
var _tras: Texture2D
var _frente: Texture2D
var _arma: Texture2D

static func carregar_dados() -> Dictionary:
	if dados.is_empty():
		dados = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "herois.json"))
	return dados

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	carregar_dados()
	vestir(id)
	equipar(arma)

func vestir(novo: String) -> void:
	id = novo
	_tras = load(PASTA + id + "_tras.png")
	_frente = load(PASTA + id + "_frente.png")
	queue_redraw()

func equipar(nova: String) -> void:
	arma = nova
	_arma = load("res://assets/armas/" + nova + ".png") if nova != "" else null
	queue_redraw()

func tocar(nova: String, recomecar := false, novo_ritmo := 0.0) -> void:
	ritmo = novo_ritmo
	if nova != animacao or recomecar:
		animacao = nova
		tempo = 0.0
		queue_redraw()

func ocupado() -> bool:
	return animacao in UNICAS

func olhar(v: Vector2) -> void:
	if v == Vector2.ZERO:
		return
	if absf(v.x) >= absf(v.y):
		direcao = "lado"
		esquerda = v.x < 0.0
	else:
		direcao = "baixo" if v.y > 0.0 else "cima"
		esquerda = false

func _process(delta: float) -> void:
	tempo += delta * (ritmo if ritmo > 0.0 else float(VELOCIDADE.get(animacao, 1.0)))
	if ocupado() and animacao != "morrer" and tempo * 10.0 >= _quadros():
		var fim := animacao
		tocar("parado")
		acabou.emit(fim)
	queue_redraw()

func _quadros() -> int:
	return int(dados["linhas"][animacao + "_" + direcao]["quadros"])

func _draw() -> void:
	var chave := animacao + "_" + direcao
	var n := _quadros()
	var q := int(tempo * 10.0)
	q = mini(q, n - 1) if ocupado() else q % n
	if pose >= 0:
		q = mini(pose, n - 1)
	var origem := Rect2(q * 64, int(dados["linhas"][chave]["linha"]) * 64, 64, 64)
	if pes:
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
	# os pés ficam na posição (0, 0) do nó
	var virar := Transform2D(0.0, Vector2(-1.0 if esquerda else 1.0, 1.0), 0.0, Vector2.ZERO)
	var com_arma: bool = _arma != null and animacao != "morrer"
	if com_arma and arma.begins_with("adaga"): # a segunda adaga vai na outra mão, atrás do corpo
		_desenhar_arma(virar, chave, q, Vector2(9, -3) if direcao == "lado" else Vector2(14 if direcao == "baixo" else -14, 0))
	draw_set_transform_matrix(virar)
	draw_texture_rect_region(_tras, Rect2(-32, -48, 64, 64), origem)
	if com_arma:
		_desenhar_arma(virar, chave, q, Vector2.ZERO)
	draw_set_transform_matrix(virar)
	draw_texture_rect_region(_frente, Rect2(-32, -48, 64, 64), origem)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _desenhar_arma(virar: Transform2D, chave: String, q: int, desvio: Vector2) -> void:
	var mao: Array = dados["maos"][chave][q]
	var cabo: Array = dados["armas"][arma]["cabo"]
	var ang := float(mao[2]) - (90.0 if arma.begins_with("arco") else 0.0)
	draw_set_transform_matrix(virar * Transform2D(deg_to_rad(ang), Vector2(float(mao[0]) - 31.5, float(mao[1]) - 47.5) + desvio))
	var canto := -Vector2(float(cabo[0]), float(cabo[1]))
	if brilho.a > 0.0:
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_texture(_arma, canto + d, brilho)
	draw_texture(_arma, canto, Color(1, 1, 1).lerp(Color(brilho.r, brilho.g, brilho.b) * 1.6, brilho.a * 0.5))
