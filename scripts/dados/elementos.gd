class_name Elementos
## Elementos e o bônus de cada um em cada mago (fichas em jogo/documentos/personagem).

const LISTA := [
	{"nome": "Fogo", "icone": "fogo", "cor": Color("ff7a3d"), "desc": "Queima o inimigo"},
	{"nome": "Água", "icone": "agua", "cor": Color("4db4ff"), "desc": "Deixa o inimigo lento por 2s"},
	{"nome": "Terra", "icone": "terra", "cor": Color("c9a05a"), "desc": "Atordoa o inimigo por um instante"},
	{"nome": "Ar", "icone": "ar", "cor": Color("c8f4e8"), "desc": "Empurra o inimigo para longe"},
]

## dano: dano mágico | area: raio extra | recarga | aura: queima quem chega perto
## cura_golpe / cura_morte | vel, ataque: velocidade | defesa: dano recebido
## prende: segundos sem andar | lento: segundos extras de lentidão
const BONUS := [
	[
		{"desc": "+35% de dano mágico", "dano": 1.35},
		{"desc": "golpes físicos curam 2 de vida", "cura_golpe": 2},
		{"desc": "recebe 20% menos dano e prende o inimigo", "defesa": 0.8, "prende": 0.8},
		{"desc": "mais velocidade e golpes mais rápidos", "vel": 1.12, "ataque": 0.8},
	],
	[
		{"desc": "aura de chamas fere quem se aproxima", "aura": 95.0},
		{"desc": "a magia espalha dano em área", "area": 80.0},
		{"desc": "+20% de dano e impacto em área", "dano": 1.2, "area": 65.0},
		{"desc": "habilidades recarregam 25% mais rápido", "recarga": 0.75},
	],
	[
		{"desc": "as criaturas causam dano em área", "area": 80.0},
		{"desc": "impede o inimigo de andar", "prende": 1.2},
		{"desc": "ganha 5 de vida por inimigo derrotado", "cura_morte": 5},
		{"desc": "deixa o inimigo lento", "lento": 2.5},
	],
]
