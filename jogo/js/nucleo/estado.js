// Estado que muda durante a partida. O que é gravado no navegador fica em salvamento.js.

// Telas: 'menu', 'play', 'pick' (escolha de prêmio), 'shop', 'pause' ou 'over'
let state = 'menu';
let gameTime = 0;

let viewW = 0;
let viewH = 0;
let zoom = 1;

let player = null;

// Sala atual
const HUB = -1;
const VILLAGE = -2;
let map = null;
let mapW = 0;
let mapH = 0;
let currentLab = HUB; // número do labirinto, HUB ou VILLAGE
let theme = null;
let flow = null;
let flowTimer = 0;
let explored = null;

// Andar atual
let floor = 1;
let floorThemes = []; // os labirintos sorteados para este andar
let bossLab = 0;
let clearedLabs = [];
let hintedLabs = []; // labirintos que o jogador já sabe que não têm o chefe

// O que existe na sala
let enemies = [];
let dormant = []; // monstros longe do jogador: não são atualizados nem desenhados
let allies = [];
let shots = [];
let zones = []; // ataques em área que avisam no chão antes de cair
let portals = [];
let chests = [];
let spikes = [];

// Sensação de impacto e avisos
let hitStop = 0;
let shake = 0;
let message = '';
let messageTimer = 0;

const inVillage = () => currentLab === VILLAGE;
const inMaze = () => currentLab >= 0;

function notify(text) {
  message = text;
  messageTimer = 3;
}
