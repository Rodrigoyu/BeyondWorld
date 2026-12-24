// Controles: teclado, mouse e toque.
let keys = {};
const mouse = { x: 0, y: 0, left: 0, right: 0 };
let usingMouse = true; // falso quando se joga só com o teclado (J e K)
let isTouch = matchMedia('(pointer: coarse)').matches;
let stick = null;
let stickPointerId = null;
const heldButtons = {};

function clearInput() {
  keys = {};
  mouse.left = 0;
  mouse.right = 0;
  stick = null;
  stickPointerId = null;
  for (const id in heldButtons) delete heldButtons[id];
}

function readMouse(event) {
  usingMouse = true;
  mouse.x = event.clientX;
  mouse.y = event.clientY;
  mouse.left = event.buttons & 1;
  mouse.right = event.buttons & 2;
}

canvas.onpointerdown = event => {
  unlockAudio();
  if (state !== 'play' || !player) return;
  isTouch = event.pointerType === 'touch';

  const near = b => dist(event.clientX - b.x, event.clientY - b.y) < b.r + 8;
  if (near(PAUSE_BUTTON())) return showPause();
  if (!isTouch) return readMouse(event);

  const button = getTouchButtons().find(near);
  if (button) {
    if (button.id === 'attack') mouse.left = 1;
    if (button.id === 'magic') mouse.right = 1;
    if (button.id === 'dash') performDash();
    if (button.id === 'special') performSpecial();
    if (button.id === 'potion') usePotion();
    if (button.id === 'item') useItemSlot(button.index);
    heldButtons[event.pointerId] = button.id;
  } else if (stickPointerId === null) {
    stickPointerId = event.pointerId;
    stick = { ox: event.clientX, oy: event.clientY, x: event.clientX, y: event.clientY };
  }
};

onpointermove = event => {
  if (stick && event.pointerId === stickPointerId) {
    stick.x = event.clientX;
    stick.y = event.clientY;
  } else if (event.pointerType !== 'touch') {
    readMouse(event);
    if (state !== 'play') mouse.left = mouse.right = 0;
  }
};

onpointerup = onpointercancel = event => {
  if (event.pointerId === stickPointerId) {
    stick = null;
    stickPointerId = null;
  } else if (heldButtons[event.pointerId] === 'attack') {
    mouse.left = 0;
  } else if (heldButtons[event.pointerId] === 'magic') {
    mouse.right = 0;
  } else if (event.pointerType !== 'touch') {
    readMouse(event);
  }
  delete heldButtons[event.pointerId];
};

oncontextmenu = event => event.preventDefault();

onkeydown = event => {
  unlockAudio();
  const key = event.key.toLowerCase();

  if (key === 'escape' && !event.repeat) {
    if (state === 'play') showPause();
    else if (state === 'pause' || state === 'shop') closeOverlay();
    return;
  }
  if (overlayOpen()) {
    if (!event.repeat) pickOptionByKey(key);
    return;
  }
  if (state !== 'play') return;

  keys[key] = 1;
  if (key === 'j' || key === 'k') usingMouse = false;
  if (key === ' ' || key === 'shift') {
    event.preventDefault();
    if (!event.repeat) performDash();
  }
  if (key.startsWith('arrow')) event.preventDefault();
  if (event.repeat) return;
  if (key === 'q') useItemSlot(0);
  if (key === 'e') useItemSlot(1);
  if (key === 'f') usePotion();
  if (key === 'r') performSpecial();
  if (key === 'c') showAttributes();
};

onkeyup = event => {
  keys[event.key.toLowerCase()] = 0;
};

onresize = resizeCanvas;
onblur = clearInput;
// trocar de aba ou bloquear o celular pausa a partida
document.addEventListener('visibilitychange', () => {
  if (document.hidden && state === 'play') showPause();
});
