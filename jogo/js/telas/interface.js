// Peças usadas por todas as telas: janela por cima do jogo e lista de botões.
const iconTag = name => `<img class="icone" src="${assetUrl('icones/' + name)}" alt="">`;

function openOverlay(html, { wide = false } = {}) {
  clearInput();
  overlay.innerHTML = `<div class="${wide ? 'larga' : ''}">${html}</div>`;
  overlay.style.display = 'flex';
  overlay.scrollTop = 0;
}

function closeOverlay() {
  overlay.style.display = 'none';
  overlay.innerHTML = '';
  state = 'play';
}

const overlayOpen = () => overlay.style.display === 'flex';

// options: { title, desc, icon, html, tag, disabled }
function addOptions(options, onPick, { grid = false } = {}) {
  const box = document.createElement('div');
  box.className = grid ? 'opcoes grade' : 'opcoes';
  options.forEach((option, index) => {
    const btn = document.createElement('button');
    btn.disabled = !!option.disabled;
    btn.innerHTML = `
      ${option.html || (option.icon ? iconTag(option.icon) : '')}
      <div class="texto"><b>${option.title}</b>${option.desc ? `<span>${option.desc}</span>` : ''}</div>
      ${option.tag ? `<span class="etiqueta">${option.tag}</span>` : ''}`;
    btn.onclick = () => {
      unlockAudio();
      playSound('clique');
      onPick(index);
    };
    box.appendChild(btn);
  });
  overlay.firstElementChild.appendChild(box);
}

// Teclas 1 a 9 escolhem a opção correspondente
function pickOptionByKey(key) {
  const index = Number(key) - 1;
  const button = overlay.querySelectorAll('.opcoes button')[index];
  if (button && !button.disabled) button.click();
}
