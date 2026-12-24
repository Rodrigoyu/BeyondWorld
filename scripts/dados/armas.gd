class_name Armas
## Armas, materiais e receitas da forja.

## Golpe comum de cada tipo de arma
const TIPOS := {
	"espada": {"nome": "Espada", "alcance": 56.0, "arco": 1.2, "dano": 1.0, "cd": 1.0},
	"manopla": {"nome": "Manopla", "alcance": 42.0, "arco": 1.1, "dano": 0.85, "cd": 0.82},
	"cajado": {"nome": "Cajado", "alcance": 50.0, "arco": 1.0, "dano": 0.9, "cd": 1.1},
	"grimorio": {"nome": "Grimório", "alcance": 46.0, "arco": 1.2, "dano": 0.95, "cd": 1.05},
}

const MATERIAIS := {
	"asa": "Asa de morcego", "presa": "Presa goblin", "osso": "Osso antigo", "gel": "Gel viscoso",
	"ferro": "Ferro orc", "casca": "Casca ancestral", "essencia": "Essência sombria", "cristal": "Cristal úmido",
	"nucleo": "Núcleo de chefe", "alma": "Alma de guardião",
}

## bonus aceita: crit, vel, recarga, fis, mag, defesa, sede, quebra
const LISTA := {
	"espada1": {"nome": "Espada de Arkaroti", "tipo": "espada", "dano": 1.0, "melhora": "osso", "ouro": 60, "custo": {}, "bonus": {}, "desc": "Simples e confiável"},
	"espada2": {"nome": "Lâmina de Osso", "tipo": "espada", "dano": 1.25, "melhora": "osso", "ouro": 120, "custo": {"osso": 8, "presa": 4, "nucleo": 1}, "bonus": {"crit": 0.06}, "desc": "+6% de crítico"},
	"espada3": {"nome": "Aurora Partida", "tipo": "espada", "dano": 1.6, "melhora": "cristal", "ouro": 350, "custo": {"cristal": 10, "essencia": 8, "nucleo": 3, "alma": 1}, "bonus": {"crit": 0.08, "vel": 0.06}, "desc": "+8% de crítico e +6% de velocidade"},
	"manopla1": {"nome": "Faixas de Treino", "tipo": "manopla", "dano": 1.0, "melhora": "presa", "ouro": 60, "custo": {}, "bonus": {}, "desc": "Para quem está começando"},
	"manopla2": {"nome": "Garras do Covil", "tipo": "manopla", "dano": 1.22, "melhora": "presa", "ouro": 120, "custo": {"presa": 8, "asa": 4, "nucleo": 1}, "bonus": {"sede": 2}, "desc": "Cura 2 por inimigo derrotado"},
	"manopla3": {"nome": "Punhos do Senhor da Guerra", "tipo": "manopla", "dano": 1.55, "melhora": "ferro", "ouro": 350, "custo": {"ferro": 12, "presa": 8, "nucleo": 3, "alma": 1}, "bonus": {"quebra": 0.35, "defesa": 0.06}, "desc": "+35% de quebra de postura e -6% de dano recebido"},
	"cajado1": {"nome": "Cajado de Carvalho", "tipo": "cajado", "dano": 1.0, "melhora": "casca", "ouro": 60, "custo": {}, "bonus": {}, "desc": "Cortado na beira da vila"},
	"cajado2": {"nome": "Vara da Mata", "tipo": "cajado", "dano": 1.22, "melhora": "casca", "ouro": 120, "custo": {"casca": 8, "gel": 4, "nucleo": 1}, "bonus": {"mag": 0.10}, "desc": "+10% de dano mágico"},
	"cajado3": {"nome": "Olho da Maré", "tipo": "cajado", "dano": 1.5, "melhora": "cristal", "ouro": 350, "custo": {"cristal": 12, "gel": 8, "nucleo": 3, "alma": 1}, "bonus": {"mag": 0.12, "recarga": 0.12}, "desc": "+12% de dano mágico e habilidades 12% mais rápidas"},
	"grimorio1": {"nome": "Grimório Gasto", "tipo": "grimorio", "dano": 1.0, "melhora": "essencia", "ouro": 60, "custo": {}, "bonus": {}, "desc": "Faltam algumas páginas"},
	"grimorio2": {"nome": "Livro dos Ecos", "tipo": "grimorio", "dano": 1.22, "melhora": "asa", "ouro": 120, "custo": {"asa": 8, "osso": 4, "nucleo": 1}, "bonus": {"recarga": 0.10}, "desc": "Habilidades 10% mais rápidas"},
	"grimorio3": {"nome": "Testamento Sepultado", "tipo": "grimorio", "dano": 1.5, "melhora": "essencia", "ouro": 350, "custo": {"essencia": 12, "osso": 8, "nucleo": 3, "alma": 1}, "bonus": {"mag": 0.10, "sede": 4}, "desc": "+10% de dano mágico e cura 4 por inimigo derrotado"},
}

const MELHORIA_MAX := 5
const DANO_POR_MELHORIA := 0.08


static func custo_melhoria(id: String, nivel: int) -> Dictionary:
	var custo := {LISTA[id].melhora: (nivel + 1) * 2}
	if nivel >= 3:
		custo["nucleo"] = 1
	return custo


static func ouro_melhoria(nivel: int) -> int:
	return 30 * (nivel + 1)
