class_name SwordSkills
## Sword Skills: segure a tecla para entrar na postura, solte para o golpe e aguente a pausa depois.
##
## postura: segundos segurando | pausa: segundos parado depois do golpe | cd: recarga
## prof: proficiência com a arma para liberar | quebra: quanto abala a postura do inimigo
## passos: cada golpe, com o tempo "t" em que acontece. Formas:
##   arco (alc, arco, avanco, empurra) | circulo (raio, dist) | tiro (n, leque)
##   zona (raio, dist, espera) | invocar (n) | cura (parte da vida)

const LISTA := {
	"corte_lunar": {
		"nome": "Corte Lunar", "arma": "espada", "prof": 0, "icone": "especial2", "tipo": "fisico",
		"desc": "Um corte largo e rápido", "postura": 0.35, "pausa": 0.4, "cd": 5.0, "mana": 12, "quebra": 24.0,
		"passos": [{"t": 0.0, "forma": "arco", "alc": 78.0, "arco": 1.4, "dano": 2.6, "avanco": 40.0, "empurra": 20.0}],
	},
	"estocada": {
		"nome": "Estocada Cadente", "arma": "espada", "prof": 40, "icone": "pressa", "tipo": "fisico",
		"desc": "Atravessa a distância até o inimigo. Boa para entrar no Switch", "postura": 0.5, "pausa": 0.6, "cd": 7.0, "mana": 18, "quebra": 32.0,
		"passos": [{"t": 0.0, "forma": "arco", "alc": 84.0, "arco": 0.8, "dano": 3.6, "avanco": 170.0, "empurra": 30.0}],
	},
	"quatro_ventos": {
		"nome": "Quatro Ventos", "arma": "espada", "prof": 140, "icone": "vento", "tipo": "fisico",
		"desc": "Quatro cortes em sequência", "postura": 0.6, "pausa": 0.8, "cd": 10.0, "mana": 26, "quebra": 11.0,
		"passos": [
			{"t": 0.0, "forma": "arco", "alc": 76.0, "arco": 1.2, "dano": 1.3, "avanco": 26.0},
			{"t": 0.13, "forma": "arco", "alc": 76.0, "arco": 1.2, "dano": 1.3, "avanco": 14.0},
			{"t": 0.26, "forma": "arco", "alc": 76.0, "arco": 1.2, "dano": 1.3, "avanco": 14.0},
			{"t": 0.42, "forma": "arco", "alc": 88.0, "arco": 1.6, "dano": 1.9, "avanco": 26.0, "empurra": 34.0},
		],
	},
	"petalas": {
		"nome": "Dança das Oito Pétalas", "arma": "espada", "prof": 320, "icone": "furia", "tipo": "fisico",
		"desc": "Oito golpes. A pausa depois é longa: combine com um amigo", "postura": 0.8, "pausa": 1.3, "cd": 16.0, "mana": 40, "quebra": 9.0,
		"passos": [
			{"t": 0.0, "forma": "arco", "alc": 80.0, "arco": 1.2, "dano": 0.9, "avanco": 26.0},
			{"t": 0.1, "forma": "arco", "alc": 80.0, "arco": 1.2, "dano": 0.9, "avanco": 10.0},
			{"t": 0.2, "forma": "arco", "alc": 80.0, "arco": 1.2, "dano": 0.9, "avanco": 10.0},
			{"t": 0.3, "forma": "arco", "alc": 80.0, "arco": 1.2, "dano": 0.9, "avanco": 10.0},
			{"t": 0.4, "forma": "arco", "alc": 80.0, "arco": 1.2, "dano": 0.9, "avanco": 10.0},
			{"t": 0.5, "forma": "arco", "alc": 80.0, "arco": 1.2, "dano": 0.9, "avanco": 10.0},
			{"t": 0.6, "forma": "arco", "alc": 80.0, "arco": 1.2, "dano": 0.9, "avanco": 10.0},
			{"t": 0.82, "forma": "circulo", "raio": 120.0, "dist": 30.0, "dano": 2.6, "empurra": 40.0},
		],
	},
	"punho_estrela": {
		"nome": "Punho Estrela", "arma": "manopla", "prof": 0, "icone": "fisico", "tipo": "fisico",
		"desc": "Avança com um soco carregado", "postura": 0.3, "pausa": 0.35, "cd": 4.5, "mana": 10, "quebra": 26.0,
		"passos": [{"t": 0.0, "forma": "arco", "alc": 62.0, "arco": 1.1, "dano": 2.5, "avanco": 80.0, "empurra": 24.0}],
	},
	"ruptura": {
		"nome": "Palma da Ruptura", "arma": "manopla", "prof": 40, "icone": "defesa", "tipo": "fisico",
		"desc": "Pouco dano, mas destrói a postura do inimigo e abre o Switch", "postura": 0.45, "pausa": 0.5, "cd": 9.0, "mana": 18, "quebra": 75.0,
		"passos": [{"t": 0.0, "forma": "arco", "alc": 62.0, "arco": 1.0, "dano": 1.6, "avanco": 50.0}],
	},
	"rajada": {
		"nome": "Rajada de Punhos", "arma": "manopla", "prof": 140, "icone": "multidao", "tipo": "fisico",
		"desc": "Seis socos seguidos", "postura": 0.5, "pausa": 0.8, "cd": 10.0, "mana": 26, "quebra": 9.0,
		"passos": [
			{"t": 0.0, "forma": "arco", "alc": 60.0, "arco": 1.1, "dano": 0.95, "avanco": 26.0},
			{"t": 0.08, "forma": "arco", "alc": 60.0, "arco": 1.1, "dano": 0.95, "avanco": 8.0},
			{"t": 0.16, "forma": "arco", "alc": 60.0, "arco": 1.1, "dano": 0.95, "avanco": 8.0},
			{"t": 0.24, "forma": "arco", "alc": 60.0, "arco": 1.1, "dano": 0.95, "avanco": 8.0},
			{"t": 0.32, "forma": "arco", "alc": 60.0, "arco": 1.1, "dano": 0.95, "avanco": 8.0},
			{"t": 0.46, "forma": "arco", "alc": 70.0, "arco": 1.4, "dano": 1.7, "avanco": 26.0, "empurra": 40.0},
		],
	},
	"queda_tita": {
		"nome": "Queda do Titã", "arma": "manopla", "prof": 320, "icone": "terra", "tipo": "fisico",
		"desc": "Salta e esmaga tudo em volta", "postura": 0.8, "pausa": 1.2, "cd": 16.0, "mana": 38, "quebra": 60.0,
		"passos": [
			{"t": 0.0, "forma": "arco", "alc": 10.0, "arco": 0.1, "dano": 0.0, "avanco": 130.0},
			{"t": 0.3, "forma": "circulo", "raio": 165.0, "dist": 0.0, "dano": 6.6, "empurra": 60.0},
		],
	},
	"lanca_arcana": {
		"nome": "Lança Arcana", "arma": "cajado", "prof": 0, "icone": "magico", "tipo": "magico",
		"desc": "Um disparo forte e reto", "postura": 0.4, "pausa": 0.35, "cd": 5.0, "mana": 14, "quebra": 24.0,
		"passos": [{"t": 0.0, "forma": "tiro", "n": 1, "leque": 0.0, "dano": 2.9}],
	},
	"leque_prismatico": {
		"nome": "Leque Prismático", "arma": "cajado", "prof": 40, "icone": "nova", "tipo": "magico",
		"desc": "Sete orbes abertos em leque", "postura": 0.5, "pausa": 0.5, "cd": 8.0, "mana": 22, "quebra": 9.0,
		"passos": [{"t": 0.0, "forma": "tiro", "n": 7, "leque": 0.16, "dano": 1.05}],
	},
	"chuva_estrelas": {
		"nome": "Chuva de Estrelas", "arma": "cajado", "prof": 140, "icone": "meteoro", "tipo": "magico",
		"desc": "Cinco impactos em linha na direção da mira", "postura": 0.6, "pausa": 0.8, "cd": 11.0, "mana": 30, "quebra": 14.0,
		"passos": [
			{"t": 0.0, "forma": "zona", "raio": 70.0, "dist": 90.0, "espera": 0.25, "dano": 1.7},
			{"t": 0.1, "forma": "zona", "raio": 70.0, "dist": 160.0, "espera": 0.25, "dano": 1.7},
			{"t": 0.2, "forma": "zona", "raio": 70.0, "dist": 230.0, "espera": 0.25, "dano": 1.7},
			{"t": 0.3, "forma": "zona", "raio": 70.0, "dist": 300.0, "espera": 0.25, "dano": 1.7},
			{"t": 0.4, "forma": "zona", "raio": 85.0, "dist": 370.0, "espera": 0.25, "dano": 2.2},
		],
	},
	"juizo": {
		"nome": "Juízo Celeste", "arma": "cajado", "prof": 320, "icone": "raio", "tipo": "magico",
		"desc": "Uma explosão enorme onde você mira", "postura": 0.9, "pausa": 1.3, "cd": 17.0, "mana": 45, "quebra": 50.0,
		"passos": [{"t": 0.0, "forma": "zona", "raio": 150.0, "dist": 210.0, "espera": 0.5, "dano": 7.2}],
	},
	"selo_voraz": {
		"nome": "Selo Voraz", "arma": "grimorio", "prof": 0, "icone": "sifao", "tipo": "magico",
		"desc": "Marca o chão à frente e prende quem estiver em cima", "postura": 0.4, "pausa": 0.4, "cd": 6.0, "mana": 14, "quebra": 24.0, "prende": 1.0,
		"passos": [{"t": 0.0, "forma": "circulo", "raio": 85.0, "dist": 90.0, "dano": 3.0}],
	},
	"pacto_menor": {
		"nome": "Pacto Menor", "arma": "grimorio", "prof": 40, "icone": "zumbi", "tipo": "magico",
		"desc": "Invoca uma criatura e cura 10% da sua vida", "postura": 0.5, "pausa": 0.4, "cd": 10.0, "mana": 24, "quebra": 0.0,
		"passos": [{"t": 0.0, "forma": "invocar", "n": 1, "dano": 0.0}, {"t": 0.1, "forma": "cura", "dano": 0.0, "parte": 0.1}],
	},
	"coro": {
		"nome": "Coro de Espectros", "arma": "grimorio", "prof": 140, "icone": "eco", "tipo": "magico",
		"desc": "Doze espectros em todas as direções", "postura": 0.6, "pausa": 0.8, "cd": 11.0, "mana": 30, "quebra": 12.0,
		"passos": [{"t": 0.0, "forma": "tiro", "n": 12, "leque": 0.5236, "dano": 2.0}],
	},
	"banquete": {
		"nome": "Banquete Sombrio", "arma": "grimorio", "prof": 320, "icone": "sede", "tipo": "magico",
		"desc": "Fere tudo em volta e cura 25% da vida", "postura": 0.8, "pausa": 1.2, "cd": 17.0, "mana": 42, "quebra": 40.0,
		"passos": [{"t": 0.0, "forma": "circulo", "raio": 175.0, "dist": 0.0, "dano": 7.5}, {"t": 0.15, "forma": "cura", "dano": 0.0, "parte": 0.25}],
	},
}

const PROFICIENCIA_MAX := 1000
## Soltar a tecla logo depois do brilho dá o golpe perfeito
const JANELA_PERFEITA := 0.22
const BONUS_PERFEITO := 1.25


static func da_arma(tipo: String) -> Array:
	return LISTA.keys().filter(func(id): return LISTA[id].arma == tipo)
