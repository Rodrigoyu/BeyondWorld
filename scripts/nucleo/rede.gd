extends Node
## Autoload "Rede": um jogador cria a sala (host) e os outros entram pelo IP dele.
## Quem é host também joga: o computador dele calcula os monstros para todo mundo.

signal entrou
signal falhou(motivo: String)
signal caiu(motivo: String)

const PORTA := 7777
const MAX_JOGADORES := 4

var em_sala := false


func _ready() -> void:
	multiplayer.connected_to_server.connect(func(): em_sala = true; entrou.emit())
	multiplayer.connection_failed.connect(func(): sair(); falhou.emit("Não encontrei a sala. Confira o IP e a porta %d (UDP)." % PORTA))
	multiplayer.server_disconnected.connect(func(): sair(); caiu.emit("A conexão com o host caiu. Se o jogo foi minimizado no celular, entre de novo."))


func criar_sala() -> bool:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORTA, MAX_JOGADORES - 1) != OK:
		falhou.emit("Não consegui abrir a porta %d. Já tem uma sala aberta neste PC?" % PORTA)
		return false
	multiplayer.multiplayer_peer = peer
	em_sala = true
	return true


func entrar(ip: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip.strip_edges(), PORTA) != OK:
		falhou.emit("Esse IP não parece válido.")
		return
	multiplayer.multiplayer_peer = peer


func jogar_sozinho() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	em_sala = true


func sair() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	em_sala = false


func online() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer


## Endereços deste PC que um amigo pode usar (rede local, Radmin, Tailscale...)
func meus_ips() -> Array:
	return ips_uteis(Array(IP.get_local_addresses()))


## Só IPv4 de verdade, sem repetir, com os da rede de casa na frente.
func ips_uteis(todos: Array) -> Array:
	var bons := []
	for ip: String in todos:
		if ip.count(".") != 3 or not ip.is_valid_ip_address() or ip in bons:
			continue
		if ip.begins_with("127.") or ip.begins_with("169.254.") or ip.begins_with("0."):
			continue
		bons.append(ip)
	var casa := bons.filter(func(ip): return ip.begins_with("192.168."))
	return casa + bons.filter(func(ip): return not ip.begins_with("192.168."))
