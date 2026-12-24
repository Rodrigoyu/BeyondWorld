const z=require('zlib'),fs=require('fs');
const T=[];for(let n=0;n<256;n++){let c=n;for(let k=0;k<8;k++)c=c&1?0xedb88320^(c>>>1):c>>>1;T[n]=c>>>0}
const crc=b=>{let c=~0>>>0;for(const x of b)c=T[(c^x)&255]^(c>>>8);return(~c)>>>0};
const ch=(t,d)=>{const l=Buffer.alloc(4);l.writeUInt32BE(d.length);const x=Buffer.concat([Buffer.from(t),d]);const c=Buffer.alloc(4);c.writeUInt32BE(crc(x));return Buffer.concat([l,x,c])};
class Img{constructor(w,h){this.w=w;this.h=h;this.d=Buffer.alloc(w*h*4)}
 get(x,y){if(x<0||y<0||x>=this.w||y>=this.h)return[0,0,0,0];const i=(y*this.w+x)*4;return[...this.d.subarray(i,i+4)]}
 set(x,y,c){if(x<0||y<0||x>=this.w||y>=this.h)return;this.d.set(c.length>3?c:[...c,255],(y*this.w+x)*4)}
 put(o,X,Y,s=1){for(let y=0;y<o.h;y++)for(let x=0;x<o.w;x++){const c=o.get(x,y);if(c[3])for(let a=0;a<s;a++)for(let b=0;b<s;b++)this.set(X+x*s+a,Y+y*s+b,c)}}
 fill(c){for(let y=0;y<this.h;y++)for(let x=0;x<this.w;x++)this.set(x,y,c)}
 save(p){const h=Buffer.alloc(13);h.writeUInt32BE(this.w,0);h.writeUInt32BE(this.h,4);h[8]=8;h[9]=6;const r=Buffer.alloc((this.w*4+1)*this.h);for(let y=0;y<this.h;y++)this.d.copy(r,y*(this.w*4+1)+1,y*this.w*4,(y+1)*this.w*4);
 fs.writeFileSync(p,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),ch('IHDR',h),ch('IDAT',z.deflateSync(r,{level:9})),ch('IEND',Buffer.alloc(0))]))}}
module.exports=Img;
