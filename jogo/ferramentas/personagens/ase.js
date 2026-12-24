// Leitor mínimo de .aseprite: devolve camadas e quadros em RGBA
const fs=require('fs'),z=require('zlib');
module.exports=function(p){const b=fs.readFileSync(p);const n=b.readUInt16LE(6),w=b.readUInt16LE(8),h=b.readUInt16LE(10),bpp=b.readUInt16LE(12),ti=b[28];
 let o=128;const layers=[],frames=[];let pal=[];
 for(let f=0;f<n;f++){const fs_=b.readUInt32LE(o);let nc=b.readUInt32LE(o+12)||b.readUInt16LE(o+6);const dur=b.readUInt16LE(o+8);let c=o+16;const cels=[];
  for(let i=0;i<nc;i++){const sz=b.readUInt32LE(c),t=b.readUInt16LE(c+4),d=c+6;
   if(t===0x2004){const nl=b.readUInt16LE(d+16);layers.push({nome:b.toString('utf8',d+18,d+18+nl),visivel:!!(b.readUInt16LE(d)&1),tipo:b.readUInt16LE(d+2)})}
   if(t===0x2019){const a=b.readUInt32LE(d+4),e=b.readUInt32LE(d+8);let q=d+20;for(let k=a;k<=e;k++){const fl=b.readUInt16LE(q);pal[k]=[b[q+2],b[q+3],b[q+4],b[q+5]];q+=6;if(fl&1)q+=2+b.readUInt16LE(q)}}
   if(t===0x2005){const l=b.readUInt16LE(d),x=b.readInt16LE(d+2),y=b.readInt16LE(d+4),op=b[d+6],ty=b.readUInt16LE(d+7);
    if(ty===1){const src=frames[b.readUInt16LE(d+16)].cels.find(e=>e.l===l);if(src)cels.push({...src,x,y})}
    else if(ty===0||ty===2){const cw=b.readUInt16LE(d+16),ch=b.readUInt16LE(d+18);let raw=b.subarray(d+20,c+sz);if(ty===2)raw=z.inflateSync(raw);
     const px=Buffer.alloc(cw*ch*4);for(let k=0;k<cw*ch;k++){if(bpp===32)raw.copy(px,k*4,k*4,k*4+4);else if(bpp===8){if(raw[k]!==ti){const v=pal[raw[k]]||[0,0,0,0];px.set(v,k*4)}}}
     cels.push({l,x,y,w:cw,h:ch,px})}}
   c+=sz}
  frames.push({cels,dur});o+=fs_}
 return{w,h,layers,frames}}
