// Monta a interface do jogo a partir da pasta "FREE VERSION" (janelas, botões, ícones) e dos ícones de itens.
// Uso: node jogo/ferramentas/interface/criar.js   (grava em assets/interface)
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process'), Img = require('../personagens/png.js');
const raiz = path.join(__dirname, '../../..'), FV = raiz + '/FREE VERSION/', IC = raiz + '/jogo/arte-original/FantasyDungeon_v1.4_PNG_Godot_GameMaker/icons/', saida = raiz + '/assets/interface/';
fs.mkdirSync(saida, { recursive: true });
const m1 = n => FV + 'Menu 1/PNG/' + fs.readdirSync(FV + 'Menu 1/PNG').find(f => f.startsWith('Menu-1-01_' + n) && f.endsWith('.png'));
const m2 = n => FV + 'Menu 2/PNG/' + fs.readdirSync(FV + 'Menu 2/PNG').find(f => f.startsWith('Menu-2-01_' + n) && f.endsWith('.png'));

// os PNGs do pacote são entrelaçados, então quem lê é o ffmpeg
const mem = {};
function ler(arq) {
	if (mem[arq]) return mem[arq];
	const b = fs.readFileSync(arq), o = new Img(b.readUInt32BE(16), b.readUInt32BE(20));
	o.d = execFileSync('ffmpeg', ['-v', 'error', '-i', arq, '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], { maxBuffer: 1e9 });
	return mem[arq] = o;
}

// diminui pela média da área, respeitando a transparência
function encolher(o, w, h) {
	const n = new Img(w, h);
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		let s = [0, 0, 0], a = 0, t = 0;
		for (let j = Math.floor(y * o.h / h); j < Math.max((y + 1) * o.h / h, 1); j++) for (let i = Math.floor(x * o.w / w); i < (x + 1) * o.w / w; i++) { const c = o.get(i, j); t++; a += c[3]; for (let q = 0; q < 3; q++) s[q] += c[q] * c[3]; }
		if (a > 0) n.set(x, y, [...s.map(v => Math.round(v / a)), Math.round(a / t)]);
	}
	return n;
}
// moldura que estica: guarda só os quatro cantos (c pixels cada) da peça reduzida k vezes
function moldura(nome, arq, k, c = 12) {
	const o = encolher(ler(arq), Math.round(ler(arq).w / k), Math.round(ler(arq).h / k)), n = new Img(c * 2, c * 2);
	for (let y = 0; y < c * 2; y++) for (let x = 0; x < c * 2; x++) { const p = o.get(x < c ? x : o.w - c * 2 + x, y < c ? y : o.h - c * 2 + y); n.set(x, y, [p[0], p[1], p[2], p[3] > 60 ? 255 : 0]); }
	n.save(saida + nome + '.png');
}
moldura('janela', m1('0033'), 7);
moldura('cartao', m1('0015'), 5);
moldura('botao', m1('0001'), 5);
moldura('vaga', m1('0002'), 5);
moldura('vaga_clara', m1('0010'), 3.5);
moldura('aba_ativa', m1('0042'), 5);
moldura('barra', m2('0002'), 1.8);
moldura('barra_fundo', m2('0010'), 1.8);

// ícones brancos do pacote: número da imagem -> nome no jogo
const ICONES = { 6: 'loja', 8: 'medalha', 11: 'caveira', 32: 'estrela', 36: 'mudo', 37: 'som', 43: 'mapa', 44: 'aviso', 47: 'ajuda', 48: 'grade', 50: 'mundo', 55: 'personagem', 57: 'grupo', 59: 'aberto', 60: 'trancado', 67: 'lixo', 68: 'sair', 70: 'opcoes', 74: 'ferramenta', 75: 'fechar', 76: 'mais', 82: 'casa', 84: 'voltar', 52: 'troca' };
const lista = fs.readdirSync(FV + 'Free icons').filter(f => f.endsWith('.png')).sort();
for (const i in ICONES) { const o = ler(FV + 'Free icons/' + lista[i]), k = 40 / Math.max(o.w, o.h), n = new Img(44, 44), p = encolher(o, Math.round(o.w * k), Math.round(o.h * k)); n.put(p, (44 - p.w) >> 1, (44 - p.h) >> 1); n.save(saida + 'ic_' + ICONES[i] + '.png'); }

// ícones de itens. O rosa-choque é um buraco que veio pintado no pacote
const ITENS = { cabeca: 'bread', parry_est: 'icons_keys_jewel_6', crit: 'icons_keys_jewel_7', vida: 'icons_keys_jewel_9', regen: 'icons_consum_10', mascara: 'icons_shields_11', hp: 'icons_potions_0', mp: 'icons_potions_1', est: 'icons_potions_3',
	madeira: 'icons_consum_7', osso: 'icons_consum_12', ferro: 'icons_consum_8', cristal: 'icons_gems_14', nucleo_simples: 'icons_gems_12', nucleo_furia: 'icons_gems_0', nucleo_arcano: 'icons_gems_1', coracao: 'icons_gems_4', couro: 'icons_consum_10', tendao: 'icons_consum_11', aegis: 'icons_shields_9', fio_sombra: 'spell_holy_dark_7', minerio: 'icons_gems_15', fragmento: 'icons_consum_14', ouro: 'icons_gems_6' };
for (const k in ITENS) { const o = ler(IC + ITENS[k] + '.png'); for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) { const c = o.get(x, y); if (c[0] > 120 && c[2] > 90 && c[1] < 60 && c[0] - c[1] > 100 && k !== 'fio_sombra' && k !== 'coracao') o.set(x, y, [0, 0, 0, 0]); } o.save(saida + 'item_' + k + '.png'); }
// peças que o pacote não tem: desenhadas aqui
const COR = { k: [24, 22, 34], a: [92, 100, 124], b: [140, 150, 176], c: [198, 208, 226], o: [214, 160, 60], O: [250, 214, 120], m: [104, 62, 38], n: [150, 94, 56], l: [196, 134, 84] };
const desenho = (nome, linhas) => { const n = new Img(16, 16); linhas.forEach((l, y) => [...l].forEach((c, x) => COR[c] && n.set(x, y, COR[c]))); n.save(saida + 'item_' + nome + '.png'); };
desenho('peito', ['................', '..kkkk....kkkk..', '.kOooakkkkaoOok.', '.kobbbakkabbbok.', 'kobccbbaabbccbok', 'kabbcbbbbbbcbbak', 'kaabbcbbbbcbbaak', '.kkabccbbccbakk.', '...kbccbbccbk...', '...kabcOOcbak...', '...kabbOObbak...', '...kaabbbbaak...', '...kmnnOOnnmk...', '...kabbaabbak...', '..kabbbakabbbk..', '..kkkkkk.kkkkk..']);
desenho('luvas', ['................', '....kk.kk.......', '...kbbkbbkkk....', '...kcbkcbkbbk...', '.k.kcbkcbkcbk...', 'kbkkcbkcbkcbk...', 'kcbkccbccbcbk...', 'kccbcccccccbk...', '.kccbccccccbk...', '..kcccccccbak...', '...kbccccbak....', '...kkkkkkkkk....', '...kOooOooOk....', '..kabcccccbak...', '..kabbbbbbbak...', '..kkkkkkkkkkk...']);
desenho('botas', ['................', '....kkkkkkk.....', '....kOoooOk.....', '....kmnnlnk.....', '....kmnnlnk.....', '....kmnnlnk.....', '....kmnnlnk.....', '....kOoooOk.....', '....kmnnllkk....', '....kmnnlllnkk..', '....kmnnnllllnk.', '....kmmnnnlllnk.', '....kOoooooooOk.', '....kkkkkkkkkkk.', '................', '................']);
