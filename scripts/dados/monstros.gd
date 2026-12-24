class_name Monstros
## Números dos monstros. Cada tema multiplica os valores base.

const CORPO := 0
const ATIRADOR := 1
const CHEFE := 2
const GUARDIAO := 3

const TIPOS := [
	{"hp": 100.0, "r": 13.0, "vel": 110.0, "dano": 26.0, "tam": 92.0, "xp": 6, "ouro": 2, "quebra": 45.0},
	{"hp": 80.0, "r": 12.0, "vel": 75.0, "dano": 32.0, "tam": 92.0, "xp": 8, "ouro": 3, "quebra": 35.0},
	{"hp": 850.0, "r": 26.0, "vel": 90.0, "dano": 54.0, "tam": 172.0, "xp": 60, "ouro": 25, "quebra": 110.0},
	{"hp": 1800.0, "r": 36.0, "vel": 95.0, "dano": 83.0, "tam": 236.0, "xp": 200, "ouro": 100, "quebra": 170.0},
]

const VIDA_POR_ANDAR := 0.4
const DANO_POR_ANDAR := 0.2
## Vida extra dos monstros para cada amigo a mais no grupo
const VIDA_POR_JOGADOR := {CORPO: 0.35, ATIRADOR: 0.35, CHEFE: 0.75, GUARDIAO: 0.85}

const TOTAL_ANDARES := 5
const LABIRINTOS_POR_ANDAR := 5

## Ataques possíveis em "ataques": anel, leque, espiral, investida, invocar, chuva (combate/combate.gd)
const TEMAS := [
	{
		"nome": "Ninho dos Morcegos", "material": "asa", "luz": 0.5,
		"corpo": {"sprite": "bat", "hp": 0.7, "vel": 1.35, "dano": 0.8},
		"atirador": {"sprite": "toxicbat", "hp": 0.8, "vel": 1.2, "tiro": "8dff7a"},
		"chefe": {"sprite": "toxicbat", "nome": "Príncipe dos Morcegos", "hp": 0.85, "vel": 1.3, "ataques": ["leque", "investida", "anel"], "tiro": "8dff7a"},
		"chao": ["cave_floor"], "chao_raro": "floor_cracked", "parede": "wall_crack", "detalhes": ["crystal_wall"], "topo": "1d2233",
		"enfeites": ["mushroom", "cobweb", "bones"], "blocos": ["pillar"],
	},
	{
		"nome": "Covil dos Goblins", "material": "presa", "luz": 0.55,
		"corpo": {"sprite": "goblin", "hp": 0.9, "vel": 1.15},
		"atirador": {"sprite": "shadowgoblin", "tiro": "a88bff"},
		"chefe": {"sprite": "shadowgoblin", "nome": "Rei Goblin", "vel": 1.1, "ataques": ["investida", "invocar", "leque"], "tiro": "a88bff"},
		"chao": ["dirt_floor"], "chao_raro": "dirt_floor", "parede": "wall_wood", "detalhes": ["wall_torch"], "topo": "2b1e17",
		"enfeites": ["sack", "pot", "bones"], "blocos": ["crate", "barrel"],
	},
	{
		"nome": "Cripta dos Esqueletos", "material": "osso", "luz": 0.5,
		"corpo": {"sprite": "skeleton"},
		"atirador": {"sprite": "archer", "dano": 1.1, "tiro": "f3e3b0"},
		"chefe": {"sprite": "elitearcher", "nome": "Arqueiro Imortal", "vel": 0.9, "ataques": ["leque", "espiral", "invocar"], "tiro": "f3e3b0"},
		"chao": ["floor_light"], "chao_raro": "bone_floor", "parede": "wall_a", "detalhes": ["coffin_wall", "skull_wall"], "topo": "17161f",
		"enfeites": ["skulls", "bones", "cobweb"], "blocos": ["statue", "coffin"],
	},
	{
		"nome": "Pântano dos Slimes", "material": "gel", "luz": 0.6,
		"corpo": {"sprite": "slime", "hp": 1.25, "vel": 0.8},
		"atirador": {"sprite": "frostslime", "tiro": "6fc8ff"},
		"chefe": {"sprite": "frostslime", "nome": "Slime Ancestral", "hp": 1.2, "vel": 0.8, "ataques": ["anel", "invocar", "chuva"], "tiro": "6fc8ff"},
		"chao": ["floor_mossy"], "chao_raro": "floor_plain", "parede": "wall_moss", "detalhes": ["wall_moss"], "topo": "1a2a20",
		"enfeites": ["mushroom", "pot", "mushroom"], "blocos": ["pillar", "barrel"],
	},
	{
		"nome": "Fortaleza dos Orcs", "material": "ferro", "luz": 0.55,
		"corpo": {"sprite": "orc", "hp": 1.3, "vel": 0.85, "dano": 1.15, "tam": 1.12},
		"atirador": {"sprite": "fireorc", "hp": 1.2, "dano": 0.95, "tam": 1.12, "tiro": "ff8a3d"},
		"chefe": {"sprite": "fireorc", "nome": "Senhor da Guerra", "hp": 1.1, "dano": 1.05, "ataques": ["investida", "chuva", "anel"], "tiro": "ff8a3d"},
		"chao": ["floor_crack2"], "chao_raro": "floor_cracked", "parede": "wall_a", "detalhes": ["wall_torch", "skull_wall"], "topo": "241a1c",
		"enfeites": ["skulls", "sack", "bones"], "blocos": ["weapons", "anvil", "crate"],
	},
	{
		"nome": "Floresta Perdida", "material": "casca", "luz": 0.8, "ar_livre": true,
		"corpo": {"sprite": "goblin", "hp": 0.85, "vel": 1.2},
		"atirador": {"sprite": "archer", "dano": 0.95, "vel": 1.1, "tiro": "e8ff9a"},
		"chefe": {"sprite": "orc", "nome": "Guardião da Mata", "hp": 1.1, "vel": 1.05, "ataques": ["investida", "invocar", "leque", "investida"], "tiro": "c8ff6a"},
	},
	{
		"nome": "Catacumbas Profundas", "material": "essencia", "luz": 0.42,
		"corpo": {"sprite": "bloodskeleton", "hp": 1.1, "vel": 1.05},
		"atirador": {"sprite": "necromancer", "hp": 0.9, "vel": 0.9, "tiro": "b48cff"},
		"chefe": {"sprite": "skeleton", "nome": "Rei Sepultado", "hp": 1.05, "ataques": ["invocar", "espiral", "investida", "chuva"], "tiro": "d9c8ff"},
		"chao": ["cat_floor", "cat_floor_b"], "chao_raro": "cat_floor_c", "parede": "cat_wall",
		"detalhes": ["cat_wall_bones", "cat_wall_bars", "cat_wall_cracked"], "topo": "150f14",
		"enfeites": ["candles", "jar_red", "jar_red_broken", "candles", "skulls"],
		"blocos": ["sarcophagus", "tomb", "column", "sarcophagus_broken", "pedestal", "torch_post"],
	},
	{
		"nome": "Ruínas Alagadas", "material": "cristal", "luz": 0.45,
		"corpo": {"sprite": "frostslime", "hp": 1.15, "vel": 0.95},
		"atirador": {"sprite": "toxicbat", "hp": 0.85, "vel": 1.15, "tiro": "7dffd0"},
		"chefe": {"sprite": "slime", "nome": "Devorador das Ruínas", "hp": 1.25, "vel": 0.9, "ataques": ["chuva", "anel", "investida", "invocar"], "tiro": "7dffd0"},
		"chao": ["wet_floor", "wet_floor_b"], "chao_raro": "wet_floor_c", "parede": "wet_wall",
		"detalhes": ["wet_wall_rocks", "wet_wall_runes"], "topo": "0e1a1a",
		"enfeites": ["jar_green", "jar_green_broken", "candles", "bones"],
		"blocos": ["tomb_broken", "column", "old_crate", "pedestal", "tomb"],
	},
]

## Sala com as portas dos labirintos
const TEMA_SALAO := {
	"nome": "Salão da Torre", "luz": 0.75, "chao": ["floor_mossy", "floor_mossy", "floor_cracked"], "chao_raro": "floor_plain",
	"parede": "wall_moss", "detalhes": ["wall_torch"], "topo": "1c2a26", "enfeites": ["mushroom", "pot", "bones"], "blocos": ["pillar"],
}

## Um guardião por andar. "barras" é só visual: quantas barras de vida aparecem na tela.
const GUARDIOES := [
	{"sprite": "slimeking", "nome": "Rei Slime", "vel": 0.85, "lacaio": 3, "barras": 2, "ataques": ["anel", "invocar", "chuva", "anel"], "tiro": "9dff6a"},
	{"sprite": "bloodskeleton", "nome": "Campeão de Ossos", "lacaio": 2, "barras": 3, "ataques": ["investida", "leque", "espiral", "invocar"], "tiro": "8fd8ff"},
	{"sprite": "hero", "nome": "Cavaleiro Caído", "vel": 1.1, "lacaio": 2, "barras": 3, "ataques": ["investida", "investida", "anel", "leque"], "tiro": "bcdcff"},
	{"sprite": "necromancer", "nome": "Necromante", "vel": 0.85, "lacaio": 2, "barras": 4, "ataques": ["chuva", "espiral", "invocar", "anel"], "tiro": "7dffb0"},
	{"sprite": "boss", "nome": "Senhor da Torre", "vel": 1.1, "hp": 1.15, "lacaio": 4, "barras": 4, "ataques": ["investida", "espiral", "chuva", "leque", "invocar"], "tiro": "ff5d5d"},
]


static func variante(tipo: int, tema: int, andar: int) -> Dictionary:
	if tipo == GUARDIAO:
		return GUARDIOES[andar - 1]
	return TEMAS[tema][["corpo", "atirador", "chefe"][tipo]]
