// Gera a fonte em pixel art do jogo (letras de 5x7, com acentos do português).
// Uso: node jogo/ferramentas/interface/fonte.js   (grava assets/fontes/pixel.fnt e pixel.png)
// O tamanho natural é 12. Use múltiplos para ficar nítida: 12, 24, 36, 48...
const fs = require('fs'), path = require('path'), Img = require('../personagens/png.js');
const saida = path.join(__dirname, '../../../assets/fontes/'); fs.mkdirSync(saida, { recursive: true });
// cada número é uma linha da letra, de cima para baixo, com 5 pontos (16 8 4 2 1); a 8ª e a 9ª linhas descem da base
const L = `A 0E 11 11 1F 11 11 11|B 1E 11 11 1E 11 11 1E|C 0E 11 10 10 10 11 0E|D 1E 11 11 11 11 11 1E|E 1F 10 10 1E 10 10 1F|F 1F 10 10 1E 10 10 10|G 0E 11 10 17 11 11 0E|H 11 11 11 1F 11 11 11|I 0E 04 04 04 04 04 0E|J 07 02 02 02 02 12 0C|K 11 12 14 18 14 12 11|L 10 10 10 10 10 10 1F|M 11 1B 15 15 11 11 11|N 11 19 15 13 11 11 11|O 0E 11 11 11 11 11 0E|P 1E 11 11 1E 10 10 10|Q 0E 11 11 11 15 12 0D|R 1E 11 11 1E 14 12 11|S 0F 10 10 0E 01 01 1E|T 1F 04 04 04 04 04 04|U 11 11 11 11 11 11 0E|V 11 11 11 11 11 0A 04|W 11 11 11 15 15 1B 11|X 11 11 0A 04 0A 11 11|Y 11 11 0A 04 04 04 04|Z 1F 01 02 04 08 10 1F
a 00 00 0E 01 0F 11 0F|b 10 10 1E 11 11 11 1E|c 00 00 0E 11 10 11 0E|d 01 01 0F 11 11 11 0F|e 00 00 0E 11 1F 10 0E|f 06 08 1C 08 08 08 08|g 00 00 0F 11 11 11 0F 01 0E|h 10 10 1E 11 11 11 11|i 04 00 04 04 04 04 04|j 02 00 02 02 02 02 02 12 0C|k 10 10 12 14 18 14 12|l 08 08 08 08 08 08 04|m 00 00 1A 15 15 15 15|n 00 00 1E 11 11 11 11|o 00 00 0E 11 11 11 0E|p 00 00 1E 11 11 11 1E 10 10|q 00 00 0F 11 11 11 0F 01 01|r 00 00 16 18 10 10 10|s 00 00 0F 10 0E 01 1E|t 08 08 1C 08 08 08 06|u 00 00 11 11 11 11 0F|v 00 00 11 11 11 0A 04|w 00 00 11 11 15 15 0A|x 00 00 11 0A 04 0A 11|y 00 00 11 11 11 11 0F 01 0E|z 00 00 1F 02 04 08 1F
0 0E 11 13 15 19 11 0E|1 04 0C 04 04 04 04 0E|2 0E 11 01 06 08 10 1F|3 1E 01 01 0E 01 01 1E|4 02 06 0A 12 1F 02 02|5 1F 10 1E 01 01 11 0E|6 06 08 10 1E 11 11 0E|7 1F 01 02 04 08 08 08|8 0E 11 11 0E 11 11 0E|9 0E 11 11 0F 01 02 0C
. 00 00 00 00 00 00 04|, 00 00 00 00 00 04 04 08|: 00 00 04 00 00 00 04|; 00 00 04 00 00 04 04 08|! 04 04 04 04 04 00 04|? 0E 11 01 02 04 00 04|' 04 04 08|" 0A 0A|- 00 00 00 0E|– 00 00 00 1F|+ 00 04 04 1F 04 04|/ 01 01 02 04 08 10 10|( 02 04 08 08 08 04 02|) 08 04 02 02 02 04 08|[ 0E 08 08 08 08 08 0E|] 0E 02 02 02 02 02 0E|% 19 19 02 04 08 13 13|* 00 0A 04 1F 04 0A|_ 00 00 00 00 00 00 00 1F|< 02 04 08 10 08 04 02|> 08 04 02 01 02 04 08|= 00 00 1F 00 1F|# 0A 0A 1F 0A 1F 0A 0A|@ 0E 11 17 15 17 10 0E|& 0C 12 14 08 15 12 0D|• 00 00 00 0E 0E 0E|$ 04 0F 14 0E 05 1E 04`;
const G = {}; for (const q of L.split(/[|\n]/)) G[q[0]] = q.slice(2).split(' ').map(v => parseInt(v, 16));
const ACENTO = { '\u0301': [2, 4], '\u0300': [8, 4], '\u0302': [4, 10], '\u0303': [13, 22], '\u0308': [0, 10] };
const TOPO = 3, ALTO = 12, glifos = []; // 3 linhas de acento + 7 da letra + 2 abaixo da base
const add = (c, linhas) => glifos.push([c, linhas]);
add(' ', Array(ALTO).fill(0));
for (const c in G) { const l = Array(ALTO).fill(0); G[c].forEach((v, i) => l[TOPO + i] = v); add(c, l); }
for (const c of 'áàâãäéèêëíìîïóòôõöúùûüñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÑ') {
	const [b, m] = c.normalize('NFD'), minus = b === b.toLowerCase(), l = Array(ALTO).fill(0);
	G[b].forEach((v, i) => l[TOPO + i] = b === 'i' && i < 2 ? 0 : v);
	const t = minus ? TOPO - 1 : 0; ACENTO[m].forEach((v, i) => l[t + i] |= v); add(c, l);
}
for (const [c, b] of [['ç', 'c'], ['Ç', 'C']]) { const l = Array(ALTO).fill(0); G[b].forEach((v, i) => l[TOPO + i] = v); l[TOPO + 7] = 4; l[TOPO + 8] = 12; add(c, l); }
const COL = 16, img = new Img(COL * 7, Math.ceil(glifos.length / COL) * (ALTO + 1)), linhas = [];
glifos.forEach(([c, l], i) => {
	const X = i % COL * 7, Y = (i / COL | 0) * (ALTO + 1), uso = l.reduce((a, b) => a | b, 0);
	let e = 0, d = 4; if (uso) { while (!(uso & 16 >> e)) e++; while (!(uso & 16 >> d)) d--; } else d = 2;
	for (let y = 0; y < ALTO; y++) for (let x = e; x <= d; x++) if (l[y] & 16 >> x) img.set(X + x - e, Y + y, [255, 255, 255, 255]);
	linhas.push(`char id=${c.codePointAt(0)} x=${X} y=${Y} width=${d - e + 1} height=${ALTO} xoffset=0 yoffset=0 xadvance=${d - e + 2} page=0 chnl=15`);
});
img.save(saida + 'pixel.png');
fs.writeFileSync(saida + 'pixel.fnt', `info face="RPG Pixel" size=${ALTO} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0 outline=0
common lineHeight=${ALTO} base=${TOPO + 7} scaleW=${img.w} scaleH=${img.h} pages=1 packed=0 alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0
page id=0 file="pixel.png"
chars count=${linhas.length}
${linhas.join('\n')}
`);
