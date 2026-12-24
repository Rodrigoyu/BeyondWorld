class_name Titulos
## Títulos ganhos por feitos. Só um fica ativo por vez. "bonus" usa as mesmas chaves das armas, mais "hp".

const LISTA := {
	"novato": {"nome": "Aprendiz de Arkaroti", "conta": "mortes", "alvo": 1, "como": "Derrote 1 monstro", "bonus": {"hp": 5}, "desc": "+5 de vida"},
	"cacador": {"nome": "Caçador da Torre", "conta": "mortes", "alvo": 200, "como": "Derrote 200 monstros", "bonus": {"fis": 0.05, "mag": 0.05}, "desc": "+5% de dano"},
	"flagelo": {"nome": "Flagelo dos Monstros", "conta": "mortes", "alvo": 1000, "como": "Derrote 1000 monstros", "bonus": {"fis": 0.08, "mag": 0.08, "sede": 1}, "desc": "+8% de dano e cura 1 por inimigo derrotado"},
	"muralha": {"nome": "Muralha Viva", "conta": "aparos", "alvo": 50, "como": "Apare 50 golpes", "bonus": {"defesa": 0.10}, "desc": "-10% de dano recebido"},
	"intocavel": {"nome": "Sombra Intocável", "conta": "esquivas", "alvo": 60, "como": "Faça 60 esquivas perfeitas", "bonus": {"vel": 0.08}, "desc": "+8% de velocidade"},
	"parceiro": {"nome": "Elo do Grupo", "conta": "switches", "alvo": 10, "como": "Participe de 10 Switches", "bonus": {"recarga": 0.10}, "desc": "Habilidades 10% mais rápidas"},
	"dupla": {"nome": "Lâmina Alternada", "conta": "switches", "alvo": 60, "como": "Participe de 60 Switches", "bonus": {"recarga": 0.15, "crit": 0.05}, "desc": "Habilidades 15% mais rápidas e +5% de crítico"},
	"preciso": {"nome": "Mestre da Postura", "conta": "perfeitas", "alvo": 50, "como": "Solte 50 Sword Skills perfeitas", "bonus": {"crit": 0.08}, "desc": "+8% de crítico"},
	"rei": {"nome": "Matador de Reis", "conta": "chefes", "alvo": 10, "como": "Derrote 10 chefes de labirinto", "bonus": {"quebra": 0.20}, "desc": "+20% de quebra de postura"},
	"ileso": {"nome": "Sem um Arranhão", "conta": "ilesos", "alvo": 1, "como": "Vença um guardião de andar sem levar dano na luta", "bonus": {"crit": 0.06, "vel": 0.05}, "desc": "+6% de crítico e +5% de velocidade"},
	"ferreiro": {"nome": "Amigo da Forja", "conta": "forjas", "alvo": 5, "como": "Forje ou melhore armas 5 vezes", "bonus": {"sorte": 5}, "desc": "+5 de Sorte"},
	"conquistador": {"nome": "Conquistador da Torre", "conta": "guardioes", "alvo": 5, "como": "Derrote 5 guardiões de andar", "bonus": {"hp": 40, "defesa": 0.05}, "desc": "+40 de vida e -5% de dano recebido"},
	"teimoso": {"nome": "Teimoso", "conta": "quedas", "alvo": 10, "como": "Caia em combate 10 vezes", "bonus": {"hp": 25}, "desc": "+25 de vida"},
}
