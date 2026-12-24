// Lê um PNG (8 bits, sem entrelaçar) para a mesma classe Img usada pelos personagens.
const z = require('zlib'), fs = require('fs'), Img = require('../personagens/png.js');
module.exports = function ler(arq) {
	const b = fs.readFileSync(arq);
	let p = 8, w, h, tipo, bits, pal, tr; const dados = [];
	while (p < b.length) {
		const n = b.readUInt32BE(p), t = b.toString('latin1', p + 4, p + 8), d = b.subarray(p + 8, p + 8 + n);
		if (t === 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); bits = d[8]; tipo = d[9]; if (d[12]) throw arq + ': entrelaçado'; }
		if (t === 'PLTE') pal = d; if (t === 'tRNS') tr = d; if (t === 'IDAT') dados.push(d);
		p += n + 12;
	}
	const canais = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[tipo], bpp = Math.max(1, canais * bits / 8), linha = Math.ceil(w * canais * bits / 8);
	const r = z.inflateSync(Buffer.concat(dados)), o = new Img(w, h); let ant = Buffer.alloc(linha);
	for (let y = 0; y < h; y++) {
		const f = r[y * (linha + 1)], l = Buffer.from(r.subarray(y * (linha + 1) + 1, (y + 1) * (linha + 1)));
		for (let i = 0; i < linha; i++) {
			const a = i >= bpp ? l[i - bpp] : 0, c = ant[i], e = i >= bpp ? ant[i - bpp] : 0;
			let v = 0;
			if (f === 1) v = a; else if (f === 2) v = c; else if (f === 3) v = (a + c) >> 1;
			else if (f === 4) { const q = a + c - e, x = Math.abs(q - a), s = Math.abs(q - c), u = Math.abs(q - e); v = x <= s && x <= u ? a : s <= u ? c : e; }
			l[i] = (l[i] + v) & 255;
		}
		ant = l;
		for (let x = 0; x < w; x++) {
			let c;
			if (tipo === 3) { const i = bits === 8 ? l[x] : (l[x * bits >> 3] >> (8 - bits - (x * bits & 7))) & ((1 << bits) - 1); c = [pal[i * 3], pal[i * 3 + 1], pal[i * 3 + 2], tr && i < tr.length ? tr[i] : 255]; }
			else if (tipo === 6) c = l.subarray(x * 4, x * 4 + 4); else if (tipo === 2) c = [...l.subarray(x * 3, x * 3 + 3), 255];
			else c = [l[x * canais], l[x * canais], l[x * canais], tipo === 4 ? l[x * 2 + 1] : 255];
			o.d.set(c, (y * w + x) * 4);
		}
	}
	return o;
};
