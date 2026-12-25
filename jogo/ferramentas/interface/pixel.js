// Formas simples em pixel art, usadas por habilidades.js e icone.js
const Img=require('../personagens/png.js');
const hex=c=>[1,3,5].map(i=>parseInt(c.slice(i,i+2),16));
class Tela{
 constructor(n){this.n=n;this.i=new Img(n,n)}
 px(x,y,c){this.i.set(Math.round(x),Math.round(y),hex(c));return this}
 cada(f,c){for(let y=0;y<this.n;y++)for(let x=0;x<this.n;x++)if(f(x,y))this.i.set(x,y,hex(c));return this}
 linha(x0,y0,x1,y1,w,c){const dx=x1-x0,dy=y1-y0,L=dx*dx+dy*dy||1;
  return this.cada((x,y)=>{const t=Math.max(0,Math.min(1,((x-x0)*dx+(y-y0)*dy)/L));return Math.hypot(x-x0-t*dx,y-y0-t*dy)<=w/2},c)}
 disco(cx,cy,r,c){return this.cada((x,y)=>Math.hypot(x-cx,y-cy)<=r,c)}
 anel(cx,cy,r,w,c,a0=0,a1=360){return this.cada((x,y)=>{const d=Math.hypot(x-cx,y-cy);if(Math.abs(d-r)>w/2)return false;let a=Math.atan2(y-cy,x-cx)*180/Math.PI;while(a<a0)a+=360;return a<=a1},c)}
 // lua: um disco menos outro
 lua(cx,cy,r,ox,oy,r2,c){return this.cada((x,y)=>Math.hypot(x-cx,y-cy)<=r&&Math.hypot(x-ox,y-oy)>r2,c)}
 poli(p,c){return this.cada((x,y)=>{let d=false;for(let i=0,j=p.length-1;i<p.length;j=i++){const[a,b]=p[i],[e,f]=p[j];if((b>y)!==(f>y)&&x<(e-a)*(y-b)/(f-b)+a)d=!d}return d},c)}
 contorno(c){const s=[];for(let y=0;y<this.n;y++)for(let x=0;x<this.n;x++)if(!this.i.get(x,y)[3]&&[[1,0],[-1,0],[0,1],[0,-1]].some(([a,b])=>this.i.get(x+a,y+b)[3]))s.push([x,y]);for(const[x,y]of s)this.i.set(x,y,hex(c));return this}
}
module.exports={Tela,Img,hex};
