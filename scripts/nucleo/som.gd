extends Node
## Autoload "Som": efeitos, música e ambiente.
##
## Tudo é gerado aqui em código, mas um arquivo com o mesmo nome toma o lugar:
##   assets/audio/efeitos/golpe.wav, assets/audio/musica/floresta.ogg, assets/audio/ambiente/vento.ogg
## Aceita .ogg, .mp3 e .wav. Os nomes são os das listas SONS, TRILHAS e AMBIENTES.

const TAXA := 22050
const TAXA_FUNDO := 11025 ## música e ambiente: mais leve de gerar no celular
## opção salva em Progresso.dados: [canal de áudio, nome na tela]
const CANAIS := {"vol_geral": ["Master", "Volume geral"], "vol_efeitos": ["SFX", "Efeitos"], "vol_musica": ["Musica", "Música"], "vol_ambiente": ["Ambiente", "Ambiente"]}
## Cada camada: [tipo, freq inicial, freq final, duração, volume, atraso]
const SONS := {
	"golpe": [["ruido", 1800, 900, 0.09, 0.25, 0.0]],
	"acerto": [["ruido", 900, 500, 0.08, 0.4, 0.0], ["quadrada", 190, 70, 0.08, 0.14, 0.0]],
	"magia": [["seno", 330, 880, 0.18, 0.3, 0.0]],
	"explosao": [["ruido", 500, 200, 0.4, 0.7, 0.0], ["seno", 120, 35, 0.35, 0.5, 0.0]],
	"raio": [["ruido", 4000, 2000, 0.25, 0.4, 0.0], ["serra", 900, 80, 0.2, 0.15, 0.0]],
	"dash": [["ruido", 2600, 1200, 0.14, 0.22, 0.0]],
	"passo": [["ruido", 700, 260, 0.06, 0.2, 0.0]],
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
## Sons que se repetem muito mudam um pouco a cada vez: [quanto varia o tom, quantos dB varia o volume]
const VARIA := {"golpe": [0.12, 2.0], "acerto": [0.14, 2.5], "dash": [0.1, 2.0], "passo": [0.18, 3.0], "moeda": [0.05, 1.0], "ferido": [0.08, 1.5], "morte": [0.12, 2.0], "explosao": [0.1, 1.5], "magia": [0.08, 1.5], "aparo": [0.04, 0.5]}

## Músicas. acordes: um por compasso (notas MIDI). melodia: 8 colcheias por compasso, 0 = silêncio.
## Depois da melodia, a música repete os acordes dedilhados e volta ao começo.
const TRILHAS := {
	"acampamento": {"bpm": 78, "voz": "corda", "acordes": [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]],
		"melodia": [76, 0, 72, 0, 69, 0, 72, 74, 72, 0, 69, 0, 65, 0, 0, 0, 67, 0, 72, 0, 76, 0, 74, 72, 74, 0, 71, 0, 67, 0, 0, 0]},
	"floresta": {"bpm": 72, "voz": "sino", "acordes": [[50, 57, 65], [46, 53, 62], [53, 60, 69], [48, 55, 64]],
		"melodia": [74, 0, 0, 77, 0, 0, 81, 0, 79, 0, 77, 0, 74, 0, 0, 0, 72, 0, 0, 77, 0, 0, 76, 0, 72, 0, 0, 0, 0, 0, 0, 0]},
	"mata": {"bpm": 92, "voz": "corda", "bumbo": 0.22, "acordes": [[52, 59, 67], [52, 60, 67], [50, 57, 66], [47, 54, 62]],
		"melodia": [71, 0, 74, 71, 0, 67, 0, 64, 72, 0, 71, 0, 67, 0, 0, 0, 69, 0, 74, 69, 0, 66, 0, 62, 66, 0, 62, 0, 59, 0, 0, 0]},
	"ruinas": {"bpm": 60, "voz": "sino", "acordes": [[49, 56, 64], [45, 52, 61], [54, 61, 69], [44, 51, 60]],
		"melodia": [80, 0, 0, 0, 76, 0, 0, 0, 0, 0, 73, 0, 0, 0, 0, 0, 81, 0, 0, 0, 78, 0, 0, 76, 75, 0, 0, 0, 0, 0, 0, 0]},
	"morte": {"bpm": 56, "voz": "sopro", "acordes": [[48, 55, 63], [44, 51, 60], [41, 48, 56], [43, 50, 58]],
		"melodia": [72, 0, 0, 0, 75, 0, 74, 0, 72, 0, 0, 0, 0, 0, 0, 0, 68, 0, 0, 0, 72, 0, 70, 0, 67, 0, 0, 0, 0, 0, 0, 0]},
	"guardiao": {"bpm": 128, "voz": "metal", "bumbo": 0.5, "prato": 0.1, "acordes": [[40, 47, 52], [40, 47, 55], [43, 50, 55], [38, 45, 54]],
		"melodia": [64, 0, 64, 67, 0, 64, 71, 0, 70, 0, 67, 0, 64, 0, 0, 0, 67, 0, 67, 71, 0, 67, 74, 0, 72, 0, 69, 0, 66, 0, 62, 0]},
	"kaelen": {"bpm": 120, "voz": "sino", "bumbo": 0.42, "prato": 0.12, "acordes": [[49, 56, 61], [47, 54, 61], [45, 52, 61], [44, 51, 60]],
		"melodia": [73, 76, 80, 76, 73, 76, 80, 85, 83, 0, 80, 0, 78, 0, 75, 0, 73, 76, 81, 76, 73, 76, 81, 85, 84, 0, 80, 0, 75, 0, 72, 0]},
	"mordekaiser": {"bpm": 104, "voz": "metal", "bumbo": 0.55, "prato": 0.08, "acordes": [[36, 43, 48], [37, 44, 49], [36, 43, 51], [34, 41, 46]],
		"melodia": [60, 0, 0, 60, 63, 0, 60, 0, 61, 0, 0, 61, 65, 0, 61, 0, 63, 0, 0, 67, 66, 0, 63, 0, 58, 0, 62, 0, 65, 0, 0, 0]},
}
const AMBIENTES := ["vento", "fogo", "agua", "eco", "grilos"]
## O Godot lê uma amostra depois de loop_end ao repetir (godotengine/godot#124849). No Android isso fecha o jogo.
## Por isso o som que repete leva no fim uma sobra igual ao começo.
const SOBRA := 16
const TROCA := 1.8 ## segundos para uma música virar outra
const VOL_MUSICA := -9.0
const VOL_AMBIENTE := -10.0

var _prontos := {}
var _ultimo := {}
var _tocadores: Array[AudioStreamPlayer] = []
var _vez := 0
var _sorte := RandomNumberGenerator.new() ## separado, para não mexer no sorteio do jogo

var _fundos := {} ## música e ambiente já prontos
var _fazendo := {} ## nome -> tarefa que está gerando o som em outro núcleo
var _mus: Array[AudioStreamPlayer] = []
var _nomes := ["", ""]
var _forca := [0.0, 0.0]
var _ativo := 0
var _quer := ""
var _amb := {}
var _alvo := {}
var _parado := false ## o app foi minimizado
var _saindo := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in CANAIS:
		if AudioServer.get_bus_index(CANAIS[k][0]) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, CANAIS[k][0])
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	aplicar_volumes()
	for i in 12:
		_tocadores.append(_novo("SFX", -8.0))
	for i in 2:
		_mus.append(_novo("Musica", -80.0))
	for a in AMBIENTES:
		_amb[a] = _novo("Ambiente", -80.0)
		_alvo[a] = 0.0
	for nome in SONS:
		var arq := _arquivo("efeitos", nome, false)
		_prontos[nome] = arq if arq else _gerar(SONS[nome])


func _novo(canal: String, db: float) -> AudioStreamPlayer:
	var t := AudioStreamPlayer.new()
	t.bus = canal
	t.volume_db = db
	add_child(t)
	return t


func _exit_tree() -> void:
	_saindo = true
	for t in _fazendo.values():
		WorkerThreadPool.wait_for_task_completion(t)
	_fazendo.clear()
	for t: AudioStreamPlayer in _tocadores + _mus + _amb.values():
		t.stop()


## No celular, o jogo minimizado fica em silêncio e volta de onde parou.
func _notification(o: int) -> void:
	if o == NOTIFICATION_APPLICATION_PAUSED:
		_pausar(true)
	elif o == NOTIFICATION_APPLICATION_RESUMED:
		_pausar(false)


func _pausar(sim: bool) -> void:
	_parado = sim
	for t: AudioStreamPlayer in _mus:
		t.stream_paused = sim
	if sim:
		for t in _tocadores:
			t.stop()
		for t: AudioStreamPlayer in _amb.values():
			t.stream_paused = true


# ------------------------------------------------------------ volumes

func aplicar_volumes() -> void:
	for k in CANAIS:
		var i := AudioServer.get_bus_index(CANAIS[k][0])
		var v := clampf(float(Progresso.dados.get(k, 100)) / 100.0, 0.0, 1.0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001))) # ao quadrado, o meio da barra soa como metade
		AudioServer.set_bus_mute(i, v <= 0.0 or (k == "vol_geral" and not Progresso.dados.som))


# ------------------------------------------------------------ efeitos

func tocar(nome: String) -> void:
	if not Progresso.dados.som or _parado:
		return
	# muitos acertos no mesmo instante viram um som só
	var agora := Time.get_ticks_msec()
	if agora - _ultimo.get(nome, -100) < 50:
		return
	_ultimo[nome] = agora
	_vez = (_vez + 1) % _tocadores.size()
	var t := _tocadores[_vez]
	var q: Array = VARIA.get(nome, [0.0, 0.0])
	t.stream = _prontos[nome]
	t.pitch_scale = 1.0 + _sorte.randf_range(-q[0], q[0])
	t.volume_db = -8.0 - _sorte.randf_range(0.0, q[1])
	t.play()


# ------------------------------------------------------------ música e ambiente

## Troca a música aos poucos. "" = silêncio.
func musica(nome: String) -> void:
	if nome != _quer:
		_quer = nome
		_trocar()


func musica_atual() -> String:
	return _quer


## Quanto de cada som de fundo se ouve aqui, de 0 a 1. O que não vier some aos poucos.
func ambiente(q: Dictionary) -> void:
	for a in AMBIENTES:
		_alvo[a] = clampf(float(q.get(a, 0.0)), 0.0, 1.0)
		if _alvo[a] > 0.0:
			_preparar("ambiente", a)


func _trocar() -> void:
	if _quer == "" or not _preparar("musica", _quer) or _nomes[_ativo] == _quer:
		return
	_ativo = 1 - _ativo
	if _nomes[_ativo] != _quer or not _mus[_ativo].playing: # senão ela ainda estava sumindo: só volta a subir
		_nomes[_ativo] = _quer
		_forca[_ativo] = 0.0
		_mus[_ativo].stream = _fundos[_quer]
		_mus[_ativo].play()
		_mus[_ativo].stream_paused = _parado


func _process(delta: float) -> void:
	if _parado:
		return
	delta /= maxf(Engine.time_scale, 0.01)
	for i in 2:
		var sobe: bool = i == _ativo and _nomes[i] == _quer and _quer != ""
		if i == _ativo and _quer != "" and _nomes[i] != "" and not _fundos.has(_quer):
			sobe = true # a próxima ainda está sendo feita: esta continua até lá
		_forca[i] = move_toward(_forca[i], 1.0 if sobe else 0.0, delta / TROCA)
		_mus[i].volume_db = VOL_MUSICA + linear_to_db(maxf(sin(_forca[i] * PI / 2.0), 0.0001))
		if _forca[i] <= 0.0 and not sobe and _mus[i].playing:
			_mus[i].stop()
			_nomes[i] = ""
	for a in AMBIENTES:
		var t: AudioStreamPlayer = _amb[a]
		if not _fundos.has(a):
			continue
		if t.stream == null:
			t.stream = _fundos[a]
			t.set_meta("v", 0.0)
			t.play()
		var v := move_toward(float(t.get_meta("v")), _alvo[a], delta * 0.5)
		t.set_meta("v", v)
		t.volume_db = VOL_AMBIENTE + linear_to_db(maxf(v, 0.0001))
		t.stream_paused = v <= 0.001 # longe dali, não gasta processador


func _arquivo(pasta: String, nome: String, repete: bool) -> AudioStream:
	for ext in ["ogg", "mp3", "wav"]:
		var c := "res://assets/audio/%s/%s.%s" % [pasta, nome, ext]
		if ResourceLoader.exists(c):
			var s: AudioStream = load(c)
			if repete and s is AudioStreamWAV:
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
				s.loop_end = maxi(1, int(s.get_length() * s.mix_rate) - 2) # veja SOBRA
			elif repete:
				s.set("loop", true)
			return s
	return null


## Devolve se o som já pode tocar. Senão, começa a gerar sem travar o jogo.
func _preparar(pasta: String, nome: String) -> bool:
	if _fundos.has(nome):
		return true
	if _fazendo.has(nome) or _saindo:
		return false
	var arq := _arquivo(pasta, nome, true)
	if arq:
		_fundos[nome] = arq
		return true
	_fazendo[nome] = WorkerThreadPool.add_task(_fabricar.bind(pasta, nome))
	return false


func _fabricar(pasta: String, nome: String) -> void:
	var w := _wav(compor(TRILHAS[nome]) if pasta == "musica" else criar_ambiente(nome), TAXA_FUNDO, true)
	_chegou.call_deferred(nome, w)


func _chegou(nome: String, w: AudioStreamWAV) -> void:
	if _saindo:
		return
	WorkerThreadPool.wait_for_task_completion(_fazendo[nome])
	_fazendo.erase(nome)
	_fundos[nome] = w
	_trocar()


# ------------------------------------------------------------ geração

const VOLTA := 1024 ## amostras em uma volta da onda


## Uma volta de cada timbre, somando harmônicos.
func _onda(harmonicos: Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(VOLTA)
	var soma := 0.0
	for h in harmonicos:
		soma += h
	for i in VOLTA:
		var v := 0.0
		for h in harmonicos.size():
			v += sin(TAU * i * (h + 1) / VOLTA) * harmonicos[h]
		o[i] = v / soma
	return o


## Soma uma nota. O que passa do fim continua no começo, e assim a repetição não tem emenda.
func _nota(b: PackedFloat32Array, ini: int, dura: float, midi: float, vol: float, onda: PackedFloat32Array, ataque: float, cai: float) -> void:
	if _saindo:
		return
	var n := int(dura * TAXA_FUNDO)
	var passo := 440.0 * pow(2.0, (midi - 69.0) / 12.0) * VOLTA / TAXA_FUNDO
	var sobe := maxi(1, int(ataque * TAXA_FUNDO))
	var solta := mini(n / 2, int(0.25 * TAXA_FUNDO))
	var queda := pow(0.001, 1.0 / (cai * TAXA_FUNDO)) if cai > 0.0 else 1.0
	var total := b.size()
	var k := ini % total
	var fase := 0.0
	var env := vol
	for i in n:
		var v := onda[int(fase)] * env
		if i < sobe:
			v *= float(i) / sobe
		if i > n - solta:
			v *= float(n - i) / solta
		b[k] += v
		env *= queda
		fase += passo
		if fase >= VOLTA:
			fase -= VOLTA
		k += 1
		if k >= total:
			k = 0


func compor(m: Dictionary) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var colcheia := int(30.0 / float(m.bpm) * TAXA_FUNDO)
	var acordes: Array = m.acordes
	var b := PackedFloat32Array()
	b.resize(colcheia * 8 * acordes.size() * 2)
	var seg := float(colcheia) / TAXA_FUNDO
	var manto := _onda([1.0, 0.35, 0.12])
	var grave := _onda([1.0, 0.5, 0.25, 0.1])
	var voz: PackedFloat32Array
	var ataque := 0.01
	var cai := 1.6
	var luta := m.has("prato")
	match m.voz:
		"sino": voz = _onda([1.0, 0.0, 0.3, 0.0, 0.12]); cai = 2.2
		"sopro": voz = _onda([1.0, 0.12, 0.2]); ataque = 0.12; cai = 5.0
		"metal": voz = _onda([1.0, 0.6, 0.5, 0.35, 0.25, 0.15]); ataque = 0.03; cai = 2.4
		_: voz = _onda([1.0, 0.45, 0.25, 0.1]); cai = 1.3
	for parte in 2:
		for c in acordes.size():
			var ini: int = (parte * acordes.size() + c) * colcheia * 8
			var a: Array = acordes[c]
			for n in a:
				_nota(b, ini, seg * 8.6, n, 0.075, manto, 0.5, 0.0)
			if luta: # baixo pulsando
				for i in 8:
					_nota(b, ini + i * colcheia, seg * 0.9, a[0] if i % 4 != 3 else a[1], 0.17, grave, 0.005, 0.5)
			else:
				_nota(b, ini, seg * 7.0, a[0] - 12 if a[0] > 47 else a[0], 0.13, grave, 0.05, 6.0)
			for i in 8:
				var n: int = m.melodia[c * 8 + i]
				if parte == 1: # dedilhado
					n = a[[0, 1, 2, 1, 2, 1, 0, 1][i]] + 12
					if not luta and i % 2 == 1 and c % 2 == 1:
						n = 0
				if n > 0:
					_nota(b, ini + i * colcheia, minf(cai, 2.0), n, 0.15 if parte == 0 else 0.09, voz, ataque, cai)
				if m.has("bumbo") and i % (2 if luta else 4) == 0:
					_batida(b, ini + i * colcheia, m.bumbo)
				if luta and i % 2 == 1:
					_chiado(b, ini + i * colcheia, m.prato, r)
	return b


func _batida(b: PackedFloat32Array, ini: int, vol: float) -> void:
	var fase := 0.0
	var n := int(0.16 * TAXA_FUNDO)
	for i in n:
		var t := float(i) / n
		fase += lerpf(130.0, 42.0, sqrt(t)) / TAXA_FUNDO
		b[(ini + i) % b.size()] += sin(fase * TAU) * vol * (1.0 - t) * (1.0 - t)


func _chiado(b: PackedFloat32Array, ini: int, vol: float, r: RandomNumberGenerator) -> void:
	var n := int(0.05 * TAXA_FUNDO)
	var antes := 0.0
	for i in n:
		var v := r.randf_range(-1.0, 1.0)
		b[(ini + i) % b.size()] += (v - antes) * vol * (1.0 - float(i) / n)
		antes = v


func criar_ambiente(nome: String) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = nome.hash()
	var n := 9 * TAXA_FUNDO
	var emenda := TAXA_FUNDO ## o último segundo se mistura com o começo
	var b := PackedFloat32Array()
	b.resize(n + emenda)
	var l1 := 0.0
	var l2 := 0.0
	if nome in ["vento", "fogo", "agua"]:
		for i in b.size():
			var onda := sin(TAU * i * 2.0 / n) * 0.5 + sin(TAU * i * 5.0 / n + 1.0) * 0.3
			var x := r.randf_range(-1.0, 1.0)
			match nome:
				"vento":
					l1 += (x - l1) * (0.1 + 0.05 * onda)
					l2 += (l1 - l2) * 0.12
					b[i] = l2 * (1.0 + 0.7 * onda)
				"fogo":
					l1 += (x - l1) * 0.05
					b[i] = l1 * 0.5
				"agua":
					l1 += (x - l1) * 0.45
					l2 += (x - l2) * 0.12
					b[i] = (l1 - l2) * (0.42 + 0.1 * onda)
			if i % 4096 == 0 and _saindo:
				return b
		for i in emenda:
			var t := float(i) / emenda
			b[i] = b[i] * sqrt(t) + b[n + i] * sqrt(1.0 - t)
	b.resize(n)
	match nome:
		"fogo": # estalos
			for k in 55:
				var ini := r.randi() % n
				var vol := r.randf_range(0.1, 0.55)
				for i in r.randi_range(20, 130):
					b[(ini + i) % n] += r.randf_range(-1.0, 1.0) * vol * exp(-i / 22.0)
		"agua": # bolhas
			for k in 26:
				_pingo(b, r.randi() % n, r.randf_range(380.0, 900.0), r.randf_range(0.03, 0.09), 1.7)
		"eco": # um fundo grave e gotas que ecoam
			for i in n:
				b[i] = (sin(TAU * i * 495.0 / n) * 0.16 + sin(TAU * i * 742.0 / n) * 0.1) * (0.7 + 0.3 * sin(TAU * i * 2.0 / n))
			for k in 5:
				var ini := r.randi() % n
				var f := r.randf_range(700.0, 1500.0)
				for e in 5:
					_pingo(b, ini + e * int(0.33 * TAXA_FUNDO), f, 0.2 * pow(0.5, e), 1.25)
		"grilos":
			for k in 16:
				var ini := int((k + r.randf() * 0.6) / 16.0 * n)
				var f := r.randf_range(3300.0, 3900.0)
				var vol := r.randf_range(0.03, 0.1)
				for p in 5:
					for i in 330:
						b[(ini + p * 560 + i) % n] += sin(TAU * f * i / TAXA_FUNDO) * sin(PI * i / 330.0) * vol
	return b


func _pingo(b: PackedFloat32Array, ini: int, f: float, vol: float, sobe: float) -> void:
	var fase := 0.0
	var m := int(0.09 * TAXA_FUNDO)
	for i in m:
		var t := float(i) / m
		fase += f * lerpf(1.0, sobe, t) / TAXA_FUNDO
		b[(ini + i) % b.size()] += sin(fase * TAU) * vol * (1.0 - t) * minf(1.0, t * 12.0)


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
					suave += (_sorte.randf_range(-1.0, 1.0) - suave) * clampf(TAU * f / TAXA, 0.0, 1.0)
					v = suave
			amostras[inicio + i] += v * c[4] * pow(1.0 - t, 1.6)
	return _wav(amostras, TAXA, false)


func _wav(amostras: PackedFloat32Array, taxa: int, repete: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	var n := amostras.size()
	var total := n + (SOBRA if repete else 0)
	bytes.resize(total * 2)
	for i in total:
		bytes.encode_s16(i * 2, int(clampf(amostras[i % n], -1.0, 1.0) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.data = bytes
	if repete:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav
