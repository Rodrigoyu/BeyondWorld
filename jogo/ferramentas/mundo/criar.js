// Monta a arte do mundo e do chefe Mordekaiser a partir dos pacotes originais.
// Uso: node jogo/ferramentas/mundo/criar.js   (grava em assets/mundo e assets/chefe)
const fs = require('fs'), path = require('path'), ler = require('./ler.js'), Img = require('../personagens/png.js');
const raiz = path.join(__dirname, '../../..'), arte = path.join(raiz, 'jogo/arte-original');
const PC = arte + '/Pixel Crawler - Free Pack (Exterior 0.1)/Pixel Crawler - Free Pack/Environment/';
const FD = arte + '/FantasyDungeon_v1.4_PNG_Godot_GameMaker/tileset/', CAT = arte + '/RF_Catacombs_v1.0/', BOSS = raiz + '/Dreadnought_Mordekaiser_1.0/';
const mem = {}, abrir = f => mem[f] || (mem[f] = ler(f));

const hsl = ([r, g, b]) => { r /= 255; g /= 255; b /= 255; const M = Math.max(r, g, b), m = Math.min(r, g, b), l = (M + m) / 2, d = M - m; if (!d) return [0, 0, l]; const h = M === r ? (g - b) / d % 6 : M === g ? (b - r) / d + 2 : (r - g) / d + 4; return [(h * 60 + 360) % 360, d / (1 - Math.abs(2 * l - 1)), l]; };
const rgb = (h, s, l) => { h = (h % 360 + 360) % 360; s = Math.min(1, s); l = Math.min(1, l); const c = (1 - Math.abs(2 * l - 1)) * s, x = c * (1 - Math.abs(h / 60 % 2 - 1)), m = l - c / 2, q = [[c, x, 0], [x, c, 0], [0, c, x], [0, x, c], [x, 0, c], [c, 0, x]][h / 60 | 0]; return q.map(v => Math.round((v + m) * 255)); };
function corte(f, x, y, w, h) { const o = abrir(f), n = new Img(w, h); for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) n.set(i, j, o.get(x + i, y + j)); return n; }
function pintar(o, f) { const n = new Img(o.w, o.h); for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) { const c = o.get(x, y); if (c[3] > 20) n.set(x, y, [...f(hsl(c), c, x, y), c[3]]); } return n; }
// troca só as cores entre h0 e h1 (as folhas) pelo tom novo; "gira" dá variação de tom entre sombra e luz
const folha = (o, h0, h1, tom, sat = 1, luz = 1, gira = 25) => pintar(o, ([h, s, l], c) => h >= h0 && h <= h1 && s > .12 ? rgb(tom + (l - .35) * gira * 2, Math.max(s * sat, .3), l * luz) : c);
const tudo = (o, tom, sat, luz = 1) => pintar(o, ([, , l]) => rgb(tom, sat, l * luz));
const claro = (o, k, dh = 0) => pintar(o, ([h, s, l]) => rgb(h + dh, s, Math.min(.95, l * k + .02)));
function reduzir(o, k) { const w = Math.ceil(o.w / k), h = Math.ceil(o.h / k), n = new Img(w, h); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { let s = [0, 0, 0], a = 0, t = 0; for (let j = 0; j < k; j++) for (let i = 0; i < k; i++) { const c = o.get(x * k + i, y * k + j); t++; if (c[3] > 60) { a++; for (let q = 0; q < 3; q++) s[q] += c[q]; } } if (a * 2 >= t) n.set(x, y, s.map(v => Math.round(v / a))); } return n; }
function aparar(o) { let x0 = o.w, y0 = o.h, x1 = 0, y1 = 0; for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) if (o.get(x, y)[3] > 20) { x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); } const n = new Img(x1 - x0 + 1, y1 - y0 + 1); for (let y = 0; y < n.h; y++) for (let x = 0; x < n.w; x++) n.set(x, y, o.get(x + x0, y + y0)); return n; }

const P = {}; // nome -> imagem
const T = PC + 'Props/Static/Trees/', V = PC + 'Props/Static/Vegetation.png', R = PC + 'Props/Static/Rocks.png';
const a1 = i => aparar(corte(T + 'Model_01/Size_04.png', i % 4 * 80, (i / 4 | 0) * 128, 80, 128));
const pinho = (i, t = 4) => t === 4 ? aparar(corte(T + 'Model_02/Size_04.png', i % 2 * 64, (i / 2 | 0) * 112, 64, 112)) : aparar(corte(T + 'Model_02/Size_05.png', i % 2 * 96, (i / 2 | 0) * 160, 96, 160));
const alta = i => aparar(corte(T + 'Model_03/Size_04-export.png', i % 3 * 96, (i / 3 | 0) * 208, 96, 208));
// Floresta Lunar: copas ciano, violeta e rosa
[[185, 'ciano'], [268, 'violeta'], [318, 'rosa']].forEach(([t, n]) => { P['a_copa_' + n] = folha(a1(0), 50, 175, t, .85, 1.02); P['a_pinho_' + n] = folha(pinho(0), 90, 215, t, .9, 1.25); });
P.a_gigante = folha(pinho(1, 5), 90, 215, 196, 1, 1.25); P.a_gigante2 = folha(pinho(1, 5), 90, 215, 275, .9, 1.25);
// Mata Rubra: copas vermelhas, brancas e douradas com raízes aéreas
[[352, 'rubra'], [30, 'ouro'], [325, 'vinho']].forEach(([t, n]) => { P['b_alta_' + n] = folha(alta(0), 48, 175, t, 1.5, 1.15); P['b_copa_' + n] = folha(a1(0), 50, 175, t, 1, 1); });
// Ruínas: árvores mortas arroxeadas e congeladas
P.c_seca = pintar(a1(2), ([h, s, l]) => rgb(262, .28, l * 1.1)); P.c_gelo = pintar(a1(3), ([h, s, l], c) => h > 150 && h < 260 ? rgb(285 - (l - .5) * 40, .7, l) : rgb(262, .25, l)); P.c_pinho = pintar(aparar(corte(T + 'Model_02/Size_04.png', 128, 0, 64, 112)), ([h, s, l]) => rgb(270, .25, l * 1.3));
// Reino da Morte: troncos negros com brilho esverdeado
P.d_seca = pintar(a1(2), ([h, s, l]) => rgb(172, l > .4 ? .5 : .25, l * .72)); P.d_pinho = pintar(aparar(corte(T + 'Model_02/Size_04.png', 128, 0, 64, 112)), ([h, s, l]) => rgb(175, .3, l * .9));
// arbustos
[['a_moita', 192], ['a_moita2', 285], ['b_moita', 8], ['b_moita2', 40], ['c_moita', 262], ['d_moita', 172]].forEach(([n, t]) => P[n] = folha(corte(V, 2, 99, 43, 43), 50, 180, t, .9, n[0] === 'd' ? .6 : 1));
// rochas
[['a', 215, .22, .9], ['b', 14, .38, .85], ['c', 258, .2, .95], ['d', 185, .16, .5]].forEach(([n, t, s, l]) => { P[n + '_rocha'] = tudo(corte(R, 98, 19, 28, 43), t, s, l); P[n + '_rocha2'] = tudo(corte(R, 131, 19, 26, 27), t, s, l); P[n + '_pedra'] = tudo(corte(R, 144, 51, 15, 10), t, s, l); });
// cristais: do paredão de cristal (grandes) e da folha de rochas (pequenos)
{
	const o = abrir(FD + 'crystal_wall.png'), so = new Img(128, 128);
	for (let y = 2; y < 126; y++) for (let x = 2; x < 126; x++) { const c = o.get(x, y), [h, s, l] = hsl(c); if (h > 190 && h < 235 && s > .42 && l > .16) so.set(x, y, c); }
	// tira pontos soltos, preenche buracos e contorna
	const viz = (m, x, y) => { let n = 0; for (let j = -1; j < 2; j++) for (let i = -1; i < 2; i++) if ((i || j) && m.get(x + i, y + j)[3]) n++; return n; };
	let m = so; for (let v = 0; v < 3; v++) { const k = new Img(128, 128); for (let y = 0; y < 128; y++) for (let x = 0; x < 128; x++) { const n = viz(m, x, y), c = m.get(x, y); if (c[3] ? n > 3 : n > 5) k.set(x, y, c[3] ? c : [28, 70, 150]); } m = k; }
	const cont = (q) => { const k = new Img(q.w + 2, q.h + 2); k.put(q, 1, 1); for (let y = 0; y < k.h; y++) for (let x = 0; x < k.w; x++) if (!k.get(x, y)[3] && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([i, j]) => q.get(x - 1 + i, y - 1 + j)[3])) k.set(x, y, [10, 18, 48]); return k; };
	const lado = (x0, x1) => { const n = new Img(x1 - x0, 128); for (let y = 0; y < 128; y++) for (let x = x0; x < x1; x++) n.set(x - x0, y, m.get(x, y)); return reduzirMaior(n); };
	const esq = cont(lado(0, 60)), dir = cont(lado(60, 128)), p1 = corte(R, 146, 279, 12, 25), p2 = corte(R, 179, 289, 10, 15);
	const grupo = new Img(30, 27); grupo.put(p2, 0, 11); grupo.put(p2, 19, 12); grupo.put(p1, 8, 1);
	[['a', 190], ['b', 38], ['c', 280], ['d', 168]].forEach(([n, t]) => { const f = q => pintar(q, ([h, s, l]) => rgb(t + (l - .5) * 40, Math.min(1, s * 1.05), l * 1.08)); P[n + '_cristal'] = f(esq); P[n + '_cristal2'] = f(dir); P[n + '_cristais'] = aparar(f(grupo)); });
}
function reduzirMaior(o) { // só o maior pedaço ligado
	const v = new Uint8Array(o.w * o.h); let melhor = []; for (let i = 0; i < v.length; i++) { if (v[i] || !o.d[i * 4 + 3]) continue; const a = [i], g = []; v[i] = 1; while (a.length) { const k = a.pop(); g.push(k); const x = k % o.w, y = k / o.w | 0; for (const [q, w] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + q, Y = y + w, K = Y * o.w + X; if (X >= 0 && Y >= 0 && X < o.w && Y < o.h && !v[K] && o.d[K * 4 + 3]) { v[K] = 1; a.push(K); } } } if (g.length > melhor.length) melhor = g; }
	const n = new Img(o.w, o.h); for (const k of melhor) n.set(k % o.w, k / o.w | 0, o.get(k % o.w, k / o.w | 0)); return aparar(n);
}
// cogumelos gigantes
{ const c = reduzir(corte(FD + 'environment/props.png', 125, 737, 134, 145), 3); [['a', 188], ['a2', 300], ['b', 28], ['c', 265], ['d', 165]].forEach(([n, t]) => { const q = pintar(c, ([h, s, l], k) => (h < 25 || h > 340) && s > .5 ? rgb(t, Math.min(1, s * .95), l * 1.1) : k); P[n.length > 1 ? 'a_cogumelo2' : n + '_cogumelo'] = aparar(q); }); }
// plantinhas do chão
const PL = { fol: [64, 144, 16, 16], grande: [80, 147, 31, 25], taboa: [112, 166, 32, 26], samambaia: [98, 176, 14, 16], tufo: [32, 144, 16, 16], trevo: [0, 176, 16, 16] };
[['a', 178], ['b', 48], ['c', 255], ['d', 170]].forEach(([n, t]) => { for (const k in PL) P[n + '_p_' + k] = aparar(folha(corte(V, ...PL[k]), 40, 180, t, n === 'c' || n === 'd' ? .55 : .95, n === 'd' ? .6 : 1.1, 40)); });
[[195, 160, 12, 32], [211, 164, 12, 28], [228, 175, 10, 17]].forEach((q, i) => { const o = aparar(corte(V, ...q)); P['a_flor' + i] = folha(o, 60, 170, 175); P['b_flor' + i] = pintar(o, ([h, s, l], c) => h > 260 ? rgb(16 + l * 40, 1, l * 1.05) : rgb(52, .7, l)); P['c_flor' + i] = pintar(o, ([h, s, l]) => h > 260 ? rgb(225, .85, l * 1.15) : rgb(258, .4, l)); });
P.b_folhas = aparar(corte(V, 64, 352, 64, 16)); P.a_ovo = aparar(corte(V, 17, 350, 14, 17)); P.b_ovo = aparar(corte(V, 1, 350, 14, 17));
for (let i = 0; i < 4; i++) P['margarida' + i] = aparar(corte(V, 48 + i * 16, 384, 16, 16));
// ruínas e catacumbas
const D = CAT + 'decorative.png', velho = (q, k = 1.75, dh = 0) => claro(corte(D, ...q), k, dh);
P.tocha = velho([1, 20, 13, 44], 1.4); P.pilar_bacia = velho([17, 16, 14, 48], 1.5); P.pilar_quebrado = velho([33, 36, 13, 28], 1.5); P.pilar = velho([65, 16, 13, 48], 1.5);
P.tumulo = velho([5, 101, 37, 27], 2.1); P.tumulo_quebrado = velho([5, 69, 37, 27], 2.1); P.lapide = velho([87, 69, 18, 43], 2.1); P.lapide_quebrada = velho([87, 122, 18, 38], 2.1);
P.vaso = velho([144, 124, 16, 20], 1.7); P.vaso_verde = velho([144, 172, 16, 20], 1.7);
P.caveiras = reduzir(corte(FD + 'environment/props.png', 364, 425, 252, 197), 7); P.ossos = reduzir(corte(FD + 'environment/props2b.png', 217, 704, 187, 99), 6); P.coluna_caida = reduzir(corte(FD + 'environment/props2b.png', 439, 656, 157, 164), 4); P.tesouro = reduzir(corte(FD + 'environment/props2b.png', 639, 397, 275, 144), 6);
// acampamento
const f1 = FD + 'environment/props.png', f2 = FD + 'environment/props2.png', f3 = FD + 'environment/props2b.png';
P.bau = reduzir(corte(f1, 97, 115, 212, 197), 7); P.barril = reduzir(corte(f1, 436, 76, 180, 236), 7); P.caixa = reduzir(corte(f1, 731, 108, 175, 212), 7); P.jarro = reduzir(corte(f1, 727, 435, 181, 187), 7);
P.armas = reduzir(corte(f2, 398, 94, 225, 251), 7); P.pocoes = reduzir(corte(f2, 718, 112, 217, 238), 7); P.lanterna = reduzir(corte(f2, 396, 729, 109, 207), 7); P.saco = reduzir(corte(f2, 103, 733, 184, 190), 7); P.livros = reduzir(corte(f2, 74, 72, 254, 282), 7); P.alquimia = reduzir(corte(f3, 636, 101, 267, 188), 6);
P.bigorna = reduzir(corte(f2, 69, 509, 225, 151), 7); P.cama = reduzir(corte(f3, 340, 396, 269, 144), 6);
// casas: parede de reboco embaixo do telhado
{
	const F = PC + 'Structures/Buildings/', par = (x, w) => corte(F + 'Walls.png', x, 185, w, 54);
	const casa = (rx, parede, tom) => { const tel = corte(F + 'Roofs.png', rx, 6, 128, 89), n = new Img(128, 132); for (let x = 16; x < 112; x++) { let topo = 0; while (topo < 89 && !tel.get(x, topo)[3]) topo++; for (let y = topo + 4; y < 130; y++) n.set(x, y, parede.get(x % parede.w, ((y - 130) % 54 + 54) % 54)); } const t = tom === null ? tel : pintar(tel, ([h, s, l]) => rgb(tom, .55, l)); n.put(t, 0, 0);
		n.put(corte(F + 'Props.png', 64, 19, 33, 46), 48, 86); n.put(corte(F + 'Props.png', 70, 64, 24, 32), 21, 92); n.put(corte(F + 'Props.png', 70, 64, 24, 32), 84, 92); return n; };
	P.casa1 = casa(128, par(480, 48), null); P.casa2 = casa(128, par(480, 48), 282); P.casa3 = casa(0, par(0, 48), 210);
}
// ---------------------------------------------------------------- folha única
const nomes = Object.keys(P).sort((a, b) => P[b].h - P[a].h), L = 1536, mapa = {}; let x = 0, y = 0, alt = 0;
for (const n of nomes) { const o = P[n]; if (x + o.w + 2 > L) { x = 0; y += alt + 2; alt = 0; } mapa[n] = [x, y, o.w, o.h]; x += o.w + 2; alt = Math.max(alt, o.h); }
const folhaFinal = new Img(L, y + alt); for (const n of nomes) folhaFinal.put(P[n], mapa[n][0], mapa[n][1]);
folhaFinal.save(raiz + '/assets/mundo/mundo.png'); fs.writeFileSync(raiz + '/assets/mundo/mundo.json', JSON.stringify(mapa));
// texturas do chão (sem a moldura escura das peças)
for (const [n, f, m] of [['piso_laje', 'floor_light', 3], ['piso_osso', 'bone_floor', 4], ['piso_caverna', 'cave_floor', 4], ['piso_musgo', 'floor_mossy', 3], ['piso_tabua', 'floor_plank', 3]]) corte(FD + f + '.png', m, m, 128 - m * 2, 128 - m * 2).save(raiz + `/assets/mundo/${n}.png`);
console.log(nomes.length, 'peças', L, y + alt);
// ---------------------------------------------------------------- chefe
const ANIM = { parado: ['Idle', 0, 11], correr: ['Run', 0, 14], golpe: ['Attack 1', 3, 15], varrida: ['Attack 2', 3, 15], garra: ['Spell Deaths Grasp', 5, 16], esmaga: ['Spell Obliterate', 10, 11, 'Spell Obliterate to Idle'], reino: ['Spell Realm of Death', 2, 7, 'Spell Realm of Death to Idle'], provoca: ['Taunt', 0, 22] };
fs.mkdirSync(raiz + '/assets/chefe', { recursive: true }); const info = {};
for (const n in ANIM) {
	const [pasta, acerto, q, depois] = ANIM[n], arqs = []; for (let i = 1; i <= q; i++) arqs.push(`${BOSS}${pasta}/${i}.png`);
	if (depois) { const m = fs.readdirSync(BOSS + depois).filter(f => f.endsWith('.png')).length; for (let i = 1; i <= m; i++) arqs.push(`${BOSS}${depois}/${i}.png`); }
	const qs = arqs.map(ler); let x0 = 512, y0 = 512, x1 = 0, y1 = 0; for (const o of qs) for (let y = 0; y < 512; y++) for (let x = 0; x < 512; x++) if (o.d[(y * 512 + x) * 4 + 3] > 40) { x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
	const w = x1 - x0 + 3, h = y1 - y0 + 3, col = Math.min(qs.length, Math.floor(2048 / w)), s = new Img(col * w, Math.ceil(qs.length / col) * h);
	qs.forEach((o, i) => { const X = i % col * w, Y = (i / col | 0) * h, lim = (x, y) => x >= 0 && y >= 0 && x < 512 && y < 512 && o.d[(y * 512 + x) * 4 + 3] > 40;
		for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const a = x + x0 - 1, b = y + y0 - 1;
			if (lim(a, b)) { const c = o.get(a, b), [H, S, B] = hsl(c); const teal = H > 160 && H < 215 && S > .25; s.set(X + x, Y + y, rgb(teal ? 172 : H, teal ? Math.min(1, S * 1.6) : S * 1.1, Math.min(.92, Math.pow(B, .72) * (teal ? 1.15 : 1)))); }
			else if (lim(a + 1, b) || lim(a - 1, b) || lim(a, b + 1) || lim(a, b - 1)) s.set(X + x, Y + y, [6, 10, 18]); } });
	s.save(`${raiz}/assets/chefe/mordekaiser_${n}.png`); info[n] = { w, h, col, n: qs.length, acerto, ox: x0 - 1 - 246 - (n === 'golpe' ? 32 : n === 'varrida' ? 24 : 0), oy: y0 - 1 - 300 };
}
fs.writeFileSync(raiz + '/assets/chefe/mordekaiser.json', JSON.stringify(info)); console.log(JSON.stringify(info));
