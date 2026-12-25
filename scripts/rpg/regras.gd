class_name RpgRegras
## Números do jogo. Tudo aqui vem de "FORMULA DE DANO", das tabelas de balanceamento e da Árvore de Habilidades.

const M := 48.0 ## 1 metro = 1 bloco do mapa
const NIVEL_MAX := 50

# Ajuste fino dos monstros comuns (os chefes não mudam). 1.0 = valor original das tabelas.
const QUANTIDADE := 0.8 ## quantos monstros existem no mapa
const RITMO_ATAQUE := 0.65 ## rapidez dos golpes: menor = avisa por mais tempo e descansa mais
const AGILIDADE := 0.7 ## velocidade para andar e avançar
const XP_COMUM := 0.6 ## experiência que cada um dá
const RENASCER := 45.0 ## segundos até um monstro voltar
const ESPACO := 230.0 ## distância mínima entre os lugares onde eles nascem
const VEZ := 0.7 ## pausa entre o ataque de um monstro e o do próximo, contra o mesmo jogador

const ATRIB := ["FOR", "AGI", "DES", "VIT", "INT", "SOR"]
const ATRIB_DESC := {
	"FOR": "Dano de espada e lança, e quebra de postura", "AGI": "Estamina, velocidade e dano de adagas",
	"DES": "Dano crítico e dano de arco", "VIT": "Vida máxima",
	"INT": "Mana e dano de cajado", "SOR": "Itens raros e chance de crítico"}
const ESCALA := {"S": 1.5, "A": 1.2, "B": 0.9, "C": 0.5}

const MARCOS := [1, 10, 20, 30, 40, 50]
const T_XP_NIVEL := [200, 1450, 4200, 9800, 18500, 30000]
const T_HP_COMUM := [90, 280, 650, 1200, 2100, 3400]
const T_DEF_COMUM := [15, 40, 75, 100, 135, 180]
const T_HP_CHEFE := [1200, 3800, 8500, 12000, 22000, 38000]
const T_DEF_CHEFE := [25, 60, 95, 120, 160, 210]
const T_ATQ_COMUM := [33, 80, 160, 270, 420, 620]
const T_ATQ_LEVE := [72, 180, 350, 590, 930, 1370]
const T_ATQ_PESADO := [210, 500, 1000, 1700, 2650, 3930]
const T_XP_COMUM := [20, 60, 130, 245, 370, 500]
const HP_POR_GRUPO := [1.0, 1.8, 2.5, 3.2]
const POSTURA_POR_GRUPO := [1.0, 1.4, 1.7, 2.0]

const PARRY := 0.15
const PARRY_MAX := 0.20
const ESQUIVA_PERFEITA := 0.15
const ESQUIVA_TOTAL := 0.25
const CHAIN_JANELA := 0.5
const STAGGER_TEMPO := 4.0
const DUELO_MULT := 0.25
const CORES := [Color("c3c8d4"), Color("71d66b"), Color("5aa9ff"), Color("b878ff"), Color("ffc94d"), Color("5ff0ff")]
const RARIDADES := ["Comum", "Incomum", "Raro", "Épico", "Lendário", "Único"]

const ARMAS := {
	"adagas": {"nome": "Adagas", "spr": "adaga", "esc": ["AGI", "DES"], "vel": 2.4, "dano": 0.65, "est": 5, "postura": 1.0, "r": 1.7, "ang": 110.0, "skills": ["passo_sombrio", "corte_x", "vendaval", "aparar_relampago", "eclipse"]},
	"espada": {"nome": "Espada", "spr": "espada", "esc": ["FOR", "DES"], "vel": 1.6, "dano": 1.0, "est": 8, "postura": 2.0, "r": 2.1, "ang": 120.0, "skills": ["corte_vertical", "avanco_diagonal", "estocada_sonica", "contra_lamina", "horizonte"]},
	"lanca": {"nome": "Lança", "spr": "lanca", "esc": ["FOR", "DES"], "vel": 1.3, "dano": 1.2, "est": 10, "postura": 3.0, "r": 2.9, "ang": 50.0, "skills": ["perfuracao", "varredura", "salto_dragao", "quebra_escudo", "tempestade"]},
	"arco": {"nome": "Arco", "spr": "arco", "esc": ["DES", "AGI"], "vel": 1.2, "dano": 1.15, "est": 9, "postura": 2.0, "r": 10.0, "ang": 0.0, "proj": true, "skills": ["disparo_rapido", "salto_evasivo", "chuva", "perfurante", "celestial"]},
	"cajado": {"nome": "Cajado", "spr": "cajado", "esc": ["INT", "DES"], "vel": 1.4, "dano": 0.9, "est": 5, "postura": 2.0, "r": 8.0, "ang": 0.0, "proj": true, "skills": ["dardo", "passo_eter", "lanca_gelo", "barreira", "supernova"]},
}

## tipo: cone, linha, area (em volta), alvo (no mouse), proj, atravessa, aparar, blink
const SKILLS := {
	"passo_sombrio": {"nome": "Passo Sombrio", "tier": 1, "est": 15, "mp": 0, "cd": 5.0, "mult": 1.1, "hits": 1, "pos": 4, "tipo": "atravessa", "r": 4.5, "swap": true, "prox_crit": true, "desc": "Atravessa o inimigo e para nas costas dele. O próximo golpe é crítico."},
	"corte_x": {"nome": "Corte em X", "tier": 1, "est": 18, "mp": 0, "cd": 4.0, "mult": 1.3, "hits": 2, "pos": 6, "tipo": "cone", "r": 2.0, "ang": 120.0, "sangra": 1, "desc": "Dois cortes que aplicam 2 acúmulos de Sangramento."},
	"vendaval": {"nome": "Vendaval de Lâminas", "tier": 2, "est": 24, "mp": 10, "cd": 9.0, "mult": 1.6, "hits": 4, "pos": 10, "tipo": "area", "r": 2.2, "estoura": true, "desc": "Quatro cortes em volta. Estoura o Sangramento do inimigo."},
	"aparar_relampago": {"nome": "Aparar Relâmpago", "tier": 2, "est": 12, "mp": 0, "cd": 8.0, "mult": 1.4, "hits": 1, "pos": 25, "tipo": "aparar", "janela": 0.3, "costas": true, "desc": "Se for atingido em 0,3s, apara e aparece nas costas do inimigo."},
	"eclipse": {"nome": "Eclipse Retalhador", "tier": 3, "est": 30, "mp": 25, "cd": 25.0, "mult": 2.4, "hits": 6, "pos": 20, "tipo": "cone", "r": 2.3, "ang": 140.0, "avanco": 2.5, "crit_cd": true, "desc": "Seis golpes com avanço. Cada crítico reduz a recarga em 1s."},
	"corte_vertical": {"nome": "Corte Vertical", "tier": 1, "est": 15, "mp": 0, "cd": 2.0, "mult": 1.3, "hits": 1, "pos": 10, "tipo": "cone", "r": 2.3, "ang": 80.0, "swap": true, "desc": "Golpe rápido, com recarga baixa. A base dos combos."},
	"avanco_diagonal": {"nome": "Avanço Diagonal", "tier": 1, "est": 18, "mp": 0, "cd": 5.0, "mult": 1.2, "hits": 1, "pos": 8, "tipo": "cone", "r": 2.2, "ang": 120.0, "avanco": 3.0, "desc": "Corta avançando 3 metros."},
	"estocada_sonica": {"nome": "Estocada Sônica", "tier": 2, "est": 22, "mp": 10, "cd": 9.0, "mult": 1.7, "hits": 1, "pos": 16, "tipo": "linha", "r": 3.2, "larg": 1.2, "avanco": 2.0, "desc": "Salto com estocada pesada. Boa para cancelar ataques carregados."},
	"contra_lamina": {"nome": "Contra-Lâmina", "tier": 2, "est": 14, "mp": 0, "cd": 8.0, "mult": 1.5, "hits": 1, "pos": 30, "tipo": "aparar", "janela": 0.25, "desc": "Defende no momento exato, contra-ataca e abre a Skill Chain."},
	"horizonte": {"nome": "Lâmina do Horizonte", "tier": 3, "est": 30, "mp": 25, "cd": 25.0, "mult": 2.6, "hits": 1, "pos": 28, "tipo": "linha", "r": 7.0, "larg": 1.6, "avanco": 5.0, "bonus_stagger": 0.4, "desc": "Avanço longo. +40% de dano em inimigo atordoado."},
	"perfuracao": {"nome": "Perfuração Tripla", "tier": 1, "est": 18, "mp": 0, "cd": 4.0, "mult": 1.4, "hits": 3, "pos": 10, "tipo": "linha", "r": 3.6, "larg": 0.9, "desc": "Três estocadas de longo alcance."},
	"varredura": {"nome": "Varredura de Haste", "tier": 1, "est": 16, "mp": 0, "cd": 5.0, "mult": 1.2, "hits": 1, "pos": 14, "tipo": "cone", "r": 3.0, "ang": 180.0, "swap": true, "empurra": 1.5, "desc": "Giro de 180° que afasta inimigos pequenos."},
	"salto_dragao": {"nome": "Salto do Dragão", "tier": 2, "est": 24, "mp": 12, "cd": 10.0, "mult": 1.8, "hits": 1, "pos": 22, "tipo": "alvo", "r": 2.2, "alcance": 5.0, "atraso": 0.4, "salta": true, "desc": "Salta (invencível por 0,4s) e cai cravando a lança."},
	"quebra_escudo": {"nome": "Quebra-Escudo", "tier": 2, "est": 20, "mp": 0, "cd": 9.0, "mult": 1.5, "hits": 1, "pos": 25, "tipo": "linha", "r": 3.4, "larg": 1.1, "ignora": true, "desc": "Estocada que ignora posturas defensivas."},
	"tempestade": {"nome": "Tempestade de Pontas", "tier": 3, "est": 32, "mp": 25, "cd": 28.0, "mult": 2.5, "hits": 5, "pos": 30, "tipo": "linha", "r": 4.0, "larg": 2.0, "empurra": 2.0, "desc": "Chuva de estocadas que empurra inimigos comuns."},
	"disparo_rapido": {"nome": "Disparo Rápido", "tier": 1, "est": 14, "mp": 0, "cd": 3.0, "mult": 1.15, "hits": 1, "pos": 4, "tipo": "proj", "r": 11.0, "vel": 900.0, "swap": true, "movel": true, "desc": "Flecha instantânea, sem parar de andar."},
	"salto_evasivo": {"nome": "Salto Evasivo", "tier": 1, "est": 18, "mp": 0, "cd": 6.0, "mult": 1.25, "hits": 1, "pos": 6, "tipo": "proj", "r": 11.0, "vel": 900.0, "avanco": -3.0, "invuln": 0.25, "desc": "Salta para trás disparando."},
	"chuva": {"nome": "Chuva de Flechas", "tier": 2, "est": 22, "mp": 12, "cd": 10.0, "mult": 1.6, "hits": 5, "pos": 12, "tipo": "alvo", "r": 2.6, "alcance": 9.0, "atraso": 0.35, "lento": 0.2, "desc": "Flechas em uma área. Deixa inimigos mais lentos."},
	"perfurante": {"nome": "Flecha Perfurante", "tier": 2, "est": 24, "mp": 10, "cd": 10.0, "mult": 1.8, "hits": 1, "pos": 20, "tipo": "proj", "r": 13.0, "vel": 1100.0, "atravessa": true, "ignora": true, "desc": "Atravessa vários alvos e ignora posturas defensivas."},
	"celestial": {"nome": "Disparo Celestial", "tier": 3, "est": 30, "mp": 25, "cd": 28.0, "mult": 2.6, "hits": 1, "pos": 26, "tipo": "proj", "r": 16.0, "vel": 1300.0, "atraso": 1.0, "grande": true, "atravessa": true, "bonus_stagger": 0.35, "bonus_longe": 0.35, "desc": "Carrega 1s. +35% de longe ou em inimigo atordoado."},
	"dardo": {"nome": "Dardo Arcano", "tier": 1, "est": 8, "mp": 10, "cd": 1.5, "mult": 1.2, "hits": 1, "pos": 5, "tipo": "proj", "r": 9.0, "vel": 620.0, "guiado": true, "magia": true, "swap": true, "desc": "Projétil rápido que segue o inimigo."},
	"passo_eter": {"nome": "Passo de Éter", "tier": 1, "est": 16, "mp": 12, "cd": 6.0, "mult": 0.0, "hits": 0, "pos": 0, "tipo": "blink", "r": 4.0, "invuln": 0.3, "desc": "Teletransporte curto na direção do movimento."},
	"lanca_gelo": {"nome": "Lança de Gelo", "tier": 2, "est": 15, "mp": 22, "cd": 9.0, "mult": 1.7, "hits": 3, "pos": 18, "tipo": "proj", "r": 10.0, "vel": 760.0, "magia": true, "lento": 0.15, "desc": "Três lanças de cristal que deixam o inimigo lento."},
	"barreira": {"nome": "Barreira de Espelho", "tier": 2, "est": 10, "mp": 20, "cd": 8.0, "mult": 1.4, "hits": 1, "pos": 24, "tipo": "aparar", "janela": 0.4, "area": 2.5, "desc": "Escudo de 0,4s que absorve um golpe e explode."},
	"supernova": {"nome": "Supernova do Eclipse", "tier": 3, "est": 20, "mp": 45, "cd": 30.0, "mult": 2.8, "hits": 1, "pos": 32, "tipo": "alvo", "r": 3.2, "alcance": 9.0, "atraso": 1.2, "magia": true, "instante_stagger": true, "desc": "Explosão após 1,2s. Instantânea em inimigo atordoado."},
}

## uso: lamina (nível do dano), nucleo (escala dos atributos), cabo (controle)
const MATERIAIS := {
	"madeira": {"nome": "Madeira Dura", "uso": "lamina", "nivel": 1, "visual": "madeira", "cor": 0, "desc": "Lâmina de nível 1"},
	"osso": {"nome": "Osso Polido", "uso": "lamina", "nivel": 8, "visual": "osso", "cor": 1, "desc": "Lâmina de nível 8"},
	"ferro": {"nome": "Ferro das Ruínas", "uso": "lamina", "nivel": 18, "visual": "ferro", "cor": 2, "desc": "Lâmina de nível 18"},
	"cristal": {"nome": "Estilhaço de Cristal Sombrio", "uso": "lamina", "nivel": 30, "visual": "ferro", "cor": 5, "desc": "Lâmina de nível 30"},
	"nucleo_simples": {"nome": "Núcleo Simples", "uso": "nucleo", "esc": ["A", "B"], "cor": 0, "desc": "Escala A no atributo principal e B no segundo"},
	"nucleo_furia": {"nome": "Núcleo da Fúria", "uso": "nucleo", "esc": ["S", "C"], "cor": 3, "desc": "Escala S no principal e C no segundo"},
	"nucleo_arcano": {"nome": "Núcleo Arcano", "uso": "nucleo", "esc": ["A", "A"], "cor": 2, "desc": "Escala A nos dois atributos"},
	"coracao": {"nome": "Coração do Eclipse", "uso": "nucleo", "esc": ["S", "A"], "cor": 5, "desc": "Escala S no principal e A no segundo"},
	"couro": {"nome": "Couro", "uso": "cabo", "cor": 0, "desc": "Empunhadura simples"},
	"tendao": {"nome": "Tendão de Orc", "uso": "cabo", "vel": 0.08, "cor": 1, "desc": "+8% de velocidade de ataque"},
	"aegis": {"nome": "Fragmento de Aegis Sombria", "uso": "cabo", "parry": 0.03, "cor": 5, "desc": "+0,03s na janela de Parry"},
	"fio_sombra": {"nome": "Fio de Sombra Cortante", "uso": "cabo", "vel": 0.1, "troca": true, "cor": 5, "desc": "+10% de velocidade e troca de arma instantânea"},
	"minerio": {"nome": "Minério de Refino", "uso": "tempera", "cor": 0, "desc": "Usado na têmpera"},
	"fragmento": {"nome": "Fragmento de Monstro", "uso": "tempera", "cor": 0, "desc": "Usado na têmpera"},
}
const TEMPERA := [[3, 2], [6, 4], [10, 7], [15, 11], [22, 16]]

const PECAS := {"cabeca": 0.2, "peito": 0.4, "luvas": 0.2, "botas": 0.2}
const PECA_NOME := {"cabeca": "Elmo", "peito": "Peitoral", "luvas": "Luvas", "botas": "Botas"}
const PESOS := {"leve": {"def": 0.6, "est": 15, "nome": "Leve"}, "media": {"def": 1.0, "est": 18, "nome": "Médio"}, "pesada": {"def": 1.4, "est": 23, "nome": "Pesado"}}
const ACESSORIOS := {
	"parry_est": {"nome": "Anel do Duelista", "desc": "Parry perfeito recupera +%d de estamina", "v": [5, 8, 10, 14, 18]},
	"crit": {"nome": "Amuleto do Falcão", "desc": "+%d%% de chance de crítico", "v": [3, 5, 7, 9, 12]},
	"regen": {"nome": "Capa do Andarilho", "desc": "+%d%% de regeneração de estamina", "v": [6, 10, 14, 18, 24]},
	"vida": {"nome": "Pingente do Urso", "desc": "+%d%% de vida máxima", "v": [4, 6, 9, 12, 15]},
	"mascara": {"nome": "Máscara do Vigia", "desc": "+%d%% de dano crítico e -20%% de defesa", "v": [20, 20, 20, 20, 25]},
}
const POCOES := {
	"hp": {"nome": "Poção de Vida", "preco": 25, "desc": "Recupera 40% da vida", "cor": Color("ff6b6b")},
	"mp": {"nome": "Poção de Mana", "preco": 25, "desc": "Recupera 50% da mana", "cor": Color("5ab8ff")},
	"est": {"nome": "Poção de Estamina", "preco": 20, "desc": "Enche a estamina", "cor": Color("e6f27a")},
}
const TITULOS := {
	"desbravador": {"nome": "Desbravador do Crepúsculo", "desc": "Venceu Kaelen. +10% na janela de Parry contra chefes noturnos"},
	"espelho": {"nome": "Espelho de Aço", "desc": "Fez 100 Parries perfeitos seguidos. +10 de estamina"},
	"pele_nua": {"nome": "Pele Nua", "desc": "Venceu um chefe sem armadura. +5% de dano"},
	"guardiao": {"nome": "Quebra-Portões", "desc": "Venceu o Guardião da Floresta. +3% de vida"},
	"ferro": {"nome": "Libertador de Almas", "desc": "Venceu Mordekaiser. +5% de vida"},
	"cacador": {"nome": "Caçador Incansável", "desc": "Derrotou 200 inimigos. +10% de ouro"},
}

## Passos de ataque. aviso = tempo antes do golpe; forca = comum, leve ou pesado; mover = avanço em metros.
const INIMIGOS := {
	"boneco": {"nome": "Boneco de Treino", "spr": "", "vel": 0.0, "raio": 18.0, "esc": 2.0, "ataques": []},
	"orc": {"nome": "Orc", "spr": "orc", "arma": "machado_osso", "vel": 105.0, "raio": 17.0, "esc": 2.0, "alcance": 1.7, "ataques": [[{"forma": "cone", "r": 2.0, "ang": 100.0, "aviso": 0.65, "depois": 0.7, "forca": "comum"}]]},
	"orc_ladino": {"nome": "Orc Ladino", "spr": "orc_ladino", "arma": "adaga_osso", "vel": 150.0, "raio": 15.0, "esc": 2.0, "hp": 0.75, "alcance": 3.0, "ataques": [[{"forma": "linha", "r": 3.6, "larg": 0.9, "aviso": 0.6, "depois": 0.9, "forca": "comum", "mover": 3.0}]]},
	"orc_guerreiro": {"nome": "Orc Guerreiro", "spr": "orc_guerreiro", "arma": "espada_osso", "vel": 90.0, "raio": 19.0, "esc": 2.2, "hp": 1.4, "alcance": 1.9, "ataques": [[{"forma": "cone", "r": 2.3, "ang": 110.0, "aviso": 0.6, "depois": 0.25, "forca": "comum"}, {"forma": "cone", "r": 2.3, "ang": 110.0, "aviso": 0.45, "depois": 0.9, "forca": "comum"}], [{"forma": "circulo", "r": 2.2, "aviso": 0.95, "depois": 1.0, "forca": "comum", "x": 1.5}]]},
	"orc_xama": {"nome": "Orc Xamã", "spr": "orc_xama", "arma": "cajado_osso", "vel": 80.0, "raio": 16.0, "esc": 2.0, "hp": 0.7, "alcance": 7.0, "ataques": [[{"forma": "proj", "r": 9.0, "aviso": 0.7, "depois": 1.3, "forca": "comum", "vel": 330.0}]]},
	"esqueleto": {"nome": "Esqueleto", "spr": "esqueleto", "arma": "espada_osso", "vel": 110.0, "raio": 16.0, "esc": 2.0, "alcance": 1.8, "ataques": [[{"forma": "cone", "r": 2.2, "ang": 100.0, "aviso": 0.55, "depois": 0.7, "forca": "comum"}]]},
	"esq_ladino": {"nome": "Esqueleto Ladino", "spr": "esq_ladino", "arma": "adaga_ferro", "vel": 160.0, "raio": 15.0, "esc": 2.0, "hp": 0.75, "alcance": 3.2, "ataques": [[{"forma": "linha", "r": 3.8, "larg": 0.9, "aviso": 0.5, "depois": 0.3, "forca": "comum", "mover": 3.2}, {"forma": "cone", "r": 1.8, "ang": 120.0, "aviso": 0.4, "depois": 0.9, "forca": "comum"}]]},
	"esq_guerreiro": {"nome": "Esqueleto Guerreiro", "spr": "esq_guerreiro", "arma": "machado_ferro", "vel": 95.0, "raio": 19.0, "esc": 2.2, "hp": 1.5, "alcance": 2.0, "ataques": [[{"forma": "cone", "r": 2.4, "ang": 130.0, "aviso": 0.6, "depois": 0.8, "forca": "comum"}], [{"forma": "circulo", "r": 2.5, "aviso": 0.9, "depois": 1.0, "forca": "comum", "x": 1.5}]]},
	"esq_mago": {"nome": "Esqueleto Mago", "spr": "esq_mago", "arma": "cajado_ferro", "vel": 75.0, "raio": 16.0, "esc": 2.0, "hp": 0.8, "alcance": 7.5, "ataques": [[{"forma": "proj", "r": 10.0, "aviso": 0.6, "depois": 0.25, "forca": "comum", "vel": 380.0}, {"forma": "proj", "r": 10.0, "aviso": 0.3, "depois": 1.4, "forca": "comum", "vel": 380.0}], [{"forma": "circulo", "r": 1.9, "aviso": 1.0, "depois": 1.0, "forca": "comum", "x": 1.4, "no_alvo": true, "parry": false}]]},
	"guardiao": {"nome": "Grukar, Guardião da Floresta", "chefe": true, "spr": "orc_guerreiro", "arma": "martelo_ferro", "vel": 105.0, "raio": 34.0, "esc": 4.0, "alcance": 2.6, "ataques": [
		[{"forma": "cone", "r": 3.4, "ang": 120.0, "aviso": 0.75, "depois": 0.25, "forca": "leve"}, {"forma": "cone", "r": 3.4, "ang": 120.0, "aviso": 0.5, "depois": 0.9, "forca": "leve"}],
		[{"forma": "linha", "r": 7.0, "larg": 1.8, "aviso": 0.9, "depois": 1.0, "forca": "leve", "mover": 6.0}],
		[{"forma": "circulo", "r": 3.8, "aviso": 1.2, "depois": 1.3, "forca": "pesado"}]]},
	"alma": {"nome": "Alma Acorrentada", "spr": "esqueleto", "cor": Color(0.45, 1.25, 1.1), "arma": "foice_ferro", "vel": 125.0, "raio": 16.0, "esc": 2.0, "alcance": 1.9, "ataques": [[{"forma": "cone", "r": 2.4, "ang": 120.0, "aviso": 0.5, "depois": 0.6, "forca": "comum"}]]},
	"alma_lanceira": {"nome": "Alma Lanceira", "spr": "esq_ladino", "cor": Color(0.45, 1.25, 1.1), "arma": "lanca_ferro", "vel": 150.0, "raio": 15.0, "esc": 2.0, "hp": 0.8, "alcance": 3.6, "ataques": [[{"forma": "linha", "r": 4.4, "larg": 0.9, "aviso": 0.55, "depois": 0.9, "forca": "comum", "mover": 3.6}]]},
	"alma_cavaleiro": {"nome": "Cavaleiro Condenado", "spr": "esq_guerreiro", "cor": Color(0.45, 1.25, 1.1), "arma": "martelo_ferro", "vel": 90.0, "raio": 20.0, "esc": 2.4, "hp": 1.6, "alcance": 2.1, "ataques": [[{"forma": "cone", "r": 2.6, "ang": 130.0, "aviso": 0.6, "depois": 0.3, "forca": "comum"}, {"forma": "circulo", "r": 2.6, "aviso": 0.7, "depois": 1.0, "forca": "comum", "x": 1.4}]]},
	"alma_maga": {"nome": "Alma Conjuradora", "spr": "esq_mago", "cor": Color(0.45, 1.25, 1.1), "arma": "cajado_ferro", "vel": 75.0, "raio": 16.0, "esc": 2.0, "hp": 0.85, "alcance": 7.5, "ataques": [[{"forma": "proj", "r": 10.0, "aviso": 0.6, "depois": 1.2, "forca": "comum", "vel": 380.0}], [{"forma": "circulo", "r": 1.7, "aviso": 1.0, "depois": 1.2, "forca": "comum", "x": 1.3, "no_alvo": true, "parry": false, "multi": 2}]]},
	"mordekaiser": {"nome": "Mordekaiser, o Couraçado", "chefe": true, "spr": "", "folha": "mordekaiser", "folha_esc": 1.7, "vel": 95.0, "raio": 44.0, "esc": 5.0, "hp": 1.1, "alcance": 3.2, "ataques": []},
	"kaelen": {"nome": "Kaelen, o Vigia do Eclipse", "chefe": true, "heroi": "kaelen", "vel": 150.0, "raio": 24.0, "esc": 2.7, "alcance": 2.6, "ataques": []},
}

## Golpes dos chefes com fases. "perto": só usa quando o alvo está perto. "multi": quantos círculos extras caem em volta. "puxa": arrasta quem for atingido.
const MORDEKAISER := {
	"martelada": {"nome": "Golpe do Couraçado", "fases": [1, 2, 3], "perto": true, "passos": [{"forma": "cone", "r": 4.2, "ang": 130.0, "aviso": 0.8, "depois": 0.9, "forca": "leve", "anim": "golpe"}]},
	"varrida": {"nome": "Varrida de Ferro", "fases": [1, 2, 3], "perto": true, "passos": [{"forma": "cone", "r": 5.0, "ang": 200.0, "aviso": 0.9, "depois": 0.25, "forca": "leve", "anim": "varrida"}, {"forma": "cone", "r": 4.2, "ang": 130.0, "aviso": 0.6, "depois": 1.0, "forca": "leve", "anim": "golpe", "dourado": true}]},
	"garra": {"nome": "Garra da Morte", "fases": [1, 2, 3], "passos": [{"forma": "linha", "r": 10.5, "larg": 2.6, "aviso": 0.95, "depois": 0.25, "forca": "leve", "x": 0.6, "parry": false, "puxa": true, "anim": "garra"}, {"forma": "cone", "r": 4.2, "ang": 140.0, "aviso": 0.75, "depois": 1.0, "forca": "leve", "anim": "golpe"}]},
	"obliterar": {"nome": "Obliterar", "fases": [1, 2, 3], "passos": [{"forma": "linha", "r": 8.5, "larg": 3.0, "aviso": 1.0, "depois": 1.6, "forca": "pesado", "anim": "esmaga", "dourado": true}]},
	"reino": {"nome": "Reino da Morte", "fases": [2, 3], "passos": [{"forma": "circulo", "r": 2.1, "aviso": 0.8, "depois": 0.1, "forca": "leve", "no_alvo": true, "parry": false, "multi": 7, "anim": "reino"}, {"forma": "circulo", "r": 2.1, "aviso": 0.7, "depois": 0.9, "forca": "leve", "no_alvo": true, "parry": false, "multi": 7, "anim": "reino"}]},
	"furia": {"nome": "Marcha dos Mortos", "fases": [3], "perto": true, "passos": [{"forma": "cone", "r": 4.4, "ang": 150.0, "aviso": 0.65, "depois": 0.1, "forca": "leve", "anim": "golpe", "mover": 1.5}, {"forma": "cone", "r": 5.0, "ang": 200.0, "aviso": 0.6, "depois": 0.1, "forca": "leve", "anim": "varrida", "mover": 1.5}, {"forma": "circulo", "r": 5.2, "aviso": 0.9, "depois": 1.6, "forca": "pesado", "anim": "esmaga", "dourado": true}]},
}

const KAELEN := {
	"arco_duplo": {"nome": "Corte em Arco Duplo", "fases": [1, 2], "passos": [{"forma": "cone", "r": 3.0, "ang": 130.0, "aviso": 0.7, "depois": 0.1, "forca": "leve", "anim": "corte"}, {"forma": "cone", "r": 3.0, "ang": 130.0, "aviso": 0.5, "depois": 0.8, "forca": "leve", "anim": "corte", "dourado": true}]},
	"avanco": {"nome": "Avanço Fantasma", "fases": [1, 2, 3], "passos": [{"forma": "linha", "r": 9.0, "larg": 1.4, "aviso": 0.8, "depois": 0.8, "forca": "leve", "mover": 8.5, "anim": "estocada"}]},
	"espelho": {"nome": "Postura de Espelho", "fases": [1], "espelho": 1.5, "passos": []},
	"quatro_tempos": {"nome": "Combo de 4 Tempos", "fases": [2], "passos": [{"forma": "linha", "r": 4.0, "larg": 1.1, "aviso": 0.55, "depois": 0.1, "forca": "leve", "anim": "estocada", "arma": "lanca_ferro"}, {"forma": "circulo", "r": 3.4, "aviso": 0.6, "depois": 0.1, "forca": "leve", "anim": "corte", "arma": "lanca_ferro"}, {"forma": "circulo", "r": 2.4, "aviso": 0.7, "depois": 0.1, "forca": "leve", "no_alvo": true, "salta": true, "anim": "pesado"}, {"forma": "linha", "r": 5.0, "larg": 1.4, "aviso": 0.6, "depois": 1.0, "forca": "leve", "mover": 4.0, "anim": "estocada", "dourado": true}]},
	"chuva": {"nome": "Chuva de Lâminas", "fases": [2], "passos": [{"forma": "proj", "r": 14.0, "aviso": 0.7, "depois": 0.0, "forca": "leve", "x": 0.6, "vel": 430.0, "anim": "corte"}, {"forma": "proj", "r": 14.0, "aviso": 0.3, "depois": 0.0, "forca": "leve", "x": 0.6, "vel": 430.0}, {"forma": "proj", "r": 14.0, "aviso": 0.3, "depois": 0.0, "forca": "leve", "x": 0.6, "vel": 430.0}, {"forma": "proj", "r": 14.0, "aviso": 0.3, "depois": 0.0, "forca": "leve", "x": 0.6, "vel": 430.0}, {"forma": "proj", "r": 14.0, "aviso": 0.3, "depois": 0.0, "forca": "leve", "x": 0.6, "vel": 430.0}, {"forma": "proj", "r": 14.0, "aviso": 0.3, "depois": 0.8, "forca": "leve", "x": 0.6, "vel": 430.0}]},
	"pulso": {"nome": "Pulso do Núcleo", "fases": [2], "passos": [{"forma": "circulo", "r": 9.0, "aviso": 2.0, "depois": 0.8, "forca": "pesado", "canal": true, "parry": false, "anim": "pesado"}]},
	"danca": {"nome": "Dança do Crepúsculo", "fases": [3], "passos": [{"forma": "cone", "r": 2.8, "ang": 140.0, "aviso": 0.5, "depois": 0.1, "forca": "leve", "tele": true, "anim": "corte"}, {"forma": "cone", "r": 2.8, "ang": 140.0, "aviso": 0.5, "depois": 0.1, "forca": "leve", "tele": true, "anim": "corte"}, {"forma": "cone", "r": 2.8, "ang": 140.0, "aviso": 0.5, "depois": 0.9, "forca": "leve", "tele": true, "anim": "corte", "dourado": true}]},
	"guilhotina": {"nome": "Guillotine", "fases": [3], "passos": [{"forma": "linha", "r": 6.5, "larg": 2.4, "aviso": 1.3, "depois": 1.4, "forca": "pesado", "anim": "pesado", "dourado": true, "quebra": true}]},
}


const CHEFES := {"kaelen": KAELEN, "mordekaiser": MORDEKAISER}


## Quantos monstros comuns podem atacar o mesmo jogador ao mesmo tempo.
static func atacantes(nivel: int) -> int:
	return 1 if nivel <= 12 else 2


static func tab(valores: Array, nivel: float) -> float:
	for i in MARCOS.size() - 1:
		if nivel <= MARCOS[i + 1]:
			var t: float = clampf((nivel - MARCOS[i]) / float(MARCOS[i + 1] - MARCOS[i]), 0.0, 1.0)
			return lerpf(valores[i], valores[i + 1], t)
	return valores[-1]


static func reducao(def: float) -> float:
	return 100.0 / (100.0 + maxf(def, 0.0))


static func visual_arma(it: Dictionary) -> String:
	if it.is_empty():
		return ""
	return "%s_%s" % [ARMAS[it.arma].spr, MATERIAIS[it.lamina].visual]


## Preço para redistribuir os atributos. A primeira vez é grátis, e antes do nível 10 também.
static func custo_respec(nivel: int, vezes: int) -> int:
	return 0 if vezes == 0 or nivel < 10 else 100 + nivel * 25


static func raridade(it: Dictionary) -> int:
	if it.tipo == "arma":
		return maxi(int(MATERIAIS[it.lamina].cor), maxi(int(MATERIAIS[it.nucleo].cor), int(MATERIAIS[it.cabo].cor)))
	return int(it.get("raridade", 0))


static func nome_item(it: Dictionary) -> String:
	match it.tipo:
		"arma":
			var sufixo: String = {"madeira": "de Madeira", "osso": "de Osso", "ferro": "de Ferro", "cristal": "do Eclipse"}[it.lamina]
			return "%s %s%s" % [ARMAS[it.arma].nome, sufixo, " +%d" % int(it.tempera) if int(it.tempera) > 0 else ""]
		"armadura":
			var peso: String = PESOS[it.peso].nome.to_lower()
			if it.peca in ["luvas", "botas"]:
				peso = {"leve": "leves", "media": "médias", "pesada": "pesadas"}[it.peso]
			return "%s %s Nv.%d" % [PECA_NOME[it.peca], peso, int(it.nivel)]
	return ACESSORIOS[it.passiva].nome


static func desc_item(it: Dictionary) -> String:
	var t: String = RARIDADES[raridade(it)] + "\n"
	match it.tipo:
		"arma":
			var a: Dictionary = ARMAS[it.arma]
			var esc: Array = MATERIAIS[it.nucleo].esc
			t += "Dano base: %d\n%s: escala %s   %s: escala %s\n" % [roundi(dano_arma(it)), a.esc[0], esc[0], a.esc[1], esc[1]]
			for k in [it.lamina, it.nucleo, it.cabo]:
				t += "- %s: %s\n" % [MATERIAIS[k].nome, MATERIAIS[k].desc]
		"armadura":
			t += "Defesa: %d\nEsquiva: %d de estamina com o peitoral\n" % [roundi(defesa_peca(it)), PESOS[it.peso].est]
			for k in it.bonus:
				t += "+%d %s\n" % [int(it.bonus[k]), k]
		"acessorio":
			t += ACESSORIOS[it.passiva].desc % valor_acessorio(it)
	return t.strip_edges()


static func valor_acessorio(it: Dictionary) -> int:
	return int(ACESSORIOS[it.passiva].v[mini(int(it.raridade), 4)])


static func dano_arma(it: Dictionary) -> float:
	return (10.0 + 2.2 * float(MATERIAIS[it.lamina].nivel)) * (1.0 + 0.06 * float(it.tempera))


static func defesa_peca(it: Dictionary) -> float:
	return (10.0 + 3.0 * float(it.nivel)) * float(PECAS[it.peca]) * float(PESOS[it.peso].def)


static func preco(it: Dictionary) -> int:
	return 8 + raridade(it) * 14 + int(it.get("nivel", MATERIAIS[it.lamina].nivel if it.tipo == "arma" else 1)) * 2


static func nova_arma(tipo: String, lamina := "madeira", nucleo := "nucleo_simples", cabo := "couro") -> Dictionary:
	return {"uid": novo_id(), "tipo": "arma", "arma": tipo, "lamina": lamina, "nucleo": nucleo, "cabo": cabo, "tempera": 0}


static func nova_armadura(peca: String, peso: String, nivel: int, rar := 0) -> Dictionary:
	var bonus := {}
	for i in rar:
		var k: String = ATRIB.pick_random()
		bonus[k] = int(bonus.get(k, 0)) + 2 + int(nivel / 6.0) + randi() % 2
	return {"uid": novo_id(), "tipo": "armadura", "peca": peca, "peso": peso, "nivel": nivel, "raridade": rar, "bonus": bonus}


static func novo_acessorio(passiva: String, rar: int) -> Dictionary:
	return {"uid": novo_id(), "tipo": "acessorio", "passiva": passiva, "raridade": rar}


static func novo_id() -> String:
	return "%d_%d" % [Time.get_unix_time_from_system(), randi()]


## Sorteia o que UM jogador ganha. Cada jogador sorteia o seu, então ninguém disputa item.
static func sortear(tipo: String, nivel: int, sorte: float) -> Dictionary:
	var chefe: bool = INIMIGOS[tipo].get("chefe", false)
	var r := {"mat": {}, "itens": [], "pocoes": {}, "ouro": int((4 + nivel * 1.6) * randf_range(0.8, 1.3) * (12.0 if chefe else 1.0))}
	var mult := 1.0 + sorte * 0.006
	r.mat["fragmento"] = 6 if chefe else (1 if randf() < 0.55 else 0)
	r.mat["minerio"] = 8 if chefe else (1 if randf() < 0.5 else 0)
	if tipo.begins_with("orc") and randf() < 0.22 * mult:
		r.mat["osso"] = 1
	if tipo.begins_with("orc") and randf() < 0.08 * mult:
		r.mat["tendao"] = 1
	if (tipo.begins_with("esq") or tipo.begins_with("alma")) and randf() < 0.22 * mult:
		r.mat["ferro"] = 1
	if tipo in ["orc_xama", "esq_mago", "alma_maga"] and randf() < 0.12 * mult:
		r.mat["nucleo_arcano"] = 1
	if tipo == "guardiao":
		r.mat["nucleo_furia"] = 1
		r.mat["osso"] = 3
	if tipo == "mordekaiser":
		r.mat["ferro"] = 4
		r.mat["nucleo_furia"] = 1
		r.mat["aegis"] = 1
	if randf() < 0.12:
		r.pocoes[POCOES.keys().pick_random()] = 1
	for i in (2 if chefe else 1):
		if randf() < (1.0 if chefe else 0.13 * mult):
			var rar := 0
			while rar < 4 and randf() < (0.55 if chefe else 0.3) * mult:
				rar += 1
			if randf() < 0.2:
				r.itens.append(novo_acessorio(["parry_est", "crit", "regen", "vida"].pick_random(), rar))
			else:
				r.itens.append(nova_armadura(PECAS.keys().pick_random(), PESOS.keys().pick_random(), nivel, rar))
	for k in r.mat.keys():
		if int(r.mat[k]) <= 0:
			r.mat.erase(k)
	return r
