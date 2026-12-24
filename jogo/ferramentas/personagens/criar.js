// Monta os personagens do jogador a partir do pacote Pixel Crawler (Anokolisa).
// Uso: node criar.js   -> grava em assets/herois e assets/armas
const fs=require('fs'),path=require('path'),cp=require('child_process');
const ase=require('./ase.js'),Img=require('./png.js'),visuais=require('./visuais.js'),cabelos=require('./cabelos.js');
const RAIZ=path.join(__dirname,'..','..','..');
const PACOTE=path.join(RAIZ,'jogo','arte-original','Pixel Crawler - Free Pack (Exterior 0.1)','Pixel Crawler - Free Pack');
const CORPO=path.join(PACOTE,'Entities','Characters','Body_A','Animations');
const DEST=path.join(RAIZ,'assets','herois'),ARMAS=path.join(RAIZ,'assets','armas');
const DIRS=['Down','Side','Up'],NOMEDIR={Down:'baixo',Side:'lado',Up:'cima'};
// pasta, arquivo, papel de cada camada
const ANIMS={
 parado:['Idle_Base','Idle',['pernas','tronco','bracos','cabeca']],
 andar:['Walk_Base','Walk',{Side:['pernas','tronco','bracos','cabeca'],Down:['pernas','tronco','bracos','cabeca'],Up:['pernas','tronco','bracos','cabeca']}],
 correr:['Run_Base','Run',{Side:['pernas','tronco','cabeca','bracos'],Down:['pernas','tronco','bracos','cabeca'],Up:['pernas','tronco','bracos','cabeca']}],
 corte:['Slice_Base','Slice',['pernas','tronco','arma','bracos','efeito','cabeca']],
 estocada:['Pierce_Base','Pierce',['pernas','tronco','arma','bracos','cabeca']],
 pesado:['Crush_Base','Crush',['pernas','tronco','cabeca','arma','bracos']],
 atingido:['Hit_Base','Hit',['pernas','tronco','cabeca','bracos']],
 morrer:['Death_Base','Death',['pernas','tronco','cabeca','bracos']],
};
const hex=h=>[0,2,4].map(i=>parseInt(h.slice(i,i+2),16));
const TOM={d9a066:0,a26543:1,'763d2b':1,fac895:2};
const val=(c,x,y)=>{if(x<0||y<0||x>=c.w||y>=c.h)return null;const i=(y*c.w+x)*4;return c.px[i+3]?c.px.subarray(i,i+3).toString('hex'):null};
const pontos=c=>{const r=[];for(let y=0;y<c.h;y++)for(let x=0;x<c.w;x++){const k=val(c,x,y);if(k)r.push([x,y,k])}return r};
// distância andando por dentro da camada, a partir de uma ou mais origens
function dist(c,origens){const d=new Map(),q=[];const ps=pontos(c);if(!ps.length)return d;
 origens.forEach(([ox,oy],n)=>{let m=null,b=1e9;for(const p of ps){const e=(p[0]+c.x-ox)**2+(p[1]+c.y-oy)**2;if(e<b){b=e;m=p}}if(b<=30&&!d.has(m[0]+','+m[1])){d.set(m[0]+','+m[1],[0,n]);q.push(m)}});
 while(q.length){const p=q.shift(),[v,n]=d.get(p[0]+','+p[1]);for(let a=-1;a<2;a++)for(let b=-1;b<2;b++){const x=p[0]+a,y=p[1]+b,k=x+','+y;if(val(c,x,y)&&!d.has(k)){d.set(k,[v+1,n]);q.push([x,y])}}}
 return d}
const pinta=(im,c,x,y,cor)=>im.set(c.x+x,c.y+y,cor);
function ombros(t,dir){return dir==='Side'?[[t.x+2,t.y+1],[t.x+t.w-2,t.y+1]]:[[t.x,t.y+2],[t.x+t.w-1,t.y+2]]}
function analisaBracos(b,t,dir){const d=dist(b,ombros(t,dir)),max=[0,0];for(const[k,[v,n]]of d){const[x,y]=k.split(',').map(Number);if(TOM[val(b,x,y)]!==undefined)max[n]=Math.max(max[n],v)}return{d,max}}
function desenhaCabelo(im,cab,dir,g,v){const G=g.g,cor={h:hex(v.corCabelo[0]),s:hex(v.corCabelo[1]),l:hex(v.corCabelo[2])};const em=(x,y)=>G[y]&&G[y][x]&&G[y][x]!=='.';
 for(let y=-1;y<=G.length;y++)for(let x=-1;x<=18;x++){const X=cab.x+x-3,Y=cab.y+y+g.y;
  if(em(x,y))im.set(X,Y,cor[G[y][x]]);
  else if(em(x-1,y)||em(x+1,y)||em(x,y-1)||em(x,y+1)){const k=val(cab,x-3,y+g.y);let dentro=k&&k!=='000000';if(!dentro&&!k)im.set(X,Y,[0,0,0])}}}
function papeis(def,dir){return Array.isArray(def)?def:def[dir]}
function cabo(arma,anim,dir,bracos){ // de onde a mão segura e para onde a arma aponta
 const ps=pontos(arma),vert=arma.h>arma.w;const ini=vert?'y':'x',tam=vert?arma.h:arma.w,q=p=>vert?p[1]:p[0],o=p=>vert?p[0]:p[1];
 let frente; // true: ponta no fim (baixo/direita)
 if(anim==='estocada')frente=dir!=='Up';
 else{let a=0,b=0;for(const p of ps)q(p)<tam/2?a++:b++;frente=b>a}
 const perto=ps.filter(p=>frente?q(p)<6:q(p)>=tam-6).map(o).sort((a,b)=>a-b);const eixo=perto[perto.length>>1],l=frente?3:tam-4;
 return{x:arma.x+(vert?eixo:l),y:arma.y+(vert?l:eixo),ang:vert?(frente?180:0):(frente?90:270)}}
const ordem=Object.keys(ANIMS),LIN=ordem.length*3;
const dados={quadro:64,ms:100,linhas:{},maos:{}};
fs.mkdirSync(DEST,{recursive:true});fs.mkdirSync(ARMAS,{recursive:true});
for(const v of visuais){const tras=new Img(512,LIN*64),frente=new Img(512,LIN*64);
 ordem.forEach((an,ai)=>DIRS.forEach((dir,di)=>{const[pasta,arq,def]=ANIMS[an],pp=papeis(def,dir);let f=path.join(CORPO,pasta,`${arq}_${dir}.aseprite`);if(!fs.existsSync(f))f=f.replace('_Up','_Top');
  const a=ase(f),lin=ai*3+di;if(a.layers.length!==pp.length)throw Error(f+': camadas inesperadas');
  const chave=an+'_'+NOMEDIR[dir],maos=[];dados.linhas[chave]={linha:lin,quadros:a.frames.length};
  const corte=pp.includes('arma')?pp.indexOf('arma'):pp.indexOf('bracos');
  a.frames.forEach((fr,q)=>{const T=new Img(64,64),F=new Img(64,64),cel=n=>fr.cels.find(c=>pp[c.l]===n);
   const tr=cel('tronco'),cab=cel('cabeca'),br=cel('bracos'),cb=cabelos[v.cabelo][dir],A=analisaBracos(br,tr,dir);
   if(cb.tras)desenhaCabelo(T,{...cab,px:Buffer.alloc(cab.px.length)},dir,cb.tras,v);
   for(const c of [...fr.cels].sort((x,y)=>x.l-y.l)){const papel=pp[c.l],im=c.l<corte?T:F;
    if(papel==='arma'||papel==='efeito')continue;
    let D=null,mx=0;if(papel==='pernas'){D=dist(c,[[tr.x+tr.w/2,tr.y+tr.h-1]]);for(const[x,y,k]of pontos(c))if(TOM[k]!==undefined)mx=Math.max(mx,(D.get(x+','+y)||[0])[0])}
    for(const[x,y,k]of pontos(c)){const t=TOM[k];let cor;
     if(t===undefined){cor=hex(k);if(papel==='cabeca'&&cor[1]>cor[0]+20&&cor[1]>cor[2]+20)cor=hex(v.olhos)}
     else{let pal=v.pele;
      if(papel==='tronco'){pal=v.camisa;if(y>=c.h-2&&an!=='morrer'){cor=hex(v.faixa)}else if(dir==='Down'&&y<=1&&Math.abs(x-(c.w-1)/2)<1.6)pal=v.pele}
      if(papel==='pernas'){const d=(D.get(x+','+y)||[0])[0];pal=d>=mx-2?v.bota:d<=v.casaco&&v.casaco?v.camisa:v.calca}
      if(papel==='bracos'){const[d,n]=A.d.get(x+','+y)||[0,0];const mao=d>=A.max[n]-2;pal=mao?(v.luva||v.pele):(v.manga||d<=2)?v.camisa:v.pele}
      cor=cor||hex(pal[t])}
     pinta(im,c,x,y,cor)}
    if(papel==='cabeca')desenhaCabelo(im,c,dir,cb,v)}
   tras.put(T,q*64,lin*64);frente.put(F,q*64,lin*64);
   const ar=cel('arma');
   if(ar)maos.push(cabo(ar,an,dir,br));
   else{ // mão que segura a arma quando o pacote não mostra arma
    const alvo=dir==='Up'?1:0;let ms=[];for(const[k,[d,n]]of A.d){const[x,y]=k.split(',').map(Number),t=TOM[val(br,x,y)];if(n===alvo&&t!==undefined&&d>=A.max[n]-2)ms.push([br.x+x,br.y+y])}
    if(!ms.length)ms=[[br.x+(alvo?br.w-2:1),br.y+br.h-2]];
    maos.push({x:Math.round(ms.reduce((s,p)=>s+p[0],0)/ms.length),y:Math.round(ms.reduce((s,p)=>s+p[1],0)/ms.length),ang:dir==='Side'?(an==='correr'?250:115):dir==='Down'?205:25})}
  });dados.maos[chave]=maos.map(m=>[m.x,m.y,m.ang])}));
 tras.save(path.join(DEST,v.id+'_tras.png'));frente.save(path.join(DEST,v.id+'_frente.png'))}
dados.herois=visuais.filter(v=>!v.chefe).map(v=>({id:v.id,nome:v.nome}));
// ---- armas: recorte [x,y,w,h], cabo a partir de baixo, e onde termina a parte de metal
const LISTA={madeira:{arq:'Wood',l:192,a:112,itens:{espada:[3,6,10,41,4,31],adaga:[35,17,10,28,4,19],lanca:[68,3,8,45,14,15],machado:[48,18,16,28,5,10],martelo:[16,16,16,31,5,10],foice:[32,49,16,31,5,16],cajado:[99,21,11,40,12,8],arco:[52,48,10,32,16,32]}},
 osso:{arq:'Bone',l:224,a:144,itens:{espada:[0,1,16,47,4,0],adaga:[35,17,10,27,4,0],lanca:[67,2,10,46,14,0],machado:[48,17,16,30,5,0],cajado:[99,22,10,39,12,0],arco:[50,48,12,32,16,0]}}};
const le=(p,w,h)=>{const im=new Img(w,h);cp.execFileSync('ffmpeg',['-v','error','-i',p,'-f','rawvideo','-pix_fmt','rgba','-'],{maxBuffer:1e8}).copy(im.d);return im};
dados.armas={};
for(const[mat,m]of Object.entries(LISTA)){const im=le(path.join(PACOTE,'Weapons',m.arq,m.arq+'.png'),m.l,m.a);
 for(const[n,[x,y,w,h,g,metal]]of Object.entries(m.itens))for(const tipo of metal?[mat,'ferro']:[mat]){const o=new Img(w,h);
  for(let j=0;j<h;j++)for(let i=0;i<w;i++){let c=im.get(x+i,y+j);if(c[3]&&tipo==='ferro'&&j<metal){const b=(c[0]*.5+c[1]*.35+c[2]*.15);if(b>32){const t=Math.min(1,b/175);c=[Math.round(40+t*180),Math.round(48+t*184),Math.round(66+t*178),255]}}o.set(i,j,c)}
  o.save(path.join(ARMAS,n+'_'+tipo+'.png'));dados.armas[n+'_'+tipo]={cabo:[w/2,h-g]}}}
fs.writeFileSync(path.join(DEST,'herois.json'),JSON.stringify(dados));
console.log(visuais.length+' personagens, '+Object.keys(dados.armas).length+' armas');
