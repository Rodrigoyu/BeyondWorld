extends Node
## Autoload "Som": efeitos gerados na hora, sem arquivos de áudio.

const TAXA := 22050
## Cada camada: [tipo, freq inicial, freq final, duração, volume, atraso]
const SONS := {
	"golpe": [["ruido", 1800, 900, 0.09, 0.25, 0.0]],
	"acerto": [["ruido", 900, 500, 0.08, 0.4, 0.0], ["quadrada", 190, 70, 0.08, 0.14, 0.0]],
	"magia": [["seno", 330, 880, 0.18, 0.3, 0.0]],
	"explosao": [["ruido", 500, 200, 0.4, 0.7, 0.0], ["seno", 120, 35, 0.35, 0.5, 0.0]],
	"raio": [["ruido", 4000, 2000, 0.25, 0.4, 0.0], ["serra", 900, 80, 0.2, 0.15, 0.0]],
	"dash": [["ruido", 2600, 1200, 0.14, 0.22, 0.0]],
	"ferido": [["serra", 220, 70, 0.2, 0.25, 0.0], ["ruido", 600, 300, 0.1, 0.4, 0.0]],
	"morte": [["quadrada", 260, 50, 0.22, 0.13, 0.0]],
	"moeda": [["quadrada", 988, 988, 0.1, 0.1, 0.0], ["quadrada", 1319, 1319, 0.12, 0.1, 0.06]],
	"clique": [["seno", 520, 640, 0.05, 0.2, 0.0]],
	"cura": [["seno", 523, 523, 0.13, 0.22, 0.0], ["seno", 659, 659, 0.13, 0.22, 0.07], ["seno", 784, 784, 0.16, 0.22, 0.14]],
	"nivel": [["seno", 523, 523, 0.16, 0.28, 0.0], ["seno", 659, 659, 0.16, 0.28, 0.09], ["seno", 784, 784, 0.16, 0.28, 0.18], ["seno", 1047, 1047, 0.25, 0.28, 0.27]],
	"chefe": [["serra", 80, 45, 1.0, 0.35, 0.0], ["ruido", 260, 120, 0.9, 0.8, 0.0]],
	"derrota": [["seno", 392, 392, 0.32, 0.28, 0.0], ["seno", 330, 330, 0.32, 0.28, 0.18], ["seno", 262, 262, 0.32, 0.28, 0.36], ["seno", 196, 196, 0.45, 0.28, 0.54]],
	"postura": [["seno", 440, 1320, 0.16, 0.2, 0.0]],
	"aparo": [["quadrada", 2100, 1500, 0.12, 0.2, 0.0], ["seno", 3100, 2600, 0.3, 0.25, 0.0], ["ruido", 5000, 3000, 0.06, 0.3, 0.0]],
	"switch": [["seno", 660, 660, 0.12, 0.3, 0.0], ["seno", 990, 990, 0.12, 0.3, 0.07], ["seno", 1320, 1320, 0.3, 0.32, 0.14]],
	"forja": [["seno", 2400, 2300, 0.35, 0.25, 0.0], ["ruido", 3000, 1500, 0.06, 0.4, 0.0], ["seno", 2700, 2600, 0.4, 0.25, 0.28]],
}

var _prontos := {}
var _ultimo := {}
var _tocadores: Array[AudioStreamPlayer] = []
var _vez := 0


func _ready() -> void:
	for i in 12:
		var t := AudioStreamPlayer.new()
		t.volume_db = -8.0
		add_child(t)
		_tocadores.append(t)
	for nome in SONS:
		_prontos[nome] = _gerar(SONS[nome])


func tocar(nome: String) -> void:
	if not Progresso.dados.som:
		return
	# muitos acertos no mesmo instante viram um som só
	var agora := Time.get_ticks_msec()
	if agora - _ultimo.get(nome, -100) < 50:
		return
	_ultimo[nome] = agora
	_vez = (_vez + 1) % _tocadores.size()
	_tocadores[_vez].stream = _prontos[nome]
	_tocadores[_vez].play()


func _gerar(camadas: Array) -> AudioStreamWAV:
	var fim := 0.0
	for c in camadas:
		fim = maxf(fim, c[3] + c[5])
	var amostras := PackedFloat32Array()
	amostras.resize(int(fim * TAXA) + 1)
	for c in camadas:
		var inicio := int(c[5] * TAXA)
		var total := int(c[3] * TAXA)
		var fase := 0.0
		var suave := 0.0
		for i in total:
			var t := float(i) / total
			var f: float = c[1] * pow(float(c[2]) / c[1], t)
			var v := 0.0
			fase = fmod(fase + f / TAXA, 1.0)
			match c[0]:
				"seno": v = sin(fase * TAU)
				"quadrada": v = 1.0 if fase < 0.5 else -1.0
				"serra": v = fase * 2.0 - 1.0
				"ruido":
					suave += (randf_range(-1.0, 1.0) - suave) * clampf(TAU * f / TAXA, 0.0, 1.0)
					v = suave
			amostras[inicio + i] += v * c[4] * pow(1.0 - t, 1.6)
	var bytes := PackedByteArray()
	bytes.resize(amostras.size() * 2)
	for i in amostras.size():
		bytes.encode_s16(i * 2, int(clampf(amostras[i], -1.0, 1.0) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = TAXA
	wav.data = bytes
	return wav
