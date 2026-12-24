class_name Classes
## Os três magos e os atributos. "base" são os 15 pontos das fichas em jogo/documentos/personagem.

const LISTA := [
	{
		"nome": "Mago Lutador", "sprite": "personagens/lutador", "cor": Color("ef6a5b"),
		"desc": "Rápido e forte de perto. Magia: onda elemental.",
		"hp": 140, "dano": 14.0, "cd": 0.38, "vel": 220.0, "custo_magia": 30, "fisico": 1.0,
		"base": [5, 2, 4, 4], "arma": "manopla1", "especial": "Punho Vulcânico",
	},
	{
		"nome": "Mago Arcanista", "sprite": "personagens/arcanista", "cor": Color("59c3e8"),
		"desc": "Estrategista de longo alcance. Magia: leque de orbes.",
		"hp": 90, "dano": 16.0, "cd": 0.32, "vel": 215.0, "custo_magia": 20, "fisico": 0.9,
		"base": [3, 2, 7, 3], "arma": "cajado1", "especial": "Tempestade Arcana",
	},
	{
		"nome": "Mago de Invocação", "sprite": "personagens/invocador", "cor": Color("7fd67a"),
		"desc": "Luta ao lado de criaturas. Magia: invoca um demônio (máx. 3).",
		"hp": 100, "dano": 9.0, "cd": 0.5, "vel": 210.0, "custo_magia": 45, "fisico": 1.2,
		"base": [5, 2, 4, 4], "arma": "grimorio1", "especial": "Pacto Sombrio",
	},
]

## Pontos livres da build. A posição na lista é gravada no progresso.
const ATRIBUTOS := [
	{"nome": "Agilidade", "icone": "agilidade", "desc": "+1% de velocidade e de rapidez nos golpes"},
	{"nome": "Dano físico", "icone": "fisico", "desc": "+4% de dano físico"},
	{"nome": "Dano mágico", "icone": "magico", "desc": "+4% de dano em magias e invocações"},
	{"nome": "Defesa", "icone": "defesa", "desc": "-2% de dano recebido"},
	{"nome": "Vigor", "icone": "vigor", "desc": "+6 de vida máxima"},
	{"nome": "Sorte", "icone": "olho", "desc": "+0,6% de crítico e +3% de chance de material"},
]
const PONTOS_POR_NIVEL := 3
const VIDA_POR_NIVEL := 4

## Subclasse: liberada no nível 5, soma um pouco do outro mago à sua build.
const NIVEL_SUBCLASSE := 5
const SUBCLASSES := [
	{"nome": "Sangue de Lutador", "desc": "+10% de dano físico, +15 de vida e aparo 30% mais longo", "fis": 0.10, "hp": 15, "aparo": 1.3},
	{"nome": "Mente de Arcanista", "desc": "+12% de dano mágico e habilidades 10% mais rápidas", "mag": 0.12, "recarga": 0.9},
	{"nome": "Laço de Invocador", "desc": "Cura 3 por inimigo derrotado e +40% de recarga de mana", "sede": 3, "mana": 1.4},
]

const CUSTO_ESPECIAL := 60
const RECARGA_ESPECIAL := 50.0


static func xp_para_subir(nivel: int) -> int:
	return 40 + nivel * 35
