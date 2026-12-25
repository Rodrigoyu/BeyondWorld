// Gera o ícone do BeyondWorld: icon.svg, assets/icones/app/*.png e beyondworld.ico
// Uso: node jogo/ferramentas/interface/icone.js
const fs=require('fs'),path=require('path');const {Tela,Img,hex}=require('./pixel.js');
const RAIZ=path.join(__dirname,'../../..'),DEST=RAIZ+'/assets/icones/app';fs.mkdirSync(DEST,{recursive:true});
const N=32,NEGRO='#0a0c14';
// fundo: noite com estrelas e um clarão atrás da lua
const fundo=(c=N,n=N)=>{const t=new Tela(n),o=(n-1)/2;t.cada(()=>true,NEGRO).cada((x,y)=>Math.hypot(x-o,y-o+1)<n*.5,'#0f1630').cada((x,y)=>Math.hypot(x-o,y-o+1)<n*.4,'#152250');return t};
const estrelas=t=>{for(const[x,y,c]of[[4,6,'#5fc8ff'],[27,5,'#ffffff'],[28,20,'#5fc8ff'],[3,21,'#ffffff'],[7,27,'#3d4f73'],[24,28,'#3d4f73'],[9,3,'#3d4f73'],[29,12,'#3d4f73']])t.px(x,y,c);return t};
// lua crescente e a espada dourada que a atravessa
const figura=()=>{const t=new Tela(N);
 t.lua(15.5,15.5,12,19.5,12.5,9.6,'#2a7fc0').lua(15.5,15.5,11.2,19.2,12.8,9.6,'#5fc8ff').lua(14.8,14.8,11,18,15.6,11.6,'#c8f0ff');
 t.linha(9,23,24.6,7.4,4.4,NEGRO).linha(6,26,9,23,4,NEGRO);
 t.linha(11,21,24.4,7.6,2.8,'#e0a040').linha(11,20.4,24.4,7,1.5,'#ffe08a').linha(13,18,22,9,.8,'#fffbe6').px(25,7,'#ffe08a').px(26,6,'#fffbe6');
 t.linha(7.4,17.6,14.4,24.6,3.8,NEGRO).linha(8,18.2,13.8,24,2,'#ffe08a').linha(8.6,19.4,13,23.8,1,'#b0702a');
 t.linha(6.4,25.6,9.6,22.4,2,'#8a5530').disco(5.6,26.4,1.5,'#5fc8ff');return t.contorno(NEGRO)};
const f=figura();
const junto=(quadrado=true)=>{const t=estrelas(fundo());t.i.put(f.i,0,0);if(quadrado){for(const[x,y]of[[0,0],[1,0],[0,1],[2,0],[0,2]])for(const X of[x,N-1-x])for(const Y of[y,N-1-y])t.i.set(X,Y,[0,0,0,0]);
 for(let i=3;i<N-3;i++)for(const[a,b]of[[i,0],[i,N-1],[0,i],[N-1,i]])t.i.set(a,b,hex('#ffe08a'));for(const[x,y]of[[1,1],[2,1],[1,2]])for(const X of[x,N-1-x])for(const Y of[y,N-1-y])t.i.set(X,Y,hex('#ffe08a'))}return t.i};
const cresce=(img,lado,s,extra)=>{const g=new Img(lado,lado),o=Math.round((lado-img.w*s)/2);if(extra)extra(g);g.put(img,o,o,s);return g};
const app=junto();
cresce(app,512,16).save(DEST+'/beyondworld_512.png');
cresce(app,192,6).save(DEST+'/android_192.png');
// ícone adaptável: a figura cabe no círculo central de 264 px
cresce(f.i,432,8).save(DEST+'/android_frente_432.png');
const fu=estrelas(fundo(N,36));cresce(fu.i,432,12).save(DEST+'/android_fundo_432.png');
const mono=new Img(N,N);for(let y=0;y<N;y++)for(let x=0;x<N;x++){const c=f.i.get(x,y);if(c[3]&&c[0]+c[1]+c[2]>90)mono.set(x,y,[255,255,255])}
cresce(mono,432,8).save(DEST+'/android_mono_432.png');
// .ico com vários tamanhos; os que não são múltiplos de 32 usam o ponto mais próximo
const perto=(img,n)=>{const g=new Img(n,n);for(let y=0;y<n;y++)for(let x=0;x<n;x++)g.set(x,y,img.get(Math.floor((x+.5)*img.w/n),Math.floor((y+.5)*img.h/n)));return g};
const tam=[16,32,48,64,128,256],bufs=tam.map(n=>{const p=DEST+'/tmp.png';perto(app,n).save(p);const b=fs.readFileSync(p);fs.unlinkSync(p);return b});
const cab=Buffer.alloc(6+16*tam.length);cab.writeUInt16LE(1,2);cab.writeUInt16LE(tam.length,4);let pos=cab.length;
tam.forEach((n,i)=>{const o=6+i*16;cab[o]=cab[o+1]=n&255;cab.writeUInt16LE(1,o+4);cab.writeUInt16LE(32,o+6);cab.writeUInt32LE(bufs[i].length,o+8);cab.writeUInt32LE(pos,o+12);pos+=bufs[i].length});
fs.writeFileSync(DEST+'/beyondworld.ico',Buffer.concat([cab,...bufs]));
// svg: um retângulo por trecho de pixels iguais
let s='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 32 32" shape-rendering="crispEdges">';
for(let y=0;y<N;y++)for(let x=0;x<N;){const c=app.get(x,y);let w=1;while(x+w<N&&app.get(x+w,y).join()===c.join())w++;if(c[3])s+=`<rect x="${x}" y="${y}" width="${w}" height="1" fill="#${c.slice(0,3).map(v=>v.toString(16).padStart(2,'0')).join('')}"/>`;x+=w}
fs.writeFileSync(RAIZ+'/icon.svg',s+'</svg>\n');
if(process.argv[2]){const g=new Img(32*16*2+20,512);g.fill([60,60,70]);g.put(app,0,0,16);g.put(perto(cresce(f.i,432,8),216),540,20);g.put(perto(app,64),800,20);g.put(perto(app,32),900,20);g.put(perto(app,16),960,20);g.put(perto(cresce(mono,432,8),216),540,260);g.save(process.argv[2])}
