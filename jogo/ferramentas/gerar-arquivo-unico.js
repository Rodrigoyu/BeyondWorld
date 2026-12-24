// Junta o jogo inteiro (código, estilo e imagens) em um só HTML, fácil de enviar para alguém.
// Uso: node ferramentas/gerar-arquivo-unico.js
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const OUT = path.join(ROOT, 'versao-para-enviar', 'A Torre dos Labirintos.html');
const read = file => fs.readFileSync(path.join(ROOT, file), 'utf8');

const embedded = {};
(function collect(dir) {
  for (const entry of fs.readdirSync(path.join(ROOT, 'assets', dir), { withFileTypes: true })) {
    const rel = path.posix.join(dir, entry.name);
    if (entry.isDirectory()) collect(rel);
    else if (rel.endsWith('.webp')) {
      const data = fs.readFileSync(path.join(ROOT, 'assets', rel)).toString('base64');
      embedded[rel.slice(0, -5)] = `data:image/webp;base64,${data}`;
    }
  }
})('');

const html = read('index.html')
  .replace('<link rel="stylesheet" href="css/estilo.css">', () => `<style>\n${read('css/estilo.css')}</style>`)
  .replace('  <!-- A ordem importa', () => `  <script>const EMBEDDED = ${JSON.stringify(embedded)};</script>\n  <!-- A ordem importa`)
  .replace(/<script src="([^"]+)"><\/script>/g, (_, src) => `<script>\n${read(src)}</script>`);

fs.mkdirSync(path.dirname(OUT), { recursive: true });
fs.writeFileSync(OUT, html);
console.log(`Pronto: ${path.relative(ROOT, OUT)} (${(html.length / 1048576).toFixed(1)} MB)`);
