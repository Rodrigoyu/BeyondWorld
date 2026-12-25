// Gera os 25 ícones de habilidade (24x24) em assets/interface/skills, e o puxador das barras de volume.
// Uso: node jogo/ferramentas/interface/habilidades.js
const fs=require('fs'),path=require('path');const {Tela,Img}=require('./pixel.js');
const DEST=path.join(__dirname,'../../../assets/interface');fs.mkdirSync(DEST+'/skills',{recursive:true});
// [escuro, médio, claro] de cada nível
const T=[null,['#2f6fa8','#8fd8ff','#f0fbff'],['#b0702a','#ffd76a','#fff8d8'],['#b03420','#ff8a5a','#ffe9c0']];
const NEGRO='#0a0c14',ACO='#aab6cc',BRANCO='#ffffff',CABO='#8a5530',ROXO='#7a4fd0',LILAS='#b890ff',GELO='#7ff0ff',SANGUE='#e0405a';
// lâmina com fio claro, guarda e cabo; vai do cabo (x0,y0) até a ponta (x1,y1)
const espada=(t,x0,y0,x1,y1,m,l)=>{const L=Math.hypot(x1-x0,y1-y0),u=(x1-x0)/L,v=(y1-y0)/L,gx=x0+u*5,gy=y0+v*5;
 t.linha(x0,y0,gx,gy,2,CABO).linha(gx,gy,x1,y1,3,m).linha(gx,gy,x1,y1,1,l).linha(gx-v*3,gy+u*3,gx+v*3,gy-u*3,1.6,'#d8a040')};
const lanca=(t,x0,y0,x1,y1,m,l)=>{const L=Math.hypot(x1-x0,y1-y0),u=(x1-x0)/L,v=(y1-y0)/L,b=6,px=x1-u*b,py=y1-v*b;
 t.linha(x0,y0,px,py,1.6,CABO).poli([[x1+u*.6,y1+v*.6],[px-v*3.2,py+u*3.2],[px-u*1.5,py-v*1.5],[px+v*3.2,py-u*3.2]],m).linha(px,py,x1-u,y1-v,1,l)};
const flecha=(t,x0,y0,x1,y1,m,l)=>{const L=Math.hypot(x1-x0,y1-y0),u=(x1-x0)/L,v=(y1-y0)/L,p=(k,s)=>[x0+u*k-v*s,y0+v*k+u*s];
 t.linha(x0,y0,x1,y1,1.4,l).poli([[x1+u*1.2,y1+v*1.2],[x1-u*4-v*3,y1-v*4+u*3],[x1-u*4+v*3,y1-v*4-u*3]],m);
 for(const s of[-1,1])t.linha(...p(0,0),...p(-1.5,2.2*s),1.2,m).linha(...p(2.5,0),...p(1,2.2*s),1.2,m)};
const escudo=(t,cx,cy,k,d,m,l)=>{const f=q=>[[-7,-8],[0,-9.5],[7.6,-8],[7.6,1],[4,7],[.3,10],[-4,7],[-7,1]].map(([x,y])=>[cx+x*k*q,cy+y*k*q]);t.poli(f(1),d).poli(f(.74),m).linha(cx-3*k,cy-5*k,cx-3*k,cy+1*k,1.2,l)};
const raio=(t,x,y,m)=>t.poli([[x+3,y],[x-3,y+7.5],[x+.5,y+7.5],[x-2.5,y+14],[x+5,y+5.5],[x+1.5,y+5.5],[x+6,y]],m);
const brilho=(t,x,y,r,c)=>t.linha(x-r,y,x+r,y,1,c).linha(x,y-r,x,y+r,1,c);
const D={
 passo_sombrio:[1,(t,[d,m,l])=>{for(const[i,c]of[[0,'#3a2470'],[1,ROXO],[2,LILAS]].entries())t.linha(2+i*4,19-i,8+i*4,9-i,2.6,c[1]);espada(t,12,20,20,4,m,l);t.linha(2,22,10,22,1,ROXO)}],
 corte_x:[1,(t,[d,m,l])=>{const c=(a,b,e,f)=>t.poli([[a,b],[(a+e)/2+(f-b)*.13,(b+f)/2-(e-a)*.13],[e,f],[(a+e)/2-(f-b)*.13,(b+f)/2+(e-a)*.13]],m);t.linha(2,2,21,21,1.2,d).linha(21,2,2,21,1.2,d);c(1,1,22.5,22.5);c(22.5,1,1,22.5);t.linha(6,6,17,17,1,l).linha(17,6,6,17,1,l).disco(11.5,11.5,2,BRANCO);for(const[x,y]of[[11,2],[12,20],[3,12],[20,11]])t.px(x,y,SANGUE).px(x,y+1,SANGUE)}],
 vendaval:[2,(t,[d,m,l])=>{for(let i=0;i<4;i++){const a=i*90;t.anel(11.5,11.5,9,3,m,a,a+62).anel(11.5,11.5,9.6,1,l,a+20,a+62).anel(11.5,11.5,5,2,d,a+40,a+95)}t.disco(11.5,11.5,1.6,l)}],
 aparar_relampago:[2,(t,[d,m,l])=>{escudo(t,11,12,1.05,d,m,l);t.poli([[14,1],[6,12.5],[11,12.5],[7,23],[18,9.5],[13,9.5],[18,1]],NEGRO);raio(t,11.6,3.5,'#fffbe0')}],
 eclipse:[3,(t,[d,m,l])=>{for(let i=0;i<8;i++){const a=i*Math.PI/4+.39;t.linha(11.5+7*Math.cos(a),11.5+7*Math.sin(a),11.5+10.5*Math.cos(a),11.5+10.5*Math.sin(a),1.8,m)}t.disco(11.5,11.5,8,m).disco(11.5,11.5,6.8,l).disco(12,12,6,'#1a1030');t.linha(5,17,18,6,1.4,SANGUE).linha(7,20,20,9,1.2,m)}],
 corte_vertical:[1,(t,[d,m,l])=>{t.lua(9,12,11,4,12,11,d).lua(9,12,10,4.6,12,10.6,m);t.anel(9,12,9.4,1,l,-50,50);espada(t,8,22,8,3,ACO,BRANCO)}],
 avanco_diagonal:[1,(t,[d,m,l])=>{t.linha(1,14,7,8,1.4,d).linha(2,20,5,17,1.4,d).linha(10,22,15,17,1.4,d);espada(t,5,19,20,4,m,l);t.linha(14,3,18,2,1,l).linha(21,9,22,6,1,l)}],
 estocada_sonica:[2,(t,[d,m,l])=>{t.anel(9,12,8,1.6,d,-62,62).anel(12,12,6.4,1.6,m,-62,62);espada(t,1,12,21,12,ACO,BRANCO);t.linha(3,6,8,6,1.2,m).linha(3,18,8,18,1.2,m)}],
 contra_lamina:[2,(t,[d,m,l])=>{espada(t,4,21,19,4,m,l);espada(t,19,21,4,4,ACO,BRANCO);brilho(t,11.5,8,4,BRANCO);t.disco(11.5,8,1.6,'#fffbe0')}],
 horizonte:[3,(t,[d,m,l])=>{t.cada((x,y)=>y<13&&Math.hypot(x-11.5,y-13)<=8,d).cada((x,y)=>y<13&&Math.hypot(x-11.5,y-13)<=5.5,m);for(const[x,y]of[[2,5],[11.5,1],[21,5]])t.linha(x,y,x+(11.5-x)*.2,y+(13-y)*.2,1.4,m);t.poli([[0,14],[8,12],[23.5,14],[8,16.5]],l);t.linha(4,19,19,19,1.4,d).linha(8,22,15,22,1.2,d)}],
 perfuracao:[1,(t,[d,m,l])=>{for(const[i,y]of[5,12,19].entries())lanca(t,i==1?1:4,y,i==1?22:19,y,m,l)}],
 varredura:[1,(t,[d,m,l])=>{t.anel(11.5,15,10,3,m,180,360).anel(11.5,15,10.6,1,l,200,330).anel(11.5,15,6,1.6,d,190,350);lanca(t,4,22,19,9,ACO,BRANCO)}],
 salto_dragao:[2,(t,[d,m,l])=>{for(const s of[-1,1]){const X=x=>11.5+s*x;t.poli([[X(1),10],[X(5),2],[X(11.5),4],[X(9),7],[X(10.5),11],[X(7),10.5],[X(6),15],[X(3),12]],m).linha(X(2),10,X(5.5),3.5,1,l).linha(X(3),11,X(9.5),5,1,d)}lanca(t,11.5,3,11.5,22,ACO,BRANCO)}],
 quebra_escudo:[2,(t,[d,m,l])=>{escudo(t,14,12,1,d,m,l);t.linha(14,2,12,8,1.4,NEGRO).linha(12,8,16,12,1.4,NEGRO).linha(16,12,13,21,1.4,NEGRO);lanca(t,0,19,14,11,ACO,BRANCO);t.px(20,3,l).px(22,6,l).px(21,19,l)}],
 tempestade:[3,(t,[d,m,l])=>{for(const[y,x]of[[2.5,17],[20.5,17]])lanca(t,3,y,x,y,d,m);for(const[y,x]of[[7,20.5],[16.5,20.5]])lanca(t,1,y,x,y,m,l);lanca(t,0,11.7,23,11.7,l,BRANCO)}],
 disparo_rapido:[1,(t,[d,m,l])=>{t.linha(1,7,9,7,1.4,d).linha(0,17,8,17,1.4,d).linha(4,3,10,3,1.2,d).linha(5,21,11,21,1.2,d);flecha(t,4,12,21,12,m,l)}],
 salto_evasivo:[1,(t,[d,m,l])=>{t.anel(9,15,7,2.6,m,150,330).poli([[-.5,13],[7,13],[3,19.5]],m);t.anel(9,15,7.4,1,l,190,300);flecha(t,11,17,21,7,ACO,BRANCO);t.linha(12,22,20,22,1.2,d)}],
 chuva:[2,(t,[d,m,l])=>{for(const[x,y]of[[4,0],[11.5,4],[19,0]]){t.linha(x,y,x,y+10,1.2,l);t.poli([[x+.1,y+14],[x-3,y+8.5],[x+3.2,y+8.5]],m);t.linha(x-1.6,y,x,y+2,1,d).linha(x+1.6,y,x,y+2,1,d)}t.linha(3,21,20,21,1.4,d).linha(7,23,16,23,1,d)}],
 perfurante:[2,(t,[d,m,l])=>{t.cada((x,y)=>{const e=((x-9)/3.4)**2+((y-12)/8.5)**2;return e<=1&&e>.45},d).cada((x,y)=>{const e=((x-15)/2.8)**2+((y-12)/6.5)**2;return e<=1&&e>.42},m);t.linha(1,12,19,12,2.6,l);t.poli([[23.5,12],[16,7.5],[17.5,12],[16,16.5]],BRANCO);t.linha(1,9,4,12,1.4,m).linha(1,15,4,12,1.4,m)}],
 celestial:[3,(t,[d,m,l])=>{t.anel(11.5,9,8,1.4,d);for(const[x,y]of[[3,20],[20,20],[20,2]])brilho(t,x,y,1.6,l);t.linha(11.5,22,11.5,6,3,m).linha(11.5,22,11.5,6,1.2,BRANCO);t.poli([[11.8,-1],[17.5,9.5],[11.8,7.5],[5.5,9.5]],l);t.linha(8,23,11.5,18,1.6,m).linha(15,23,11.5,18,1.6,m)}],
 dardo:[1,(t,[d,m,l])=>{t.linha(2,21,14,10,5,'#3a2470').linha(3,20,14,10,3,ROXO).linha(6,18,14,10,1.6,LILAS);t.disco(16,8,5.5,m).disco(15.4,7.4,3.4,l).disco(15,7,1.6,BRANCO);t.px(5,12,LILAS).px(12,20,LILAS)}],
 passo_eter:[1,(t,[d,m,l])=>{const e=(x,y,k)=>((x-11.5)/(7.5*k))**2+((y-11)/(10*k))**2;t.cada((x,y)=>e(x,y,1)<=1,m).cada((x,y)=>e(x,y,.78)<=1,ROXO).cada((x,y)=>e(x,y,.52)<=1,'#1a1030');brilho(t,11.5,11,3,l);t.anel(11.5,11,9,1,l,215,250);t.px(2,5,LILAS).px(21,17,LILAS).px(2,18,l).px(21,4,l)}],
 lanca_gelo:[2,(t,[d,m,l])=>{const c=(x,y,k)=>t.poli([[x,y-8*k],[x+3.4*k,y-1],[x,y+9*k],[x-3.4*k,y-1]],GELO).poli([[x+.6,y-7*k],[x+3.4*k,y-1],[x+.6,y+8*k]],'#3aa8e0').linha(x-1*k,y-4*k,x-1*k,y+2*k,1,BRANCO);c(5,13,.8);c(18.4,13,.8);c(11.8,11,1.2);t.linha(6,22,17,22,1.2,m)}],
 barreira:[2,(t,[d,m,l])=>{const h=k=>[0,1,2,3,4,5].map(i=>[11.7+11*k*Math.sin(i*Math.PI/3),11.7+11*k*Math.cos(i*Math.PI/3)]);t.poli(h(1),d).poli(h(.86),m).poli(h(.68),'#4a3a90').poli(h(.5),LILAS);t.linha(7,14,14,6,2,BRANCO).linha(12,16,16,11.5,1.2,l)}],
 supernova:[3,(t,[d,m,l])=>{for(let i=0;i<8;i++){const a=i*Math.PI/4,R=i%2?8.5:11.5,p=.28;t.poli([[11.5+R*Math.cos(a),11.5+R*Math.sin(a)],[11.5+5*Math.cos(a+p*2),11.5+5*Math.sin(a+p*2)],[11.5+5*Math.cos(a-p*2),11.5+5*Math.sin(a-p*2)]],i%2?d:m)}t.disco(11.5,11.5,6.4,m).disco(11.5,11.5,4.6,l).disco(11.5,11.5,2.6,'#2a1440').anel(11.5,11.5,9.5,1,'#ffd76a',20,70).anel(11.5,11.5,9.5,1,'#ffd76a',200,250)}],
};
const folha=new Img(24*5+30,24*5+30);folha.fill([24,30,48]);let k=0;
for(const[id,[tier,f]]of Object.entries(D)){const t=new Tela(24);f(t,T[tier]);t.contorno(NEGRO);t.i.save(`${DEST}/skills/${id}.png`);folha.put(t.i,3+(k%5)*30,3+(k/5|0)*30);k++}
// puxador das barras de volume
const p=new Img(20,28);for(let y=0;y<28;y++)for(let x=0;x<20;x++){const b=x<3||y<3||x>16||y>24,q=(x<3||x>16)&&(y<3||y>24);if(q)continue;p.set(x,y,b?[10,12,20]:y<7?[255,240,190]:y>20?[176,112,42]:[255,215,106])}
p.save(DEST+'/puxador.png');
if(process.argv[2]){const g=new Img(folha.w*6,folha.h*6);g.put(folha,0,0,6);g.save(process.argv[2])}
console.log(k+' habilidades');
